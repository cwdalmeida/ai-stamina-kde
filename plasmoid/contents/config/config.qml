import QtQuick
import org.kde.plasma.configuration
import org.kde.plasma.plasmoid
import "../ui/Translations.js" as Translations

// Plasma adds its own Keyboard Shortcuts and About pages after these. About
// shows what metadata.json says.
ConfigModel {
    id: model

    function i18n(message) {
        return Translations.text(
            Translations.resolved(Plasmoid.configuration.language, Qt.locale().uiLanguages), message
        )
    }

    ConfigCategory {
        name: model.i18n("General")
        icon: "configure"
        source: "configGeneral.qml"
    }
    ConfigCategory {
        name: model.i18n("Panel")
        icon: "view-list-icons"
        source: "configPanel.qml"
    }
    ConfigCategory {
        name: model.i18n("Line Chart")
        icon: "office-chart-line"
        source: "configLineChart.qml"
    }
    ConfigCategory {
        name: model.i18n("Tools")
        icon: "applications-development"
        source: "configTools.qml"
    }
}
