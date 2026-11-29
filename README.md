<p align="center">
  <img src="renders/icon-1024.png" width="112" alt="Loadhold icon">
</p>

<h1 align="center">Loadhold</h1>
<p align="center"><strong>Know what your Mac is carrying.</strong></p>
<p align="center">A local-first diagnostic monitor for the coding-agent era.<br>
Real system data, a replayable timeline, and an on-device assistant — no account, no analytics, no cloud.

A ship's hold carries the cargo. *Loadhold* is the instrument that tells you what your Mac is holding, and which way it is heading.</p>

<p align="center">
  <img alt="macOS 26+" src="https://img.shields.io/badge/macOS-26%2B-111315">
  <img alt="Swift 6" src="https://img.shields.io/badge/Swift-6.4-F05138">
  <img alt="Apple silicon" src="https://img.shields.io/badge/Apple%20silicon-arm64-0A84FF">
  <img alt="No network" src="https://img.shields.io/badge/telemetry-none-2FA83A">
  <img alt="GPLv3" src="https://img.shields.io/badge/license-GPLv3-2FA83A">
  <a href="https://github.com/AUQIB92/loadhold"><img alt="Star Loadhold on GitHub" src="https://img.shields.io/github/stars/AUQIB92/loadhold?style=social"></a>
</p>

<p align="center"><strong>Star the repo is the only ask.</strong> Features go in as pull requests.</p>

---

## Why another Mac monitor?

Mac monitors answer **how busy** the machine is. Very few answer **why**, **what changed**, and **what is safe to stop**. Loadhold is built around those three questions.

| | Activity Monitor | Vitals | **Loadhold** |
|---|---|---|---|
| Grouping | ~1,000 process rows | ~60 app rows | App **and project** rows |
| Diagnosis | You read the columns | Alerts with a Quit button | **Loadhold Score with evidence and a ranked cause** |
| History | Live graphs | Up to a year | **Scrubbable replay with an event log** |
| Assistant | — | Links to chatbots | **Ask Loadhold — Apple's on-device model over local telemetry** |
| Coding agents | Invisible | A tab | **Watchdog, budgets, safe pause/stop** |
| Token spend | — | AI plan limits | **Per-session tokens, cost, burn rate and budget pause** |
| Project cost | — | Ports and memory | **CPU, memory, energy, tokens, estimated cost, idle time** |
| Menu bar | — | Configurable items | Metric, **today's tokens or dollars**, or the Loadhold score |
| Privacy | Local | Local | Local — **the app has no network client at all** |

### What only Loadhold does

1. **A score that shows its work.** Every point lost is a finding with a number, a cause, and a next step. No mystery health ring.
2. **Replay, not just history.** Ports opening, agents starting, pressure rising and thermal spikes become events on a scrubbable timeline.
3. **Ask Loadhold.** Apple Intelligence runs on this Mac and answers questions such as *“Why is Chrome busy?”* or *“What did my agents cost today?”* from the snapshot, ports, agent sessions and the token ledger. The prompt never leaves the machine; a deterministic rules engine answers when the model is unavailable.
4. **Agent Watchdog.** Detects a runaway Claude Code/Codex/OpenCode session from its whole process tree, scores the risk, and offers **Pause (SIGSTOP) → Stop (SIGTERM) → Force stop (SIGKILL)** — each with a preview, never silently.
5. **Token control.** The only meter that can stop the meter. Price every session from its own JSONL logs, show the four token classes, burn rate and cache hit, warn at 80% of a session or daily budget, then pause the whole tree with SIGSTOP. Every other tracker can only tell you what you spent.
6. **Cache-expiry guard.** Reads Claude Code's own cache TTL hint (5 minutes or 1 hour), counts down the reusable prefix, warns two minutes before expiry, and flags a prefix that keeps being rewritten instead of read.
7. **Policy-driven idle pause.** Parks a truly quiet agent tree after 20 minutes, or the least-recently-used idle tree when swap crosses the configured threshold. Resume one session or all from the menu bar; the parked RAM is visible.
8. **Orphan reaper.** Groups detached Cursor/VS Code extension hosts, language servers and node/python trees, shows the real RAM/CPU, and routes cleanup through the safe-stop preview with a persisted “saved this week” counter.
9. **Project ledger.** The unit is the project, not the process. See the agent sessions, dev servers, memory, energy, electricity cost, **token cost** and idle time a project is actually carrying — and whether quitting is safe.
10. **Quota pacer.** Pick a plan label, enter your own 5-hour and weekly token caps, and watch live burn against real rolling windows built from the CLIs' own per-turn timestamps. Time to Wall sits in the menu bar; a 3x burn spike raises an alert. Loadhold never calls a vendor quota API.
11. **Invoice-ready chargeback.** Export the project ledger as local CSV or PDF, with date range, API-equivalent token cost, estimated energy cost and active agent hours. No cloud, no account, no spreadsheet cleanup.
12. **A local savings counter.** The menu-bar popover shows cache alerts and orphan RAM reclaimed, so the value is measured in work avoided, not a dashboard impression.
13. **Exposure score.** One number for the agent attack surface: permission bypass flags, readable credentials, MCP servers, unsigned binaries, exposed agent ports and secret-shaped strings in local logs. Every point lost is a finding with a path and a fix.
14. **Loadhold Shield.** `Loadhold run` starts an agent inside a deny-by-default Seatbelt profile: writes only under the workspace and `/tmp`, no network by default, credential paths denied. A Claude Code hook guard and an Ed25519-signed security receipt close the loop.
15. **Agent-native access.** A stdio MCP server and `loadhold` status commands let an agent read its own budget, the project ledger and the exposure report — and ask to pause itself, reversibly.
16. **Scratch-folder audit.** Measure the temp folders agents leave behind, show age and writer, and move only the safe ones to the Trash after a preview.
17. **A portable team ledger.** Export per-machine JSON/CSV and merge files locally. No account, no cloud.

---

## Promo

A **21-second promo** is at `dist/Loadhold-promo.mp4` and is served at `/video/loadhold-promo.mp4` on the site.

## Screens

### Overview — score, evidence, live cards
![Loadhold overview](renders/overview-light.png)

### Timeline — scrub what changed
![Loadhold timeline](renders/timeline.png)

### Ask Loadhold — on-device answers
![Ask Loadhold](renders/ask-loadhold.png)

### Developer ledger — ports, projects, Homebrew
![Loadhold developer](renders/developer.png)

### Agent Watch — runaway detection, spend and budgets
![Loadhold agents](renders/agents.png)

### Tokens — every session priced, with a stop button
![Loadhold tokens](renders/tokens.png)

### Safe stop — see what dies before it dies
![Loadhold stop preview](renders/stop-preview.png)

### Eight themes
![Loadhold themes](renders/themes.png)

`Terminal` uses the Geist Pixel number face; `Paper` is a warm light theme; `Loadhold` follows the Mac's appearance.

---

## Run it

### Requirements

- macOS **26.0** or later. The app targets 26 because the on-device assistant is part of the product; the telemetry readers themselves use APIs available on macOS 15.
- Apple silicon
- For building: Swift 6 command-line tools. **Xcode is not required.**
- Rust is **optional**: `build.sh` uses Cargo to build the `loadhold-tokens` accelerator when available, and the Swift parser is the fallback.

### Build

```bash
cd Loadhold
./build.sh
open build/Loadhold.app
```

`build.sh` builds the release binary, creates `Loadhold.app`, renders the icon, bundles the optional Rust helper, and ad-hoc signs the bundle. Build products land in `Loadhold/build/`. `package.sh` additionally writes the DMG and ZIP into `dist/`. The DMG is not linked publicly during the free launch; it is attached to the reply from business@arwaalabs.com.

The Rust helper (`rust/loadhold-tokens`) scans the large Claude/Codex JSONL logs for today's tokens; the app calls it when present and falls back to Swift otherwise. It is the one heavy job where Rust earns its place: streaming tens of megabytes of JSONL, off the UI path.

### Download

```bash
dist/Loadhold-1.0.dmg
```

This file is the free public download. It is served at
`/download/Loadhold-1.0.dmg` on the site, and the same file is in `dist/` for
release. The source is GPLv3.

The build is ad-hoc signed, so macOS may ask you to right-click → **Open** the first time.

### Download tracking

The site routes the Download button through `/api/download`, a Netlify Function
that records a timestamp, country, referrer and user agent (no IP), then
redirects to the DMG. The last 200 events and the total are available at
`/api/downloads?key=YOUR_KEY`. Set `DOWNLOAD_STATS_KEY` in Netlify to a long
random value; without it the stats endpoint returns 404. The public count is at
`/api/download-count` and is shown on the home, download and footer areas. The
DMG remains directly available at `/download/Loadhold-1.0.dmg` as a fallback.

### License and download

Loadhold is **free software under GNU GPLv3** — see [`LICENSE`](LICENSE). The source is at **[github.com/AUQIB92/loadhold](https://github.com/AUQIB92/loadhold)**. You can read it, build it, change it and share it; if you distribute a modified build, it must stay under GPLv3.

The signed build is **free to download for everyone**, with no 100-copy limit. The source is GPLv3; build it yourself if you prefer. The offline license verifier stays in the build for a future signed-build flow. Activation is local: the app verifies an HMAC-signed key, with no account, checkout SDK or license server. The development generator is:

```bash
swift tools/licensegen.swift --tier personal --email you@example.com
swift tools/licensegen.swift --tier studio --email studio@example.com --machines MACHINE_ID
```

The license verifier is retained for a future signed-build flow. Replace the placeholder secret in `LicenseManager.swift` and `tools/licensegen.swift` together before issuing any signed-build keys. A machine-bound key is checked against the Machine ID shown in the app; an unbound key's seat count is a license term rather than a remote activation audit.

### Headless checks

```bash
Loadhold.app/Contents/MacOS/Loadhold --selftest          # real readers, one pass/fail table
Loadhold.app/Contents/MacOS/Loadhold --json              # the same snapshot as JSON
Loadhold.app/Contents/MacOS/Loadhold --ask "Why is my Mac busy?"
Loadhold.app/Contents/MacOS/Loadhold --guard             # agent health + project ledger
Loadhold.app/Contents/MacOS/Loadhold --cache             # cache TTL, parked RAM, orphan groups
Loadhold.app/Contents/MacOS/Loadhold --quota             # 5-hour/weekly pacer and Time to Wall
Loadhold.app/Contents/MacOS/Loadhold --chargeback        # invoice-ready project totals
Loadhold.app/Contents/MacOS/Loadhold --license           # free launch, machine ID and license status
Loadhold.app/Contents/MacOS/Loadhold --tokens            # token ledger for today
Loadhold.app/Contents/MacOS/Loadhold --budget            # budget status for an agent or script
Loadhold.app/Contents/MacOS/Loadhold --budget --budget-json
Loadhold.app/Contents/MacOS/Loadhold --status            # score, verdict, load and today's tokens
Loadhold.app/Contents/MacOS/Loadhold --projects          # project ledger
Loadhold.app/Contents/MacOS/Loadhold --exposure          # local exposure audit and posture score
Loadhold.app/Contents/MacOS/Loadhold --junk              # agent scratch folders (preview)
Loadhold.app/Contents/MacOS/Loadhold --junk-clean        # move the safe ones to the Trash
Loadhold.app/Contents/MacOS/Loadhold --team --out team.json
Loadhold.app/Contents/MacOS/Loadhold --team-merge a.json b.json
Loadhold.app/Contents/MacOS/Loadhold --mcp               # stdio MCP server for agents
Loadhold.app/Contents/MacOS/Loadhold run --workspace . -- claude   # Shield sandbox
Loadhold.app/Contents/MacOS/Loadhold --hook-snippet       # Claude Code hook guard config
Loadhold.app/Contents/MacOS/Loadhold --security-receipt   # Ed25519-signed exposure receipt
Loadhold.app/Contents/MacOS/Loadhold --render            # all screenshots in renders/
```

---

## What is real (and what is not)

Loadhold never fabricates a number. Where macOS does not expose a metric, the page says so.

| Signal | Source | Status |
|---|---|---|
| CPU total, per-core, load | Mach `host_processor_info` | Live |
| Memory, pressure, swap | `host_statistics64`, `vm.swapusage` | Live |
| Disk capacity + throughput | `statfs`, `IOBlockStorageDriver` | Live |
| Network throughput, interfaces | 64-bit `NET_RT_IFLIST2`, CoreWLAN | Live |
| GPU utilization + memory | `IOAccelerator` performance statistics | Live |
| Battery, cycles, health, watts | IOPS + `AppleSmartBattery` | Live (MacBooks) |
| Temperatures + fan RPM | SMC via IOKit | Live, read-only |
| Processes, CPU, memory, disk I/O | libproc + `rusage_info_v6` | Live |
| Per-process energy | `ri_energy_nj` | Live estimate |
| Agent tree, risk, budgets | process tree + local baselines | Live |
| Per-session tokens | Claude/Codex JSONL + OpenCode SQLite, local only | Live, best effort |
| Token cost + burn rate | local price table + token classes | Live estimate, editable |
| 5-hour / weekly quota pace | sampled local token history + user caps | Local estimate, never vendor API |
| Chargeback CSV/PDF | project ledger, date range, token + energy | Live export |
| Free | GPLv3, no key required | Free signed download and source; verifier retained for a future signed-build flow |
| Prompt-cache TTL | Claude JSONL `usage.cache_creation` hints | Live, best effort |
| Idle / swap parked RAM | agent tree activity + `vm.swapusage` | Live; pause is reversible, on by default |
| Orphan groups | parentage, age, memory, ports | Live, preview before stop |
| Session/daily spend budgets | local totals + UserDefaults | Live; pause is opt-in |
| Project energy/cost/idle | project ledger, persisted daily | Live estimate |
| Process signature, Team ID, sandbox | `Security.framework` | Live, on demand |
| Exposure score | agent config files, credential existence, `codesign`, log patterns | Live (5 min cache) |
| Shield sandbox | generated Seatbelt profile via `sandbox-exec` | Live |
| Security receipt | local Ed25519 key, CryptoKit | Live |
| Endpoint Security / Network Extension | Apple-granted entitlement | **Not included** |
| Listening ports + project folders | `lsof` + `proc_pidinfo` | Live |
| Agent sessions + local token totals | process scan + CLI JSONL logs | Live, best effort |
| System output volume | CoreAudio | Live |
| Bluetooth + battery levels | `system_profiler` | Live, on demand |
| Fan **control** | SMC write + privileged helper | **Not included** |
| Per-app volume | audio tap + privileged installer | **Not included** |
| Neural Engine utilization | no public counter | **Explicitly not faked** |
| AI plan limits | vendor account APIs | **Not guessed** |

### Privacy

- No network client, no analytics, no account, no third-party SDK.
- **Measured on this Mac:** 0.0% idle CPU, ~136 MB RSS with the full window, 2 s sampling. The footer shows Loadhold's own live footprint.
- The only sources read are the CLIs' own local logs (`~/.claude/projects`, `~/.codex/sessions`), OpenCode's local SQLite token rows (read-only), and the local `prices.json`; no OAuth token, no Keychain access, no vendor API.
- History and events are JSON in `~/Library/Application Support/Loadhold/`.
- Ask Loadhold uses Apple's **on-device** `FoundationModels` session. The context is assembled locally and never uploaded.

---

## Architecture

```
Sources/Loadhold/
  Core/        Theme, models, health engine, event log, settings, assistant
  Metrics/     CPU, memory, disk, network, GPU, battery, SMC, processes,
               ports, agents, tokens, audio, JSON export
  UI/          Overview, Timeline, detail pages, Ask, menu bar, settings
  Renderer.swift  Offscreen ImageRenderer screenshots (no display needed)
```

- **`SystemSampler`** is an actor. Mach, IOKit and libproc work runs off the main actor; the UI receives immutable `MetricSnapshot` values.
- **`AgentWatchdog`** walks each agent's process tree, keeps per-session baselines (CPU sustained, memory slope, children, swap, wall time, budgets), and scores risk 0–100. It never acts without a user action unless auto-pause is explicitly enabled.
- **`ProjectLedger`** aggregates processes under project roots, accumulates daily watt-hours, and turns them into an estimated electricity cost. It persists Wh across launches.
- **`StopPreviewView`** resolves the dependency tree before a graceful/force stop; `Pause` is SIGSTOP, `Stop` is SIGTERM, `Force` is SIGKILL.
- **`SelfReader`** samples Loadhold's own CPU and memory, so the app can show its footprint.
- A ring buffer keeps **30,000 history points** (about 16 hours at two seconds) and persists it. The replay timeline reads the same buffer.
- **`EventLog`** diffs snapshots: ports opening/closing, agent sessions starting/ending, pressure transitions, CPU/thermal spikes, unplugging. Spikes are rate-limited; the log caps at 400 events.
- **`HealthEngine`** scores the machine 0–100 and emits ranked `LoadholdFinding`s with evidence and an action. The Overview, menu bar and assistant all share it.
- **`LoadholdAssistant`** is an actor around `LanguageModelSession`; `AskContext` compacts the snapshot, top apps, ports, agents, events and history into a bounded prompt. A rules engine is the fallback for Macs without Apple Intelligence.
- **`TokenReader`** reads the CLIs' local JSONL logs into a per-session ledger: the four token classes, models, turns, tool calls, cache hit and any cost the CLI wrote itself. A local editable `prices.json` prices the rest; unknown models stay unpriced. Sessions attach to a live process by working directory, agent and time, and ambiguous rows stay detached rather than guessed.
- **`CacheGuardReader`** reads only the tail of recent Claude Code transcripts, honors the `ephemeral_1h`/`ephemeral_5m` cache hint, and exposes last-turn usage, TTL and a low-read-ratio invalidation signal. It never guesses an expired TTL.
- **`OrphanDetector`** groups detached editor helpers, LSPs and dev-server trees by parentage, excludes active agent trees, and leaves every stop behind the safe-stop preview.
- **`QuotaPacer`** computes true rolling 5-hour and weekly windows from the CLIs' own per-turn timestamps (`TokenUsageStore`, 35 days, aggregate numbers only). The older sampled history remains as the first-run fallback. It never guesses a vendor limit.
- **`ReplayRollupStore`** keeps hourly average/max rows for 30 days in `replay.sqlite`; the timeline reads raw points for short spans and rollups for day/week/month.
- **`TokenParseCache`** keys parsed transcripts by size and modification time, so an unchanged log is not read again.
- **`SecurityAuditor`** performs the local exposure audit: agent config posture, readable credentials (counted, never opened), MCP inventory, code signatures, exposed agent ports and a secret-pattern scan over local transcripts.
- **`Shield`** generates a deny-by-default Seatbelt profile for `Loadhold run`, evaluates Claude Code `PreToolUse` hook payloads, reports writes outside the workspace, and signs a security receipt with an Ed25519 key kept locally.
- **`ChargebackStore`** persists a compact daily project ledger; `ChargebackExporter` writes CSV or a local PDF invoice with agent tokens, API-equivalent cost, active agent hours and estimated energy.
- **`LicenseManager`** marks the app as GPLv3 open source and keeps the signed offline-key verifier for a future signed-build flow; there is no account or license server.
- **`AgentTokenSlice`** joins the ledger to `AgentHealth`. Session and daily dollar budgets warn at 80%, flag at 100%, and optionally pause the whole tree with SIGSTOP.
- **`loadhold-tokens`** (Rust) streams the large Claude/Codex JSONL logs off the UI path and returns the session ledger; the Swift parser is the fallback.
- `ImageRenderer` renders every screen offscreen, which is how the screenshots in this README were produced without a display.

### Keyboard

| Shortcut | Action |
|---|---|
| `⌃⌥⌘H` | Hold / resume the riskiest session (system-wide) |
| `⇧⌘R` | Copy and save a session receipt |
| `⌘J` | Ask Loadhold |
| `⌘K` | Command palette (tabs, themes, actions) |
| `⌘/` | Keyboard shortcut sheet |
| `⌘R` | Sample now |
| `⌘,` | Settings |
| `⌘1`…`⌘9` | Jump to a tab |
| `↑` / `↓`, `Page Up` / `Page Down` | Scroll the active panel (when no text field is focused) |
| `⇧⌘J` | Jump to Agents |
| `⇧⌘D` | Jump to Developer |
| `⇧⌘C` | Copy the snapshot as JSON |

### Exposure and Shield

```bash
Loadhold --exposure                        # posture score + evidence
Loadhold run --workspace . -- claude       # deny-by-default sandbox
Loadhold --hook-snippet                    # Claude Code PreToolUse guard
Loadhold --audit-writes . --minutes 60     # writes outside the project
Loadhold --security-receipt --out r.json   # Ed25519-signed incident receipt
Loadhold --verify-receipt r.json
```

`run` denies network by default (`--allow-network` to opt in), restricts writes
to the workspace and `/tmp`, and denies `~/.ssh`, `~/.aws`, `~/.config/gh`,
keychains and the agents' own credential files. The hook guard denies the same
reads, writes outside the hook payload's `cwd`, and `curl … | sh`. The receipt is
signed with a key generated on this Mac and stored in
`~/Library/Application Support/Loadhold/`; verification is local.

---

## Provenance and honesty

Loadhold began as a study of **Vitals 1.13.13** (Fore Studio) and its public site. The shipped DMG was inspected for structure and resources: `LSUIElement`, the Sparkle updater, the `_vitals` zsh completion script, the OFL `GeistPixel-Square.ttf`, and the app's feature vocabulary. That evidence shaped the interaction model.

The implementation here is independent Swift/SwiftUI code. No Vitals source or proprietary asset is copied. Theme names and colors follow the publicly documented Vitals themes; the Geist Pixel font is used under its SIL Open Font License (included in `Resources/GeistPixel-OFL.txt`).

**Loadhold is not affiliated with, endorsed by, or a distribution of Vitals or Fore Studio.**

The original DMG is kept outside the app in `../reference/` for provenance.

---

## Where this goes next

The internal research notes on the market, token control and agent security are kept out of the public repository. The code, the build and the limitations above are the public documentation.

The wedge is not more graphs. It is the **agent-era performance guard**: detect runaway Claude Code/Codex/Cursor sessions, pause them before swap, attribute cost to the project, replay what changed, and make “stop this” safe. The plan covers the market evidence, competitive gaps, pricing, launch plan and a 90-day roadmap.

## Known limits / next

**Implemented in this build:** Agent Watchdog with budgets and pause/stop, prompt-cache TTL guard, idle/swap auto-park with resume-all, orphan helper reaper with safe-stop previews, exact per-turn quota windows, 30-day hourly replay, token parse cache, Gemini adapter, MCP server and status CLI, scratch-folder audit, exposure score, Loadhold Shield (sandbox run, hook guard, signed receipt), team ledger export, invoice-ready CSV/PDF chargeback, GPLv3 open source, offline signed licensing (retained for a future signed-build flow), project ledger with energy/cost, self-footprint card, Rust token accelerator.

**Still on the P0 list (see the plan):** Developer ID notarization, Sparkle updates, macOS 15 support, per-app network helper, multi-Mac team dashboard.

- Fan curves are displayed, not written: SMC writes need a privileged helper and cooperation with `thermalmonitord`.
- History keeps 30,000 raw points (~16 hours at 2 s) plus hourly rollups for 30 days. Spans longer than a few hours read the rollups, so the shape is real but per-sample detail is not retained for a month. Pausing holds a process with SIGSTOP; Loadhold resumes it on quit, but a force-quit while paused can leave it stopped until you resume it or reboot.
- Project cost combines electricity and token spend. Token cost is an **API-equivalent estimate** from the local price table; subscription plans have no marginal dollar cost, so treat the number as value burned, not a bill.
- Quota pacing builds rolling 5-hour and weekly windows from the CLIs' own per-turn timestamps, stored locally for 35 days; **you enter the caps**. It does not read a vendor account or guess a plan limit; if Loadhold was quit for long periods, coverage is labeled instead of fabricated.
- Chargeback exports are invoice-ready but not a vendor bill: token cost is API-equivalent and energy is a kernel estimate.
- The app is GPLv3 and needs no key. The offline license verifier remains local for a future signed-build flow; a machine-bound key is enforced on this Mac, and an unbound key's seat count is a license term, not a remote activation audit. There is no license server or account.
- The token ledger covers **today** for Claude, Codex and OpenCode, and best-effort Gemini CLI sessions; per-turn points are kept 35 days, so the seven-day chart fills in as the Mac runs. The cache guard reads Claude Code transcripts (where the 5-minute/1-hour hint is written). Cursor has no stable local usage log, so it is detected as an agent but not priced; Loadhold skips a row rather than guessing.
- Shield is a local Seatbelt profile and a hook guard, not a kernel extension. **Endpoint Security and Network Extension enforcement need Apple-granted entitlements and are not shipped**; the exposure audit says so instead of pretending. `sandbox-exec` is deprecated by Apple but still works on macOS 26.
- macOS 26+ only; the on-device assistant is the reason.
- The build is ad-hoc signed, not notarized; a clean Mac needs right-click → Open.
- Per-app audio needs an audio tap entitlement and a privileged installer.
- ANE utilization and vendor AI-plan limits need private/authenticated APIs and are deliberately not fabricated.
- On-device answers require Apple Intelligence enabled and the model assets present; Loadhold says “Local rules” instead of pretending otherwise.
- Intel Macs are not targeted; SMC keys differ and the app is arm64-only.

---

<p align="center"><sub>Built with SwiftUI, Mach, IOKit, SMC, libproc, CoreAudio and Foundation Models. Everything stays on this Mac.</sub></p>
