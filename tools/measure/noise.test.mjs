// Tests of noise.mjs: `task test:tools`.
import assert from "node:assert/strict";
import { test } from "node:test";
import { noise } from "./noise.mjs";

const limits = [
  { metric: "drawing.*.draw_calls", percent: 20, at_least: 5, look: "the scene" },
  { metric: "rules.*.average", percent: 50, at_least: 100, look: "game/sim" },
];
const run = (before, after) => {
  const rules = (value) => ({ 50: { hash: "a", average: { value, spread: 1 } } });
  return { base: rules(before), current: rules(after) };
};

test("says the largest growth of a time over the runs, and passes within the limit", () => {
  const { failed, text } = noise([run(1000, 1100), run(1000, 1300), run(1000, 900)], limits);
  assert.equal(failed, false);
  assert.match(text, /\| `rules\.50\.average` \| \+30\.0% \| \+50\.0% \|/);
  assert.match(text, /3 of 3 runs passed/);
});

test("fails when a run of the same commit would not pass", () => {
  const { failed, text } = noise([run(1000, 1100), run(1000, 1600)], limits);
  assert.equal(failed, true);
  assert.match(text, /1 of 2 runs passed/);
});
