.pragma library
.import "TranslationsPtBr.js" as PtBr
.import "TranslationsEs.js" as Es
.import "TranslationsFr.js" as Fr
.import "TranslationsDe.js" as De

// The widget's own translations. KDE's catalogs follow the desktop's language;
// these follow the widget's Language setting, so it can speak Portuguese on an
// English desktop. `i18n` and its variants are redefined on top of this file
// in main.qml, config.qml, and the config pages.
//
// Each language has a file whose tables are plain JSON keyed by the English
// text, so that tests/test_translations.py can find a text without a
// translation. The helper prints its messages in English too. To add a
// language, add its file here and in the test.

const TABLES = { "pt_BR": PtBr, "es": Es, "fr": Fr, "de": De }

// For the Language setting, in their own names.
const LANGUAGES = [
    { value: "en", text: "English" },
    { value: "pt_BR", text: "Português (Brasil)" },
    { value: "es", text: "Español" },
    { value: "fr", text: "Français" },
    { value: "de", text: "Deutsch" }
]

// The language for the setting, or the desktop's first one for "auto". English
// stands in for languages without a translation.
function resolved(setting, systemLanguages) {
    if (LANGUAGES.some(language => language.value === setting))
        return setting
    const first = systemLanguages && systemLanguages.length > 0 ? String(systemLanguages[0]) : ""
    const code = first.toLowerCase().split(/[-_]/)[0]
    const match = LANGUAGES.find(language => language.value.split("_")[0] === code)
    return match ? match.value : "en"
}

function filled(message, args) {
    return message.replace(/%([1-9])/g, (placeholder, number) =>
        Number(number) <= args.length ? String(args[Number(number) - 1]) : placeholder)
}

function text(language, message, args) {
    const table = TABLES[language]
    const translated = table ? table.TEXTS[message] : undefined
    return filled(translated === undefined ? message : translated, args || [])
}

// Counted by the first argument, as in i18np.
function plural(language, singular, plural, args) {
    const count = Number(args[0])
    const table = TABLES[language]
    const translated = table ? table.PLURALS[singular + "|" + plural] : undefined
    if (translated)
        return filled(translated[count === 1 || (count === 0 && table.ZERO_IS_SINGULAR) ? 0 : 1], args)
    return filled(count === 1 ? singular : plural, args)
}

function shortLabel(language, label) {
    const table = TABLES[language]
    const translated = table ? table.SHORT_LABELS[label] : undefined
    return translated === undefined ? label : translated
}

const helperPatterns = {}

function helperMessage(language, message) {
    const table = TABLES[language]
    if (!table || !message)
        return message
    if (!helperPatterns[language]) {
        helperPatterns[language] = Object.keys(table.HELPER_MESSAGES).map(key => ({
            expression: new RegExp("^" + key.replace(/[.*+?^${}()|[\]\\]/g, "\\$&").replace(/%[1-9]/g, "(.+?)") + "$"),
            translated: table.HELPER_MESSAGES[key]
        }))
    }
    for (const pattern of helperPatterns[language]) {
        const match = pattern.expression.exec(message)
        if (match)
            return filled(pattern.translated, match.slice(1))
    }
    return message
}
