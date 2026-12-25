// Takes one still picture of each scene in each screen shape, to compare two versions. The build has the probe of
// `task measure`, which pauses the scene a fixed number of ticks after it opens (scripts/screens.sh).
// Usage: node screens.mjs <build-dir> <scenes-dir> <screenshot-dir>
import { mkdirSync } from "node:fs";
import { join, resolve } from "node:path";
import { openBuild, sceneQuery, SHAPES, testScenes } from "./build.mjs";

// What the probe prints once the scene is paused and drawn.
const PAUSED_LINE = "[log] METRICS ";
const SCENE_TIMEOUT_MS = 60_000;

const [buildDir, scenesDir, screenshotDir] = process.argv.slice(2).map((path) => resolve(path));
const site = await openBuild(buildDir);

async function capture(scene, { folder, viewport }) {
  const { page, context, logs } = await site.openPage(viewport, sceneQuery(scene));
  try {
    const deadline = performance.now() + SCENE_TIMEOUT_MS;
    while (!logs.some((line) => line.startsWith(PAUSED_LINE))) {
      if (performance.now() > deadline) throw new Error(`${scene}: the scene did not pause\n${logs.join("\n")}`);
      await page.waitForTimeout(50);
    }
    await page.screenshot({ path: join(screenshotDir, folder, `${scene}.png`) });
  } finally {
    await context.close();
  }
}

let failure;
try {
  for (const shape of SHAPES) {
    mkdirSync(join(screenshotDir, shape.folder), { recursive: true });
    for (const scene of ["main", "start", ...testScenes(scenesDir)]) await capture(scene, shape);
  }
} catch (error) {
  failure = error.message;
}
await site.close();
if (failure) {
  console.error(`Screenshots failed: ${failure}`);
  process.exit(1);
}
