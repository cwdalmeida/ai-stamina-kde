import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami
import "UsageLogic.js" as Logic

MouseArea {
    id: compactRoot

    readonly property bool vertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical
    readonly property int markSize: Kirigami.Units.iconSizes.small
    readonly property bool darkSurface: Kirigami.ColorUtils.brightnessForColor(Kirigami.Theme.backgroundColor)
        === Kirigami.ColorUtils.Dark
    // In a horizontal panel both are settings; a vertical one is only as wide
    // as it is thick.
    readonly property real chartWidth: vertical
        ? Math.max(Kirigami.Units.gridUnit * 2, Math.min(width - Kirigami.Units.smallSpacing * 2, Kirigami.Units.gridUnit * 6))
        : root.chartWidth
    readonly property real chartHeight: vertical
        ? Kirigami.Units.iconSizes.smallMedium
        : Math.round(height * root.chartHeight / 100)

    implicitWidth: content.implicitWidth + Kirigami.Units.smallSpacing * 2
    // A chart follows this item's height in a horizontal panel, so it must not
    // set it too.
    implicitHeight: (vertical ? content.implicitHeight : Math.min(content.implicitHeight, Kirigami.Units.gridUnit * 2))
        + Kirigami.Units.smallSpacing
    Layout.minimumWidth: vertical ? -1 : implicitWidth
    Layout.preferredWidth: implicitWidth
    Layout.maximumWidth: vertical ? Number.POSITIVE_INFINITY : implicitWidth
    Layout.preferredHeight: implicitHeight
    Layout.fillWidth: vertical
    Layout.fillHeight: !vertical

    hoverEnabled: true
    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
    onClicked: (mouse) => {
        if (mouse.button === Qt.MiddleButton)
            root.refresh()
        else
            root.expanded = !root.expanded
    }

    GridLayout {
        id: content
        anchors.centerIn: parent
        columns: compactRoot.vertical ? 1 : Math.max(root.compactGroups.length, 1)
        rowSpacing: Kirigami.Units.smallSpacing
        columnSpacing: Kirigami.Units.largeSpacing

        RowLayout {
            visible: root.compactGroups.length === 0
            spacing: Kirigami.Units.smallSpacing

            Kirigami.Icon {
                source: "speedometer"
                Layout.preferredWidth: Kirigami.Units.iconSizes.smallMedium
                Layout.preferredHeight: Kirigami.Units.iconSizes.smallMedium
            }
            PlasmaComponents.Label {
                visible: !root.hasData
                text: "…"
                font.bold: true
            }
        }

        Repeater {
            model: root.compactGroups

            delegate: GridLayout {
                id: group
                required property var modelData
                readonly property bool showsLabels: group.modelData.readings.length > 1
                // One chart per tool keeps the panel short: its first percentage.
                readonly property var chartReading: Logic.hasPanelChart(root.panelStyle)
                    ? group.modelData.readings.find(item => item.type === "percentage") || null
                    : null
                // Tools without a percentage to chart keep their numbers.
                readonly property bool chartOnly: root.panelStyle === "chart" && group.chartReading !== null
                // A vertical panel has no room beside a chart, so left and right
                // become above and below.
                readonly property bool stacked: compactRoot.vertical
                    || root.iconPosition === "top" || root.iconPosition === "bottom"
                readonly property bool chartFirst: group.chartReading !== null
                    && (root.iconPosition === "right" || root.iconPosition === "bottom")
                // Above or below a chart, a smaller icon leaves it more height.
                readonly property int iconSize: group.stacked && !compactRoot.vertical && group.chartReading !== null
                    ? Kirigami.Units.iconSizes.small : Kirigami.Units.iconSizes.smallMedium
                columns: 2
                columnSpacing: group.chartOnly ? Kirigami.Units.smallSpacing : Kirigami.Units.largeSpacing
                rowSpacing: Kirigami.Units.smallSpacing / 2

                RowLayout {
                    id: heading
                    Layout.row: group.stacked && group.chartFirst ? 1 : 0
                    Layout.column: !group.stacked && group.chartFirst ? 1 : 0
                    Layout.alignment: Qt.AlignCenter
                    Layout.fillWidth: false
                    Layout.maximumWidth: compactRoot.vertical
                        ? compactRoot.width - Kirigami.Units.smallSpacing * 2 : Number.POSITIVE_INFINITY
                    spacing: Kirigami.Units.smallSpacing / 2

                    Kirigami.Icon {
                        source: root.providerIconSource(group.modelData.provider_id)
                        Layout.preferredWidth: group.iconSize
                        Layout.preferredHeight: group.iconSize
                        Layout.rightMargin: Kirigami.Units.smallSpacing / 2
                        isMask: true
                        color: Kirigami.Theme.textColor
                    }

                    // The name, and below it the time until the session resets.
                    // Beside a chart they read upwards, which saves most of
                    // their width. A long name shrinks to the panel's height.
                    Item {
                        id: name
                        readonly property bool upright: group.chartReading !== null && !group.stacked
                            && compactRoot.height >= Kirigami.Units.gridUnit * 3
                        readonly property real room: compactRoot.height - Kirigami.Units.smallSpacing
                        readonly property string resetText: root.showSessionReset
                            ? root.countdownText(Logic.sessionResetAt(group.modelData.provider, root.now)) : ""
                        readonly property bool showsReset: name.resetText !== ""
                        // Measured apart from the labels, whose own size depends on
                        // the room they get. Layouts round sizes, hence the slack.
                        readonly property real nameLength: root.showNames ? Math.ceil(nameMetrics.advanceWidth) + 2 : 0
                        readonly property real nameHeight: root.showNames ? Math.ceil(nameMetrics.height) : 0
                        readonly property real resetLength: name.showsReset ? Math.ceil(resetMetrics.advanceWidth) + 2 : 0
                        readonly property real resetHeight: name.showsReset ? Math.ceil(resetMetrics.height) : 0
                        // A thin panel has no height for two lines, and above or
                        // below a chart they would take too much of it.
                        readonly property bool oneLine: !compactRoot.vertical && !name.upright
                            && root.showNames && name.showsReset
                            && (group.stacked && group.chartReading !== null
                                ? compactRoot.height < Kirigami.Units.gridUnit * 4
                                : compactRoot.height < name.nameHeight + name.resetHeight)
                        readonly property real textLength: name.oneLine
                            ? name.nameLength + Kirigami.Units.smallSpacing + name.resetLength
                            : Math.max(name.nameLength, name.resetLength)
                        readonly property real textHeight: name.oneLine
                            ? Math.max(name.nameHeight, name.resetHeight)
                            : name.nameHeight + name.resetHeight
                        visible: root.showNames || name.showsReset
                        implicitWidth: name.upright ? name.textHeight : name.textLength
                        implicitHeight: name.upright ? Math.min(name.textLength, name.room) : name.textHeight
                        Layout.fillWidth: !name.upright
                        Layout.rightMargin: group.chartOnly ? 0 : Kirigami.Units.smallSpacing

                        TextMetrics {
                            id: nameMetrics
                            text: nameLabel.text
                            font: Kirigami.Theme.defaultFont
                        }
                        TextMetrics {
                            id: resetMetrics
                            text: name.resetText
                            font: Kirigami.Theme.smallFont
                        }
                        Item {
                            id: lines
                            anchors.centerIn: parent
                            width: name.upright ? parent.height : parent.width
                            height: name.textHeight
                            rotation: name.upright ? -90 : 0

                            PlasmaComponents.Label {
                                id: nameLabel
                                visible: root.showNames
                                width: name.oneLine
                                    ? lines.width - name.resetLength - Kirigami.Units.smallSpacing : lines.width
                                height: name.oneLine ? lines.height : name.nameHeight
                                horizontalAlignment: name.upright ? Text.AlignHCenter : Text.AlignLeft
                                verticalAlignment: Text.AlignVCenter
                                text: group.modelData.descriptor.display_name
                                textFormat: Text.PlainText
                                // Qt would shorten the name rather than shrink it.
                                elide: name.upright ? Text.ElideNone : Text.ElideRight
                                font: Kirigami.Theme.defaultFont
                                fontSizeMode: name.upright ? Text.HorizontalFit : Text.FixedSize
                                minimumPointSize: 5
                            }
                            PlasmaComponents.Label {
                                visible: name.showsReset
                                x: name.oneLine ? lines.width - name.resetLength : 0
                                y: name.oneLine ? 0 : name.nameHeight
                                width: name.oneLine ? name.resetLength : lines.width
                                height: name.oneLine ? lines.height : name.resetHeight
                                horizontalAlignment: name.upright ? Text.AlignHCenter : Text.AlignLeft
                                verticalAlignment: Text.AlignVCenter
                                text: name.resetText
                                textFormat: Text.PlainText
                                font: Kirigami.Theme.smallFont
                                fontSizeMode: name.upright ? Text.HorizontalFit : Text.FixedSize
                                minimumPointSize: 5
                                // "3h…" would mislead: without room for all of it,
                                // as in a narrow vertical panel, it stays hidden.
                                opacity: name.upright || width >= Math.floor(resetMetrics.advanceWidth) ? 0.75 : 0
                            }
                        }
                    }

                    PlasmaComponents.Label {
                        visible: group.modelData.readings.length === 0
                        text: "—"
                        font.bold: true
                        opacity: 0.7
                    }

                    Repeater {
                        model: group.modelData.readings

                        delegate: ColumnLayout {
                            id: reading
                            required property var modelData
                            required property int index
                            // Money, credits, and reset counts have no share to draw.
                            readonly property bool chartable: reading.modelData.type === "percentage"
                            visible: !group.chartOnly
                            spacing: 1
                            Layout.leftMargin: reading.index > 0 ? Kirigami.Units.smallSpacing : 0

                            RowLayout {
                                spacing: 1

                                Loader {
                                    active: root.panelStyle === "rings" && reading.chartable
                                    visible: active
                                    Layout.preferredWidth: compactRoot.markSize
                                    Layout.preferredHeight: compactRoot.markSize
                                    Layout.rightMargin: Kirigami.Units.smallSpacing / 2
                                    sourceComponent: UsageRing {
                                        percent: reading.modelData.value
                                        fillColor: root.barColor(reading.modelData.rawUsed)
                                        trackOpacity: 0.25
                                    }
                                }
                                PlasmaComponents.Label {
                                    // The reset count's ↻ already says what it is.
                                    visible: group.showsLabels && reading.modelData.metric !== "resets"
                                    text: root.metricShortLabel(group.modelData.provider_id, reading.modelData.metric)
                                    opacity: 0.65
                                    font.pixelSize: Math.max(Kirigami.Theme.smallFont.pixelSize - 1, 7)
                                    Layout.alignment: Qt.AlignBaseline
                                }
                                PlasmaComponents.Label {
                                    text: root.readingText(reading.modelData)
                                    font.bold: true
                                    font.features: ({ "tnum": 1 })
                                    Layout.alignment: Qt.AlignBaseline
                                }
                                // A session on pace to run out before its reset. Stale
                                // data makes the pace doubtful, so stale wins.
                                Kirigami.Icon {
                                    visible: reading.modelData.atRisk && !group.modelData.stale
                                    source: "chronometer"
                                    Layout.preferredWidth: compactRoot.markSize
                                    Layout.preferredHeight: compactRoot.markSize
                                    color: Kirigami.Theme.neutralTextColor
                                    isMask: true
                                }
                            }

                            // Readings without a bar keep its space, so every
                            // number in the panel stays on one line.
                            Loader {
                                active: root.panelStyle === "bars" || root.panelStyle === "lines"
                                visible: active
                                opacity: reading.chartable ? 1 : 0
                                Layout.fillWidth: true
                                Layout.preferredHeight: 3
                                sourceComponent: UsageBar {
                                    percent: reading.chartable ? reading.modelData.value : 0
                                    fillColor: root.barColor(reading.modelData.rawUsed)
                                    trackOpacity: 0.25
                                }
                            }
                        }
                    }

                    Kirigami.Icon {
                        visible: group.modelData.stale
                        source: "data-warning"
                        Layout.preferredWidth: compactRoot.markSize
                        Layout.preferredHeight: compactRoot.markSize
                    }
                }

                Loader {
                    active: group.chartReading !== null
                    visible: active
                    Layout.row: group.stacked && !group.chartFirst ? 1 : 0
                    Layout.column: !group.stacked && !group.chartFirst ? 1 : 0
                    Layout.alignment: Qt.AlignCenter
                    Layout.preferredWidth: compactRoot.chartWidth
                    // With a heading above or below, both share the chosen height.
                    Layout.preferredHeight: group.stacked && !compactRoot.vertical
                        ? Math.max(1, compactRoot.chartHeight - heading.implicitHeight - group.rowSpacing)
                        : compactRoot.chartHeight
                    sourceComponent: Item {
                        id: layers
                        readonly property var readings:
                            (root.history[group.modelData.provider_id] || {})[group.chartReading.metric] || []
                        readonly property color barColor: root.barColor(group.chartReading.rawUsed)

                        // When it was used: peaks in the bar's color, or in
                        // orange when that is as blue as the layer above.
                        UsageArea {
                            anchors.fill: parent
                            lineColor: Logic.isBlue(layers.barColor)
                                ? Logic.seriesColor(1, compactRoot.darkSurface) : layers.barColor
                            points: Logic.consumptionPoints(
                                layers.readings, root.now, root.panelMinutes, Math.max(Math.round(width / 2), 2)
                            )
                        }
                        // How much was left or used, from 0 to 100%.
                        UsageArea {
                            anchors.fill: parent
                            showsBaseline: false
                            fillOpacity: 0.2
                            lineColor: Logic.seriesColor(0, compactRoot.darkSurface)
                            points: Logic.chartPoints(
                                layers.readings, root.now - root.panelMinutes * 60 * 1000, root.now, root.usageMode
                            )
                        }
                    }
                }
            }
        }
    }
}
