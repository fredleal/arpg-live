// Serves the web build and opens it in a headless browser without a GPU. Shared by smoke.mjs, replay-gif.mjs,
// screens.mjs and measure.mjs.
import { createReadStream, existsSync, readdirSync } from "node:fs";
import { createServer } from "node:http";
import { extname, join } from "node:path";
import { chromium } from "playwright";

const BOOT_TIMEOUT_MS = 30_000;
// Printed on every first visit: the page and Godot both register the service worker (ADR 0011).
const HARMLESS_ERROR = "Error while registering service worker: Error: Service worker already exists.";
const TYPES = { ".html": "text/html", ".js": "text/javascript", ".wasm": "application/wasm", ".png": "image/png", ".json": "application/json" };

// The screen shapes every scene is seen in (ADR 0016), and the folder of their screenshots.
export const SHAPES = [
  { folder: ".", viewport: { width: 1280, height: 720 } },
  { folder: "upright", viewport: { width: 720, height: 1280 } },
];

// The test scenes without the start scene.
export const testScenes = (scenesDir) =>
  readdirSync(scenesDir)
    .filter((file) => file.endsWith(".tscn") && file !== "start.tscn")
    .map((file) => file.slice(0, -".tscn".length))
    .sort();

// "main" is the game: the address without `?scene=`.
export const sceneQuery = (scene) => (scene === "main" ? "" : `?scene=${encodeURIComponent(scene)}`);

export async function openBuild(buildDir) {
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

  // A started game at `query`. A new context has no cache and no service worker.
  // `errors` and `logs` keep growing with what the page prints. `startMs` is the time from the address to the
  // started game. Close `context` when done.
  async function openPage(viewport, query) {
    const logs = [];
    const errors = [];
    const context = await browser.newContext({ viewport });
    try {
      const page = await context.newPage();
      page.on("console", (message) => {
        logs.push(`[${message.type()}] ${message.text()}`);
        if (message.type() === "error" && !message.text().startsWith(HARMLESS_ERROR)) errors.push(message.text());
      });
      page.on("pageerror", (error) => {
        logs.push(`[pageerror] ${error.message}`);
        errors.push(error.message);
      });
      const before = performance.now();
      await page.goto(`http://127.0.0.1:${server.address().port}/${query}`);
      // Godot removes #status once the game has started.
      await page.waitForFunction(() => document.getElementById("canvas") && !document.getElementById("status"), null, { timeout: BOOT_TIMEOUT_MS });
      return { page, context, logs, errors, startMs: performance.now() - before };
    } catch (error) {
      await context.close();
      throw new Error(`${error.message}\n${logs.join("\n")}`);
    }
  }

  async function close() {
    await browser.close();
    server.close();
  }

  return { openPage, close };
}
