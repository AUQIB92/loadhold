import type { Metadata } from "next";
import Link from "next/link";
import { NEW_PR_URL, PR_URL, REPO_URL, STAR_URL } from "@/lib/site";

export const metadata: Metadata = {
  title: "Source — Loadhold is GPLv3 free software",
  description:
    "Loadhold is free software under GNU GPLv3. Read the SwiftUI app, the telemetry readers and the Rust token accelerator, then build it yourself.",
  alternates: { canonical: "/source" },
};

const build = `git clone ${REPO_URL}.git
cd loadhold
./build.sh
open build/Loadhold.app`;

export default function SourcePage() {
  return (
    <main id="main">
      <section className="page-hero">
        <div className="shell">
          <span className="eyebrow">Source / GPLv3</span>
          <h1 className="display">Read it before you run it.</h1>
          <p className="lede">
            Loadhold is free software under the GNU General Public License v3.
            The app, the telemetry readers and the Rust token accelerator are
            open. Build it yourself, audit it, or download the signed build.
          </p>
          <div className="hero-actions" style={{ marginTop: 26 }}>
            <a className="btn" href={STAR_URL} target="_blank" rel="noreferrer">
              ★ Star the repository
            </a>
            <a className="btn ghost" href={NEW_PR_URL} target="_blank" rel="noreferrer">
              Open a pull request
            </a>
            <Link className="btn ghost" href="/LICENSE.txt">
              Read the GPLv3
            </Link>
          </div>
        </div>
      </section>

      <section className="page-section">
        <div className="shell prose">
          <h2>Build from source</h2>
          <p>
            Requires macOS 26+ on Apple silicon and the Swift 6 command-line
            tools. Rust is optional; the Swift parser is the fallback for the
            token ledger.
          </p>
          <pre className="checksum" style={{ whiteSpace: "pre-wrap" }}>
            {build}
          </pre>
          <p>
            <code>package.sh</code> writes <code>dist/Loadhold-1.0.dmg</code> and{" "}
            <code>dist/Loadhold-1.0.zip</code>. The DMG is ad-hoc signed, not
            notarized, so a clean Mac needs right-click → Open the first time.
          </p>

          <h2>What is open</h2>
          <ul>
            <li>The SwiftUI app, health engine, event replay and agent watchdog.</li>
            <li>The telemetry readers: Mach, IOKit, libproc, SMC, ports, tokens.</li>
            <li>The Rust <code>loadhold-tokens</code> accelerator and the CLI.</li>
            <li>The website and the static archive.</li>
          </ul>

          <h2>What the license means</h2>
          <p>
            GPLv3 keeps the app free software. You can run it, study it, change
            it and share it; if you distribute a modified version, it must stay
            under the same license and include the source. There is no warranty.
          </p>

          <h2>Signed builds</h2>
          <p>
            The signed DMG is free for everyone. The source is GPLv3; a signed,
            notarized build and support may be offered later as a convenience.
            The license does not gate the code.
          </p>
        </div>
      </section>

      <section className="page-section">
        <div className="shell hero-actions">
          <Link className="btn" href="/download">
            Download free
          </Link>
          <a className="btn ghost" href={PR_URL} target="_blank" rel="noreferrer">
            Open a pull request
          </a>
        </div>
      </section>
    </main>
  );
}
