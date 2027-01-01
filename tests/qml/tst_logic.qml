import QtQuick
import QtTest
import "../../plasmoid/contents/ui/UsageLogic.js" as Logic
import "../../plasmoid/contents/ui/ProviderCatalog.js" as Catalog

TestCase {
    name: "UsageLogic"

    readonly property double now: Date.parse("2027-01-15T12:00:00Z")
    readonly property double hour: 60 * 60 * 1000

    function iso(offsetMs) {
        return new Date(now + offsetMs).toISOString()
    }

    function test_orderKeepsTheStoredOrderAndAddsNewProviders() {
        const order = Logic.normalizedOrder(["codex", "unknown", "claude", "codex"])
        compare(order.slice(0, 3), ["codex", "claude", "cursor"])
        compare(order.length, Catalog.providers.length)
        compare(Logic.normalizedOrder(null), Catalog.providerIds())
        compare(Logic.moved(["a", "b", "c"], 0, 2), ["b", "c", "a"])
        compare(Logic.moved(["a", "b", "c"], 2, -5), ["c", "a", "b"])
        compare(Logic.sortedByOrder(["grok", "claude"], ["grok"]), ["grok", "claude"])
    }

    function test_schemaUpgradeTracksNewProvidersOnce() {
        compare(Logic.migratedTracked(["claude", "grok"], 2),
                ["claude", "grok", "kiro", "zai", "commandcode", "tokenharbor"])
        compare(Logic.migratedTracked(["claude"], 3), ["claude"])
    }

    function test_theHelperDecidesClaudesNextRead() {
        const waits = { claude: iso(hour / 2) }
        const failed = { provider_id: "claude", failure_kind: "rate_limited", retry_at: iso(1000) }
        compare(Logic.nextReadMs({ provider_id: "claude", status: "ok" }, waits, now), now + hour / 2)
        compare(Logic.nextReadMs(failed, waits, now), now + hour / 2)
        compare(Logic.nextReadMs({ provider_id: "codex", status: "ok" }, waits, now), 0)
    }

    function test_otherRateLimitsWaitAsAsked() {
        const limited = { provider_id: "codex", failure_kind: "rate_limited", retry_at: iso(60 * 1000) }
        compare(Logic.nextReadMs(limited, {}, now), now + 60 * 1000)
        limited.retry_at = null
        compare(Logic.nextReadMs(limited, undefined, now), now + 5 * 60 * 1000)
        compare(Logic.nextReadMs({ provider_id: "codex", failure_kind: "transient" }, {}, now), 0)
    }

    function test_aNewSignInEndsARateLimitWait() {
        const until = now + hour
        const unchanged = Logic.cooldownsAfterLoginChanges(
            { claude: until }, { claude: "tag-a" }, { claude: "tag-a" }, now)
        compare(unchanged.lifted, [])
        compare(unchanged.cooldowns.claude, until)

        const signedIn = Logic.cooldownsAfterLoginChanges(
            { claude: until, codex: until }, { claude: "tag-a" }, { claude: "tag-b" }, now)
        compare(signedIn.lifted, ["claude"])
        verify(signedIn.cooldowns.claude === undefined)
        compare(signedIn.cooldowns.codex, until)
        verify(signedIn.cooldownTags.claude === undefined)

        // A wait that is over forgets its tag; a missing tag changes nothing.
        const over = Logic.cooldownsAfterLoginChanges(
            { claude: now - 1 }, { claude: "tag-a" }, { claude: "tag-b" }, now)
        compare(over.lifted, [])
        verify(over.cooldownTags.claude === undefined)
        compare(Logic.cooldownsAfterLoginChanges(
            { claude: until }, { claude: "tag-a" }, {}, now).lifted, [])
    }

    function test_claudeGrantsAreReadAtMostHourly() {
        verify(Logic.isClaudeGrantsReadDue(null, now))
        verify(!Logic.isClaudeGrantsReadDue({ checkedAt: now - hour + 1000 }, now))
        verify(Logic.isClaudeGrantsReadDue({ checkedAt: now - hour }, now))

        const grants = { available_count: 2, expirations: [iso(2 * hour)] }
        const detail = { status: "ok", reset_detail: { source: "claude_grants", resets: grants } }
        const cache = Logic.updatedResetCache("claude", null, detail, true, now)
        compare(cache.checkedAt, now)
        compare(Logic.resolvedResets("claude", { resets: null }, cache), grants)

        // A throttled grants read waits an hour and keeps what was known.
        const throttled = Logic.updatedResetCache(
            "claude", cache, { failure_kind: "rate_limited" }, true, now + 3 * hour)
        compare(throttled.checkedAt, now + 3 * hour)
        compare(throttled.resets, grants)

        // A grants read that comes back unknown clears them.
        const unknown = Logic.updatedResetCache(
            "claude", cache, { reset_detail: { source: "claude_grants", resets: null } }, true, now)
        compare(Logic.resolvedResets("claude", { resets: null }, unknown), null)
    }

    function test_throttledGrantsReadKeepsTheGrantsAndWaitsAnHour() {
        const grants = { available_count: 2, expirations: [iso(2 * hour)] }
        const cache = { checkedAt: now - 2 * hour, resets: grants }
        // The helper read the usage without the grants and marked whatever
        // it returned, so the mark counts with any status.
        const mark = { source: "claude_grants_throttled", resets: null }
        const results = [
            { status: "ok", resets: null, reset_detail: mark },
            { status: "error", failure_kind: "transient", reset_detail: mark }
        ]
        for (let i = 0; i < results.length; i++) {
            const kept = Logic.updatedResetCache("claude", cache, results[i], true, now)
            compare(kept.checkedAt, now)
            compare(kept.resets, grants)
            compare(Logic.resolvedResets("claude", results[i], kept), grants)
            compare(Logic.dueResetDetails(["claude"], { claude: kept }, {}, now + hour - 1000), [])
            compare(Logic.dueResetDetails(["claude"], { claude: kept }, {}, now + hour), ["claude"])
        }
    }

    function test_codexListIsReadWhenItCanChange() {
        const latest = { available_count: 2, expirations: [], account: "a1" }
        verify(Logic.isCodexListReadDue(null, latest, now))
        const cache = { checkedAt: now, account: "a1", list: { available_count: 2, expirations: [iso(hour)] } }
        verify(!Logic.isCodexListReadDue(cache, latest, now + 10 * 60 * 1000))
        verify(Logic.isCodexListReadDue(cache, latest, now + hour))
        verify(Logic.isCodexListReadDue(cache, { available_count: 2, account: "other" }, now + 1000))
        const changed = { available_count: 3, account: "a1" }
        verify(!Logic.isCodexListReadDue(cache, changed, now + 4 * 60 * 1000))
        verify(Logic.isCodexListReadDue(cache, changed, now + 5 * 60 * 1000))

        compare(Logic.dueResetDetails(["claude", "codex"], { codex: cache }, { codex: { resets: latest } }, now),
                ["claude"])
    }

    function test_codexListSuppliesExpirationsOnlyWhileItAgrees() {
        const list = { available_count: 2, expirations: [iso(hour), iso(5 * hour)], account: "a1" }
        const cache = Logic.updatedResetCache(
            "codex", null,
            { resets: { available_count: 2, account: "a1" }, reset_detail: { source: "codex_list", resets: list } },
            true, now)
        compare(cache.account, "a1")
        const agreeing = Logic.resolvedResets("codex", { resets: { available_count: 2, expirations: [], account: "a1" } }, cache)
        compare(agreeing.expirations.length, 2)
        const disagreeing = Logic.resolvedResets("codex", { resets: { available_count: 1, expirations: [], account: "a1" } }, cache)
        compare(disagreeing.expirations, [])
        const otherAccount = Logic.resolvedResets("codex", { resets: { available_count: 2, expirations: [], account: "b2" } }, cache)
        compare(otherAccount.expirations, [])

        // A failed read keeps the last list for the same account.
        const failed = Logic.updatedResetCache(
            "codex", cache,
            { resets: { available_count: 2, account: "a1" }, reset_detail: { source: "codex_list", resets: null } },
            true, now + hour)
        compare(failed.list, list)
        compare(failed.checkedAt, now + hour)
    }

    function test_activeResetsDropExpiredOnes() {
        const active = Logic.activeResets({ available_count: 3, expirations: [iso(-hour), iso(10 * hour)] }, now)
        compare(active.count, 2)
        compare(active.expirations.length, 1)
        compare(active.unknown, 1)
        verify(active.expiringSoon)
        verify(!Logic.activeResets({ available_count: 1, expirations: [iso(30 * hour)] }, now).expiringSoon)
        compare(Logic.activeResets(null, now), null)
    }

    function test_countdownParts() {
        compare(Logic.countdown(now + 26 * hour, now), { days: 1, hours: 2, minutes: 1 })
        compare(Logic.countdown(now + 4 * hour + 12 * 60000, now), { days: 0, hours: 4, minutes: 12 })
        compare(Logic.countdown(now + 30 * 1000, now), { days: 0, hours: 0, minutes: 1 })
        compare(Logic.countdown(now - 1, now), null)
    }

    function test_atRiskOnlyBeforeTheReset() {
        const window = { kind: "session", used_percent: 60, resets_at: iso(hour), exhausts_at: iso(30 * 60000) }
        verify(Logic.isAtRisk(window, now))
        verify(!Logic.isAtRisk(window, now + 2 * hour))
        verify(!Logic.isAtRisk({ resets_at: iso(hour) }, now))
    }

    function test_panelFallsBackToTheDefaultMetric() {
        const provider = {
            windows: [{ kind: "weekly", used_percent: 30, resets_at: iso(hour) }],
            available_metrics: ["weekly"]
        }
        const readings = Logic.panelReadings(provider, ["session"], "weekly", "remaining", now)
        compare(readings.length, 1)
        compare(readings[0].metric, "weekly")
        compare(readings[0].value, 70)

        const both = Logic.panelReadings({
            windows: [
                { kind: "session", used_percent: 10 },
                { kind: "weekly", used_percent: 20 }
            ],
            available_metrics: ["session", "weekly"]
        }, ["session", "weekly"], "weekly", "used", now)
        compare(both.map(item => item.value), [10, 20])
        compare(Logic.panelReadings(null, ["weekly"], "weekly", "used", now), [])
    }

    function test_readingsForMoneyCreditsAndResets() {
        const provider = {
            windows: [],
            billing_usage: { kind: "bounded_spend", used_amount: 12, limit_amount: 50, currency_code: "EUR" },
            resets: { available_count: 2, expirations: [] }
        }
        compare(Logic.reading(provider, "extra_usage", "remaining", now).value, 38)
        compare(Logic.reading(provider, "extra_usage", "used", now).currency, "EUR")
        compare(Logic.reading(provider, "resets", "used", now).value, 2)
        const codex = { billing_usage: { kind: "flex_credit_balance", remaining_credits: 820, usd_value: 32.8 } }
        compare(Logic.reading(codex, "credits", "remaining", now).usd, 32.8)
        compare(Logic.currencySymbol("eur"), "€")
        compare(Logic.currencySymbol("PLN"), "zł")
        compare(Logic.currencySymbol("SEK"), "SEK ")
    }

    function test_unknownPanelStylesFallBackToNumbers() {
        compare(Logic.panelStyle("numbers"), "numbers")
        compare(Logic.panelStyle("bars"), "bars")
        compare(Logic.panelStyle("rings"), "rings")
        compare(Logic.panelStyle("lines", true), "lines")
        compare(Logic.panelStyle("lines", false), "numbers")
        compare(Logic.panelStyle("chart", true), "chart")
        compare(Logic.panelStyle("chart", false), "numbers")
        verify(Logic.hasPanelChart("chart") && Logic.hasPanelChart("lines"))
        verify(!Logic.hasPanelChart("bars"))
        compare(Logic.panelStyle("pie"), "numbers")
        compare(Logic.panelStyle(undefined), "numbers")
    }

    function test_historyMinutesStayInRange() {
        compare(Logic.historyMinutes(90), 90)
        compare(Logic.historyMinutes(2), 2)
        compare(Logic.historyMinutes(1), 2)
        compare(Logic.historyMinutes(999999), 7 * 24 * 60)
        compare(Logic.historyMinutes(undefined), 10)
        compare(Logic.numberFromText("1.440 min", 5), 1440)
        compare(Logic.numberFromText("min", 5), 5)
    }

    function test_chartPointsFitTheChosenPeriod() {
        const at = minutes => (now + minutes * 60000) / 1000
        const readings = [[at(-90), 0], [at(-30), 60], [at(0), 20]]
        const start = now - hour
        compare(Logic.chartPoints(readings, start, now, "used"),
                [{ x: 0, y: 0.3 }, { x: 0.5, y: 0.6 }, { x: 1, y: 0.2 }])
        compare(Logic.chartPoints(readings, start, now, "remaining")[2], { x: 1, y: 0.8 })
        // A line that starts inside the period isn't stretched to its edge.
        compare(Logic.chartPoints(readings.slice(1), start, now, "used").length, 2)
        // The last reading holds until the end, even from before the period.
        compare(Logic.chartPoints([[at(-90), 5]], start, now, "used"), [{ x: 0, y: 0.05 }, { x: 1, y: 0.05 }])
        compare(Logic.chartPoints([[at(-30), 5]], start, now, "used"), [{ x: 0.5, y: 0.05 }, { x: 1, y: 0.05 }])
        compare(Logic.chartPoints([], start, now, "used"), [])
    }

    function test_consumptionShowsPeaksWhereALimitWasUsed() {
        const at = minutes => (now + minutes * 60000) / 1000
        const used = (readings, minutes, count) =>
            Logic.consumptionPoints(readings, now, minutes, count).map(point => Math.round(point.y * 100) / 100)
        // 10% in one slice, 5% in another, and a reset that isn't use.
        compare(used([[at(-60), 0], [at(-40), 0], [at(-30), 10], [at(-20), 10], [at(-10), 2], [at(0), 7]], 60, 6),
                [0, 0, 1, 0, 0, 0.5])
        // Two readings far apart share what was used over the time between.
        compare(used([[at(-30), 0], [at(0), 9]], 60, 6), [0, 0, 0, 1, 1, 1])
        // Use from before the period counts only for its part inside.
        compare(used([[at(-120), 0], [at(-50), 7], [at(-40), 9]], 60, 6), [0.5, 1, 0, 0, 0, 0])
        compare(used([[at(-5), 40]], 60, 3), [0, 0, 0])
        compare(Logic.consumptionPoints([], now, 60, 6), [])
        compare(Logic.consumptionPoints([[at(-5), 40]], now, 60, 3).map(point => point.x), [0, 0.5, 1])
        compare(Logic.historyMinutes(undefined, 300), 300)
    }

    function test_chartHeightStaysInRange() {
        compare(Logic.chartHeight(75), 75)
        compare(Logic.chartHeight(5), 20)
        compare(Logic.chartHeight(400), 100)
        compare(Logic.chartHeight(undefined), 90)
        compare(Logic.numberFromText("85% do painel", 90), 85)
    }

    function test_chartWidthStaysInRange() {
        compare(Logic.chartWidth(250), 250)
        compare(Logic.chartWidth(1), 30)
        compare(Logic.chartWidth(5000), 800)
        compare(Logic.chartWidth(undefined), 100)
    }

    function test_limitResetNeedsARunningWindow() {
        const reset = new Date(now + hour).toISOString()
        const provider = (kind, resetsAt) => ({ windows: [{ kind: kind, resets_at: resetsAt }] })
        for (const [kind, other] of [["session", "weekly"], ["weekly", "session"]]) {
            compare(Logic.limitResetAt(provider(kind, reset), kind, now), Date.parse(reset))
            verify(isNaN(Logic.limitResetAt(provider(kind, reset), kind, now + hour)))
            verify(isNaN(Logic.limitResetAt(provider(kind, null), kind, now)))
            verify(isNaN(Logic.limitResetAt(provider(other, reset), kind, now)))
            verify(isNaN(Logic.limitResetAt(null, kind, now)))
        }
        compare(Logic.countdown(NaN, now), null)
    }

    function test_unknownIconPositionsFallBackToTheLeft() {
        for (const position of ["left", "right", "top", "bottom"])
            compare(Logic.iconPosition(position), position)
        compare(Logic.iconPosition("center"), "left")
        compare(Logic.iconPosition(undefined), "left")
    }

    function test_namesStayWithTheIconUnlessPlaced() {
        compare(Logic.namePosition("icon", "bottom"), "bottom")
        compare(Logic.namePosition(undefined, "right"), "right")
        compare(Logic.namePosition("icon", undefined), "left")
        compare(Logic.namePosition("top", "bottom"), "top")
    }

    function test_verticalPanelsStackBesideTheChart() {
        compare(["left", "right", "top", "bottom"].map(side => Logic.chartSide(side, true)),
                ["top", "bottom", "top", "bottom"])
        compare(Logic.chartSide("right", false), "right")
    }

    function test_panelChartColorsCanBeChosen() {
        const blue = Qt.color("#3daee9"), red = Qt.color("#da4453")
        compare(Logic.customColor("#12aBef"), "#12aBef")
        for (const invalid of ["", undefined, "red", "#fff", "#80ffffff"])
            compare(Logic.customColor(invalid), "")
        compare(Logic.peakColor("#00ff00", "normal", blue, true), "#00ff00")
        compare(Logic.peakColor("#00ff00", "critical", red, true), red)
        compare(Logic.peakColor("", "normal", blue, true), Logic.seriesColor(4, true))
        const chosen = { session: "#00ff00", weekly: "" }
        compare(Logic.limitColor("session", 0, chosen, true), "#00ff00")
        compare(Logic.limitColor("weekly", 1, chosen, false), Logic.seriesColor(1, false))
        compare(Logic.limitColor("sonnet", 2, chosen, false), Logic.seriesColor(2, false))
    }

    function test_theLinesColorsAreRecognized() {
        for (const taken of ["#3daee9", "#257de0", "#00b894", "#27ae60"])
            verify(Logic.isLimitColor(Qt.color(taken)))
        for (const free of ["#cc5e3d", "#da4453", "#808080"])
            verify(!Logic.isLimitColor(Qt.color(free)))
    }

    function test_theSessionAndTheWeekHaveTheSameColorsForEveryTool() {
        for (const provider of Catalog.providers) {
            const ids = provider.metrics.map(metric => metric.id)
            const series = ids.map(id => Logic.limitSeries(provider.provider_id, id))
            compare(new Set(series).size, ids.length)
            if (ids.includes("session"))
                compare(series[ids.indexOf("session")], 0)
            if (ids.includes("weekly"))
                compare(series[ids.indexOf("weekly")], 1)
        }
        compare(Logic.limitSeries("cursor", "total_usage"), 0)
        compare(Logic.limitSeries("zai", "daily"), 2)
    }

    function test_thePanelChartFollowsTheSessionAndTheWeek() {
        const window = kind => ({ kind: kind, used_percent: kind === "weekly" ? 70 : 20 })
        const live = { windows: [window("weekly"), window("sonnet"), window("session")] }
        // Whatever the panel's numbers are.
        const limits = Logic.chartLimits(live, {}, [{ type: "percentage", metric: "sonnet" }])
        compare(limits, ["session", "weekly"])
        compare(Logic.highestUsed(live, limits), 70)
        compare(Logic.highestUsed(null, limits), 0)
        compare(Logic.shownLimits(limits, true, false), ["session"])
        compare(Logic.shownLimits(limits, false, true), ["weekly"])

        // Without either, the first percentage in the panel goes with the session.
        const cursor = Logic.chartLimits(
            { windows: [window("total_usage")] }, {},
            [{ type: "money", metric: "extra_usage" }, { type: "percentage", metric: "total_usage" }])
        compare(cursor, ["total_usage"])
        compare(Logic.shownLimits(cursor, true, false), cursor)
        compare(Logic.shownLimits(cursor, false, true), [])
    }

    function test_aWaitKeepsTheChartAndSigningOutRemovesIt() {
        const history = { session: [[1, 20]], weekly: [[1, 9]] }
        const limited = { failure_kind: "rate_limited", windows: [] }
        compare(Logic.chartLimits(limited, history, []), ["session", "weekly"])
        compare(Logic.chartLimits(limited, undefined, []), [])
        compare(Logic.chartLimits({ failure_kind: "authentication", windows: [] }, history, []), [])
        compare(Logic.chartLimits(null, history, []), [])
    }

    function test_tokensBecomePeaks() {
        const seconds = minutes => (now + minutes * 60000) / 1000
        // Six ten-minute slices; the first answer is from before them.
        const points = Logic.tokenPoints(
            [[seconds(-200), 999], [seconds(-35), 100], [seconds(-34), 100], [seconds(-5), 100]], now, 60, 6)
        compare(points.map(point => point.y), [0, 0.5, 1, 0.5, 0.25, 0.5])
        compare([points[0].x, points[5].x], [0, 1])
        compare(Logic.tokenPoints([], now, 60, 3).map(point => point.y), [0, 0, 0])
    }

    function test_tokensAreCountedInMovedFolders() {
        compare(Logic.tokensCommand(["claude", "codex"], 60, {}),
                "python3 -m ai_stamina_kde --tokens=claude,codex --tokens-minutes=60")
        compare(Logic.tokensCommand(["codex"], 5, { CODEX_HOME: "/a b/it's $HOME" }),
                "env CODEX_HOME='/a b/it'\\''s $HOME' python3 -m ai_stamina_kde --tokens=codex --tokens-minutes=5")
    }

    function test_chartPointerReadsTheNearestReading() {
        const at = minutes => (now + minutes * 60000) / 1000
        const session = [[at(-90), 0], [at(-30), 60], [at(0), 20]]
        const weekly = [[at(-10), 40]]
        const start = now - hour
        const nearest = Logic.nearestReading([session, weekly], start, now, now - 12 * 60000)
        compare(nearest, now - 10 * 60000)
        compare(Logic.valueAt(weekly, nearest, "remaining"), 60)
        verify(isNaN(Logic.valueAt(weekly, now - 30 * 60000, "used")))
        compare(Logic.nearestReading([[]], start, now, now), -1)
    }

    function test_severityBands() {
        compare(Logic.severity(59.9), "normal")
        compare(Logic.severity(60), "warning")
        compare(Logic.severity(85), "critical")
    }
}
