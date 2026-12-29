// Opens the web build in a browser as a first-time visitor, once per test scene and screen shape, and takes a
// screenshot of each: wide ones in <screenshot-dir>, upright ones in <screenshot-dir>/upright.
// The scenes of `PORTUGUESE` are also opened in Portuguese, as <name>-pt.
// Fails if a scene does not show or if anything prints an error to the browser console.
// Without <browsers> it opens every scene in Chromium. With them, such as `firefox,webkit`, it opens only the
// game, the start scene and one fight in each, and saves the screenshots in <screenshot-dir>/<browser>.
// With <part>, such as `1/2`, it opens the first half of the scenes in Chromium, so that CI can share them out.
// Usage: node smoke.mjs <build-dir> <scenes-dir> <screenshot-dir> [browsers | part]
import { mkdirSync, rmSync } from "node:fs";
import { join, resolve } from "node:path";
import { openBuild, sceneQuery, SHAPES, testScenes } from "./build.mjs";

// The screens with most of the player's texts.
const PORTUGUESE = ["main", "hint_attack", "hint_dash", "hint_drink", "hint_exit", "hint_opened", "hint_skill", "hint_walk", "menu_classes", "menu_link", "menu_options", "menu_pause", "menu_seed", "menu_title", "power_ups", "prototype_end"];

const FIGHT = "melee";

const [buildDir, scenesDir, screenshotDir] = process.argv.slice(2, 5).map((path) => resolve(path));
const [part, parts] = process.argv[5]?.match(/^(\d+)\/(\d+)$/)?.slice(1).map(Number) ?? [1, 1];
const browsers = process.argv[5]?.includes("/") ? undefined : process.argv[5]?.split(",");
if (part < 1 || part > parts) throw new Error(`There is no part ${part} of ${parts}`);
const ofThisPart = (_, index) => index % parts === part - 1;

// The start scene goes first in every part: the others are compared with it.
const others = browsers ? [FIGHT] : testScenes(scenesDir);
const portuguese = PORTUGUESE.map((scene) => ({ name: `${scene}-pt`, query: `${sceneQuery(scene) || "?"}&lang=pt` }));
const scenes = [
  { name: "start", query: sceneQuery("start") },
  ...[...["main", ...others].map((name) => ({ name, query: sceneQuery(name) })), ...(browsers ? [] : portuguese)].filter(ofThisPart),
];
const names = scenes.map(({ name }) => name).join(", ");

// Returns the screenshot of one scene in one screen shape, or throws if it does not show.
async function capture(site, { name, query }, folder, viewport) {
  const { page, logs, errors, context } = await site.openPage(viewport, query).catch((error) => {
    throw new Error(`${name} at ${viewport.width}x${viewport.height}: ${error.message}`);
  });
  try {
    await page.waitForTimeout(1_000);

    const image = await page.screenshot({ path: join(folder, `${name}.png`) });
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

// Every scene in every screen shape, in one browser. Throws at the first one that does not show.
async function smoke(engine, folder) {
  const site = await openBuild(buildDir, engine);
  try {
    for (const shape of SHAPES) {
      mkdirSync(join(folder, shape.folder), { recursive: true });
      let start;
      for (const scene of scenes) {
        const image = await capture(site, scene, join(folder, shape.folder), shape.viewport);
        if (scene.name === "start") start = image;
        // A name that the game does not know opens the start scene.
        if (others.includes(scene.name) && image.equals(start)) throw new Error(`${scene.name}: the start scene stayed on the screen`);
      }
    }
  } finally {
    await site.close();
  }
}

// Old screenshots would be posted as part of this build.
rmSync(screenshotDir, { recursive: true, force: true });
let failed = false;
// One browser that fails does not hide what the next one does.
for (const engine of browsers ?? ["chromium"]) {
  const before = performance.now();
  try {
    await smoke(engine, browsers ? join(screenshotDir, engine) : screenshotDir);
    console.log(`Web build booted in ${engine} in ${Math.round((performance.now() - before) / 1000)} s: ${names}`);
  } catch (error) {
    failed = true;
    console.error(`Web build did not boot in ${engine}: ${error.message}`);
  }
}
if (failed) process.exit(1);
console.log(`Screenshots in ${screenshotDir}`);
