// Takes one still picture of each scene in each screen shape, to compare two versions. The build has the probe of
// `task measure`, which pauses the scene a fixed number of ticks after it opens (scripts/screens.sh).
// Usage: node screens.mjs <build-dir> <scenes-dir> <screenshot-dir>
import { mkdirSync } from "node:fs";
import { join, resolve } from "node:path";
import { inBrowsers, sceneQuery, SHAPES, testScenes, waitForProbe } from "./build.mjs";

const [buildDir, scenesDir, screenshotDir] = process.argv.slice(2).map((path) => resolve(path));

async function capture({ scene, shape: { folder, viewport } }, site) {
  const { page, context, logs } = await site.openPage(viewport, sceneQuery(scene));
  try {
    await waitForProbe({ page, logs });
    await page.screenshot({ path: join(screenshotDir, folder, `${scene}.png`) });
  } catch (error) {
    throw new Error(`${scene}: ${error.message}\n${logs.join("\n")}`);
  } finally {
    await context.close();
  }
}

const scenes = ["main", "start", ...testScenes(scenesDir)];
for (const { folder } of SHAPES) mkdirSync(join(screenshotDir, folder), { recursive: true });
try {
  await inBrowsers(buildDir, SHAPES.flatMap((shape) => scenes.map((scene) => ({ scene, shape }))), capture);
} catch (error) {
  console.error(`Screenshots failed: ${error.message}`);
  process.exit(1);
}
