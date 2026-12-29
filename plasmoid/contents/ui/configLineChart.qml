import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kcmutils as KCM
import org.kde.kirigami as Kirigami
import org.kde.kquickcontrols as KQuickControls
import org.kde.plasma.plasmoid
import "Translations.js" as Translations
import "UsageLogic.js" as Logic

KCM.SimpleKCM {
    id: page

    property bool cfg_usageHistory: false
    property bool cfg_usageHistoryDefault: false
    property int cfg_historyMinutes: 10
    property int cfg_historyMinutesDefault: 10
    property string cfg_peakColor: ""
    property string cfg_peakColorDefault: ""
    property string cfg_levelColor: ""
    property string cfg_levelColorDefault: ""

    readonly property string language: Translations.resolved(Plasmoid.configuration.language, Qt.locale().uiLanguages)
    readonly property bool darkSurface: Kirigami.ColorUtils.brightnessForColor(Kirigami.Theme.backgroundColor)
        === Kirigami.ColorUtils.Dark
    readonly property bool hasPanelChart: page.cfg_usageHistory && Logic.hasPanelChart(Plasmoid.configuration.panelStyle)
    // The form lays descriptions out on one line unless they are told to wrap.
    readonly property real textWidth: Math.min(page.width * 0.75, Kirigami.Units.gridUnit * 32)

    // These stand in for KDE's functions of the same names here and in every
    // component inside, so texts follow the widget's Language setting.
    function i18n(message, ...args) {
        return Translations.text(page.language, message, args)
    }

    function i18nc(context, message, ...args) {
        return Translations.text(page.language, message, args)
    }

    Kirigami.FormLayout {
        QQC2.CheckBox {
            Kirigami.FormData.label: i18n("Line chart:")
            text: i18n("Keep a history and chart it in the popup")
            checked: page.cfg_usageHistory
            onToggled: page.cfg_usageHistory = checked
        }

        QQC2.SpinBox {
            Kirigami.FormData.label: i18nc("@label:spinbox time span of the line chart", "X axis:")
            enabled: page.cfg_usageHistory
            from: Logic.MIN_HISTORY_MINUTES
            to: Logic.MAX_HISTORY_MINUTES
            stepSize: value < 10 ? 1 : 10
            editable: true
            value: page.cfg_historyMinutes
            textFromValue: value => i18nc("@label minutes", "%1 min", Number(value).toLocaleString(Qt.locale(), "f", 0))
            valueFromText: text => Logic.numberFromText(text, page.cfg_historyMinutes)
            onValueModified: page.cfg_historyMinutes = value
        }

        QQC2.Label {
            Layout.fillWidth: true
            Layout.maximumWidth: page.textWidth
            text: i18n("Saves the percentages of the last 7 days on this computer. Turning it off deletes them.")
            wrapMode: Text.WordWrap
            opacity: 0.7
        }

        Kirigami.Separator {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: i18n("Panel chart colors")
        }

        RowLayout {
            Kirigami.FormData.label: i18n("Token usage:")
            spacing: Kirigami.Units.smallSpacing

            KQuickControls.ColorButton {
                showAlphaChannel: false
                dialogTitle: i18n("Choose a color")
                color: Logic.customColor(page.cfg_peakColor) || Logic.peakColor("", "normal", Kirigami.Theme.highlightColor, page.darkSurface)
                onAccepted: chosen => page.cfg_peakColor = chosen.toString()
            }
            QQC2.Button {
                text: i18n("Automatic")
                icon.name: "edit-undo"
                enabled: page.cfg_peakColor !== ""
                onClicked: page.cfg_peakColor = ""
                QQC2.ToolTip.text: i18n("Use the automatic color")
                QQC2.ToolTip.visible: hovered
                QQC2.ToolTip.delay: Kirigami.Units.toolTipDelay
            }
        }

        RowLayout {
            Kirigami.FormData.label: Plasmoid.configuration.usageMode === "used" ? i18n("How much is used:") : i18n("How much is left:")
            spacing: Kirigami.Units.smallSpacing

            KQuickControls.ColorButton {
                showAlphaChannel: false
                dialogTitle: i18n("Choose a color")
                color: Logic.customColor(page.cfg_levelColor) || Logic.levelColor("", page.darkSurface)
                onAccepted: chosen => page.cfg_levelColor = chosen.toString()
            }
            QQC2.Button {
                text: i18n("Automatic")
                icon.name: "edit-undo"
                enabled: page.cfg_levelColor !== ""
                onClicked: page.cfg_levelColor = ""
                QQC2.ToolTip.text: i18n("Use the automatic color")
                QQC2.ToolTip.visible: hovered
                QQC2.ToolTip.delay: Kirigami.Units.toolTipDelay
            }
        }

        QQC2.Label {
            Layout.fillWidth: true
            Layout.maximumWidth: page.textWidth
            text: i18n("Near a limit, token usage still turns orange or red.")
            wrapMode: Text.WordWrap
            opacity: 0.7
        }

        QQC2.Label {
            Layout.fillWidth: true
            Layout.maximumWidth: page.textWidth
            visible: !page.hasPanelChart
            text: i18n("These colors appear when the panel style has a chart. Choose one under Panel.")
            wrapMode: Text.WordWrap
            opacity: 0.7
        }
    }
}
