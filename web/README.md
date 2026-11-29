# Loadhold web (Next.js)

The product site for **Loadhold**. Next.js 16 (App Router), React 19, hand-written CSS. No UI framework, no analytics, no third-party fonts.

The older static site in `../site` is kept as an archive and as the generator for the isometric load rig and app screenshots. The Next app is the site to deploy.

## Run

```bash
cd Loadhold/web
npm install
npm run dev
# http://localhost:3000
```

```bash
npm run build
npm start
```

## Routes

| Route | Purpose |
|---|---|
| `/` | Product story: failure, features, guard, ledger, load rig, keyboard, pricing, compare, FAQ |
| `/pricing` | Free-for-everyone license and download |
| `/download` | Direct DMG, checksum and first-launch notes |
| `/about` | About Loadhold |
| `/changelog` | Release notes with dates |
| `/benchmark` | Measured footprint and how to reproduce it |
| `/club` | The 30 GB Club: opt-in session autopsies and receipt |
| `/privacy` | Local-only policy |
| `/vs` | Comparison index |
| `/vs/vitals`, `/vs/istat-menus`, `/vs/stats`, `/vs/activity-monitor`, `/vs/macstats-lume` | Comparison pages |

## Deploy to Netlify

Target: **https://loadhold.netlify.app** (or whatever site URL Netlify gives you).

`netlify.toml` at the repo root already holds the settings, because the repo root
is the macOS app and the site is this subdirectory:

```toml
[build]
  base = "web"
  command = "npm run build:static"
  publish = "out"

[build.environment]
  NEXT_PUBLIC_SITE_URL = "https://loadhold.netlify.app"
```

1. Push the repo to GitHub.
2. Netlify → **Add new site → Import an existing project** → pick the repo.
3. Leave the build settings empty (the file supplies them) or mirror them:
   base `web`, command `npm run build:static`, publish `out`.
4. Do **not** add a custom domain. Use the Netlify subdomain.
5. Deploy. Check `/`, `/pricing`, `/download`, `/vs/vitals`, `/sitemap.xml`,
   `/robots.txt` and the OG image.

`next.config.ts` treats `NETLIFY=true` as a static export, so the pages publish
as plain HTML from `web/out/`. The two Functions in `netlify/functions` handle
download tracking.

## Download tracking

Every `/api/download` click increments a Netlify Blobs counter and stores the
last 200 events (timestamp, country, referrer, user agent; no IP). Bots,
prefetches and non-GET requests are ignored. The download button points at
`/api/download`, which records the event and redirects to the DMG on GitHub
Releases:

```text
https://github.com/AUQIB92/loadhold/releases/latest/download/Loadhold-1.0.dmg
```

The DMG is **not** committed. `package.sh` writes `dist/Loadhold-1.0.dmg`; upload
it to the release with `gh release upload v1.0.0 dist/Loadhold-1.0.dmg`. The
committed `public/download/Loadhold-1.0.sha256` supplies the checksum shown on
the download page, so a fresh clone builds the site without the binary.

Set a private stats key in Netlify:

```bash
DOWNLOAD_STATS_KEY=choose-a-long-random-string
```

Then read the count and recent events at:

```text
https://loadhold.netlify.app/api/downloads?key=YOUR_KEY&limit=50
```

The public, events-free count is at `/api/download-count` and is shown on the
website. If the key is not set, `/api/downloads` returns 404. A direct request
for `/download/Loadhold-1.0.dmg` is 302-redirected to the release by
`netlify.toml`.

**Manual drag-and-drop:** run `npm run build:static` and drag the **contents**
of `web/out/` (not the repo, not the `out` folder itself) into Netlify Drop.


## Agent-native and security commands

The app binary is also the CLI:

```bash
Loadhold --status                     # score, verdict, load, today's tokens
Loadhold --projects                   # project ledger
Loadhold --exposure                   # exposure score + findings
Loadhold --mcp                        # stdio MCP server (8 tools)
Loadhold run --workspace . -- claude  # Shield sandbox
Loadhold --hook-snippet               # Claude Code PreToolUse guard
Loadhold --junk                       # scratch folders, preview only
Loadhold --team --out team.json       # portable ledger
```

The MCP server exposes `loadhold_status`, `loadhold_agents`, `loadhold_projects`,
`loadhold_budget`, `loadhold_tokens`, `loadhold_junk`, `loadhold_pause` and
`loadhold_resume`. It is read-only apart from pause/resume, and resumes anything
it paused when the client disconnects.

## Pricing ladder

The offer is simple:

- **Free** — every feature, no trial, no key, no limit.
- **Delivery** — direct DMG from the GitHub release, counted at `/api/download`.
- **Source** — GPLv3 at `github.com/AUQIB92/loadhold`.

Edit `components/PricingLadder.tsx` and the copy in `app/pricing/page.tsx` and `app/page.tsx` together. There is no price, countdown, seat inventory or paid tier.

## Assets and the load rig

- App screenshots: `public/img/*.webp`, generated from `../renders` by `../site/build.sh`.
- Shortcut sheet: `../renders/shortcuts.png` → `public/img/shortcuts.webp` (transparent).
- Session receipt: `../renders/receipt.png` → `public/img/receipt.webp` (1080×1350, from the app’s receipt renderer).
- OG image: `public/img/og.png`, generated from `tools/og.html` with headless Chrome. Re-capture at 1200×630 if the copy changes.
- Load rig: generated by `../site/iso/build.mjs`. The app uses:
  - `content/rig-fragment.html` (the plate markup + SVG, read at build time)
  - `public/iso/rig.js` (the live needle/spring script)
  - `app/iso.css` (the kit CSS, re-scoped to `.iso[data-theme]`)

  To regenerate the rig, run the static site build, then copy the three files. `components/LoadRig.tsx` reads the fragment at request/build time.

## Content rules

The site is deliberately editorial, not a SaaS template:

- Warm paper, ink, one rust signal; no gradients, glass, purple or stock blobs.
- Serif display, system sans body, mono labels and numbers.
- Real app screenshots and real sources; the simulator and load rig are labeled.
- No fake testimonials, user counts, logos or urgency.
- The app is free for everyone, and no price is published.

Launch and marketing plan: `../docs/DISTRIBUTION.md`.
