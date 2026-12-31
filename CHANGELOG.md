# Changelog

Notable changes to Monny. Versions follow the app version shown in **Settings → About**.

## 1.8.7: 2026-12-31

- Fixed a false “Session expired” message after Antigravity CLI moved its sign-in to a new Keychain entry. Monny now asks the CLI for five-hour and weekly limits when the API returns only a list of models. [#3](https://github.com/Blinks44/monny/issues/3)

## 1.8.6: 2026-12-01

- Updated Antigravity quota requests to the current client User-Agent (`antigravity/hub/2.24.0`) and expanded response decoding for `displayName`, `window`, top-level `buckets`, daily windows, and proto3 JSON buckets that omit `remainingFraction` when exhausted.
- Kept the last valid AI quota windows visible as stale for up to 24 hours after a local OAuth session expires, with an out-of-date badge and expired-session tooltip in both the menu bar popover and dashboard cards.

## 1.8.5: 2026-11-27

- AI limit checks now run concurrently across installed tools and update each card as soon as its service responds.
- Background AI polling adapts per tool: 5 minutes while active with notifications enabled, 14 minutes when idle or with notifications off, sleeping until reset when all windows are exhausted, and 30 minutes for signed-out or missing tools. Recent cached readings skip an immediate network fetch on launch.
- Quota windows follow a consistent order across tools (5-hour windows before weekly, and Antigravity Gemini before Claude/GPT and Argon), and Gemini CLI caches its project lookup for two hours.

## 1.8.4: 2026-11-27

- Restored the menu bar Network sparkline and one-minute dashboard chart lines at every refresh rate. The lines still break across sleep and missing readings.

## 1.8.3: 2026-11-24

- Weekly CPU load and sensor temperature charts plot hourly averages from stored ten-minute readings, keeping unrecorded gaps even within an hour.
- Hover tooltips on 7-day charts show both hourly average and peak values, while the CPU header keeps reporting the peak from raw ten-minute buckets.
- The combined weekly CPU load and temperature chart uses a dedicated temperature scale in the selected unit.

## 1.8.2: 2026-11-23

- Weekly charts show weekday labels and leave gaps where no measurements were recorded. Saved readings are plotted in chronological order.
- All AI services have logos and distinct quota colors. Antigravity uses a blue vector icon.
- The AI quota chart shows its focus outline during keyboard navigation.

## 1.8.1: 2026-11-23

- Antigravity uses its official full-color icon and blue accents for quota bars and history.
- Reorder AI limit cards in Settings. The same order appears in the menu bar panel and dashboard.

## 1.8.0: 2026-11-21

- Added Antigravity limits using your Antigravity CLI sign-in, with separate Gemini and Claude/GPT 5-hour and weekly quotas, history, and alerts.
- Automatically renews expired Antigravity CLI sessions when needed, so limits keep updating while you work in an IDE.

## 1.7.0: 2026-11-09

- Added optional notifications when an exhausted AI limit becomes available again.
- Added charging guidance and battery reports across sleep.
- Added hover and keyboard details to AI quota history; fixed crowded reset forecasts.

Recovery alerts require supported account sources. Real-account and sleep/wake checks remain open.

## 1.6.0: 2026-11-08

- Added AI limits for OpenCode Go, Kilo, Kiro, Alibaba Token Plan and Coding Plan.
- Added Windsurf cached quotas, CodeRabbit review counts, Gemini CLI work accounts and Hugging Face ZeroGPU.

New integrations still need real-account verification.

## 1.5.0: 2026-11-04

- Added Kimi Code limits, including international accounts, using the existing sign-in.
- Fixed CPU/GPU temperatures dropping when cores are idle.
- The CPU core list grows to fit the Mac's cores.
- Fixed fan status, clipped temperature charts and crowded sensor legends.

## 1.4.0: 2026-11-04

- Processes can be sorted by Network to see each app's download and upload speed.
- The Network dashboard lists the apps using the network.
- Traffic for the last seven days shows the date, download, upload and total for each day.
- Fixed spacing at the bottom of the menu bar panel.

## 1.3.1: 2026-10-30

- The right-click menu opens in full below the menu bar, without a scroll arrow.
- Processes: in Russian, the Force Quit button beside Quit stays on one line.

## 1.3.0: 2026-10-29

- Runs on macOS 15 and later. The charge limit still needs macOS 26.4.
- The update window shows what's new.
- Onboarding: the button on the last step no longer crowds the settings above it.

## 1.2.1: 2026-10-28

- Processes: the list shows nine apps instead of eight.
- Clearer wording in Russian, German, French, Spanish and Chinese; thermal states use the same words everywhere.

## 1.2.0: 2026-10-28

- Processes: search by PID or port as well as by name. `3002`, `:3002`, `localhost:3002` and local URLs find the process listening on that port.
- A found process shows its folder, executable, parent process and listening ports. Quit and Force Quit end only that process, and Monny checks that it actually exited.
- Processes that keep a core busy for over a minute appear at the top of the list with a Quit button.
- The sort menu now sits next to the search field, leaving room for one more row.

## 1.1.1: 2026-10-26

- Added AI limits for ClinePass, Codebuff, Amp, Augment and Nous Portal using the tools’ existing sign-in.
- Added vendor logos for all supported AI tools.
- Fixed the AI history legend layout when many tools are enabled.
- Service requests that carry sign-in credentials now refuse redirects.

## 1.1.0: 2026-10-25

- Processes: search by app or process name, and Quit or Force Quit an app or process from its context menu, with confirmation for Force Quit.
- Battery: a power panel showing what the Mac uses, how much goes into charging and the adapter's rating, or the draw and time left on battery. Overview shows the Mac's power draw next to the battery level.
- AI limits for JetBrains AI (monthly quota and top-up credits, read from local IDE files) and GitHub Copilot (premium requests, chat and completions, using the GitHub CLI sign-in).
- A low AI limit no longer notifies again when the service adjusts its reset time.
- Corrected and refined wording in all six languages.

## 1.0.0: 2026-10-24

First public release. Requires a Mac with Apple silicon and macOS 26 or later.

- Menu bar popover with Overview, Battery and Processes tabs, a global shortcut (⌥⌘M) and optional readings next to the icon.
- Dashboard window with Overview, CPU, Memory, Disk, Network, Battery and Sensors pages and history from 1 minute to 7 days.
- Battery charge limit from 80 to 100% using the built-in macOS setting (macOS 26.4 and later), plus the Optimized Battery Charging switch.
- Temperatures, fan speeds, SSD health and power draw where the Mac reports them; anything the Mac does not expose is shown as unavailable.
- Notifications for a reached charge limit, a hot Mac, low battery, high memory pressure and an app that keeps the CPU busy.
- Optional AI limits for Claude Code, Codex, Cursor and Grok, off by default.
- Automatic updates through Sparkle.
- English, Russian, German, French, Spanish and Simplified Chinese.

The app is signed but not notarized; see [Install](README.md#install) for the one-time first-launch step.
