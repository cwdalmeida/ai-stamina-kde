import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as Plasma5Support
import org.kde.kirigami as Kirigami
import "ProviderCatalog.js" as Catalog
import "Translations.js" as Translations
import "UsageLogic.js" as Logic

PlasmoidItem {
    id: root

    property var snapshot: ({
        "schema_version": 2,
        "catalog": Catalog.providers,
        "installed_provider_ids": [],
        "providers": []
    })
    property var providerStates: ({})
    property var lastGoodProviders: ({})
    property var cooldownUntil: ({})
    // Banked-reset details read at most hourly, held in memory only.
    property var resetCaches: ({})
    property var pendingResetDetails: ({})
    // The stored-login tag a Claude rate-limit wait started with. A new sign-in
    // changes it and ends the wait, as it starts a fresh budget.
    property var cooldownTags: ({})
    property bool hasData: false
    property string lastError: ""
    property date lastUpdate: new Date(0)
    property var updateInfo: null
    property string updateError: ""
    property bool updateChecking: false
    property bool refreshing: false
    // A settings change waiting for the running refresh, which saves the
    // shared reading with the settings it started with.
    property bool shareQueued: false
    // The line chart's readings by provider and metric, as the helper keeps
    // them, and a deletion waiting for the refresh that may still save them.
    property var history: ({})
    // Tokens used lately on this computer, by provider, in memory only. Null
    // until the first count; a provider without one has no local files.
    property var tokens: null
    // Where Claude Code and Codex keep their files, when it's not the usual place.
    property var toolFolders: ({})
    property bool historyRemovalQueued: false
    // Countdowns and forecasts are re-evaluated against this clock.
    property double now: Date.now()

    // The widget's own copy. Plasma's lists show the one install.sh adds to the
    // icon theme, which metadata.json names.
    readonly property string widgetIcon: Qt.resolvedUrl("../images/ai-stamina.png")
    readonly property string version: "0.3.0"
    readonly property string language: Translations.resolved(
        Plasmoid.configuration.language, Qt.locale().uiLanguages
    )
    readonly property int refreshInterval: normalizedRefresh(
        Plasmoid.configuration.refreshInterval || 300
    )
    readonly property string usageMode:
        Plasmoid.configuration.usageMode === "used" ? "used" : "remaining"
    readonly property bool usageHistory: Plasmoid.configuration.usageHistory === true
    readonly property int historyMinutes: Logic.historyMinutes(Plasmoid.configuration.historyMinutes)
    readonly property int panelMinutes: Logic.historyMinutes(
        Plasmoid.configuration.panelMinutes, Logic.DEFAULT_PANEL_MINUTES
    )
    readonly property string iconPosition: Logic.iconPosition(Plasmoid.configuration.iconPosition)
    readonly property string namePosition: Logic.namePosition(
        Plasmoid.configuration.namePosition, Plasmoid.configuration.iconPosition
    )
    readonly property bool showIcons: Plasmoid.configuration.showIcons !== false
    readonly property bool showNames: Plasmoid.configuration.showNames === true
    readonly property bool showSessionReset: Plasmoid.configuration.showSessionReset === true
    readonly property bool showWeeklyReset: Plasmoid.configuration.showWeeklyReset === true
    readonly property string peakColor: Logic.customColor(Plasmoid.configuration.peakColor)
    // The colors chosen for limits, here and in the popup's line chart.
    readonly property var limitColors: ({
        "session": Plasmoid.configuration.levelColor,
        "weekly": Plasmoid.configuration.weeklyColor
    })
    readonly property bool showTokens: Plasmoid.configuration.showTokens !== false
    readonly property bool showSession: Plasmoid.configuration.showSession !== false
    readonly property bool showWeekly: Plasmoid.configuration.showWeekly !== false
    readonly property int chartWidth: Logic.chartWidth(Plasmoid.configuration.chartWidth)
    readonly property int chartHeight: Logic.chartHeight(Plasmoid.configuration.chartHeight)
    readonly property string panelStyle: Logic.panelStyle(
        Plasmoid.configuration.panelStyle, root.usageHistory
    )
    readonly property bool usageSharing: Plasmoid.configuration.usageSharing === true
    readonly property var providerOrder: Logic.normalizedOrder(
        Logic.parseJson(Plasmoid.configuration.providerOrder, [])
    )
    readonly property var trackedProviders: Logic.knownIds(
        Logic.parseJson(Plasmoid.configuration.trackedProviders, Catalog.providerIds())
    )
    readonly property var panelProviders: Logic.knownIds(
        Logic.parseJson(Plasmoid.configuration.panelProviders, ["claude", "codex"])
    )
    readonly property var configuredMetrics: {
        const parsed = Logic.parseJson(Plasmoid.configuration.providerMetrics, null)
        return parsed && typeof parsed === "object" && !Array.isArray(parsed)
            ? parsed : {"claude": ["weekly"], "codex": ["weekly"]}
    }
    readonly property var installedProviderIds: root.snapshot.installed_provider_ids || []
    readonly property var visibleProviders: {
        const result = []
        for (const providerId of root.providerOrder) {
            if (root.installedProviderIds.indexOf(providerId) >= 0
                    && root.trackedProviders.indexOf(providerId) >= 0
                    && root.providerStates[providerId]) {
                result.push(root.providerStates[providerId])
            }
        }
        return result
    }
    readonly property var compactGroups: {
        const result = []
        for (const providerId of root.providerOrder) {
            if (root.panelProviders.indexOf(providerId) < 0
                    || root.trackedProviders.indexOf(providerId) < 0
                    || (root.hasData && root.installedProviderIds.indexOf(providerId) < 0)) {
                continue
            }
            const metrics = root.selectedMetrics(providerId)
            if (metrics.length === 0)
                continue
            const descriptor = Catalog.byId(providerId)
            const provider = root.providerStates[providerId] || null
            result.push({
                provider_id: providerId,
                descriptor: descriptor,
                provider: provider,
                stale: !!provider && provider.status === "stale",
                readings: Logic.panelReadings(
                    provider,
                    metrics,
                    descriptor.default_metric,
                    root.usageMode,
                    root.now
                )
            })
        }
        return result
    }

    // The tools in the panel whose tokens its charts show, as text so that it
    // only changes when they do.
    readonly property string tokenProviders: root.hasData && root.showTokens && Logic.hasPanelChart(root.panelStyle)
        ? root.compactGroups.map(group => group.provider_id)
            .filter(providerId => Logic.TOKEN_PROVIDERS.indexOf(providerId) >= 0).join(",")
        : ""

    // These stand in for KDE's functions of the same names here and in every
    // component inside, so texts follow the widget's Language setting.
    function i18n(message, ...args) {
        return Translations.text(root.language, message, args)
    }

    function i18nc(context, message, ...args) {
        return Translations.text(root.language, message, args)
    }

    function i18ncp(context, singular, plural, ...args) {
        return Translations.plural(root.language, singular, plural, args)
    }

    function normalizedRefresh(value) {
        const choices = [60, 300, 900, 1800, 3600]
        let closest = choices[0]
        for (const choice of choices) {
            if (Math.abs(choice - value) < Math.abs(closest - value))
                closest = choice
        }
        return closest
    }

    function selectedMetrics(providerId) {
        const configured = root.configuredMetrics[providerId]
        if (!Array.isArray(configured))
            return []
        return configured.filter(metricId => Catalog.metric(providerId, metricId) !== null)
    }

    function metricTitle(providerId, metricId) {
        const metric = Catalog.metric(providerId, metricId)
        return metric ? root.i18n(metric.title) : metricId
    }

    function metricShortLabel(providerId, metricId) {
        const metric = Catalog.metric(providerId, metricId)
        return metric ? Translations.shortLabel(root.language, metric.short_label) : ""
    }

    // The helper's messages come in English.
    function helperText(message) {
        return Translations.helperMessage(root.language, message || "")
    }

    function providerIconSource(providerId) {
        const descriptor = Catalog.byId(providerId)
        return descriptor ? Qt.resolvedUrl("../images/" + descriptor.icon) : "speedometer"
    }

    // MARK: - Presentation shared by the panel, popup, and tooltip

    function barColor(rawUsed) {
        const severity = Logic.severity(rawUsed)
        if (severity === "critical")
            return Kirigami.Theme.negativeTextColor
        if (severity === "warning")
            return Kirigami.Theme.neutralTextColor
        return Kirigami.Theme.highlightColor
    }

    function valueColor(rawUsed) {
        const severity = Logic.severity(rawUsed)
        if (severity === "critical")
            return Kirigami.Theme.negativeTextColor
        if (severity === "warning")
            return Kirigami.Theme.neutralTextColor
        return Kirigami.Theme.textColor
    }

    function formatPercent(value, precise) {
        const rounded = precise ? Math.round(value * 10) / 10 : Math.round(value)
        const decimals = rounded % 1 === 0 ? 0 : 1
        return i18nc("@label percentage", "%1%", Number(rounded).toLocaleString(Qt.locale(), "f", decimals))
    }

    function formatMoney(amount, currency) {
        return Number(amount || 0).toLocaleCurrencyString(Qt.locale(), Logic.currencySymbol(currency))
    }

    function formatCount(value) {
        return Number(value || 0).toLocaleString(Qt.locale(), "f", 0)
    }

    function countdownText(targetMs) {
        const parts = Logic.countdown(targetMs, root.now)
        if (!parts)
            return ""
        if (parts.days > 0)
            return parts.hours > 0
                ? i18nc("@label duration", "%1d %2h", parts.days, parts.hours)
                : i18nc("@label duration", "%1d", parts.days)
        if (parts.hours > 0)
            return i18nc("@label duration", "%1h %2m", parts.hours, parts.minutes)
        return i18nc("@label duration", "%1m", parts.minutes)
    }

    // The panel has little room, so minutes are "m" in every language.
    function panelCountdownText(targetMs) {
        const parts = Logic.countdown(targetMs, root.now)
        if (!parts || parts.days > 0)
            return root.countdownText(targetMs)
        return (parts.hours > 0 ? parts.hours + "h " : "") + parts.minutes + "m"
    }

    function readingText(reading) {
        if (!reading)
            return "—"
        if (reading.type === "percentage")
            return root.formatPercent(reading.value, false)
        if (reading.type === "money")
            return root.formatMoney(reading.value, reading.currency)
        if (reading.type === "credits")
            return root.formatMoney(reading.usd, "USD")
        if (reading.type === "resets")
            return i18nc("@label banked usage-limit resets in the panel", "↻%1", reading.value)
        return "—"
    }

    // A moment on the line chart's time axis.
    function chartTime(ms) {
        const date = new Date(ms)
        const time = Qt.formatTime(date, Qt.locale().timeFormat(Locale.ShortFormat))
        return root.historyMinutes > 24 * 60
            ? i18nc("@label weekday and time", "%1 %2", date.toLocaleDateString(Qt.locale(root.language), "ddd"), time)
            : time
    }

    function minutesText(minutes) {
        return i18nc("@label minutes", "%1 min", Number(minutes).toLocaleString(Qt.locale(), "f", 0))
    }

    function retryText(iso) {
        const target = Date.parse(iso)
        if (!isFinite(target))
            return ""
        const left = root.countdownText(target)
        return left ? i18nc("@info", "Retry in %1.", left) : i18nc("@info", "Ready to retry.")
    }

    // MARK: - Refresh

    function activeProviderIds() {
        const nowMs = Date.now()
        const result = []
        for (const providerId of root.providerOrder) {
            if (root.trackedProviders.indexOf(providerId) < 0)
                continue
            if (root.hasData && root.installedProviderIds.indexOf(providerId) < 0)
                continue
            // Anthropic budgets the usage endpoint per account, so a cooldown
            // holds for manual refreshes too.
            if (Number(root.cooldownUntil[providerId] || 0) > nowMs)
                continue
            result.push(providerId)
        }
        return result
    }

    function refresh() {
        const providerIds = activeProviderIds()
        const tagged = root.trackedProviders.indexOf("claude") >= 0 ? ["claude"] : []
        const waitingForLogin = tagged.some(
            providerId => Number(root.cooldownUntil[providerId] || 0) > Date.now()
        )
        if (root.hasData && providerIds.length === 0 && !waitingForLogin) {
            // Nothing to read now, as during a rate-limit wait. Saving the
            // shared reading again still tells other apps the widget runs.
            if (root.usageSharing)
                root.syncShare()
            return
        }
        const details = Logic.dueResetDetails(
            providerIds,
            root.resetCaches,
            root.providerStates,
            Date.now()
        )
        let command = "python3 -m ai_stamina_kde --json --pace --providers=" + providerIds.join(",")
        if (details.length > 0)
            command += " --reset-details=" + details.join(",")
        if (tagged.length > 0)
            command += " --login-tags=" + tagged.join(",")
        if (root.usageSharing)
            command += " --share" + root.shareArguments()
        if (root.usageHistory)
            command += " --history"
        const pending = Object.assign({}, root.pendingResetDetails)
        pending[command] = details
        root.pendingResetDetails = pending
        root.refreshing = true
        usageSource.connectSource(command)
    }

    function applySnapshot(payload, requestedDetails) {
        if (!payload || payload.schema_version !== 2)
            throw new Error("Unsupported helper schema")
        const nowMs = Date.now()
        const states = Object.assign({}, root.providerStates)
        const goods = Object.assign({}, root.lastGoodProviders)
        const cooldowns = Object.assign({}, root.cooldownUntil)
        const caches = Object.assign({}, root.resetCaches)
        const cooldownTags = Object.assign({}, root.cooldownTags)
        const tags = payload.login_tags || {}

        for (const result of payload.providers || []) {
            const current = Object.assign({}, result)
            const providerId = current.provider_id
            // A held result was saved before the wait, or read by Claude Code
            // itself: the helper asked for nothing.
            if (!current.held) {
                caches[providerId] = Logic.updatedResetCache(
                    providerId,
                    caches[providerId],
                    current,
                    requestedDetails.indexOf(providerId) >= 0,
                    nowMs
                )
            }
            // The wait applies to manual refreshes too; a new sign-in ends it.
            delete cooldowns[providerId]
            delete cooldownTags[providerId]
            const nextRead = Logic.nextReadMs(current, payload.waits, nowMs)
            if (nextRead > nowMs) {
                cooldowns[providerId] = nextRead
                if (tags[providerId])
                    cooldownTags[providerId] = tags[providerId]
            }
            if (current.status === "ok") {
                current.resets = Logic.resolvedResets(providerId, current, caches[providerId])
                const metrics = (current.available_metrics || []).slice()
                if (current.resets && metrics.indexOf("resets") < 0)
                    metrics.push("resets")
                current.available_metrics = metrics
                current.stale = false
                states[providerId] = current
                goods[providerId] = current
                continue
            }
            if (current.status === "stale") {
                // The last reading and the failure after it, both saved.
                current.stale = true
                states[providerId] = current
                goods[providerId] = current
                continue
            }
            if (nextRead > 0)
                current.retry_at = new Date(nextRead).toISOString()
            const preserves = current.failure_kind === "transient"
                || current.failure_kind === "rate_limited"
                || current.failure_kind === "invalid_response"
            if (preserves && goods[providerId]) {
                states[providerId] = Object.assign({}, goods[providerId], {
                    status: "stale",
                    stale: true,
                    failure_kind: current.failure_kind,
                    error_message: current.error_message,
                    retry_at: current.retry_at
                })
            } else {
                current.stale = false
                states[providerId] = current
                if (!preserves)
                    delete goods[providerId]
            }
        }

        const waits = Logic.cooldownsAfterLoginChanges(cooldowns, cooldownTags, tags, nowMs)

        root.providerStates = states
        root.lastGoodProviders = goods
        root.cooldownUntil = waits.cooldowns
        root.cooldownTags = waits.cooldownTags
        root.resetCaches = caches
        root.snapshot = {
            schema_version: 2,
            generated_at: payload.generated_at,
            catalog: payload.catalog && payload.catalog.length ? payload.catalog : Catalog.providers,
            installed_provider_ids: payload.installed_provider_ids || [],
            providers: payload.providers || []
        }
        if (payload.history && root.usageHistory)
            root.history = payload.history
        root.toolFolders = payload.folders || {}
        root.hasData = true
        root.lastError = ""
        root.lastUpdate = new Date()
        root.now = Date.now()
        if (waits.lifted.length > 0)
            Qt.callLater(root.refresh)
    }

    // Counts the tokens in the tools' files, which costs no request, so the
    // chart follows them between refreshes.
    function readTokens() {
        if (root.tokenProviders !== "" && tokenSource.connectedSources.length === 0)
            tokenSource.connectSource(
                Logic.tokensCommand(root.tokenProviders.split(","), root.panelMinutes, root.toolFolders))
    }

    // MARK: - Sharing

    // The settings the helper saves the shared reading with. Readings never go
    // on a command line, which other accounts can see: the helper carries them
    // in the file itself.
    function shareArguments() {
        const order = root.providerOrder.filter(
            providerId => root.trackedProviders.indexOf(providerId) >= 0
        )
        const panel = []
        for (const providerId of order) {
            if (root.panelProviders.indexOf(providerId) < 0)
                continue
            const metrics = root.selectedMetrics(providerId)
            if (metrics.length > 0)
                panel.push(providerId + ":" + metrics.join("+"))
        }
        return " --share-order=" + order.join(",")
            + " --share-panel=" + panel.join(",")
            + " --share-mode=" + (root.usageMode === "used" ? "used" : "left")
            + " --share-interval=" + root.refreshInterval
    }

    // Saves the last reading again under the current settings, or removes it
    // when sharing is off. Neither reads a login or uses the network.
    function syncShare() {
        if (root.refreshing) {
            root.shareQueued = true
            return
        }
        shareSource.connectSource(root.usageSharing
            ? "python3 -m ai_stamina_kde --share-only" + root.shareArguments()
            : "python3 -m ai_stamina_kde --share-remove")
    }

    function removeHistory() {
        root.history = {}
        root.historyRemovalQueued = root.refreshing
        if (!root.refreshing)
            shareSource.connectSource("python3 -m ai_stamina_kde --history-remove")
    }

    function setUsageMode(mode) {
        Plasmoid.configuration.usageMode = mode === "used" ? "used" : "remaining"
    }

    function checkForUpdates() {
        root.updateChecking = true
        root.updateError = ""
        updateSource.connectSource("python3 -m ai_stamina_kde --check-update")
    }

    function openUpdate() {
        const url = root.updateInfo && root.updateInfo.release_url
            ? root.updateInfo.release_url
            : "https://github.com/cwdalmeida/ai-stamina-kde/releases"
        Qt.openUrlExternally(url)
    }

    function migrateConfiguration() {
        const version = Number(Plasmoid.configuration.configSchemaVersion || 2)
        if (version >= 3)
            return
        const stored = Logic.parseJson(Plasmoid.configuration.trackedProviders, null)
        if (Array.isArray(stored)) {
            const migrated = Logic.migratedTracked(stored, version)
            if (JSON.stringify(migrated) !== JSON.stringify(stored))
                Plasmoid.configuration.trackedProviders = JSON.stringify(migrated)
        }
        Plasmoid.configuration.configSchemaVersion = 3
    }

    Plasma5Support.DataSource {
        id: usageSource
        engine: "executable"
        connectedSources: []
        onNewData: (source, data) => {
            usageSource.disconnectSource(source)
            const pending = Object.assign({}, root.pendingResetDetails)
            const requested = pending[source] || []
            delete pending[source]
            root.pendingResetDetails = pending
            root.refreshing = usageSource.connectedSources.length > 0
            const code = data["exit code"]
            const output = (data["stdout"] || "").toString()
            if (code === 0 && output.trim().length > 0) {
                try {
                    root.applySnapshot(JSON.parse(output), requested)
                } catch (error) {
                    root.lastError = i18n("Could not read the helper's output.")
                }
            } else {
                const errorText = (data["stderr"] || "").toString().trim()
                root.lastError = errorText.length > 0
                    ? errorText.split("\n").pop()
                    : i18n("The helper exited with code %1.", code)
            }
            if (root.shareQueued && !root.refreshing) {
                root.shareQueued = false
                root.syncShare()
            }
            if (root.historyRemovalQueued && !root.refreshing) {
                root.historyRemovalQueued = false
                if (!root.usageHistory)
                    root.removeHistory()
            }
        }
    }

    Plasma5Support.DataSource {
        id: tokenSource
        engine: "executable"
        connectedSources: []
        onNewData: (source, data) => {
            tokenSource.disconnectSource(source)
            // Without a count, the peaks follow the percentages instead.
            root.tokens = Logic.parseJson((data["stdout"] || "").toString(), {}).tokens || {}
            root.now = Date.now()
        }
    }

    Plasma5Support.DataSource {
        id: shareSource
        engine: "executable"
        connectedSources: []
        onNewData: (source, data) => shareSource.disconnectSource(source)
    }

    Plasma5Support.DataSource {
        id: updateSource
        engine: "executable"
        connectedSources: []
        onNewData: (source, data) => {
            updateSource.disconnectSource(source)
            root.updateChecking = false
            try {
                const payload = JSON.parse((data["stdout"] || "").toString())
                root.updateInfo = payload.update || null
                root.updateError = root.updateInfo && root.updateInfo.error
                    ? root.updateInfo.error : ""
            } catch (error) {
                root.updateError = i18n("Could not check for updates.")
            }
        }
    }

    Timer {
        interval: root.refreshInterval * 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }

    Timer {
        interval: 15 * 1000
        running: root.tokenProviders !== ""
        repeat: true
        triggeredOnStart: true
        onTriggered: root.readTokens()
    }

    Timer {
        interval: 30 * 1000
        running: true
        repeat: true
        onTriggered: root.now = Date.now()
    }

    Timer {
        interval: 24 * 60 * 60 * 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.checkForUpdates()
    }

    // Shares these readings with the widget's settings page, in memory only, so
    // the page never starts a second helper that could race this one or skip
    // a rate-limit wait. Triggering it refreshes.
    PlasmaCore.Action {
        id: statusChannel
        text: i18n("Refresh Now")
        visible: false
        property string summary: JSON.stringify({
            loaded: root.hasData,
            refreshing: root.refreshing,
            installed: root.installedProviderIds,
            states: root.providerStates
        })
        onTriggered: root.refresh()
    }

    Timer {
        id: firstRunSettingsTimer
        interval: 1200
        repeat: false
        onTriggered: Plasmoid.internalAction("configure").trigger()
    }

    Component.onCompleted: {
        Plasmoid.setInternalAction("aiStaminaStatus", statusChannel)
        root.migrateConfiguration()
        if (Plasmoid.configuration.refreshInterval !== root.refreshInterval)
            Plasmoid.configuration.refreshInterval = root.refreshInterval
        if (!Plasmoid.configuration.initialSetupComplete) {
            Plasmoid.configuration.initialSetupComplete = true
            firstRunSettingsTimer.start()
        }
        // A shared reading left by a session that ended with sharing on.
        if (!root.usageSharing)
            root.syncShare()
    }

    onTrackedProvidersChanged: root.refresh()
    onTokenProvidersChanged: root.readTokens()
    onPanelMinutesChanged: root.readTokens()
    onUsageSharingChanged: {
        if (root.usageSharing)
            root.refresh()
        else
            root.syncShare()
    }
    onUsageHistoryChanged: {
        if (root.usageHistory)
            root.refresh()
        else
            root.removeHistory()
    }
    onUsageModeChanged: if (root.usageSharing) Qt.callLater(root.syncShare)
    onProviderOrderChanged: if (root.usageSharing) Qt.callLater(root.syncShare)
    onPanelProvidersChanged: if (root.usageSharing) Qt.callLater(root.syncShare)
    onConfiguredMetricsChanged: if (root.usageSharing) Qt.callLater(root.syncShare)
    onRefreshIntervalChanged: if (root.usageSharing) Qt.callLater(root.syncShare)
    onExpandedChanged: {
        root.now = Date.now()
        if (root.expanded)
            root.refresh()
    }

    Plasmoid.icon: root.widgetIcon
    // Without the panel's own margins, a chart can use its whole height.
    Plasmoid.constraintHints: Plasmoid.CanFillArea
    Plasmoid.busy: !root.hasData && root.lastError === ""
    toolTipMainText: i18n("AI Stamina for KDE")
    toolTipSubText: {
        if (root.lastError !== "" && !root.hasData)
            return i18n("Error: %1", root.lastError)
        if (!root.hasData)
            return i18n("Loading…")
        if (root.compactGroups.length === 0)
            return i18n("No panel metrics selected.")
        const lines = []
        for (const group of root.compactGroups) {
            const values = group.readings.map(reading => {
                let text = root.metricTitle(group.provider_id, reading.metric)
                    + " " + root.readingText(reading)
                if (reading.atRisk)
                    text += " " + i18nc("@info:tooltip", "(runs out before it resets)")
                return text
            })
            let line = group.descriptor.display_name + ": "
                + (values.length > 0 ? values.join(" · ") : "—")
            if (group.stale)
                line += " " + i18nc("@info:tooltip", "(last reading)")
            lines.push(line)
        }
        return lines.join("\n")
    }

    compactRepresentation: CompactRepresentation {}
    fullRepresentation: FullRepresentation {}

    Plasmoid.contextualActions: [
        PlasmaCore.Action {
            text: i18n("Refresh Now")
            icon.name: "view-refresh"
            onTriggered: root.refresh()
        },
        PlasmaCore.Action {
            visible: !!root.updateInfo && root.updateInfo.update_available
            text: i18n("Update Available…")
            icon.name: "software-update-available"
            onTriggered: root.openUpdate()
        }
    ]
}
