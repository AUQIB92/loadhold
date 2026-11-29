import type { Metadata } from "next";
import Link from "next/link";
import { readFileSync } from "node:fs";
import path from "node:path";
import Reveal from "@/components/Reveal";
import DownloadCounter from "@/components/DownloadCounter";
import { CONTACT, DMG, DOWNLOAD_LABEL, NEW_PR_URL, STAR_URL, VERSION } from "@/lib/site";

export const metadata: Metadata = {
  title: "Download Loadhold — free for everyone",
  description:
    "Download Loadhold for macOS 26+ on Apple silicon. Completely free and open source under GPLv3. No account, no trial, no license server.",
  alternates: { canonical: "/download" },
};

function checksum() {
  // The DMG lives in the GitHub release, not in git. The committed .sha256
  // file lets a fresh clone build the site without the 4 MB binary.
  try {
    const file = path.join(process.cwd(), "public", "download", "Loadhold-1.0.sha256");
    const first = readFileSync(file, "utf8").trim().split(/\s+/)[0];
    if (/^[a-f0-9]{64}$/i.test(first)) return first;
  } catch {}
  return "unavailable";
}

export default function DownloadPage() {
  const sha = checksum();

  return (
    <main id="main">
      <section className="page-hero">
        <div className="shell">
          <span className="eyebrow">Loadhold {VERSION} / free</span>
          <h1 className="display">Download Loadhold free.</h1>
          <p className="lede">
            Completely free and open source under GPLv3. No account, no trial,
            no key, no 100-copy limit. Use the signed DMG or build it yourself.
          </p>
          <div className="hero-actions" style={{ marginTop: 26 }}>
            <a className="btn" href={DMG} download>
              {DOWNLOAD_LABEL} <span className="arrow">→</span>
            </a>
            <Link className="btn ghost" href="/source">
              Build from source
            </Link>
          </div>
          <p className="fine" style={{ marginTop: 14 }}>
            <DownloadCounter /> · free for everyone ·{" "}
            <a href="/video/loadhold-promo.mp4">21-second promo</a>.
          </p>
        </div>
      </section>

      <section className="page-section">
        <div className="shell">
          <div className="info-grid">
            <div className="info">
              <h3>What you need</h3>
              <ul>
                <li>macOS 26.0 or later</li>
                <li>Apple silicon</li>
                <li>About 3.3 MB DMG</li>
                <li>No account; no key</li>
              </ul>
            </div>
            <div className="info">
              <h3>First launch</h3>
              <ul>
                <li>Open the DMG and drag Loadhold to Applications.</li>
                <li>Right-click Loadhold → Open once. The build is ad-hoc signed, not notarized.</li>
                <li>If macOS still blocks it: System Settings → Privacy &amp; Security → Open Anyway.</li>
              </ul>
            </div>
            <div className="info" id="checksum">
              <h3>Verify</h3>
              <ul>
                <li>Open Terminal and run:</li>
              </ul>
              <pre className="checksum" style={{ whiteSpace: "pre-wrap" }}>
                shasum -a 256 ~/Downloads/Loadhold-{VERSION}.dmg
              </pre>
              <p className="fine" style={{ marginTop: 8 }}>
                SHA-256
              </p>
              <pre className="checksum">{sha}</pre>
            </div>
            <div className="info">
              <h3>Headless checks</h3>
              <ul>
                <li><code>Loadhold --selftest</code> — real readers, pass/fail</li>
                <li><code>Loadhold --guard</code> — agent health + project ledger</li>
                <li><code>Loadhold --ask "…"</code> — on-device answer</li>
                <li><code>Loadhold --json</code> — full snapshot</li>
              </ul>
            </div>
          </div>

          <Reveal>
            <div className="callout" style={{ marginTop: 26 }}>
              <strong>Free, not a trial.</strong> There is no time limit, no
              license key and no paid tier. Loadhold is GPLv3; the signed build
              is a convenience. If you change it and share it, share the source
              too.
            </div>
          </Reveal>
          <p className="fine" style={{ marginTop: 14 }}>
            The only ask:{" "}
            <a href={STAR_URL} target="_blank" rel="noreferrer">
              star the repository
            </a>
            . Features go in as{" "}
            <a href={NEW_PR_URL} target="_blank" rel="noreferrer">
              pull requests
            </a>
            .
          </p>
        </div>
      </section>

      <section className="page-section">
        <div className="shell prose">
          <h2>If it catches something — or misses something</h2>
          <p>
            Run an agent. Watch the tree. Pause a session. Tell us what the score
            got wrong, what the detector missed, or what made you close the app.
            Real machines are how the thresholds get real.
          </p>
        </div>
        <div className="shell hero-actions" style={{ marginTop: 24 }}>
          <a
            className="btn"
            href={`mailto:${CONTACT}?subject=Loadhold%20feedback`}
          >
            Send feedback <span className="arrow">→</span>
          </a>
          <Link className="btn ghost" href="/pricing">
            Read the license
          </Link>
        </div>
      </section>
    </main>
  );
}
