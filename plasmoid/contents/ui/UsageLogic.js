.pragma library
.import "ProviderCatalog.js" as Catalog

// Pure helpers shared by the widget and its settings page. Everything that
// is shown to people stays in QML so it can be translated.

const MINUTE_MS = 60 * 1000
const HOUR_MS = 60 * MINUTE_MS
// Claude Code checks its reset grants only occasionally, and Anthropic answers
// a polled grants read with 429. The Codex expiration list is optional
// detail: hourly, or after five minutes when its count no longer matches.
const RESET_DETAIL_INTERVAL_MS = HOUR_MS
const CODEX_LIST_RECHECK_MS = 5 * MINUTE_MS
const EXPIRING_SOON_MS = 24 * HOUR_MS
const SCHEMA_VERSION = 3

const CURRENCY_SYMBOLS = {
    USD: "$", EUR: "€", GBP: "£", JPY: "¥", CNY: "¥", INR: "₹", KRW: "₩",
    TRY: "₺", BRL: "R$", CAD: "CA$", AUD: "A$", NZD: "NZ$", MXN: "MX$",
    HKD: "HK$", SGD: "S$", ILS: "₪", RUB: "₽", UAH: "₴", VND: "₫",
    PHP: "₱", THB: "฿", NGN: "₦", PLN: "zł"
}

function parseJson(value, fallback) {
    try {
        const parsed = JSON.parse(value || "")
        if (parsed !== null && parsed !== undefined)
            return parsed
    } catch (error) {
    }
    return fallback
}

function knownIds(list) {
    const result = []
    for (const id of Array.isArray(list) ? list : []) {
        if (Catalog.byId(id) !== null && result.indexOf(id) < 0)
            result.push(id)
    }
    return result
}

// The stored order without duplicates or unknown IDs, followed by any
// provider it does not know yet in catalog order.
function normalizedOrder(stored) {
    const result = knownIds(stored)
    for (const id of Catalog.providerIds()) {
        if (result.indexOf(id) < 0)
            result.push(id)
    }
    return result
}

function sortedByOrder(ids, order) {
    const normalized = normalizedOrder(order)
    return ids.slice().sort((left, right) => normalized.indexOf(left) - normalized.indexOf(right))
}

function moved(order, fromIndex, toIndex) {
    const result = order.slice()
    if (fromIndex < 0 || fromIndex >= result.length)
        return result
    const target = Math.min(Math.max(toIndex, 0), result.length - 1)
    const item = result.splice(fromIndex, 1)[0]
    result.splice(target, 0, item)
    return result
}

// Tracks each provider added since `fromVersion` once.
function migratedTracked(tracked, fromVersion) {
    const result = knownIds(tracked)
    for (let version = fromVersion + 1; version <= SCHEMA_VERSION; version++) {
        for (const id of Catalog.addedInSchema[version] || []) {
            if (result.indexOf(id) < 0)
                result.push(id)
        }
    }
    return result
}

// When a tool read now may be read again, or 0 for the next refresh. The
// helper decides that for Claude, and saves it so a restart doesn't end the
// wait. Any other rate limit waits as asked, or five minutes.
function nextReadMs(result, waits, nowMs) {
    const wait = Date.parse((waits || {})[result.provider_id])
    if (isFinite(wait))
        return wait
    if (result.failure_kind !== "rate_limited")
        return 0
    const retry = Date.parse(result.retry_at)
    return isFinite(retry) ? retry : nowMs + 5 * MINUTE_MS
}

// Ends a rate-limit wait whose stored login changed since it began: signing in
// again starts a fresh budget. Waits that are over drop their tag.
function cooldownsAfterLoginChanges(cooldowns, cooldownTags, tags, nowMs) {
    const nextCooldowns = Object.assign({}, cooldowns)
    const nextTags = Object.assign({}, cooldownTags)
    const lifted = []
    for (const providerId of Object.keys(nextTags)) {
        if (!(Number(nextCooldowns[providerId] || 0) > nowMs)) {
            delete nextTags[providerId]
        } else if (tags[providerId] && tags[providerId] !== nextTags[providerId]) {
            delete nextCooldowns[providerId]
            delete nextTags[providerId]
            lifted.push(providerId)
        }
    }
    return { cooldowns: nextCooldowns, cooldownTags: nextTags, lifted: lifted }
}

function isClaudeGrantsReadDue(cache, nowMs) {
    return !cache || !(cache.checkedAt > 0) || nowMs - cache.checkedAt >= RESET_DETAIL_INTERVAL_MS
}

// `latest` is the reset count the last Codex reading carried.
function isCodexListReadDue(cache, latest, nowMs) {
    if (!cache || !(cache.checkedAt > 0))
        return true
    if (latest && cache.account !== latest.account)
        return true
    const age = nowMs - cache.checkedAt
    if (age >= RESET_DETAIL_INTERVAL_MS)
        return true
    if (!latest)
        return false
    if (!cache.list || cache.list.available_count !== latest.available_count)
        return age >= CODEX_LIST_RECHECK_MS
    return false
}

function dueResetDetails(providerIds, caches, states, nowMs) {
    const result = []
    if (providerIds.indexOf("claude") >= 0 && isClaudeGrantsReadDue(caches.claude, nowMs))
        result.push("claude")
    const codex = states.codex
    if (providerIds.indexOf("codex") >= 0
            && isCodexListReadDue(caches.codex, codex && codex.resets ? codex.resets : null, nowMs))
        result.push("codex")
    return result
}

// The in-memory reset detail after one reading. `requested` says whether
// the widget asked for the detail this time.
function updatedResetCache(providerId, cache, result, requested, nowMs) {
    const detail = result ? result.reset_detail : null
    if (providerId === "claude") {
        if (detail && detail.source === "claude_grants")
            return { checkedAt: nowMs, resets: detail.resets }
        // A throttled grants read waits an hour and keeps what was known;
        // the next reads stay plain. Either the whole read was limited, or
        // the helper read the usage without the grants and marked whatever
        // it returned.
        const throttled = (result && result.failure_kind === "rate_limited")
            || (detail && detail.source === "claude_grants_throttled")
        if (requested && throttled)
            return Object.assign({}, cache || { resets: null }, { checkedAt: nowMs })
        return cache || null
    }
    if (providerId === "codex" && detail && detail.source === "codex_list") {
        const account = detail.resets && detail.resets.account !== undefined
            ? detail.resets.account
            : result.resets ? result.resets.account : undefined
        // A failed read keeps what was known about the same account.
        const kept = cache && cache.account === account ? cache.list : null
        return { checkedAt: nowMs, account: account, list: detail.resets || kept || null }
    }
    return cache || null
}

// The resets to show: Claude's from its last grants read, Codex's current
// count with the list's expirations while the two agree.
function resolvedResets(providerId, result, cache) {
    const current = result ? result.resets : null
    if (providerId === "claude")
        return current || (cache ? cache.resets : null) || null
    if (providerId === "codex" && current) {
        if ((current.expirations || []).length > 0)
            return current
        const list = cache ? cache.list : null
        if (list && cache.account === current.account
                && list.available_count === current.available_count)
            return Object.assign({}, current, { expirations: list.expirations || [] })
        return current
    }
    return current || null
}

// The resets still usable at `nowMs`, soonest expiration first.
function activeResets(resets, nowMs) {
    if (!resets)
        return null
    const known = (resets.expirations || [])
        .map(value => Date.parse(value))
        .filter(value => isFinite(value))
        .sort((left, right) => left - right)
    const expired = known.filter(value => value <= nowMs).length
    const live = known.filter(value => value > nowMs)
    const count = Math.max(Number(resets.available_count || 0) - expired, 0)
    return {
        count: count,
        expirations: live.slice(0, count),
        unknown: Math.max(count - live.length, 0),
        nextExpiration: live.length > 0 ? live[0] : null,
        expiringSoon: live.length > 0 && live[0] - nowMs <= EXPIRING_SOON_MS
    }
}

// `{days, hours, minutes}` until `targetMs`, or null once it has passed.
function countdown(targetMs, nowMs) {
    const remaining = Math.floor((targetMs - nowMs) / 1000)
    if (!(remaining > 0))
        return null
    return {
        days: Math.floor(remaining / 86400),
        hours: Math.floor((remaining % 86400) / 3600),
        minutes: Math.max(1, Math.floor((remaining % 3600) / 60))
    }
}

function windowFor(provider, metricId) {
    for (const window of provider && provider.windows ? provider.windows : []) {
        if (window.kind === metricId)
            return window
    }
    return null
}

// When the current session resets, or NaN without one still running.
function sessionResetAt(provider, nowMs) {
    const window = windowFor(provider, "session")
    const resetAt = window ? Date.parse(window.resets_at) : NaN
    return resetAt > nowMs ? resetAt : NaN
}

// A session that runs out before its reset at its pace when it was read.
function isAtRisk(window, nowMs) {
    if (!window || !window.exhausts_at || !window.resets_at)
        return false
    return nowMs < Date.parse(window.resets_at)
}

function displayedPercent(usedPercent, usageMode) {
    const used = Number(usedPercent)
    if (usageMode === "used")
        return used
    return 100 - Math.max(0, Math.min(100, used))
}

function reading(provider, metricId, usageMode, nowMs) {
    if (!provider)
        return null
    const window = windowFor(provider, metricId)
    if (window) {
        return {
            type: "percentage",
            rawUsed: Number(window.used_percent),
            value: displayedPercent(window.used_percent, usageMode),
            atRisk: isAtRisk(window, nowMs)
        }
    }
    if (metricId === "resets" && provider.resets) {
        const active = activeResets(provider.resets, nowMs)
        return { type: "resets", value: active.count, atRisk: false }
    }
    const billing = provider.billing_usage
    if (!billing)
        return null
    if (metricId === "extra_usage"
            && (billing.kind === "bounded_spend" || billing.kind === "unbounded_spend")) {
        let amount = Number(billing.used_amount || 0)
        if (usageMode === "remaining" && billing.kind === "bounded_spend")
            amount = Math.max(Number(billing.limit_amount || 0) - amount, 0)
        return { type: "money", value: amount, currency: billing.currency_code || "USD", atRisk: false }
    }
    if (metricId === "credits" && billing.kind === "flex_credit_balance") {
        return {
            type: "credits",
            value: Number(billing.remaining_credits || 0),
            usd: Number(billing.usd_value || 0),
            atRisk: false
        }
    }
    return null
}

// The readings a panel group shows. When none of the selected metrics are in
// the live reading, such as Claude's session on accounts without one, the
// provider's default metric stands in without changing the selection.
function panelReadings(provider, selected, defaultMetric, usageMode, nowMs) {
    if (!provider)
        return []
    let metrics = (selected || []).filter(id => reading(provider, id, usageMode, nowMs) !== null)
    if (metrics.length === 0) {
        const available = (provider.available_metrics || [])
            .filter(id => reading(provider, id, usageMode, nowMs) !== null)
        if (available.indexOf(defaultMetric) >= 0)
            metrics = [defaultMetric]
        else if (available.length > 0)
            metrics = [available[0]]
    }
    return metrics.map(id => Object.assign({ metric: id }, reading(provider, id, usageMode, nowMs)))
}

function currencySymbol(code) {
    const upper = String(code || "USD").toUpperCase()
    const symbol = CURRENCY_SYMBOLS[upper]
    return symbol !== undefined ? symbol : upper + " "
}

// How the panel draws percentages; anything unknown is plain numbers, and so
// are charts without a history to draw.
const PANEL_STYLES = ["numbers", "bars", "rings", "lines", "chart"]

// Whether a style draws the usage chart: beside the number, or alone.
function hasPanelChart(style) {
    return style === "lines" || style === "chart"
}

function panelStyle(value, hasHistory) {
    if (hasPanelChart(value) && !hasHistory)
        return "numbers"
    return PANEL_STYLES.indexOf(value) >= 0 ? value : "numbers"
}

// MARK: - Line chart

// The helper keeps seven days.
const MIN_HISTORY_MINUTES = 2
const MAX_HISTORY_MINUTES = 7 * 24 * 60
const DEFAULT_HISTORY_MINUTES = 10
// A Claude or Codex session: long enough for the panel to show its peaks.
const DEFAULT_PANEL_MINUTES = 5 * 60
// Neighbors stay apart for color-blind readers in this order, and so do the
// panel's three charts: the session, the week, and the last one for peaks.
const SERIES_LIGHT = ["#257de0", "#00b894", "#f2a600", "#ee7ab8", "#f47230"]
const SERIES_DARK = ["#338ced", "#00a888", "#d28e05", "#e04a98", "#e76624"]
const PEAK_SERIES = 4

function historyMinutes(value, fallback) {
    const minutes = Math.round(Number(value))
    if (!(minutes > 0))
        return fallback || DEFAULT_HISTORY_MINUTES
    return Math.max(MIN_HISTORY_MINUTES, Math.min(MAX_HISTORY_MINUTES, minutes))
}

// Where a tool's icon goes around its panel chart.
const ICON_POSITIONS = ["left", "right", "top", "bottom"]

function iconPosition(value) {
    return ICON_POSITIONS.indexOf(value) >= 0 ? value : "left"
}

// A tool's name stays with its icon unless it has a side of its own.
function namePosition(value, icon) {
    return ICON_POSITIONS.indexOf(value) >= 0 ? value : iconPosition(icon)
}

// A vertical panel has no room beside a chart, so left and right become above
// and below.
function chartSide(position, vertical) {
    if (!vertical)
        return position
    return position === "right" || position === "bottom" ? "bottom" : "top"
}

// The panel chart's share of the panel's height, in percent.
const MIN_CHART_HEIGHT = 20
const DEFAULT_CHART_HEIGHT = 90

function chartHeight(value) {
    const percent = Math.round(Number(value))
    return percent > 0 ? Math.max(MIN_CHART_HEIGHT, Math.min(100, percent)) : DEFAULT_CHART_HEIGHT
}

// The panel chart's width, in pixels.
const MIN_CHART_WIDTH = 30
const MAX_CHART_WIDTH = 800
const DEFAULT_CHART_WIDTH = 100

function chartWidth(value) {
    const pixels = Math.round(Number(value))
    return pixels > 0 ? Math.max(MIN_CHART_WIDTH, Math.min(MAX_CHART_WIDTH, pixels)) : DEFAULT_CHART_WIDTH
}

// The number typed in a field that shows "1,440 min", or the old value.
function numberFromText(text, fallback) {
    const digits = String(text).replace(/[^0-9]/g, "")
    return digits.length > 0 ? Number(digits) : fallback
}

function seriesColor(index, dark) {
    const colors = dark ? SERIES_DARK : SERIES_LIGHT
    return colors[Math.max(index, 0) % colors.length]
}

// A limit's place among the colors. The session and the week have the same
// ones for every tool, and the others follow in the catalog's order, so a
// limit keeps its color when another one appears or goes away.
function limitSeries(providerId, metricId) {
    const shared = ["session", "weekly"]
    if (shared.indexOf(metricId) >= 0)
        return shared.indexOf(metricId)
    const provider = Catalog.byId(providerId)
    const ids = provider ? provider.metrics.map(metric => metric.id) : []
    const others = ids.filter(id => shared.indexOf(id) < 0)
    return Math.max(others.indexOf(metricId), 0) + (others.length < ids.length ? shared.length : 0)
}

// `chosen` holds the colors picked in the settings, by metric.
function limitColor(metricId, series, chosen, dark) {
    return customColor(chosen[metricId]) || seriesColor(series, dark)
}

// Whether a color would be taken for the session's blue or the week's green.
function isLimitColor(color) {
    return color.hslSaturation > 0.2 && color.hslHue > 0.3 && color.hslHue < 0.7
}

// A chosen "#rrggbb" color, or "" for the automatic one.
function customColor(value) {
    return /^#[0-9a-f]{6}$/i.test(String(value || "")) ? String(value) : ""
}

// The panel chart's peaks. Near a limit they warn in the bar's color, whatever
// was chosen. The automatic one is the bar's color too, or orange when that
// looks like one of the lines above.
function peakColor(custom, severity, barColor, dark) {
    if (severity === "normal" && customColor(custom) !== "")
        return custom
    return isLimitColor(barColor) ? seriesColor(PEAK_SERIES, dark) : barColor
}

// The tools whose tokens the helper finds on this computer.
const TOKEN_PROVIDERS = ["claude", "codex"]

// The limits a tool's panel chart follows: the session and the week, or the
// first percentage in the panel for a tool with neither. During a wait without
// a reading, the history still has them; after signing out, nothing is drawn.
function chartLimits(provider, history, readings) {
    if (!provider || provider.failure_kind === "authentication")
        return []
    const live = (provider.windows || []).map(window => window.kind)
    const known = live.length > 0 ? live : Object.keys(history || {})
    const limits = ["session", "weekly"].filter(id => known.indexOf(id) >= 0)
    if (limits.length > 0)
        return limits
    const first = readings.find(item => item.type === "percentage")
    return first ? [first.metric] : []
}

// The ones drawn as lines. A limit that is neither goes with the session.
function shownLimits(limits, showSession, showWeekly) {
    return limits.filter(id => id === "weekly" ? showWeekly : showSession)
}

// The most used of a tool's charted limits, which colors its peaks.
function highestUsed(provider, limits) {
    return Math.max(0, ...limits.map(id => {
        const window = windowFor(provider, id)
        return window ? Number(window.used_percent) : 0
    }))
}

function shellQuoted(text) {
    return "'" + String(text).replace(/'/g, "'\\''") + "'"
}

// `folders` are the tools' own folders, where the helper's last refresh found
// them moved.
function tokensCommand(providerIds, minutes, folders) {
    const moved = Object.keys(folders || {}).map(name => name + "=" + shellQuoted(folders[name]))
    return (moved.length > 0 ? "env " + moved.join(" ") + " " : "")
        + "python3 -m ai_stamina_kde --tokens=" + providerIds.join(",") + " --tokens-minutes=" + minutes
}

function interpolated(before, after, ms) {
    const from = before[0] * 1000
    const to = after[0] * 1000
    return to > from ? before[1] + (after[1] - before[1]) * (ms - from) / (to - from) : after[1]
}

// Readings ([seconds, used percent], oldest first) between two moments as
// {x, y} from 0 to 1. A line already running at the start enters at the edge,
// and the last reading holds until the end, as the widget keeps showing it:
// Claude is read every 30 minutes, which a shorter period would often miss.
function chartPoints(readings, startMs, endMs, usageMode) {
    const result = []
    let last = null
    const add = (ms, used) => result.push({
        x: (ms - startMs) / (endMs - startMs),
        y: Math.max(0, Math.min(1, displayedPercent(used, usageMode) / 100))
    })
    for (let index = 0; index < readings.length; index++) {
        const ms = readings[index][0] * 1000
        if (ms > endMs)
            break
        last = readings[index]
        if (ms < startMs)
            continue
        if (result.length === 0 && index > 0 && ms > startMs)
            add(startMs, interpolated(readings[index - 1], readings[index], startMs))
        add(ms, readings[index][1])
    }
    if (last !== null) {
        if (result.length === 0)
            add(startMs, last[1])
        if (last[0] * 1000 < endMs)
            add(endMs, last[1])
    }
    return result
}

// The last `minutes` in `count` equal slices. They start at fixed times, so
// peaks move with the clock without changing shape.
function timeSlices(nowMs, minutes, count) {
    const size = minutes * 60 * 1000 / count
    return { size: size, startMs: (Math.ceil(nowMs / size) - count) * size, used: new Array(count).fill(0) }
}

// Slices as {x, y} from 0 to 1, where 1 is the busiest one.
function peakPoints(slices) {
    const busiest = Math.max(...slices)
    return slices.map((used, slice) => ({
        x: slice / (slices.length - 1),
        y: busiest > 0 ? used / busiest : 0
    }))
}

// Tokens ([seconds, tokens]) used in each slice of the last `minutes`. An
// answer's tokens are counted when it ends, so its neighbors share them:
// a quarter each, which makes a peak out of what would be a needle.
function tokenPoints(tokens, nowMs, minutes, count) {
    const { size, startMs, used } = timeSlices(nowMs, minutes, count)
    for (const [seconds, amount] of tokens) {
        const slice = Math.floor((seconds * 1000 - startMs) / size)
        for (const [index, share] of [[slice - 1, 0.25], [slice, 0.5], [slice + 1, 0.25]]) {
            if (index >= 0 && index < count)
                used[index] += amount * share
        }
    }
    return peakPoints(used)
}

// How much of a limit was used in each slice of the last `minutes`, for tools
// without token counts. What was used between two readings is spread evenly
// over the time between them, and a drop is a reset, not use.
function consumptionPoints(readings, nowMs, minutes, count) {
    if (readings.length === 0)
        return []
    const { size, startMs, used: slices } = timeSlices(nowMs, minutes, count)
    for (let index = 1; index < readings.length; index++) {
        const from = readings[index - 1][0] * 1000
        const to = readings[index][0] * 1000
        const used = readings[index][1] - readings[index - 1][1]
        if (used <= 0 || to <= from || to <= startMs)
            continue
        const first = Math.max(Math.floor((from - startMs) / size), 0)
        const last = Math.min(Math.floor((to - startMs) / size), count - 1)
        for (let slice = first; slice <= last; slice++) {
            const sliceStart = startMs + slice * size
            const shared = Math.min(to, sliceStart + size) - Math.max(from, sliceStart)
            slices[slice] += used * Math.max(shared, 0) / (to - from)
        }
    }
    return peakPoints(slices)
}

// The reading time closest to `ms` in any line between two moments, or -1.
function nearestReading(lines, startMs, endMs, ms) {
    let nearest = -1
    for (const readings of lines) {
        for (const reading of readings) {
            const at = reading[0] * 1000
            if (at >= startMs && at <= endMs
                    && (nearest < 0 || Math.abs(at - ms) < Math.abs(nearest - ms)))
                nearest = at
        }
    }
    return nearest
}

// What a line shows at `ms`, or NaN outside its readings.
function valueAt(readings, ms, usageMode) {
    for (let index = 0; index < readings.length; index++) {
        const at = readings[index][0] * 1000
        if (at === ms)
            return displayedPercent(readings[index][1], usageMode)
        if (at > ms)
            return index > 0
                ? displayedPercent(interpolated(readings[index - 1], readings[index], ms), usageMode)
                : NaN
    }
    return NaN
}

function severity(rawUsed) {
    if (rawUsed >= 85)
        return "critical"
    if (rawUsed >= 60)
        return "warning"
    return "normal"
}
