const guardrails = [
  {
    label: "01 / Cache",
    title: "Before the cache goes cold",
    body: "Reads Claude Code's own TTL hint and counts down the reusable prefix. Two minutes before expiry, Loadhold tells you to /compact instead of paying for a cold rewrite.",
    metric: "1m 55s",
    note: "storefront · 1.5M tokens",
    visual: "cache",
  },
  {
    label: "02 / Swap",
    title: "Park before the Mac swaps",
    body: "A truly quiet agent tree is held with SIGSTOP after 20 minutes, or the least-recently-used idle tree is parked when swap crosses your threshold.",
    metric: "8.4 GB",
    note: "parked · resume in one click",
    visual: "swap",
  },
  {
    label: "03 / Orphans",
    title: "Reap what the window left behind",
    body: "Detached Cursor/VS Code helpers, language servers and node trees are grouped with exact RAM and CPU. Cleanup still goes through the safe-stop preview.",
    metric: "4.2 GB",
    note: "3 groups · 11 processes",
    visual: "orphans",
  },
  {
    label: "04 / Quota",
    title: "See the wall before you hit it",
    body: "Use your own 5-hour and weekly token caps. Loadhold plots live burn, shows Time to Wall in the menu bar, and raises a 3x anomaly alert.",
    metric: "29m",
    note: "to wall · 88% of 5h cap",
    visual: "quota",
  },
  {
    label: "05 / Chargeback",
    title: "Send the project, not the guess",
    body: "Export the project ledger as a local CSV or invoice-ready PDF with date range, API-equivalent token cost, active agent hours and estimated energy.",
    metric: "$13.36",
    note: "2 projects · 16.3 agent hours",
    visual: "ledger",
  },
  {
    label: "06 / Safe stop",
    title: "Pause before anything dies",
    body: "Pause holds the whole tree. Stop sends SIGTERM. Force sends SIGKILL. Every action shows the processes, ports and gigabytes first.",
    metric: "SIGSTOP",
    note: "reversible · work preserved",
    visual: "stop",
  },
];

function Mini({ kind }: { kind: string }) {
  if (kind === "cache") {
    return (
      <div className="mini mini-cache" aria-hidden="true">
        <span className="mini-ring"><b>1:55</b><i /></span>
        <span className="mini-lines"><i /><i /><i /></span>
      </div>
    );
  }
  if (kind === "swap") {
    return (
      <div className="mini mini-swap" aria-hidden="true">
        <span className="mini-blocks"><i /><i /><i /><i /><i /></span>
        <span className="mini-pill">PARKED</span>
      </div>
    );
  }
  if (kind === "orphans") {
    return (
      <div className="mini mini-orphans" aria-hidden="true">
        <span><i className="dot red" />Cursor Helper <b>2.4 GB</b></span>
        <span><i className="dot amber" />rust-analyzer <b>1.2 GB</b></span>
        <span><i className="dot faint" />node <b>0.6 GB</b></span>
      </div>
    );
  }
  if (kind === "quota") {
    return (
      <div className="mini mini-quota" aria-hidden="true">
        <span className="mini-meter"><i style={{ width: "88%" }} /></span>
        <span className="mini-meter"><i style={{ width: "52%" }} /></span>
        <span className="mini-meter muted"><i style={{ width: "18%" }} /></span>
      </div>
    );
  }
  if (kind === "ledger") {
    return (
      <div className="mini mini-ledger" aria-hidden="true">
        <span><b>storefront</b><i>$8.42</i></span>
        <span><b>marketing-site</b><i>$0.74</i></span>
        <span className="line"><b>total</b><i>$13.36</i></span>
      </div>
    );
  }
  return (
    <div className="mini mini-stop" aria-hidden="true">
      <span><i />Observe</span>
      <span><i />Pause</span>
      <span><i />Stop</span>
      <span><i />Force</span>
    </div>
  );
}

export default function GuardrailGrid() {
  return (
    <div className="shell guardrail-grid">
      {guardrails.map((item) => (
        <article className={`guardrail-card ${item.visual}`} key={item.label}>
          <div className="guardrail-top">
            <span className="guardrail-label">{item.label}</span>
            <span className="guardrail-metric">{item.metric}</span>
          </div>
          <h3>{item.title}</h3>
          <p>{item.body}</p>
          <div className="guardrail-visual">
            <Mini kind={item.visual} />
            <span className="guardrail-note">{item.note}</span>
          </div>
        </article>
      ))}
    </div>
  );
}
