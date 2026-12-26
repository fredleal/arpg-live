// Fails when a pull request makes the rules or the drawing clearly heavier than its base (docs/metrics.md).
// Usage: node gate.mjs <base.json> <head.json> <bench.json> [file of docs/growth/ added by the pull request ...]
import { existsSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { SKIPPED, flatten, inTurns, json, label, shown } from "./report.mjs";

// `*` stands for any text, so that `drawing.*.draw_calls` is every scene.
const matches = (pattern, name) => {
  return new RegExp(`^${pattern.replace(/[.+?^${}()|[\]\\]/g, "\\$&").replaceAll("*", ".*")}$`).test(name);
};

// `{ "drawing.main.draw_calls": 9, "rules.50.average": 610, ... }`
const numbers = (version) => {
  const entries = Object.entries(flatten(version)).filter(([name]) => !SKIPPED.test(name));
  return Object.fromEntries(entries.map(([name, value]) => [name.replace(/\.value$/, ""), value]));
};

// The growth that is still allowed: a share of the base, but never less than `at_least`, for small numbers.
const room = (limit, before) => Math.max(limit.at_least, (before * limit.percent) / 100);
const percent = (share) => `+${(share * 100).toFixed(1)}%`;

function growths(before, after, limits) {
  return limits.flatMap((limit) => {
    return Object.keys(after)
      .filter((name) => matches(limit.metric, name) && after[name] - before[name] > room(limit, before[name]))
      .map((name) => ({ name, limit, before: before[name], after: after[name] }));
  });
}

function sentence({ name, limit, before, after }, hashes) {
  const change = before === 0 ? "" : ` (${percent(after / before - 1)})`;
  const allowed = before === 0 ? `+${limit.at_least}` : percent(room(limit, before) / before);
  const size = name.split(".")[1];
  const changed = name.startsWith("rules.") && hashes[0][size] !== hashes[1][size];
  const note = changed ? " The fight itself changed, so the two versions did not do the same work." : "";
  return `${label(name)} grew from ${shown(before)} to ${shown(after)}${change}, the limit is ${allowed}. ` +
    `Look at ${limit.look}.${note}`;
}

// The problems that no accepted growth can excuse.
function broken(after, limits, accepted) {
  const unused = limits.filter((limit) => !Object.keys(after).some((name) => matches(limit.metric, name)));
  return [
    ...unused.map((limit) => `The limit \`${limit.metric}\` matches no number. Fix \`tools/measure/limits.json\`.`),
    ...accepted.filter((each) => !each.reason?.trim()).map((each) => `\`${each.file}\` gives no reason.`),
  ];
}

const list = (title, lines) => (lines.length ? ["", title, "", ...lines.map((line) => `- ${line}`)] : []);

function report(failures, excused) {
  if (failures.length + excused.length === 0) return "**Speed gate:** nothing grew past its limit.";
  const help = "To accept a growth, add `docs/growth/<branch>.json` to the pull request (`docs/metrics.md`).";
  return [
    `**Speed gate:** ${failures.length ? "❌ failed" : "passed, with accepted growth"}.`,
    ...list("Past the limit:", failures),
    ...list("Accepted:", excused),
    ...(failures.length ? ["", help] : []),
  ].join("\n");
}

// `bench` is the result of `task bench BASE=...`, and `accepted` the files of `docs/growth/` that the pull request
// adds: `{ file, reason, metrics }`.
export function judge(base, head, { limits, bench, accepted = [] }) {
  if (base.format !== head.format) {
    return { failed: false, text: "**Speed gate:** not compared, because the two versions have another format." };
  }
  const versions = inTurns(base, head, bench);
  const [before, after] = versions.map(numbers);
  const hashes = versions.map((version) => {
    return Object.fromEntries(Object.entries(version.rules ?? {}).map(([size, entry]) => [size, entry.hash]));
  });
  const failures = broken(after, limits, accepted);
  const excused = [];
  for (const growth of growths(before, after, limits)) {
    const by = accepted.find((each) => each.metrics?.some((pattern) => matches(pattern, growth.name)));
    if (by?.reason?.trim()) excused.push(`${sentence(growth, hashes)} It is accepted in \`${by.file}\`: ${by.reason}`);
    else failures.push(sentence(growth, hashes));
  }
  return { failed: failures.length > 0, text: report(failures, excused) };
}

function main([base, head, bench, ...files]) {
  const { limits } = json(fileURLToPath(new URL("limits.json", import.meta.url)));
  const accepted = files.map((file) => ({ ...json(file), file }));
  const options = { limits, accepted, bench: existsSync(bench) ? json(bench) : undefined };
  const { failed, text } = judge(json(base), json(head), options);
  console.log(text);
  process.exitCode = failed ? 1 : 0;
}

if (process.argv[1] === fileURLToPath(import.meta.url)) main(process.argv.slice(2));
