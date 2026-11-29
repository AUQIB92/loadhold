# Contributing to Loadhold

Loadhold is free software under GNU GPLv3. Contributions are welcome, provided
they keep the app local-first: no analytics, no account, no network client.

## Build

Requirements:

- macOS 26+ on Apple silicon
- Swift 6 command-line tools (Xcode is not required)
- Rust is optional; `build.sh` uses Cargo for the token accelerator when present

```bash
git clone https://github.com/AUQIB92/loadhold.git
cd loadhold
./build.sh
open build/Loadhold.app
```

Headless checks:

```bash
build/Loadhold.app/Contents/MacOS/Loadhold --selftest
build/Loadhold.app/Contents/MacOS/Loadhold --json
```

## Feature requests

Open a **pull request**. The only ask is a star on the repository. There is no
feature-request inbox; a focused PR with the change, the reasoning and the test
is the fastest path.

## Before opening a pull request

- Keep the telemetry readers on public macOS APIs. Do not add private APIs,
  analytics, a login, or a phone-home call.
- Add a focused test or a `--selftest` check when you change a reader or the
  health engine.
- Keep the UI copy honest: say "unavailable" instead of inventing a number.
- Run `swift build -c release` and the `--selftest` table.
- Describe what you changed and why, and include the macOS version you tested.

## License

By contributing, you agree that your contribution is licensed under
**GNU GPLv3** (see `LICENSE`). Do not contribute code you cannot license this way.

## Security

Do not open a public issue for a vulnerability. See `SECURITY.md`.
