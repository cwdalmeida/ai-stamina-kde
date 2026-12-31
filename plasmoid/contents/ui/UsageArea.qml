import QtQuick
import QtQuick.Shapes
import org.kde.kirigami as Kirigami

// A filled chart over a baseline, like Plasma's system monitors.
// `points` are {x, y} from 0 to 1, y pointing up.
Item {
    id: area

    property var points: []
    property color lineColor: Kirigami.Theme.highlightColor
    property real lineWidth: 1
    // 0 leaves only the line.
    property real fillOpacity: 0.4
    property bool showsBaseline: true
    readonly property var line: area.points.map(point => Qt.point(
        point.x * area.width, area.lineWidth / 2 + (1 - point.y) * (area.height - area.lineWidth)
    ))

    Rectangle {
        visible: area.showsBaseline
        anchors.bottom: parent.bottom
        width: parent.width
        height: 1
        color: Kirigami.Theme.textColor
        opacity: 0.35
    }

    Shape {
        anchors.fill: parent
        visible: area.line.length > 1
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeWidth: -1
            fillColor: Qt.alpha(area.lineColor, area.fillOpacity)

            PathPolyline {
                path: area.line.length > 1
                    ? [Qt.point(area.line[0].x, area.height), ...area.line,
                       Qt.point(area.line[area.line.length - 1].x, area.height),
                       Qt.point(area.line[0].x, area.height)]
                    : []
            }
        }
        ShapePath {
            strokeColor: area.lineColor
            strokeWidth: area.lineWidth
            fillColor: "transparent"
            joinStyle: ShapePath.RoundJoin

            PathPolyline {
                path: area.line
            }
        }
    }
}
