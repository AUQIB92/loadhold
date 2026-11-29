import type { Metadata } from "next";
import Link from "next/link";
import Reveal from "@/components/Reveal";
import { CONTACT, REQUEST_LABEL, requestMailto } from "@/lib/site";
import { FREE_LEFT, FREE_OPEN } from "@/lib/launch";

export const metadata: Metadata = {
  title: "Request Loadhold — free for the first 100",
  description:
    "Loadhold is free for the first 100 users. Email business@arwaalabs.com and we will send the macOS app to that address. macOS 26+ on Apple silicon.",
  alternates: { canonical: "/download" },
};

export default function DownloadPage() {
  return (
    <main id="main">
      <section className="page-hero">
        <div className="shell">
          <span className="eyebrow">{FREE_OPEN ? "Loadhold 1.0 / first 100" : "Loadhold 1.0 / signed builds closed"}</span>
          <h1 className="display">{FREE_OPEN ? "Request a free copy." : "No free copies left."}</h1>
          <p className="lede">
            {FREE_OPEN
              ? `Loadhold is free for the first 100 signed builds. ${FREE_LEFT} left. Email ${CONTACT} and we will send the DMG to that same address.`
              : `The first 100 signed builds are gone. Loadhold is still free software under GPLv3 — build it from source, or join the waitlist for the next signed build.`}
          </p>
          <div className="hero-actions" style={{ marginTop: 26 }}>
            {FREE_OPEN ? (
              <a className="btn" href={requestMailto()}>
                {REQUEST_LABEL} <span className="arrow">→</span>
              </a>
            ) : (
              <Link className="btn" href="/source">
                Build from source <span className="arrow">→</span>
              </Link>
            )}
            <Link className="btn ghost" href="/pricing">
              Read the offer
            </Link>
          </div>
          <p className="fine" style={{ marginTop: 14 }}>
            {FREE_OPEN
              ? `We count the first 100 signed builds by hand from the inbox. Replies come from ${CONTACT}.`
              : `The source is GPLv3; the signed-build queue is the only thing that closed.`}
          </p>
        </div>
      </section>

      <section className="page-section">
        <div className="shell">
          <div className="info-grid">
            <div className="info">
              <h3>What to include</h3>
              <ul>
                <li>Your Mac model</li>
                <li>Your macOS version</li>
                <li>Which agents you run (Claude Code, Codex, Cursor, OpenCode)</li>
                <li>Anything that makes your setup unusual</li>
              </ul>
            </div>
            <div className="info">
              <h3>What happens next</h3>
              <ul>
                <li>We reply from {CONTACT}</li>
                <li>The DMG is sent to the email you wrote from</li>
                <li>First 100 signed builds only</li>
                <li>No form, no tracking, no marketing list</li>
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
            <div className="info">
              <h3>What you need</h3>
              <ul>
                <li>macOS 26.0 or later</li>
                <li>Apple silicon</li>
                <li>About 3.3 MB DMG</li>
                <li>No account; no key during the free launch</li>
              </ul>
            </div>
          </div>

          <Reveal>
            <div className="callout" style={{ marginTop: 26 }}>
              <strong>{FREE_OPEN ? "Why email?" : "Still free."}</strong>{" "}
              {FREE_OPEN
                ? "The first 100 signed builds are hand-delivered so we can watch real installs and fix what breaks. If the app catches something — or misses something — reply to the same thread. We read every one."
                : "The signed-build queue is closed, but the GPLv3 source is not. Build it yourself or join the waitlist for the next signed build."}
            </div>
          </Reveal>
        </div>
      </section>

      <section className="page-section">
        <div className="shell prose">
          <h2>When it arrives</h2>
          <p>
            The DMG is signed ad-hoc, not notarized yet. Right-click → Open is
            expected on the first launch. The app has no account, no analytics
            and no network client; your history, projects and agent sessions stay
            on the Mac.
          </p>
          <h2>Headless checks</h2>
          <p>
            Once installed, the app can prove its own readers from Terminal:
          </p>
          <ul>
            <li>
              <code>Loadhold --selftest</code> — real readers, pass/fail
            </li>
            <li>
              <code>Loadhold --guard</code> — agent health + project ledger
            </li>
            <li>
              <code>Loadhold --ask "…"</code> — on-device answer
            </li>
            <li>
              <code>Loadhold --json</code> — full snapshot
            </li>
          </ul>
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
            href={`mailto:${CONTACT}?subject=Loadhold%20free%20launch%20feedback`}
          >
            Send feedback <span className="arrow">→</span>
          </a>
          <Link className="btn ghost" href="/pricing">
            Read the offer
          </Link>
        </div>
      </section>
    </main>
  );
}
