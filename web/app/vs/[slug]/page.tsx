import type { Metadata } from "next";
import Link from "next/link";
import { notFound } from "next/navigation";
import { comparisons } from "@/lib/comparisons";

type PageProps = {
  params: Promise<{ slug: string }>;
};

export function generateStaticParams() {
  return comparisons.map((comparison) => ({ slug: comparison.slug }));
}

export async function generateMetadata({ params }: PageProps): Promise<Metadata> {
  const { slug } = await params;
  const comparison = comparisons.find((item) => item.slug === slug);
  if (!comparison) return { title: "Comparison not found" };
  return {
    title: comparison.title,
    description: comparison.desc,
    alternates: { canonical: `/vs/${comparison.slug}` },
  };
}

export default async function ComparisonPage({ params }: PageProps) {
  const { slug } = await params;
  const comparison = comparisons.find((item) => item.slug === slug);
  if (!comparison) notFound();

  return (
    <main id="main">
      <section className="page-hero">
        <div className="shell">
          <span className="eyebrow">Comparison / November 2026</span>
          <h1 className="display">{comparison.title}</h1>
          <p className="lede">{comparison.intro}</p>
        </div>
      </section>

      <section className="page-section">
        <div className="shell">
          {comparison.verdict ? (
            <div className="callout">
              <strong>Short verdict.</strong> {comparison.verdict}
            </div>
          ) : null}

          <div className="ledger-wrap">
            <table className="ledger compare-table">
              <thead>
                <tr>
                  <th />
                  <th>{comparison.name}</th>
                  <th className="loadhold-col">Loadhold</th>
                </tr>
              </thead>
              <tbody>
                {comparison.rows.map(([label, them, us]) => (
                  <tr key={label}>
                    <td className="project">{label}</td>
                    <td>{them}</td>
                    <td className="loadhold-col">{us}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
          <p className="fine" style={{ marginTop: 12 }}>
            Public features and prices checked November 2026. Vendors change
            plans; verify before buying. Loadhold is an independent product and is not affiliated
            with {comparison.name}.
          </p>

          <div className="info-grid" style={{ marginTop: 34 }}>
            <div className="info">
              <h3>Where Loadhold wins</h3>
              <ul>
                {comparison.wins.map((item) => (
                  <li key={item}>{item}</li>
                ))}
              </ul>
            </div>
            <div className="info">
              <h3>Where {comparison.name} wins</h3>
              <ul>
                {comparison.theirs.map((item) => (
                  <li key={item}>{item}</li>
                ))}
              </ul>
            </div>
            <div className="info">
              <h3>Choose Loadhold if</h3>
              <ul>
                {comparison.chooseUs.map((item) => (
                  <li key={item}>{item}</li>
                ))}
              </ul>
            </div>
            {comparison.chooseThem.length > 0 ? (
              <div className="info">
                <h3>Choose {comparison.name} if</h3>
                <ul>
                  {comparison.chooseThem.map((item) => (
                    <li key={item}>{item}</li>
                  ))}
                </ul>
              </div>
            ) : null}
          </div>

          <div className="hero-actions" style={{ marginTop: 30 }}>
            <Link className="btn" href="/download">
              Request a free copy <span className="arrow">→</span>
            </Link>
            <Link className="btn ghost" href="/vs">
              All comparisons
            </Link>
          </div>
        </div>
      </section>
    </main>
  );
}
