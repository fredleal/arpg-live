// The text of a release page (docs/release.md). Usage: node page.mjs <folder> <version> [<last version>]
// The folder has what scripts/release.sh collected: log.txt, and when there are numbers head.json, base.json,
// bench.json and the folder merges/ with the numbers of every merge since the last version.
import { existsSync, readFileSync, readdirSync } from "node:fs";
import { join } from "node:path";
import { fileURLToPath } from "node:url";
import { MARK_ABOVE, SKIPPED, changed, difference, flatten, ratio, shown } from "../measure/report.mjs";

const TYPES = {
  feat: "Features", fix: "Fixes", hotfix: "Hotfixes", perf: "Performance", refactor: "Refactoring", style: "Style",
  test: "Tests", docs: "Docs", chore: "Chores", other: "Other",
};
const NAMED = 3;
// Each merge runs on another machine, so only one job that measures both versions can compare these.
const TIMES = /^(rules\.[^.]+\.(average|p95)\.value|start_time\.median_ms)$/;

// `log` is one record per commit: \x1e, the subject, \x1f and the body.
export function pulls(log) {
  return log.split("\x1e").slice(1).flatMap((record) => {
    const [subject, body] = record.split("\x1f");
    const merge = subject.match(/^Merge pull request #(\d+) from (\S+)/);
    const squash = subject.match(/^(.*) \(#(\d+)\)$/);
    if (!merge && !squash) return [];
    // A release itself is not a change of the release.
    if (merge?.[2].endsWith("/develop")) return [];
    const full = merge ? body.trim().split("\n")[0] || merge[2] : squash[1];
    const typed = full.match(/^(\w+): (.*)$/);
    const type = typed && TYPES[typed[1]] ? typed[1] : "other";
    return [{ number: Number(merge ? merge[1] : squash[2]), type, title: type === "other" ? full : typed[2] }];
  });
}

function changes(log) {
  const all = pulls(log);
  if (all.length === 0) return ["No pull requests."];
  return Object.entries(TYPES).flatMap(([type, heading]) => {
    const lines = all.filter((pull) => pull.type === type).map((pull) => `- ${pull.title} (#${pull.number})`);
    return lines.length === 0 ? [] : [`### ${heading}`, "", ...lines, ""];
  });
}

const names = (numbers) => Object.keys(numbers).filter((name) => !SKIPPED.test(name));
const label = (name) => `\`${name.replace(/\.value$/, "")}\``;

function change(name, before, after) {
  if (before[name] === after[name]) return "=";
  if (TIMES.test(name) && !changed(name, before, after)) return "no measurable change";
  return difference(before[name], after[name]);
}

function table(before, after, previous, version) {
  if (!before) {
    const rows = names(after).map((name) => `| ${label(name)} | ${shown(after[name])} |`);
    return [`| Number | v${version} |`, "| --- | ---: |", ...rows];
  }
  const rows = names({ ...after, ...before }).map((name) =>
    `| ${label(name)} | ${shown(before[name])} | ${shown(after[name])} | ${change(name, before, after)} |`);
  return [`| Number | v${previous} | v${version} | Change |`, "| --- | ---: | ---: | ---: |", ...rows];
}

function large(name, before, after) {
  if (TIMES.test(name) || typeof after[name] !== "number" || before[name] === after[name]) return false;
  const part = ratio(before[name], after[name]);
  return part === null ? before[name] === 0 : Math.abs(part) > MARK_ABOVE;
}

// What each merge added to one number, the largest first. `points` are in the order of the merges.
function culprits(name, points) {
  return points.slice(1)
    .map((point, index) => ({ pull: point.pull, by: point.numbers[name] - points[index].numbers[name] }))
    .filter((step) => step.by)
    .sort((a, b) => Math.abs(b.by) - Math.abs(a.by))
    .slice(0, NAMED)
    .map((step) => `${step.pull} (${step.by > 0 ? "+" : ""}${shown(step.by)})`);
}

function attribution(base, head, entries) {
  const before = flatten(base);
  const after = flatten(head);
  // A merge into `main` only repeats what was merged into `develop`.
  const merges = entries.filter((entry) => entry.format === head.format && entry.branch !== "main")
    .sort((a, b) => Date.parse(a.date) - Date.parse(b.date))
    .map((entry) => ({
      pull: entry.pull_request ? `#${entry.pull_request}` : `\`${entry.commit.slice(0, 7)}\``,
      numbers: flatten(entry),
    }));
  const points = [{ numbers: before }, ...merges];
  const lines = names(after).filter((name) => large(name, before, after)).map((name) =>
    `- ${label(name)}: ${culprits(name, points).join(", ") || "no merge with numbers changed it"}`);
  return ["### Who changed the numbers", "",
    "For each number that changed more than 5%, the pull requests that changed it the most. Times are left out:",
    "each merge is measured on another machine. A merge without numbers counts in the next one that has them.", "",
    ...(lines.length > 0 ? lines : ["No other number changed more than 5%."])];
}

function numbers({ version, previous, base, head, bench, entries }) {
  if (!head) return [`No numbers: v${version} is older than \`task measure\`.`];
  const comparable = base && base.format === head.format;
  const rules = comparable && bench?.base;
  const before = comparable ? { ...base, rules: rules ? bench.base : base.rules } : undefined;
  const after = rules ? { ...head, rules: bench.current } : head;
  const lines = [];
  if (previous && !base) lines.push(`v${previous} has no numbers: it is older than \`task measure\`.`, "");
  if (base && !comparable) lines.push(`Not compared: v${previous} has format ${base.format}, this one ${head.format}.`, "");
  lines.push(...table(before && flatten(before), flatten(after), previous, version));
  if (before) lines.push("", ...attribution(before, after, entries));
  return lines;
}

export function page(data) {
  const since = data.previous ? `Changes since v${data.previous}.` : "The first version: nothing to compare with.";
  return [since, "", "## Pull requests", "", ...changes(data.log), "", "## Numbers", "",
    "What each one is: `docs/metrics.md`.", "", ...numbers(data), ""].join("\n").replace(/\n{3,}/g, "\n\n");
}

function read(folder, version, previous) {
  const json = (name) => {
    const path = join(folder, name);
    return existsSync(path) ? JSON.parse(readFileSync(path, "utf8")) : undefined;
  };
  const merges = join(folder, "merges");
  const entries = existsSync(merges) ? readdirSync(merges).map((file) => json(join("merges", file))) : [];
  const log = readFileSync(join(folder, "log.txt"), "utf8");
  return { version, previous, log, entries, head: json("head.json"), base: json("base.json"), bench: json("bench.json") };
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  console.log(page(read(...process.argv.slice(2))));
}
