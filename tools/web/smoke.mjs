// Opens the web build in a browser as a first-time visitor, once per test scene and screen shape, and takes a
// screenshot of each: wide ones in <screenshot-dir>, upright ones in <screenshot-dir>/upright.
// The scenes of `PORTUGUESE` are also opened in Portuguese, as <name>-pt.
// Fails if a scene does not show or if anything prints an error to the browser console.
// Usage: node smoke.mjs <build-dir> <scenes-dir> <screenshot-dir>
import { mkdirSync, rmSync } from "node:fs";
import { join, resolve } from "node:path";
import { inBrowsers, sceneQuery, SHAPES, testScenes } from "./build.mjs";

// The screens with most of the player's texts.
const PORTUGUESE = ["main", "prototype_end"];

const [buildDir, scenesDir, screenshotDir] = process.argv.slice(2).map((path) => resolve(path));

// The start scene goes right after the game: the others are compared with it.
const others = testScenes(scenesDir);
const portuguese = PORTUGUESE.map((scene) => ({ name: `${scene}-pt`, query: `${sceneQuery(scene) || "?"}&lang=pt` }));
const scenes = [...["main", "start", ...others].map((name) => ({ name, query: sceneQuery(name) })), ...portuguese];

// Returns the screenshot of one scene in one screen shape, or throws if it does not show.
async function capture(site, { name, query }, { folder, viewport }) {
  const { page, logs, errors, context } = await site.openPage(viewport, query);
  try {
    await page.waitForTimeout(1_000);

    const image = await page.screenshot({ path: join(screenshotDir, folder, `${name}.png`) });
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
    throw new Error(`${name} at ${viewport.width}x${viewport.height}: ${error.message}\n${logs.join("\n")}`);
  } finally {
    await context.close();
  }
}

try {
  // Old screenshots would be posted as part of this build.
  rmSync(screenshotDir, { recursive: true, force: true });
  for (const { folder } of SHAPES) mkdirSync(join(screenshotDir, folder), { recursive: true });
  const captures = SHAPES.flatMap((shape) => scenes.map((scene) => ({ scene, shape })));
  const images = new Map();
  await inBrowsers(buildDir, captures, async ({ scene, shape }, site) => {
    images.set(`${scene.name} ${shape.name}`, await capture(site, scene, shape));
  });
  // A name that the game does not know opens the start scene.
  for (const name of others) {
    for (const shape of SHAPES) {
      if (images.get(`${name} ${shape.name}`).equals(images.get(`start ${shape.name}`))) throw new Error(`${name}: the start scene stayed on the screen`);
    }
  }
} catch (error) {
  console.error(`Web build did not boot: ${error.message}`);
  process.exit(1);
}
console.log(`Web build booted. Screenshots of ${scenes.map(({ name }) => name).join(", ")} in ${screenshotDir}`);
