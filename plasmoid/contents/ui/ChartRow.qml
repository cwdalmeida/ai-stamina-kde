import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kquickcontrols as KQuickControls

// One of the panel's charts in the settings: whether it's drawn, and its color.
RowLayout {
    id: row

    // The settings page, for its translated texts.
    required property var page
    property bool shown: true
    // "#rrggbb", or "" for the automatic color.
    property string chosenColor: ""
    property color automaticColor

    signal shownToggled(bool shown)
    signal colorChosen(string color)

    spacing: Kirigami.Units.smallSpacing

    QQC2.CheckBox {
        text: row.page.i18n("Show")
        checked: row.shown
        onToggled: row.shownToggled(checked)
    }
    KQuickControls.ColorButton {
        enabled: row.shown
        showAlphaChannel: false
        dialogTitle: row.page.i18n("Choose a color")
        color: row.chosenColor !== "" ? row.chosenColor : row.automaticColor
        onAccepted: chosen => row.colorChosen(chosen.toString())
    }
    QQC2.Button {
        text: row.page.i18n("Automatic")
        icon.name: "edit-undo"
        enabled: row.shown && row.chosenColor !== ""
        onClicked: row.colorChosen("")
        QQC2.ToolTip.text: row.page.i18n("Use the automatic color")
        QQC2.ToolTip.visible: hovered
        QQC2.ToolTip.delay: Kirigami.Units.toolTipDelay
    }
}
