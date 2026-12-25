// Tests of scripts/queue.sh, with a local repository as the remote.
import assert from "node:assert/strict";
import { chmodSync } from "node:fs";
import { join } from "node:path";
import { test } from "node:test";
import { repo, sandbox } from "./sandbox.mjs";

// A remote with `night` and the queue, and one clone of it for each agent.
function queue(context, { issues, pulls = [], night = "chore: start" }) {
  const box = sandbox(context);
  box.git(".", "init", "--quiet", "--bare", "remote.git");
  box.git(".", "init", "--quiet", "seed");
  box.git("seed", "commit", "--quiet", "--allow-empty", "-m", night);
  box.git("seed", "push", "--quiet", "../remote.git", "HEAD:refs/heads/night", "HEAD:refs/heads/agent-queue");
  for (const agent of ["one", "two"]) box.git(".", "clone", "--quiet", "--no-checkout", "remote.git", agent);
  const routes = {
    [`GET repos/${repo}/pulls`]: pulls,
    [`GET repos/${repo}/issues`]: issues.map(({ number, labels = [] }) => ({
      number,
      labels: ["agent:ready", ...labels].map((name) => ({ name })),
    })),
  };
  for (const { number, body = "" } of issues) routes[`GET repos/${repo}/issues/${number}`] = { number, body };
  box.json("gh.json", routes);
  const claim = async (agent = "one", extra = {}) => {
    const result = await box.run("queue.sh", ["claim"], { cwd: agent, extra: { AGENT: agent, ...extra } });
    assert.equal(result.status, 0, result.stderr);
    return result;
  };
  const release = async (number) => {
    const result = await box.run("queue.sh", ["release", `${number}`], { cwd: "one" });
    assert.equal(result.status, 0, result.stderr);
  };
  const labeledReady = () =>
    box.calls().some((call) => call.method === "POST" && call.fields["labels[]"] === "agent:ready");
  return { ...box, claim, release, labeledReady };
}

const pull = (body, ...labels) => ({ body, labels: labels.map((name) => ({ name })) });

test("two agents that claim at once get different issues", async (context) => {
  const box = queue(context, { issues: [{ number: 1 }, { number: 2 }] });
  const results = await Promise.all(["one", "two"].map((agent) => box.claim(agent, { RACE: "2" })));
  assert.deepEqual(results.map((result) => result.stdout.trim()).sort(), ["issue=1", "issue=2"]);
});

test("nothing is claimed at the limit of pull requests and issues in progress", async (context) => {
  const pulls = Array.from({ length: 13 }, () => pull("", "waiting-for-fred"));
  const box = queue(context, { issues: [{ number: 1 }, { number: 2 }], pulls });
  assert.equal((await box.claim()).stdout.trim(), "issue=1");
  assert.match((await box.claim("two")).stdout, /^none: 13 pull requests wait for Fred and 1 issues/);
});

test("an issue waits until night closes the issue it depends on", async (context) => {
  const issues = [{ number: 2, body: "### Depends on\n\n#9" }, { number: 3 }];
  const waiting = await queue(context, { issues }).claim();
  assert.equal(waiting.stdout.trim(), "issue=3");
  assert.match(waiting.stderr, /skipped #2: waits for #9/);
  const merged = await queue(context, { issues, night: "feat: it\n\nCloses #9" }).claim();
  assert.equal(merged.stdout.trim(), "issue=2");
});

test("an issue with an open pull request or a label that stops it is not claimed", async (context) => {
  const issues = [{ number: 1 }, { number: 2, labels: ["needs-info"] }, { number: 3, labels: ["blocked"] }];
  const box = queue(context, { issues, pulls: [pull("Closes #1")] });
  assert.equal((await box.claim()).stdout.trim(), "none: no issue is ready");
});

test("release of an issue without an open pull request makes it ready again", async (context) => {
  const box = queue(context, { issues: [{ number: 1 }] });
  await box.claim();
  await box.release(1);
  assert.ok(box.labeledReady());
  assert.equal((await box.claim("two")).stdout.trim(), "issue=1");
});

test("release of an issue with an open pull request frees it and does not make it ready", async (context) => {
  const box = queue(context, { issues: [{ number: 1 }] });
  await box.claim();
  box.json("gh.json", { [`GET repos/${repo}/pulls`]: [pull("Closes #1")] });
  await box.release(1);
  assert.ok(!box.labeledReady());
  assert.match(box.git("remote.git", "log", "-1", "--format=%s", "agent-queue"), /release issue 1/);
});

test("release of an issue that no agent has does not make it ready", async (context) => {
  const box = queue(context, { issues: [{ number: 1 }] });
  await box.release(1);
  assert.ok(!box.labeledReady());
});

test("a release that GitHub interrupts can be run again", async (context) => {
  const box = queue(context, { issues: [{ number: 1 }] });
  await box.claim();
  box.json("gh.json", {});
  const interrupted = await box.run("queue.sh", ["release", "1"], { cwd: "one" });
  assert.notEqual(interrupted.status, 0);
  box.json("gh.json", { [`GET repos/${repo}/pulls`]: [] });
  await box.release(1);
  assert.ok(box.labeledReady());
});

const hoursAgo = (hours) => ({ GIT_COMMITTER_DATE: `${Math.floor(Date.now() / 1000) - hours * 3600} +0000` });

test("an agent that stopped for good loses its issue, and one that still works keeps it", async (context) => {
  const box = queue(context, { issues: [{ number: 1 }, { number: 2 }] });
  await box.claim("one", hoursAgo(5));
  await box.claim("two", hoursAgo(3));
  const { status, stdout, stderr } = await box.run("queue.sh", ["expire"], { cwd: "one" });
  assert.equal(status, 0, stderr);
  assert.equal(stdout.trim(), "released #1");
  assert.ok(box.labeledReady());
});

test("an issue that was claimed again counts from the last claim", async (context) => {
  const box = queue(context, { issues: [{ number: 1 }] });
  await box.claim("one", hoursAgo(9));
  await box.release(1);
  await box.claim("two", hoursAgo(1));
  const { status, stdout, stderr } = await box.run("queue.sh", ["expire"], { cwd: "one" });
  assert.equal(status, 0, stderr);
  assert.equal(stdout.trim(), "");
});

test("an old issue that is claimed again while it is released stays with the new agent", async (context) => {
  const box = queue(context, { issues: [{ number: 1 }] });
  await box.claim("one", hoursAgo(5));
  // The remote takes a release and a new claim of another agent first, so it refuses the push of this one.
  box.write(
    "remote.git/hooks/update",
    `#!/usr/bin/env bash
[ ! -e raced ] || exit 0
touch raced
for entry in "release issue 1" "claim issue 1"; do
  git update-ref "$1" "$(git commit-tree "$1^{tree}" -p "$1" -m "chore: $entry")"
done
exit 1
`,
  );
  chmodSync(join(box.dir, "remote.git/hooks/update"), 0o755);
  const { status, stdout, stderr } = await box.run("queue.sh", ["expire"], { cwd: "one" });
  assert.equal(status, 0, stderr);
  assert.equal(stdout.trim(), "");
  assert.match(box.git("remote.git", "log", "-1", "--format=%s", "agent-queue"), /claim issue 1/);
});
