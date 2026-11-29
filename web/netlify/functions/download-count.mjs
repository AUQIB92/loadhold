import { getStore } from "@netlify/blobs";

const STORE = "loadhold-downloads";

// Public, read-only count. No event data, no IPs, no user agents.
export default async () => {
  let total = 0;
  try {
    const store = getStore(STORE);
    total = Number(await store.get("total")) || 0;
  } catch {
    total = 0;
  }

  return new Response(JSON.stringify({ total }), {
    headers: {
      "Content-Type": "application/json",
      // The counter may be up to a minute stale; that is fine and keeps the
      // function from running on every page view.
      "Cache-Control": "public, max-age=60",
    },
  });
};

export const config = { path: "/api/download-count" };
