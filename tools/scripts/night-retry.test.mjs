// Tests that `task night:retry` measures again only what stopped for a reason outside the pull request (ADR 0026).
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { join } from "node:path";
import { test } from "node:test";
import { repo, sandbox, scripts } from "./sandbox.mjs";

const sha = "1234567aaaa";
const verdict = "The speed gate failed: see what grew above.";
const rerun = `repos/${repo}/actions/jobs/7/rerun`;

async function retry(context, { conclusion = "failure", messages = [], attempt = 1 } = {}) {
  const box = sandbox(context);
  box.json("gh.json", {
    [`GET repos/${repo}/pulls`]: [{ number: 5, head: { sha } }],
    [`GET repos/${repo}/commits/${sha}/check-runs`]: {
      check_runs: [{ id: 7, name: "metrics", status: "completed", conclusion }],
    },
    [`GET repos/${repo}/actions/jobs/7`]: { run_attempt: attempt },
    [`GET repos/${repo}/check-runs/7/annotations`]: messages.map((message) => ({ message })),
  });
  const { status, stdout } = await box.run("night.sh", ["retry"]);
  assert.equal(status, 0);
  const again = box.calls().filter((call) => call.method === "POST" && call.path === rerun);
  return { stdout, again: again.length };
}

for (const conclusion of ["failure", "cancelled", "timed_out"]) {
  test(`a metrics job that ended with ${conclusion} and without a verdict runs again`, async (context) => {
    const { stdout, again } = await retry(context, { conclusion, messages: ["The runner has received a shutdown signal."] });
    assert.equal(again, 1);
    assert.match(stdout, /#5: measuring again/);
  });
}

test("a metrics job that found a growth never runs again", async (context) => {
  const { stdout, again } = await retry(context, { messages: ["Process completed with exit code 201.", verdict] });
  assert.equal(again, 0);
  assert.match(stdout, /#5: the speed gate failed/);
});

test("a metrics job runs again only once", async (context) => {
  assert.equal((await retry(context, { attempt: 2 })).again, 0);
});

test("a metrics job that passed does not run again", async (context) => {
  assert.equal((await retry(context, { conclusion: "success" })).again, 0);
});

test("the speed gate still says the words that the retry looks for", () => {
  assert.ok(readFileSync(join(scripts, "metrics.sh"), "utf8").includes(`::error::${verdict}`));
});
