"""Every text people can see has a Portuguese translation."""

import ast
import json
import re
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parent.parent
CONTENTS = ROOT / "plasmoid" / "contents"
SOURCE = (CONTENTS / "ui" / "Translations.js").read_text(encoding="utf-8")
STRING = r'"((?:[^"\\]|\\.)*)"'
CALL = re.compile(rf"\b(i18n|i18nc|i18ncp)\(\s*{STRING}(?:\s*,\s*{STRING})?(?:\s*,\s*{STRING})?")


def _table(name):
    body = re.search(rf"^const {name} = (\{{.*?^\}})", SOURCE, re.MULTILINE | re.DOTALL)
    return json.loads(body.group(1))


TEXTS = _table("TEXTS")
PLURALS = _table("PLURALS")
SHORT_LABELS = _table("SHORT_LABELS")
HELPER_MESSAGES = _table("HELPER_MESSAGES")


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


def test_interface_texts_are_translated():
    texts, plurals = _interface_texts()
    assert len(texts) > 80 and len(plurals) == 5
    worded = {text for text in texts if re.search(r"[A-Za-z]", re.sub(r"%[1-9]", "", text))}
    assert worded - TEXTS.keys() == set()
    assert plurals - PLURALS.keys() == set()


def test_metric_names_are_translated_and_stay_distinct():
    assert _catalog("title") - TEXTS.keys() == set()
    assert _catalog("short_label") == SHORT_LABELS.keys()
    assert len(set(SHORT_LABELS.values())) == len(SHORT_LABELS)


def test_helper_messages_are_translated():
    messages = _helper_messages()
    assert len(messages) > 80
    patterns = [
        re.compile(re.sub(r"%[1-9]", "(.+?)", re.escape(key))) for key in HELPER_MESSAGES
    ]
    assert {text for text in messages if not any(p.fullmatch(text) for p in patterns)} == set()


@pytest.mark.parametrize("table", [TEXTS, HELPER_MESSAGES])
def test_translations_keep_the_placeholders(table):
    assert [key for key, value in table.items() if _placeholders(key) != _placeholders(value)] == []
