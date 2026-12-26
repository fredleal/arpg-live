// Takes one still picture of each scene in each screen shape, to compare two versions. The build has the probe of
// `task measure`, which pauses the scene a fixed number of ticks after it opens (scripts/screens.sh).
// Usage: node screens.mjs <build-dir> <scenes-dir> <screenshot-dir> [wide | upright] [scene...]
import { mkdirSync } from "node:fs";
import { join, resolve } from "node:path";
import { openBuild, sceneQuery, SHAPES, testScenes, waitForProbe } from "./build.mjs";

const [buildDir, scenesDir, screenshotDir] = process.argv.slice(2, 5).map((path) => resolve(path));
const shapes = SHAPES.filter(({ name }) => !process.argv[5] || name === process.argv[5]);
const chosen = process.argv.slice(6);
if (shapes.length === 0) throw new Error(`Unknown screen shape: ${process.argv[5]}`);
const site = await openBuild(buildDir);

async function capture(scene, { folder, viewport }) {
  const { page, context, logs } = await site.openPage(viewport, sceneQuery(scene), "en-US");
  try {
    await waitForProbe({ page, logs });
    await page.screenshot({ path: join(screenshotDir, folder, `${scene}.png`) });
  } catch (error) {
    throw new Error(`${scene}: ${error.message}\n${logs.join("\n")}`);
  } finally {
    await context.close();
  }
}

let failure;
try {
  for (const shape of shapes) {
    mkdirSync(join(screenshotDir, shape.folder), { recursive: true });
    const scenes = chosen.length > 0 ? chosen : ["main", "start", ...testScenes(scenesDir)];
    for (const scene of scenes) await capture(scene, shape);
  }
} catch (error) {
  failure = error.message;
}
await site.close();
if (failure) {
  console.error(`Screenshots failed: ${failure}`);
  process.exit(1);
}
