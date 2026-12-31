import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kcmutils as KCM
import org.kde.kirigami as Kirigami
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
    property string cfg_weeklyColor: ""
    property string cfg_weeklyColorDefault: ""
    property bool cfg_showTokens: true
    property bool cfg_showTokensDefault: true
    property bool cfg_showSession: true
    property bool cfg_showSessionDefault: true
    property bool cfg_showWeekly: true
    property bool cfg_showWeeklyDefault: true

    readonly property string language: Translations.resolved(Plasmoid.configuration.language, Qt.locale().uiLanguages)
    readonly property bool darkSurface: Kirigami.ColorUtils.brightnessForColor(Kirigami.Theme.backgroundColor)
        === Kirigami.ColorUtils.Dark
    readonly property bool hasPanelChart: page.cfg_usageHistory && Logic.hasPanelChart(Plasmoid.configuration.panelStyle)
    readonly property bool showsUsed: Plasmoid.configuration.usageMode === "used"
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
            Kirigami.FormData.label: i18n("Charts in the panel")
        }

        ChartRow {
            Kirigami.FormData.label: i18n("Token usage:")
            page: page
            shown: page.cfg_showTokens
            chosenColor: Logic.customColor(page.cfg_peakColor)
            automaticColor: Logic.peakColor("", "normal", Kirigami.Theme.highlightColor, page.darkSurface)
            onShownToggled: shown => page.cfg_showTokens = shown
            onColorChosen: color => page.cfg_peakColor = color
        }

        ChartRow {
            Kirigami.FormData.label: page.showsUsed ? i18n("Used in the session:") : i18n("Left in the session:")
            page: page
            shown: page.cfg_showSession
            chosenColor: Logic.customColor(page.cfg_levelColor)
            automaticColor: Logic.limitColor("session", 0, {}, page.darkSurface)
            onShownToggled: shown => page.cfg_showSession = shown
            onColorChosen: color => page.cfg_levelColor = color
        }

        ChartRow {
            Kirigami.FormData.label: page.showsUsed ? i18n("Used in the week:") : i18n("Left in the week:")
            page: page
            shown: page.cfg_showWeekly
            chosenColor: Logic.customColor(page.cfg_weeklyColor)
            automaticColor: Logic.limitColor("weekly", 1, {}, page.darkSurface)
            onShownToggled: shown => page.cfg_showWeekly = shown
            onColorChosen: color => page.cfg_weeklyColor = color
        }

        QQC2.Label {
            Layout.fillWidth: true
            Layout.maximumWidth: page.textWidth
            text: i18n("The popup's line chart uses the same session and weekly colors.")
            wrapMode: Text.WordWrap
            opacity: 0.7
        }

        QQC2.Label {
            Layout.fillWidth: true
            Layout.maximumWidth: page.textWidth
            text: i18n("For Claude Code and Codex, token usage comes from their session files on this computer, every 15 seconds. Only times and token counts are taken from them.")
            wrapMode: Text.WordWrap
            opacity: 0.7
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
            text: i18n("These charts appear when the panel style has a chart. Choose one under Panel.")
            wrapMode: Text.WordWrap
            opacity: 0.7
        }
    }
}
