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
                source: root.widgetIcon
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
                // The limits this tool's chart follows, and the ones drawn as lines.
                readonly property var limits: Logic.hasPanelChart(root.panelStyle)
                    ? Logic.chartLimits(
                        group.modelData.provider, root.history[group.modelData.provider_id], group.modelData.readings)
                    : []
                readonly property var lines: Logic.shownLimits(group.limits, root.showSession, root.showWeekly)
                readonly property bool hasChart: group.limits.length > 0 && (root.showTokens || group.lines.length > 0)
                // Tools without a percentage to chart keep their numbers.
                readonly property bool chartOnly: root.panelStyle === "chart" && group.hasChart
                // A chart alone has no number to say that nothing could be read.
                readonly property bool warns: group.modelData.stale
                    || (group.chartOnly && group.modelData.readings.length === 0)
                readonly property string iconSide: Logic.chartSide(root.iconPosition, compactRoot.vertical)
                readonly property string nameSide: Logic.chartSide(root.namePosition, compactRoot.vertical)
                readonly property bool stacked: group.iconSide === "top" || group.iconSide === "bottom"
                readonly property bool nameStacked: group.nameSide === "top" || group.nameSide === "bottom"
                // The times until the limits reset, as {text, color}.
                readonly property var resets: [
                    root.showSessionReset ? group.resetTime("session") : null,
                    root.showWeeklyReset ? group.resetTime("weekly") : null
                ].filter(item => item !== null)
                readonly property bool hasName: root.showNames || group.resets.length > 0
                // On another side of the chart than the icon.
                readonly property bool nameApart: group.hasName && group.hasChart
                    && group.nameSide !== group.iconSide
                readonly property bool nameUpright: group.hasChart && !group.nameStacked
                    && compactRoot.height >= Kirigami.Units.gridUnit * 3
                // Above or below a chart, a smaller icon leaves it more height.
                readonly property int iconSize: group.stacked && !compactRoot.vertical && group.hasChart
                    ? Kirigami.Units.iconSizes.small : Kirigami.Units.iconSizes.smallMedium

                // A time has the color of its limit's line in the chart. Without
                // that line a label says which limit it is, except for the
                // session's while it's the only one.
                function resetTime(metricId) {
                    const time = root.panelCountdownText(
                        Logic.limitResetAt(group.modelData.provider, metricId, root.now))
                    if (time === "")
                        return null
                    if (group.lines.indexOf(metricId) >= 0) {
                        const color = Logic.limitColor(
                            metricId, Logic.limitSeries(group.modelData.provider_id, metricId),
                            root.limitColors, compactRoot.darkSurface)
                        // Letters are thinner than a line and need more contrast.
                        return { text: time, color: String(
                            Kirigami.ColorUtils.linearInterpolation(color, Kirigami.Theme.textColor, 0.25)) }
                    }
                    if (metricId === "weekly")
                        return { text: i18nc("@label time until the week resets, in the panel", "week: %1", time), color: "" }
                    return { text: root.showWeeklyReset
                        ? i18nc("@label time until the session resets, in the panel", "session: %1", time) : time, color: "" }
                }

                // The chart is in the middle of a cross, with a cell on each side.
                function sideRow(side) {
                    return side === "top" ? 0 : side === "bottom" ? 2 : 1
                }

                function sideColumn(side) {
                    return side === "left" ? 0 : side === "right" ? 2 : 1
                }

                columns: 3
                columnSpacing: group.chartOnly ? Kirigami.Units.smallSpacing : Kirigami.Units.largeSpacing
                rowSpacing: Kirigami.Units.smallSpacing / 2

                // The name, and below it the times until the limits reset.
                // Beside a chart they read upwards, which saves most of
                // their width. A long name shrinks to the panel's height.
                Component {
                    id: nameComponent

                    Item {
                        id: name
                        readonly property bool upright: group.nameUpright
                        readonly property real room: compactRoot.height - Kirigami.Units.smallSpacing
                        readonly property bool showsReset: group.resets.length > 0
                        readonly property bool colorsResets: group.resets.some(item => item.color !== "")
                        readonly property string resetSeparator: name.colorsResets ? " · " : " "
                        // Reading upwards, a line has the panel's height to itself.
                        readonly property font resetFont: name.upright
                            ? Kirigami.Theme.defaultFont : Kirigami.Theme.smallFont
                        // Two times share a line where it's long enough, and where
                        // a second one has no height or would take the chart's.
                        readonly property bool resetsJoined: group.resets.length > 1 && !compactRoot.vertical
                            && (name.upright ? joinedMetrics.advanceWidth <= name.room
                                : (group.nameStacked && group.hasChart)
                                    || compactRoot.height < name.nameHeight + name.resetLineHeight * 2)
                        // Measured apart from the labels, whose own size depends on
                        // the room they get. Layouts round sizes, hence the slack.
                        readonly property real nameLength: root.showNames ? Math.ceil(nameMetrics.advanceWidth) + 2 : 0
                        readonly property real nameHeight: root.showNames ? Math.ceil(nameMetrics.height) : 0
                        readonly property real resetAdvance: name.resetsJoined ? joinedMetrics.advanceWidth
                            : Math.max(resetMetrics.advanceWidth, secondResetMetrics.advanceWidth)
                        readonly property real resetLength: name.showsReset ? Math.ceil(name.resetAdvance) + 2 : 0
                        readonly property real resetLineHeight: Math.ceil(resetMetrics.height)
                        readonly property real resetHeight: !name.showsReset ? 0
                            : name.resetLineHeight * (name.resetsJoined ? 1 : group.resets.length)
                        // A thin panel has no height for two lines, and above or
                        // below a chart they would take too much of it.
                        readonly property bool oneLine: !compactRoot.vertical && !name.upright
                            && root.showNames && name.showsReset
                            && (group.nameStacked && group.hasChart
                                ? compactRoot.height < Kirigami.Units.gridUnit * 4
                                : compactRoot.height < name.nameHeight + name.resetHeight)
                        readonly property real textLength: name.oneLine
                            ? name.nameLength + Kirigami.Units.smallSpacing + name.resetLength
                            : Math.max(name.nameLength, name.resetLength)
                        readonly property real textHeight: name.oneLine
                            ? Math.max(name.nameHeight, name.resetHeight)
                            : name.nameHeight + name.resetHeight
                        implicitWidth: name.upright ? name.textHeight : name.textLength
                        implicitHeight: name.upright ? Math.min(name.textLength, name.room) : name.textHeight

                        TextMetrics {
                            id: nameMetrics
                            text: nameLabel.text
                            font: Kirigami.Theme.defaultFont
                        }
                        TextMetrics {
                            id: resetMetrics
                            text: name.showsReset ? group.resets[0].text : ""
                            font: name.resetFont
                        }
                        TextMetrics {
                            id: secondResetMetrics
                            text: group.resets.length > 1 ? group.resets[1].text : ""
                            font: name.resetFont
                        }
                        TextMetrics {
                            id: joinedMetrics
                            text: group.resets.map(item => item.text).join(name.resetSeparator)
                            font: name.resetFont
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
                                text: group.resets
                                    .map(item => item.color !== ""
                                        ? "<font color=\"" + item.color + "\">" + item.text + "</font>" : item.text)
                                    .join(name.resetsJoined ? name.resetSeparator : "<br>")
                                textFormat: Text.StyledText
                                font: name.resetFont
                                fontSizeMode: name.upright ? Text.HorizontalFit : Text.FixedSize
                                minimumPointSize: 5
                                // "3h…" would mislead: without room for all of it,
                                // as in a narrow vertical panel, it stays hidden.
                                opacity: !name.upright && width < Math.floor(name.resetAdvance) ? 0
                                    : name.colorsResets ? 1 : 0.75
                            }
                        }
                    }
                }

                RowLayout {
                    id: heading
                    // Without icon and texts, a chart alone keeps no gap beside it.
                    readonly property bool hasContent: root.showIcons
                        || (group.hasName && !group.nameApart) || !group.chartOnly || group.warns
                    visible: heading.hasContent
                    Layout.row: group.sideRow(group.iconSide)
                    Layout.column: group.sideColumn(group.iconSide)
                    Layout.alignment: Qt.AlignCenter
                    Layout.fillWidth: false
                    Layout.maximumWidth: compactRoot.vertical
                        ? compactRoot.width - Kirigami.Units.smallSpacing * 2 : Number.POSITIVE_INFINITY
                    spacing: Kirigami.Units.smallSpacing / 2

                    Kirigami.Icon {
                        visible: root.showIcons
                        source: root.providerIconSource(group.modelData.provider_id)
                        Layout.preferredWidth: group.iconSize
                        Layout.preferredHeight: group.iconSize
                        Layout.rightMargin: Kirigami.Units.smallSpacing / 2
                        isMask: true
                        color: Kirigami.Theme.textColor
                    }

                    Loader {
                        active: group.hasName && !group.nameApart
                        visible: active
                        Layout.fillWidth: !group.nameUpright
                        Layout.rightMargin: group.chartOnly ? 0 : Kirigami.Units.smallSpacing
                        sourceComponent: nameComponent
                    }

                    PlasmaComponents.Label {
                        visible: !group.chartOnly && group.modelData.readings.length === 0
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
                        visible: group.warns
                        source: "data-warning"
                        Layout.preferredWidth: compactRoot.markSize
                        Layout.preferredHeight: compactRoot.markSize
                    }
                }

                Loader {
                    id: apartName
                    active: group.nameApart
                    visible: active
                    Layout.row: group.sideRow(group.nameSide)
                    Layout.column: group.sideColumn(group.nameSide)
                    Layout.alignment: Qt.AlignCenter
                    Layout.maximumWidth: compactRoot.vertical
                        ? compactRoot.width - Kirigami.Units.smallSpacing * 2 : Number.POSITIVE_INFINITY
                    sourceComponent: nameComponent
                }

                Loader {
                    active: group.hasChart
                    visible: active
                    Layout.row: 1
                    Layout.column: 1
                    Layout.alignment: Qt.AlignCenter
                    Layout.preferredWidth: compactRoot.chartWidth
                    // What is above or below shares the chosen height.
                    Layout.preferredHeight: compactRoot.vertical ? compactRoot.chartHeight
                        : Math.max(1, compactRoot.chartHeight
                            - (group.stacked && heading.hasContent ? heading.implicitHeight + group.rowSpacing : 0)
                            - (group.nameApart && group.nameStacked ? apartName.implicitHeight + group.rowSpacing : 0))
                    sourceComponent: Item {
                        id: layers
                        readonly property var history: root.history[group.modelData.provider_id] || {}
                        readonly property real highestUsed: Logic.highestUsed(group.modelData.provider, group.limits)

                        // When tokens were used, as peaks.
                        UsageArea {
                            readonly property int slices: Math.max(Math.round(width / 2), 2)
                            // Undefined for a tool without token counts.
                            readonly property var tokens: root.tokens !== null
                                ? root.tokens[group.modelData.provider_id]
                                : Logic.TOKEN_PROVIDERS.indexOf(group.modelData.provider_id) >= 0 ? [] : undefined
                            anchors.fill: parent
                            visible: root.showTokens
                            lineColor: Logic.peakColor(
                                root.peakColor, Logic.severity(layers.highestUsed),
                                root.barColor(layers.highestUsed), compactRoot.darkSurface
                            )
                            points: tokens !== undefined
                                ? Logic.tokenPoints(tokens, root.now, root.panelMinutes, slices)
                                : Logic.consumptionPoints(
                                    layers.history[group.limits[0]] || [], root.now, root.panelMinutes, slices)
                        }
                        // How much of the session and of the week was left or used,
                        // from 0 to 100%. Only the session is filled, so the two
                        // differ in more than color.
                        Repeater {
                            model: group.lines

                            delegate: UsageArea {
                                required property string modelData
                                readonly property bool weekly: modelData === "weekly"
                                anchors.fill: parent
                                showsBaseline: !root.showTokens
                                lineWidth: weekly ? 2 : 1
                                fillOpacity: weekly ? 0 : 0.2
                                lineColor: Logic.limitColor(
                                    weekly ? "weekly" : "session", weekly ? 1 : 0, root.limitColors, compactRoot.darkSurface
                                )
                                points: Logic.chartPoints(
                                    layers.history[modelData] || [], root.now - root.panelMinutes * 60 * 1000,
                                    root.now, root.usageMode
                                )
                            }
                        }
                    }
                }
            }
        }
    }
}
