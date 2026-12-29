import QtQuick
import org.kde.kirigami as Kirigami

// A horizontal bar filled to `percent`.
Item {
    id: bar

    property real percent: 0
    property color fillColor: Kirigami.Theme.highlightColor
    property real trackOpacity: 0.12

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: Kirigami.Theme.textColor
        opacity: bar.trackOpacity
    }
    Rectangle {
        anchors {
            left: parent.left
            top: parent.top
            bottom: parent.bottom
        }
        width: parent.width * Math.max(0, Math.min(1, bar.percent / 100))
        radius: height / 2
        color: bar.fillColor
        Behavior on width {
            NumberAnimation {
                duration: Kirigami.Units.longDuration
                easing.type: Easing.OutCubic
            }
        }
    }
}
