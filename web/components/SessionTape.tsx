const rows = [
  ["14:02:11", "claude", "session start · storefront", "+1.2 GB"],
  ["14:04:36", "node", "dev server child · port 3000", "+0.6 GB"],
  ["14:11:08", "claude", "tool loop · 42 children", "+3.9 GB"],
  ["14:18:44", "memory", "pressure normal → warn", "68%"],
  ["14:24:19", "budget", "8 GB crossed · risk 61", "+4.8 GB", "hot"],
  ["14:31:52", "loadhold", "pause offered · reversible", "SIGSTOP", "good"],
];

export default function SessionTape() {
  return (
    <>
      <div className="tape" role="img" aria-label="A simulated session trace showing memory rising past an 8 GB budget">
        <div className="tape-bar">
          <span>
            <strong>Session trace</strong> · storefront
          </span>
          <span>00:31:41</span>
        </div>
        {rows.map(([time, tag, note, value, tone]) => (
          <div className="tape-row" key={`${time}-${tag}`}>
            <span className="tape-time">{time}</span>
            <span className={`tape-tag ${tone ?? ""}`}>{tag}</span>
            <span className="tape-note">{note}</span>
            <span className="tape-value">{value}</span>
          </div>
        ))}
      </div>
      <p className="tape-caption">
        Simulated trace. The detector reads the process tree, CPU trend, memory
        slope, swap, child count and your budgets.
      </p>
    </>
  );
}
