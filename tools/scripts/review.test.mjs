// Tests of scripts/review.sh: the comment, the label and whether the required check passes.
import assert from "node:assert/strict";
import { test } from "node:test";
import { repo, sandbox } from "./sandbox.mjs";

const review = { summary: "Adds a thing.", verdict: "pre-approved", problems: [], try_it: ["Open the game."] };
const problem = { file: "a.gd", line: 3, description: "Breaks.", blocks_merge: true };

async function post(context, answer, { token = "true", files = ["game/a.gd"] } = {}) {
  const box = sandbox(context);
  box.json("gh.json", {
    [`GET repos/${repo}/pulls/5/files`]: files.map((filename) => ({ filename })),
    [`GET repos/${repo}/issues/5/comments`]: [],
  });
  const extra = { PR: "5", HEAD_SHA: "1234567aaaa", REVIEW: JSON.stringify(answer), HAS_CLAUDE_TOKEN: token };
  const result = await box.run("review.sh", ["post"], { extra });
  const writes = box.calls().filter((call) => call.method === "POST");
  const comment = writes.find((call) => call.path.endsWith("/comments"))?.fields.body;
  const labeled = writes.some((call) => call.fields["labels[]"] === "pre-approved");
  return { ...result, comment, labeled };
}

test("an approved review passes and labels the pull request", async (context) => {
  const result = await post(context, review);
  assert.equal(result.status, 0, result.stderr);
  assert.match(result.comment, /nothing blocks the merge[^]*Open the game\./);
  assert.ok(result.labeled);
});

test("a review that asks for changes fails the check", async (context) => {
  const result = await post(context, { ...review, problems: [problem] });
  assert.equal(result.status, 1);
  assert.match(result.comment, /changes needed[^]*Blocks the merge\.\*\* `a\.gd:3` Breaks\./);
  assert.ok(!result.labeled);
});

test("a pull request that changes the reviewer gets no label", async (context) => {
  const result = await post(context, review, { files: ["scripts/review.sh"] });
  assert.equal(result.status, 0, result.stderr);
  assert.match(result.comment, /changes the reviewer itself/);
  assert.ok(!result.labeled);
});

test("a review that did not run fails the check and posts nothing", async (context) => {
  const result = await post(context, review, { token: "" });
  assert.equal(result.status, 1);
  assert.match(result.stdout, /There was no review/);
  assert.equal(result.comment, undefined);
});

test("a reviewer that stopped says why", async (context) => {
  const box = sandbox(context);
  box.json("claude-execution-output.json", [{ type: "result", subtype: "error_max_turns", result: "Too long" }]);
  const result = await box.run("review.sh", ["explain"], { extra: { PR: "5", RUNNER_TEMP: box.dir } });
  assert.match(result.stdout, /Reviewer stopped \(error_max_turns, API status none\): Too long/);
});
