import QtQuick
import QtQuick.Layouts
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami
import "UsageLogic.js" as Logic

// A tool's limits over the chosen stretch of time, one line per limit.
Rectangle {
    id: chart

    required property string providerId
    // The live quota windows: a limit the account no longer has gets no line.
    required property var windows

    readonly property real endMs: root.now
    readonly property real startMs: chart.endMs - root.historyMinutes * 60 * 1000
    readonly property var history: root.history[chart.providerId] || {}
    readonly property bool darkSurface: Kirigami.ColorUtils.brightnessForColor(Kirigami.Theme.backgroundColor)
        === Kirigami.ColorUtils.Dark
    readonly property var series: chart.windows.map(quota => {
        const readings = chart.history[quota.kind] || []
        return {
            kind: quota.kind,
            readings: readings,
            color: Logic.limitColor(
                quota.kind, Logic.limitSeries(chart.providerId, quota.kind), root.limitColors, chart.darkSurface
            ),
            points: Logic.chartPoints(readings, chart.startMs, chart.endMs, root.usageMode)
        }
    })
    readonly property bool hasPoints: chart.series.some(item => item.points.length > 0)
    // The reading time under the pointer, or -1.
    readonly property real hoveredMs: hover.hovered && plot.width > 0
        ? Logic.nearestReading(
            chart.series.map(item => item.readings), chart.startMs, chart.endMs,
            chart.startMs + hover.point.position.x / plot.width * (chart.endMs - chart.startMs))
        : -1

    implicitHeight: content.implicitHeight + Kirigami.Units.largeSpacing * 2
    radius: Kirigami.Units.cornerRadius
    color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.05)

    ColumnLayout {
        id: content
        anchors {
            left: parent.left
            right: parent.right
            top: parent.top
            margins: Kirigami.Units.largeSpacing
        }
        spacing: Kirigami.Units.smallSpacing

        // The legend, which also reads out the values under the pointer.
        Flow {
            Layout.fillWidth: true
            spacing: Kirigami.Units.largeSpacing

            Repeater {
                model: chart.series

                delegate: Row {
                    id: key
                    required property var modelData
                    readonly property real hoveredValue: chart.hoveredMs >= 0
                        ? Logic.valueAt(key.modelData.readings, chart.hoveredMs, root.usageMode) : NaN
                    spacing: Kirigami.Units.smallSpacing

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: Kirigami.Units.largeSpacing * 1.5
                        height: 2
                        color: key.modelData.color
                    }
                    PlasmaComponents.Label {
                        text: root.metricTitle(chart.providerId, key.modelData.kind)
                        font: Kirigami.Theme.smallFont
                        opacity: 0.8
                    }
                    PlasmaComponents.Label {
                        visible: !isNaN(key.hoveredValue)
                        text: visible ? root.formatPercent(key.hoveredValue, true) : ""
                        font.pointSize: Kirigami.Theme.smallFont.pointSize
                        font.bold: true
                        font.features: ({ "tnum": 1 })
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Kirigami.Units.smallSpacing

            Item {
                Layout.fillHeight: true
                implicitWidth: topLabel.implicitWidth

                Repeater {
                    model: [100, 50, 0]
                    delegate: PlasmaComponents.Label {
                        required property int modelData
                        anchors.right: parent.right
                        y: (1 - modelData / 100) * plot.height - height / 2
                        text: root.formatPercent(modelData, false)
                        font: Kirigami.Theme.smallFont
                        opacity: 0.6
                    }
                }
                PlasmaComponents.Label {
                    id: topLabel
                    visible: false
                    text: root.formatPercent(100, false)
                    font: Kirigami.Theme.smallFont
                }
            }

            Item {
                id: plot
                Layout.fillWidth: true
                implicitHeight: Kirigami.Units.gridUnit * 5

                Repeater {
                    model: 3
                    delegate: Rectangle {
                        required property int index
                        width: plot.width
                        height: 1
                        y: Math.round(index / 2 * (plot.height - 1))
                        color: Kirigami.Theme.textColor
                        opacity: 0.12
                    }
                }
                Repeater {
                    model: chart.series
                    delegate: UsageLine {
                        required property var modelData
                        anchors.fill: parent
                        points: modelData.points
                        lineColor: modelData.color
                    }
                }
                Rectangle {
                    visible: chart.hoveredMs >= 0
                    x: Math.round((chart.hoveredMs - chart.startMs) / (chart.endMs - chart.startMs) * (plot.width - 1))
                    width: 1
                    height: plot.height
                    color: Kirigami.Theme.textColor
                    opacity: 0.4
                }
                PlasmaComponents.Label {
                    anchors.centerIn: parent
                    width: parent.width
                    visible: !chart.hasPoints
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    text: i18nc("@info line chart", "No readings in this period yet.")
                    font: Kirigami.Theme.smallFont
                    opacity: 0.65
                }
                HoverHandler {
                    id: hover
                }
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.leftMargin: topLabel.implicitWidth + Kirigami.Units.smallSpacing
            implicitHeight: startLabel.implicitHeight

            PlasmaComponents.Label {
                id: startLabel
                text: root.chartTime(chart.startMs)
                font: Kirigami.Theme.smallFont
                opacity: 0.6
            }
            PlasmaComponents.Label {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.chartTime(chart.hoveredMs >= 0 ? chart.hoveredMs : (chart.startMs + chart.endMs) / 2)
                font.pointSize: Kirigami.Theme.smallFont.pointSize
                font.bold: chart.hoveredMs >= 0
                opacity: chart.hoveredMs >= 0 ? 1 : 0.6
            }
            PlasmaComponents.Label {
                anchors.right: parent.right
                text: i18nc("@label right end of a time axis", "now")
                font: Kirigami.Theme.smallFont
                opacity: 0.6
            }
        }
    }
}
