import QtQuick
import QtQuick.Shapes
import org.kde.kirigami as Kirigami

// A ring filled clockwise from the top to `percent`.
Item {
    id: ring

    property real percent: 0
    property color fillColor: Kirigami.Theme.highlightColor
    property real trackOpacity: 0.12
    readonly property real thickness: Math.max(Math.round(Math.min(width, height) * 0.18), 2)
    readonly property real arcRadius: Math.max((Math.min(width, height) - thickness) / 2, 0)
    property real sweep: 360 * Math.max(0, Math.min(1, ring.percent / 100))

    Behavior on sweep {
        NumberAnimation {
            duration: Kirigami.Units.longDuration
            easing.type: Easing.OutCubic
        }
    }

    Rectangle {
        anchors.centerIn: parent
        width: Math.min(parent.width, parent.height)
        height: width
        radius: width / 2
        color: "transparent"
        border.width: ring.thickness
        border.color: Kirigami.Theme.textColor
        opacity: ring.trackOpacity
    }
    Shape {
        anchors.fill: parent
        visible: ring.sweep > 0
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: ring.fillColor
            strokeWidth: ring.thickness
            fillColor: "transparent"
            capStyle: ShapePath.FlatCap

            PathAngleArc {
                centerX: ring.width / 2
                centerY: ring.height / 2
                radiusX: ring.arcRadius
                radiusY: ring.arcRadius
                startAngle: -90
                sweepAngle: ring.sweep
            }
        }
    }
}
