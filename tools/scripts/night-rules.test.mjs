// Tests that a pull request cannot change what decides about its own merge into `night` (ADR 0026).
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { join } from "node:path";
import { test } from "node:test";
import { repo, sandbox, scripts } from "./sandbox.mjs";

async function merge(context, filename) {
  const box = sandbox(context);
  box.json("gh.json", {
    [`GET repos/${repo}/pulls/5`]: { title: "A change", head: { ref: "feat/a" } },
    [`GET repos/${repo}/pulls/5/files`]: [{ filename: "game/a.gd" }, { filename }],
    [`GET repos/${repo}/commits/1234567aaaa/check-runs`]: { check_runs: [] },
  });
  const { stdout } = await box.run("night.sh", ["merge"], { extra: { PR: "5", HEAD_SHA: "1234567aaaa", WAIT_SECONDS: "0" } });
  return stdout;
}

for (const file of ["Taskfile.yml", "scripts/night.sh", ".github/workflows/claude-review.yml", "tools/measure/limits.json"]) {
  test(`a change to ${file} waits for Fred`, async (context) => {
    assert.match(await merge(context, file), /it changes the rules of the pipeline, so it waits for Fred/);
  });
}

test("a change to the game does not wait for Fred", async (context) => {
  assert.doesNotMatch(await merge(context, "game/b.gd"), /waits for Fred/);
});

test("the merge runs the script of night and not the one of the pull request", () => {
  const workflow = readFileSync(join(scripts, "../.github/workflows/claude-review.yml"), "utf8");
  const job = workflow.split("\n  night-merge:\n")[1];
  assert.match(job, /uses: actions\/checkout@.*\n\s+with:\n(\s+#.*\n)*\s+ref: night\n/);
});
