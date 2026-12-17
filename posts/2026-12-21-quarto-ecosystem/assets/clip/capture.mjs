// Records ad.html to quarto-ecosystem.mp4 and writes the poster frame.
// shashin caps a video at 15 s and 2 MB, so this clip uses Playwright and ffmpeg directly.
// Set PLAYWRIGHT_CORE to the entry file of playwright-core when it is not resolvable from here.
// Set CHROME_PATH to a Chromium-based browser.
import { createServer } from "node:http";
import { readFile, mkdtemp, readdir, rename, rm } from "node:fs/promises";
import { execFileSync } from "node:child_process";
import { tmpdir } from "node:os";
import { extname, join, dirname, normalize } from "node:path";
import { fileURLToPath } from "node:url";

const { chromium } = await import(process.env.PLAYWRIGHT_CORE ?? "playwright-core");
const here = dirname(fileURLToPath(import.meta.url));
const root = normalize(join(here, ".."));
const post = normalize(join(here, "..", ".."));
const types = { ".html": "text/html", ".json": "application/json", ".svg": "image/svg+xml", ".png": "image/png" };
const server = createServer(async (req, res) => {
  try {
    const path = normalize(join(root, decodeURIComponent(new URL(req.url, "http://x").pathname)));
    if (!path.startsWith(root)) throw new Error("outside root");
    res.setHeader("Content-Type", types[extname(path)] ?? "application/octet-stream");
    res.end(await readFile(path));
  } catch {
    res.statusCode = 404;
    res.end();
  }
});
await new Promise((ok) => server.listen(0, "127.0.0.1", ok));
const url = `http://127.0.0.1:${server.address().port}/clip/ad.html?capture`;

const browser = await chromium.launch({ executablePath: process.env.CHROME_PATH, args: ["--autoplay-policy=no-user-gesture-required"] });
const dir = await mkdtemp(join(tmpdir(), "clip-"));
const context = await browser.newContext({ viewport: { width: 1920, height: 1080 }, recordVideo: { dir, size: { width: 1920, height: 1080 } } });
const page = await context.newPage();
const created = Date.now();
await page.goto(url);
await page.waitForFunction(() => window.__clipReady === true);
const started = await page.evaluate(() => window.__clipStartedAt);
const pace = await page.evaluate(() => window.__clipPace ?? 1);
await page.waitForTimeout(26900 * pace - (Date.now() - started));
await page.screenshot({ path: join(post, "featured.png") });
await page.waitForFunction(() => window.__clipDone === true, null, { timeout: 20000 });
await context.close();
await browser.close();
server.close();

const webm = join(dir, (await readdir(dir)).find((f) => f.endsWith(".webm")));
const offset = Math.max(0, (started - created) / 1000 - 0.1);
execFileSync("ffmpeg", ["-y", "-v", "error", "-ss", offset.toFixed(3), "-i", webm, "-t", (28.2 * pace).toFixed(2), "-an", "-vf", "fps=30,scale=1920:1080", "-c:v", "libx264", "-preset", "slow", "-crf", "20", "-pix_fmt", "yuv420p", "-movflags", "+faststart", join(here, "quarto-ecosystem.mp4")]);
await rm(dir, { recursive: true });
