import fs from "node:fs";
import path from "node:path";
import crypto from "node:crypto";
import { fileURLToPath } from "node:url";

const SITE = "https://loadhold.netlify.app";
const REPO = "https://github.com/AUQIB92/loadhold";
const PRS = `${REPO}/pulls`;
const NEW_PR = `${REPO}/compare`;
const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
const OUT = path.join(ROOT, "site");
const VERSION = "1.0";
let RIG = "";
try { RIG = fs.readFileSync(path.join(OUT, "iso/rig-fragment.html"), "utf8"); } catch { RIG = ""; }
const NAV = [
  ["Guardrails", "/#features"],
  ["Demo", "/demo.html"],
  ["Compare", "/#compare"],
  ["Pricing", "/#pricing"],
  ["FAQ", "/#faq"]
];

const ICONS = {
  shield: '<path d="M12 3 4.5 6v5.5c0 4.4 3.1 7.5 7.5 9.5 4.4-2 7.5-5.1 7.5-9.5V6L12 3Z"/><path d="m9 12 2 2 4-4"/>',
  gauge: '<path d="M4.5 19a8.5 8.5 0 1 1 15 0"/><path d="m12 13 3.5-4"/><circle cx="12" cy="13" r="1.2"/>',
  folder: '<path d="M3 6.5A1.5 1.5 0 0 1 4.5 5H9l2 2h8.5A1.5 1.5 0 0 1 21 8.5v9A1.5 1.5 0 0 1 19.5 19h-15A1.5 1.5 0 0 1 3 17.5v-11Z"/><path d="M3 10h18"/>',
  clock: '<circle cx="12" cy="12" r="8.5"/><path d="M12 7v5l3 2"/>',
  sparkles: '<path d="m12 3 1.6 4.4L18 9l-4.4 1.6L12 15l-1.6-4.4L6 9l4.4-1.6L12 3Z"/><path d="m19 14 .8 2.2L22 17l-2.2.8L19 20l-.8-2.2L16 17l2.2-.8L19 14Z"/>',
  stop: '<rect x="5" y="4" width="14" height="16" rx="2"/><path d="M9 8h6v8H9z"/>',
  menu: '<path d="M4 7h16M4 12h16M4 17h16"/>',
  cpu: '<rect x="6" y="6" width="12" height="12" rx="2"/><path d="M9 2v2M15 2v2M9 20v2M15 20v2M2 9h2M2 15h2M20 9h2M20 15h2"/>',
  replay: '<path d="M4 5v5h5"/><path d="M5.5 15a7 7 0 1 0 .8-7.2L4 10"/><path d="M12 8v4l3 2"/>',
  battery: '<rect x="3" y="7" width="16" height="10" rx="2"/><path d="M21 10v4"/><path d="M6 10v4h6v-4z"/>',
  lock: '<rect x="5" y="10" width="14" height="10" rx="2"/><path d="M8 10V7a4 4 0 0 1 8 0v3"/>',
  arrow: '<path d="M5 12h14M13 6l6 6-6 6"/>'
};
const icon = (name, size = 16) => `<svg width="${size}" height="${size}" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">${ICONS[name] || ICONS.shield}</svg>`;

const themeScript = `<script>(function(){try{var t=localStorage.getItem("loadhold-theme");if(!t)t=matchMedia("(prefers-color-scheme: dark)").matches?"dark":"light";document.documentElement.dataset.theme=t}catch(e){}})();</script>`;

function head({ title, description, path: p, extra = "", jsonld = "" }) {
  return `<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>${title}</title>
<meta name="description" content="${description}">
<link rel="canonical" href="${SITE}${p}">
<meta name="theme-color" content="#f7f4ed">
<meta property="og:type" content="website">
<meta property="og:title" content="${title}">
<meta property="og:description" content="${description}">
<meta property="og:url" content="${SITE}${p}">
<meta property="og:image" content="${SITE}/assets/img/og.png">
<meta name="twitter:card" content="summary_large_image">
<meta name="twitter:title" content="${title}">
<meta name="twitter:description" content="${description}">
<meta name="twitter:image" content="${SITE}/assets/img/og.png">
<link rel="icon" href="/assets/img/icon.png">
<link rel="stylesheet" href="/assets/site.css">
${themeScript}
${jsonld}
${extra}
</head>`;
}

function nav(active = "") {
  const links = NAV.map(([label, href]) => `<a href="${href}"${active === label ? ' aria-current="page"' : ""}>${label}</a>`).join("");
  const mobile = NAV.map(([label, href]) => `<a href="${href}">${label}</a>`).join("") + `<a href="/download.html">Get it free</a>`;
  return `<a class="skip" href="#main">Skip to content</a>
<header class="site-nav" data-nav>
  <div class="wrap nav-inner">
    <a class="brand" href="/"><img src="/assets/img/icon.webp" alt="" width="26" height="26">Loadhold</a>
    <nav class="nav-links" aria-label="Main">${links}</nav>
    <div class="nav-right">
      <button class="theme-toggle" type="button" data-theme-toggle aria-label="Switch theme"></button>
      <a class="btn small" href="/download.html">Get it free</a>
      <button class="menu-toggle" type="button" data-menu-toggle aria-expanded="false" aria-label="Menu">${icon("menu", 18)}</button>
    </div>
  </div>
  <nav class="mobile-menu" aria-label="Mobile">${mobile}</nav>
</header>`;
}

function footer() {
  return `<footer class="site-footer">
  <div class="wrap">
    <div class="footer-grid">
      <div>
        <a class="brand" href="/"><img src="/assets/img/icon.webp" alt="" width="24" height="24">Loadhold</a>
        <p>Know what your Mac is carrying. A local-first performance guard for people who run coding agents.</p>
        <p class="fine">completely free · macOS 26+ · Apple silicon</p>
      </div>
      <div class="footer-col"><h4>Product</h4><a href="/#features">Guardrails</a><a href="/demo.html">Demo</a><a href="/#pricing">Pricing</a><a href="/download.html">Download</a></div>
      <div class="footer-col"><h4>Compare</h4><a href="/vs/vitals.html">vs Vitals</a><a href="/vs/istat-menus.html">vs iStat Menus</a><a href="/vs/stats.html">vs Stats</a><a href="/vs/activity-monitor.html">vs Activity Monitor</a><a href="/vs/macstats-lume.html">vs MacStats &amp; Lume</a></div>
      <div class="footer-col"><h4>More</h4><a href="/privacy.html">Privacy</a><a href="/source.html">Source (GPLv3)</a><a href="${REPO}">★ Star on GitHub</a><a href="${PRS}">Pull requests</a><a href="mailto:business@arwaalabs.com">Contact</a><a href="/download.html">Download</a></div>
    </div>
    <div class="footer-bottom">
      <span>© 2026 Loadhold. Independent project. Not affiliated with Vitals, Fore Studio, Apple, Anthropic or OpenAI.</span>
      <span>Made on a Mac · No analytics, no cookies, no account.</span>
    </div>
  </div>
</footer>`;
}

function layout({ title, description, path: p, body, active = "", jsonld = "", extra = "", scripts = "" }) {
  return `${head({ title, description, path: p, jsonld, extra })}<body>
${nav(active)}
<main id="main">${body}</main>
${footer()}
<script src="/assets/site.js" defer></script>
${scripts}
</body>
</html>`;
}

function windowFrame(src, srcset, alt, label = "Loadhold", eager = false) {
  return `<div class="window"><div class="window-bar"><i></i><i></i><i></i><span>${label}</span></div><img src="${src}" srcset="${srcset}" sizes="(max-width: 900px) 100vw, 560px" alt="${alt}" loading="${eager ? "eager" : "lazy"}" fetchpriority="${eager ? "high" : "auto"}" decoding="async"></div>`;
}

function simulator() {
  return `<div class="sim-wrap">
  <div class="sim" data-sim aria-label="Simulated agent watchdog demo">
    <div class="sim-head">
      <div class="sim-title"><span class="live"></span> Agent Watch <span class="faint" style="font-weight:500">· simulated</span></div>
      <span class="status normal" data-sim-status aria-live="polite">NORMAL</span>
    </div>
    <div class="sim-chart">
      <canvas aria-label="Memory growth chart"></canvas>
    </div>
    <div class="sim-metrics">
      <div class="sim-metric"><span>Session memory</span><b data-sim-mem>1.2 GB</b></div>
      <div class="sim-metric"><span>Risk</span><b><span data-sim-risk>0</span><small>/100</small></b></div>
      <div class="sim-metric"><span>Budget</span><b>8 GB</b></div>
    </div>
    <div class="sim-metrics" style="grid-template-columns:1fr;margin-top:8px">
      <div class="sim-metric"><span>Risk bar</span><div style="height:4px;border-radius:99px;background:var(--surface);overflow:hidden;margin-top:3px"><i data-sim-bar style="display:block;height:100%;width:0;background:var(--green);transition:width .2s"></i></div></div>
    </div>
    <div class="sim-foot">
      <span class="sim-note" data-sim-note aria-live="polite">Claude · storefront · within budget</span>
      <div class="sim-actions">
        <button type="button" class="primary" data-sim-toggle>Pause</button>
        <button type="button" class="danger" data-sim-stop>Stop</button>
      </div>
    </div>
    <span class="toast" data-sim-toast></span>
  </div>
</div>`;
}

/* ---------------- Home ---------------- */

const homeBody = `
<section class="hero">
  <div class="wrap hero-grid">
    <div class="hero-copy">
      <span class="eyebrow">Protect the quota. Protect the Mac.</span>
      <h1>Your agent ate <span class="accent">30 GB.</span><br>Loadhold caught it.</h1>
      <p class="lede">Loadhold is the macOS guard for people who run Claude Code, Codex, Cursor and OpenCode. It counts down the prompt cache before it goes cold, parks idle sessions before swap, reaps detached helper trees, and turns project usage into an invoice-ready chargeback.</p>
      <div class="hero-cta">
        <a class="btn" href="/download.html">${icon("arrow", 16)} Download free</a>
        <a class="btn secondary" href="/demo.html">Watch the tour</a>
      </div>
      <div class="hero-meta">
        <span>${icon("lock", 13)} 100% local</span>
        <span>${icon("cpu", 13)} macOS 26+ · Apple silicon</span>
        <span class="pill beta">completely free</span>
      </div>
    </div>
    <div class="hero-visual">
      <div class="orbit">78/100</div>
      ${windowFrame("/assets/img/agents.webp", "/assets/img/agents.webp 1600w, /assets/img/agents-800.webp 800w", "Loadhold Agent Watch with a runaway Claude session, 12.4 GB and a 72/100 risk score", "Loadhold", true)}
      <div class="float-card">
        <div class="row"><span class="badge">PAUSED</span><small>Claude · storefront</small></div>
        <div class="row"><strong>12.4 GB</strong><small>held, safe to stop</small></div>
        <div class="spark" aria-hidden="true"></div>
        <small>3 processes · port 3000 · reversible</small>
      </div>
    </div>
  </div>
</section>

<div class="trust">
  <div class="wrap trust-inner">
    <span class="trust-label">Sees your agents</span>
    <div class="trust-items"><span>Claude Code</span><span>Codex</span><span>Cursor</span><span>OpenCode</span><span>Docker</span><span>Dev servers</span></div>
    <span class="trust-label">No account · No analytics</span>
  </div>
</div>

<section class="section">
  <div class="wrap">
    <div class="section-head reveal">
      <span class="eyebrow">The new failure mode</span>
      <h2>Agents don't just use your Mac.<br>Sometimes they eat it.</h2>
      <p class="lede">Activity Monitor shows a process. It does not show the session that spawned it, the GB it is accumulating, or the reason your fans are at maximum. Loadhold does.</p>
    </div>
    <div class="stat-grid reveal">
      <div class="stat bad"><b>30–35 GB</b><span>Memory reported by long-running Claude Code sessions on 16–24 GB Macs.</span><a href="https://github.com/anthropics/claude-code/issues/95773" target="_blank" rel="noopener">GitHub issue #95773</a></div>
      <div class="stat warn"><b>300–400%</b><span>CPU during a GC-thrash loop, with the TUI dead and SIGTERM ignored.</span><a href="https://github.com/anthropics/claude-code/issues/96378" target="_blank" rel="noopener">GitHub issue #96378</a></div>
      <div class="stat"><b>$150–250</b><span>Average Claude Code spend per developer per month, with a long tail above $1,000.</span><a href="https://www.finout.io/blog/ai-coding-tool-spend-per-developer" target="_blank" rel="noopener">Anthropic / Finout, 2026</a></div>
    </div>
  </div>
</section>

<section class="section" id="demo">
  <div class="wrap sim-grid">
    <div class="section-head reveal" style="margin:0">
      <span class="eyebrow">The guard</span>
      <h2>Watch a session go wrong.<br>Then watch it stop.</h2>
      <p class="lede">A session is the agent and every child it started: node, language servers, test runners, browsers. Loadhold scores the whole tree, compares it with your budgets, and gives you a reversible pause before a force quit.</p>
      <p class="muted" style="font-size:12px">Simulation. The real detector uses the process tree, CPU trend, memory slope, swap, child count and your budgets.</p>
    </div>
    <div class="reveal">${simulator()}</div>
  </div>
</section>

<section class="section" id="features">
  <div class="wrap">
    <div class="section-head reveal">
      <span class="eyebrow">The guardrails</span>
      <h2>Six jobs a monitor never did.</h2>
      <p class="lede">Not more gauges. A guardrail between a busy agent and a cold cache, a swapping Mac, a forgotten helper tree, a quota wall and a client invoice.</p>
    </div>
    <div class="grid-3">
      <article class="feature reveal"><div class="feature-icon">${icon("clock", 17)}</div><h3>Cache before cold</h3><p>Reads Claude Code's own TTL hint, counts down the reusable prefix and warns two minutes before expiry. Run /compact instead of paying for a cold rewrite.</p><span class="tag">1m 55s to expiry</span></article>
      <article class="feature reveal"><div class="feature-icon">${icon("stop", 17)}</div><h3>Park before swap</h3><p>After 20 minutes of true quiet, Loadhold holds the whole tree with SIGSTOP. If swap crosses your threshold, the least-recently-used idle tree is parked first.</p><span class="tag">8.4 GB parked</span></article>
      <article class="feature reveal"><div class="feature-icon">${icon("shield", 17)}</div><h3>Reap the orphans</h3><p>Detached Cursor/VS Code helpers, language servers and node trees are grouped with exact RAM and CPU. Cleanup still goes through the safe-stop preview.</p><span class="tag">4.2 GB reclaimed</span></article>
      <article class="feature reveal"><div class="feature-icon">${icon("gauge", 17)}</div><h3>Pace the quota</h3><p>Use your own 5-hour and weekly token caps. Loadhold plots live burn, shows Time to Wall in the menu bar, and raises a 3x anomaly alert.</p><span class="tag">29m to wall</span></article>
      <article class="feature reveal"><div class="feature-icon">${icon("folder", 17)}</div><h3>Send the chargeback</h3><p>Export the project ledger as a local CSV or invoice-ready PDF with date range, API-equivalent token cost, active agent hours and estimated energy.</p><span class="tag">$13.36 for 2 projects</span></article>
      <article class="feature reveal"><div class="feature-icon">${icon("stop", 17)}</div><h3>Pause before stop</h3><p>Pause holds the tree. Stop sends SIGTERM. Force sends SIGKILL. Every action shows the processes, ports and gigabytes first, and resume all is one click.</p><span class="tag">SIGSTOP · reversible</span></article>
    </div>
  </div>
</section>

<section class="section">
  <div class="wrap split">
    <div class="media reveal">${windowFrame("/assets/img/agents.webp", "/assets/img/agents.webp 1600w, /assets/img/agents-800.webp 800w", "Loadhold Agent Watch with a runaway Claude session, risk score and budgets")}</div>
    <div class="reveal">
      <span class="eyebrow">How it works</span>
      <h2>Observe. Explain. Act.</h2>
      <div class="step-list">
        <div class="step"><span class="step-num">01</span><div><h3>Observe the tree</h3><p>Loadhold folds helpers into the app that launched them, and folds an agent's children into the session. One row, one figure, one budget.</p></div></div>
        <div class="step"><span class="step-num">02</span><div><h3>Explain the evidence</h3><p>Every point the score loses has a cause, a number and a timestamp. No mystery health ring, no invented metric.</p></div></div>
        <div class="step"><span class="step-num">03</span><div><h3>Act safely</h3><p>Pause holds a process with SIGSTOP. Stop sends SIGTERM. Force sends SIGKILL. Each one shows the tree first, and quitting Loadhold resumes anything it paused.</p></div></div>
      </div>
    </div>
  </div>
</section>

<section class="section alt rig-section" id="rig">
  <div class="wrap rig-grid">
    <div class="rig-copy reveal">
      <span class="eyebrow">The idea, in one machine</span>
      <h2>A score should be a load gauge.</h2>
      <p class="lede">Your Mac is carrying an agent session, its helpers, a dev server and a browser. Loadhold puts the whole load on one spring, reads the deflection, and tells you which plate pushed it into the red.</p>
      <ul class="rig-points">
        <li><strong>Observe the whole tree.</strong> Five weights, one load — not five unrelated rows.</li>
        <li><strong>Price the load.</strong> Memory, CPU, energy and idle time become one number you can act on.</li>
        <li><strong>Act before the red line.</strong> Pause is reversible; stop shows the tree first.</li>
      </ul>
      <p class="fine">Illustration, not a screenshot. The gauge is an analogy for the Loadhold score.</p>
    </div>
    <div class="rig-figure reveal iso">${RIG}</div>
  </div>
</section>

<section class="section" id="keyboard">
  <div class="wrap split keyboard-grid">
    <div class="reveal">
      <span class="eyebrow">Keyboard first</span>
      <h2>Ask, jump, inspect — without leaving the keys.</h2>
      <p class="lede">Loadhold is built to be driven from the keyboard. The assistant, the command palette and the full shortcut sheet are one keystroke apart.</p>
      <div class="kbd-grid">
        <div><kbd>⌘ J</kbd><span>Ask Loadhold</span></div>
        <div><kbd>⌘ K</kbd><span>Command palette</span></div>
        <div><kbd>⌘ R</kbd><span>Sample now</span></div>
        <div><kbd>⌘ 1–9</kbd><span>Jump to a tab</span></div>
        <div><kbd>⇧ ⌘ J</kbd><span>Jump to Agents</span></div>
        <div><kbd>⌘ /</kbd><span>Every shortcut</span></div>
      </div>
      <p class="fine">The shortcut sheet is in the build. Open it with ⌘/.</p>
    </div>
    <div class="shortcut-media reveal">
      <div class="sheet-frame">
        <img src="/assets/img/shortcuts.webp" srcset="/assets/img/shortcuts.webp 1400w, /assets/img/shortcuts-800.webp 800w" sizes="(max-width: 900px) 100vw, 560px" alt="Loadhold's keyboard shortcut sheet, showing ⌘J for Ask Loadhold, ⌘K for the command palette, tab shortcuts and the close keys" loading="eager" decoding="async" width="700" height="690">
      </div>
    </div>
  </div>
</section>

<section class="section">
  <div class="wrap split reverse">
    <div class="reveal">
      <span class="eyebrow">The money view</span>
      <h2>Your project is not a process.</h2>
      <p class="lede">The storefront is eight processes, a node server, an agent session and a port. Loadhold adds it up, prices the energy, notices it has been idle for two hours, and lets you stop the whole thing after showing you what dies.</p>
      <p class="muted" style="font-size:12px">Energy is an estimate from the kernel's per-process nanojoules, not a utility meter. Loadhold labels it that way.</p>
    </div>
    <div class="media reveal">${windowFrame("/assets/img/ledger.webp", "/assets/img/ledger.webp 1600w, /assets/img/ledger-800.webp 800w", "Loadhold project ledger with memory, energy, cost and idle state per project")}</div>
  </div>
</section>

<section class="section" id="compare">
  <div class="wrap">
    <div class="section-head reveal">
      <span class="eyebrow">Compared</span>
      <h2>The monitor you already have vs. the guard you need.</h2>
      <p class="lede">Loadhold is not trying to beat iStat on sensors or Stats on free. It answers a different question: why is this Mac struggling, what changed, and what is safe to stop?</p>
    </div>
    <div class="table-wrap reveal">
      <table class="compare">
        <thead><tr><th></th><th>Activity Monitor</th><th>Vitals</th><th class="loadhold">Loadhold</th></tr></thead>
        <tbody>
          <tr><td>Answers “why”</td><td class="no">You read the columns</td><td>Alerts with a Quit button</td><td class="loadhold yes">Score + evidence + action</td></tr>
          <tr><td>Agent guard</td><td class="no">No</td><td>Sessions and AI limits</td><td class="loadhold yes">Watchdog, budgets, safe pause/stop</td></tr>
          <tr><td>Project cost</td><td class="no">No</td><td>Ports and memory</td><td class="loadhold yes">Energy, estimated cost, idle time</td></tr>
          <tr><td>Replay</td><td class="no">Live only</td><td>History graphs</td><td class="loadhold yes">Event-level timeline</td></tr>
          <tr><td>Assistant</td><td class="no">No</td><td>MCP / external AI</td><td class="loadhold yes">On-device, local telemetry</td></tr>
          <tr><td>Price</td><td>Included</td><td>$29–49 once</td><td class="loadhold">Free</td></tr>
        </tbody>
      </table>
    </div>
    <p class="compare-note">Public feature checks, November 2026. Vitals pricing varies by launch tier and store. See the detailed comparisons: <a class="underlined" href="/vs/vitals.html">Vitals</a> · <a class="underlined" href="/vs/istat-menus.html">iStat Menus</a> · <a class="underlined" href="/vs/stats.html">Stats</a> · <a class="underlined" href="/vs/activity-monitor.html">Activity Monitor</a> · <a class="underlined" href="/vs/macstats-lume.html">MacStats &amp; Lume</a>.</p>
  </div>
</section>

<section class="section" id="pricing">
  <div class="wrap">
    <div class="section-head reveal">
      <span class="eyebrow">Free</span>
      <h2>Free for everyone.</h2>
      <p class="lede">Every feature, no payment, no key, no limit. Download the signed DMG or build it yourself. No subscription, no account, no license server.</p>
    </div>
    <div class="price-card reveal">
      <div class="price-left">
        <span class="eyebrow">Complete app</span>
        <h3>Free. No trial. No key.</h3>
        <p class="price-lede">The full local guard for your own agent-heavy Mac. The code is GPLv3 and the signed build is free for everyone.</p>
        <ul class="price-list">
          <li>Prompt-cache TTL countdown and prefix-invalidation alerts</li>
          <li>Idle and swap-pressure parking with one-click resume</li>
          <li>Orphans &amp; Zombies reaper with safe-stop preview</li>
          <li>5-hour / weekly quota pacer and Time to Wall</li>
          <li>Project ledger, CSV/PDF chargeback and receipts</li>
          <li>Agent Watchdog, safe stop, replay, Ask Loadhold</li>
        </ul>
        <div class="price-trust">
          <span>${icon("lock", 13)} Local only</span>
          <span>${icon("arrow", 13)} Every 1.x update</span>
          <span>${icon("shield", 13)} No account</span>
        </div>
      </div>
      <div class="price-right">
        <span class="price-badge">Free</span>
        <div class="price-amount">Free</div>
        <div class="price-once">macOS 26+ · Apple silicon</div>
        <a class="btn" href="/assets/download/Loadhold-1.0.dmg" download>${icon("arrow", 16)} Download Loadhold 1.0</a>
        <a class="btn secondary" href="/source.html">Build from source</a>
        <p class="fine">GPLv3. No payment, no key, no account.</p>
      </div>
    </div>
  </div>
</section>

<section class="section" id="faq">
  <div class="wrap" style="max-width:860px">
    <div class="section-head reveal"><span class="eyebrow">Questions</span><h2>The honest answers.</h2></div>
    <div class="faq reveal">
      <details><summary>Is Loadhold a Vitals clone?</summary><p>No. It began as a study of Vitals 1.13.13 and the public site; the interaction model was useful. Loadhold is an independent SwiftUI implementation with a different job: a local agent watchdog, project cost ledger, safe-stop previews and an on-device assistant. It is not affiliated with Vitals or Fore Studio.</p></details>
      <details><summary>Does it send anything to a server?</summary><p>No. The app has no analytics, account, cloud sync or update client in this build. The only files read are Claude/Codex JSONL logs for local token totals. Ask Loadhold uses Apple's on-device model.</p></details>
      <details><summary>Why macOS 26+?</summary><p>Ask Loadhold uses Apple's on-device Foundation Models. The telemetry readers use APIs available earlier; a macOS 15 build without the assistant is planned, but not in this build.</p></details>
      <details><summary>Can it control fans or per-app volume?</summary><p>Not yet. Fan control and per-app audio need a privileged helper and an audio tap. Loadhold reads fans and sensor temperatures, and says when a value is unavailable instead of inventing one.</p></details>
      <details><summary>Does it work with Cursor, Codex and OpenCode?</summary><p>Loadhold detects CLI agent processes by name and maps their process trees. Token totals are read from local Claude Code and Codex logs. Cursor/OpenCode sessions are detected but may not expose token logs locally.</p></details>
      <details><summary>Is the build signed?</summary><p>It is ad-hoc signed, not notarized. A clean Mac needs right-click → Open the first time. Developer ID notarization and Sparkle updates are the next buyer-readiness step.</p></details>
      <details><summary>Is Loadhold open source?</summary><p>Yes. Loadhold is free software under GNU GPLv3. Read it, build it, change it, share it. The signed builds are a convenience, not a license gate.</p></details>
      <details><summary>Will it be a subscription?</summary><p>No. The source is GPLv3 and the app has no account, subscription or license server.</p></details>
    </div>
  </div>
</section>

<section class="final-cta">
  <div class="wrap reveal">
    <img src="/assets/img/icon.webp" alt="" width="84" height="84">
    <h2>Know what your Mac is carrying.</h2>
    <p>Download free, run an agent, and watch Loadhold catch the cache expiry, the swap climb, and the bill before they become a bad afternoon.</p>
    <div class="hero-cta"><a class="btn" href="/download.html">${icon("arrow", 16)} Download free</a><a class="btn secondary" href="/demo.html">See the tour</a></div>
    <p class="fine">macOS 26+ · Apple silicon · 3.3 MB · free and open source. The only ask is a star; features go in as pull requests.</p>
  </div>
</section>`;

const faqJson = {
  "@context": "https://schema.org",
  "@type": "FAQPage",
  mainEntity: [
    ["Is Loadhold a Vitals clone?", "No. It began as a study of Vitals and is an independent SwiftUI implementation focused on agent guarding, project cost and safe stop."],
    ["Does Loadhold send data to a server?", "No. The app has no analytics, account or cloud sync in this build. Ask Loadhold uses Apple's on-device model."],
    ["Why macOS 26+?", "Ask Loadhold uses Apple's on-device Foundation Models. A macOS 15 build without the assistant is planned."],
    ["Can Loadhold control fans?", "Not yet. It reads fans and sensors; fan writes need a privileged helper."],
    ["Is Loadhold a subscription?", "No. Loadhold is completely free for everyone. There is no account, subscription or license server."]
  ].map(([q, a]) => ({ "@type": "Question", name: q, acceptedAnswer: { "@type": "Answer", text: a } }))
};
const appJson = {
  "@context": "https://schema.org",
  "@type": "SoftwareApplication",
  name: "Loadhold",
  applicationCategory: "UtilitiesApplication",
  operatingSystem: "macOS 26",
  softwareVersion: VERSION,
  description: "A local-first Mac guard for coding agents: cache-expiry countdown, idle/swap parking, orphan cleanup, quota pacing, project ledger and safe stop. Completely free and open source.",
  downloadUrl: `${SITE}/download.html`
};

const home = layout({
  title: "Loadhold — the local guard for coding agents",
  description: "Cache TTL countdown, idle/swap parking, orphan cleanup, quota pacing and chargeback exports. Completely free and open source; local-only, no account.",
  path: "/",
  active: "Features",
  body: homeBody,
  extra: `<link rel="stylesheet" href="/assets/iso/iso.css">`,
  scripts: `<script src="/assets/iso/rig.js" defer></script>`,
  jsonld: `<script type="application/ld+json">${JSON.stringify(appJson)}</script><script type="application/ld+json">${JSON.stringify(faqJson)}</script>`
});

/* ---------------- Comparison pages ---------------- */

const comparisons = [
  {
    slug: "vitals",
    name: "Vitals",
    title: "Loadhold vs Vitals",
    desc: "Vitals is a mature app-grouped monitor with history, fans, per-app volume and MCP. Loadhold is a local agent guard with budgets, project cost and safe stop.",
    intro: "Vitals is the closest comparison, and the app that started this study. It is a mature, signed, paid monitor that groups helpers under apps and remembers what happened. Loadhold is a smaller product with a sharper job: guard the agent sessions that now dominate a developer's Mac.",
    verdict: "",
    rows: [
      ["Price", "$29–49 one-time depending on tier; varies by launch/store", "Free"],
      ["Source", "Closed", "GPLv3 open source"],
      ["Maturity", "Signed, notarized, shipping updates", "Beta; ad-hoc signed; notarization next"],
      ["macOS", "macOS 15+", "macOS 26+ (on-device assistant)"],
      ["App grouping", "Strong; one row per app, helpers folded in", "Strong; app + project + agent session"],
      ["Agent guard", "Sessions and AI plan limits", "Risk score, budgets, Pause/Stop/Force with preview"],
      ["Project ledger", "Ports, memory, dev servers", "CPU, memory, disk, energy, estimated cost, idle time"],
      ["History", "30 days to a year depending on build/page", "30k raw points (~16h) + event replay"],
      ["Safe stop", "Quit an app/project; asks first", "Dependency preview, SIGSTOP/SIGTERM/SIGKILL"],
      ["AI", "MCP server for Claude/Codex/Cursor; external assistant", "On-device Apple Intelligence + local rules fallback"],
      ["Fan control", "Yes", "Read-only"],
      ["Per-app volume", "Yes", "No"],
      ["Menu bar", "Configurable modules", "Score or any metric"],
      ["Weather/clock", "Yes", "No"],
      ["Localization", "14 languages", "English"],
      ["AI plan limits", "Yes, across accounts", "Local estimates; no vendor API"],
      ["CLI", "Full `vitals` command with JSON/CSV", "`--json`, `--guard`, `--ask` only"],
      ["Privacy", "Local monitoring; license/update checks", "No network client in this build"]
    ],
    wins: [
      "Scores the whole agent process tree, not one process",
      "Per-session budgets for memory, CPU-minutes and runtime",
      "Reversible Pause, graceful Stop and Force with a dependency preview",
      "Project energy, estimated electricity cost and idle time",
      "On-device assistant over local telemetry, no account",
      "Event-level replay tied to actions"
    ],
    theirs: [
      "Notarized, mature distribution and update pipeline",
      "Fan control and a per-app volume mixer",
      "MCP server and a full terminal `vitals` command",
      "AI plan limits across accounts",
      "A year of history and 14-language localization",
      "macOS 15 and Intel support"
    ],
    chooseUs: ["You run Claude Code/Codex/OpenCode daily.", "You have been burned by swap or a 30 GB session.", "You want project cost and safe stop more than fan curves."],
    chooseThem: []
  },
  {
    slug: "istat-menus",
    name: "iStat Menus",
    title: "Loadhold vs iStat Menus",
    desc: "iStat Menus owns sensors, fan control and menu-bar depth. Loadhold owns agent guarding, project cost and safe action.",
    intro: "iStat Menus is the category benchmark: every sensor, fan control, weather, clocks and a decade of polish. It is a menu-bar monitor. Loadhold is a window-first guard for agent-heavy work.",
    verdict: "Keep iStat Menus if you want every sensor and fan curve. Add Loadhold if your Mac is now running agents and you need to know which session is eating it and what is safe to stop.",
    rows: [
      ["Price", "$11.99 one-time (family $14.99)", "Free"],
      ["Primary shape", "Menu bar + dropdowns", "Window + menu bar score"],
      ["Sensors", "Deepest coverage; every probe it can read", "CPU, GPU, SSD, battery, fans (read-only)"],
      ["Fan control", "Yes", "No"],
      ["Process manager", "No full window/process list", "App/project/session tree + inspector"],
      ["Agent guard", "No", "Yes: risk, budgets, pause/stop"],
      ["Project cost", "No", "Energy, estimated cost, idle time"],
      ["History", "Dropdown graphs; length not stated", "Event replay + 30k raw points"],
      ["Weather/clock", "Yes", "No"],
      ["On-device assistant", "No", "Yes"],
      ["Maturity", "Very mature, signed", "Beta, ad-hoc signed"]
    ],
    wins: ["Agent tree + runaway score", "Safe-stop previews", "Project cost ledger", "On-device explanations", "Event replay"],
    theirs: ["Sensor breadth and fan control", "Weather and clocks", "Menu-bar customization", "Maturity and price", "macOS 11–15 support"],
    chooseUs: ["The question is “why is my agent session hurting my Mac?”", "You want a full diagnosis and a safe action."],
    chooseThem: ["You want the most sensors in the least space.", "You need fan control or weather."]
  },
  {
    slug: "stats",
    name: "Stats",
    title: "Loadhold vs Stats",
    desc: "Stats is the best free open-source menu-bar monitor. Loadhold is a paid-at-launch agent guard with diagnosis and safe action.",
    intro: "Stats is the free, open-source default for menu-bar metrics: CPU, GPU, memory, disk, network, battery, sensors, Bluetooth. It is excellent at showing numbers. Loadhold is trying to answer a different question and act on it.",
    verdict: "If you want free menu-bar graphs, use Stats and keep it. If you want to know why a coding agent is hurting the Mac and what is safe to stop, Loadhold is the different tool.",
    rows: [
      ["Price", "Free, MIT", "Free"],
      ["Source", "Open source, community-maintained", "GPLv3 open source"],
      ["Menu bar", "Strong module system", "Score/CPU/memory/network/battery/temp"],
      ["Sensors", "Yes, including temperature/voltage/power", "Temperatures + fans; no voltage/power rails"],
      ["Process manager", "Process list", "App/project/agent tree + inspector"],
      ["Agent guard", "No", "Yes"],
      ["Project cost", "No", "Yes"],
      ["History", "Partial", "Event replay + raw history"],
      ["Safe stop", "No", "Dependency preview + pause/stop"],
      ["Assistant", "No", "On-device"],
      ["Support", "Community", "Independent support"]
    ],
    wins: ["Agent-specific diagnosis", "Project cost and idle detection", "Safe actions with preview", "On-device assistant", "A curated default experience"],
    theirs: ["Free and open source", "Sensor breadth", "Community and translations", "Menu-bar customization", "Maturity"],
    chooseUs: ["You run agents and want a guard, not a graph.", "You value a safe stop over a hundred toggles."],
    chooseThem: ["You want free/open source.", "You want maximum sensor and menu-bar configurability."]
  },
  {
    slug: "activity-monitor",
    name: "Activity Monitor",
    title: "Loadhold vs Activity Monitor",
    desc: "Activity Monitor is the built-in process truth. Loadhold adds app/agent grouping, diagnosis, replay and safe action.",
    intro: "Activity Monitor is already on every Mac and is the right place to sample a process, take a spindump or see every PID. Loadhold does not replace its process truth; it replaces the hunt.",
    verdict: "Keep Activity Monitor for a one-off forensic look. Use Loadhold for the daily question: which app, project or agent is responsible, what changed, and what can I safely stop?",
    rows: [
      ["Price", "Included with macOS", "Free"],
      ["Process list", "Every process, every user", "App/project/session grouping + inspector"],
      ["Menu bar", "No (Dock graph only)", "Score or any metric"],
      ["History", "Live graphs, minimal", "Event replay + raw history"],
      ["Diagnosis", "You read the columns", "Score + evidence + action"],
      ["Agent guard", "No", "Yes"],
      ["Safe stop", "Quit/force quit a process", "Dependency preview + pause/stop"],
      ["Sample/spindump", "Yes", "No"],
      ["Assistant", "No", "On-device"]
    ],
    wins: ["One row per app, project or agent", "Explains the cause", "Replay what changed", "Guards runaway sessions", "Safe action"],
    theirs: ["Free and built in", "Complete system/process truth", "Sample and spindump", "No install or permission friction"],
    chooseUs: ["Activity Monitor leaves you adding up helpers.", "You need an answer and an action."],
    chooseThem: ["You need a one-off system forensic tool.", "You do not want another app installed."]
  },
  {
    slug: "macstats-lume",
    name: "MacStats & Lume",
    title: "Loadhold vs MacStats & Lume",
    desc: "MacStats and Lume sell plain-English explanations and a health score. Loadhold goes agent-aware and adds safe action and project cost.",
    intro: "MacStats Pro ($14.99) sells plain-English AI explanations and anomaly detection. Lume (free, $9.99 Pro) sells a daily health score, sleep report and network diagnosis. Both prove buyers want answers, not more numbers. Loadhold's answer is narrower and more actionable: the agent era.",
    verdict: "If you want a lightweight daily health score with sleep and network detail, Lume or MacStats may be enough. If the thing hurting your Mac is a coding agent and its dev stack, Loadhold is built for that.",
    rows: [
      ["Price", "MacStats free/$14.99 Pro; Lume free/$9.99 Pro", "Free"],
      ["Explanation", "MacStats Pro, AI explanations (sends process name/coarse metrics)", "On-device, local telemetry"],
      ["Health score", "MacStats anomaly detection; Lume daily score by category", "Loadhold score with evidence and named cause"],
      ["Agent guard", "No", "Yes"],
      ["Project cost", "No", "Energy, estimated cost, idle"],
      ["Replay", "MacStats incident history; Lume trends", "Event-level replay + actions"],
      ["Sleep/network diagnosis", "Lume: yes", "No (planned)"],
      ["Safe stop", "No", "Dependency preview + pause/stop"],
      ["Temperature", "MacStats thermal state; Lume no sensors", "SMC temperature + fan RPM (read-only)"]
    ],
    wins: ["Names the agent and the project", "Budgets and safe action", "Energy/cost per project", "On-device assistant", "Replay of actions and events"],
    theirs: ["Lume's sleep and hop-by-hop network diagnosis", "MacStats' simple anomaly explanations", "Lower prices", "Polished daily-score experience", "Mac App Store distribution"],
    chooseUs: ["Your pain is an agent session, not a mystery score.", "You want to act, not just read a score."],
    chooseThem: ["You want sleep/battery/network depth.", "You want a $9.99–$14.99 finished app today."]
  }
];

function comparePage(c) {
  const rows = c.rows.map(([label, them, us]) => `<tr><td>${label}</td><td>${them}</td><td class="loadhold">${us}</td></tr>`).join("");
  const wins = c.wins.map(x => `<li>${x}</li>`).join("");
  const theirs = c.theirs.map(x => `<li>${x}</li>`).join("");
  const chooseUs = c.chooseUs.map(x => `<li>${x}</li>`).join("");
  const chooseThem = c.chooseThem.map(x => `<li>${x}</li>`).join("");
  const body = `
<section class="page-hero"><div class="wrap">
  <span class="eyebrow">Comparison · November 2026</span>
  <h1>${c.title}</h1>
  <p class="lede">${c.intro}</p>
</div></section>
<section class="section tight"><div class="wrap">
  ${c.verdict ? `<div class="callout"><strong>Short verdict.</strong> ${c.verdict}</div>` : ""}
  <div class="table-wrap"><table class="compare"><thead><tr><th></th><th>${c.name}</th><th class="loadhold">Loadhold</th></tr></thead><tbody>${rows}</tbody></table></div>
  <p class="compare-note">Public features and prices checked November 2026. Vendors change plans; verify before buying. Loadhold is an independent product and is not affiliated with ${c.name}.</p>
  <div class="win-grid">
    <div class="win-card"><h3>Where Loadhold wins</h3><ul>${wins}</ul></div>
    <div class="win-card"><h3>Where ${c.name} wins</h3><ul>${theirs}</ul></div>
    <div class="win-card"><h3>Choose Loadhold if</h3><ul>${chooseUs}</ul></div>
    ${c.chooseThem.length ? `<div class="win-card"><h3>Choose ${c.name} if</h3><ul>${chooseThem}</ul></div>` : ""}
  </div>
  <div class="hero-cta" style="margin-top:22px"><a class="btn" href="/download.html">Download free</a><a class="btn secondary" href="/#compare">All comparisons</a></div>
</div></section>`;
  return layout({ title: `${c.title} — feature and price comparison`, description: c.desc, path: `/vs/${c.slug}.html`, active: "Compare", body });
}

/* ---------------- Demo ---------------- */

const demoBody = `
<section class="page-hero"><div class="wrap">
  <span class="eyebrow">Product tour · 54 seconds</span>
  <h1>See the guard.</h1>
  <p class="lede">A runaway Claude session, a budget breach, a pause, a project bill, and an on-device answer. The tour uses Loadhold's real screens and a simulated session.</p>
</div></section>
<section class="section tight"><div class="wrap">
  <div class="video-box">
    <video controls playsinline preload="metadata" poster="/assets/img/demo-poster.webp">
      <source src="/assets/video/loadhold-tour.mp4" type="video/mp4">
      <track kind="captions" src="/assets/video/loadhold-tour.vtt" srclang="en" label="English" default>
      Your browser does not support the video tag. <a href="/assets/video/loadhold-tour.mp4">Download the MP4</a>.
    </video>
  </div>
  <div class="transcript">
    <div class="row"><span class="time">00:00</span><div><strong>Loadhold.</strong> Know what your Mac is carrying.</div></div>
    <div class="row"><span class="time">00:05</span><div><strong>A score that shows its work.</strong> 78/100, with a runaway finding and a named agent.</div></div>
    <div class="row"><span class="time">00:13</span><div><strong>Watch the whole tree.</strong> Claude at 12.4 GB, 72/100 risk, memory and CPU budgets.</div></div>
    <div class="row"><span class="time">00:23</span><div><strong>See what stops before it stops.</strong> 3 processes, 1 port, 12.4 GB freed.</div></div>
    <div class="row"><span class="time">00:32</span><div><strong>Ask on-device.</strong> “Should I pause any agent?” → no pause needed, all Normal.</div></div>
    <div class="row"><span class="time">00:40</span><div><strong>Cost by project.</strong> Energy, estimated electricity, idle time.</div></div>
    <div class="row"><span class="time">00:47</span><div><strong>Know what your Mac is carrying.</strong> Download free.</div></div>
  </div>
</div></section>
<section class="section"><div class="wrap sim-grid">
  <div class="section-head reveal" style="margin:0"><span class="eyebrow">Try it</span><h2>Drive the simulator.</h2><p class="lede">Start a session, let it cross the 8 GB budget, pause it, or stop it and see the memory freed.</p><p class="muted" style="font-size:12px">This is a web simulation. The app uses the real process tree and your budgets.</p></div>
  <div class="reveal">${simulator()}</div>
</div></section>
<section class="final-cta"><div class="wrap reveal"><img src="/assets/img/icon.webp" alt="" width="84" height="84"><h2>Run it on your Mac.</h2><p>Completely free. macOS 26+, Apple silicon. No account.</p><div class="hero-cta"><a class="btn" href="/download.html">Download free</a><a class="btn secondary" href="${REPO}">★ Star on GitHub</a><a class="btn secondary" href="/#compare">Compare</a></div><p class="fine">The only ask is a star. Features go in as pull requests.</p></div></section>`;

/* ---------------- Download ---------------- */

let sha = "—";
const dmg = path.join(ROOT, "dist/Loadhold-1.0.dmg");
if (fs.existsSync(dmg)) sha = crypto.createHash("sha256").update(fs.readFileSync(dmg)).digest("hex");

const downloadBody = `
<section class="page-hero"><div class="wrap">
  <span class="eyebrow">Loadhold ${VERSION} · free</span>
  <h1>Download Loadhold free.</h1>
  <p class="lede">Completely free and open source under GPLv3. No account, no trial, no key. Use the signed DMG or build it yourself.</p>
  <div class="hero-cta" style="margin-top:24px"><a class="btn" href="/assets/download/Loadhold-1.0.dmg" download>${icon("arrow", 16)} Download Loadhold ${VERSION}.dmg</a><a class="btn secondary" href="/demo.html">Watch the tour first</a></div>
  <p class="fine" style="margin-top:14px">Prefer a 21-second look? <a class="underlined" href="/assets/video/loadhold-promo.mp4">Watch the promo</a>.</p>
</div></section>
<section class="section tight"><div class="wrap">
  <div class="win-grid">
    <div class="win-card"><h3>What you need</h3><ul><li>macOS 26.0 or later</li><li>Apple silicon</li><li>About 3.3 MB DMG</li><li>No account; no key</li></ul></div>
    <div class="win-card"><h3>First launch</h3><ul><li>Open the DMG and drag Loadhold to Applications.</li><li>Right-click Loadhold → Open once. The build is ad-hoc signed, not notarized.</li><li>If macOS still blocks it: System Settings → Privacy &amp; Security → Open Anyway.</li></ul></div>
    <div class="win-card"><h3>Verify</h3><ul><li>Open Terminal and run:</li></ul><pre class="mono" style="font-size:10px;white-space:pre-wrap;word-break:break-all;color:var(--muted)">shasum -a 256 ~/Downloads/Loadhold-1.0.dmg</pre><p class="mono" id="checksum" style="font-size:9px;word-break:break-all;color:var(--faint)">${sha}</p></div>
    <div class="win-card"><h3>Headless checks</h3><ul><li><code>Loadhold --selftest</code> — real readers, pass/fail</li><li><code>Loadhold --guard</code> — agent health + project ledger</li><li><code>Loadhold --ask "…"</code> — on-device answer</li><li><code>Loadhold --json</code> — full snapshot</li></ul></div>
  </div>
  <div class="callout" style="margin-top:22px"><strong>Free, not a trial.</strong> There is no time limit, no license key and no paid tier. Loadhold is GPLv3; the signed build is a convenience. If you change it and share it, share the source too.</div>
  <p class="fine" style="margin-top:14px">The only ask: <a class="underlined" href="${REPO}">star the repository</a>. Features go in as <a class="underlined" href="${NEW_PR}">pull requests</a>.</p>
</div></section>
<section class="final-cta"><div class="wrap reveal"><h2>Run an agent. Watch Loadhold.</h2><p>If it catches something useful — or misses something — tell us. Real machines are how the thresholds get real.</p><div class="hero-cta"><a class="btn" href="mailto:business@arwaalabs.com?subject=Loadhold%20feedback">Send feedback</a><a class="btn secondary" href="/source.html">Build from source</a></div></div></section>`;

/* ---------------- Privacy ---------------- */

const privacyBody = `
<section class="page-hero"><div class="wrap"><span class="eyebrow">Privacy</span><h1>Local is the feature.</h1><p class="lede">Loadhold is a Mac performance app with no account, no analytics and no cloud dependency. This page states exactly what it reads and where it goes — nowhere.</p></div></section>
<section class="section tight"><div class="wrap prose">
  <div class="callout"><strong>Short version.</strong> Monitoring is local. Ask Loadhold runs on Apple's on-device model. The only files Loadhold reads are the CLIs' own local JSONL logs for token totals. This website has no analytics or cookies.</div>
  <h2>What the app reads</h2>
  <ul>
    <li>Mach, libproc and IOKit counters for CPU, memory, disk, network, GPU, battery, processes and sensors.</li>
    <li><code>lsof</code> and process working directories to map listening ports to project folders.</li>
    <li><code>~/.claude/projects</code> and <code>~/.codex/sessions</code> for local token totals, only today's files.</li>
    <li>CoreAudio for the default output volume; <code>system_profiler</code> for Bluetooth devices on demand.</li>
  </ul>
  <h2>What leaves the Mac</h2>
  <p>Nothing. There is no analytics SDK, account, cloud sync, telemetry endpoint or update client in this build. Ask Loadhold uses Apple's <code>FoundationModels</code> on-device session; the prompt is assembled locally and is not uploaded.</p>
  <h2>What is stored</h2>
  <p>History, events and daily project energy are JSON under <code>~/Library/Application Support/Loadhold/</code>. Delete that folder to remove them. The app does not write elsewhere.</p>
  <h2>The Rust helper</h2>
  <p><code>loadhold-tokens</code> is a bundled, signed helper that scans the same local JSONL logs and prints a tiny token summary. It has no network code. The Swift parser is the fallback.</p>
  <h2>The website</h2>
  <p>This site is static HTML, CSS and JavaScript. No fonts, scripts or images come from third parties. No analytics, no cookies, no fingerprinting. The only storage is a local theme preference.</p>
  <h2>Future features</h2>
  <p>A per-app network helper and fan control would require additional permissions. They will be opt-in, documented, and shipped with a separate signed helper. They are not in this build.</p>
  <p class="fine">Last updated November 2026. Questions: <a class="underlined" href="mailto:business@arwaalabs.com">business@arwaalabs.com</a>.</p>
</div></section>`;


/* ---------------- Source ---------------- */

const sourceBody = `
<section class="page-hero"><div class="wrap"><span class="eyebrow">Source / GPLv3</span><h1>Read it before you run it.</h1><p class="lede">Loadhold is free software under GNU GPLv3. The SwiftUI app, the telemetry readers and the Rust token accelerator are open. Build it yourself or download the signed build.</p><div class="hero-cta" style="margin-top:24px"><a class="btn" href="${REPO}">★ Star the repository</a><a class="btn secondary" href="${NEW_PR}">Open a pull request</a><a class="btn secondary" href="/LICENSE.txt">Read the GPLv3</a></div></div></section>
<section class="section tight"><div class="wrap prose">
  <h2>Build from source</h2>
  <p>Requires macOS 26+ on Apple silicon and the Swift 6 command-line tools. Rust is optional; the Swift parser is the fallback.</p>
  <pre class="mono" style="white-space:pre-wrap;background:var(--surface);border:1px solid var(--line);border-radius:12px;padding:16px">git clone https://github.com/AUQIB92/loadhold.git
cd loadhold
./build.sh
open build/Loadhold.app</pre>
  <h2>What is open</h2>
  <ul><li>The SwiftUI app, health engine, replay and agent watchdog.</li><li>The telemetry readers: Mach, IOKit, libproc, SMC, ports and tokens.</li><li>The Rust <code>loadhold-tokens</code> accelerator and the CLI.</li><li>The website and this archive.</li></ul>
  <h2>License</h2>
  <p>GPLv3 keeps the app free software. You can run it, study it, change it and share it; a distributed modified version must stay under the same license and include the source. No warranty.</p>
  <h2>Signed builds</h2>
  <p>The signed build is free to download from this site. The source stays free; a signed, notarized build and support may be offered later as a convenience.</p>
</div></section>`;

/* ---------------- Write ---------------- */

function write(file, content) {
  fs.mkdirSync(path.dirname(path.join(OUT, file)), { recursive: true });
  fs.writeFileSync(path.join(OUT, file), content);
  console.log("wrote", file);
}

write("index.html", home);
write("demo.html", layout({ title: "Loadhold demo — the agent guard in 54 seconds", description: "Watch a runaway coding-agent session get detected, paused and priced in Loadhold's 54-second product tour.", path: "/demo.html", active: "Demo", body: demoBody }));
write("download.html", layout({ title: "Download Loadhold — free and open source", description: "Download Loadhold for macOS 26+ on Apple silicon. Completely free, GPLv3, no account and no license server.", path: "/download.html", body: downloadBody }));
write("privacy.html", layout({ title: "Loadhold privacy — local only, no analytics", description: "What Loadhold reads, stores and never sends. No account, no analytics, no cloud.", path: "/privacy.html", body: privacyBody }));
write("source.html", layout({ title: "Loadhold source — GPLv3 free software", description: "Read and build Loadhold under GNU GPLv3.", path: "/source.html", body: sourceBody }));
for (const c of comparisons) write(`vs/${c.slug}.html`, comparePage(c));

const urls = ["/", "/demo.html", "/download.html", "/privacy.html", "/source.html", ...comparisons.map(c => `/vs/${c.slug}.html`)];
write("sitemap.xml", `<?xml version="1.0" encoding="UTF-8"?><urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">${urls.map(u => `<url><loc>${SITE}${u}</loc></url>`).join("")}</urlset>`);
write("robots.txt", `User-agent: *\nAllow: /\nSitemap: ${SITE}/sitemap.xml\n`);
console.log("done");
