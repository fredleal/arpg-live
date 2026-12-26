// Tests of scripts/night.sh and of the start of scripts/review.sh: which checks each waits for.
import assert from "node:assert/strict";
import { test } from "node:test";
import { repo, sandbox } from "./sandbox.mjs";

const sha = "1234567aaaa";
const passed = { "godot-build": "success", "godot-quality": "success", review: "success", metrics: "success" };

// `checks` has the conclusion of each check, or null while it runs. The merge itself stops at its first `git fetch`,
// because the folder is no repository, so getting that far means that the checks did not stop it.
async function merge(context, checks) {
  const box = sandbox(context);
  const runs = Object.entries(checks).map(([name, conclusion], id) => {
    return { id, name, conclusion, status: conclusion ? "completed" : "in_progress" };
  });
  box.json("gh.json", {
    [`GET repos/${repo}/pulls/5`]: { title: "A change", head: { ref: "feat/a" } },
    [`GET repos/${repo}/pulls/5/files`]: [{ filename: "game/a.gd" }],
    [`GET repos/${repo}/commits/${sha}/check-runs`]: { check_runs: runs },
  });
  const { status, stdout } = await box.run("night.sh", ["merge"], { extra: { PR: "5", HEAD_SHA: sha, WAIT_SECONDS: "0" } });
  assert.notEqual(status, 0);
  return stdout;
}

test("night takes a pull request only when all four checks passed", async (context) => {
  assert.doesNotMatch(await merge(context, passed), /Not merged/);
});

for (const conclusion of ["failure", "cancelled", "skipped"]) {
  test(`night refuses a build that ended with ${conclusion}`, async (context) => {
    assert.match(await merge(context, { ...passed, "godot-build": conclusion }), /Not merged: godot-build did not pass/);
  });
}

test("night waits for a build that still runs or has not started", async (context) => {
  const late = /did not end in time: godot-build\./;
  assert.match(await merge(context, { ...passed, "godot-build": null }), late);
  assert.match(await merge(context, { "godot-quality": "success", review: "success", metrics: "success" }), late);
});

test("night refuses a pull request that makes the game slower", async (context) => {
  assert.match(await merge(context, { ...passed, metrics: "failure" }), /Not merged: metrics did not pass/);
});

async function start(context, checks) {
  const box = sandbox(context);
  box.write("game/a.gd", "## A thing.\n");
  box.json("gh.json", {
    "GET pr checks": checks,
    "GET pr diff": "the diff",
    [`GET repos/${repo}/pulls/5`]: { title: "A change", body: "", base: { ref: "night" }, head: { ref: "feat/a" } },
  });
  return box.run("review.sh", ["start"], { extra: { PR: "5", HAS_CLAUDE_TOKEN: "true" } });
}

const check = (name, bucket) => ({ name, bucket, event: "pull_request" });

test("the review starts after the quality check, while the build still runs", async (context) => {
  const { stdout } = await start(context, [check("godot-quality", "pass"), check("godot-build", "pending")]);
  assert.doesNotMatch(stdout, /No review/);
});

test("there is no review of a build or a quality check that failed", async (context) => {
  for (const red of ["godot-quality", "godot-build"]) {
    const { status, stdout } = await start(context, [check("godot-quality", "pass"), check(red, "fail")]);
    assert.equal(status, 1);
    assert.match(stdout, new RegExp(`No review yet.*${red} fail`));
  }
});
