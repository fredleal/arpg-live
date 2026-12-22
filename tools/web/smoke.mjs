// Opens the web build in a browser as a first-time visitor and takes a screenshot.
// Usage: node smoke.mjs <build-dir> <screenshot.png>
import { createReadStream, existsSync, mkdirSync } from "node:fs";
import { createServer } from "node:http";
import { dirname, extname, join, resolve } from "node:path";
import { chromium } from "playwright";

const BOOT_TIMEOUT_MS = 30_000;
const TYPES = { ".html": "text/html", ".js": "text/javascript", ".wasm": "application/wasm", ".png": "image/png", ".json": "application/json" };

const [buildDir, screenshotPath] = process.argv.slice(2).map((path) => resolve(path));

// No COOP/COEP headers on purpose: GitHub Pages does not send them either (ADR 0011).
const server = createServer((request, response) => {
  const { pathname } = new URL(request.url, "http://localhost");
  const file = join(buildDir, pathname === "/" ? "index.html" : pathname);
  if (!existsSync(file)) return response.writeHead(404).end();
  response.writeHead(200, { "Content-Type": TYPES[extname(file)] ?? "application/octet-stream" });
  createReadStream(file).pipe(response);
});
await new Promise((ready) => server.listen(0, "127.0.0.1", ready));

const browser = await chromium.launch({ args: ["--use-angle=swiftshader", "--enable-unsafe-swiftshader"] });
const logs = [];
let failure;
try {
  const page = await browser.newPage({ viewport: { width: 1280, height: 720 } });
  page.on("console", (message) => logs.push(`[${message.type()}] ${message.text()}`));
  page.on("pageerror", (error) => logs.push(`[pageerror] ${error.message}`));
  await page.goto(`http://127.0.0.1:${server.address().port}/`);

  // Godot removes #status once the game has started.
  await page.waitForFunction(() => document.getElementById("canvas") && !document.getElementById("status"), null, { timeout: BOOT_TIMEOUT_MS });
  await page.waitForTimeout(1_000);

  mkdirSync(dirname(screenshotPath), { recursive: true });
  const image = (await page.screenshot({ path: screenshotPath })).toString("base64");
  const colors = await page.evaluate(async (data) => {
    const picture = new Image();
    picture.src = `data:image/png;base64,${data}`;
    await picture.decode();
    const canvas = new OffscreenCanvas(picture.width, picture.height);
    const context = canvas.getContext("2d");
    context.drawImage(picture, 0, 0);
    return new Set(new Uint32Array(context.getImageData(0, 0, picture.width, picture.height).data.buffer)).size;
  }, image);
  if (colors < 2) failure = "the game started but the screen is a single flat color";
} catch (error) {
  failure = error.message;
}
await browser.close();
server.close();

if (failure) {
  console.error(`Web build did not boot: ${failure}\n${logs.join("\n")}`);
  process.exit(1);
}
console.log(`Web build booted. Screenshot: ${screenshotPath}`);
