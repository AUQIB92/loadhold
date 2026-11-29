import { getStore } from "@netlify/blobs";

const STORE = "loadhold-downloads";

export default async () => {
  const store = getStore(STORE);
  const total = Number(await store.get("total")) || 0;

  return new Response(JSON.stringify({ total }), {
    headers: {
      "Content-Type": "application/json",
      "Cache-Control": "no-store",
    },
  });
};

export const config = { path: "/api/download-count" };
