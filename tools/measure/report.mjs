// What changed between two files of `task measure`: the comment of a pull request and the README of the branch
// `metrics` (docs/metrics.md). Usage: node report.mjs comment <base.json> <head.json> [bench.json]
//                                     node report.mjs entry <metrics.json> <pull request> <branch>
//                                     node report.mjs readme <folder of entries>
//                                     node report.mjs charts <folder of entries> <folder for the SVG files>
import { existsSync, mkdirSync, readFileSync, readdirSync, writeFileSync } from "node:fs";
import { join } from "node:path";
import { fileURLToPath } from "node:url";
import { chart } from "./chart.mjs";

export const MARK_ABOVE = 0.05;
// The start time of the same game already differed by 7% between two runs.
const START_NOISE = 0.1;
const SHOWN = 20;
const CHARTED = 50;
// Not numbers of the version.
export const SKIPPED = /^(format|commit|date|modified|pull_request|branch|start_time\.(visits|comparable))$|\.spread$/;

// { "drawing.main.nodes": 28, ... }
export function flatten(value, prefix = "", into = {}) {
  for (const [key, child] of Object.entries(value)) {
    const name = prefix + key;
    if (typeof child === "object" && child !== null) flatten(child, `${name}.`, into);
    else into[name] = child;
  }
  return into;
}

export const ratio = (before, after) => (typeof before === "number" && before !== 0 ? after / before - 1 : null);

// A time differs a little on every run. Whether a time per tick is only noise is decided by `BenchStats`, and listed
// in the bench result as `noise`. The start time must differ by more than START_NOISE.
export function changed(name, before, after, noise = {}) {
  if (before[name] === after[name]) return false;
  if (before[name] === undefined || after[name] === undefined) return true;
  if (name === "start_time.median_ms") return Math.abs(ratio(before[name], after[name])) > START_NOISE;
  if (!name.startsWith("rules.") || !name.endsWith(".value")) return true;
  const [, size, measure] = name.split(".");
  return !noise[size]?.includes(measure);
}

export function difference(before, after) {
  if (before === undefined) return "new";
  if (after === undefined) return "gone";
  const change = ratio(before, after);
  if (change === null) return "changed";
  const text = `${change > 0 ? "+" : ""}${(change * 100).toFixed(1)}%`;
  return Math.abs(change) > MARK_ABOVE ? `⚠️ ${text}` : text;
}

export const shown = (value) => {
  if (value === undefined) return "-";
  if (typeof value !== "number") return value.slice(0, 12);
  return String(Number(value.toFixed(1)));
};

export const label = (name) => `\`${name.replace(/\.value$/, "")}\``;

// `bench` is the result of `task bench BASE=...`, which measures both versions in turns. When that failed, it has
// only the `noise` of the two separate runs.
export function inTurns(base, head, bench) {
  if (!bench?.base) return [base, head];
  return [{ ...base, rules: bench.base }, { ...head, rules: bench.current }];
}

export function comment(base, head, bench) {
  if (base.format !== head.format) {
    return `**Numbers:** not compared, because the base has format ${base.format} and this pull request ${head.format}.`;
  }
  const [before, after] = inTurns(base, head, bench).map((version) => flatten(version));
  const names = [...new Set([...Object.keys(after), ...Object.keys(before)])];
  const rows = names
    .filter((name) => !SKIPPED.test(name) && changed(name, before, after, bench?.noise))
    .map((name) => {
      return `| ${label(name)} | ${shown(before[name])} | ${shown(after[name])} | ${difference(before[name], after[name])} |`;
    });
  if (rows.length === 0) return "**Numbers:** no change from the base.";
  return ["**Numbers** that changed from the base (`docs/metrics.md`; ⚠️ is a change above 5%):", "",
    "| Number | Base | This PR | Change |", "| --- | --- | --- | --- |", ...rows].join("\n");
}

// The few numbers of the README, small enough for a phone. No times: each merge runs on another machine.
const COLUMNS = {
  "Download kB": (entry) => Math.round(entry.size?.gzip?.game / 100) / 10,
  "Draw calls": (entry) => entry.drawing?.main?.draw_calls,
  Nodes: (entry) => entry.drawing?.main?.nodes,
  "Code lines": ({ code }) => code?.lines?.rules + code?.lines?.core + code?.lines?.features,
};
const CHART_FILES = { "Download kB": "download", "Draw calls": "draw-calls", Nodes: "nodes", "Code lines": "code-lines" };

function cell(read, entry, previous) {
  const value = read(entry);
  if (!Number.isFinite(value)) return "-";
  const text = read === COLUMNS["Download kB"] ? value.toFixed(1) : String(value);
  if (!previous || !Number.isFinite(read(previous))) return text;
  return `${text}<br>${value === read(previous) ? "=" : difference(read(previous), value)}`;
}

const byNewest = (entries) => [...entries].sort((a, b) => Date.parse(b.date) - Date.parse(a.date));
const mergeName = (entry) => (entry.pull_request ? `#${entry.pull_request}` : entry.commit.slice(0, 7));

// `{ "nodes.svg": "<svg ...", ... }`, one per column of the README.
export function charts(entries) {
  const merges = byNewest(entries).filter((entry) => entry.branch === "develop").slice(0, CHARTED).reverse();
  return Object.fromEntries(Object.entries(COLUMNS).map(([title, read]) => {
    const points = merges.map((entry) => {
      return { value: read(entry), merge: mergeName(entry), date: entry.date.slice(5, 10), format: entry.format };
    });
    return [`${CHART_FILES[title]}.svg`, chart(title, points)];
  }));
}

const images = () => Object.entries(CHART_FILES).map(([title, file]) => {
  return `<img src="charts/${file}.svg" width="360" alt="${title} of every merge into develop">`;
});

export function readme(entries) {
  const newest = byNewest(entries);
  const rows = newest.slice(0, SHOWN).map((entry, index) => {
    const previous = newest.slice(index + 1).find((other) => other.branch === entry.branch && other.format === entry.format);
    const merge = entry.pull_request ? `#${entry.pull_request}` : `\`${entry.commit.slice(0, 7)}\``;
    const cells = Object.values(COLUMNS).map((read) => cell(read, entry, previous));
    return `| ${merge}<br>${entry.date.slice(5, 10)} ${entry.branch} | ${cells.join(" | ")} |`;
  });
  return ["# Numbers of every merge", "",
    ...images(), "",
    `Each chart has the last ${CHARTED} merges into develop, oldest on the left, with its biggest change marked.`, "",
    "The last 20 merges, newest first. Under each number is the change from the merge before it into the same branch;",
    "⚠️ marks a change above 5%. Download is the game without the engine, compressed; draw calls and nodes are of the",
    "game's first screen; code lines are the rules, the core and the features. CI writes this page: do not edit it.", "",
    `| Merge | ${Object.keys(COLUMNS).join(" | ")} |`, `| --- |${" ---: |".repeat(4)}`, ...rows, ""].join("\n");
}

export const json = (path) => JSON.parse(readFileSync(path, "utf8"));
const entriesIn = (folder) => readdirSync(folder).map((file) => json(join(folder, file)));

function writeCharts(folder, out) {
  mkdirSync(out, { recursive: true });
  const files = Object.entries(charts(entriesIn(folder)));
  for (const [name, svg] of files) writeFileSync(join(out, name), svg);
  // The names, for the script that saves them.
  return files.map(([name]) => name).join("\n");
}

const ACTIONS = {
  comment: (base, head, bench) => comment(json(base), json(head), bench && existsSync(bench) ? json(bench) : undefined),
  entry: (path, pull, branch) => JSON.stringify({ ...json(path), pull_request: Number(pull) || null, branch }, null, 2),
  readme: (folder) => readme(entriesIn(folder)),
  charts: writeCharts,
};

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  const [action, ...args] = process.argv.slice(2);
  console.log(ACTIONS[action](...args));
}
