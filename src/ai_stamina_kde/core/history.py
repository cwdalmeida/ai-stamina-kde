"""The readings behind the widget's line chart.

With "Line chart" on, the helper adds each good reading's percentages to
``$XDG_STATE_HOME/ai-stamina-kde/history.json`` (``~/.local/state`` by default)
and hands the whole history back to the widget. The file holds times and
percentages only, for at most seven days, and turning the option off deletes it.
"""

from __future__ import annotations

import fcntl
import json
import os
from collections.abc import Iterator
from contextlib import contextmanager
from datetime import datetime, timezone
from pathlib import Path
from typing import Optional

from .storage import atomic_write_private

SCHEMA = 1
RETENTION_SECONDS = 7 * 24 * 60 * 60

# provider ID -> metric ID -> [[seconds since the epoch, used percent], ...]
History = dict[str, dict[str, list[list[float]]]]


def history_path() -> Path:
    base = os.environ.get("XDG_STATE_HOME") or ""
    root = Path(base) if os.path.isabs(base) else Path.home() / ".local" / "state"
    return root / "ai-stamina-kde" / "history.json"


def record(
    snapshot: dict,
    path: Optional[Path] = None,
    now: Optional[datetime] = None,
) -> History:
    """Adds a refresh's good readings and returns the history to draw."""
    path = path or history_path()
    now_seconds = int((now or datetime.now(timezone.utc)).timestamp())
    with _locked(path):
        history = _pruned(_read(path), now_seconds)
        for result in snapshot.get("providers") or []:
            if result.get("status") != "ok":
                continue
            seconds = min(_seconds(result.get("last_updated")) or now_seconds, now_seconds)
            metrics = history.setdefault(result["provider_id"], {})
            for window in result.get("windows") or []:
                _append(
                    metrics.setdefault(window["kind"], []),
                    seconds,
                    round(float(window["used_percent"]), 1),
                )
        text = json.dumps({"schema": SCHEMA, "providers": history}, separators=(",", ":"))
        if not atomic_write_private(path, text):
            raise OSError(f"{path} could not be written")
    return history


def remove(path: Optional[Path] = None) -> None:
    """Deletes the history, if there is one."""
    path = path or history_path()
    if not path.parent.is_dir():
        return
    with _locked(path):
        path.unlink(missing_ok=True)


@contextmanager
def _locked(path: Path) -> Iterator[None]:
    """Two widgets can refresh at once; neither may lose the other's reading."""
    path.parent.mkdir(mode=0o700, parents=True, exist_ok=True)
    descriptor = os.open(
        path.with_name(f".{path.name}.lock"), os.O_RDWR | os.O_CREAT | os.O_CLOEXEC, 0o600
    )
    try:
        fcntl.flock(descriptor, fcntl.LOCK_EX)
        yield
    finally:
        os.close(descriptor)


def _read(path: Path) -> History:
    """The saved history. A damaged file starts over; one that can't be read
    raises, so it is never replaced with an empty one."""
    try:
        data = json.loads(path.read_text(encoding="utf-8"))
    except FileNotFoundError:
        return {}
    except ValueError:
        return {}
    if not isinstance(data, dict) or data.get("schema") != SCHEMA:
        return {}
    try:
        return {
            str(provider_id): {
                str(metric_id): [[int(seconds), float(used)] for seconds, used in points]
                for metric_id, points in metrics.items()
            }
            for provider_id, metrics in data["providers"].items()
        }
    except (KeyError, AttributeError, TypeError, ValueError):
        return {}


def _pruned(history: History, now_seconds: int) -> History:
    """Drops readings past the retention, and any from a clock set ahead."""
    oldest = now_seconds - RETENTION_SECONDS
    result: History = {}
    for provider_id, metrics in history.items():
        kept = {
            metric_id: live
            for metric_id, points in metrics.items()
            if (live := [point for point in points if oldest <= point[0] <= now_seconds])
        }
        if kept:
            result[provider_id] = kept
    return result


def _append(points: list[list[float]], seconds: int, used: float) -> None:
    if points and points[-1][0] >= seconds:
        return
    # A flat stretch needs only its two ends.
    if len(points) >= 2 and points[-1][1] == points[-2][1] == used:
        points[-1] = [seconds, used]
    else:
        points.append([seconds, used])


def _seconds(value: Optional[str]) -> Optional[int]:
    try:
        return int(datetime.fromisoformat(value).timestamp()) if value else None
    except ValueError:
        return None
