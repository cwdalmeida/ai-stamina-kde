"""The tokens Claude Code and Codex used lately, for the panel chart's peaks.

Both tools write the tokens of every answer to their session files as they
work, so the chart can follow them without asking the provider. Those files
hold the conversations too: only an answer's time, ID, and token counts are
taken from them, and nothing is saved or sent.
"""

from __future__ import annotations

import json
import os
from collections.abc import Callable, Hashable, Iterable, Iterator
from datetime import datetime, timezone
from pathlib import Path
from typing import NamedTuple, Optional

TOKEN_PROVIDERS = ("claude", "codex")
# What the widget's settings allow.
MINIMUM_MINUTES = 2
MAXIMUM_MINUTES = 7 * 24 * 60
# At most this many sums per tool, more than the widest chart can draw.
MAXIMUM_SUMS = 2000
_BLOCK = 1024 * 1024


class _Answer(NamedTuple):
    # The same for every copy of an answer.
    key: Hashable
    at: float
    tokens: int


def collect(
    provider_ids: Iterable[str],
    minutes: int,
    now: Optional[datetime] = None,
) -> dict[str, list[list[int]]]:
    """Each tool's ``[seconds since the epoch, tokens]`` in the last
    ``minutes``, oldest first. A tool without session files is left out."""
    minutes = min(max(minutes, MINIMUM_MINUTES), MAXIMUM_MINUTES)
    end = (now or datetime.now(timezone.utc)).timestamp()
    start = end - minutes * 60
    size = max(1, -(-minutes * 60 // MAXIMUM_SUMS))
    result = {}
    for provider_id in provider_ids:
        folders, marker, parse = _SOURCES[provider_id]
        existing = [folder for folder in folders() if folder.is_dir()]
        if not existing:
            continue
        sums: dict[int, int] = {}
        for at, tokens in _answers(existing, marker, parse, start):
            if at <= end:
                moment = int(at) // size * size
                sums[moment] = sums.get(moment, 0) + tokens
        result[provider_id] = [[moment, sums[moment]] for moment in sorted(sums)]
    return result


def _answers(
    folders: list[Path], marker: bytes, parse: Callable[[dict], Optional[_Answer]], start: float
) -> Iterator[tuple[float, int]]:
    """Every answer once. Claude Code repeats an answer's count on each of its
    parts, and Codex copies earlier ones into a session continued from another."""
    found: dict[Hashable, tuple[float, int]] = {}
    for folder in folders:
        for path in folder.rglob("*.jsonl"):
            try:
                if path.stat().st_mtime < start:
                    continue
                for answer in _recent(path, marker, parse, start):
                    at, tokens = found.get(answer.key, (answer.at, answer.tokens))
                    found[answer.key] = min(at, answer.at), max(tokens, answer.tokens)
            except OSError:
                continue
    yield from found.values()


def _recent(
    path: Path, marker: bytes, parse: Callable[[dict], Optional[_Answer]], start: float
) -> Iterator[_Answer]:
    """A file's answers since ``start``, from its end: files grow to many
    megabytes, and only the last part is recent."""
    for line in _lines_backwards(path):
        if marker not in line:
            continue
        try:
            answer = parse(json.loads(line))
        except (ValueError, KeyError, TypeError, AttributeError):
            # Half a line still being written, or a conversation that merely
            # mentions the marker.
            continue
        if answer is None:
            continue
        if answer.at < start:
            return
        yield answer


def _lines_backwards(path: Path) -> Iterator[bytes]:
    with path.open("rb") as handle:
        position = handle.seek(0, os.SEEK_END)
        rest = b""
        while position > 0:
            size = min(_BLOCK, position)
            position -= size
            handle.seek(position)
            # The first line may begin before this block.
            rest, *lines = (handle.read(size) + rest).split(b"\n")
            yield from reversed(lines)
        yield rest


# MARK: - The tools
#
# Tokens read again from the cache are left out: every answer reads the whole
# conversation again, which would hide how much new work there was.


def _claude_folders() -> list[Path]:
    home = os.environ.get("CLAUDE_CONFIG_DIR", "").strip()
    return [(Path(home).expanduser() if home else Path.home() / ".claude") / "projects"]


def _claude_answer(line: dict) -> Optional[_Answer]:
    if line.get("type") != "assistant":
        return None
    message = line["message"]
    usage = message["usage"]
    tokens = (
        _count(usage, "input_tokens")
        + _count(usage, "cache_creation_input_tokens")
        + _count(usage, "output_tokens")
    )
    return _Answer(message.get("id") or line["uuid"], _seconds(line["timestamp"]), tokens)


def _codex_folders() -> list[Path]:
    home = os.environ.get("CODEX_HOME", "").strip()
    folder = Path(home).expanduser() if home else Path.home() / ".codex"
    return [folder / "sessions", folder / "archived_sessions"]


def _codex_answer(line: dict) -> Optional[_Answer]:
    payload = line["payload"]
    if line.get("type") != "event_msg" or payload.get("type") != "token_count":
        return None
    info = payload.get("info")
    if info is None:
        return None
    last, total = info["last_token_usage"], info["total_token_usage"]
    tokens = (
        max(_count(last, "input_tokens") - _count(last, "cached_input_tokens"), 0)
        + _count(last, "output_tokens")
    )
    # Codex numbers no answers, but a session's running totals never repeat.
    names = ("input_tokens", "cached_input_tokens", "output_tokens")
    key = tuple(_count(usage, name) for usage in (total, last) for name in names)
    return _Answer(key, _seconds(line["timestamp"]), tokens)


def _count(usage: dict, name: str) -> int:
    return max(int(usage.get(name) or 0), 0)


def _seconds(value: str) -> float:
    return datetime.fromisoformat(value).timestamp()


_SOURCES = {
    "claude": (_claude_folders, b'"usage"', _claude_answer),
    "codex": (_codex_folders, b'"token_count"', _codex_answer),
}
