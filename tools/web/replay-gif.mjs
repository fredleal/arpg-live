// Draws recordings to GIFs with the replay test scene of the web build, one picture per step of the run, so
// that the speed of the machine changes nothing. Fails if a run does not end in the hash of its `.hash` file.
// Usage: node replay-gif.mjs <build-dir> <output-dir> <recording.json>...
import { mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { basename, join, resolve } from "node:path";
import gifenc from "gifenc";
import { PNG } from "pngjs";
import { openBuild } from "./build.mjs";

const { GIFEncoder, quantize, applyPalette } = gifenc;
const VIEWPORT = { width: 480, height: 480 };
const TICKS_PER_SECOND = 60;
const FRAME_MS = 100;
// With the last picture held for a second, a GIF lasts at most 10 seconds. A longer run plays faster.
const MAX_STEPS = 89;
const LAST_FRAME_MS = 1_000;
const MAX_BYTES = 5_000_000;
const STEP_TIMEOUT_MS = 30_000;

const [buildDir, outputDir, ...recordings] = process.argv.slice(2);

// Calls the replay scene and waits until the new state is on the screen.
async function call(page, name, args) {
  await page.evaluate(([name, args]) => {
    window.replayState = null;
    window[name](...args);
  }, [name, args]);
  const answer = await page.waitForFunction(() => window.replayState, null, { timeout: STEP_TIMEOUT_MS });
  return JSON.parse(await answer.jsonValue());
}

async function screenshot(page) {
  return PNG.sync.read(await page.screenshot()).data;
}

// Returns the pictures of the whole run and the hash it ended in.
async function play(page, text) {
  await page.waitForFunction(() => window.replayStep, null, { timeout: STEP_TIMEOUT_MS });
  let state = await call(page, "replayOpen", [text]);
  const total = state.left;
  const steps = Math.min(Math.ceil(total / (TICKS_PER_SECOND * FRAME_MS / 1_000)), MAX_STEPS);
  const frames = [await screenshot(page)];
  for (let step = 1; step <= steps; step++) {
    const ticks = Math.round(total * step / steps) - (total - state.left);
    state = await call(page, "replayStep", [ticks, ticks / TICKS_PER_SECOND]);
    frames.push(await screenshot(page));
  }
  return { frames, hash: state.hash };
}

// One palette for all pictures, so that still parts do not flicker. It is taken from all of them: a hit flash
// shows only in the middle of a fight.
function encode(frames) {
  const palette = quantize(Buffer.concat(frames), 256);
  const gif = GIFEncoder();
  frames.forEach((frame, index) => {
    const delay = index === frames.length - 1 ? LAST_FRAME_MS : FRAME_MS;
    gif.writeFrame(applyPalette(frame, palette), VIEWPORT.width, VIEWPORT.height, { palette, delay });
  });
  gif.finish();
  return gif.bytes();
}

async function draw(site, path) {
  const name = basename(path, ".json");
  const expected = readFileSync(path.replace(/json$/, "hash"), "utf8").trim();
  const { page, context, logs, errors } = await site.openPage(VIEWPORT, "?scene=replay");
  try {
    const { frames, hash } = await play(page, readFileSync(path, "utf8"));
    if (errors.length > 0) throw new Error("the game printed errors to the browser console");
    if (hash !== expected) throw new Error(`expected hash ${expected}, got ${hash}`);
    const bytes = encode(frames);
    if (bytes.length > MAX_BYTES) throw new Error(`the GIF has ${bytes.length} bytes, the limit is ${MAX_BYTES}`);
    writeFileSync(join(outputDir, `${name}.gif`), bytes);
    writeFileSync(join(outputDir, `${name}.hash`), `${hash}\n`);
    console.log(`${name}.gif: ${frames.length} pictures, ${bytes.length} bytes, hash ${hash}`);
  } catch (error) {
    throw new Error(`${name}: ${error.message}\n${logs.join("\n")}`);
  } finally {
    await context.close();
  }
}

mkdirSync(outputDir, { recursive: true });
const site = await openBuild(resolve(buildDir));
let failure;
try {
  for (const path of recordings) await draw(site, path);
} catch (error) {
  failure = error.message;
}
await site.close();
if (failure) {
  console.error(`Replay GIF failed: ${failure}`);
  process.exit(1);
}
