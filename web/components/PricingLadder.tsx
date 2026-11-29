import Link from "next/link";
import { DMG, DOWNLOAD_LABEL } from "@/lib/site";

const cards = [
  {
    name: "Loadhold 1.0",
    kicker: "Complete app",
    badge: "Free",
    price: "Free",
    seats: "macOS 26+ · Apple silicon",
    blurb: "Every feature, no payment, no key, no account. Download the signed DMG and run it.",
    features: [
      "Cache-expiry countdown and /compact prompt",
      "Idle and swap-pressure parking with resume-all",
      "Orphans & Zombies reaper with safe-stop preview",
      "5-hour and weekly quota pacer",
      "Project ledger and CSV/PDF chargeback",
      "Agent Watchdog, safe stop, replay, Ask Loadhold",
    ],
    cta: { label: DOWNLOAD_LABEL, href: DMG, download: true },
    primary: true,
    fine: "Ad-hoc signed. Free forever. No license server.",
  },
  {
    name: "Open source",
    kicker: "GPLv3",
    badge: "Free software",
    price: "GPLv3",
    seats: "read it, build it, share it",
    blurb: "The whole app is free software. Audit it, build it yourself, or use the signed DMG.",
    features: [
      "SwiftUI app, telemetry readers and scoring engine",
      "Rust token accelerator and CLI",
      "No account, no analytics, no network client",
      "GPLv3: forks stay free software",
      "Signed builds are a convenience, not a lock",
    ],
    cta: { label: "Read the source notes", href: "/source" },
    primary: false,
    fine: "No warranty. The signed build is the easy path.",
  },
];

export default function PricingLadder() {
  return (
    <>
      <div className="plan-grid">
        {cards.map((card) => (
          <article className={`plan-card${card.primary ? " primary" : ""}`} key={card.name}>
            <div className="plan-top">
              <span className="eyebrow">{card.kicker}</span>
              <span className="plan-badge">{card.badge}</span>
            </div>
            <h3>{card.name}</h3>
            <p className="plan-blurb">{card.blurb}</p>
            <div className="plan-price">
              {card.price}
              <small>{card.seats}</small>
            </div>
            <ul className="plan-features">
              {card.features.map((feature) => (
                <li key={feature}>{feature}</li>
              ))}
            </ul>
            {card.cta.href.startsWith("/") && !("download" in card.cta) ? (
              <Link className={`btn${card.primary ? "" : " ghost"}`} href={card.cta.href}>
                {card.cta.label} <span className="arrow">→</span>
              </Link>
            ) : (
              <a
                className={`btn${card.primary ? "" : " ghost"}`}
                href={card.cta.href}
                {...("download" in card.cta ? { download: true } : {})}
              >
                {card.cta.label} <span className="arrow">→</span>
              </a>
            )}
            <p className="plan-fine">{card.fine}</p>
          </article>
        ))}
      </div>
      <div className="pricing-foot">
        <span>Free for everyone · GPLv3 · no account · no subscription.</span>
        <span>
          Read the license at <Link href="/LICENSE.txt">/LICENSE.txt</Link>.
        </span>
      </div>
    </>
  );
}
