import type { Metadata } from "next";
import Link from "next/link";
import Reveal from "@/components/Reveal";

export const metadata: Metadata = {
  title: "Benchmark",
  description:
    "Loadhold's measured footprint and how to reproduce it. One sampling loop, an off-main-actor reader and a 2-second cadence. No invented numbers.",
  alternates: { canonical: "/benchmark" },
};

const rows = [
  ["Idle CPU", "0.0%", "< 0.3%", "Mach host statistics, 2 s cadence, window open"],
  ["Resident memory", "~136 MB", "< 80 MB", "Full window, six pages rendered, 2 s cadence"],
  ["Sampling cadence", "2 s", "—", "One SystemSampler actor; UI receives immutable snapshots"],
  ["History in memory", "30,000 points", "—", "Ring buffer, about 16 hours at 2 s"],
  ["Token scan", "one pass / 45 s", "—", "Claude/Codex JSONL + OpenCode SQLite, off the UI path"],
];

export default function BenchmarkPage() {
  return (
    <main id="main">
      <section className="page-hero">
        <div className="shell">
          <span className="eyebrow">Benchmark</span>
          <h1 className="display">Measure the instrument.</h1>
          <p className="lede">
            A monitor that costs what it measures is not a monitor. These are
            Loadhold&apos;s own numbers, measured on the same Mac it runs on, with
            the commands used to reproduce them.
          </p>
        </div>
      </section>

      <section className="page-section">
        <div className="shell">
          <p className="fine mono" style={{ marginBottom: 14 }}>
            Measured 29 November 2026 · Apple silicon · macOS 26 · 2 s sampling
          </p>
          <div className="info-grid">
            {rows.map(([label, measured, target, note]) => (
              <div className="info" key={label}>
                <h3>{label}</h3>
                <p
                  className="display"
                  style={{ fontSize: 30, margin: "6px 0 4px" }}
                >
                  {measured}
                </p>
                <p className="fine" style={{ marginBottom: 6 }}>
                  {target === "—" ? note : `Target ${target} · ${note}`}
                </p>
              </div>
            ))}
          </div>
        </div>
      </section>

      <section className="page-section">
        <div className="shell prose">
          <h2>How it is measured</h2>
          <p>
            The app samples itself with the same readers it uses for every other
            process: <code>libproc</code> for CPU and memory, Mach host statistics
            for the machine. The footer and the Overview card show the live
            footprint, so the number is on screen while you use it — not a chart
            in a slide.
          </p>
          <p>
            The token ledger is the only heavy job, and it runs off the UI path:
            the Rust helper streams large Claude/Codex JSONL logs, the Swift
            fallback parses them when the helper is absent, and OpenCode&apos;s local
            SQLite database is read read-only. Results are cached for 45 seconds.
          </p>

          <h2>Reproduce it</h2>
          <pre className="checksum" style={{ whiteSpace: "pre-wrap" }}>
{`# One pass over every reader, with pass/fail
Loadhold.app/Contents/MacOS/Loadhold --selftest

# The same snapshot as JSON (includes the app's own footprint)
Loadhold.app/Contents/MacOS/Loadhold --json

# The self card in the app footer shows live CPU and RSS`}
          </pre>

          <h2>What this page does not claim</h2>
          <p>
            It does not claim a comparison against Vitals, iStat Menus, Stats or
            Activity Monitor. Those tools measure different things at different
            cadences, and a fair head-to-head needs a shared harness. When there
            is one, it will be published here with the raw output.
          </p>
          <p>
            It also does not hide a miss: the current resident memory is about
            136 MB with the full window, above the 80 MB target. That target is
            the next optimisation, not a shipped result.
          </p>
        </div>
      </section>

      <section className="page-section">
        <div className="shell hero-actions">
          <Link className="btn" href="/download">
            Download free <span className="arrow">→</span>
          </Link>
          <Link className="btn ghost" href="/source">
            Read the source
          </Link>
        </div>
      </section>
    </main>
  );
}
