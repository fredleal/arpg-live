// How much the times of one and the same commit differ, against the limits of the speed gate (docs/metrics.md).
// Usage: node noise.mjs <result of `task bench BASE=HEAD`> ...
import { fileURLToPath } from "node:url";
import { judge } from "./gate.mjs";
import { json, label } from "./report.mjs";

const percent = (share) => `${share < 0 ? "" : "+"}${(share * 100).toFixed(1)}%`;

// The largest growth of one time over the runs, and the growth that its limit allows for the smallest base.
function row(results, limit, size, measure) {
  const pairs = results.map((each) => [each.base[size][measure].value, each.current[size][measure].value]);
  const worst = Math.max(...pairs.map(([before, after]) => after / before - 1));
  const smallest = Math.min(...pairs.map(([before]) => before));
  const allowed = Math.max(limit.percent / 100, limit.at_least / smallest);
  return `| ${label(`rules.${size}.${measure}`)} | ${percent(worst)} | ${percent(allowed)} |`;
}

export function noise(results, limits) {
  const times = limits.filter((limit) => limit.metric.startsWith("rules."));
  const passed = results.filter(({ base, current }) => {
    return !judge({ format: 1, rules: base }, { format: 1, rules: current }, { limits: times }).failed;
  }).length;
  const rows = times.flatMap((limit) => {
    const measure = limit.metric.split(".").at(-1);
    return Object.keys(results[0].current).map((size) => row(results, limit, size, measure));
  });
  const text = [`**${passed} of ${results.length} runs passed** on the same commit.`, "",
    "| Time | Largest growth | Limit |", "| --- | --- | --- |", ...rows].join("\n");
  return { failed: passed !== results.length, text };
}

function main(files) {
  const { limits } = json(fileURLToPath(new URL("limits.json", import.meta.url)));
  const { failed, text } = noise(files.map(json), limits);
  console.log(text);
  process.exitCode = failed ? 1 : 0;
}

if (process.argv[1] === fileURLToPath(import.meta.url)) main(process.argv.slice(2));
