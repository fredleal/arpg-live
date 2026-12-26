// Tests of agents.mjs: `task test:tools`. GitHub is made up, so they need no network.
import assert from "node:assert/strict";
import { test } from "node:test";
import { collect, report, rows } from "./agents.mjs";

const pull = (changes = {}) => ({
  opened: "2026-12-20T10:00:00Z",
  merged: "2026-12-20T11:00:00Z",
  additions: 10,
  deletions: 2,
  checks: [],
  askedForChanges: [],
  ...changes,
});

let lastId = 0;
const check = (name, day, changes = {}) => ({
  id: ++lastId, name, conclusion: "failure", completed: `${day}T12:00:00Z`, ...changes,
});
const asked = (time) => ({ id: ++lastId, time });

test("each finished day has a row, also one without work, and today has none", () => {
  const days = rows([pull({ merged: "2026-12-22T01:00:00Z" })], "2026-12-23");
  assert.deepEqual(days.map((row) => row.day), ["2026-12-20", "2026-12-21", "2026-12-22"]);
  assert.deepEqual(days.map((row) => [row.opened, row.merged]), [[1, 0], [0, 0], [0, 1]]);
});

test("lines and the median time to merge belong to the day of the merge", () => {
  const [day] = rows([
    pull(),
    pull({ merged: "2026-12-20T15:00:00Z", additions: 5, deletions: 0 }),
    pull({ merged: null, additions: 999 }),
  ], "2026-12-21");
  assert.deepEqual([day.opened, day.merged, day.additions, day.deletions, day.minutes], [3, 2, 15, 2, 180]);
});

test("a failed check counts on the day it ended, without the review and the merge job", () => {
  const checks = [
    check("build", "2026-12-20"),
    check("metrics", "2026-12-20", { conclusion: "timed_out" }),
    check("preview", "2026-12-20", { conclusion: "success" }),
    check("review", "2026-12-20"),
    check("night-merge", "2026-12-20"),
  ];
  assert.equal(rows([pull({ checks })], "2026-12-21")[0].failed, 2);
});

test("a gate is not counted, also when a newer push cancelled its parts", () => {
  const checks = [
    check("quality code", "2026-12-20", { conclusion: "cancelled" }),
    check("godot-quality", "2026-12-20"),
    check("godot-build", "2026-12-20"),
  ];
  assert.equal(rows([pull({ checks })], "2026-12-21")[0].failed, 0);
});

test("a run of two pull requests with the same commit counts once", () => {
  const shared = pull({ checks: [check("build", "2026-12-20")], askedForChanges: [asked("2026-12-20T09:00:00Z")] });
  const [day] = rows([shared, shared], "2026-12-21");
  assert.deepEqual([day.failed, day.changes], [1, 1]);
});

test("what happens today does not change the days before", () => {
  const before = report([pull()], "2026-12-21");
  const later = pull({
    opened: "2026-12-21T09:00:00Z",
    merged: "2026-12-21T10:00:00Z",
    checks: [check("build", "2026-12-21")],
    askedForChanges: [asked("2026-12-21T09:30:00Z")],
  });
  assert.equal(report([pull(), later], "2026-12-21"), before);
});

test("the table says which numbers cannot be known", () => {
  const text = report([pull({ askedForChanges: [asked("2026-12-20T10:30:00Z")] })], "2026-12-21");
  assert.match(text, /\| 2026-12-20 \| 1 \| 1 \| \+10 −2 \| 1\.0 h \| 0 \| 1 \|/);
  assert.match(text, /cannot be known/);
  assert.match(text, /[Tt]okens/);
});

test("without a finished day there is no row", () => {
  assert.deepEqual(rows([], "2026-12-21"), []);
});

const listed = (number, changes = {}) => ({
  number,
  user: { login: "owner" },
  head: { ref: "feat/x", sha: "h" },
  created_at: "2026-12-20T10:00:00Z",
  merged_at: null,
  ...changes,
});

// Answers as `gh api` does, with 100 entries a page.
function github(pulls) {
  const failed = (id, name) => ({ id, name, conclusion: "failure", completed_at: "2026-12-20T12:00:00Z" });
  const answers = {
    "pulls/1": { additions: 7, deletions: 3 },
    "pulls/1/commits": ["a", "b"].map((sha) => ({ sha, commit: { message: "Merge remote-tracking branch" } })),
    "pulls/1/reviews": [{ id: 3, state: "CHANGES_REQUESTED", submitted_at: "2026-12-20T13:00:00Z" }, { state: "COMMENTED" }],
    "commits/a/check-runs": { check_runs: [failed(5, "review"), failed(6, "review"), failed(7, "build")] },
    "commits/b/check-runs": { check_runs: [failed(7, "build")] },
    "check-runs/5/annotations": [{ message: "The review asks for changes. Read its comment" }],
    "check-runs/6/annotations": [{ message: "There was no review, so this check stays red." }],
  };
  return async (path) => {
    const [name, query] = path.replace("repos/owner/game/", "").split("?");
    const page = Number(new URLSearchParams(query).get("page") ?? 1);
    if (name === "pulls") return pulls.slice((page - 1) * 100, page * 100);
    assert.ok(name in answers, `unexpected request: ${path}`);
    return answers[name];
  };
}

test("GitHub is read into pull requests, without releases and strangers", async () => {
  const release = listed(2, { head: { ref: "develop" } });
  const stranger = listed(3, { user: { login: "someone" } });
  const [only, ...others] = await collect(github([listed(1), release, stranger]), "owner/game");
  assert.deepEqual(others, []);
  assert.deepEqual([only.additions, only.deletions], [7, 3]);
  assert.deepEqual(only.checks.map((run) => run.id), [5, 6, 7]);
  assert.deepEqual(only.askedForChanges, [
    { id: 3, time: "2026-12-20T13:00:00Z" }, { id: 5, time: "2026-12-20T12:00:00Z" },
  ]);
});

test("every page of a list is read", async () => {
  const strangers = Array.from({ length: 100 }, (_, index) => listed(100 + index, { user: { login: "someone" } }));
  const pulls = await collect(github([...strangers, listed(1)]), "owner/game");
  assert.equal(pulls.length, 1);
});

test("a pull request that brings the merges of others is not counted", async () => {
  const commits = [{ sha: "a", commit: { message: "Merge pull request #9 from owner/feat/y" } }];
  const answers = github([listed(1)]);
  const api = async (path) => (path.startsWith("repos/owner/game/pulls/1/commits") ? commits : answers(path));
  assert.deepEqual(await collect(api, "owner/game"), []);
});
