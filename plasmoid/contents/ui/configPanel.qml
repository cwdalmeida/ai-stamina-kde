import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kcmutils as KCM
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import "Translations.js" as Translations
import "UsageLogic.js" as Logic

KCM.SimpleKCM {
    id: page

    property string cfg_panelStyle: "numbers"
    property string cfg_panelStyleDefault: "numbers"
    property bool cfg_usageHistory: false
    property bool cfg_usageHistoryDefault: false
    property int cfg_panelMinutes: 300
    property int cfg_panelMinutesDefault: 300
    property string cfg_iconPosition: "left"
    property string cfg_iconPositionDefault: "left"
    property string cfg_namePosition: "icon"
    property string cfg_namePositionDefault: "icon"
    property bool cfg_showIcons: true
    property bool cfg_showIconsDefault: true
    property bool cfg_showNames: false
    property bool cfg_showNamesDefault: false
    property bool cfg_showSessionReset: false
    property bool cfg_showSessionResetDefault: false
    property bool cfg_showWeeklyReset: false
    property bool cfg_showWeeklyResetDefault: false
    property int cfg_chartWidth: 100
    property int cfg_chartWidthDefault: 100
    property int cfg_chartHeight: 90
    property int cfg_chartHeightDefault: 90

    readonly property string language: Translations.resolved(Plasmoid.configuration.language, Qt.locale().uiLanguages)
    readonly property bool hasChart: page.cfg_usageHistory && Logic.hasPanelChart(page.cfg_panelStyle)
    // In a vertical panel the chart takes the size the panel leaves it.
    readonly property bool sizesChart: page.hasChart && Plasmoid.formFactor !== PlasmaCore.Types.Vertical
    // The form lays descriptions out on one line unless they are told to wrap.
    // Wider ones would put every label above its field once the page scrolls.
    readonly property real textWidth: Math.min(page.width * 0.6, Kirigami.Units.gridUnit * 32)
    readonly property var panelStyleChoices: [
        { value: "numbers", text: i18n("Numbers") },
        { value: "bars", text: i18n("Numbers and bars") },
        { value: "rings", text: i18n("Numbers and rings") },
        { value: "lines", text: i18n("Numbers, bars, and chart") },
        { value: "chart", text: i18n("Chart") }
    ]
    readonly property var iconPositionChoices: [
        { value: "left", text: i18n("Left of the chart") },
        { value: "right", text: i18n("Right of the chart") },
        { value: "top", text: i18n("Above the chart") },
        { value: "bottom", text: i18n("Below the chart") }
    ]
    readonly property var namePositionChoices: [
        { value: "icon", text: i18n("Beside the icon") }
    ].concat(page.iconPositionChoices)

    // These stand in for KDE's functions of the same names here and in every
    // component inside, so texts follow the widget's Language setting.
    function i18n(message, ...args) {
        return Translations.text(page.language, message, args)
    }

    function i18nc(context, message, ...args) {
        return Translations.text(page.language, message, args)
    }

    Kirigami.FormLayout {
        QQC2.ComboBox {
            Kirigami.FormData.label: i18n("Panel style:")
            textRole: "text"
            valueRole: "value"
            model: page.panelStyleChoices
            currentIndex: page.panelStyleChoices.findIndex(
                choice => choice.value === Logic.panelStyle(page.cfg_panelStyle, page.cfg_usageHistory))
            onActivated: {
                // The chart needs the history.
                if (Logic.hasPanelChart(currentValue))
                    page.cfg_usageHistory = true
                page.cfg_panelStyle = currentValue
            }
        }

        QQC2.CheckBox {
            Kirigami.FormData.label: i18n("Icons:")
            text: i18n("Show each tool's icon")
            checked: page.cfg_showIcons
            onToggled: page.cfg_showIcons = checked
        }

        QQC2.CheckBox {
            Kirigami.FormData.label: i18n("Names:")
            text: i18n("Show each tool's name")
            checked: page.cfg_showNames
            onToggled: page.cfg_showNames = checked
        }

        QQC2.CheckBox {
            Kirigami.FormData.label: i18n("Session:")
            text: i18n("Show the time until the session resets, below the name")
            checked: page.cfg_showSessionReset
            onToggled: page.cfg_showSessionReset = checked
        }

        QQC2.CheckBox {
            Kirigami.FormData.label: i18n("Week:")
            text: i18n("Show the time until the week resets, below the name")
            checked: page.cfg_showWeeklyReset
            onToggled: page.cfg_showWeeklyReset = checked
        }

        Kirigami.Separator {
            Kirigami.FormData.isSection: true
            visible: page.hasChart
            Kirigami.FormData.label: i18n("Chart")
        }

        QQC2.ComboBox {
            Kirigami.FormData.label: i18n("Icon position:")
            visible: page.hasChart
            textRole: "text"
            valueRole: "value"
            model: page.iconPositionChoices
            currentIndex: page.iconPositionChoices.findIndex(
                choice => choice.value === Logic.iconPosition(page.cfg_iconPosition))
            onActivated: page.cfg_iconPosition = currentValue
        }

        QQC2.ComboBox {
            Kirigami.FormData.label: i18n("Name position:")
            visible: page.hasChart
            // The times until the limits reset go with the name.
            enabled: page.cfg_showNames || page.cfg_showSessionReset || page.cfg_showWeeklyReset
            textRole: "text"
            valueRole: "value"
            model: page.namePositionChoices
            currentIndex: Math.max(0, page.namePositionChoices.findIndex(
                choice => choice.value === page.cfg_namePosition))
            onActivated: page.cfg_namePosition = currentValue
        }

        QQC2.SpinBox {
            Kirigami.FormData.label: i18nc("@label:spinbox time span of the panel chart", "Time span:")
            visible: page.hasChart
            from: Logic.MIN_HISTORY_MINUTES
            to: Logic.MAX_HISTORY_MINUTES
            stepSize: value < 10 ? 1 : 10
            editable: true
            value: page.cfg_panelMinutes
            textFromValue: value => i18nc("@label minutes", "%1 min", Number(value).toLocaleString(Qt.locale(), "f", 0))
            valueFromText: text => Logic.numberFromText(text, page.cfg_panelMinutes)
            onValueModified: page.cfg_panelMinutes = value
        }

        QQC2.SpinBox {
            Kirigami.FormData.label: i18nc("@label:spinbox", "Chart width:")
            visible: page.sizesChart
            from: Logic.MIN_CHART_WIDTH
            to: Logic.MAX_CHART_WIDTH
            stepSize: 10
            editable: true
            value: page.cfg_chartWidth
            textFromValue: value => i18nc("@label pixels", "%1 px", value)
            valueFromText: text => Logic.numberFromText(text, page.cfg_chartWidth)
            onValueModified: page.cfg_chartWidth = value
        }

        QQC2.SpinBox {
            Kirigami.FormData.label: i18nc("@label:spinbox share of the panel's height", "Chart height:")
            visible: page.sizesChart
            from: Logic.MIN_CHART_HEIGHT
            to: 100
            stepSize: 5
            editable: true
            value: page.cfg_chartHeight
            textFromValue: value => i18nc("@label share of the panel's height", "%1% of the panel", value)
            valueFromText: text => Logic.numberFromText(text, page.cfg_chartHeight)
            onValueModified: page.cfg_chartHeight = value
        }

        QQC2.Label {
            Layout.fillWidth: true
            Layout.maximumWidth: page.textWidth
            visible: page.hasChart
            text: i18n("Peaks show when tokens were being used; the busiest moment fills the height. The lines over them show how much of the session and of the week is left or used, from 0 to 100%. Choose them and their colors under Line Chart.")
            wrapMode: Text.WordWrap
            opacity: 0.7
        }

        QQC2.Label {
            Layout.fillWidth: true
            Layout.maximumWidth: page.textWidth
            visible: page.hasChart
            text: i18n("The chart uses the history, which saves the percentages of the last 7 days on this computer. You can turn it off under Line Chart.")
            wrapMode: Text.WordWrap
            opacity: 0.7
        }
    }
}
