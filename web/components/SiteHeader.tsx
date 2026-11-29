"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";
import { useEffect, useState } from "react";
import { NEW_PR_URL, STAR_URL } from "@/lib/site";

const links = [
  { label: "Guardrails", href: "/#guardrails" },
  { label: "How it works", href: "/#guard" },
  { label: "Instrument", href: "/#instrument" },
  { label: "Compare", href: "/#compare" },
  { label: "Free", href: "/pricing" },
  { label: "Source", href: "/source" },
  { label: "FAQ", href: "/#faq" },
];

export default function SiteHeader() {
  const [open, setOpen] = useState(false);
  const pathname = usePathname();

  useEffect(() => {
    setOpen(false);
  }, [pathname]);

  useEffect(() => {
    if (!open) return;
    const onKey = (event: KeyboardEvent) => {
      if (event.key === "Escape") setOpen(false);
    };
    window.addEventListener("keydown", onKey);
    return () => window.removeEventListener("keydown", onKey);
  }, [open]);

  return (
    <header className={`site-header${open ? " open" : ""}`}>
      <div className="shell nav">
        <Link className="brand" href="/" onClick={() => setOpen(false)}>
          <span className="brand-name">Loadhold</span>
        </Link>
        <nav className="nav-links" aria-label="Main">
          {links.map((link) => (
            <Link
              key={link.href}
              href={link.href}
              aria-current={pathname === link.href ? "page" : undefined}
            >
              {link.label}
            </Link>
          ))}
        </nav>
        <div className="nav-end">
          <a className="star-link" href={STAR_URL} target="_blank" rel="noreferrer">
            ★ Star
          </a>
          <Link className="btn small" href="/download">
            Download free <span className="arrow">→</span>
          </Link>
          <button
            className="menu-btn"
            type="button"
            aria-expanded={open}
            aria-controls="mobile-menu"
            onClick={() => setOpen((value) => !value)}
          >
            {open ? "Close" : "Menu"}
          </button>
        </div>
      </div>
      <nav className="mobile-menu" id="mobile-menu" aria-label="Mobile">
        {links.map((link) => (
          <Link key={link.href} href={link.href} onClick={() => setOpen(false)}>
            {link.label}
          </Link>
        ))}
        <a href={STAR_URL} target="_blank" rel="noreferrer" onClick={() => setOpen(false)}>
          ★ Star on GitHub
        </a>
        <a href={NEW_PR_URL} target="_blank" rel="noreferrer" onClick={() => setOpen(false)}>
          Open a pull request
        </a>
        <Link href="/download" onClick={() => setOpen(false)}>
          Download free
        </Link>
      </nav>
    </header>
  );
}
