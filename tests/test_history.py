import json
import stat
from datetime import datetime, timedelta, timezone

import pytest

from ai_stamina_kde import cli
from ai_stamina_kde.core import history

NOW = datetime(2027, 1, 15, 9, 0, tzinfo=timezone.utc)
MINUTE = timedelta(minutes=1)


def _snapshot(used, at=NOW, status="ok", provider_id="claude"):
    return {
        "schema_version": 2,
        "providers": [{
            "provider_id": provider_id,
            "status": status,
            "last_updated": at.isoformat(),
            "windows": [{"kind": "session", "used_percent": used}],
        }],
    }


def _record(path, used, at, **changes):
    return history.record(_snapshot(used, at, **changes), path, at)


@pytest.fixture
def path(tmp_path):
    return tmp_path / "ai-stamina-kde" / "history.json"


def test_readings_accumulate_in_a_private_file(path):
    _record(path, 10, NOW)
    result = _record(path, 12.34, NOW + 5 * MINUTE)
    start = int(NOW.timestamp())
    assert result == {"claude": {"session": [[start, 10.0], [start + 300, 12.3]]}}
    assert json.loads(path.read_text())["providers"] == result
    assert stat.S_IMODE(path.stat().st_mode) == 0o600
    assert stat.S_IMODE(path.parent.stat().st_mode) == 0o700


def test_a_flat_stretch_keeps_only_its_ends(path):
    for step in range(10):
        result = _record(path, 10, NOW + step * MINUTE)
    result = _record(path, 20, NOW + 10 * MINUTE)
    start = int(NOW.timestamp())
    assert result["claude"]["session"] == [[start, 10.0], [start + 540, 10.0], [start + 600, 20.0]]


def test_failures_and_repeated_readings_add_nothing(path):
    first = _record(path, 10, NOW)
    assert _record(path, 0, NOW + MINUTE, status="rate_limited") == first
    assert history.record(_snapshot(50, NOW), path, NOW + MINUTE) == first


def test_old_readings_and_ones_from_the_future_are_dropped(path):
    _record(path, 10, NOW)
    _record(path, 10, NOW + timedelta(days=30), provider_id="codex")
    later = NOW + timedelta(days=8)
    assert _record(path, 30, later) == {"claude": {"session": [[int(later.timestamp()), 30.0]]}}


@pytest.mark.parametrize("text", ["", "{", "[]", '{"schema":1,"providers":{"claude":{"session":[1]}}}'])
def test_a_damaged_file_starts_over(path, text):
    path.parent.mkdir()
    path.write_text(text)
    assert len(_record(path, 10, NOW)["claude"]["session"]) == 1


def test_remove(path):
    history.remove(path)
    assert not path.parent.exists()
    _record(path, 10, NOW)
    history.remove(path)
    assert not path.exists()


def test_path_follows_an_absolute_state_home(monkeypatch, tmp_path):
    monkeypatch.setenv("XDG_STATE_HOME", str(tmp_path))
    assert history.history_path() == tmp_path / "ai-stamina-kde" / "history.json"
    monkeypatch.setenv("XDG_STATE_HOME", "relative")
    monkeypatch.setenv("HOME", str(tmp_path))
    assert history.history_path() == tmp_path / ".local/state/ai-stamina-kde/history.json"


def test_cli_includes_history_only_when_asked(monkeypatch, capsys, tmp_path):
    monkeypatch.setenv("XDG_STATE_HOME", str(tmp_path))
    monkeypatch.setattr(
        cli, "collect_snapshot", lambda **kwargs: _snapshot(10, datetime.now(timezone.utc))
    )
    assert cli.main([]) == 0
    assert "history" not in json.loads(capsys.readouterr().out)
    assert not any(tmp_path.iterdir())
    assert cli.main(["--history"]) == 0
    assert json.loads(capsys.readouterr().out)["history"]["claude"]["session"][0][1] == 10
    assert cli.main(["--history-remove"]) == 0
    assert not history.history_path().exists()


def test_cli_still_prints_the_reading_when_history_fails(monkeypatch, capsys):
    monkeypatch.setattr(cli, "collect_snapshot", lambda **kwargs: _snapshot(10))
    monkeypatch.setattr(
        history, "record", lambda payload: (_ for _ in ()).throw(OSError("disk full"))
    )
    assert cli.main(["--history"]) == 0
    output = capsys.readouterr()
    assert json.loads(output.out)["providers"]
    assert "disk full" in output.err
