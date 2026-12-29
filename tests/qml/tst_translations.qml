import QtQuick
import QtTest
import "../../plasmoid/contents/ui/Translations.js" as Translations

TestCase {
    name: "Translations"

    function test_languageSetting() {
        compare(Translations.resolved("pt_BR", ["en-US"]), "pt_BR")
        compare(Translations.resolved("en", ["pt-BR"]), "en")
        compare(Translations.resolved("auto", ["pt-BR", "en-US"]), "pt_BR")
        compare(Translations.resolved("auto", ["en-US", "pt-BR"]), "en")
        compare(Translations.resolved(undefined, []), "en")
    }

    function test_textsAreFilledIn() {
        compare(Translations.text("pt_BR", "Resets in %1", ["2h"]), "Renova em 2h")
        compare(Translations.text("en", "Resets in %1", ["2h"]), "Resets in 2h")
        compare(Translations.text("pt_BR", "%1%", [30]), "30%")
        compare(Translations.text("pt_BR", "%1 of %2", ["%2", "b"]), "%2 de b")
        compare(Translations.text("pt_BR", "Not in the table"), "Not in the table")
    }

    function test_plurals() {
        const count = (language, number) =>
            Translations.plural(language, "%1 available", "%1 available", [number])
        compare(count("pt_BR", 1), "1 disponível")
        compare(count("pt_BR", 2), "2 disponíveis")
        compare(Translations.plural("en", "%1 credit", "%1 credits", ["820"]), "820 credits")
        compare(Translations.plural("pt_BR", "%1 credit", "%1 credits", ["0"]), "0 crédito")
        compare(Translations.plural("en", "%1 credit", "%1 credits", ["0"]), "0 credits")
    }

    function test_helperMessages() {
        const translated = message => Translations.helperMessage("pt_BR", message)
        compare(translated("Claude is rate limited. Try again later."),
                "O Claude limitou as consultas. Tente mais tarde.")
        compare(translated("Codex usage request failed (503)."), "A consulta de uso do Codex falhou (503).")
        compare(translated("Not logged in. Run `gh auth login`."), "Sem login. Execute `gh auth login`.")
        compare(translated("Kiro needs you to sign in again. Open Kiro or run `kiro-cli login`."),
                "O Kiro precisa que você entre de novo. Abra o Kiro ou execute `kiro-cli login`.")
        compare(translated("Something new."), "Something new.")
        compare(translated(""), "")
        compare(Translations.helperMessage("en", "Codex could not be reached."), "Codex could not be reached.")
    }
}
