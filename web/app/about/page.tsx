import type { Metadata } from "next";
import Link from "next/link";
import Reveal from "@/components/Reveal";
import { ARWAA_URL, CONTACT } from "@/lib/site";

export const metadata: Metadata = {
  title: "About ArwaaLabs — the studio behind Loadhold",
  description:
    "ArwaaLabs is an independent software studio building local-first tools for people who run AI on their own machines. Loadhold is its Mac performance guard.",
  alternates: { canonical: "/about" },
};

const principles = [
  ["01", "Local first", "A local tool should work without an account, a server or a permission slip. If it needs the network, it says why."],
  ["02", "Small and specific", "One instrument for one job beats a platform with twelve tabs. Loadhold is a guard, not a dashboard."],
  ["03", "Evidence over vibes", "Every number should have a cause, a timestamp and a next step. No mystery health ring. No invented metric."],
  ["04", "Honest about the build", "Unsigned is unsigned. Ad-hoc is ad-hoc. If a feature is not there, the site says so before the download does."],
];

export default function AboutPage() {
  return (
    <main id="main">
      <section className="page-hero">
        <div className="shell">
          <span className="eyebrow">ArwaaLabs / Independent software</span>
          <h1 className="display">The studio behind Loadhold.</h1>
          <p className="lede">
            ArwaaLabs builds small, local-first tools for people who run AI on
            their own machines. Loadhold is our Mac performance guard.
          </p>
        </div>
      </section>

      <section className="page-section">
        <div className="shell about-grid">
          <Reveal>
            <span className="eyebrow">Why we exist</span>
            <h2 className="display">Software should respect the machine.</h2>
          </Reveal>
          <Reveal className="about-copy">
            <p>
              Most software for developers is designed to capture attention or
              data. We are interested in the opposite: a small tool that does one
              job, stays on the laptop, and gets out of the way.
            </p>
            <p>
              ArwaaLabs is an independent studio. We work on local-first
              utilities, the kind of software you install because it earns a place
              in the menu bar. No growth loops, no dashboards, no accounts.
            </p>
            <p>
              Loadhold started with a simple observation: a coding agent is not one
              process. It is a small factory of children, ports, caches and tool
              calls. The monitor you already have shows the factory floor one
              machine at a time. Loadhold shows the load on the floor.
            </p>
            <div className="about-wordmark">
              Arwaa<span>Labs</span>
            </div>
            <div className="about-links">
              <a href={`mailto:${CONTACT}`}>{CONTACT}</a>
              <a href={ARWAA_URL} target="_blank" rel="noreferrer">
                arwaalabs.com
              </a>
              <Link href="/">Loadhold</Link>
            </div>
          </Reveal>
        </div>
      </section>

      <section className="page-section">
        <div className="shell">
          <span className="eyebrow">What we believe</span>
          <div className="rig-list" style={{ marginTop: 22 }}>
            {principles.map(([n, title, body]) => (
              <div
                key={n}
                style={{
                  display: "grid",
                  gridTemplateColumns: "34px 1fr",
                  gap: 16,
                  padding: "18px 0",
                  borderBottom: "1px solid var(--line)",
                }}
              >
                <span className="index">{n}</span>
                <div>
                  <h3
                    style={{
                      fontFamily: "var(--serif)",
                      fontSize: 24,
                      fontWeight: 400,
                      letterSpacing: "-0.025em",
                      marginBottom: 5,
                    }}
                  >
                    {title}
                  </h3>
                  <p style={{ color: "var(--ink-2)", fontSize: 13, maxWidth: "60ch" }}>
                    {body}
                  </p>
                </div>
              </div>
            ))}
          </div>
        </div>
      </section>

      <section className="page-section">
        <div className="shell prose">
          <h2>The name</h2>
          <p>
            A ship&apos;s hold carries the cargo. It does not add power, make
            noise or ask for attention. It is the part you inspect before you
            sail. That is the job: know what the Mac is holding, and keep it
            moving.
          </p>
          <p>
            Loadhold is not affiliated with Vitals, Fore Studio, Apple, Anthropic
            or OpenAI. It is an independent product from ArwaaLabs.
          </p>
        </div>
        <div className="shell hero-actions" style={{ marginTop: 28 }}>
          <Link className="btn" href="/download">
            Request a free copy <span className="arrow">→</span>
          </Link>
          <Link className="btn ghost" href="/pricing">
            Read the offer
          </Link>
        </div>
      </section>
    </main>
  );
}
