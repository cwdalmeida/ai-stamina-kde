"""How often Claude may be read, remembered across Plasma restarts.

Anthropic answers frequent usage reads with up to an hour of ``429``s, and
counts them per account. With ``--pace`` the helper keeps when Claude may be
read next, and the reading to show until then, in
``$XDG_STATE_HOME/ai-stamina-kde/waits.json`` (``~/.local/state`` by default).
The wait then holds after a restart and for every widget on the computer.

Claude Code reads the same endpoint for itself, which may count too. Its reading
is used like one of the helper's, and the wait starts over from it.

Anthropic doesn't document the limit, so the file also keeps the last refusals:
when, which request, and the wait Anthropic asked for.
"""

from __future__ import annotations

import fcntl
import json
import os
from collections.abc import Callable, Iterable, Iterator
from contextlib import contextmanager
from datetime import datetime, timedelta, timezone
from pathlib import Path
from typing import Optional

from .catalog import PROVIDER_IDS
from .environment import LoginShellEnvironment
from .history import history_path
from .model import FailureKind
from .snapshot import collect_snapshot, login_tags, provider_dict
from .storage import atomic_write_private

SCHEMA = 1
PACED_PROVIDERS = ("claude",)
READ_INTERVAL = timedelta(minutes=30)
# A good reading's wait ends this much early: it starts once the reading is in,
# so the refresh 30 minutes after the last one would otherwise just miss it.
REFRESH_SLACK = timedelta(seconds=30)
# A rate limit waits at least as long as a good reading, doubling with each
# consecutive one, or as long as the provider asks.
MAXIMUM_WAIT = timedelta(hours=1)
# The first other failure is retried at the next refresh; from the second on,
# repeated requests would only spend the same budget.
FAILURE_WAIT = timedelta(minutes=5)
# Claude's banked resets come with a variant of the usage read. They are
# optional, so once that is refused they are left out for a day.
GRANTS_WAIT = timedelta(days=1)
REFUSALS_KEPT = 10


def waits_path() -> Path:
    return history_path().with_name("waits.json")


def collect(
    provider_ids: Optional[Iterable[str]] = None,
    *,
    path: Optional[Path] = None,
    environment: Optional[LoginShellEnvironment] = None,
    now: Optional[Callable[[], datetime]] = None,
    collector: Callable[..., dict] = collect_snapshot,
    reset_details: Iterable[str] = (),
    **options,
) -> dict:
    """``collect_snapshot``, without reading a provider that has to wait.

    A waiting provider's saved reading stands in for it, marked ``held``.
    ``waits`` in the result says when each paced provider may be read next.
    """
    path = path or waits_path()
    now = now or (lambda: datetime.now(timezone.utc))
    environment = environment or LoginShellEnvironment()
    requested = list(PROVIDER_IDS if provider_ids is None else provider_ids)
    paced = [provider_id for provider_id in requested if provider_id in PACED_PROVIDERS]
    if not paced:
        return collector(
            provider_ids=requested,
            environment=environment,
            reset_details=tuple(reset_details),
            **options,
        )

    # Held through the read, so a second widget refreshing now finds this
    # one's result instead of asking again.
    with _locked(path):
        started = now()
        tags = login_tags(paced, environment)
        entries = {
            provider_id: _after_login_change(entry, tags.get(provider_id))
            for provider_id, entry in _read(path).items()
        }
        for provider_id in paced:
            entry = _after_own_reading(
                entries.get(provider_id),
                _own_reading(provider_id, environment, started),
                tags.get(provider_id),
            )
            if entry is not None:
                entries[provider_id] = entry
        held = [
            provider_id for provider_id in paced
            if _is_waiting(entries.get(provider_id), started)
        ]
        payload = collector(
            provider_ids=[item for item in requested if item not in held],
            environment=environment,
            reset_details=tuple(
                item for item in reset_details
                if not _leaves_details_out(entries.get(item), started)
            ),
            **options,
        )

        read = [
            result for result in payload["providers"]
            if result["provider_id"] in PACED_PROVIDERS
        ]
        if read:
            finished = now()
            # Reading may have renewed the login; that is not a new sign-in.
            tags = login_tags(paced, environment)
            for result in read:
                provider_id = result["provider_id"]
                entry = _entry(
                    result, entries.get(provider_id), tags.get(provider_id), finished
                )
                entries[provider_id] = entry
                if entry["failure"] and _is_waiting(entry, finished):
                    result["retry_at"] = entry["until"]
            # When this fails, the widget still keeps the wait in memory.
            atomic_write_private(
                path,
                json.dumps(
                    {"schema": SCHEMA, "providers": entries},
                    ensure_ascii=False,
                    separators=(",", ":"),
                ),
            )

    finished = now()
    installed = payload["installed_provider_ids"]
    payload["providers"].extend(
        _held_result(entries[provider_id]) for provider_id in held if provider_id in installed
    )
    payload["waits"] = {
        provider_id: entries[provider_id]["until"]
        for provider_id in paced
        if provider_id in installed and _is_waiting(entries.get(provider_id), finished)
    }
    return payload


def _entry(result: dict, previous: Optional[dict], tag: Optional[str], now: datetime) -> dict:
    """What to remember after reading a provider."""
    # A rarely read detail belongs to the run that read it.
    result = {**result, "reset_detail": None}
    previous = previous or {}
    refusals = previous.get("refusals", [])
    if refusal := result.pop("refusal", None):
        refusals = [*refusals, {"at": now.isoformat(), **refusal}][-REFUSALS_KEPT:]
    if result["status"] == "ok":
        return _waiting(
            now, READ_INTERVAL - REFRESH_SLACK, tag, reading=result, refusals=refusals
        )

    kind = result["failure_kind"]
    strikes = failures = 0
    if kind == FailureKind.RATE_LIMITED.value:
        strikes = previous.get("strikes", 0) + 1
        wait = READ_INTERVAL * 2 ** min(strikes - 1, 4)
        if retry_at := _parse(result["retry_at"]):
            wait = max(wait, retry_at - now)
        wait = min(wait, MAXIMUM_WAIT)
    else:
        failures = previous.get("failures", 0) + 1
        wait = FAILURE_WAIT if failures > 1 else timedelta(0)
    keeps_reading = kind is not None and FailureKind(kind).preserves_last_good
    return _waiting(
        now,
        wait,
        tag,
        reading=previous.get("reading") if keeps_reading else None,
        failure=result,
        strikes=strikes,
        failures=failures,
        refusals=refusals,
    )


def _waiting(
    now: datetime,
    wait: timedelta,
    tag: Optional[str],
    *,
    reading: Optional[dict] = None,
    failure: Optional[dict] = None,
    strikes: int = 0,
    failures: int = 0,
    refusals: Iterable[dict] = (),
) -> dict:
    return {
        "since": now.isoformat(),
        "until": (now + wait).isoformat(),
        "login_tag": tag,
        "strikes": strikes,
        "failures": failures,
        "refusals": list(refusals),
        "reading": reading,
        "failure": failure,
    }


def _after_login_change(entry: dict, tag: Optional[str]) -> dict:
    """A new sign-in starts a fresh budget, so nothing is left to wait for."""
    if tag is None or tag == entry.get("login_tag"):
        return entry
    return {**entry, "until": entry["since"], "strikes": 0, "failures": 0}


def _own_reading(
    provider_id: str, environment: LoginShellEnvironment, now: datetime
) -> Optional[dict]:
    """The reading a provider's own app last took, when it keeps one."""
    if provider_id != "claude":
        return None
    from ..providers.claude import claude_code_reading
    from .auth import ClaudeAuthStore

    usage = claude_code_reading(ClaudeAuthStore(environment), now)
    return provider_dict(usage) if usage is not None else None


def _after_own_reading(
    entry: Optional[dict], reading: Optional[dict], tag: Optional[str]
) -> Optional[dict]:
    """The entry, brought up to date with the app's own reading."""
    read_at = _parse(reading["last_updated"]) if reading else None
    if read_at is None:
        return entry
    if entry is None or _parse(entry["since"]) < read_at:
        # The app was answered last, so an earlier failure is over.
        return _waiting(
            read_at,
            READ_INTERVAL - REFRESH_SLACK,
            tag,
            reading=reading,
            refusals=(entry or {}).get("refusals", []),
        )
    saved_at = _parse(entry["reading"]["last_updated"]) if entry["reading"] else None
    if entry["failure"] and saved_at and saved_at < read_at:
        # The helper failed after it: the wait stays, with the newer reading.
        return {**entry, "reading": reading}
    return entry


def _leaves_details_out(entry: Optional[dict], now: datetime) -> bool:
    """Whether to ask for the usage alone: right after a rate limit, whatever
    was refused, and for a day once the details were."""
    if entry is None:
        return False
    return entry["strikes"] > 0 or any(
        refusal["request"] != "usage"
        and _parse(refusal["at"]) <= now < _parse(refusal["at"]) + GRANTS_WAIT
        for refusal in entry.get("refusals", [])
    )


def _is_waiting(entry: Optional[dict], now: datetime) -> bool:
    if entry is None:
        return False
    since, until = _parse(entry["since"]), _parse(entry["until"])
    # A wait that starts later than now was saved by a clock set ahead.
    return since is not None and until is not None and since <= now < until


def _held_result(entry: dict) -> dict:
    """The saved reading, as the widget shows it during the wait."""
    reading, failure = entry["reading"], entry["failure"]
    if failure is None:
        return {**reading, "held": True}
    failure = {**failure, "retry_at": entry["until"]}
    if reading is None:
        return {**failure, "held": True}
    return {
        **reading,
        "status": "stale",
        "failure_kind": failure["failure_kind"],
        "error_message": failure["error_message"],
        "retry_at": failure["retry_at"],
        "held": True,
    }


def _read(path: Path) -> dict[str, dict]:
    """The saved waits. A damaged file means no wait."""
    try:
        data = json.loads(path.read_text(encoding="utf-8"))
        if data["schema"] != SCHEMA:
            return {}
        return {
            provider_id: entry
            for provider_id, entry in data["providers"].items()
            if provider_id in PACED_PROVIDERS and _is_usable(provider_id, entry)
        }
    except (OSError, ValueError, KeyError, TypeError, AttributeError):
        return {}


def _is_usable(provider_id: str, entry: dict) -> bool:
    results = [entry["reading"], entry["failure"]]
    return (
        any(results)
        and all(result is None or result["provider_id"] == provider_id for result in results)
        and _parse(entry["since"]) is not None
        and _parse(entry["until"]) is not None
        and isinstance(entry["strikes"], int)
        and isinstance(entry["failures"], int)
        and all(
            isinstance(refusal["request"], str) and _parse(refusal["at"]) is not None
            for refusal in entry.get("refusals", [])
        )
    )


@contextmanager
def _locked(path: Path) -> Iterator[None]:
    """One reader at a time. Without a folder to lock in, reading goes on."""
    descriptor = -1
    try:
        path.parent.mkdir(mode=0o700, parents=True, exist_ok=True)
        descriptor = os.open(
            path.with_name(f".{path.name}.lock"), os.O_RDWR | os.O_CREAT | os.O_CLOEXEC, 0o600
        )
        fcntl.flock(descriptor, fcntl.LOCK_EX)
    except OSError:
        pass
    try:
        yield
    finally:
        if descriptor >= 0:
            os.close(descriptor)


def _parse(value) -> Optional[datetime]:
    try:
        parsed = datetime.fromisoformat(value) if value else None
    except (TypeError, ValueError):
        return None
    return parsed if parsed is not None and parsed.tzinfo else None
