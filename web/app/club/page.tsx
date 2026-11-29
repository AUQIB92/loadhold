import type { Metadata } from "next";
import Image from "next/image";
import Link from "next/link";
import Reveal from "@/components/Reveal";
import { CLUB_URL } from "@/lib/site";

export const metadata: Metadata = {
  title: "The 30 GB Club — post your worst agent session",
  description:
    "An opt-in, privacy-safe gallery of real coding-agent sessions: the worst memory, the longest orphan, the most expensive project and the best save.",
  alternates: { canonical: "/club" },
};

const categories = [
  ["Worst memory", "The largest gigabyte count held by one session."],
  ["Longest orphan", "A child that outlived its session and kept the port."],
  ["Most expensive project", "The highest estimated session or project cost."],
  ["Best save", "The largest session held before it swapped the Mac."],
];

export default function ClubPage() {
  return (
    <main id="main">
      <section className="page-hero">
        <div className="shell">
          <span className="eyebrow">The 30 GB Club</span>
          <h1 className="display">Post your worst agent session.</h1>
          <p className="lede">
            A public, opt-in gallery of real agent sessions: the 30 GB leaks, the
            orphan that held port 3000, the project that cost more than the
            hardware. No scraped logs. No project names. No vendor shaming.
          </p>
          <div className="hero-actions" style={{ marginTop: 26 }}>
            <a
              className="btn"
              href={CLUB_URL}
              target="_blank"
              rel="noreferrer"
            >
              Submit an autopsy <span className="arrow">→</span>
            </a>
            <Link className="btn ghost" href="/download">
              Generate a receipt
            </Link>
          </div>
        </div>
      </section>

      <section className="page-section">
        <div className="shell club-grid">
          <Reveal>
            <span className="eyebrow">The receipt is the entry</span>
            <h2 className="display">Make the invisible session visible.</h2>
            <p className="lede">
              Loadhold writes a local receipt from a held or current session: memory
              held, the tree, the ports, the runtime, the cost and the action.
              That PNG is the submission. The app never uploads anything.
            </p>
            <ul className="receipt-list">
              <li>
                <strong>Opt-in, one click.</strong> No scraped sessions, no silent
                collection.
              </li>
              <li>
                <strong>Redact the project.</strong> Replace the name and paths
                with “storefront” or “client-a”.
              </li>
              <li>
                <strong>Metrics only.</strong> No code, no prompts, no customer
                data, no screenshots of the editor.
              </li>
              <li>
                <strong>No shaming.</strong> The story is the machine, not the
                person or the vendor.
              </li>
            </ul>
            <p className="club-note">
              The 30 GB Club is a community page, not a leaderboard of personal
              failure. The “Best save” category is the point: hold the session
              before the Mac swaps.
            </p>
          </Reveal>
          <Reveal>
            <div className="receipt-plate">
              <Image
                src="/img/receipt.webp"
                width={1080}
                height={1350}
                alt="A sample Loadhold session receipt for Claude · storefront at 12.4 GB held, risk 72/100"
                sizes="(max-width: 980px) 100vw, 540px"
                priority
              />
            </div>
          </Reveal>
        </div>
      </section>

      <section className="page-section">
        <div className="shell">
          <span className="eyebrow">The categories</span>
          <div className="info-grid" style={{ marginTop: 22 }}>
            {categories.map(([title, body]) => (
              <div className="info" key={title}>
                <h3>{title}</h3>
                <p style={{ color: "var(--ink-2)", fontSize: 13, lineHeight: 1.6 }}>
                  {body}
                </p>
              </div>
            ))}
          </div>
        </div>
      </section>

      <section className="page-section">
        <div className="shell prose">
          <h2>How to submit</h2>
          <p>
            Press <strong>⇧⌘R</strong> in Loadhold to copy and save a session
            receipt. Redact the project name, then{" "}
            <a href={CLUB_URL} target="_blank" rel="noreferrer">
              open a submission
            </a>{" "}
            and attach the PNG with one paragraph: what you were running, what
            went wrong, and what you did next. If you held the session, say what
            happened after the hold.
          </p>
          <p>
            We publish one autopsy a week. We will ask before we publish anything.
            If you want to stay anonymous, say so; we will use the tree and the
            numbers, not your name.
          </p>
          <div className="callout">
            <strong>The best entry is a save.</strong> A 4.8 GB session held
            before the swap is more useful to the next person than a 44 GB
            disaster. Send both.
          </div>
          <div className="hero-actions" style={{ marginTop: 24 }}>
            <a
              className="btn"
              href={CLUB_URL}
              target="_blank"
              rel="noreferrer"
            >
              Submit an autopsy <span className="arrow">→</span>
            </a>
            <Link className="btn ghost" href="/#receipt">
              See how the receipt works
            </Link>
          </div>
        </div>
      </section>
    </main>
  );
}
