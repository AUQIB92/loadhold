import Link from "next/link";

export default function NotFound() {
  return (
    <main id="main">
      <section className="page-hero">
        <div className="shell">
          <span className="eyebrow">404 / off the bench</span>
          <h1 className="display">Nothing on this bench.</h1>
          <p className="lede">
            The page is missing. The app, the free download and the load rig are
            still where they should be.
          </p>
          <div className="hero-actions" style={{ marginTop: 26 }}>
            <Link className="btn" href="/">
              Back to Loadhold <span className="arrow">→</span>
            </Link>
            <Link className="btn ghost" href="/pricing">
              Read the license
            </Link>
          </div>
        </div>
      </section>
    </main>
  );
}
