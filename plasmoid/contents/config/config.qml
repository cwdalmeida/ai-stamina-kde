import QtQuick
import org.kde.plasma.configuration
import org.kde.plasma.plasmoid
import "../ui/Translations.js" as Translations

ConfigModel {
    ConfigCategory {
        name: Translations.text(
            Translations.resolved(Plasmoid.configuration.language, Qt.locale().uiLanguages), "Settings"
        )
        icon: "configure"
        source: "configGeneral.qml"
    }
}
