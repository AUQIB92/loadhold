import { getStore } from "@netlify/blobs";

const STORE = "loadhold-downloads";
const EVENTS_KEY = "events";
const MAX_EVENTS = 200;

// Real browsers only: previews, bots and prefetches should not inflate the
// count. GitHub also reports the raw asset downloads.
const BOT = /bot|crawler|spider|preview|facebookexternalhit|slack|discord|twitter|whatsapp|telegram|curl|wget|python|go-http|headless/i;

export default async (req, context) => {
  const headers = req.headers;
  const target = "https://github.com/AUQIB92/loadhold/releases/latest/download/Loadhold-1.0.dmg";

  if (req.method !== "GET") {
    return new Response(null, { status: 405, headers: { Allow: "GET" } });
  }

  const agent = headers.get("user-agent") || "";
  const prefetch =
    (headers.get("sec-purpose") || "").includes("prefetch") ||
    (headers.get("purpose") || "").includes("prefetch") ||
    (headers.get("x-purpose") || "").includes("preview");

  if (!prefetch && !BOT.test(agent)) {
    try {
      const store = getStore(STORE);
      const [previous, storedTotal] = await Promise.all([
        store.get(EVENTS_KEY, { type: "json" }),
        store.get("total"),
      ]);
      const total = Number(storedTotal) || 0;
      const event = {
        id: crypto.randomUUID(),
        at: new Date().toISOString(),
        country: context?.geo?.country?.code ?? null,
        referrer: (headers.get("referer") || "").slice(0, 300) || null,
        userAgent: agent.slice(0, 300) || null,
      };
      await store.set("total", String(total + 1));
      await store.setJSON(EVENTS_KEY, [event, ...(previous || [])].slice(0, MAX_EVENTS));
    } catch {
      // A failed counter must never block the download.
    }
  }

  return new Response(null, {
    status: 302,
    headers: {
      Location: target,
      "Cache-Control": "no-store",
    },
  });
};

export const config = { path: "/api/download" };
