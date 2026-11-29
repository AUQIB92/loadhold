import fs from "node:fs";
import path from "node:path";
import Script from "next/script";

function readFragment() {
  const file = path.join(process.cwd(), "content", "rig-fragment.html");
  return fs.readFileSync(file, "utf8");
}

export default function LoadRig() {
  const fragment = readFragment();
  return (
    <>
      <div
        className="iso rig-embed"
        data-theme="light"
        dangerouslySetInnerHTML={{ __html: fragment }}
      />
      <Script src="/iso/rig.js" strategy="afterInteractive" />
    </>
  );
}
