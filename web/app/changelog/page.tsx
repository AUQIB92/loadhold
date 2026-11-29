import type { Metadata } from "next";
import Link from "next/link";
import Reveal from "@/components/Reveal";
import { STAR_URL } from "@/lib/site";

export const metadata: Metadata = {
  title: "Changelog",
  description:
    "Every change to Loadhold, in the open. The app is GPLv3; the site and the DMG ship from the same repository.",
  alternates: { canonical: "/changelog" },
};

type Entry = {
  version: string;
  date: string;
  title: string;
  items: string[];
};

const entries: Entry[] = [
  {
    version: "1.1 · in the repository",
    date: "November 2026",
    title: "Replay, exact quota windows and the Shield",
    items: [
      "Rolling 5-hour and weekly quota windows are now computed from the CLIs' own per-turn timestamps, stored locally for 35 days. The old sampled pacer remains as the first-run fallback.",
      "The timeline keeps a 30-day view: raw 2-second readings for short spans, hourly SQLite rollups for day, week and month. Nothing is uploaded.",
      "Token parsing is keyed by file size and modification time, so unchanged transcripts are skipped and only the file an agent is writing is read again.",
      "Gemini CLI sessions join Claude, Codex and OpenCode in the token ledger (best effort; unrecognised rows are skipped, never guessed). A seven-day spend chart shows the days the Mac actually saw.",
      "Wrap-up nudge: when local burn projects the daily budget running out within the hour, the score says so and links to the ledger.",
      "`loadhold` status commands: `--status`, `--projects`, `--exposure`, `--junk`, `--team`, plus a stdio MCP server (`--mcp`) with status, agents, projects, budget, tokens, junk, pause and resume tools.",
      "Agent scratch-folder audit: size, age and writer per folder, preview first, then move to the Trash. A folder touched in the last two hours is never eligible.",
      "Exposure score: agent config posture, readable credentials (counted, never opened), MCP inventory, unsigned binaries, exposed agent ports and a local transcript leak scan.",
      "Loadhold Shield: `run` starts a command inside a deny-by-default Seatbelt profile (writes only under the workspace and /tmp, network off by default, credential paths denied), a fail-closed Claude Code hook guard, an outside-project write report, and an Ed25519-signed security receipt.",
      "Team ledger: export per-machine JSON or CSV and merge files locally. No account, no cloud.",
    ],
  },
  {
    version: "1.0.0",
    date: "29 November 2026",
    title: "First public build",
    items: [
      "Agent Watchdog: runaway detection from the whole process tree, risk score, and Pause (SIGSTOP) → Stop (SIGTERM) → Force stop (SIGKILL) behind a dependency preview.",
      "Loadhold Score with ranked findings: every point lost has a number, a cause and a next step.",
      "Replayable timeline of ports opening, agents starting, pressure changes and spikes.",
      "Ask Loadhold: Apple Intelligence on-device answers over local telemetry, with a deterministic rules fallback.",
      "Token ledger: Claude, Codex and OpenCode sessions priced locally, burn rate, cache hit, session and daily budgets, opt-in pause at 100%.",
      "Prompt-cache TTL guard, idle/swap auto-park with resume-all, orphan-helper reaper with safe-stop previews.",
      "Project ledger with CPU, memory, energy, token cost and idle time; invoice-ready CSV/PDF chargeback.",
      "Quota pacer with local 5-hour and weekly windows against user-entered caps.",
      "Session receipt: a local PNG of the incident, copied to the clipboard and saved to Downloads.",
      "GPLv3 source, signed DMG, offline license verifier retained for a future signed-build flow.",
    ],
  },
];

export default function ChangelogPage() {
  return (
    <main id="main">
      <section className="page-hero">
        <div className="shell">
          <span className="eyebrow">Changelog</span>
          <h1 className="display">What changed.</h1>
          <p className="lede">
            Loadhold ships from one public repository. Every build is listed here
            with the date and the change. No silent updates, no telemetry.
          </p>
        </div>
      </section>

      <section className="page-section">
        <div className="shell">          {entries.map((entry) => (
            <Reveal key={entry.version}>
              <article
                className="info"
                style={{
                  padding: "26px 0",
                  borderTop: "1px solid var(--line)",
                }}
              >
                <div
                  style={{
                    display: "flex",
                    alignItems: "baseline",
                    justifyContent: "space-between",
                    gap: 16,
                    flexWrap: "wrap",
                  }}
                >
                  <h2
                    className="display"
                    style={{ fontSize: "clamp(26px, 3vw, 34px)" }}
                  >
                    {entry.title}
                  </h2>
                  <span className="fine mono">
                    {entry.version} · {entry.date}
                  </span>
                </div>
                <ul style={{ marginTop: 16, paddingLeft: 18, color: "var(--ink-2)" }}>
                  {entry.items.map((item) => (
                    <li key={item} style={{ marginBottom: 8, maxWidth: "72ch" }}>
                      {item}
                    </li>
                  ))}
                </ul>
              </article>
            </Reveal>
          ))}
        </div>
      </section>

      <section className="page-section">
        <div className="shell prose">
          <h2>How to follow along</h2>
          <p>
            The <a href={STAR_URL} target="_blank" rel="noreferrer">repository</a>{" "}
            is the source of truth: commits, pull requests and issues. This page
            marks the moments that changed the app.
          </p>
        </div>
        <div className="shell hero-actions" style={{ marginTop: 24 }}>
          <Link className="btn" href="/download">
            Download free <span className="arrow">→</span>
          </Link>
          <Link className="btn ghost" href="/source">
            Build from source
          </Link>
        </div>
      </section>
    </main>
  );
}
