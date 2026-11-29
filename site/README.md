# Loadhold site

Static landing page, five comparison pages, privacy, download, demo and a product tour.

## Preview

```bash
cd Loadhold/site
python3 -m http.server 8090
# open http://localhost:8090
```

## Build

```bash
cd Loadhold
./site/build.sh
```

The script regenerates the isometric load rig (`iso/build.mjs` ➜ `assets/iso/`), converts the app screenshots in `renders/` (including the transparent shortcut sheet) to WebP, writes the pages, and records the tour when the local Playwright dependency is installed. The DMG is not published here; it is sent by email during the free launch.

The load rig lives in `iso/`: `build.mjs` draws it with the isometric kit in `iso/kit/`, and writes `iso/rig.svg`, `iso/rig-fragment.html`, `assets/iso/rig.js` and `assets/iso/iso.css`. Edit the geometry there, not in the generated HTML.

```bash
cd site
npm install
node record-tour.mjs   # 54s tour + poster + OG image
```

## Deploy

The output is plain HTML/CSS/JS in `site/`. Point any static host at it. Before publishing:

1. Replace `https://loadhold.arwaalabs.com` in `site/build.mjs` with the real domain.
2. Replace `hello@arwaalabs.com` in the pages if the address changes.
3. Run `./site/build.sh`, then check `site/index.html`, `/vs/*`, `/demo.html` and `/download.html`.
4. Loadhold is GPLv3 free software. The first 100 signed builds are sent by email; the source and build instructions are the permanent free path. No price is published.

No analytics, no external fonts, no third-party scripts.
