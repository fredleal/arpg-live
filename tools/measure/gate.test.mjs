// Tests of gate.mjs: `task test:tools`.
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { test } from "node:test";
import { judge } from "./gate.mjs";

const limits = [
  { metric: "drawing.*.draw_calls", percent: 20, at_least: 5, look: "the scene" },
  { metric: "rules.*.average", percent: 40, at_least: 50, look: "game/sim" },
];

const time = (value) => ({ value, spread: 1 });
const version = (calls, average, extra = {}) => ({
  format: 1,
  drawing: { main: { draw_calls: calls } },
  rules: { "50 walled": { hash: "a", average: time(average) } },
  ...extra,
});
const verdict = (head, options = {}) => judge(version(100, 1000), head, { limits, ...options });

test("a growth within the limit passes", () => {
  const { failed, text } = verdict(version(120, 1400));
  assert.equal(failed, false);
  assert.match(text, /nothing grew past its limit/);
});

test("a growth past the limit fails and says what, by how much and where to look", () => {
  const { failed, text } = verdict(version(121, 1000));
  assert.equal(failed, true);
  assert.match(text, /`drawing\.main\.draw_calls` grew from 100 to 121 \(\+21\.0%\), the limit is \+20\.0%\. Look at the scene\./);
  assert.match(text, /docs\/growth\//);
});

test("a small number may grow by the smallest amount, however big the share", () => {
  assert.equal(judge(version(4, 10), version(9, 60), { limits }).failed, false);
  assert.equal(judge(version(4, 10), version(10, 60), { limits }).failed, true);
});

test("times come from the two versions measured in turns", () => {
  const rules = (average) => ({ "50 walled": { hash: "a", average: time(average) } });
  const bench = { base: rules(1000), current: rules(2000) };
  const { failed, text } = verdict(version(100, 1000), { bench });
  assert.equal(failed, true);
  assert.match(text, /`rules\.50 walled\.average` grew from 1000 to 2000/);
});

test("a fight that changed is said, because its times are of other work", () => {
  const head = version(100, 2000);
  head.rules["50 walled"].hash = "b";
  assert.match(verdict(head).text, /fight itself changed/);
});

test("an accepted growth passes and keeps its reason in the text", () => {
  const accepted = [{ file: "docs/growth/boss.json", reason: "The boss has more parts.", metrics: ["drawing.*.draw_calls"] }];
  const { failed, text } = verdict(version(200, 1000), { accepted });
  assert.equal(failed, false);
  assert.match(text, /accepted in `docs\/growth\/boss\.json`: The boss has more parts\./);
});

test("accepting one number does not accept another", () => {
  const accepted = [{ file: "a.json", reason: "Why.", metrics: ["drawing.*.draw_calls"] }];
  assert.equal(verdict(version(200, 2000), { accepted }).failed, true);
});

test("an acceptance without a reason fails", () => {
  const accepted = [{ file: "a.json", reason: " ", metrics: ["drawing.*.draw_calls"] }];
  const { failed, text } = verdict(version(100, 1000), { accepted });
  assert.equal(failed, true);
  assert.match(text, /a\.json.*reason/);
});

test("a new or removed scene has nothing to compare", () => {
  const head = version(100, 1000);
  head.drawing.new_scene = { draw_calls: 900 };
  assert.equal(verdict(head).failed, false);
});

test("a limit that matches no number fails, so that a renamed number does not switch it off", () => {
  const { failed, text } = judge({ format: 1 }, { format: 1 }, { limits });
  assert.equal(failed, true);
  assert.match(text, /`drawing\.\*\.draw_calls` matches no number/);
});

test("versions of another format are not compared", () => {
  const { failed, text } = verdict({ ...version(900, 9000), format: 2 });
  assert.equal(failed, false);
  assert.match(text, /format/);
});

test("the limits cover draw calls, triangles, download size and time per tick", () => {
  const { limits: real } = JSON.parse(readFileSync(new URL("limits.json", import.meta.url), "utf8"));
  const names = real.map((each) => each.metric);
  for (const wanted of ["drawing.*.draw_calls", "drawing.*.primitives", "size.gzip.game", "rules.*.average"]) {
    assert.ok(names.includes(wanted), wanted);
  }
  for (const each of real) assert.ok(each.percent > 0 && each.at_least > 0 && each.look, each.metric);
});
