// The measuring part of `task measure` (docs/metrics.md): reads the two web builds that scripts/measure.sh
// exports, the code and the result of `task bench`, and writes one JSON. A number that cannot be read is an error.
// Usage: node measure.mjs <measure-dir> <scenes-dir> <bench-result> <output>
import { execFileSync } from "node:child_process";
import { existsSync, readdirSync, readFileSync, writeFileSync } from "node:fs";
import { join, resolve } from "node:path";
import { gzipSync } from "node:zlib";
import { HARMLESS_ERROR, launch, sceneQuery, serve, testScenes, waitForGame } from "./browser.mjs";

const FORMAT = 1;
const VISITS = 5;
const VIEWPORT = { width: 1280, height: 720 };
const SCENE_TIMEOUT_MS = 60_000;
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

// Opens one address as a first-time visitor and gives the page to `read`. Any console error fails.
async function visit(browser, url, read) {
  const context = await browser.newContext({ viewport: VIEWPORT });
  const errors = [];
  try {
    const page = await context.newPage();
    page.on("console", (message) => {
      if (message.type() === "error" && !message.text().startsWith(HARMLESS_ERROR)) errors.push(message.text());
    });
    page.on("pageerror", (error) => errors.push(error.message));
    const result = await read(page, url);
    if (errors.length > 0) throw new Error(errors.join("\n"));
    return result;
  } catch (error) {
    throw new Error(`${url}: ${error.message}\n${errors.join("\n")}`);
  } finally {
    await context.close();
  }
}

// What the probe prints for one scene.
async function readFrame(page, url) {
  const line = page.waitForEvent("console", { predicate: (message) => message.text().startsWith("METRICS "), timeout: SCENE_TIMEOUT_MS });
  await page.goto(url);
  const numbers = JSON.parse((await line).text().slice("METRICS ".length));
  for (const name of ["objects", "draw_calls", "primitives", "nodes"]) positive(numbers[name], name);
  return numbers;
}

async function timeToStart(page, url) {
  const before = performance.now();
  await page.goto(url);
  await waitForGame(page);
  return performance.now() - before;
}

// Runs `read` with a browser and a server of one build.
async function withBuild(build, read) {
  const server = await serve(join(measureDir, build));
  const browser = await launch();
  try {
    return await read(browser, server.url);
  } finally {
    await browser.close();
    server.close();
  }
}

const drawing = () =>
  withBuild("probed", async (browser, url) => {
    const scenes = {};
    for (const scene of ["main", "start", ...testScenes(scenesDir)]) {
      scenes[scene] = await visit(browser, url + sceneQuery(scene), readFrame);
    }
    return scenes;
  });

const startTime = () =>
  withBuild("published", async (browser, url) => {
    const times = [];
    for (let i = 0; i < VISITS; i++) times.push(await visit(browser, url, timeToStart));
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
