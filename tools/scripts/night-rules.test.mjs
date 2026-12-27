// Tests that a pull request cannot change what decides about its own merge into `night` (ADR 0026).
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { join } from "node:path";
import { test } from "node:test";
import { repo, sandbox, scripts } from "./sandbox.mjs";

async function merge(context, filename, previous) {
  const box = sandbox(context);
  box.json("gh.json", {
    [`GET repos/${repo}/pulls/5`]: { title: "A change", head: { ref: "feat/a" } },
    [`GET repos/${repo}/pulls/5/files`]: [{ filename: "game/a.gd" }, { filename, previous_filename: previous }],
    [`GET repos/${repo}/commits/1234567aaaa/check-runs`]: { check_runs: [] },
  });
  const { stdout } = await box.run("night.sh", ["merge"], { extra: { PR: "5", HEAD_SHA: "1234567aaaa", WAIT_SECONDS: "0" } });
  return stdout;
}

// The rules, then what accepts a growth or a picture, and what decides the speed gate and the golden pictures.
const protectedFiles = [
  "Taskfile.yml",
  "scripts/night.sh",
  ".github/workflows/claude-review.yml",
  "docs/growth/feat-a.json",
  "tools/web/golden/boss-wide.png",
  "scripts/golden.sh",
  "scripts/metrics.sh",
  "scripts/measure.sh",
  "scripts/bench.sh",
  "scripts/probe-copy.sh",
  "scripts/export-web.sh",
  "tools/measure/gate.mjs",
  "tools/measure/limits.json",
  "tools/measure/report.mjs",
  "tools/measure/chart.mjs",
  "tools/measure/probe.gd",
  "tools/web/golden.mjs",
  "tools/web/compare.mjs",
  "tools/web/screen-diff.mjs",
  "tools/web/screens.mjs",
  "tools/web/build.mjs",
  "tools/web/measure.mjs",
  "tools/web/package.json",
  "tools/web/package-lock.json",
  "game/features/bench/bench.gd",
  "game/core/stats.gd",
];

for (const file of protectedFiles) {
  test(`a change to ${file} waits for Fred`, async (context) => {
    assert.match(await merge(context, file), /it changes the rules of the pipeline, so it waits for Fred/);
  });
}

test("a list of files that cannot be read stops the merge", async (context) => {
  const box = sandbox(context);
  box.json("gh.json", { [`GET repos/${repo}/pulls/5`]: { title: "A change", head: { ref: "feat/a" } } });
  const extra = { PR: "5", HEAD_SHA: "1234567aaaa", WAIT_SECONDS: "0" };
  const { status, stdout, stderr } = await box.run("night.sh", ["merge"], { extra });
  assert.notEqual(status, 0);
  assert.match(stderr, /pulls\/5\/files/);
  assert.doesNotMatch(stdout, /did not end in time/); // it never got to the checks
});

test("moving an approved picture away waits for Fred", async (context) => {
  assert.match(await merge(context, "game/old.png", "tools/web/golden/boss-wide.png"), /waits for Fred/);
});

for (const file of ["game/b.gd", "game/core/snapshot.gd", "tools/web/film.mjs", "docs/metrics.md"]) {
  test(`a change to ${file} does not wait for Fred`, async (context) => {
    assert.doesNotMatch(await merge(context, file), /waits for Fred/);
  });
}

test("the merge runs the script of night and not the one of the pull request", () => {
  const workflow = readFileSync(join(scripts, "../.github/workflows/claude-review.yml"), "utf8");
  const job = workflow.split("\n  night-merge:\n")[1];
  assert.match(job, /uses: actions\/checkout@.*\n\s+with:\n(\s+#.*\n)*\s+ref: night\n/);
});
