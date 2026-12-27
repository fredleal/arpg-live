// The measuring part of `task measure` (docs/metrics.md): reads the two web builds that scripts/measure.sh
// exports, the code and the result of `task bench`, and writes one JSON. A number that cannot be read is an error.
// Usage: node measure.mjs <measure-dir> <scenes-dir> <bench-result> <output>
import { execFileSync } from "node:child_process";
import { existsSync, readdirSync, readFileSync, writeFileSync } from "node:fs";
import { join, resolve } from "node:path";
import { gzipSync } from "node:zlib";
import { openBuild, sceneQuery, testScenes, waitForProbe } from "./build.mjs";

const FORMAT = 1;
const VISITS = 5;
const VIEWPORT = { width: 1280, height: 720 };
// Same shape, so the game draws the same things, with a quarter of the pixels for a machine without a graphics card.
// At 320x180 the menus draw a little less.
const COUNTING_VIEWPORT = { width: 640, height: 360 };
// Counts do not depend on the speed of the machine, so two scenes can share it. Four were hardly faster.
const COUNTING_PAGES = 2;
const ENGINE_FILE = /\.wasm$|^index\.js$|\.worklet\.js$/;
const LINES = {
  rules: /^game\/sim\/.*\.gd$/,
  core: /^game\/core\/.*\.gd$/,
  features: /^game\/features\/.*\.gd$/,
  tests: /^game\/tests\/.*\.(gd|json)$/,
  scenes: /^game\/.*\.tscn$/,
  scripts: /^(scripts\/.*|tools\/.*\.(mjs|gd))$/,
  docs: /^docs\/.*\.md$/,
};

const [measureDir, scenesDir, benchResult, output] = process.argv.slice(2).map((path) => resolve(path));

const git = (...args) => execFileSync("git", args, { encoding: "utf8" }).trim();

function positive(value, name) {
  if (!Number.isFinite(value) || value <= 0) throw new Error(`Missing number: ${name} (read ${value})`);
  return value;
}

function sizes(buildDir) {
  const bytes = { raw: { engine: 0, game: 0 }, gzip: { engine: 0, game: 0 } };
  for (const file of readdirSync(buildDir)) {
    let content = readFileSync(join(buildDir, file));
    // The export writes the time and a random number here, which would change the compressed size.
    if (file === "index.service.worker.js") {
      content = Buffer.from(content.toString().replace(/(CACHE_VERSION = ')([^']*)/, (_, start, version) => start + version.replace(/\d/g, "0")));
    }
    const part = ENGINE_FILE.test(file) ? "engine" : "game";
    bytes.raw[part] += content.length;
    bytes.gzip[part] += gzipSync(content, { level: 9 }).length;
  }
  for (const [kind, parts] of Object.entries(bytes)) {
    for (const [part, value] of Object.entries(parts)) positive(value, `size.${kind}.${part}`);
  }
  return bytes;
}

// Opens one address as a first-time visitor and gives the started game to `read`. Any console error fails.
async function visit(site, viewport, query, read) {
  const { context, ...game } = await site.openPage(viewport, query);
  try {
    const result = await read(game);
    if (game.errors.length > 0) throw new Error("the game printed errors to the browser console");
    return result;
  } catch (error) {
    throw new Error(`${query || "the game"}: ${error.message}\n${game.logs.join("\n")}`);
  } finally {
    await context.close();
  }
}

// What the probe prints for one scene.
async function readFrame(game) {
  const numbers = await waitForProbe(game);
  for (const name of ["objects", "draw_calls", "primitives", "nodes"]) positive(numbers[name], name);
  return numbers;
}

// Runs `read` with the browser open on one of the two builds.
async function withBuild(build, read) {
  const site = await openBuild(join(measureDir, build));
  try {
    return await read(site);
  } finally {
    await site.close();
  }
}

const drawing = () =>
  withBuild("probed", async (site) => {
    const names = ["main", "start", ...testScenes(scenesDir)];
    const scenes = Object.fromEntries(names.map((scene) => [scene, null]));
    const countTheRest = async () => {
      for (let scene = names.shift(); scene; scene = names.shift()) {
        scenes[scene] = await visit(site, COUNTING_VIEWPORT, sceneQuery(scene), readFrame);
      }
    };
    await Promise.all(Array.from({ length: COUNTING_PAGES }, countTheRest));
    return scenes;
  });

const startTime = () =>
  withBuild("published", async (site) => {
    const times = [];
    for (let i = 0; i < VISITS; i++) times.push(await visit(site, VIEWPORT, "", ({ startMs }) => startMs));
    times.sort((a, b) => a - b);
    const median = positive(Math.round(times[Math.floor(VISITS / 2)]), "start_time.median_ms");
    return { median_ms: median, visits: VISITS, comparable: "same machine only" };
  });

function code() {
  const files = git("ls-files", "--cached", "--others", "--exclude-standard").split("\n").filter((file) => existsSync(file));
  const count = (pattern, regex) =>
    files.filter((file) => pattern.test(file)).reduce((sum, file) => sum + (readFileSync(file, "utf8").match(regex)?.length ?? 0), 0);
  const lines = {};
  for (const [area, pattern] of Object.entries(LINES)) lines[area] = positive(count(pattern, /\n/g), `code.lines.${area}`);
  const unitTests = positive(count(/^game\/tests\/unit\/.*\.gd$/, /^func test_/gm), "code.unit_tests");
  return { lines, unit_tests: unitTests };
}

function rules() {
  const { current } = JSON.parse(readFileSync(benchResult, "utf8"));
  if (!current || Object.keys(current).length === 0) throw new Error("Missing number: the result of task bench");
  for (const [size, entry] of Object.entries(current)) {
    positive(entry.average?.value, `rules.${size}.average`);
    positive(entry.p95?.value, `rules.${size}.p95`);
  }
  return current;
}

try {
  const metrics = {
    format: FORMAT,
    commit: git("rev-parse", "HEAD"),
    modified: git("status", "--porcelain") !== "",
    date: git("show", "-s", "--format=%cI", "HEAD"),
    size: sizes(join(measureDir, "published")),
    drawing: await drawing(),
    code: code(),
    rules: rules(),
    start_time: await startTime(),
  };
  writeFileSync(output, `${JSON.stringify(metrics, null, 2)}\n`);
  console.log(`Saved ${output}`);
} catch (error) {
  console.error(`task measure failed: ${error.message}`);
  process.exit(1);
}
