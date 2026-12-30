import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kcmutils as KCM
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid
import "ProviderCatalog.js" as Catalog
import "Translations.js" as Translations
import "UsageLogic.js" as Logic

KCM.ScrollViewKCM {
    id: page

    property string cfg_trackedProviders: JSON.stringify(Catalog.providerIds())
    property string cfg_trackedProvidersDefault: JSON.stringify(Catalog.providerIds())
    property string cfg_panelProviders: "[\"claude\",\"codex\"]"
    property string cfg_panelProvidersDefault: "[\"claude\",\"codex\"]"
    property string cfg_providerMetrics: "{\"claude\":[\"weekly\"],\"codex\":[\"weekly\"]}"
    property string cfg_providerMetricsDefault: "{\"claude\":[\"weekly\"],\"codex\":[\"weekly\"]}"
    property string cfg_providerOrder: "[]"
    property string cfg_providerOrderDefault: "[]"

    readonly property string language: Translations.resolved(Plasmoid.configuration.language, Qt.locale().uiLanguages)
    readonly property var catalogModel: Catalog.providers
    // The widget's own readings, shared in memory. The page never runs a
    // second helper: it could race the widget's token refreshes or skip a
    // rate-limit wait.
    readonly property var statusChannel: Plasmoid.internalAction("aiStaminaStatus")
    readonly property var widgetStatus: Logic.parseJson(
        page.statusChannel ? page.statusChannel.summary : "", null
    )
    readonly property var installedProviderIds: page.widgetStatus ? page.widgetStatus.installed || [] : []
    readonly property var providerResults: page.widgetStatus ? page.widgetStatus.states || {} : ({})
    readonly property bool statusLoaded: !!page.widgetStatus && !!page.widgetStatus.loaded
    readonly property bool checkingProviders: !!page.widgetStatus && !!page.widgetStatus.refreshing

    // These stand in for KDE's functions of the same names here and in every
    // component inside, so texts follow the widget's Language setting.
    function i18n(message, ...args) {
        return Translations.text(page.language, message, args)
    }

    function i18nc(context, message, ...args) {
        return Translations.text(page.language, message, args)
    }

    // MARK: - Configuration

    function tracked() {
        return Logic.knownIds(Logic.parseJson(page.cfg_trackedProviders, Catalog.providerIds()))
    }

    function panel() {
        return Logic.knownIds(Logic.parseJson(page.cfg_panelProviders, ["claude", "codex"]))
    }

    function metrics() {
        const parsed = Logic.parseJson(page.cfg_providerMetrics, {})
        return parsed && typeof parsed === "object" && !Array.isArray(parsed) ? parsed : {}
    }

    function withMember(list, value, enabled) {
        const result = list.filter(item => item !== value)
        if (enabled)
            result.push(value)
        return result
    }

    function descriptor(providerId) {
        for (const item of page.catalogModel) {
            if (item.provider_id === providerId)
                return item
        }
        return Catalog.byId(providerId)
    }

    function setTracked(providerId, enabled) {
        page.cfg_trackedProviders = JSON.stringify(page.withMember(page.tracked(), providerId, enabled))
        if (!enabled)
            page.cfg_panelProviders = JSON.stringify(page.withMember(page.panel(), providerId, false))
    }

    function selectedMetrics(providerId) {
        const result = page.metrics()[providerId]
        return Array.isArray(result) ? result : []
    }

    function setPanel(providerId, enabled) {
        const selections = page.metrics()
        if (enabled) {
            page.cfg_trackedProviders = JSON.stringify(page.withMember(page.tracked(), providerId, true))
            if (!Array.isArray(selections[providerId]) || selections[providerId].length === 0) {
                selections[providerId] = [page.descriptor(providerId).default_metric]
                page.cfg_providerMetrics = JSON.stringify(selections)
            }
        }
        page.cfg_panelProviders = JSON.stringify(page.withMember(page.panel(), providerId, enabled))
    }

    function setMetric(providerId, metricId, enabled) {
        const selections = page.metrics()
        const order = (page.descriptor(providerId).metrics || []).map(metric => metric.id)
        const selected = page.withMember(page.selectedMetrics(providerId), metricId, enabled)
            .sort((left, right) => order.indexOf(left) - order.indexOf(right))
        if (selected.length > 0)
            selections[providerId] = selected
        else
            delete selections[providerId]
        page.cfg_providerMetrics = JSON.stringify(selections)
        if (enabled) {
            page.cfg_trackedProviders = JSON.stringify(page.withMember(page.tracked(), providerId, true))
            page.cfg_panelProviders = JSON.stringify(page.withMember(page.panel(), providerId, true))
        } else if (selected.length === 0) {
            page.cfg_panelProviders = JSON.stringify(page.withMember(page.panel(), providerId, false))
        }
    }

    // MARK: - Order

    function fillProviderModel() {
        providerModel.clear()
        for (const providerId of Logic.normalizedOrder(Logic.parseJson(page.cfg_providerOrder, [])))
            providerModel.append({ providerId: providerId })
    }

    function saveOrder() {
        const ids = []
        for (let index = 0; index < providerModel.count; index++)
            ids.push(providerModel.get(index).providerId)
        page.cfg_providerOrder = JSON.stringify(ids)
    }

    function moveProvider(fromIndex, toIndex) {
        if (toIndex < 0 || toIndex >= providerModel.count || fromIndex === toIndex)
            return
        providerModel.move(fromIndex, toIndex, 1)
        page.saveOrder()
    }

    // MARK: - Status

    function status(providerId) {
        const descriptor = page.descriptor(providerId)
        if (page.tracked().indexOf(providerId) < 0)
            return { text: i18nc("@info:status provider not tracked", "Off"), icon: "media-playback-pause-symbolic", tone: "muted", detail: "" }
        if (!page.statusLoaded)
            return { text: i18nc("@info:status", "Checking…"), icon: "chronometer", tone: "muted", detail: "" }
        if (page.installedProviderIds.indexOf(providerId) < 0) {
            return descriptor && descriptor.detected_by_credential
                ? { text: i18nc("@info:status", "No key found"), icon: "dialog-password", tone: "muted", detail: "" }
                : { text: i18nc("@info:status", "Not installed"), icon: "list-remove", tone: "muted", detail: "" }
        }
        const result = page.providerResults[providerId]
        const detail = Translations.helperMessage(page.language, result ? result.error_message || "" : "")
        if (!result)
            return { text: page.checkingProviders ? i18nc("@info:status", "Checking…") : i18nc("@info:status", "Waiting for usage"), icon: "chronometer", tone: "muted", detail: "" }
        if (result.status === "ok") {
            return {
                text: result.plan ? i18nc("@info:status", "Connected · %1", result.plan) : i18nc("@info:status", "Connected"),
                icon: "checkmark",
                tone: "positive",
                detail: ""
            }
        }
        if (result.status === "stale")
            return { text: i18nc("@info:status", "Showing the last reading"), icon: "data-warning", tone: "neutral", detail: detail }
        if (result.failure_kind === "authentication")
            return { text: i18nc("@info:status", "Not logged in"), icon: "user-offline-symbolic", tone: "neutral", detail: detail }
        if (result.failure_kind === "rate_limited")
            return { text: i18nc("@info:status", "Rate limited"), icon: "chronometer", tone: "neutral", detail: detail }
        return { text: i18nc("@info:status", "Temporarily unavailable"), icon: "data-warning", tone: "neutral", detail: detail }
    }

    function toneColor(tone) {
        if (tone === "positive")
            return Kirigami.Theme.positiveTextColor
        if (tone === "neutral")
            return Kirigami.Theme.neutralTextColor
        return Kirigami.Theme.disabledTextColor
    }

    function metricAvailable(providerId, metricId) {
        const result = page.providerResults[providerId]
        return !result || result.status !== "ok" || !Array.isArray(result.available_metrics)
            || result.available_metrics.indexOf(metricId) >= 0
            || (metricId === "resets" && (providerId === "claude" || providerId === "codex"))
    }

    function refreshProviders() {
        if (page.statusChannel)
            page.statusChannel.trigger()
    }

    Component.onCompleted: page.fillProviderModel()

    ListModel {
        id: providerModel
    }

    view: ListView {
        id: providerList

        readonly property real inset: Kirigami.Units.largeSpacing

        clip: true
        spacing: Kirigami.Units.smallSpacing
        flickableDirection: Flickable.VerticalFlick
        model: providerModel
        reuseItems: false

        moveDisplaced: Transition {
            YAnimator {
                duration: Kirigami.Units.longDuration
                easing.type: Easing.InOutQuad
            }
        }

        header: Item {
            width: providerList.width
            implicitHeight: headerColumn.implicitHeight
            // It grows while the page is first laid out, which would leave the
            // page opened a little below its top.
            onHeightChanged: if (opening.running) Qt.callLater(providerList.positionViewAtBeginning)

            Timer {
                id: opening
                interval: 500
                running: true
                onTriggered: providerList.positionViewAtBeginning()
            }

            ColumnLayout {
                id: headerColumn
                anchors {
                    left: parent.left
                    right: parent.right
                    leftMargin: providerList.inset
                    rightMargin: providerList.inset
                }
                spacing: Kirigami.Units.largeSpacing

                RowLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: Kirigami.Units.largeSpacing
                    spacing: Kirigami.Units.largeSpacing

                    QQC2.Label {
                        Layout.fillWidth: true
                        text: i18n("Track the tools you use, pick what the panel shows, and drag to set their order.")
                        wrapMode: Text.WordWrap
                        opacity: 0.7
                    }
                    QQC2.Button {
                        text: page.checkingProviders ? i18n("Checking…") : i18n("Check Again")
                        icon.name: "view-refresh"
                        enabled: !page.checkingProviders
                        onClicked: page.refreshProviders()
                    }
                }

                Item {
                    implicitHeight: 0
                }
            }
        }

        delegate: Item {
            id: rowContainer

            required property string providerId
            required property int index

            width: providerList.width
            implicitHeight: rowItem.implicitHeight

            QQC2.Control {
                id: rowItem
                x: providerList.inset
                width: rowContainer.width - providerList.inset * 2

                readonly property string providerId: rowContainer.providerId
                readonly property var entry: page.descriptor(rowItem.providerId)
                readonly property bool isTracked: page.tracked().indexOf(rowItem.providerId) >= 0
                readonly property bool inPanel: page.panel().indexOf(rowItem.providerId) >= 0
                readonly property var providerStatus: page.status(rowItem.providerId)

                hoverEnabled: true
                focusPolicy: Qt.TabFocus
                padding: Kirigami.Units.largeSpacing
                Accessible.name: rowItem.entry ? rowItem.entry.display_name : rowItem.providerId
                Accessible.description: i18n("Press Alt+Up or Alt+Down to change the order.")

                Keys.onPressed: (event) => {
                    if (!(event.modifiers & Qt.AltModifier))
                        return
                    if (event.key === Qt.Key_Up) {
                        page.moveProvider(rowContainer.index, rowContainer.index - 1)
                        event.accepted = true
                    } else if (event.key === Qt.Key_Down) {
                        page.moveProvider(rowContainer.index, rowContainer.index + 1)
                        event.accepted = true
                    }
                }

                background: Rectangle {
                    radius: Kirigami.Units.cornerRadius
                    color: dragHandle.dragActive
                        ? Qt.rgba(Kirigami.Theme.highlightColor.r, Kirigami.Theme.highlightColor.g, Kirigami.Theme.highlightColor.b, 0.15)
                        : Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, rowItem.hovered ? 0.07 : 0.045)
                    border.width: rowItem.visualFocus ? 1 : 0
                    border.color: Kirigami.Theme.focusColor
                }

                contentItem: ColumnLayout {
                    spacing: Kirigami.Units.smallSpacing

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Kirigami.Units.largeSpacing

                        Kirigami.ListItemDragHandle {
                            id: dragHandle
                            listItem: rowItem
                            listView: providerList
                            onMoveRequested: (oldIndex, newIndex) => providerModel.move(oldIndex, newIndex, 1)
                            onDropped: page.saveOrder()
                            QQC2.ToolTip.text: i18n("Drag to reorder")
                            QQC2.ToolTip.visible: dragHover.hovered && !dragActive
                            QQC2.ToolTip.delay: Kirigami.Units.toolTipDelay
                            Accessible.name: i18n("Drag to reorder")
                            // Recent Kirigami makes the handle a button with a
                            // text, which styles other than Breeze paint behind
                            // the icon. Older versions have no text to clear.
                            Component.onCompleted: {
                                if ("text" in dragHandle)
                                    dragHandle.text = ""
                            }

                            HoverHandler {
                                id: dragHover
                            }
                        }

                        Kirigami.Icon {
                            source: rowItem.entry ? Qt.resolvedUrl("../images/" + rowItem.entry.icon) : "speedometer"
                            Layout.preferredWidth: Kirigami.Units.iconSizes.medium
                            Layout.preferredHeight: Kirigami.Units.iconSizes.medium
                            isMask: true
                            color: Kirigami.Theme.textColor
                            opacity: rowItem.isTracked ? 1 : 0.5
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0

                            Kirigami.Heading {
                                Layout.fillWidth: true
                                level: 4
                                text: rowItem.entry ? rowItem.entry.display_name : rowItem.providerId
                                elide: Text.ElideRight
                            }
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: Kirigami.Units.smallSpacing / 2

                                Kirigami.Icon {
                                    source: rowItem.providerStatus.icon
                                    Layout.preferredWidth: Kirigami.Units.iconSizes.small
                                    Layout.preferredHeight: Kirigami.Units.iconSizes.small
                                    isMask: true
                                    color: page.toneColor(rowItem.providerStatus.tone)
                                }
                                QQC2.Label {
                                    Layout.fillWidth: true
                                    text: rowItem.providerStatus.detail !== ""
                                        ? i18nc("@info:status status and its reason", "%1 · %2", rowItem.providerStatus.text, rowItem.providerStatus.detail)
                                        : rowItem.providerStatus.text
                                    color: rowItem.providerStatus.tone === "muted" ? Kirigami.Theme.disabledTextColor : Kirigami.Theme.textColor
                                    font: Kirigami.Theme.smallFont
                                    elide: Text.ElideRight

                                    HoverHandler {
                                        id: statusHover
                                    }
                                    QQC2.ToolTip.text: rowItem.providerStatus.detail
                                    QQC2.ToolTip.visible: statusHover.hovered && rowItem.providerStatus.detail !== "" && truncated
                                    QQC2.ToolTip.delay: Kirigami.Units.toolTipDelay
                                }
                            }
                        }

                        QQC2.Switch {
                            text: i18nc("@option:check track this provider", "Track")
                            checked: rowItem.isTracked
                            onToggled: page.setTracked(rowItem.providerId, checked)
                        }
                        QQC2.Switch {
                            text: i18nc("@option:check show this provider in the panel", "Panel")
                            checked: rowItem.isTracked && rowItem.inPanel
                            onToggled: page.setPanel(rowItem.providerId, checked)
                        }
                    }

                    Flow {
                        Layout.fillWidth: true
                        Layout.leftMargin: dragHandle.width + Kirigami.Units.iconSizes.medium + Kirigami.Units.largeSpacing * 2
                        spacing: Kirigami.Units.smallSpacing

                        Repeater {
                            model: rowItem.entry ? rowItem.entry.metrics : []

                            delegate: QQC2.CheckBox {
                                id: metricCheck
                                required property var modelData
                                readonly property string title: i18n(metricCheck.modelData.title)
                                readonly property bool available: page.metricAvailable(rowItem.providerId, metricCheck.modelData.id)
                                text: metricCheck.title
                                opacity: metricCheck.available ? 1 : 0.6
                                checked: page.selectedMetrics(rowItem.providerId).indexOf(metricCheck.modelData.id) >= 0
                                onToggled: page.setMetric(rowItem.providerId, metricCheck.modelData.id, checked)
                                QQC2.ToolTip.text: metricCheck.available
                                    ? i18n("Show %1 in the panel", metricCheck.title)
                                    : i18n("This account doesn't report %1 right now.", metricCheck.title)
                                QQC2.ToolTip.visible: hovered
                                QQC2.ToolTip.delay: Kirigami.Units.toolTipDelay
                            }
                        }
                    }
                }
            }
        }

        footer: Item {
            width: providerList.width
            implicitHeight: privacyLabel.implicitHeight + Kirigami.Units.largeSpacing * 2

            QQC2.Label {
                id: privacyLabel
                anchors {
                    left: parent.left
                    right: parent.right
                    verticalCenter: parent.verticalCenter
                    leftMargin: providerList.inset
                    rightMargin: providerList.inset
                }
                text: i18n("Reads the logins your tools already saved on this computer and asks only each provider's own usage endpoint. No account or analytics.")
                wrapMode: Text.WordWrap
                opacity: 0.7
            }
        }
    }
}
