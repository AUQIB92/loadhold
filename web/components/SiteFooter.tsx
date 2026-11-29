import Link from "next/link";
import { CONTACT, PR_URL, STAR_URL } from "@/lib/site";
import DownloadCounter from "@/components/DownloadCounter";

export default function SiteFooter() {
  return (
    <footer className="site-footer">
      <div className="shell">
        <div className="footer-grid">
          <div>
            <Link className="brand" href="/">
              <span className="brand-name">Loadhold</span>
            </Link>
            <p className="footer-note">
              A local-first Mac guard for people who run coding agents.
              Free software under GPLv3.
            </p>
            <p className="footer-note mono">loadhold.netlify.app</p>
          </div>
          <div className="footer-col">
            <h3>Product</h3>
            <Link href="/#guardrails">Guardrails</Link>
            <Link href="/#guard">The guard</Link>
            <Link href="/#instrument">The instrument</Link>
            <Link href="/#receipt">The receipt</Link>
            <Link href="/club">The 30 GB Club</Link>
            <Link href="/pricing">Free</Link>
            <Link href="/source">Source (GPLv3)</Link>
            <a href={STAR_URL} target="_blank" rel="noreferrer">★ Star on GitHub</a>
            <a href={PR_URL} target="_blank" rel="noreferrer">Pull requests</a>
            <Link href="/download">Download</Link>
          </div>
          <div className="footer-col">
            <h3>Compare</h3>
            <Link href="/vs">All comparisons</Link>
            <Link href="/vs/vitals">vs Vitals</Link>
            <Link href="/vs/istat-menus">vs iStat Menus</Link>
            <Link href="/vs/stats">vs Stats</Link>
            <Link href="/vs/activity-monitor">vs Activity Monitor</Link>
            <Link href="/vs/macstats-lume">vs MacStats &amp; Lume</Link>
          </div>
          <div className="footer-col">
            <h3>Project</h3>
            <Link href="/about">About Loadhold</Link>
            <Link href="/changelog">Changelog</Link>
            <Link href="/benchmark">Benchmark</Link>
            <a href={`mailto:${CONTACT}`}>Contact</a>
            <Link href="/privacy">Privacy</Link>
            <Link href="/pricing#license">The offer</Link>
            <Link href="/source">Open source</Link>
            <a href={`mailto:${CONTACT}?subject=Loadhold%20press`}>Press</a>
          </div>
        </div>
        <div className="footer-bottom">
          <span>
            © 2026 Loadhold contributors. Free software under GPLv3. Not
            affiliated with Vitals, Fore Studio, Apple, Anthropic or OpenAI.
          </span>
          <span><DownloadCounter /> · no analytics, no cookies, no account.</span>
        </div>
      </div>
    </footer>
  );
}
