import QtQuick
import QtQuick.Shapes
import org.kde.kirigami as Kirigami

// A filled chart of peaks over a baseline, like Plasma's system monitors.
// `points` are {x, y} from 0 to 1, y pointing up.
Item {
    id: area

    property var points: []
    property color lineColor: Kirigami.Theme.highlightColor
    readonly property var line: area.points.map(point => Qt.point(
        point.x * area.width, 0.5 + (1 - point.y) * (area.height - 1)
    ))

    Rectangle {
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
            fillColor: Qt.alpha(area.lineColor, 0.4)

            PathPolyline {
                path: area.line.length > 1
                    ? [Qt.point(0, area.height), ...area.line, Qt.point(area.width, area.height), Qt.point(0, area.height)]
                    : []
            }
        }
        ShapePath {
            strokeColor: area.lineColor
            strokeWidth: 1
            fillColor: "transparent"
            joinStyle: ShapePath.RoundJoin

            PathPolyline {
                path: area.line
            }
        }
    }
}
