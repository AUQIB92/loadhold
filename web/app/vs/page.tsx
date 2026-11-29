import type { Metadata } from "next";
import Link from "next/link";
import { comparisons } from "@/lib/comparisons";

export const metadata: Metadata = {
  title: "Comparisons — Loadhold vs the monitors you already have",
  description:
    "Loadhold compared with Vitals, iStat Menus, Stats, Activity Monitor, MacStats and Lume. Feature and price checks, November 2026.",
  alternates: { canonical: "/vs" },
};

export default function ComparisonsPage() {
  return (
    <main id="main">
      <section className="page-hero">
        <div className="shell">
          <span className="eyebrow">Comparisons / November 2026</span>
          <h1 className="display">The monitor you have, side by side.</h1>
          <p className="lede">
            Loadhold is not trying to beat iStat on sensors or Stats on free. It
            answers a different question: why is this Mac struggling, what
            changed, and what is safe to stop?
          </p>
        </div>
      </section>
      <section className="page-section">
        <div className="shell">
          <div className="spec-list">
            {comparisons.map((comparison, index) => (
              <Link
                className="spec-row"
                href={`/vs/${comparison.slug}`}
                key={comparison.slug}
              >
                <span className="num">{String(index + 1).padStart(2, "0")}</span>
                <h3>{comparison.title}</h3>
                <p>{comparison.desc}</p>
                <span className="tag">Read</span>
              </Link>
            ))}
          </div>
          <p className="fine" style={{ marginTop: 18 }}>
            Public feature checks, November 2026. Vendors change plans; verify
            before buying. Loadhold is an independent product and is not affiliated with the
            vendors above.
          </p>
        </div>
      </section>
    </main>
  );
}
