import json
import os
from datetime import datetime, timedelta, timezone

import pytest

from ai_stamina_kde import cli
from ai_stamina_kde.core import tokens
from ai_stamina_kde.core.snapshot import collect_snapshot
from helpers import environment

NOW = datetime(2027, 1, 15, 9, 0, tzinfo=timezone.utc)
SECRET = "a private conversation"


def ago(minutes):
    return (NOW - timedelta(minutes=minutes)).isoformat().replace("+00:00", "Z")


def at(minutes):
    return int((NOW - timedelta(minutes=minutes)).timestamp())


def claude(minutes, key="m1", new=10, cached=1000, output=5):
    return {
        "type": "assistant", "timestamp": ago(minutes), "uuid": f"u-{key}",
        "message": {
            "id": key, "content": [{"type": "text", "text": SECRET}],
            "usage": {
                "input_tokens": new, "cache_creation_input_tokens": 100,
                "cache_read_input_tokens": cached, "output_tokens": output,
            },
        },
    }


def codex(minutes, total, used=50, cached=40, output=7):
    def usage(value):
        return {
            "input_tokens": value, "cached_input_tokens": cached, "output_tokens": output,
            "total_tokens": value + output,
        }

    return {
        "type": "event_msg", "timestamp": ago(minutes),
        "payload": {
            "type": "token_count",
            "info": {"total_token_usage": usage(total), "last_token_usage": usage(used)},
        },
    }


@pytest.fixture(autouse=True)
def homes(tmp_path, monkeypatch):
    monkeypatch.setenv("CLAUDE_CONFIG_DIR", str(tmp_path / "claude"))
    monkeypatch.setenv("CODEX_HOME", str(tmp_path / "codex"))
    return tmp_path


def write(path, *lines, ending="\n"):
    path.parent.mkdir(parents=True, exist_ok=True)
    texts = [line if isinstance(line, str) else json.dumps(line) for line in lines]
    path.write_text("\n".join(texts) + ending)
    os.utime(path, (NOW.timestamp(), NOW.timestamp()))
    return path


def collect(provider_id, minutes=60):
    return tokens.collect([provider_id], minutes, NOW)[provider_id]


def test_claude_answers_count_once_without_the_cache(homes):
    write(
        homes / "claude/projects/one/a.jsonl",
        claude(30), claude(30), claude(29.5, output=9),
        {"type": "user", "timestamp": ago(20), "message": {"content": 'about "usage"'}},
        claude(10, "m2"),
    )
    # A subagent's file, below its session's.
    write(homes / "claude/projects/one/a/subagents/b.jsonl", claude(5, "m3"))
    assert collect("claude") == [[at(30), 119], [at(10), 115], [at(5), 115]]


def test_codex_answers_count_once_across_continued_sessions(homes):
    write(homes / "codex/sessions/2027/01/15/a.jsonl", codex(30, 50), codex(20, 100), codex(19, 100))
    # Continuing a session copies its counts with the time of the copy.
    write(homes / "codex/sessions/2027/01/15/b.jsonl", codex(10, 50), codex(10, 100), codex(5, 150))
    write(homes / "codex/archived_sessions/c.jsonl", codex(2, 999))
    assert collect("codex") == [[at(30), 17], [at(20), 17], [at(5), 17], [at(2), 17]]


def test_only_the_chosen_period_is_read(homes, monkeypatch):
    path = write(
        homes / "claude/projects/one/a.jsonl", *(claude(100 - step, f"m{step}") for step in range(100))
    )
    # Blocks smaller than a line, so lines are put together across them.
    monkeypatch.setattr(tokens, "_BLOCK", 100)
    assert list(tokens._lines_backwards(path)) == [b"", *reversed(path.read_bytes().splitlines())]
    assert [moment for moment, _ in collect("claude", 10)] == [at(minute) for minute in range(10, 0, -1)]

    parsed = []
    parse = tokens._claude_answer
    list(tokens._recent(path, b'"usage"', lambda line: parsed.append(1) or parse(line), at(10)))
    assert len(parsed) == 11


def test_unreadable_lines_are_skipped(homes):
    write(
        homes / "claude/projects/one/a.jsonl",
        claude(10), '{"usage"', '["usage"]', '{"type": "assistant", "message": {"usage": null}}',
        json.dumps(claude(1, "m9"))[:-30],
        ending="",
    )
    write(homes / "codex/sessions/a.jsonl", codex(10, 50), {
        "type": "event_msg", "timestamp": ago(5), "payload": {"type": "token_count", "info": None},
    })
    assert len(collect("claude")) == 1
    assert len(collect("codex")) == 1


def test_files_untouched_since_are_not_opened(homes, monkeypatch):
    path = write(homes / "claude/projects/one/a.jsonl", claude(90))
    os.utime(path, (at(90), at(90)))
    monkeypatch.setattr(tokens, "_recent", lambda *args: pytest.fail("opened"))
    assert collect("claude") == []


def test_a_tool_without_session_files_is_left_out(homes):
    (homes / "codex/sessions").mkdir(parents=True)
    assert tokens.collect(["claude", "codex"], 60, NOW) == {"codex": []}


def test_long_periods_are_summed(homes):
    week = 7 * 24 * 60
    write(
        homes / "claude/projects/one/a.jsonl",
        *(claude(minute, f"m{minute}") for minute in range(week - 1, 0, -2)),
    )
    result = collect("claude", week)
    assert len(result) <= tokens.MAXIMUM_SUMS + 1
    assert sum(used for _, used in result) == 115 * len(range(week - 1, 0, -2))


def test_cli_prints_counts_and_nothing_else(homes, monkeypatch, capsys):
    write(homes / "claude/projects/one/a.jsonl", {**claude(0), "timestamp": datetime.now(timezone.utc).isoformat()})
    monkeypatch.setattr(cli, "collect_snapshot", lambda **options: pytest.fail("contacted a provider"))
    assert cli.main(["--tokens=claude,codex", "--tokens-minutes=5"]) == 0
    output = capsys.readouterr().out
    assert SECRET not in output and str(homes) not in output
    payload = json.loads(output)
    assert set(payload) == {"schema_version", "tokens"}
    assert payload["tokens"]["claude"][0][1] == 115
    with pytest.raises(SystemExit):
        cli.main(["--tokens=cursor"])


def test_the_snapshot_says_where_moved_folders_are():
    def folders(values):
        return collect_snapshot(
            provider_ids=[], environment=environment(values), installed_provider_ids=set()
        )["folders"]

    assert folders({}) == {}
    assert folders({"CODEX_HOME": "/moved"}) == {"CODEX_HOME": "/moved"}
