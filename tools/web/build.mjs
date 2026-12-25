// Serves the web build and opens it in a headless browser without a GPU. Shared by smoke.mjs, replay-gif.mjs,
// screens.mjs and measure.mjs.
import { createReadStream, existsSync, readdirSync } from "node:fs";
import { createServer } from "node:http";
import { extname, join } from "node:path";
import { chromium } from "playwright";

const BOOT_TIMEOUT_MS = 30_000;
// Printed on every first visit: the page and Godot both register the service worker (ADR 0011).
const HARMLESS_ERROR = "Error while registering service worker: Error: Service worker already exists.";
// What the probe of `task measure` prints once the scene is paused and drawn, before its numbers.
const PROBE_LINE = "[log] METRICS ";
const PROBE_TIMEOUT_MS = 60_000;
const TYPES = { ".html": "text/html", ".js": "text/javascript", ".wasm": "application/wasm", ".png": "image/png", ".json": "application/json" };

// The screen shapes every scene is seen in (ADR 0016), and the folder of their screenshots.
export const SHAPES = [
  { name: "wide", folder: ".", viewport: { width: 1280, height: 720 } },
  { name: "upright", folder: "upright", viewport: { width: 720, height: 1280 } },
];

// The test scenes without the start scene.
export const testScenes = (scenesDir) =>
  readdirSync(scenesDir)
    .filter((file) => file.endsWith(".tscn") && file !== "start.tscn")
    .map((file) => file.slice(0, -".tscn".length))
    .sort();

// "main" is the game: the address without `?scene=`.
export const sceneQuery = (scene) => (scene === "main" ? "" : `?scene=${encodeURIComponent(scene)}`);

// Godot removes #status once the game has started.
export const waitForStart = (page) =>
  page.waitForFunction(() => document.getElementById("canvas") && !document.getElementById("status"), null, { timeout: BOOT_TIMEOUT_MS });

// The numbers of the probe. They can be there before the page counts as started.
export async function waitForProbe({ page, logs }) {
  const deadline = performance.now() + PROBE_TIMEOUT_MS;
  let line;
  while (!(line = logs.find((text) => text.startsWith(PROBE_LINE)))) {
    if (performance.now() > deadline) throw new Error("the probe printed no numbers");
    await page.waitForTimeout(50);
  }
  return JSON.parse(line.slice(PROBE_LINE.length));
}

// Runs `work(item, site)` on every item in several browsers at the same time. The first error stops all of them.
export async function inBrowsers(buildDir, items, work, browsers = Number(process.env.BROWSERS ?? 2)) {
  const waiting = [...items];
  const sites = await Promise.all(Array.from({ length: browsers }, () => openBuild(buildDir)));
  try {
    await Promise.all(sites.map(async (site) => {
      while (waiting.length > 0) await work(waiting.shift(), site);
    }));
  } finally {
    waiting.length = 0;
    await Promise.all(sites.map((site) => site.close()));
  }
}

export async function openBuild(buildDir) {
  // What a check does to the network: it gets the path, and answers with an HTTP status to fail with, "down" to
  // drop the connection, or nothing to serve the file. It can also return a promise, to hold the file back.
  let network = () => undefined;
  // No COOP/COEP headers on purpose: GitHub Pages does not send them either (ADR 0011).
  const server = createServer(async (request, response) => {
    const { pathname } = new URL(request.url, "http://localhost");
    const fault = await network(pathname);
    if (fault === "down") return request.socket.destroy();
    if (fault) return response.writeHead(fault).end();
    const file = join(buildDir, pathname === "/" ? "index.html" : pathname);
    if (!existsSync(file)) return response.writeHead(404).end();
    response.writeHead(200, { "Content-Type": TYPES[extname(file)] ?? "application/octet-stream" });
    createReadStream(file).pipe(response);
  });
  await new Promise((ready) => server.listen(0, "127.0.0.1", ready));
  const browser = await chromium.launch({ args: ["--use-angle=swiftshader", "--enable-unsafe-swiftshader"] });

  // A page at `query`, as a first-time visitor: a new context has no cache and no service worker.
  // `errors` and `logs` keep growing with what the page prints. Close `context` when done.
  async function loadPage(viewport, query) {
    const logs = [];
    const errors = [];
    const context = await browser.newContext({ viewport });
    const page = await context.newPage();
    page.on("console", (message) => {
      logs.push(`[${message.type()}] ${message.text()}`);
      if (message.type() === "error" && !message.text().startsWith(HARMLESS_ERROR)) errors.push(message.text());
    });
    page.on("pageerror", (error) => {
      logs.push(`[pageerror] ${error.message}`);
      errors.push(error.message);
    });
    const url = `http://127.0.0.1:${server.address().port}/${query}`;
    await page.goto(url);
    return { page, context, logs, errors, url };
  }

  // A started game at `query`. `startMs` is the time from the address to the started game.
  async function openPage(viewport, query) {
    const before = performance.now();
    const game = await loadPage(viewport, query);
    try {
      await waitForStart(game.page);
      return { ...game, startMs: performance.now() - before };
    } catch (error) {
      await game.context.close();
      throw new Error(`${error.message}\n${game.logs.join("\n")}`);
    }
  }

  const setNetwork = (rule = () => undefined) => (network = rule);

  async function close() {
    await browser.close();
    server.close();
  }

  return { loadPage, openPage, setNetwork, close };
}
