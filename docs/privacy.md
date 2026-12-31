# Privacy

AI Stamina reads existing local sign-in state only for providers the user tracks
and that are detected as installed. Credentials are sent only to the matching
provider's first-party OAuth and usage endpoints. AI Stamina never asks for a
key, a password, or an account.

The helper does not print or log access tokens, refresh tokens, API keys,
credential fingerprints, or raw provider responses. Its JSON output contains
only display metadata, quota percentages and their timing, billing summaries,
banked-reset counts and expirations, plan names, and timestamps. To keep a
cached Codex reset list from being applied to another account, it adds a
short one-way tag derived from the ChatGPT account ID; the ID itself is never
printed.

Usage snapshots, stale readings, banked-reset details, and rate-limit
cooldowns live only in the Plasma widget process, which shares them with its
own settings page in memory. They disappear when Plasma
restarts, except for Claude's, described next. Session forecasts are worked out from the current reading alone. AI
Stamina keeps usage history only for the line chart described below, when you
turn it on.
Resets are shown read-only and never redeemed.

**Claude's wait** is always saved, because reading Claude again right after a
restart can lead Anthropic to block usage reads for an hour. The helper keeps
one file, `$XDG_STATE_HOME/ai-stamina-kde/waits.json` (`~/.local/state` by
default), with when Claude may be read next, the login tag described below, the
last failure, and the last Claude reading: plan, percentages, reset times, extra
usage, and banked resets. It also keeps the last ten reads Anthropic refused:
when, which request, and the wait it asked for. It never holds a token, key,
account ID or email. The
folder is created with mode `0700` and the file with `0600`, and each reading
replaces the one before. Removing the widget leaves the file, which is safe to
delete.

**Claude Code's own reading** is used when it is newer, to ask Anthropic less
often. The helper takes the last usage Claude Code read for itself from
`~/.claude.json` (or `$CLAUDE_CONFIG_DIR/.claude.json`), and compares the account
ID saved with it to the signed-in one. It never changes that file, and the ID is
never saved or printed.

**Line chart** is off until you turn it on. Then the helper adds each good
reading to `$XDG_STATE_HOME/ai-stamina-kde/history.json` (`~/.local/state` by
default): the tool, the limit, the time, and the percentage used, and nothing
else. The folder is created with mode `0700` and the file with `0600`. Readings
older than seven days are dropped at the next one, and turning the line chart
off deletes the file. Removing the widget while it's on leaves the file; delete
it with `python3 -m ai_stamina_kde --history-remove`.

**Token usage in the panel chart** comes from the session files Claude Code and
Codex keep on this computer: `projects` in `~/.claude` (or `$CLAUDE_CONFIG_DIR`),
and `sessions` and `archived_sessions` in `~/.codex` (or `$CODEX_HOME`). Those
files also hold your conversations. The helper opens the ones changed within the
chart's time span and takes from each answer only its time, its ID, to count it
once, and its token counts. It prints sums of tokens by time for the widget,
which keeps them in memory. Nothing from these files is saved, logged, shared
with other apps, or sent anywhere. They are read only while the panel has a chart
with **Token usage** on, which it is unless you turn it off under **Line Chart**.

**Share with other apps** also saves a reading outside the widget's memory,
and it's off until you turn it on. Then the helper also saves the latest
reading to `~/.local/state/ai-usage/usage.json` after every refresh, so other
apps can show it: limits, plans, spend, credits, banked resets and refresh
errors, as documented in the menu bar app's
[sharing guide](https://github.com/burakgon/ai-usage-menubar/blob/main/docs/sharing.md).
It never holds a token, key, account ID or email. The folder is created with
mode `0700` and the file with `0600`, and each save replaces it whole. Only the
latest reading is kept: the file is how one run of the helper hands the last
good reading to the next, so the widget never puts a reading on a command
line, where other accounts could see it. A reading from before the computer
last started is never carried over. Turning sharing off deletes the file. When
Plasma quits, the file stays until the next session, and readers tell from
its `generatedAt` that it stopped updating.

Two providers need a derived access-token cache, because AI Stamina must not
write the token back to the tool's own store:

- Antigravity, whose Secret Service entry can contain only a refresh token:
  `$XDG_CACHE_HOME/ai-stamina-kde/antigravity-auth.json`
- The Cursor CLI, whose login is only read:
  `$XDG_CACHE_HOME/ai-stamina-kde/cursor-cli-auth.json`

Each is written with mode `0600` (falling back to `~/.cache`) and contains a
short-lived access token, its expiry, and a SHA-256 fingerprint of the refresh
token it came from. It never contains the refresh token, and a different
refresh token invalidates it.

So a Claude rate-limit wait can end when you sign in again, the helper also
reports a short tag that changes whenever Claude Code's credentials file is
rewritten. It is derived from the file's metadata (inode, modification time,
and size), never from its contents.

When Google does not share an account's Antigravity quota, AI Stamina asks a
running Antigravity app or `agy` CLI instead. It inspects only the current
user's own processes through `/proc` to find that tool's loopback port and
CSRF token, and sends the request to `127.0.0.1` only. Nothing read from other
processes is printed or stored.

Once a day, and when you press **Check for Updates**, the widget contacts
GitHub's public Releases API without credentials. No analytics or telemetry are collected.
