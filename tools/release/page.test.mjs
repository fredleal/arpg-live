import { test } from "node:test";
import assert from "node:assert/strict";
import { page, pulls } from "./page.mjs";

const LOG = [
  "Merge pull request #63 from fredleal/develop\x1fchore: release develop to main\n",
  "Merge pull request #12 from fredleal/feat/walls\x1ffeat: add walls\n",
  "fix: stop at the end (#9)\x1f",
  "Merge pull request #5 from fredleal/odd\x1fTidy up\n",
  "test: a commit of a branch\x1f",
].map((commit) => `\x1e${commit}`).join("");

const metrics = (nodes, p95 = 10) => ({
  format: 1,
  commit: "abc",
  drawing: { main: { nodes } },
  rules: { 2: { p95: { value: p95, spread: 5 }, slowest: { value: p95, spread: 5 } } },
});

const entry = (pull, nodes) => ({ ...metrics(nodes), commit: `sha${pull}`, date: `2026-01-0${pull}`, pull_request: pull });

test("lists the merged pull requests, without releases and loose commits", () => {
  assert.deepEqual(pulls(LOG), [
    { number: 12, type: "feat", title: "add walls" },
    { number: 9, type: "fix", title: "stop at the end" },
    { number: 5, type: "other", title: "Tidy up" },
  ]);
});

test("the first version has its pull requests and numbers, and nothing to compare with", () => {
  const text = page({ version: "0.1.0", log: LOG, head: metrics(20), entries: [] });

  assert.match(text, /first version/);
  assert.match(text, /### Features\n\n- add walls \(#12\)\n\n### Fixes\n\n- stop at the end \(#9\)/);
  assert.match(text, /\| `drawing.main.nodes` \| 20 \|/);
});

test("says why numbers are missing", () => {
  assert.match(page({ version: "0.1.0", log: "", entries: [] }), /No numbers: v0.1.0 is older than `task measure`/);

  const text = page({ version: "0.2.0", previous: "0.1.0", log: "", head: metrics(20), entries: [] });

  assert.match(text, /v0.1.0 has no numbers/);
});

test("compares with the last version and names who changed a number the most", () => {
  const release = { ...entry(9, 99), branch: "main" };
  const entries = [entry(3, 29), entry(1, 22), release, entry(2, 30), entry(4, 30)];

  const text = page({ version: "0.2.0", previous: "0.1.0", log: "", base: metrics(20), head: metrics(30), entries });

  assert.match(text, /\| `drawing.main.nodes` \| 20 \| 30 \| ⚠️ \+50.0% \|/);
  assert.match(text, /- `drawing.main.nodes`: #2 \(\+8\), #1 \(\+2\), #3 \(-1\)$/m);
});

test("uses the times measured in turns and ignores their noise", () => {
  const bench = { base: metrics(0, 10).rules, current: metrics(0, 14).rules, noise: { 2: ["p95", "slowest"] } };

  const text = page({ version: "0.2.0", previous: "0.1.0", log: "", base: metrics(20), head: metrics(20), bench, entries: [] });

  assert.match(text, /\| `rules.2.p95` \| 10 \| 14 \| no measurable change \|/);
  assert.match(text, /\| `rules.2.slowest` \| 10 \| 14 \| no measurable change \|/);
  assert.match(text, /No other number changed more than 5%/);
});
