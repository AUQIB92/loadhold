import type { NextConfig } from "next";

// Netlify builds run as a static export even if the plugin forgets to set
// STATIC_EXPORT, so the deploy always publishes plain HTML from out/.
const isStaticExport =
  process.env.STATIC_EXPORT === "1" || process.env.NETLIFY === "true";

const nextConfig: NextConfig = {
  reactStrictMode: true,
  devIndicators: false,
  agentRules: false,
  ...(isStaticExport
    ? {
        output: "export" as const,
        trailingSlash: true,
        images: { unoptimized: true },
      }
    : {}),
};

export default nextConfig;
