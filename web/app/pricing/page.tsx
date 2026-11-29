import type { Metadata } from "next";
import Link from "next/link";
import PricingLadder from "@/components/PricingLadder";
import Reveal from "@/components/Reveal";
import { DMG, DOWNLOAD_LABEL, ISSUES_URL, NEW_PR_URL, STAR_URL, VERSION } from "@/lib/site";

export const metadata: Metadata = {
  title: "Free — no price, no subscription",
  description:
    "Loadhold is completely free and open source under GPLv3. Download the macOS app, read the source, or build it yourself. No account, no subscription, no license server.",
  alternates: { canonical: "/pricing" },
};

const included = [
  "Prompt-cache TTL countdown and prefix-invalidation alerts",
  "Idle and swap-pressure parking with one-click resume",
  "Orphans & Zombies reaper with safe-stop preview",
  "5-hour / weekly quota pacer and Time to Wall",
  "Project ledger with CSV/PDF chargeback",
  "Agent Watchdog, safe stop, replay, Ask Loadhold",
  "Every 1.x update · no account · no license server",
];

export default function PricingPage() {
  return (
    <main id="main">
      <section className="page-hero">
        <div className="shell">
          <span className="eyebrow">Free</span>
          <h1 className="display">Free for everyone.</h1>
          <p className="lede">
            No price, no trial, no 100-copy limit. Loadhold is completely free
            and open source under GPLv3. Download the signed DMG or build it
            yourself.
          </p>
          <div className="hero-actions" style={{ marginTop: 26 }}>
            <a className="btn" href={DMG} download>
              {DOWNLOAD_LABEL} <span className="arrow">→</span>
            </a>
            <Link className="btn ghost" href="/source">
              Build from source
            </Link>
          </div>
        </div>
      </section>

      <section className="page-section">
        <div className="shell">
          <Reveal className="pricing-promise">
            <span><b>Free</b> every feature</span>
            <span><b>GPLv3</b> source</span>
            <span><b>0</b> subscriptions</span>
            <span><b>No</b> account</span>
          </Reveal>
          <Reveal>
            <PricingLadder />
          </Reveal>
          <p className="fine" style={{ marginTop: 18 }}>
            Loadhold {VERSION} is ad-hoc signed, not notarized. macOS 26+ on
            Apple silicon. The app has no account and no license server.
          </p>
        </div>
      </section>

      <section className="page-section" id="license">
        <div className="shell">
          <span className="eyebrow">The license</span>
          <h2 className="display" style={{ margin: "16px 0 24px", maxWidth: "18ch" }}>
            In plain words.
          </h2>
          <div className="info-grid">
            <div className="info">
              <h3>What you get</h3>
              <ul>
                {included.map((item) => (
                  <li key={item}>{item}</li>
                ))}
              </ul>
            </div>
            <div className="info">
              <h3>What it is not</h3>
              <ul>
                <li>Not a trial. No time limit.</li>
                <li>Not a subscription. Nothing renews.</li>
                <li>Not an account. No login, no cloud sync.</li>
                <li>Not analytics. The app and this site do not report home.</li>
                <li>Not a license server. There is no key to enter.</li>
              </ul>
            </div>
          </div>

          <div className="prose" style={{ marginTop: 40 }}>
            <h2>Why free?</h2>
            <p>
              Loadhold is a small, local-first tool. The code is GPLv3, the
              signed DMG is free, and there is no paid tier to unlock. If it is
              useful, use it; if you change it, share the change under the same
              license.
            </p>
            <h2>The only ask</h2>
            <p>
              Star the repository on{" "}
              <a href={STAR_URL} target="_blank" rel="noreferrer">
                GitHub
              </a>
              . That is the whole support model. Feature requests go in as{" "}
              <a href={NEW_PR_URL} target="_blank" rel="noreferrer">
                pull requests
              </a>
              ; bugs go in{" "}
              <a href={ISSUES_URL} target="_blank" rel="noreferrer">
                issues
              </a>
              .
            </p>
            <h2>Source</h2>
            <p>
              Read the SwiftUI app, the telemetry readers and the Rust token
              accelerator at{" "}
              <a href="https://github.com/AUQIB92/loadhold">
                github.com/AUQIB92/loadhold
              </a>
              . The signed build is a convenience, not a gate.
            </p>
          </div>

          <div className="hero-actions" style={{ marginTop: 30 }}>
            <a className="btn" href={DMG} download>
              {DOWNLOAD_LABEL} <span className="arrow">→</span>
            </a>
            <a className="btn ghost" href={STAR_URL} target="_blank" rel="noreferrer">
              ★ Star on GitHub
            </a>
          </div>
        </div>
      </section>

      <section className="page-section">
        <div className="shell">
          <span className="eyebrow">Still deciding?</span>
          <div className="prose">
            <h2>Try it first.</h2>
            <p>
              Download it, run an agent, watch the cache countdown, park an idle
              session, and export a project. If it catches something useful, tell
              us. If it misses, tell us that too.
            </p>
          </div>
          <div className="hero-actions" style={{ marginTop: 24 }}>
            <a className="btn" href={DMG} download>
              {DOWNLOAD_LABEL} <span className="arrow">→</span>
            </a>
            <Link className="btn ghost" href="/#faq">
              Read the FAQ
            </Link>
          </div>
        </div>
      </section>
    </main>
  );
}
