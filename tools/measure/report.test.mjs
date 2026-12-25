// Tests of report.mjs: `task test:tools`.
import assert from "node:assert/strict";
import { test } from "node:test";
import { charts, comment, readme } from "./report.mjs";

const metrics = (changes = {}) => ({
  format: 1,
  commit: "a".repeat(40),
  date: "2026-12-24T10:00:00+00:00",
  size: { raw: { game: 300000 }, gzip: { game: 200000 } },
  drawing: { main: { draw_calls: 10, nodes: 20 } },
  code: { lines: { rules: 100, core: 200, features: 300 } },
  rules: { 2: { hash: "abc", average: { value: 10, spread: 2 }, p95: { value: 12, spread: 2 } } },
  start_time: { median_ms: 1000, visits: 5 },
  ...changes,
});

const heavier = () => metrics({ drawing: { main: { draw_calls: 210, nodes: 20 } } });

test("the comment is one line when nothing changed", () => {
  assert.equal(comment(metrics(), metrics()), "**Numbers:** no change from the base.");
});

test("the comment lists only what changed, and marks changes above 5%", () => {
  const text = comment(metrics(), heavier());
  assert.match(text, /\| `drawing\.main\.draw_calls` \| 10 \| 210 \| ⚠️ \+2000\.0% \|/);
  assert.doesNotMatch(text, /nodes/);
});

test("a time that the benchmark calls noise, or a start within 10%, is not a change", () => {
  const head = metrics({
    rules: { 2: { hash: "abc", average: { value: 11, spread: 2 }, p95: { value: 12, spread: 2 } } },
    start_time: { median_ms: 1090, visits: 5 },
  });
  const bench = { noise: { 2: ["average"] } };
  assert.equal(comment(metrics(), head, bench), "**Numbers:** no change from the base.");
});

test("a time that the benchmark does not call noise is a change, however small", () => {
  const head = metrics({
    rules: { 2: { hash: "abc", average: { value: 11, spread: 2 }, p95: { value: 12, spread: 2 } } },
  });
  assert.match(comment(metrics(), head, { noise: { 2: [] } }), /`rules\.2\.average` \| 10 \| 11 \|/);
});

test("times measured in turns replace the times of each measurement", () => {
  const bench = {
    base: { 2: { hash: "abc", average: { value: 10, spread: 1 }, p95: { value: 12, spread: 1 } } },
    current: { 2: { hash: "def", average: { value: 20, spread: 1 }, p95: { value: 12, spread: 1 } } },
    noise: { 2: ["p95"] },
  };
  const text = comment(metrics(), metrics(), bench);
  assert.match(text, /`rules\.2\.average` \| 10 \| 20 \| ⚠️ \+100\.0%/);
  assert.match(text, /`rules\.2\.hash` \| abc \| def/);
});

test("a number that only one side has is shown", () => {
  const head = metrics({ drawing: { main: { draw_calls: 10, nodes: 20 }, boxes: { nodes: 3 } } });
  assert.match(comment(metrics(), head), /`drawing\.boxes\.nodes` \| - \| 3 \| new \|/);
});

test("different formats are not compared", () => {
  assert.match(comment(metrics(), metrics({ format: 2 })), /^\*\*Numbers:\*\* not compared.*format.*$/);
});

const entry = (number, changes = {}) => ({
  ...metrics(),
  pull_request: number,
  branch: "develop",
  date: `2026-12-${String(number).padStart(2, "0")}T10:00:00+00:00`,
  ...changes,
});

test("the README lists the newest first, with the change from the one before on the same branch", () => {
  const text = readme([entry(1), entry(2, { branch: "main" }), entry(3, { ...heavier() , pull_request: 3, branch: "develop", date: "2026-12-03T10:00:00+00:00" })]);
  const rows = text.split("\n").filter((line) => line.startsWith("| #"));
  assert.deepEqual(rows.map((row) => row.slice(2, 4)), ["#3", "#2", "#1"]);
  assert.match(rows[0], /210<br>⚠️ \+2000\.0%/);
  assert.match(rows[0], /200\.0<br>=/);
  assert.doesNotMatch(rows[1], /%|=/);
});

test("the README stops at 20 merges", () => {
  const text = readme(Array.from({ length: 25 }, (_, i) => entry(i + 1)));
  const rows = text.split("\n").filter((line) => line.startsWith("| #"));
  assert.equal(rows.length, 20);
  assert.ok(rows[19].includes("="), "the 20th is compared with the 21st");
});

test("the README starts with a chart of each number", () => {
  const lines = readme([entry(1)]).split("\n");
  assert.equal(lines[2], '<img src="charts/download.svg" width="360" alt="Download kB of every merge into develop">');
  assert.equal(lines.filter((line) => line.startsWith("<img ")).length, 4);
});

test("the charts have the last 50 merges into develop, oldest first", () => {
  const entries = Array.from({ length: 60 }, (_, i) => entry(i + 1, { date: new Date(Date.UTC(2026, 0, i + 1)).toISOString() }));
  const svg = charts([...entries.reverse(), entry(99, { branch: "main" })])["nodes.svg"];
  assert.equal(svg.match(/<circle class="value"/g).length, 50);
  assert.match(svg, />#11 01-11</);
  assert.match(svg, />#60 03-01</);
  assert.doesNotMatch(svg, /#99/);
});

test("a missing number is a dash in the table and a gap in the chart", () => {
  const without = entry(2, { drawing: {}, size: undefined });
  assert.match(readme([entry(1), without]), /\| #2<br>12-02 develop \| - \| - \| - \| 600<br>= \|/);
  assert.equal(charts([entry(1), without])["nodes.svg"].match(/<circle class="value"/g).length, 1);
});
