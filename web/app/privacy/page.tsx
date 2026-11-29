import type { Metadata } from "next";
import Link from "next/link";
import { CONTACT } from "@/lib/site";

export const metadata: Metadata = {
  title: "Privacy — local only, no analytics",
  description:
    "What Loadhold reads, stores and never sends. No account, no analytics, no cloud. A product of ArwaaLabs.",
  alternates: { canonical: "/privacy" },
};

export default function PrivacyPage() {
  return (
    <main id="main">
      <section className="page-hero">
        <div className="shell">
          <span className="eyebrow">Privacy / from ArwaaLabs</span>
          <h1 className="display">Local is the feature.</h1>
          <p className="lede">
            Loadhold is a Mac performance app with no account, no analytics and no
            cloud dependency. This page states exactly what it reads and where it
            goes — nowhere.
          </p>
        </div>
      </section>

      <section className="page-section">
        <div className="shell prose">
          <div className="callout">
            <strong>Short version.</strong> Monitoring is local. Ask Loadhold runs
            on Apple's on-device model. The only files Loadhold reads are the
            CLIs' own local JSONL logs for token totals. This website has no
            analytics or cookies.
          </div>

          <h2>What the app reads</h2>
          <ul>
            <li>
              Mach, libproc and IOKit counters for CPU, memory, disk, network,
              GPU, battery, processes and sensors.
            </li>
            <li>
              <code>lsof</code> and process working directories to map listening
              ports to project folders.
            </li>
            <li>
              <code>~/.claude/projects</code> and <code>~/.codex/sessions</code>{" "}
              for local token totals, only today's files.
            </li>
            <li>
              CoreAudio for the default output volume; <code>system_profiler</code>{" "}
              for Bluetooth devices on demand.
            </li>
          </ul>

          <h2>What leaves the Mac</h2>
          <p>
            Nothing. There is no analytics SDK, account, cloud sync, telemetry
            endpoint or update client in this build. Ask Loadhold uses Apple's{" "}
            <code>FoundationModels</code> on-device session; the prompt is
            assembled locally and is not uploaded.
          </p>

          <h2>What is stored</h2>
          <p>
            History, events and daily project energy are JSON under{" "}
            <code>~/Library/Application Support/Loadhold/</code>. Delete that
            folder to remove them. The app does not write elsewhere.
          </p>

          <h2>The Rust helper</h2>
          <p>
            <code>loadhold-tokens</code> is a bundled, signed helper that scans the
            same local JSONL logs and prints a tiny token summary. It has no
            network code. The Swift parser is the fallback.
          </p>

          <h2>This website</h2>
          <p>
            This site is static and server-rendered by Next.js. No fonts, scripts
            or images come from third parties. No analytics, no cookies, no
            fingerprinting. No storage is used by this site. The app is sent by
            email after a request; this site does not host the DMG.
          </p>

          <h2>Future features</h2>
          <p>
            A per-app network helper and fan control would require additional
            permissions. They will be opt-in, documented, and shipped with a
            separate signed helper. They are not in this build.
          </p>

          <p className="fine">
            Last updated November 2026. Questions:{" "}
            <a className="underlined" href={`mailto:${CONTACT}`}>
              {CONTACT}
            </a>
            .
          </p>
        </div>
      </section>

      <section className="page-section">
        <div className="shell hero-actions">
          <Link className="btn" href="/download">
            Request a free copy <span className="arrow">→</span>
          </Link>
          <Link className="btn ghost" href="/about">
            About ArwaaLabs
          </Link>
        </div>
      </section>
    </main>
  );
}
