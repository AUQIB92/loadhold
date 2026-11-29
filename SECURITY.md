# Security policy

Loadhold reads local system telemetry and the CLIs' own local logs. It has no
account and no network client in this build. A vulnerability that leaks local
data, escapes the app, or lets a process be stopped without the user's action is
serious.

## Reporting

Open a private security advisory at
**https://github.com/AUQIB92/loadhold/security/advisories/new** with:

- the Loadhold version and macOS version;
- the smallest reproduction you can share;
- what data or process was exposed.

Please do not open a public issue for an unfixed vulnerability. We will
acknowledge the report and coordinate a fix and disclosure.

## Scope

- The macOS app in `Sources/Loadhold`
- The Rust `loadhold-tokens` helper
- The website in `web/` and the static archive in `site/`
- The build and packaging scripts

Out of scope: issues in macOS, Claude Code, Codex, OpenCode, Cursor or other
third-party software; social engineering; and reports that require a jailbroken
or already-compromised Mac.
