// How much the agents deliver and how good it is: one row for each finished day, from the pull requests of GitHub
// and their checks (docs/metrics.md). Usage: node tools/measure/agents.mjs > agents.md
// Needs `gh`, signed in. GITHUB_REPOSITORY names another repository.
import { execFile } from "node:child_process";
import { fileURLToPath } from "node:url";
import { promisify } from "node:util";

const PAGE = 100;
const AT_ONCE = 8;
// A pull request from one of these branches carries the work of others, which is already counted.
const COLLECTING = ["develop", "night", "main"];
const FAILED = ["failure", "timed_out"];
// The review has its own column, the merge job is also red while a pull request waits for Fred, and the other two
// only say that a part of them did not pass, also when a newer push cancelled it.
const NOT_WORK = ["review", "night-merge", "godot-build", "godot-quality"];
// What `scripts/review.sh` writes. A review that did not run is red too, and says something else.
const ASKS = "The review asks for changes";

async function all(api, path, key) {
  const found = [];
  for (let page = 1; ; page++) {
    const answer = await api(`${path}${path.includes("?") ? "&" : "?"}per_page=${PAGE}&page=${page}`);
    const entries = key ? answer[key] : answer;
    found.push(...entries);
    if (entries.length < PAGE) return found;
  }
}

async function inGroups(items, read) {
  const results = [];
  for (let start = 0; start < items.length; start += AT_ONCE) {
    results.push(...await Promise.all(items.slice(start, start + AT_ONCE).map(read)));
  }
  return results;
}

// Every run of every commit, so that a check that passed when run again still counts.
async function checksOf(api, root, commits) {
  const runs = new Map();
  for (const { sha } of commits) {
    for (const run of await all(api, `${root}/commits/${sha}/check-runs?filter=all`, "check_runs")) {
      const { id, name, conclusion, completed_at: completed } = run;
      runs.set(id, { id, name, conclusion, completed });
    }
  }
  return [...runs.values()];
}

// The reviewer keeps one comment and rewrites it, so what it said before is only in the runs of its check.
async function askedForChanges(api, root, number, checks) {
  const reviews = await all(api, `${root}/pulls/${number}/reviews`);
  const asked = reviews.filter((review) => review.state === "CHANGES_REQUESTED")
    .map((review) => ({ id: review.id, time: review.submitted_at }));
  for (const run of checks.filter((check) => check.name === "review" && check.conclusion === "failure")) {
    const notes = await all(api, `${root}/check-runs/${run.id}/annotations`);
    if (notes.some((note) => note.message.startsWith(ASKS))) asked.push({ id: run.id, time: run.completed });
  }
  return asked;
}

// A package that takes the work of `night` to `develop` has the merges of other pull requests in it.
const bringsOthers = (commits) => commits.some(({ commit }) => commit.message.startsWith("Merge pull request #"));

async function readPull(api, root, { number, created_at: opened, merged_at: merged }) {
  const commits = await all(api, `${root}/pulls/${number}/commits`);
  if (bringsOthers(commits)) return null;
  const { additions, deletions } = await api(`${root}/pulls/${number}`);
  const checks = await checksOf(api, root, commits);
  return { opened, merged, additions, deletions, checks, askedForChanges: await askedForChanges(api, root, number, checks) };
}

export async function collect(api, repo) {
  const root = `repos/${repo}`;
  const owner = repo.split("/")[0];
  const listed = await all(api, `${root}/pulls?state=all&sort=created&direction=asc`);
  const counted = listed.filter((pull) => pull.user.login === owner && !COLLECTING.includes(pull.head.ref));
  const pulls = await inGroups(counted, (pull) => readPull(api, root, pull));
  return pulls.filter(Boolean);
}

// Days are in UTC, as GitHub writes its times.
const dayOf = (time) => time?.slice(0, 10);

function daysBefore(first, today) {
  const days = [];
  for (let time = Date.parse(first); time < Date.parse(today); time += 24 * 3600 * 1000) {
    days.push(dayOf(new Date(time).toISOString()));
  }
  return days;
}

function median(values) {
  const sorted = [...values].sort((a, b) => a - b);
  const middle = (sorted.length - 1) / 2;
  return sorted.length ? (sorted[Math.floor(middle)] + sorted[Math.ceil(middle)]) / 2 : null;
}

// Pull requests can share commits, so each run or review counts once by its id.
function countOn(entries, day, time) {
  return new Set(entries.filter((entry) => dayOf(entry[time]) === day).map((entry) => entry.id)).size;
}

function failedOn(pulls, day) {
  const failed = pulls.flatMap((pull) => pull.checks)
    .filter((check) => FAILED.includes(check.conclusion) && !NOT_WORK.includes(check.name));
  return countOn(failed, day, "completed");
}

function row(pulls, day) {
  const merged = pulls.filter((pull) => dayOf(pull.merged) === day);
  const sum = (key) => merged.reduce((total, pull) => total + pull[key], 0);
  return {
    day,
    opened: pulls.filter((pull) => dayOf(pull.opened) === day).length,
    merged: merged.length,
    additions: sum("additions"),
    deletions: sum("deletions"),
    minutes: median(merged.map((pull) => (Date.parse(pull.merged) - Date.parse(pull.opened)) / 60000)),
    failed: failedOn(pulls, day),
    changes: countOn(pulls.flatMap((pull) => pull.askedForChanges), day, "time"),
  };
}

// `today` is not over, so it has no row.
export function rows(pulls, today) {
  const first = pulls.map((pull) => dayOf(pull.opened)).sort()[0];
  return first ? daysBefore(first, today).map((day) => row(pulls, day)) : [];
}

function duration(minutes) {
  if (minutes === null) return "-";
  if (minutes < 60) return `${Math.round(minutes)} min`;
  return minutes < 24 * 60 ? `${(minutes / 60).toFixed(1)} h` : `${(minutes / 24 / 60).toFixed(1)} d`;
}

const NOTES = `Days are in UTC, and today is left out until it is over. Counted are the pull requests of the owner of the
repository, without those that repeat the work of others: from \`develop\`, \`night\` or \`main\`, or with the
merge of another pull request among their commits. Lines and the median
time from open to merge are of the pull requests merged that day. Failed checks leave out \`review\`,
\`night-merge\` and the gates \`godot-build\` and \`godot-quality\`, which only repeat their parts.

What cannot be known from GitHub, or is not exact:

- Tokens, cost and time of work of cloud sessions.
- Whether an agent or a person wrote a pull request: the agents use the account of the owner.
- Checks that failed on the computer of an agent, before its push.
- Defects that no check and no review found.
- What the reviewer agent asked for before 2026-12-24, when its check stayed green: those days show too few.
- A job that GitHub cancelled, also for taking too long, is not counted as failed.
- Commits that a force push removed, and their checks. GitHub also drops checks after a time, and lists at most
  250 commits of a pull request.
- A review by a person that was dismissed later.`;

export function report(pulls, today) {
  const lines = rows(pulls, today).map((day) => {
    return `| ${day.day} | ${day.opened} | ${day.merged} | +${day.additions} −${day.deletions} | ` +
      `${duration(day.minutes)} | ${day.failed} | ${day.changes} |`;
  });
  return ["# Numbers of the agents", "",
    "| Day | PRs opened | PRs merged | Lines merged | Open to merge | Checks failed | Reviews asking changes |",
    `| --- |${" ---: |".repeat(6)}`, ...lines, "", NOTES].join("\n");
}

async function gh(path) {
  const { stdout } = await promisify(execFile)("gh", ["api", path], { maxBuffer: 64 * 1024 * 1024 });
  return JSON.parse(stdout);
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  // Taken before the requests, so that a run over midnight does not show a day that it saw only in part.
  const today = dayOf(new Date().toISOString());
  const pulls = await collect(gh, process.env.GITHUB_REPOSITORY || "fredleal/arpg-live");
  console.log(report(pulls, today));
}
