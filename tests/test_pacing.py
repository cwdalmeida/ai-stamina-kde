import json
import os
import stat
import threading
from datetime import datetime, timedelta, timezone

import pytest

from ai_stamina_kde import cli
from ai_stamina_kde.core import history, pacing
from ai_stamina_kde.core.auth import ClaudeAuthStore
from ai_stamina_kde.core.model import (
    FailureKind,
    ProviderStatus,
    ProviderUsage,
    Refusal,
    UsageWindow,
)
from ai_stamina_kde.core.snapshot import build_snapshot
from helpers import environment

NOW = datetime(2027, 1, 15, 9, 0, tzinfo=timezone.utc)
MINUTE = timedelta(minutes=1)


def usage(provider_id="claude", used=20.0, at=NOW):
    return ProviderUsage(
        provider_id=provider_id, display_name=provider_id, icon="", plan="Pro",
        status=ProviderStatus.OK, error_message=None, last_updated=at,
        windows=[UsageWindow("Session", "session", used, None)],
    )


def failure(kind, retry_at=None, refusal=None):
    status = (
        ProviderStatus.RATE_LIMITED if kind is FailureKind.RATE_LIMITED else ProviderStatus.ERROR
    )
    return ProviderUsage(
        provider_id="claude", display_name="claude", icon="", plan=None,
        status=status, error_message="failed", failure_kind=kind, retry_at=retry_at,
        refusal=refusal,
    )


class Widget:
    """Refreshes as a freshly started widget does: it remembers nothing."""

    def __init__(self, tmp_path):
        self.login = tmp_path / "claude" / ".credentials.json"
        self.login.parent.mkdir()
        self.login.write_text('{"claudeAiOauth": {"accessToken": "a"}}')
        self.path = tmp_path / "state" / "waits.json"
        self.now = NOW
        self.answer = usage()
        self.reads = []
        self.details = []

    def collector(self, *, provider_ids, environment, reset_details, **options):
        self.reads.append(provider_ids)
        if "claude" in provider_ids:
            self.details.append(list(reset_details))
        answers = [
            self.answer if provider_id == "claude" else usage(provider_id)
            for provider_id in provider_ids
        ]
        return build_snapshot(answers, installed_provider_ids=["claude", "codex"])

    def refresh(self, after=timedelta(0), answer=None, provider_ids=("claude",)):
        self.now += after
        if answer is not None:
            self.answer = answer
        return pacing.collect(
            provider_ids,
            path=self.path,
            environment=environment({"CLAUDE_CONFIG_DIR": str(self.login.parent)}),
            now=lambda: self.now,
            collector=self.collector,
            # A freshly started widget always asks for them.
            reset_details=["claude", "codex"],
        )

    @property
    def refusals(self):
        return json.loads(self.path.read_text())["providers"]["claude"]["refusals"]

    def claude_code_reads(self, at, used=25.0, account="me", signed_in="me"):
        """Claude Code asks for its usage itself, and keeps the answer."""
        (self.login.parent / ".claude.json").write_text(json.dumps({
            "oauthAccount": {"accountUuid": signed_in},
            "cachedUsageUtilization": {
                "fetchedAtMs": at.timestamp() * 1000,
                "accountUuid": account,
                "utilization": {
                    "five_hour": {"utilization": used, "resets_at": None},
                    "extra_usage": {"is_enabled": False},
                },
            },
        }))

    @property
    def claude_reads(self):
        return sum("claude" in ids for ids in self.reads)


@pytest.fixture
def widget(tmp_path):
    return Widget(tmp_path)


def wait_of(payload, now):
    return datetime.fromisoformat(payload["waits"]["claude"]) - now


def test_a_restarted_widget_shows_the_saved_reading_and_does_not_read(widget):
    first = widget.refresh()
    assert "held" not in first["providers"][0]
    assert wait_of(first, NOW) == pacing.READ_INTERVAL - pacing.REFRESH_SLACK

    again = widget.refresh(29 * MINUTE)
    assert widget.claude_reads == 1
    assert again["providers"] == [{**first["providers"][0], "held": True}]
    assert again["waits"] == first["waits"]

    widget.refresh(MINUTE)
    assert widget.claude_reads == 2


@pytest.mark.parametrize("interval, spacing", [(1, 30), (5, 30), (15, 30), (30, 30), (60, 60)])
def test_every_refresh_setting_reads_claude_no_more_than_half_hourly(widget, interval, spacing):
    read_at = []
    for minute in range(0, 181, interval):
        before = widget.claude_reads
        widget.now = NOW + minute * MINUTE
        # The refresh takes a moment, so the wait starts after the tick.
        times = iter([widget.now])
        pacing.collect(
            ["claude"], path=widget.path,
            environment=environment({"CLAUDE_CONFIG_DIR": str(widget.login.parent)}),
            now=lambda: next(times, widget.now + timedelta(seconds=5)),
            collector=widget.collector,
        )
        if widget.claude_reads > before:
            read_at.append(minute)
    assert read_at == list(range(0, 181, spacing))


def test_other_tools_are_read_at_every_refresh(widget):
    widget.refresh(provider_ids=["claude", "codex"])
    payload = widget.refresh(MINUTE, provider_ids=["codex", "claude"])
    assert widget.reads == [["claude", "codex"], ["codex"]]
    assert {item["provider_id"]: item.get("held") for item in payload["providers"]} == {
        "codex": None, "claude": True,
    }
    assert set(payload["waits"]) == {"claude"}


def test_a_rate_limit_and_the_last_reading_survive_a_restart(widget):
    widget.refresh()
    widget.now += 30 * MINUTE
    limited = widget.refresh(
        answer=failure(FailureKind.RATE_LIMITED, widget.now + 59 * MINUTE)
    )
    assert limited["providers"][0]["status"] == "rate_limited"
    assert wait_of(limited, widget.now) == 59 * MINUTE

    held = widget.refresh(58 * MINUTE)["providers"][0]
    assert widget.claude_reads == 2
    assert held["status"] == "stale" and held["failure_kind"] == "rate_limited"
    assert held["windows"][0]["used_percent"] == 20
    assert held["retry_at"] == limited["waits"]["claude"]

    assert widget.refresh(MINUTE, usage(used=30.0))["providers"][0]["status"] == "ok"


def test_a_rate_limit_without_an_earlier_reading_still_waits(widget):
    widget.refresh(answer=failure(FailureKind.RATE_LIMITED))
    held = widget.refresh(MINUTE)["providers"][0]
    assert widget.claude_reads == 1
    assert held["status"] == "rate_limited" and held["held"] and held["retry_at"]


def test_consecutive_rate_limits_wait_from_half_an_hour_up_to_an_hour(widget):
    waits = []
    for _ in range(3):
        payload = widget.refresh(answer=failure(FailureKind.RATE_LIMITED, widget.now + MINUTE))
        waits.append(wait_of(payload, widget.now))
        assert payload["providers"][0]["retry_at"] == payload["waits"]["claude"]
        widget.now += waits[-1]
    assert waits == [30 * MINUTE, 60 * MINUTE, 60 * MINUTE]
    # A good reading forgets them.
    widget.refresh(answer=usage())
    widget.now += 30 * MINUTE
    payload = widget.refresh(answer=failure(FailureKind.RATE_LIMITED))
    assert wait_of(payload, widget.now) == 30 * MINUTE


def test_refused_reset_grants_are_left_out_for_a_day(widget):
    refused = failure(FailureKind.RATE_LIMITED, refusal=Refusal("reset_grants", "3600"))
    widget.refresh(answer=refused)
    logged = [{"at": NOW.isoformat(), "request": "reset_grants", "retry_after": "3600"}]
    assert widget.refusals == logged

    # The usage alone, so the grants can't get every other read refused.
    widget.refresh(60 * MINUTE, usage())
    widget.refresh(22 * 60 * MINUTE)
    widget.refresh(60 * MINUTE)
    assert widget.details == [["claude", "codex"], ["codex"], ["codex"], ["claude", "codex"]]
    # Good readings keep the log.
    assert widget.refusals == logged


def test_the_read_after_any_rate_limit_asks_for_the_usage_alone(widget):
    widget.refresh(answer=failure(FailureKind.RATE_LIMITED, refusal=Refusal("usage", None)))
    widget.refresh(60 * MINUTE, usage())
    widget.refresh(60 * MINUTE)
    assert widget.details == [["claude", "codex"], ["codex"], ["claude", "codex"]]


def test_only_the_last_refusals_are_kept(widget):
    for index in range(pacing.REFUSALS_KEPT + 2):
        widget.refresh(
            60 * MINUTE, failure(FailureKind.RATE_LIMITED, refusal=Refusal("usage", str(index)))
        )
    widget.claude_code_reads(widget.now + MINUTE)
    widget.refresh(31 * MINUTE, usage())
    kept = [refusal["retry_after"] for refusal in widget.refusals]
    assert kept == [str(index) for index in range(2, pacing.REFUSALS_KEPT + 2)]


def test_a_wait_saved_before_refusals_were_kept_still_holds(widget):
    widget.refresh(answer=failure(FailureKind.RATE_LIMITED))
    saved = json.loads(widget.path.read_text())
    del saved["providers"]["claude"]["refusals"]
    widget.path.write_text(json.dumps(saved))
    widget.refresh(MINUTE)
    assert widget.claude_reads == 1
    widget.refresh(60 * MINUTE, usage())
    assert widget.details[-1] == ["codex"] and widget.refusals == []


def used_percent(payload):
    return payload["providers"][0]["windows"][0]["used_percent"]


def test_claude_codes_own_reading_is_shown_and_starts_the_wait_over(widget):
    widget.refresh()
    read_at = NOW + 16 * MINUTE
    widget.claude_code_reads(read_at)

    # Claude Code asked 14 minutes ago, so the helper doesn't.
    held = widget.refresh(30 * MINUTE)
    assert widget.claude_reads == 1
    assert held["providers"][0]["status"] == "ok" and held["providers"][0]["held"]
    assert used_percent(held) == 25
    assert held["providers"][0]["last_updated"] == read_at.isoformat()
    assert wait_of(held, read_at) == pacing.READ_INTERVAL - pacing.REFRESH_SLACK

    after = widget.refresh(16 * MINUTE, usage(used=30.0, at=NOW + 46 * MINUTE))
    assert widget.claude_reads == 2 and used_percent(after) == 30
    # The older reading in Claude Code's file never replaces a newer one.
    assert used_percent(widget.refresh(MINUTE)) == 30


def test_claude_codes_own_reading_spares_the_first_one(widget):
    widget.claude_code_reads(NOW - 10 * MINUTE)
    assert used_percent(widget.refresh()) == 25
    assert widget.claude_reads == 0


def test_a_rate_limit_keeps_its_wait_and_shows_claude_codes_earlier_reading(widget):
    widget.refresh()
    widget.now += 30 * MINUTE
    limited = widget.refresh(answer=failure(FailureKind.RATE_LIMITED, widget.now + 60 * MINUTE))
    widget.claude_code_reads(NOW + 16 * MINUTE)

    held = widget.refresh(MINUTE)
    assert held["providers"][0]["status"] == "stale" and used_percent(held) == 25
    assert held["waits"] == limited["waits"]

    # Once Claude Code is answered again, the limit is over.
    widget.claude_code_reads(NOW + 40 * MINUTE, used=35.0)
    held = widget.refresh(10 * MINUTE)
    assert held["providers"][0]["status"] == "ok" and used_percent(held) == 35
    assert widget.claude_reads == 2


@pytest.mark.parametrize("spoil", [
    lambda widget: widget.claude_code_reads(NOW - MINUTE, account="someone else"),
    lambda widget: widget.claude_code_reads(NOW + MINUTE),
    lambda widget: widget.claude_code_reads(NOW - 31 * MINUTE),
    lambda widget: (widget.login.parent / ".claude.json").write_text("{"),
    lambda widget: (widget.login.parent / ".claude.json").write_text("[]"),
    lambda widget: (widget.login.parent / ".claude.json").write_text(
        '{"oauthAccount": {"accountUuid": "me"}, "cachedUsageUtilization":'
        ' {"accountUuid": "me", "fetchedAtMs": 1, "utilization": null}}'
    ),
    lambda widget: (widget.claude_code_reads(NOW - MINUTE), widget.login.write_text("{}")),
])
def test_an_unusable_reading_of_claude_codes_is_ignored(widget, spoil):
    spoil(widget)
    assert used_percent(widget.refresh()) == 20
    assert widget.claude_reads == 1


def test_claude_codes_state_is_in_the_home_folder_by_default(monkeypatch, tmp_path):
    monkeypatch.setenv("HOME", str(tmp_path))
    assert ClaudeAuthStore(environment()).state_path() == tmp_path / ".claude.json"


def test_repeated_failures_stop_asking_at_every_refresh(widget):
    first = widget.refresh(answer=failure(FailureKind.TRANSIENT))
    assert first["waits"] == {}
    second = widget.refresh(MINUTE)
    assert wait_of(second, widget.now) == pacing.FAILURE_WAIT
    widget.refresh(4 * MINUTE)
    assert widget.claude_reads == 2
    widget.refresh(MINUTE)
    assert widget.claude_reads == 3


def test_an_authentication_failure_forgets_the_reading(widget):
    widget.refresh()
    widget.refresh(30 * MINUTE, failure(FailureKind.AUTHENTICATION))
    widget.refresh(MINUTE)
    assert widget.refresh(MINUTE)["providers"][0]["windows"] == []


def test_a_new_sign_in_ends_the_wait(widget):
    widget.refresh(answer=failure(FailureKind.RATE_LIMITED))
    widget.login.write_text('{"new": true}')
    widget.refresh(MINUTE, usage())
    assert widget.claude_reads == 2
    # A login the read itself renewed is not a new sign-in.
    collector = widget.collector

    def renewing(**options):
        widget.login.write_text('{"renewed by the helper": true}')
        return collector(**options)

    widget.collector = renewing
    widget.refresh(30 * MINUTE)
    widget.refresh(MINUTE)
    assert widget.claude_reads == 3


@pytest.mark.parametrize("contents", [
    "", "[]", "{}", '{"schema": 1, "providers": {"claude": {}}}',
    '{"schema": 1, "providers": {"claude": null}}', '{"schema": 9, "providers": {}}',
])
def test_a_damaged_file_is_replaced(widget, contents):
    widget.path.parent.mkdir()
    widget.path.write_text(contents)
    assert widget.refresh()["providers"][0]["status"] == "ok"
    widget.refresh(MINUTE)
    assert widget.claude_reads == 1


def test_a_wait_saved_by_a_clock_set_ahead_is_ignored(widget):
    widget.refresh()
    widget.refresh(timedelta(days=-1))
    assert widget.claude_reads == 2


def test_the_wait_is_reported_when_it_cannot_be_saved(widget):
    widget.path.parent.write_text("not a folder")
    assert wait_of(widget.refresh(), NOW) > 29 * MINUTE


def test_the_file_is_private_and_kept_apart_from_the_history(widget, monkeypatch, tmp_path):
    widget.refresh()
    assert stat.S_IMODE(widget.path.stat().st_mode) == 0o600
    assert stat.S_IMODE(widget.path.parent.stat().st_mode) == 0o700
    monkeypatch.setenv("XDG_STATE_HOME", str(tmp_path))
    assert pacing.waits_path() == tmp_path / "ai-stamina-kde" / "waits.json"
    assert pacing.waits_path() != history.history_path()


def test_two_widgets_refreshing_at_once_read_claude_once(widget):
    collector = widget.collector
    started, release = threading.Event(), threading.Event()

    def slow(**options):
        started.set()
        release.wait(5)
        return collector(**options)

    widget.collector = slow
    results = []
    threads = [
        threading.Thread(target=lambda: results.append(widget.refresh())) for _ in range(2)
    ]
    threads[0].start()
    assert started.wait(5)
    threads[1].start()
    threads[1].join(0.2)
    assert threads[1].is_alive()
    release.set()
    for thread in threads:
        thread.join(5)
    assert widget.claude_reads == 1
    assert [bool(item["providers"][0].get("held")) for item in results] == [False, True]


def test_cli_paces_only_when_asked(monkeypatch, capsys, tmp_path):
    monkeypatch.setenv("XDG_STATE_HOME", str(tmp_path / "state"))
    monkeypatch.setenv("CLAUDE_CONFIG_DIR", str(tmp_path))
    reads = []

    def collector(*, provider_ids, **options):
        reads.append(provider_ids)
        return build_snapshot(
            [usage(item, at=datetime.now(timezone.utc)) for item in provider_ids],
            installed_provider_ids=["claude"],
        )

    monkeypatch.setattr(cli, "collect_snapshot", collector)
    assert cli.main(["--providers=claude"]) == 0
    assert "waits" not in json.loads(capsys.readouterr().out)
    assert not os.path.exists(tmp_path / "state")
    for _ in range(2):
        assert cli.main(["--providers=claude", "--pace", "--history"]) == 0
    payload = json.loads(capsys.readouterr().out.splitlines()[-1])
    assert reads == [["claude"], ["claude"], []]
    assert payload["providers"][0]["held"]
    assert len(payload["history"]["claude"]["session"]) == 1
