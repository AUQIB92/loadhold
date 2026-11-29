import type { Metadata } from "next";
import Link from "next/link";
import PricingLadder from "@/components/PricingLadder";
import Reveal from "@/components/Reveal";
import { CONTACT, REQUEST_LABEL, requestMailto } from "@/lib/site";
import { FREE_LEFT, FREE_OPEN } from "@/lib/launch";

export const metadata: Metadata = {
  title: "Free launch — first 100 users",
  description:
    "Loadhold is free for the first 100 users. Request a copy at business@arwaalabs.com and we will send the app to that email. No account, no checkout, no subscription.",
  alternates: { canonical: "/pricing" },
};

const included = [
  "Prompt-cache TTL countdown and prefix-invalidation alerts",
  "Idle and swap-pressure parking with one-click resume",
  "Orphans & Zombies reaper with safe-stop preview",
  "5-hour / weekly quota pacer and Time to Wall",
  "Project ledger with CSV/PDF chargeback",
  "Agent Watchdog, safe stop, replay, Ask Loadhold",
  "Every 1.x update · no account · no license server",
];

export default function PricingPage() {
  return (
    <main id="main">
      <section className="page-hero">
        <div className="shell">
          <span className="eyebrow">Free launch / from ArwaaLabs</span>
          <h1 className="display">{FREE_OPEN ? "Free for the first 100." : "No free copies left."}</h1>
          <p className="lede">
            {FREE_OPEN
              ? `No price yet. ${FREE_LEFT} signed builds left. Email ${CONTACT} and we will send Loadhold to that address.`
              : `The first 100 signed builds are gone. Loadhold is still free software under GPLv3; build it from source, or join the waitlist for the next signed build.`}
          </p>
          <div className="hero-actions" style={{ marginTop: 26 }}>
            {FREE_OPEN ? (
              <a className="btn" href={requestMailto()}>
                {REQUEST_LABEL} <span className="arrow">→</span>
              </a>
            ) : (
              <Link className="btn" href="/source">
                Build from source <span className="arrow">→</span>
              </Link>
            )}
            <Link className="btn ghost" href="/download">
              {FREE_OPEN ? "Read the request steps" : "Join the waitlist"}
            </Link>
          </div>
        </div>
      </section>

      <section className="page-section">
        <div className="shell">
          <Reveal className="pricing-promise">
            <span><b>{FREE_OPEN ? FREE_LEFT : 0}</b> signed builds left</span>
            <span><b>GPLv3</b> free software</span>
            <span><b>Email</b> to request</span>
            <span><b>0</b> subscriptions</span>
          </Reveal>
          <Reveal>
            <PricingLadder />
          </Reveal>
          <p className="fine" style={{ marginTop: 18 }}>
            We send the DMG by email while the first 100 are open. No checkout,
            no account and no license server.
          </p>
        </div>
      </section>

      <section className="page-section" id="license">
        <div className="shell">
          <span className="eyebrow">The offer</span>
          <h2 className="display" style={{ margin: "16px 0 24px", maxWidth: "18ch" }}>
            In plain words.
          </h2>
          <div className="info-grid">
            <div className="info">
              <h3>What you get</h3>
              <ul>
                {included.map((item) => (
                  <li key={item}>{item}</li>
                ))}
              </ul>
            </div>
            <div className="info">
              <h3>What it is not</h3>
              <ul>
                <li>Not a subscription. No payment during the free launch.</li>
                <li>Not an account. No login, no cloud sync.</li>
                <li>Not analytics. The app and this site do not report home.</li>
                <li>Not a license server. Nothing phones home.</li>
                <li>Not a promise of fan control, per-app volume or Windows.</li>
              </ul>
            </div>
          </div>

          <div className="prose" style={{ marginTop: 40 }}>
            <h2>Who gets one</h2>
            <p>
              The first 100 requests from{" "}
              <a href={requestMailto()}>{CONTACT}</a>. Tell us your Mac model,
              macOS version and which agents you run. We reply with the DMG from
              the same address.
            </p>
            <h2>After the first 100</h2>
            <p>
              We will publish pricing when the founding run ends. Copies already
              sent stay free; nothing in this launch changes retroactively.
            </p>
            <h2>Why email</h2>
            <p>
              The first 100 are hand-delivered so we can watch real installs and
              fix what breaks. There is no checkout, no form and no marketing
              list.
            </p>
          </div>

          <div className="hero-actions" style={{ marginTop: 30 }}>
            {FREE_OPEN ? (
              <a className="btn" href={requestMailto()}>
                {REQUEST_LABEL} <span className="arrow">→</span>
              </a>
            ) : (
              <Link className="btn" href="/source">
                Build from source <span className="arrow">→</span>
              </Link>
            )}
            <Link className="btn ghost" href="/download">
              {FREE_OPEN ? "Read the request steps" : "Join the waitlist"}
            </Link>
          </div>
        </div>
      </section>

      <section className="page-section">
        <div className="shell">
          <span className="eyebrow">Still deciding?</span>
          <div className="prose">
            <h2>See it first.</h2>
            <p>
              Run an agent, watch the cache countdown, park an idle session, and
              export a project. If it catches something useful, tell us. If it
              misses, tell us that too — the first 100 are how the thresholds get
              real.
            </p>
          </div>
          <div className="hero-actions" style={{ marginTop: 24 }}>
            {FREE_OPEN ? (
              <a className="btn" href={requestMailto()}>
                {REQUEST_LABEL} <span className="arrow">→</span>
              </a>
            ) : (
              <Link className="btn" href="/source">
                Build from source <span className="arrow">→</span>
              </Link>
            )}
            <Link className="btn ghost" href="/#faq">
              Read the FAQ
            </Link>
          </div>
        </div>
      </section>
    </main>
  );
}
