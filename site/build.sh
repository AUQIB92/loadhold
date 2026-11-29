#!/bin/zsh
set -euo pipefail
cd "$(dirname "$0")"

# 0. The isometric load rig (kit + generated SVG and live script).
(cd iso && node build.mjs)

# 1. Images from the app's own renders.
python3 - <<'PY'
import subprocess
pairs=[("overview-light","overview"),("agents","agents"),("stop-preview","stop-preview"),
       ("developer","ledger"),("timeline","timeline"),("ask-loadhold","ask"),
       ("settings","settings"),("terminal","terminal"),("menu-bar","menu-bar")]
for src,out in pairs:
    for size in (1600,800):
        tmp=f"/tmp/loadhold-{out}-{size}.png"
        subprocess.run(["sips","-Z",str(size),f"../renders/{src}.png","--out",tmp],check=True,stdout=subprocess.DEVNULL)
        subprocess.run(["cwebp","-quiet","-q","86" if size==1600 else "80",tmp,
                        "-o",f"assets/img/{out}{'' if size==1600 else '-800'}.webp"],check=True)
subprocess.run(["sips","-Z","320","../renders/icon-1024.png","--out","/tmp/loadhold-icon.png"],check=True,stdout=subprocess.DEVNULL)
subprocess.run(["cwebp","-quiet","-q","90","/tmp/loadhold-icon.png","-o","assets/img/icon.webp"],check=True)
# The shortcut sheet is transparent; keep its alpha and its native 1400 px width.
for size in (1400, 800):
    tmp=f"/tmp/loadhold-shortcuts-{size}.png"
    subprocess.run(["sips","-Z",str(size),"../renders/shortcuts.png","--out",tmp],check=True,stdout=subprocess.DEVNULL)
    subprocess.run(["cwebp","-quiet","-q","88","-alpha_q","100",tmp,
                    "-o",f"assets/img/shortcuts{'' if size==1400 else '-800'}.webp"],check=True)
PY

# 2. The free download.
mkdir -p assets/download
cp -f ../dist/Loadhold-1.0.dmg assets/download/Loadhold-1.0.dmg

# 3. Pages, sitemap, social card and tour.
cd ..
node site/build.mjs
cd site
if [[ -d node_modules/playwright ]]; then
  node record-tour.mjs
else
  echo "Skipping tour video (run: cd site && npm install)"
fi
echo "Site ready in site/. Preview: python3 -m http.server 8090"
