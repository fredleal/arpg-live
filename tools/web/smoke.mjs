// Opens the web build in a browser as a first-time visitor, once per test scene and screen shape, and takes a
// screenshot of each: wide ones in <screenshot-dir>, upright ones in <screenshot-dir>/upright.
// Fails if a scene does not show or if anything prints an error to the browser console.
// Usage: node smoke.mjs <build-dir> <scenes-dir> <screenshot-dir>
import { mkdirSync, rmSync } from "node:fs";
import { join, resolve } from "node:path";
import { HARMLESS_ERROR, launch, sceneQuery, serve, testScenes, waitForGame } from "./browser.mjs";

const SHAPES = [
  { folder: ".", viewport: { width: 1280, height: 720 } },
  { folder: "upright", viewport: { width: 720, height: 1280 } },
];
const [buildDir, scenesDir, screenshotDir] = process.argv.slice(2).map((path) => resolve(path));

// The start scene goes right after the game: the others are compared with it.
const others = testScenes(scenesDir);
const scenes = ["main", "start", ...others];
const server = await serve(buildDir);
const browser = await launch();

// Returns the screenshot of one scene in one screen shape, or throws if it does not show.
async function capture(scene, { folder, viewport }) {
  const logs = [];
  const errors = [];
  // A new context has no cache and no service worker.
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
    await page.goto(server.url + sceneQuery(scene));

    await waitForGame(page);
    await page.waitForTimeout(1_000);

    const image = await page.screenshot({ path: join(screenshotDir, folder, `${scene}.png`) });
    const colors = await page.evaluate(async (data) => {
      const picture = new Image();
      picture.src = `data:image/png;base64,${data}`;
      await picture.decode();
      const canvas = new OffscreenCanvas(picture.width, picture.height);
      const context = canvas.getContext("2d");
      context.drawImage(picture, 0, 0);
      return new Set(new Uint32Array(context.getImageData(0, 0, picture.width, picture.height).data.buffer)).size;
    }, image.toString("base64"));
    if (colors < 2) throw new Error("the game started but the screen is a single flat color");
    // A scene that fails to load leaves the game on the screen: only the console tells.
    if (errors.length > 0) throw new Error("the game printed errors to the browser console");
    return image;
  } catch (error) {
    throw new Error(`${scene} at ${viewport.width}x${viewport.height}: ${error.message}\n${logs.join("\n")}`);
  } finally {
    await context.close();
  }
}

let failure;
try {
  // Old screenshots would be posted as part of this build.
  rmSync(screenshotDir, { recursive: true, force: true });
  for (const shape of SHAPES) {
    mkdirSync(join(screenshotDir, shape.folder), { recursive: true });
    let start;
    for (const scene of scenes) {
      const image = await capture(scene, shape);
      if (scene === "start") start = image;
      // A name that the game does not know opens the start scene.
      if (others.includes(scene) && image.equals(start)) throw new Error(`${scene}: the start scene stayed on the screen`);
    }
  }
} catch (error) {
  failure = error.message;
}
await browser.close();
server.close();

if (failure) {
  console.error(`Web build did not boot: ${failure}`);
  process.exit(1);
}
console.log(`Web build booted. Screenshots of ${scenes.join(", ")} in ${screenshotDir}`);
