import { getStore } from "@netlify/blobs";

const STORE = "loadhold-downloads";
const EVENTS_KEY = "events";
const MAX_EVENTS = 200;

export default async (req, context) => {
  const store = getStore(STORE);
  const previous = (await store.get(EVENTS_KEY, { type: "json" })) || [];
  const total = Number(await store.get("total")) || 0;
  const nextTotal = total + 1;

  const event = {
    id: crypto.randomUUID(),
    at: new Date().toISOString(),
    country: context?.geo?.country?.code ?? null,
    referrer: (req.headers.get("referer") || "").slice(0, 300) || null,
    userAgent: (req.headers.get("user-agent") || "").slice(0, 300) || null,
  };

  await store.set("total", String(nextTotal));
  await store.setJSON(EVENTS_KEY, [event, ...previous].slice(0, MAX_EVENTS));

  const target = new URL("/download/Loadhold-1.0.dmg", req.url).toString();
  return new Response(null, {
    status: 302,
    headers: {
      Location: target,
      "Cache-Control": "no-store",
    },
  });
};

export const config = { path: "/api/download" };
