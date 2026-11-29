import type { Metadata } from "next";
import "./globals.css";
import "./iso.css";
import SiteHeader from "@/components/SiteHeader";
import SiteFooter from "@/components/SiteFooter";
import ScrollProgress from "@/components/ScrollProgress";
import { SITE_URL } from "@/lib/site";

export const metadata: Metadata = {
  metadataBase: new URL(SITE_URL),
  title: {
    default: "Loadhold — the local guard for coding agents",
    template: "%s — Loadhold",
  },
  description:
    "Loadhold protects the prompt cache, swap, quota and project cost for people who run coding agents. Completely free and open source under GPLv3.",
  applicationName: "Loadhold",
  authors: [{ name: "Loadhold contributors" }],
  creator: "Loadhold",
  publisher: "Loadhold",
  category: "technology",
  keywords: [
    "macOS performance",
    "Claude Code memory",
    "coding agents",
    "agent watchdog",
    "Mac monitor",
    "Activity Monitor alternative",
  ],
  alternates: { canonical: "/" },
  openGraph: {
    type: "website",
    siteName: "Loadhold",
    title: "Loadhold — the local guard for coding agents",
    description:
      "Cache TTL countdown, idle/swap parking, orphan cleanup, quota pacing and invoice-ready chargeback. Completely free and open source.",
    url: "/",
    images: [{ url: "/img/og.png", width: 1200, height: 630, alt: "Loadhold" }],
  },
  twitter: {
    card: "summary_large_image",
    title: "Loadhold — the local guard for coding agents",
    description:
      "Completely free and open source under GPLv3. No account, no license server.",
    images: ["/img/og.png"],
  },
  icons: { icon: "/img/icon.png", apple: "/img/icon.png" },
  robots: { index: true, follow: true },
};

const jsonLd = {
  "@context": "https://schema.org",
  "@type": "SoftwareApplication",
  name: "Loadhold",
  applicationCategory: "UtilitiesApplication",
  operatingSystem: "macOS 26",
  softwareVersion: "1.0",
  description:
    "A local-first Mac performance guard for people who run coding agents: runaway detection, budgets, project cost and safe stop. Completely free and open source.",
  downloadUrl: `${SITE_URL}/download/`,
};

export default function RootLayout({ children }: { children: React.ReactNode }) {
  return (
    <html lang="en">
      <body>
        <a className="skip" href="#main">
          Skip to content
        </a>
        <ScrollProgress />
        <SiteHeader />
        {children}
        <SiteFooter />
        <noscript>
          <style>{`.reveal{opacity:1;transform:none}`}</style>
        </noscript>
        <script
          type="application/ld+json"
          dangerouslySetInnerHTML={{ __html: JSON.stringify(jsonLd) }}
        />
      </body>
    </html>
  );
}
