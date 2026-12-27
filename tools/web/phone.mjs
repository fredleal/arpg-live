// Checks what makes the web build an app on a phone: the manifest and icons, the loading page, its message and
// button when the loading fails, that the game opens without the network after a first visit, and that the screen can be turned in a fight. Takes a
// screenshot of the loading page in each screen shape, next to those of smoke.mjs.
// Usage: node phone.mjs <build-dir> <screenshot-dir>
import { mkdirSync, readFileSync } from "node:fs";
import { join, resolve } from "node:path";
import { openBuild, waitForStart } from "./build.mjs";
import { checkTurns } from "./turn.mjs";

const SHAPES = [
  { folder: ".", viewport: { width: 1280, height: 720 } },
  { folder: "upright", viewport: { width: 720, height: 1280 } },
];
const NAME = "ARPG Live";
const FAILURES = [
  { query: "", button: "Try again", message: "The game could not load." },
  { query: "?lang=pt", button: "Tentar de novo", message: "O jogo não carregou." },
];
const TIMEOUT_MS = 30_000;
// The last and largest part of the game: the page is still loading while this one is held back or fails.
const GAME_FILE = ".pck";

const [buildDir, screenshotDir] = process.argv.slice(2).map((path) => resolve(path));

function expect(condition, message) {
  if (!condition) throw new Error(message);
}

// The width and height of a PNG are at fixed places of its header.
function pngSize(file) {
  const bytes = readFileSync(join(buildDir, file));
  return `${bytes.readUInt32BE(16)}x${bytes.readUInt32BE(20)}`;
}

function checkManifest() {
  const manifest = JSON.parse(readFileSync(join(buildDir, "index.manifest.json"), "utf8"));
  expect(manifest.name === NAME && manifest.short_name, "manifest: no name or short name");
  expect(manifest.theme_color && manifest.background_color, "manifest: no colors");
  expect(manifest.display === "fullscreen" && manifest.orientation === "any", "manifest: not full screen, wide or upright");
  for (const size of ["192x192", "512x512"]) {
    for (const purpose of ["any", "maskable"]) {
      const icon = manifest.icons.find((entry) => entry.sizes === size && entry.purpose === purpose);
      expect(icon && pngSize(icon.src) === size, `manifest: no ${purpose} icon of ${size}`);
    }
  }
  const page = readFileSync(join(buildDir, "index.html"), "utf8");
  const apple = page.match(/rel="apple-touch-icon" href="([^"]+)"/);
  expect(apple && pngSize(apple[1]) === "180x180", "page: no iOS icon of 180x180");
  // With it, the page would reach under the notch and the home bar.
  expect(!page.includes("viewport-fit=cover"), "page: it covers the unsafe area of the screen");
}

// Runs `read` on a new visit and adds what the page printed to an error.
async function visit(site, viewport, read, query = "") {
  const game = await site.loadPage(viewport, query);
  try {
    await read(game);
  } catch (error) {
    throw new Error(`${error.message}\n${game.logs.join("\n")}`);
  } finally {
    site.setNetwork();
    await game.context.close();
  }
}

async function checkLoadingPage(site, { folder, viewport }) {
  let release;
  const held = new Promise((resolve) => (release = resolve));
  site.setNetwork((path) => (path.endsWith(GAME_FILE) ? held : undefined));
  await visit(site, viewport, async ({ page, errors }) => {
    await page.waitForFunction(() => /[1-9]\d*%/.test(document.getElementById("status-percent")?.textContent), null, { timeout: TIMEOUT_MS });
    expect(await page.getByRole("heading", { name: NAME }).isVisible(), "the loading page does not show the name");
    await page.screenshot({ path: join(screenshotDir, folder, "loading.png") });
    release();
    await waitForStart(page);
    expect(errors.length === 0, "the game printed errors to the browser console");
  });
}

async function checkFailure(site, { query, button, message }) {
  site.setNetwork((path) => (path.endsWith(GAME_FILE) ? 503 : undefined));
  await visit(site, SHAPES[1].viewport, async ({ page }) => {
    const retry = page.getByRole("button", { name: button });
    await retry.waitFor({ timeout: TIMEOUT_MS });
    expect(await page.getByText(message).isVisible(), "a failure shows no plain message");
    site.setNetwork();
    await retry.click();
    await waitForStart(page);
  }, query);
}

async function checkOffline(site) {
  await visit(site, SHAPES[0].viewport, async ({ page, url, errors }) => {
    await waitForStart(page);
    // The game has started, so the service worker has had every file.
    site.setNetwork(() => "down");
    // The address a person types, and the one the installed app starts with.
    for (const address of [url, `${url}index.html`]) {
      await page.goto(address);
      await waitForStart(page);
    }
    expect(errors.length === 0, "the game printed errors to the browser console without the network");
  });
}

checkManifest();
const site = await openBuild(buildDir);
let failure;
try {
  for (const shape of SHAPES) {
    mkdirSync(join(screenshotDir, shape.folder), { recursive: true });
    await checkLoadingPage(site, shape);
  }
  for (const failurePage of FAILURES) await checkFailure(site, failurePage);
  await checkOffline(site);
  await checkTurns(site, join(screenshotDir, "turn"));
} catch (error) {
  failure = error.message;
}
await site.close();

if (failure) {
  console.error(`Phone check failed: ${failure}`);
  process.exit(1);
}
console.log("The web build works as an app: manifest, icons, loading page, retry, no network and turning the screen.");
