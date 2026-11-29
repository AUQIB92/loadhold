import type { Metadata } from "next";
import "./globals.css";
import "./iso.css";
import SiteHeader from "@/components/SiteHeader";
import SiteFooter from "@/components/SiteFooter";
import ScrollProgress from "@/components/ScrollProgress";
import { ARWAA_URL, SITE_URL } from "@/lib/site";

export const metadata: Metadata = {
  metadataBase: new URL(SITE_URL),
  title: {
    default: "Loadhold — the local guard for coding agents",
    template: "%s — Loadhold by ArwaaLabs",
  },
  description:
    "Loadhold protects the prompt cache, swap, quota and project cost for people who run coding agents. Free for the first 100 users; request a copy at business@arwaalabs.com.",
  applicationName: "Loadhold",
  authors: [{ name: "ArwaaLabs", url: ARWAA_URL }],
  creator: "ArwaaLabs",
  publisher: "ArwaaLabs",
  category: "technology",
  keywords: [
    "macOS performance",
    "Claude Code memory",
    "coding agents",
    "agent watchdog",
    "Mac monitor",
    "Activity Monitor alternative",
    "ArwaaLabs",
  ],
  alternates: { canonical: "/" },
  openGraph: {
    type: "website",
    siteName: "Loadhold by ArwaaLabs",
    title: "Loadhold — the local guard for coding agents",
    description:
      "Cache TTL countdown, idle/swap parking, orphan cleanup, quota pacing and invoice-ready chargeback. Free for the first 100 users.",
    url: "/",
    images: [{ url: "/img/og.png", width: 1200, height: 630, alt: "Loadhold by ArwaaLabs" }],
  },
  twitter: {
    card: "summary_large_image",
    title: "Loadhold — the local guard for coding agents",
    description:
      "Free for the first 100 users. Request a copy at business@arwaalabs.com. No account, no license server.",
    images: ["/img/og.png"],
  },
  icons: { icon: "/img/icon.png", apple: "/img/icon.png" },
  robots: { index: true, follow: true },
};

const jsonLd = {
  "@context": "https://schema.org",
  "@graph": [
    {
      "@type": "Organization",
      "@id": `${SITE_URL}/#arwaalabs`,
      name: "ArwaaLabs",
      url: ARWAA_URL,
      description:
        "An independent software studio building local-first tools for people who run AI on their own machines.",
    },
    {
      "@type": "SoftwareApplication",
      name: "Loadhold",
      applicationCategory: "UtilitiesApplication",
      operatingSystem: "macOS 26",
      softwareVersion: "1.0",
      publisher: { "@id": `${SITE_URL}/#arwaalabs` },
      description:
        "A local-first Mac performance guard for people who run coding agents: runaway detection, budgets, project cost and safe stop. Free for the first 100 users.",
      downloadUrl: `${SITE_URL}/download/`,
    },
  ],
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
