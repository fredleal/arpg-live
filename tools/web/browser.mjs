// What the browser tools share: a server for a web build, the browser, the list of scenes and the wait for the game.
import { createReadStream, existsSync, readdirSync } from "node:fs";
import { createServer } from "node:http";
import { extname, join } from "node:path";
import { chromium } from "playwright";

const BOOT_TIMEOUT_MS = 30_000;
const TYPES = { ".html": "text/html", ".js": "text/javascript", ".wasm": "application/wasm", ".png": "image/png", ".json": "application/json" };

// Printed on every first visit: the page and Godot both register the service worker (ADR 0011).
export const HARMLESS_ERROR = "Error while registering service worker: Error: Service worker already exists.";

// No COOP/COEP headers on purpose: GitHub Pages does not send them either (ADR 0011).
export async function serve(buildDir) {
  const server = createServer((request, response) => {
    const { pathname } = new URL(request.url, "http://localhost");
    const file = join(buildDir, pathname === "/" ? "index.html" : pathname);
    if (!existsSync(file)) return response.writeHead(404).end();
    response.writeHead(200, { "Content-Type": TYPES[extname(file)] ?? "application/octet-stream" });
    createReadStream(file).pipe(response);
  });
  await new Promise((ready) => server.listen(0, "127.0.0.1", ready));
  return { url: `http://127.0.0.1:${server.address().port}/`, close: () => server.close() };
}

export const launch = () => chromium.launch({ args: ["--use-angle=swiftshader", "--enable-unsafe-swiftshader"] });

// The test scenes without the start scene.
export const testScenes = (scenesDir) =>
  readdirSync(scenesDir)
    .filter((file) => file.endsWith(".tscn") && file !== "start.tscn")
    .map((file) => file.slice(0, -".tscn".length))
    .sort();

// "main" is the game: the address without `?scene=`.
export const sceneQuery = (scene) => (scene === "main" ? "" : `?scene=${encodeURIComponent(scene)}`);

// Godot removes #status once the game has started.
export const waitForGame = (page) =>
  page.waitForFunction(() => document.getElementById("canvas") && !document.getElementById("status"), null, { timeout: BOOT_TIMEOUT_MS });
