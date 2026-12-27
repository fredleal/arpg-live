// Serves the web build and opens it in a headless browser without a GPU. Shared by smoke.mjs, replay-gif.mjs,
// screens.mjs and measure.mjs.
import { createReadStream, existsSync, readdirSync } from "node:fs";
import { createServer } from "node:http";
import { extname, join } from "node:path";
import * as playwright from "playwright";

// Firefox without a GPU usually needs 2 to 5 seconds, and sometimes 20.
const BOOT_TIMEOUT_MS = 60_000;
// Printed on every first visit: the page and Godot both register the service worker (ADR 0011).
const HARMLESS_ERROR = "Error while registering service worker: Error: Service worker already exists.";
// Firefox leaves the reason out. A worker that is really missing still fails: the game does not start without it.
const HARMLESS_IN_FIREFOX = "Error while registering service worker: Error";
const isHarmless = (text) => text.startsWith(HARMLESS_ERROR) || text === HARMLESS_IN_FIREFOX;
// How to tell each browser to draw WebGL on a machine without a GPU. WebKit does it by itself.
const WITHOUT_GPU = {
  chromium: { args: ["--use-angle=swiftshader", "--enable-unsafe-swiftshader"] },
  firefox: { firefoxUserPrefs: { "webgl.force-enabled": true } },
};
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

// Calls a function that a scene gave the page (`PageCalls` in the game) and waits until it has answered
// in `window[answer]`, once the new state is on the screen.
export async function callScene(page, name, args, answer, timeout) {
  await page.evaluate(([name, args, answer]) => {
    window[answer] = null;
    window[name](...args);
  }, [name, args, answer]);
  const state = await page.waitForFunction((answer) => window[answer], answer, { timeout });
  return JSON.parse(await state.jsonValue());
}

// `engine` is the browser that Playwright starts: chromium, firefox or webkit.
export async function openBuild(buildDir, engine = "chromium") {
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
  const browser = await playwright[engine].launch(WITHOUT_GPU[engine]);

  // A page at `query`, as a first-time visitor: a new context has no cache and no service worker.
  // `errors` and `logs` keep growing with what the page prints. Close `context` when done.
  // `device` adds what else a browser context can be, such as one with a touchscreen.
  async function loadPage(viewport, query, locale, device = {}) {
    const logs = [];
    const errors = [];
    const context = await browser.newContext({ viewport, locale, ...device });
    const page = await context.newPage();
    page.on("console", (message) => {
      logs.push(`[${message.type()}] ${message.text()}`);
      if (message.type() === "error" && !isHarmless(message.text())) errors.push(message.text());
    });
    page.on("pageerror", (error) => {
      logs.push(`[pageerror] ${error.message}`);
      errors.push(error.message);
    });
    const url = `http://127.0.0.1:${server.address().port}/${query}`;
    await page.goto(url);
    return { page, context, logs, errors, url };
  }

  // A started game at `query`. `startMs` is the time from the address to the started game. Without a `locale`
  // such as "en-US", the game gets the language of the computer.
  async function openPage(viewport, query, locale) {
    const before = performance.now();
    const game = await loadPage(viewport, query, locale);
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
