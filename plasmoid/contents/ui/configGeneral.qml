import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kcmutils as KCM
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as Plasma5Support
import "Translations.js" as Translations

KCM.SimpleKCM {
    id: page

    property string cfg_language: "pt_BR"
    property string cfg_languageDefault: "pt_BR"
    property string cfg_usageMode: "remaining"
    property string cfg_usageModeDefault: "remaining"
    property int cfg_refreshInterval: 300
    property int cfg_refreshIntervalDefault: 300
    property bool cfg_usageSharing: false
    property bool cfg_usageSharingDefault: false

    readonly property string version: "0.2.1"
    // Follows the choice before it is applied, as a preview.
    readonly property string language: Translations.resolved(page.cfg_language, Qt.locale().uiLanguages)
    property var updateInfo: null
    property string updateMessage: ""
    property bool checkingUpdate: false
    // The form lays descriptions out on one line unless they are told to wrap.
    readonly property real textWidth: Math.min(page.width * 0.75, Kirigami.Units.gridUnit * 32)
    readonly property var languageChoices: [
        { value: "auto", text: i18n("Automatic") }
    ].concat(Translations.LANGUAGES)
    readonly property var refreshChoices: [
        { value: 60, text: i18n("Every minute") },
        { value: 300, text: i18n("Every 5 minutes") },
        { value: 900, text: i18n("Every 15 minutes") },
        { value: 1800, text: i18n("Every 30 minutes") },
        { value: 3600, text: i18n("Every hour") }
    ]

    // These stand in for KDE's functions of the same names here and in every
    // component inside, so texts follow the widget's Language setting.
    function i18n(message, ...args) {
        return Translations.text(page.language, message, args)
    }

    function i18nc(context, message, ...args) {
        return Translations.text(page.language, message, args)
    }

    function refreshIndex(value) {
        for (let index = 0; index < page.refreshChoices.length; index++) {
            if (page.refreshChoices[index].value === value)
                return index
        }
        return 1
    }

    function checkForUpdates() {
        page.checkingUpdate = true
        page.updateMessage = ""
        updateSource.connectSource("python3 -m ai_stamina_kde --check-update")
    }

    Component.onCompleted: page.cfg_refreshInterval = page.refreshChoices[page.refreshIndex(page.cfg_refreshInterval)].value

    Plasma5Support.DataSource {
        id: updateSource
        engine: "executable"
        connectedSources: []
        onNewData: (source, data) => {
            updateSource.disconnectSource(source)
            page.checkingUpdate = false
            try {
                const payload = JSON.parse((data["stdout"] || "").toString())
                page.updateInfo = payload.update || null
                if (page.updateInfo.error)
                    page.updateMessage = Translations.helperMessage(page.language, page.updateInfo.error)
                else if (page.updateInfo.update_available)
                    page.updateMessage = i18n("Version %1 is available.", page.updateInfo.latest_version)
                else
                    page.updateMessage = i18n("AI Stamina is up to date.")
            } catch (error) {
                page.updateMessage = i18n("Could not check for updates.")
            }
        }
    }

    Kirigami.FormLayout {
        QQC2.ComboBox {
            Kirigami.FormData.label: i18n("Language:")
            textRole: "text"
            valueRole: "value"
            model: page.languageChoices
            currentIndex: Math.max(0, page.languageChoices.findIndex(
                choice => choice.value === page.cfg_language))
            onActivated: page.cfg_language = currentValue
        }

        QQC2.ComboBox {
            Kirigami.FormData.label: i18n("Show:")
            model: [i18n("How much is left"), i18n("How much is used")]
            currentIndex: page.cfg_usageMode === "used" ? 1 : 0
            onActivated: page.cfg_usageMode = currentIndex === 1 ? "used" : "remaining"
        }

        QQC2.ComboBox {
            Kirigami.FormData.label: i18n("Refresh:")
            textRole: "text"
            valueRole: "value"
            model: page.refreshChoices
            currentIndex: page.refreshIndex(page.cfg_refreshInterval)
            onActivated: page.cfg_refreshInterval = currentValue
        }

        QQC2.Label {
            Kirigami.FormData.label: i18n("Startup:")
            Layout.fillWidth: true
            text: i18n("Starts with Plasma while the widget stays on a panel.")
            wrapMode: Text.WordWrap
        }

        Kirigami.Separator {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: i18n("Sharing")
        }

        QQC2.CheckBox {
            text: i18n("Share with other apps")
            checked: page.cfg_usageSharing
            onToggled: page.cfg_usageSharing = checked
        }

        QQC2.Label {
            Layout.fillWidth: true
            Layout.maximumWidth: page.textWidth
            text: i18n("Saves your limits to ~/.local/state/ai-usage/usage.json after every refresh, so terminals and other apps can show them. It never holds a sign-in token.")
            wrapMode: Text.WordWrap
            opacity: 0.7
        }

        Kirigami.Separator {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: i18n("Widget")
        }

        RowLayout {
            Kirigami.FormData.label: i18n("Version:")
            spacing: Kirigami.Units.largeSpacing

            QQC2.Label {
                text: page.version
            }
            QQC2.Button {
                text: page.checkingUpdate ? i18n("Checking…") : i18n("Check for Updates")
                icon.name: "software-update-available"
                enabled: !page.checkingUpdate
                onClicked: page.checkForUpdates()
            }
        }

        QQC2.Label {
            visible: page.updateMessage !== ""
            Layout.fillWidth: true
            Layout.maximumWidth: page.textWidth
            text: page.updateMessage
            wrapMode: Text.WordWrap
            opacity: 0.7
        }

        QQC2.Button {
            text: i18n("Remove Widget…")
            icon.name: "edit-delete"
            onClicked: {
                const dialog = removeDialogFactory.createObject(page)
                if (dialog)
                    dialog.open()
            }
        }
    }

    Component {
        id: removeDialogFactory

        QQC2.Dialog {
            parent: page
            anchors.centerIn: parent
            modal: true
            title: i18n("Remove AI Stamina?")
            standardButtons: QQC2.Dialog.Cancel | QQC2.Dialog.Ok
            onAccepted: Plasmoid.internalAction("remove").trigger()
            onClosed: destroy()

            QQC2.Label {
                width: Kirigami.Units.gridUnit * 18
                text: i18n("This removes the widget from the panel. Your tools' logins are not changed.")
                wrapMode: Text.WordWrap
            }
        }
    }
}
