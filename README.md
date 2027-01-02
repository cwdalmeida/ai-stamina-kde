<div align="center">

# AI Stamina for KDE

**Every AI coding limit, native in your Plasma panel.**

[![KDE Plasma 6](https://img.shields.io/badge/KDE%20Plasma-6-1d99f3?logo=kde&logoColor=white)](https://kde.org/plasma-desktop/)
[![Python 3.11+](https://img.shields.io/badge/python-3.11%2B-3776ab?logo=python&logoColor=white)](https://www.python.org/)
![stdlib only](https://img.shields.io/badge/deps-stdlib%20only-44cc11)
[![Latest release](https://img.shields.io/github/v/release/cwdalmeida/ai-stamina-kde?label=release&color=f67400)](https://github.com/cwdalmeida/ai-stamina-kde/releases/latest)
[![License: MIT](https://img.shields.io/badge/license-MIT-green)](LICENSE)

[Install](#install) · [Settings](#settings) · [FAQ](#faq) · [Privacy](#privacy) · [Releases](https://github.com/cwdalmeida/ai-stamina-kde/releases) · [Report an issue](https://github.com/cwdalmeida/ai-stamina-kde/issues)

<img src="docs/preview.png" alt="AI Stamina open above its panel item in a dark KDE Plasma session. In the panel, Claude Code and Codex each have their percentages and a chart of the last five hours: token usage as orange peaks, what is left of the session in blue, and what is left of the week in green. In the popup, Claude Code has 42% of its session left and is on pace to run out in 2h 3m, 64% of its weekly limit, a line chart of both, extra usage, and two banked resets. Codex follows." width="1100">

</div>

AI Stamina for KDE shows how much of each AI coding tool's limits you have
left, and when they reset, right in your Plasma panel. It reuses the logins
your tools already have, so there is no account to create and no key to paste.
It speaks Portuguese, English, Spanish, French, and German.

It is an independent fork of
[AI Usage](https://github.com/burakgon/ai-usage-kde-widget) by Burak, with its
own identifier and version numbers, so both can be installed side by side. It
is not an official KDE project.

## Install

You need KDE Plasma 6, Python 3.11 or newer with `pip`, and Git. `secret-tool`
is also needed for tools that keep their login in the system keyring, such as
Antigravity.

```bash
git clone https://github.com/cwdalmeida/ai-stamina-kde.git
cd ai-stamina-kde
./scripts/install.sh --restart-plasma
```

Then right-click the panel, choose **Add Widgets…**, search for
**AI Stamina for KDE**, and add it. Settings opens once on the first launch.

The widget starts in Brazilian Portuguese. For another language, change
**Idioma** on the first tab, **Geral**.

### Update

The widget checks GitHub for a new release once a day and tells you when there
is one. It never installs anything by itself. To update:

```bash
cd ai-stamina-kde
python3 update.py
```

The script switches to `main`, pulls, reinstalls, restarts Plasma, and checks the
installed versions. Add `--no-restart` to leave Plasma running. By hand, run
`git pull` and then `./scripts/install.sh --restart-plasma`. Your settings are
kept either way.

### Uninstall

Remove the widget from the panel, then:

```bash
kpackagetool6 -t Plasma/Applet -r io.github.cwdalmeida.aistamina
python3 -m pip uninstall --break-system-packages ai-stamina-kde
rm ~/.local/share/icons/hicolor/256x256/apps/io.github.cwdalmeida.aistamina.png
```

<details>
<summary><b>Install without the script</b></summary>

The script installs the Python helper for your user, installs or upgrades the
widget, adds its icon to your icon theme, and restarts Plasma if asked to. By
hand:

```bash
python3 -m pip install --user --break-system-packages .
kpackagetool6 -t Plasma/Applet -i plasmoid
install -Dm644 plasmoid/contents/images/ai-stamina.png \
  ~/.local/share/icons/hicolor/256x256/apps/io.github.cwdalmeida.aistamina.png
```

Use `-u plasmoid` instead of `-i plasmoid` when the widget is already
installed, then restart Plasma or log in again.

</details>

## Supported tools

| Tool | What you see | Where the login comes from |
| --- | --- | --- |
| **Claude Code** | Session, weekly, Sonnet, and Fable limits, extra usage in your billing currency, banked resets | Claude Code's saved login |
| **Codex** | Session, weekly, and Spark limits, credits, banked resets | Codex's ChatGPT login |
| **Cursor** | Total, Auto, and API usage, on-demand spend | The Cursor CLI's login (`agent login`), or the editor's before Cursor 3.27 |
| **Antigravity** | Gemini session and weekly limits, Argon, Claude pool | Antigravity's or `agy`'s Google login, or either one while it runs |
| **GitHub Copilot** | Credits, chat, and completions | Copilot's editor sign-in or the GitHub CLI (`gh auth login`) |
| **Devin** | Daily and weekly quota | Devin's login |
| **Grok** | Weekly quota | Grok CLI's login |
| **Kiro** | Credits, free-trial credits, and overage spend | Kiro's or `kiro-cli`'s sign-in, or `KIRO_API_KEY` |
| **Z.ai** | GLM Coding Plan session, weekly, and web search limits | The key Claude Code or OpenCode uses, or `ZAI_API_KEY` |
| **Command Code** | Five-hour and weekly limits | Command Code's login (`cmd login`) or `COMMAND_CODE_API_KEY` |
| **Token Harbor** | Weekly allowance of your Pass or the free models | `tokenharbor connect`, Claude Code pointed at Token Harbor, or `TOKENHARBOR_API_KEY` |

Only tools found on this computer get a card. A tool that is signed out stays
visible and says what to do.

## Features

- **Left or used.** Switch between what is left and what is used from the
  popup. Bars turn orange at 60% used and red at 85%.
- **Early warning.** When a session is on pace to run out before it resets, its
  card says when, and a stopwatch marks it in the panel. The pace is the
  average since the session started. Weekly and monthly limits get no estimate,
  because their pace depends on when you work.
- **Banked resets.** Claude Code and Codex usage-limit resets are counted, with
  each one's expiration in the tooltip. The next one turns orange in its final
  24 hours. They are shown read-only and never redeemed.
- **Your order, your panel.** Drag tools into the order you like, and show any
  tool and any of its limits in the panel. A single limit shows just its
  number, several get tiny labels, and `↻2` counts banked resets.
- **Bars, rings, and charts in the panel.** Draw a small bar or ring with each
  percentage, or a chart like Plasma's system monitors. It draws three charts in
  one: token usage as peaks, how much of the session is left or used, and how
  much of the week. Show the ones you want, each in its own color.
- **Token usage as it happens.** For Claude Code and Codex, the peaks come from
  the token counts in their session files on this computer, every 15 seconds and
  without contacting anyone. Work on other computers or on the web shows up only
  in the percentages.
- **Line chart in the popup.** Follow each tool's limits over any period from
  two minutes to seven days.
- **Calm about failures.** A temporary error or a rate limit keeps the last
  reading visible and marks it, and the widget waits before asking again.
  Claude Code is read at most every 30 minutes, whatever the refresh setting,
  because Anthropic blocks frequent reads for up to an hour. Claude Code's own
  usage reads may count too, so the widget shows those instead of asking again.
  The wait holds after Plasma restarts.
- **Native.** Plasma components and Kirigami throughout, in light and dark,
  with your accent color and locale's number and currency format.

## Settings

Right-click the widget and choose **Configure AI Stamina…**.

<img src="docs/settings.png" alt="AI Stamina for KDE settings in a dark KDE Plasma session, with General, Panel, Line Chart, and Tools tabs. Line Chart is open: the history and its time span, and the three charts in the panel, token usage, left in the session, and left in the week, each with a Show checkbox, a color, and an Automatic button. The panel below draws them in those colors." width="1100">

| Tab | What you can change |
| --- | --- |
| **General** | Language, left or used, how often to refresh, sharing, updates, and removing the widget |
| **Panel** | Style, tool icons and names, and the time until the session and the week reset. With a chart: where the icon and the name go, its time span, width, and height |
| **Line Chart** | The history and the popup chart's time span, and which charts the panel draws and their colors: token usage, session, and week |
| **Tools** | Which tools to track, which limits the panel shows, and their order |

Good to know:

- Fresh installs track every tool, show Claude Code and Codex in the panel with
  their weekly limits, display what is left, and refresh every five minutes.
- Panel styles with a chart, and the line chart, need a history saved on this
  computer. It is off until you choose one of them, holds seven days of
  percentages, and is deleted when you turn the line chart off.
- A token usage color you choose still turns orange or red near a limit.
- The session and weekly colors are the same in the panel and in the popup. With
  a chart in the panel, the times until they reset have those colors too.
- The panel charts the session and the week whichever limits you select under
  **Tools**, which picks the numbers. A tool with neither charts its first
  selected limit.
- In a vertical panel, left and right of the chart become above and below, and
  the chart takes the width the panel has.
- When a selected limit is missing, such as Claude's session on accounts
  without one, the tool's default limit stands in.
- Updates that add a tool start tracking it once; tools you turned off stay
  off.

## Share with other apps

Turn on **Share with other apps** under **General** in Settings, and the widget
saves what it shows to `~/.local/state/ai-usage/usage.json` after every
refresh, readable by your user only and without any sign-in token. Shell
prompts, status bars, and terminals can show your limits from it without
touching your logins. It's off until you turn it on, and turning it off deletes
the file.

The file uses the format of the
[AI Usage menu bar app](https://github.com/burakgon/ai-usage-menubar), so one
reader works on both, documented in its
[sharing guide](https://github.com/burakgon/ai-usage-menubar/blob/main/docs/sharing.md).
Its [Herdr](https://herdr.dev) mod shows the limits of whichever computer the
selected space runs on, this one included.

## Helper CLI

```bash
ai-stamina-kde --json
ai-stamina-kde --providers=claude,codex
ai-stamina-kde --providers=claude,codex --reset-details=claude,codex
ai-stamina-kde --providers=codex --login-tags=claude
ai-stamina-kde --providers=claude,codex --pace
ai-stamina-kde --catalog
ai-stamina-kde --check-update
ai-stamina-kde --share-only --share-order=claude,codex --share-mode=used
ai-stamina-kde --share-remove
ai-stamina-kde --providers=claude,codex --history
ai-stamina-kde --history-remove
ai-stamina-kde --tokens=claude,codex --tokens-minutes=60
```

The JSON v2 response includes the provider catalog, detected provider IDs,
status and failure classification, available metrics, quota windows with
their start and any early run-out forecast, billing usage, banked resets, and
reset or retry times. It never contains credentials. `--reset-details` lets
the widget read Claude's reset grants and the Codex reset list, which it asks
for at most hourly; with `--pace`, grants Anthropic refused wait a day.
`--login-tags=claude` reports a tag that changes when
Claude Code's stored login does, without contacting Anthropic.

The widget adds `--pace` to each refresh: Claude is then read at most every 30
minutes, and not during a rate-limit wait. Until it may be read again, the JSON
has its saved reading, or a newer one Claude Code took itself, marked `held`,
and `waits` says when that is. Without
`--pace`, every run contacts Anthropic and counts toward the same limit.

With sharing on, the widget adds `--share` and its settings (`--share-order`,
`--share-panel`, `--share-mode`, `--share-interval`) to each refresh, and the
helper saves the shared file too; a failed save never changes the JSON it
prints. `--share-only` saves the last reading again under new settings
without reading a login or using the network, and `--share-remove` deletes
it.

With the line chart on, the widget adds `--history`: the helper saves the
refresh's percentages and includes the last seven days in the JSON as
`history`. `--history-remove` deletes them.

`--tokens` prints only the tokens Claude Code and Codex used lately on this
computer, as `[seconds, tokens]` pairs, without reading a login or using the
network. Tokens read again from the cache are left out.

## FAQ

<details>
<summary><b>Codex shows no usage.</b></summary>

Sign in to Codex with ChatGPT. API-key-only authentication can't read ChatGPT
subscription usage.

</details>

<details>
<summary><b>Why isn't <code>CLAUDE_CODE_OAUTH_TOKEN</code> used?</b></summary>

Setup tokens don't include the profile scope Claude's usage endpoint requires.
Sign in to Claude Code normally and AI Stamina picks up that login.

</details>

<details>
<summary><b>Cursor says its editor login is encrypted.</b></summary>

Cursor 3.27 and later encrypt the editor's saved login with a key only Cursor
can read, and AI Stamina doesn't open another app's private storage. It reads
the Cursor CLI's login instead: install the
[Cursor CLI](https://cursor.com/docs/cli/installation) and run `agent login`
once.

</details>

<details>
<summary><b>Antigravity shows no quota.</b></summary>

- **Not installed:** the widget reads Antigravity's limits, not those of the
  Gemini app. Install Antigravity or its CLI, `agy`, and sign in.
- **Connected without numbers:** Google doesn't report the limits of every
  account, and AI Stamina shows none rather than a misleading 100%.
- **Session needs renewing:** open Antigravity or run `agy`. With only the CLI
  installed, AI Stamina can't renew the login by itself.

</details>

<details>
<summary><b>GitHub Copilot isn't detected.</b></summary>

AI Stamina looks for Copilot's editor sign-in and the GitHub CLI. Run
`gh auth login` (the token may live in the system keyring) or sign in to
Copilot in your editor, then press **Check Again** under **Tools** in Settings.

</details>

<details>
<summary><b>Can I redeem a reset from AI Stamina?</b></summary>

No. Resets are shown read-only. Redeem them in the provider's own app.

</details>

<details>
<summary><b>Why wasn't I told about an update from 2.2.1?</b></summary>

2.2.1 was the original project's version. This fork restarted its numbering at
0.1.0, which the update check takes for an older version. Update once by hand,
as described in [Update](#update), and later releases are announced normally.

</details>

<details>
<summary><b>Why are About and Keyboard Shortcuts in another language?</b></summary>

Plasma provides those two tabs, and the OK, Apply, and Cancel buttons, in the
desktop's language. The widget's own language setting doesn't reach them.

</details>

## Privacy

- **Your logins stay yours.** Each one is sent only to its own provider. The
  widget never asks for a key, a password, or an account.
- **No analytics.** Besides the providers you track, the widget only contacts
  GitHub, once a day, to look for a new release.
- **In memory by default.** Readings disappear when Plasma restarts, except the
  last Claude one, saved with its wait so a restart doesn't ask Anthropic again.
  Two options you turn on yourself save more: sharing keeps the latest reading,
  and the history keeps seven days of percentages.
- **Your conversations stay unread.** Claude Code's and Codex's session files
  hold them beside the token counts the panel chart uses. The helper takes only
  times and counts from them, and saves neither. Turn off **Token usage** under
  **Line Chart** and it doesn't open them.
- **Two small caches.** Access tokens AI Stamina renewed itself for Antigravity
  and the Cursor CLI are kept in `$XDG_CACHE_HOME/ai-stamina-kde`, readable by
  your user only.

The details are in [Privacy](docs/privacy.md) and
[Provider contracts](docs/provider-contracts.md).

## Help and contributing

Found a bug, or a tool that shows the wrong numbers?
[Open an issue](https://github.com/cwdalmeida/ai-stamina-kde/issues) with your
Plasma version, the widget's version, and the message you see. Never paste
tokens or keys.

Translation fixes are especially welcome: the Spanish, French, and German texts
haven't been reviewed by native speakers. Each language is one file,
`Translations*.js`, in
[`plasmoid/contents/ui`](plasmoid/contents/ui).

## Development

```bash
python -m venv .venv
source .venv/bin/activate
python -m pip install -e ".[test]"
QT_QPA_PLATFORM=offscreen python -m pytest
python3 -m compileall -q src
/usr/lib/qt6/bin/qmllint plasmoid/contents/ui/*.qml
QT_QPA_PLATFORM=offscreen /usr/lib/qt6/bin/qmltestrunner -input tests/qml
```

### Project layout

| Path | What it holds |
| --- | --- |
| [`plasmoid/`](plasmoid) | The Plasma widget, in QML and JavaScript |
| [`src/ai_stamina_kde/`](src/ai_stamina_kde) | The Python helper that reads the limits |
| [`tests/`](tests) | Python tests, with the QML ones in `tests/qml` |
| [`scripts/install.sh`](scripts/install.sh), [`update.py`](update.py) | Install and update |
| [`docs/`](docs) | Architecture, privacy, provider contracts, and archived plans |

These are in Brazilian Portuguese: [AGENTS.md](AGENTS.md) has the project's
conventions, [ARCHITECTURE.md](docs/ARCHITECTURE.md) how the parts fit together,
[PROGRESS.md](PROGRESS.md) the current state of the work, and
[CHANGELOG.md](CHANGELOG.md) what changed in each version.

The screenshots use made-up plans, quota values, and token counts; no real
credentials or account usage are included.

## Credits

Based on [AI Usage](https://github.com/burakgon/ai-usage-kde-widget), created
by [Burak](https://github.com/burakgon). Maintained by
[cwdalmeida](https://github.com/cwdalmeida), who added the panel charts, the
line chart, the tabbed settings, and the translations.

Provider behavior follows the AI Usage menu bar app, which adapts provider
contracts from [OpenUsage](https://github.com/robinebers/openusage). Provider
names and marks belong to their owners and don't imply endorsement. Command
Code and Token Harbor are shown with generic symbols.

## License

[MIT](LICENSE)
