import Image from "next/image";

export default function GuardConsole() {
  return (
    <div className="guard-console" aria-label="Loadhold guard console preview">
      <div className="console-main">
        <div className="console-bar">
          <span>
            <b>Loadhold</b> / guard console
          </span>
          <span className="console-live">
            <i /> live
          </span>
        </div>

        <div className="console-shot">
          <Image
            src="/img/agents.webp"
            width={1600}
            height={1050}
            alt="Loadhold Agent Watch showing a runaway Claude session, cached tokens, parked sessions and quota pressure"
            priority
            sizes="(max-width: 980px) 100vw, 620px"
          />

          <div className="console-alert">
            <span className="console-label">CACHE EXPIRES</span>
            <strong>1m 55s</strong>
            <span className="console-sub">storefront · 1.5M tokens</span>
            <span className="console-meter"><i style={{ width: "86%" }} /></span>
          </div>

          <div className="console-stamp">
            <span className="console-label">PARKED</span>
            <strong>8.4 GB</strong>
            <span className="console-sub">2 sessions · work kept</span>
          </div>
        </div>

        <div className="console-foot">
          <div>
            <span>Loadhold score</span>
            <b>78<span>/100</span></b>
          </div>
          <div>
            <span>Tokens today</span>
            <b>1.83M</b>
          </div>
          <div>
            <span>Saved this week</span>
            <b>14.2<span> GB</span></b>
          </div>
        </div>
      </div>

      <div className="console-float float-quota">
        <span className="console-label">QUOTA / 5H</span>
        <strong>29m</strong>
        <span className="console-sub">to wall · 88% of cap</span>
        <span className="console-meter warm"><i style={{ width: "88%" }} /></span>
      </div>

      <div className="console-float float-orphans">
        <span className="console-label">ORPHANS</span>
        <strong>4.2 GB</strong>
        <span className="console-sub">3 helper trees · preview first</span>
      </div>
    </div>
  );
}
