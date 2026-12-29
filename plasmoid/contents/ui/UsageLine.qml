import QtQuick
import QtQuick.Shapes
import org.kde.kirigami as Kirigami

// One line over time. `points` are {x, y} from 0 to 1, y pointing up.
Item {
    id: line

    property var points: []
    property color lineColor: Kirigami.Theme.highlightColor
    property real lineWidth: 2
    readonly property var lastPoint: line.points.length > 0 ? line.points[line.points.length - 1] : null

    // Keeps the stroke inside the item at 0% and 100%.
    function position(point) {
        const inset = line.lineWidth / 2
        return Qt.point(point.x * line.width,
                        inset + (1 - point.y) * (line.height - line.lineWidth))
    }

    Shape {
        anchors.fill: parent
        visible: line.points.length > 1
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: line.lineColor
            strokeWidth: line.lineWidth
            fillColor: "transparent"
            capStyle: ShapePath.FlatCap
            joinStyle: ShapePath.RoundJoin

            PathPolyline {
                path: line.points.map(point => line.position(point))
            }
        }
    }

    // The latest reading, and all there is to see after the first one.
    Rectangle {
        readonly property point center: line.lastPoint ? line.position(line.lastPoint) : Qt.point(0, 0)
        visible: line.lastPoint !== null
        width: line.lineWidth * 2
        height: width
        radius: width / 2
        x: center.x - width / 2
        y: center.y - height / 2
        color: line.lineColor
    }
}
