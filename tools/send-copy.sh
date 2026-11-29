#!/bin/zsh
# Record one signed-build send and print the reply template.
# The app is GPLv3; this counter only tracks the signed-build offer.
set -euo pipefail
cd "$(dirname "$0")/.."

EMAIL="${1:-}"
if [[ -z "$EMAIL" ]]; then
  echo "usage: tools/send-copy.sh person@example.com"
  exit 64
fi

node - "$EMAIL" <<'NODE'
const fs = require("fs");
const email = process.argv[2];
const path = "web/content/launch.json";
const launch = JSON.parse(fs.readFileSync(path, "utf8"));
if (launch.claimed >= launch.total) {
  console.log(`No free copies left (${launch.claimed}/${launch.total}).`);
  console.log("The source is still GPLv3: point the request at /source.");
  process.exit(1);
}
launch.claimed += 1;
fs.writeFileSync(path, JSON.stringify(launch, null, 2) + "\n");
const left = launch.total - launch.claimed;
console.log(`Recorded ${launch.claimed}/${launch.total}. ${left} signed build${left === 1 ? "" : "s"} left.`);
NODE

CLAIMED=$(node -e 'console.log(require("./web/content/launch.json").claimed)')
TOTAL=$(node -e 'console.log(require("./web/content/launch.json").total)')

cat <<EOF

To: $EMAIL
Subject: Your Loadhold signed build

Hi,

Thanks for requesting Loadhold. The signed DMG is attached.

- macOS 26+ on Apple silicon.
- Right-click Loadhold → Open once; the build is ad-hoc signed, not notarized.
- Loadhold is GPLv3 free software: https://github.com/AUQIB92/loadhold

If anything breaks, reply to this email with your Mac model and macOS version.

— ArwaaLabs

Attachment: dist/Loadhold-1.0.dmg
EOF

if [[ "$CLAIMED" -ge "$TOTAL" ]]; then
  echo
  echo "That was the last free signed build. Rebuild and redeploy the site so it shows:"
  echo "  No free copies left"
  echo
  echo "  cd web && npm run build:static"
fi
