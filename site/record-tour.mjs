import http from "node:http";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { execFileSync } from "node:child_process";
import { chromium } from "playwright";

const ROOT = path.dirname(fileURLToPath(import.meta.url));
const PORT = 8092;
const TYPES = {
  ".html": "text/html; charset=utf-8", ".css": "text/css; charset=utf-8",
  ".js": "text/javascript; charset=utf-8", ".webp": "image/webp", ".png": "image/png",
  ".mp4": "video/mp4", ".dmg": "application/octet-stream", ".xml": "application/xml",
  ".txt": "text/plain; charset=utf-8"
};

const server = http.createServer((req, res) => {
  const clean = decodeURIComponent(req.url.split("?")[0]);
  let file = path.join(ROOT, clean === "/" ? "index.html" : clean);
  if (!file.startsWith(ROOT)) { res.writeHead(403); res.end(); return; }
  if (!fs.existsSync(file) || fs.statSync(file).isDirectory()) { res.writeHead(404); res.end("not found"); return; }
  res.writeHead(200, { "content-type": TYPES[path.extname(file)] || "application/octet-stream" });
  fs.createReadStream(file).pipe(res);
});

await new Promise(r => server.listen(PORT, r));
console.log("serving", ROOT);

const videoDir = path.join(ROOT, ".video");
fs.rmSync(videoDir, { recursive: true, force: true });
fs.mkdirSync(videoDir, { recursive: true });
fs.mkdirSync(path.join(ROOT, "assets/video"), { recursive: true });

const browser = await chromium.launch({ channel: "chrome" });
const context = await browser.newContext({
  viewport: { width: 1440, height: 900 },
  deviceScaleFactor: 1,
  recordVideo: { dir: videoDir, size: { width: 1440, height: 900 } }
});
const page = await context.newPage();
await page.goto(`http://127.0.0.1:${PORT}/tour.html`, { waitUntil: "networkidle" });
console.log("recording tour…");
await page.waitForTimeout(53500);
const video = page.video();
await page.close();
await context.close();
await browser.close();
const webm = await video.path();
console.log("webm", webm);

const mp4 = path.join(ROOT, "assets/video/loadhold-tour.mp4");
execFileSync("ffmpeg", ["-y", "-loglevel", "error", "-i", webm, "-c:v", "libx264", "-preset", "medium", "-crf", "21", "-pix_fmt", "yuv420p", "-movflags", "+faststart", mp4]);
const poster = path.join(ROOT, "assets/img/demo-poster.png");
execFileSync("ffmpeg", ["-y", "-loglevel", "error", "-ss", "8", "-i", mp4, "-frames:v", "1", poster]);
execFileSync("cwebp", ["-quiet", "-q", "84", poster, "-o", path.join(ROOT, "assets/img/demo-poster.webp")]);
fs.rmSync(poster);

// Social card
const b2 = await chromium.launch({ channel: "chrome" });
const og = await b2.newPage({ viewport: { width: 1200, height: 630 }, deviceScaleFactor: 1 });
await og.goto(`http://127.0.0.1:${PORT}/og.html`, { waitUntil: "networkidle" });
await og.waitForTimeout(300);
await og.screenshot({ path: path.join(ROOT, "assets/img/og.png") });
await b2.close();

console.log("wrote", mp4);
server.close();
