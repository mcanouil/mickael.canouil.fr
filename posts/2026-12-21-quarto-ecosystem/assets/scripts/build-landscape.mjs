// Draw the landscape once in a browser and save it as static SVG, with a Markdown list of
// the same items for readers who do not use the picture.
// Usage: node build-landscape.mjs, from a folder where playwright-core is installed.
// The browser is $CHROME_PATH, or Brave in its default macOS location.
import fs from "node:fs";
import http from "node:http";
import path from "node:path";
import { createRequire } from "node:module";
import { fileURLToPath } from "node:url";

const here = path.dirname(fileURLToPath(import.meta.url));
const postDir = path.resolve(here, "..", "..");
const output = path.join(postDir, "assets", "landscape", "landscape.svg");
const listOutput = path.join(postDir, "assets", "landscape", "landscape-list.md");
const browserPath = process.env.CHROME_PATH ?? "/Applications/Brave Browser.app/Contents/MacOS/Brave Browser";

let chromium;
try {
  ({ chromium } = createRequire(path.join(process.cwd(), "package.json"))("playwright-core"));
} catch {
  console.error(`playwright-core is not installed in ${process.cwd()}. Run this script from a folder that has it (npm install playwright-core).`);
  process.exit(1);
}
if (!fs.existsSync(browserPath)) {
  console.error(`No browser at ${browserPath}. Set CHROME_PATH to a Chromium-based browser.`);
  process.exit(1);
}

const MIME = { ".html": "text/html", ".css": "text/css", ".json": "application/json", ".svg": "image/svg+xml" };
const server = http.createServer((req, res) => {
  const file = path.join(postDir, decodeURIComponent(new URL(req.url, "http://x").pathname));
  if (!file.startsWith(postDir + path.sep) || !fs.existsSync(file) || fs.statSync(file).isDirectory()) {
    res.writeHead(404).end();
    return;
  }
  res.writeHead(200, { "content-type": MIME[path.extname(file)] ?? "application/octet-stream" });
  fs.createReadStream(file).pipe(res);
});
await new Promise((resolve) => server.listen(0, "127.0.0.1", resolve));

const browser = await chromium.launch({ headless: true, executablePath: browserPath });
try {
  const page = await browser.newPage({ viewport: { width: 1600, height: 1000 } });
  await page.goto(`http://127.0.0.1:${server.address().port}/assets/landscape/generator.html`);
  await page.waitForFunction(() => document.body.dataset.ready || document.body.dataset.error, null, { timeout: 30000 });
  const error = await page.evaluate(() => document.body.dataset.error);
  if (error) throw new Error(`generator.html failed: ${error}`);
  const svg = await page.evaluate(() => new XMLSerializer().serializeToString(document.getElementById("ls-svg")));
  fs.writeFileSync(output, `${svg}\n`);
  console.log(`Wrote ${path.relative(process.cwd(), output)} (${(svg.length / 1024).toFixed(0)} KiB)`);
  const items = await page.evaluate(() =>
    [...document.querySelectorAll("#ls-hits a")].map((a) => ({ ...a.dataset, href: a.getAttribute("href") })),
  );
  const list = items.map(({ name, kind, text, href }) => {
    const label = href.replace(/^https:\/\//, "").replace(/\/$/, "");
    return `- **${name}** (${kind}): ${text} [${label}](${href}).`;
  });
  fs.writeFileSync(listOutput, `${list.join("\n")}\n`);
  console.log(`Wrote ${path.relative(process.cwd(), listOutput)} (${items.length} items)`);
} finally {
  await browser.close();
  server.close();
}
