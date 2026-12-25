// Tests of chart.mjs: `task test:tools`.
import assert from "node:assert/strict";
import { test } from "node:test";
import { chart } from "./chart.mjs";

const points = (...values) => values.map((value, index) => ({ value, merge: `#${index + 1}`, date: "12-24", format: 1 }));
const count = (svg, pattern) => (svg.match(pattern) ?? []).length;

test("a single merge is a dot, with its value and no mark", () => {
  const svg = chart("Nodes", points(29));
  assert.equal(count(svg, /<circle/g), 1);
  assert.match(svg, />now 29</);
  assert.doesNotMatch(svg, /class="biggest"|NaN|Infinity/);
});

test("a missing number breaks the line and is not drawn as zero", () => {
  const svg = chart("Nodes", points(10, 11, undefined, 12, 13));
  assert.equal(count(svg, /<polyline/g), 2);
  assert.equal(count(svg, /<circle class="value"/g), 4);
  assert.doesNotMatch(svg, />0<|NaN/);
});

test("equal values are a flat line in the middle, with no mark", () => {
  const svg = chart("Draw calls", points(9, 9, 9));
  const heights = [...svg.matchAll(/<circle class="value" cx="[\d.]+" cy="([\d.]+)"/g)].map((match) => match[1]);
  assert.deepEqual([...new Set(heights)], ["100"]);
  assert.doesNotMatch(svg, /class="biggest"|NaN/);
});

test("the biggest change is marked with its pull request, also when it is a fall", () => {
  const svg = chart("Nodes", points(20, 22, 12, 13));
  assert.match(svg, /class="biggest"[^>]*>#3: -10 \(-45\.5%\)</);
});

test("a change across a gap or another format is not blamed on one merge", () => {
  const changed = points(10, undefined, 90, 91);
  assert.match(chart("Nodes", changed), />#4: \+1 /);
  const formats = points(10, 90, 91);
  formats[0].format = 0;
  assert.match(chart("Nodes", formats), />#3: \+1 /);
});

test("a chart without any number says so", () => {
  const svg = chart("Nodes", points(undefined, undefined));
  assert.match(svg, /no numbers/);
  assert.doesNotMatch(svg, /<circle|NaN|Infinity/);
});
