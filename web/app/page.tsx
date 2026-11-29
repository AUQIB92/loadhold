import type { Metadata } from "next";
import Image from "next/image";
import Link from "next/link";
import LoadRig from "@/components/LoadRig";
import PricingLadder from "@/components/PricingLadder";
import Reveal from "@/components/Reveal";
import SessionTape from "@/components/SessionTape";
import Simulator from "@/components/Simulator";
import GuardConsole from "@/components/GuardConsole";
import GuardrailGrid from "@/components/GuardrailGrid";
import { FREE_LEFT, FREE_OPEN } from "@/lib/launch";

export const metadata: Metadata = {
  alternates: { canonical: "/" },
};



const faqs = [
  {
    q: "Is Loadhold a Vitals clone?",
    a: "No. It began as a study of Vitals 1.13.13 and its public site; the interaction model was useful. Loadhold is an independent SwiftUI implementation with a different job: a local agent watchdog, project cost ledger, safe-stop previews and an on-device assistant. It is not affiliated with Vitals or Fore Studio.",
  },
  {
    q: "What does Loadhold cost?",
    a: "It is free for the first 100 users. Email business@arwaalabs.com and we will send the app to that address. No price is published during this launch; copies already sent stay free. There is no subscription, no account and no license server.",
  },
  {
    q: "Is Loadhold open source?",
    a: "Yes. Loadhold is free software under GNU GPLv3. The SwiftUI app, the telemetry readers and the Rust token accelerator are open; you can read, build and share it. The first 100 signed builds are a convenience, not a license gate.",
  },
  {
    q: "Does it send anything to a server?",
    a: "No. The app has no analytics, account, cloud sync or update client in this build. The only files read are the CLIs' own local JSONL logs for token totals. Ask Loadhold uses Apple's on-device model. This site has no analytics or cookies.",
  },
  {
    q: "Why macOS 26+?",
    a: "Ask Loadhold uses Apple's on-device Foundation Models. The telemetry readers work on earlier systems; a macOS 15 build without the assistant is planned, but not in this build.",
  },
  {
    q: "Is the build signed?",
    a: "It is ad-hoc signed, not notarized. A clean Mac needs right-click → Open the first time. Developer ID notarization and Sparkle updates are the next buyer-readiness step.",
  },
  {
    q: "Does it work with Cursor, Codex and OpenCode?",
    a: "Loadhold detects CLI agent processes by name and maps their process trees. Token totals come from local Claude Code and Codex JSONL logs and OpenCode's local SQLite token rows; nothing is uploaded and no OAuth token is read. Cursor and Gemini are detected as sessions but their token logs are not parsed yet.",
  },
  {
    q: "Can it control fans, per-app volume or sleep?",
    a: "Not yet. Fan writes and per-app audio need a privileged helper or an audio tap. Loadhold reads fans and sensors and says when a value is unavailable instead of inventing one. Sleep and thermal guards are on the roadmap.",
  },
  {
    q: "Who is ArwaaLabs?",
    a: "ArwaaLabs is an independent software studio. It builds small, local-first tools for people who run AI on their own machines. Loadhold is its Mac product. Loadhold is not affiliated with Apple, Anthropic, OpenAI, Vitals or Fore Studio.",
  },
];

export default function Home() {
  return (
    <>
      <main id="main">
        <section className="hero">
          <div className="shell hero-grid">
            <div>
              <span className="eyebrow">{FREE_OPEN ? "Loadhold 1.0 · free for the first 100" : "Loadhold 1.0 · open source GPLv3"}</span>
              <h1 className="display">
                Your agent ate <em>30 GB.</em>
                <br />
                Loadhold caught it.
              </h1>
              <p className="hero-kicker">
                Then it held it. Cache, swap, quota and orphan guards. Reversible pause.
              </p>
              <p className="lede">
                A local guard for people who run Claude Code, Codex, Cursor and
                OpenCode. Loadhold counts down the prompt cache, parks idle
                sessions before swap, reaps detached helper trees, and prices
                project usage for invoice-ready chargeback.
              </p>
              <div className="hero-actions">
                <Link className="btn" href={FREE_OPEN ? "/download" : "/source"}>
                  {FREE_OPEN ? "Request a free copy" : "Build from source"} <span className="arrow">→</span>
                </Link>
                <Link className="btn ghost" href="#guardrails">
                  See the guardrails
                </Link>
              </div>
              <div className="hero-meta">
                <span>macOS 26+</span>
                <span>Apple silicon</span>
                <span>3.3 MB</span>
                <span>No account</span>
              </div>
            </div>

            <GuardConsole />
          </div>
        </section>

        <div className="strip">
          <div className="shell strip-row">
            <span>Sees your agents</span>
            <div className="strip-agents">
              <b>Claude Code</b>
              <b>Codex</b>
              <b>Cursor</b>
              <b>OpenCode</b>
              <b>Docker</b>
              <b>Dev servers</b>
            </div>
            <span className="right">Local only · no account · no analytics</span>
          </div>
        </div>

        <section className="section" id="failure">
          <Reveal className="shell section-head">
            <div>
              <span className="eyebrow">01 / The failure mode</span>
              <h2 className="display">
                Agents don't just use your Mac. Sometimes they eat it.
              </h2>
            </div>
            <p className="lede">
              Activity Monitor shows a process. It does not show the session that
              spawned it, the gigabytes it is accumulating, or the reason your
              fans are at maximum. Loadhold does.
            </p>
          </Reveal>

          <div className="shell failure-grid">
            <Reveal>
              <SessionTape />
            </Reveal>
            <Reveal>
              <div className="stat-list">
                <div className="stat">
                  <b>30–35 GB</b>
                  <span>
                    Memory reported by long-running Claude Code sessions on 16–24
                    GB Macs.
                  </span>
                  <a
                    href="https://github.com/anthropics/claude-code/issues/95773"
                    target="_blank"
                    rel="noreferrer"
                  >
                    GitHub issue #95773
                  </a>
                </div>
                <div className="stat">
                  <b>300–400%</b>
                  <span>
                    CPU during a GC-thrash loop, with the TUI dead and SIGTERM
                    ignored.
                  </span>
                  <a
                    href="https://github.com/anthropics/claude-code/issues/96378"
                    target="_blank"
                    rel="noreferrer"
                  >
                    GitHub issue #96378
                  </a>
                </div>
                <div className="stat">
                  <b>$150–250</b>
                  <span>
                    Average Claude Code spend per developer per month, with a long
                    tail above $1,000.
                  </span>
                  <a
                    href="https://www.finout.io/blog/ai-coding-tool-spend-per-developer"
                    target="_blank"
                    rel="noreferrer"
                  >
                    Anthropic / Finout, 2026
                  </a>
                </div>
              </div>
            </Reveal>
          </div>
        </section>

        <section className="section guardrails-section" id="guardrails">
          <Reveal className="shell section-head">
            <div>
              <span className="eyebrow">02 / Guardrails</span>
              <h2 className="display">
                Six jobs a monitor never did.
              </h2>
            </div>
            <p className="lede">
              Loadhold is not another graph. It is the guardrail between a busy
              agent and a cold cache, a swapping Mac, a forgotten helper tree,
              a quota wall and a client invoice.
            </p>
          </Reveal>
          <Reveal>
            <GuardrailGrid />
          </Reveal>
          <Reveal className="shell supporting-line">
            <span className="eyebrow">Also inside</span>
            <div className="supporting-tags">
              <span>Session receipt</span>
              <span>Replay</span>
              <span>Ask Loadhold</span>
              <span>Eight themes</span>
              <span>Menu-bar score</span>
              <span>Project ledger</span>
            </div>
          </Reveal>
        </section>

        <section className="section" id="guard">
          <Reveal className="shell section-head">
            <div>
              <span className="eyebrow">03 / The guard</span>
              <h2 className="display">
                Watch a session go wrong. Then watch it stop.
              </h2>
            </div>
            <p className="lede">
              A session is the agent and every child it started: node, language
              servers, test runners, browsers. Loadhold scores the whole tree and
              gives you a reversible pause before a force quit.
            </p>
          </Reveal>
          <div className="shell guard-grid">
            <Reveal>
              <Simulator />
              <p className="tape-caption">
                Simulation. The real detector uses the process tree, CPU trend,
                memory slope, swap, child count and your budgets.
              </p>
            </Reveal>
            <Reveal>
              <div className="steps">
                <div className="step">
                  <span className="step-num">01</span>
                  <div>
                    <h3>Observe the tree</h3>
                    <p>
                      Helpers fold into the app that launched them, and an agent's
                      children fold into the session. One row, one figure, one
                      budget.
                    </p>
                  </div>
                </div>
                <div className="step">
                  <span className="step-num">02</span>
                  <div>
                    <h3>Explain the evidence</h3>
                    <p>
                      Every point the score loses has a cause, a number and a
                      timestamp. No mystery health ring, no invented metric.
                    </p>
                  </div>
                </div>
                <div className="step">
                  <span className="step-num">03</span>
                  <div>
                    <h3>Act safely</h3>
                    <p>
                      Pause holds a process with SIGSTOP. Stop sends SIGTERM.
                      Force sends SIGKILL. Each one shows the tree first, and
                      quitting Loadhold resumes anything it paused.
                    </p>
                  </div>
                </div>
              </div>
            </Reveal>
          </div>
        </section>

        <section className="section" id="ledger">
          <Reveal className="shell section-head">
            <div>
              <span className="eyebrow">04 / The money view</span>
              <h2 className="display">Your project is not a process.</h2>
            </div>
            <p className="lede">
              The storefront is eight processes, a node server, an agent session
              and a port. Loadhold adds it up, prices the energy, notices two hours
              of idle, and lets you stop the whole thing after showing what dies.
            </p>
          </Reveal>
          <div className="shell ledger-grid">
            <Reveal>
              <div className="ledger-wrap">
                <table className="ledger">
                  <thead>
                    <tr>
                      <th>Project</th>
                      <th>Memory</th>
                      <th>Energy</th>
                      <th>Est. cost</th>
                      <th>Idle</th>
                      <th />
                    </tr>
                  </thead>
                  <tbody>
                    <tr>
                      <td className="project">storefront</td>
                      <td className="num">12.4 GB</td>
                      <td className="num">0.08 kWh</td>
                      <td className="num">$0.03</td>
                      <td className="num">2h 14m</td>
                      <td>
                        <span className="stop">Stop</span>
                      </td>
                    </tr>
                    <tr>
                      <td className="project">api</td>
                      <td className="num">0.9 GB</td>
                      <td className="num">0.01 kWh</td>
                      <td className="num">$0.00</td>
                      <td className="num">18m</td>
                      <td />
                    </tr>
                    <tr>
                      <td className="project">docs</td>
                      <td className="num">0.4 GB</td>
                      <td className="num">0.00 kWh</td>
                      <td className="num">$0.00</td>
                      <td className="num">1h 02m</td>
                      <td>
                        <span className="stop">Stop</span>
                      </td>
                    </tr>
                  </tbody>
                </table>
                <div className="ledger-foot">
                  <span>Demo data · energy is an estimate</span>
                  <span>per-process nanojoules → kWh</span>
                </div>
              </div>
            </Reveal>
            <Reveal>
              <div className="media-plate">
                <Image
                  src="/img/ledger.webp"
                  width={1600}
                  height={1050}
                  alt="Loadhold's developer ledger grouping processes, ports, memory and agents by project"
                  sizes="(max-width: 940px) 100vw, 540px"
                  loading="eager"
                />
              </div>
            </Reveal>
          </div>
        </section>

        <section className="section dark rig-section" id="instrument">
          <div className="shell rig-grid">
            <Reveal>
              <span className="eyebrow">05 / The instrument</span>
              <h2 className="display">A score should be a load gauge.</h2>
              <p className="lede">
                Your Mac is carrying an agent session, its helpers, a dev server
                and a browser. Loadhold puts the whole load on one spring, reads the
                deflection, and tells you which plate pushed it into the red.
              </p>
              <ul className="rig-list">
                <li>
                  <span>
                    <b>Observe the whole tree.</b> Five weights, one load — not
                    five unrelated rows.
                  </span>
                </li>
                <li>
                  <span>
                    <b>Price the load.</b> Memory, CPU, energy and idle time become
                    one number you can act on.
                  </span>
                </li>
                <li>
                  <span>
                    <b>Act before the red line.</b> Pause is reversible; stop shows
                    the tree first.
                  </span>
                </li>
              </ul>
            </Reveal>
            <Reveal className="rig-paper">
              <LoadRig />
            </Reveal>
          </div>
        </section>

        <section className="section" id="receipt">
          <div className="shell receipt-grid">
            <Reveal>
              <span className="eyebrow">06 / The receipt</span>
              <h2 className="display">The incident becomes a receipt.</h2>
              <p className="lede">
                Every held or current session can leave a local PNG: the session,
                memory held, the tree, the ports, the cost and the action.
                Copy it to Slack, paste it into a bug report, or post it.
              </p>
              <ul className="receipt-list">
                <li><strong>Held vs freed.</strong> The receipt tells the truth about SIGSTOP and SIGTERM.</li>
                <li><strong>No account.</strong> The app writes the PNG; nothing is uploaded.</li>
                <li><strong>One tap.</strong> Copied to the clipboard and saved to Downloads.</li>
              </ul>
              <div className="hero-actions" style={{ marginTop: 24 }}>
                <Link className="btn" href="/club">
                  Enter the 30 GB Club <span className="arrow">→</span>
                </Link>
                <Link className="btn ghost" href="/download">
                  Request a free copy
                </Link>
              </div>
            </Reveal>
            <Reveal>
              <div className="receipt-plate">
                <Image
                  src="/img/receipt.webp"
                  width={1080}
                  height={1350}
                  alt="Loadhold session receipt: Claude · storefront · 12.4 GB held · risk 72/100 · 3 processes · port 3000"
                  sizes="(max-width: 980px) 100vw, 540px"
                  loading="eager"
                />
              </div>
            </Reveal>
          </div>
        </section>

        <section className="section" id="keyboard">
          <Reveal className="shell section-head">
            <div>
              <span className="eyebrow">07 / Keyboard first</span>
              <h2 className="display">
                Ask, jump, inspect — without leaving the keys.
              </h2>
            </div>
            <p className="lede">
              Loadhold is built to be driven from the keyboard. The assistant, the
              command palette and the full shortcut sheet are one keystroke apart.
            </p>
          </Reveal>
          <div className="shell keyboard-grid">
            <Reveal>
              <div className="keycaps">
                {[
                  ["⌘", "J", "Ask Loadhold"],
                  ["⌘", "K", "Command palette"],
                  ["⌘", "R", "Sample now"],
                  ["⌘", "1–9", "Jump to a tab"],
                  ["⇧", "⌘", "J", "Jump to Agents"],
                  ["⌃", "⌥", "⌘", "H", "Hold / resume"],
                  ["⇧", "⌘", "R", "Share receipt"],
                  ["⌘", "/", "Shortcut sheet"],
                ].map((keys) => {
                  const label = keys[keys.length - 1];
                  const caps = keys.slice(0, -1);
                  return (
                    <div className="keycap-row" key={label}>
                      <span className="keycap">{caps.join(" ")}</span>
                      <span>{label}</span>
                    </div>
                  );
                })}
              </div>
              <p className="fine" style={{ marginTop: 16 }}>
                The shortcut sheet is in the build. Open it with ⌘/. No hidden
                modifiers: the sheet is the whole list.
              </p>
            </Reveal>
            <Reveal>
              <div className="shortcut-plate">
                <Image
                  src="/img/shortcuts.webp"
                  width={1400}
                  height={1380}
                  alt="Loadhold's keyboard shortcut sheet, showing ⌘J for Ask Loadhold, ⌘K for the command palette, tab shortcuts and the close keys"
                  sizes="(max-width: 980px) 100vw, 600px"
                  loading="eager"
                />
              </div>
            </Reveal>
          </div>
        </section>

        <section className="pricing-section" id="pricing">
          <Reveal className="shell pricing-head">
            <div>
              <span className="eyebrow">08 / Free launch</span>
              <h2 className="display">{FREE_OPEN ? "Free for the first 100." : "No free copies left."}</h2>
            </div>
            <p className="lede">
              {FREE_OPEN
                ? `Every feature, no payment, no key. ${FREE_LEFT} signed builds left. Email business@arwaalabs.com and we send the DMG to that address.`
                : "The first 100 signed builds are gone. The GPLv3 source is still free; build it yourself or join the waitlist for the next signed build."}
            </p>
          </Reveal>
          <div className="shell">
            <Reveal className="pricing-promise">
              <span><b>{FREE_OPEN ? FREE_LEFT : 0}</b> signed builds left</span>
              <span><b>GPLv3</b> free software</span>
              <span><b>Email</b> to request</span>
              <span><b>0</b> subscriptions</span>
            </Reveal>
            <Reveal>
              <PricingLadder />
              <p className="fine" style={{ marginTop: 14 }}>
                <Link href="/pricing#license">Read the offer in plain words →</Link>
              </p>
            </Reveal>
          </div>
        </section>

        <section className="section" id="compare">
          <Reveal className="shell section-head">
            <div>
              <span className="eyebrow">09 / Compared</span>
              <h2 className="display">
                The monitor you have vs. the guard you need.
              </h2>
            </div>
            <p className="lede">
              Loadhold is not trying to beat iStat on sensors or Stats on free. It
              answers a different question: why is this Mac struggling, what
              changed, and what is safe to stop?
            </p>
          </Reveal>
          <div className="shell">
            <Reveal>
              <div className="ledger-wrap">
                <table className="ledger compare-table">
                  <thead>
                    <tr>
                      <th />
                      <th>Activity Monitor</th>
                      <th>Vitals</th>
                      <th className="loadhold-col">Loadhold</th>
                    </tr>
                  </thead>
                  <tbody>
                    <tr>
                      <td className="project">Answers “why”</td>
                      <td>You read the columns</td>
                      <td>Alerts + Quit</td>
                      <td className="loadhold-col">Score + evidence + action</td>
                    </tr>
                    <tr>
                      <td className="project">Agent guard</td>
                      <td>No</td>
                      <td>Sessions + AI limits</td>
                      <td className="loadhold-col">Watchdog, budgets, safe pause</td>
                    </tr>
                    <tr>
                      <td className="project">Token spend</td>
                      <td>No</td>
                      <td>AI plan limits</td>
                      <td className="loadhold-col">Per-session $, burn rate, budget pause</td>
                    </tr>
                    <tr>
                      <td className="project">Reversible hold</td>
                      <td>No</td>
                      <td>No</td>
                      <td className="loadhold-col">SIGSTOP the tree, resume with SIGCONT</td>
                    </tr>
                    <tr>
                      <td className="project">Session receipt</td>
                      <td>No</td>
                      <td>No</td>
                      <td className="loadhold-col">Local PNG + JSON, no account</td>
                    </tr>
                    <tr>
                      <td className="project">Project cost</td>
                      <td>No</td>
                      <td>Ports + memory</td>
                      <td className="loadhold-col">Energy, cost, idle, chargeback</td>
                    </tr>
                    <tr>
                      <td className="project">Replay</td>
                      <td>Live only</td>
                      <td>History graphs</td>
                      <td className="loadhold-col">Event-level timeline</td>
                    </tr>
                    <tr>
                      <td className="project">Assistant</td>
                      <td>No</td>
                      <td>MCP / external</td>
                      <td className="loadhold-col">On-device</td>
                    </tr>
                    <tr>
                      <td className="project">Price</td>
                      <td>Included</td>
                      <td>$29–49 once</td>
                      <td className="loadhold-col">Free for the first 100</td>
                    </tr>
                  </tbody>
                </table>
              </div>
            </Reveal>
            <p className="fine" style={{ marginTop: 12 }}>
              Public feature checks, November 2026.{" "}
              <Link href="/vs">All comparisons →</Link> ·{" "}
              <Link href="/vs/vitals">Vitals</Link> ·{" "}
              <Link href="/vs/istat-menus">iStat Menus</Link> ·{" "}
              <Link href="/vs/stats">Stats</Link> ·{" "}
              <Link href="/vs/activity-monitor">Activity Monitor</Link> ·{" "}
              <Link href="/vs/macstats-lume">MacStats &amp; Lume</Link>.
            </p>
          </div>
        </section>

        <section className="section about-band" id="about">
          <div className="shell about-grid">
            <Reveal>
              <span className="eyebrow">10 / From ArwaaLabs</span>
              <h2 className="display">
                A small studio for local-first tools.
              </h2>
            </Reveal>
            <Reveal className="about-copy">
              <p>
                ArwaaLabs is an independent software studio. We build small,
                local-first tools for people who run AI on their own machines:
                tools that respect the machine, the data and the person using it.
              </p>
              <p>
                Loadhold is our Mac performance guard. It is not a growth product,
                a subscription or a dashboard. It is one careful instrument for
                the moment an agent starts eating the laptop.
              </p>
              <div className="about-wordmark">
                Arwaa<span>Labs</span>
              </div>
              <div className="about-links">
                <Link href="/about">About the studio</Link>
                <a href="mailto:business@arwaalabs.com">business@arwaalabs.com</a>
                <a
                  href="https://arwaalabs.com"
                  target="_blank"
                  rel="noreferrer"
                >
                  arwaalabs.com
                </a>
              </div>
            </Reveal>
          </div>
        </section>

        <section className="section" id="faq">
          <Reveal className="shell section-head">
            <div>
              <span className="eyebrow">11 / Questions</span>
              <h2 className="display">The honest answers.</h2>
            </div>
            <p className="lede">
              The offer, privacy and the limits. If something is missing, ask us directly.
            </p>
          </Reveal>
          <Reveal className="shell faq-list">
            {faqs.map((faq) => (
              <details className="faq-item" key={faq.q}>
                <summary>{faq.q}</summary>
                <p>{faq.a}</p>
              </details>
            ))}
          </Reveal>
        </section>

        <section className="final">
          <div className="shell">
            <Image
              className="icon"
              src="/img/icon.png"
              width={62}
              height={62}
              alt=""
            />
            <h2 className="display">Know what your Mac is carrying.</h2>
            <p>
              Request a free copy, run an agent, and watch Loadhold catch the
              cache expiry, the swap climb and the bill before they become a bad
              afternoon.
            </p>
            <div className="hero-actions">
              <Link className="btn" href={FREE_OPEN ? "/download" : "/source"}>
                {FREE_OPEN ? "Request a free copy" : "Build from source"} <span className="arrow">→</span>
              </Link>
              <Link className="btn ghost" href="/pricing">
                Read the offer
              </Link>
            </div>
            <p className="fine">
              {FREE_OPEN ? "Free signed builds for the first 100" : "GPLv3 source · free forever"} · macOS 26+ · Apple silicon · From ArwaaLabs
            </p>
          </div>
        </section>
      </main>
    </>
  );
}
