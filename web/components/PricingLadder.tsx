import Link from "next/link";
import { requestMailto, REQUEST_LABEL } from "@/lib/site";
import { FREE_LABEL, FREE_OPEN } from "@/lib/launch";

const plans = [
  {
    name: FREE_OPEN ? "Founding copy" : "Signed build closed",
    kicker: FREE_OPEN ? "Free launch" : "No free copies left",
    badge: FREE_OPEN ? "First 100" : "GPLv3",
    price: FREE_OPEN ? "Free" : "Build it",
    seats: FREE_OPEN ? FREE_LABEL : "from source, free forever",
    blurb: FREE_OPEN
      ? "Every feature, unlocked. No payment, no key, no account."
      : "The first 100 signed builds are gone. The source is GPLv3 and free to build.",
    features: [
      "Cache-expiry countdown and /compact prompt",
      "Idle and swap-pressure parking with resume-all",
      "Orphans & Zombies reaper with safe-stop preview",
      "5-hour and weekly quota pacer",
      "Project ledger and CSV/PDF chargeback",
      "Agent Watchdog, safe stop, replay, Ask Loadhold",
    ],
    cta: FREE_OPEN
      ? { label: REQUEST_LABEL, href: requestMailto() }
      : { label: "Build from source", href: "/source" },
    primary: true,
    fine: FREE_OPEN
      ? "We count the first 100 signed builds by hand from the inbox."
      : "No license server, no account, no price gate. GPLv3.",
  },
  {
    name: "Open source",
    kicker: "GPLv3",
    badge: "Free software",
    price: "GPLv3",
    seats: "read it, build it, share it",
    blurb: "The whole app is free software. Read the code before you run it, build it yourself, or use a signed build while they last.",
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
        {plans.map((plan) => (
          <article className={`plan-card${plan.primary ? " primary" : ""}`} key={plan.name}>
            <div className="plan-top">
              <span className="eyebrow">{plan.kicker}</span>
              <span className="plan-badge">{plan.badge}</span>
            </div>
            <h3>{plan.name}</h3>
            <p className="plan-blurb">{plan.blurb}</p>
            <div className="plan-price">
              {plan.price}
              <small>{plan.seats}</small>
            </div>
            <ul className="plan-features">
              {plan.features.map((feature) => (
                <li key={feature}>{feature}</li>
              ))}
            </ul>
            {plan.cta.href.startsWith("/") ? (
              <Link className={`btn${plan.primary ? "" : " ghost"}`} href={plan.cta.href}>
                {plan.cta.label} <span className="arrow">→</span>
              </Link>
            ) : (
              <a className={`btn${plan.primary ? "" : " ghost"}`} href={plan.cta.href}>
                {plan.cta.label} <span className="arrow">→</span>
              </a>
            )}
            <p className="plan-fine">{plan.fine}</p>
          </article>
        ))}
      </div>
      <div className="pricing-foot">
        <span>Free software under GPLv3 · no account · no subscription.</span>
        <span>
          Prefer the details? <Link href="/download">Read the request steps →</Link>
        </span>
      </div>
    </>
  );
}
