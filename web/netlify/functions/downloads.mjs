import { getStore } from "@netlify/blobs";

const STORE = "loadhold-downloads";

export default async (req) => {
  const key = process.env.DOWNLOAD_STATS_KEY;
  const url = new URL(req.url);

  // Private by default: set DOWNLOAD_STATS_KEY in Netlify.
  if (!key || url.searchParams.get("key") !== key) {
    return new Response("Not found", { status: 404 });
  }

  const store = getStore(STORE);
  const total = Number(await store.get("total")) || 0;
  const events = (await store.get("events", { type: "json" })) || [];
  const limit = Math.min(Math.max(Number(url.searchParams.get("limit")) || 50, 1), 200);

  return new Response(
    JSON.stringify(
      {
        total,
        events: events.slice(0, limit),
      },
      null,
      2
    ),
    {
      headers: {
        "Content-Type": "application/json",
        "Cache-Control": "no-store",
      },
    }
  );
};

export const config = { path: "/api/downloads" };
