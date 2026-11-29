"use client";

import { useEffect, useState } from "react";

export default function DownloadCounter({ className = "" }: { className?: string }) {
  const [total, setTotal] = useState<number | null>(null);

  useEffect(() => {
    let active = true;
    fetch("/api/download-count", { cache: "no-store" })
      .then((response) => (response.ok ? response.json() : null))
      .then((data) => {
        if (active && typeof data?.total === "number") setTotal(data.total);
      })
      .catch(() => {});
    return () => {
      active = false;
    };
  }, []);

  if (total === null) {
    return <span className={className}>Free download</span>;
  }

  return (
    <span className={className} aria-live="polite">
      {total.toLocaleString()} download{total === 1 ? "" : "s"}
    </span>
  );
}
