// Draws the film of a run with the film scene of the web build, wide and upright (docs/film.md). One picture per
// few ticks of the run, so that the speed of the machine changes nothing. Needs ffmpeg.
// Usage: node film.mjs <build-dir> <plan.json> <output-dir>
import { execFileSync } from "node:child_process";
import { mkdirSync, mkdtempSync, readFileSync, rmSync, statSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";
import { callScene, openBuild } from "./build.mjs";

const SHAPES = [
  { name: "wide", viewport: { width: 854, height: 480 } },
  { name: "upright", viewport: { width: 480, height: 854 } },
];
const PICTURES_PER_SECOND = 12;
const TICKS_PER_PICTURE = 60 / PICTURES_PER_SECOND;
// The last picture stays, so that the numbers of the run can be read before the film begins again.
const LAST_PICTURE_SECONDS = 3;
const QUALITY = 55;
const MAX_BYTES = 10_000_000;
// Opening a floor and skipping most of it take far longer than one picture.
const STEP_TIMEOUT_MS = 180_000;

const [buildDir, planPath, outputDir] = process.argv.slice(2);
const plan = JSON.parse(readFileSync(planPath, "utf8"));

const call = (page, name, args) => callScene(page, name, args, "filmState", STEP_TIMEOUT_MS);

// Plays one floor to its end and takes the pictures of its cuts. Returns the hash it ended in.
async function playFloor(page, floor, picture) {
  const recording = plan.floors[floor - 1];
  let state = await call(page, "filmOpen", [floor, plan.seed, JSON.stringify(recording)]);
  let tick = 0;
  const goTo = async (to) => {
    state = await call(page, "filmStep", [to - tick]);
    tick = to;
  };
  for (const cut of plan.cuts.filter((each) => each.floor === floor)) {
    await goTo(Math.max(tick, Math.min(cut.from, recording.ticks)));
    // A cut may end after the run: the last to die is then seen falling.
    while (tick < cut.to) {
      await goTo(tick + TICKS_PER_PICTURE);
      await picture();
    }
  }
  if (tick < recording.ticks) await goTo(recording.ticks);
  return state.hash;
}

async function takePictures(site, viewport, folder) {
  const { page, context, logs, errors } = await site.openPage(viewport, "?scene=film");
  let count = 0;
  const picture = () => page.screenshot({ path: join(folder, `${String(count++).padStart(5, "0")}.png`) });
  try {
    await page.waitForFunction(() => window.filmStep, null, { timeout: STEP_TIMEOUT_MS });
    for (let floor = 1; floor <= plan.floors.length; floor++) {
      const hash = await playFloor(page, floor, picture);
      const expected = plan.hashes[floor - 1];
      if (hash !== expected) throw new Error(`floor ${floor}: expected hash ${expected}, got ${hash}`);
    }
    if (errors.length > 0) throw new Error("the game printed errors to the browser console");
    return count;
  } catch (error) {
    throw new Error(`${error.message}\n${logs.join("\n")}`);
  } finally {
    await context.close();
  }
}

// An animated WebP: a README and a phone show it, and it is far smaller than a GIF.
function encode(folder, count, path) {
  const last = join(folder, `${String(count - 1).padStart(5, "0")}.png`);
  const hold = LAST_PICTURE_SECONDS * PICTURES_PER_SECOND;
  for (let extra = 0; extra < hold; extra++) {
    writeFileSync(join(folder, `${String(count + extra).padStart(5, "0")}.png`), readFileSync(last));
  }
  execFileSync("ffmpeg", ["-v", "error", "-y", "-framerate", String(PICTURES_PER_SECOND), "-i", join(folder, "%05d.png"),
    "-c:v", "libwebp_anim", "-quality", String(QUALITY), "-compression_level", "6", "-loop", "0", path]);
}

async function draw(site, { name, viewport }) {
  const folder = mkdtempSync(join(tmpdir(), "film-"));
  const path = join(outputDir, `film-${name}.webp`);
  try {
    const count = await takePictures(site, viewport, folder);
    encode(folder, count, path);
    const { size } = statSync(path);
    if (size > MAX_BYTES) throw new Error(`${path} has ${size} bytes, the limit is ${MAX_BYTES}`);
    console.log(`${path}: ${(count / PICTURES_PER_SECOND).toFixed(1)} s, ${size} bytes`);
  } finally {
    rmSync(folder, { recursive: true, force: true });
  }
}

mkdirSync(outputDir, { recursive: true });
const site = await openBuild(resolve(buildDir));
let failure;
try {
  for (const shape of SHAPES) await draw(site, shape);
} catch (error) {
  failure = error.message;
}
await site.close();
if (failure) {
  console.error(`Film failed: ${failure}`);
  process.exit(1);
}
