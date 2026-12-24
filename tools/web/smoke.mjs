// Opens the web build in a browser as a first-time visitor, once per test scene and screen shape, and takes a
// screenshot of each: wide ones in <screenshot-dir>, upright ones in <screenshot-dir>/upright.
// Fails if a scene does not show or if anything prints an error to the browser console.
// Usage: node smoke.mjs <build-dir> <scenes-dir> <screenshot-dir>
import { mkdirSync, readdirSync, rmSync } from "node:fs";
import { join, resolve } from "node:path";
import { openBuild } from "./build.mjs";

const SHAPES = [
  { folder: ".", viewport: { width: 1280, height: 720 } },
  { folder: "upright", viewport: { width: 720, height: 1280 } },
];

const [buildDir, scenesDir, screenshotDir] = process.argv.slice(2).map((path) => resolve(path));

// "main" is the address without `?scene=`. The start scene goes next: the others are compared with it.
const others = readdirSync(scenesDir)
  .filter((file) => file.endsWith(".tscn") && file !== "start.tscn")
  .map((file) => file.slice(0, -".tscn".length))
  .sort();
const scenes = ["main", "start", ...others];

const site = await openBuild(buildDir);

// Returns the screenshot of one scene in one screen shape, or throws if it does not show.
async function capture(scene, { folder, viewport }) {
  let opened;
  try {
    opened = await site.openPage(viewport, scene === "main" ? "" : `?scene=${encodeURIComponent(scene)}`);
    const { page, errors } = opened;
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
    // Without `opened`, the game did not start, and the message already has what the page printed.
    const printed = opened ? `\n${opened.logs.join("\n")}` : "";
    throw new Error(`${scene} at ${viewport.width}x${viewport.height}: ${error.message}${printed}`);
  } finally {
    await opened?.context.close();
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
await site.close();

if (failure) {
  console.error(`Web build did not boot: ${failure}`);
  process.exit(1);
}
console.log(`Web build booted. Screenshots of ${scenes.join(", ")} in ${screenshotDir}`);
