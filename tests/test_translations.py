"""Every text people can see is translated into every language."""

import ast
import json
import re
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parent.parent
CONTENTS = ROOT / "plasmoid" / "contents"
LANGUAGES = ["PtBr", "Es", "Fr", "De"]
STRING = r'"((?:[^"\\]|\\.)*)"'
CALL = re.compile(rf"\b(i18n|i18nc|i18ncp)\(\s*{STRING}(?:\s*,\s*{STRING})?(?:\s*,\s*{STRING})?")


def _table(language, name):
    source = (CONTENTS / "ui" / f"Translations{language}.js").read_text(encoding="utf-8")
    body = re.search(rf"^const {name} = (\{{.*?^\}})", source, re.MULTILINE | re.DOTALL)
    return json.loads(body.group(1))


every_language = pytest.mark.parametrize("language", LANGUAGES)


def _interface_texts():
    texts, plurals = set(), set()
    for path in CONTENTS.rglob("*.qml"):
        for name, first, second, third in CALL.findall(path.read_text(encoding="utf-8")):
            if name == "i18ncp":
                plurals.add(f"{second}|{third}")
            else:
                texts.add(second if name == "i18nc" else first)
    return texts, plurals


def _catalog(field):
    source = (CONTENTS / "ui" / "ProviderCatalog.js").read_text(encoding="utf-8")
    return set(re.findall(rf"\b{field}: {STRING}", source))


def _helper_messages():
    """The sentences in the helper's code, with a stand-in for each value."""
    package = ROOT / "src" / "ai_stamina_kde"
    paths = [*(package / "providers").glob("*.py"),
             package / "core" / "update.py", package / "core" / "snapshot.py"]
    messages = set()
    for path in paths:
        tree = ast.parse(path.read_text(encoding="utf-8"))
        skipped = set()
        for node in ast.walk(tree):
            if isinstance(node, ast.Expr):
                skipped.add(node.value)  # docstrings
            if isinstance(node, ast.JoinedStr):
                skipped.update(node.values)
        for node in ast.walk(tree):
            if node in skipped:
                continue
            if isinstance(node, ast.JoinedStr):
                text = "".join(
                    part.value if isinstance(part, ast.Constant) else "X1" for part in node.values
                )
            elif isinstance(node, ast.Constant) and isinstance(node.value, str):
                text = node.value
            else:
                continue
            if re.fullmatch(r"[A-Z].* .*\.", text):
                messages.add(text)
    # Never shown: an internal check whose message stays in the helper.
    return messages - {"Only loopback requests are allowed."}


def _placeholders(text):
    return sorted(re.findall(r"%[1-9]", text))


def test_every_language_file_is_listed():
    files = {path.stem.removeprefix("Translations") for path in (CONTENTS / "ui").glob("Translations?*.js")}
    assert files == set(LANGUAGES)


@every_language
def test_interface_texts_are_translated(language):
    texts, plurals = _interface_texts()
    assert len(texts) > 80 and len(plurals) == 5
    worded = {text for text in texts if re.search(r"[A-Za-z]", re.sub(r"%[1-9]", "", text))}
    assert worded - _table(language, "TEXTS").keys() == set()
    assert plurals - _table(language, "PLURALS").keys() == set()


@every_language
def test_metric_names_are_translated_and_stay_distinct(language):
    short_labels = _table(language, "SHORT_LABELS")
    assert _catalog("title") - _table(language, "TEXTS").keys() == set()
    assert _catalog("short_label") == short_labels.keys()
    assert len(set(short_labels.values())) == len(short_labels)


@every_language
def test_helper_messages_are_translated(language):
    messages = _helper_messages()
    assert len(messages) > 80
    patterns = [
        re.compile(re.sub(r"%[1-9]", "(.+?)", re.escape(key))) for key in _table(language, "HELPER_MESSAGES")
    ]
    assert {text for text in messages if not any(p.fullmatch(text) for p in patterns)} == set()


@every_language
@pytest.mark.parametrize("name", ["TEXTS", "HELPER_MESSAGES"])
def test_translations_keep_the_placeholders(language, name):
    table = _table(language, name)
    assert [key for key, value in table.items() if _placeholders(key) != _placeholders(value)] == []
