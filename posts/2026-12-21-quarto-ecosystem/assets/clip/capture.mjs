// Renders ad.html frame by frame to quarto-ecosystem.mp4 and writes the poster frame.
// A virtual clock drives the page: timers, requestAnimationFrame and CSS transitions
// all advance by exactly one frame between two screenshots, so no frame is dropped.
// Set PLAYWRIGHT_CORE to the entry file of playwright-core when it is not resolvable from here.
// Set CHROME_PATH to a Chromium-based browser.
import { createServer } from "node:http";
import { readFile } from "node:fs/promises";
import { spawn } from "node:child_process";
import { extname, join, dirname, normalize, sep } from "node:path";
import { fileURLToPath } from "node:url";

const FPS = 60;
const WIDTH = 2560;
const HEIGHT = 1440;
const SCALE = WIDTH / 1920;

const { chromium } = await import(process.env.PLAYWRIGHT_CORE ?? "playwright-core");
const here = dirname(fileURLToPath(import.meta.url));
const root = normalize(join(here, ".."));
const types = { ".html": "text/html", ".json": "application/json", ".svg": "image/svg+xml", ".png": "image/png" };
const server = createServer(async (req, res) => {
  try {
    const path = normalize(join(root, decodeURIComponent(new URL(req.url, "http://x").pathname)));
    if (!path.startsWith(root + sep)) throw new Error("outside root");
    res.setHeader("Content-Type", types[extname(path)] ?? "application/octet-stream");
    res.end(await readFile(path));
  } catch {
    res.statusCode = 404;
    res.end();
  }
});
await new Promise((ok) => server.listen(0, "127.0.0.1", ok));
const url = `http://127.0.0.1:${server.address().port}/clip/ad.html?capture`;

// Replaces the page clock before any page script runs.
function virtualClock() {
  let now = 0;
  const epoch = Date.now();
  let nextId = 1;
  const timers = new Map();
  let frames = [];
  const births = new WeakMap();
  performance.now = () => now;
  Date.now = () => epoch + now;
  window.setTimeout = (fn, ms = 0, ...args) => { const id = nextId++; timers.set(id, { at: now + Math.max(0, ms), fn: () => fn(...args) }); return id; };
  window.clearTimeout = (id) => timers.delete(id);
  window.requestAnimationFrame = (fn) => { const id = nextId++; frames.push({ id, fn }); return id; };
  window.cancelAnimationFrame = (id) => { frames = frames.filter((f) => f.id !== id); };
  // CSS transitions are Web Animations: hold each one and set its time from the virtual clock.
  const syncAnimations = () => {
    for (const a of document.getAnimations()) {
      if (!births.has(a)) { births.set(a, now); a.pause(); }
      a.currentTime = now - births.get(a);
    }
  };
  window.__advance = (ms) => {
    const end = now + ms;
    for (;;) {
      const due = [...timers.entries()].filter(([, t]) => t.at <= end).sort((a, b) => a[1].at - b[1].at)[0];
      if (!due) break;
      timers.delete(due[0]);
      now = Math.max(now, due[1].at);
      due[1].fn();
      syncAnimations();
    }
    now = end;
    const run = frames;
    frames = [];
    run.forEach((f) => f.fn(now));
    syncAnimations();
    return now;
  };
}

const browser = await chromium.launch({ executablePath: process.env.CHROME_PATH });
const page = await browser.newPage({ viewport: { width: 1920, height: 1080 }, deviceScaleFactor: SCALE });
await page.addInitScript(virtualClock);
await page.goto(url);
// Poll from Node: waitForFunction relies on page timers, which the virtual clock replaces.
for (let tries = 0; !(await page.evaluate(() => window.__clipReady === true)); tries++) {
  if (tries > 300) throw new Error("ad.html did not set window.__clipReady within 30 s");
  await new Promise((ok) => setTimeout(ok, 100));
}
const pace = await page.evaluate(() => window.__clipPace ?? 1);
const total = Math.round(28.2 * pace * FPS);
const posterFrame = Math.round(26.9 * pace * FPS);

// The frames are scaled down to 1920x1080 at CRF 22 to keep the MP4 near 4 MB: the render job
// commits _site through one GraphQL request (mcanouil/release-actions land, mode: push), which
// failed at 9.5 MB.
const ffmpeg = spawn("ffmpeg", ["-y", "-v", "error", "-f", "image2pipe", "-framerate", String(FPS), "-i", "-", "-an", "-vf", "scale=1920:1080:flags=lanczos", "-c:v", "libx264", "-preset", "slow", "-crf", "22", "-tune", "animation", "-pix_fmt", "yuv420p", "-movflags", "+faststart", join(here, "quarto-ecosystem.mp4")], { stdio: ["pipe", "inherit", "inherit"] });
const done = new Promise((ok, fail) => ffmpeg.on("close", (code) => (code === 0 ? ok() : fail(new Error(`ffmpeg exited with ${code}`)))));

for (let f = 0; f < total; f++) {
  if (f > 0) await page.evaluate((ms) => window.__advance(ms), 1000 / FPS);
  const shot = await page.screenshot({ type: "png" });
  if (!ffmpeg.stdin.write(shot)) await new Promise((ok) => ffmpeg.stdin.once("drain", ok));
  if (f === posterFrame) await page.screenshot({ path: join(here, "poster.png"), scale: "css" });
  if (f % (FPS * 5) === 0) console.log(`frame ${f} of ${total}`);
}
ffmpeg.stdin.end();
await done;
await browser.close();
server.close();
