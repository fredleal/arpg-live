// Tests of scripts/preview.sh: what it deploys and what the comment on the pull request says.
import assert from "node:assert/strict";
import { chmodSync, rmSync } from "node:fs";
import { test } from "node:test";
import { repo, sandbox } from "./sandbox.mjs";

const taskfile = "tasks:\n  export:panel:\n    cmds: [panel]\n  export:web:\n    cmds: [web]\n";
const workflow = "- uses: chickensoft-games/setup-godot@abc\n  with:\n    version: 4.8.0\n";
const oldComment = "<!-- pr-preview -->\n<!-- preview old-preview.vercel.app 0123456789abcdef abcdef0123456 -->";

// A commit with the base and one on top with the pull request, plus what CI downloads before this script.
function preview(context, { changed = true, base = "develop", state = "open", comment, ...options } = {}) {
  const box = sandbox(context);
  box.write("game/main.gd", "1");
  box.write("Taskfile.yml", options.taskfile ?? taskfile);
  box.write(".github/workflows/godot-build-web.yml", workflow);
  box.write("tools/web/node_modules/.bin/vercel", '#!/bin/sh\nexec vercel "$@"\n');
  box.git(".", "init", "--quiet");
  box.git(".", "add", "game", "Taskfile.yml", ".github");
  box.git(".", "commit", "--quiet", "-m", "base");
  box.write(changed ? "game/main.gd" : "README.md", "2");
  for (const [path, text] of Object.entries(options.files ?? {})) box.write(path, text);
  for (const scene of options.scenes ?? []) box.write(`game/tests/scenes/${scene}.tscn`, "scene");
  box.git(".", "add", changed ? "game" : "README.md");
  box.git(".", "commit", "--quiet", "-m", "pull request");
  for (const scene of options.pictured ?? ["start"]) box.write(`build/evidence/${scene}.png`, "png");
  box.write("build/evidence/replays/.keep", "");
  box.json("gh.json", {
    [`GET repos/${repo}/pulls/5`]: { state, head: { sha: "1234567aaaa" }, base: { ref: base }, body: options.body ?? null },
    [`GET repos/${repo}/git/ref/heads/evidence`]: {},
    [`GET repos/${repo}/issues/5/comments`]: comment
      ? [{ id: 7, user: { login: "github-actions[bot]" }, body: comment }]
      : [],
  });
  box.write("game.txt", "another game");
  chmodSync(`${box.dir}/tools/web/node_modules/.bin/vercel`, 0o755);
  const run = (action) => box.run("preview.sh", [action, "5"], { extra: { VERCEL_TOKEN: "stand-in" } });
  const written = () => box.calls().find((call) => call.method !== "GET" && call.path.includes("/issues/"))?.fields.body;
  const publish = async () => {
    const result = await run("publish");
    assert.equal(result.status, 0, result.stderr);
    return written() ?? "";
  };
  const deploys = () => box.calls().filter((call) => call.tool === "vercel" && call.method === "deploy").length;
  const removed = () => box.calls().filter((call) => call.method === "remove").map((call) => call.path);
  const details = async () => {
    const result = await box.run("preview.sh", ["details", "5"], { extra: { HEAD_SHA: "1234567aaaa" } });
    assert.equal(result.status, 0, result.stderr);
    return written() ?? "";
  };
  return { ...box, runScript: box.run, run, publish, details, written, deploys, removed };
}

// The comment that `publish` leaves, which `details` completes.
const waiting = (context) => preview(context).publish();
const headings = (markdown) => [...markdown.matchAll(/^#### (.*)$/gm)].map(([, heading]) => heading);
// What a reader sees without opening anything.
const unfolded = (markdown) => markdown.replace(/<details>[^]*?<\/details>/g, "");

test("a changed game gets a new preview and loses the old one", async (context) => {
  const box = preview(context);
  box.json("vercel.json", { previews: ["old-preview.vercel.app", "new-preview.vercel.app"] });
  const body = await box.publish();
  assert.match(body, /\[Play this version\]\(https:\/\/new-preview\.vercel\.app\).*`1234567`/);
  assert.equal(box.deploys(), 1);
  assert.deepEqual(box.removed(), ["old-preview.vercel.app"]);
});

test("the same game as the last preview keeps its link", async (context) => {
  const first = preview(context);
  const [line, game] = (await first.publish()).match(/<!-- preview \S+ (\S+) \S+ -->/);
  assert.ok(game);
  const second = preview(context, { comment: `<!-- pr-preview -->\n${line}` });
  assert.match(await second.publish(), /the game has not changed since/);
  assert.equal(second.deploys(), 0);
});

test("the same game as the base is not deployed", async (context) => {
  const box = preview(context, { changed: false });
  assert.match(await box.publish(), /does not change the game\.\*\* \[Staging\].* had another version/);
  assert.equal(box.deploys(), 0);
});

test("a game that staging already has links to staging", async (context) => {
  const first = preview(context);
  const game = (await first.publish()).match(/<!-- preview \S+ (\S+) \S+ -->/)[1];
  const box = preview(context);
  box.write("game.txt", `${game}\n`);
  assert.match(await box.publish(), /\[Play this version on staging\]/);
  assert.equal(box.deploys(), 0);
});

test("the comment says it could not check when staging does not answer", async (context) => {
  const box = preview(context, { changed: false });
  rmSync(`${box.dir}/game.txt`);
  const body = await box.publish();
  assert.match(body, /could not check/);
  assert.doesNotMatch(body, /another version/);
});

test("at the daily limit the old preview stays and is called out of date", async (context) => {
  const box = preview(context, { comment: oldComment });
  box.json("vercel.json", { deploy: "limit" });
  assert.match(await box.publish(), /\*\*Out of date:\*\*.*`abcdef0`.*old-preview\.vercel\.app/);
});

test("at the daily limit without an old preview there is no link", async (context) => {
  const box = preview(context);
  box.json("vercel.json", { deploy: "limit" });
  assert.match(await box.publish(), /\*\*No link to play:\*\*/);
});

test("another error of Vercel fails and writes no comment", async (context) => {
  const box = preview(context);
  box.json("vercel.json", { deploy: "error" });
  const result = await box.run("publish");
  assert.notEqual(result.status, 0);
  assert.match(result.stderr, /something else/);
  assert.equal(box.written(), undefined);
});

test("nothing is published for a closed pull request", async (context) => {
  const box = preview(context, { state: "closed" });
  assert.equal(await box.publish(), "");
  assert.equal(box.deploys(), 0);
});

test("the pictures and numbers come later, only in the comment of the same commit", async (context) => {
  const comment = await preview(context).publish();
  assert.match(comment, /Pictures and numbers:\*\* CI is still making them/);
  assert.doesNotMatch(comment, /<img/);
  for (const [sha, written] of [["1234567aaaa", true], ["7654321aaaa", false]]) {
    const box = preview(context, { comment, body: "Pictures: start" });
    box.write("build/metrics-out/comment.md", "| nodes | 1 & 2 |\n");
    const result = await box.runScript("preview.sh", ["details", "5"], { extra: { HEAD_SHA: sha } });
    assert.equal(result.status, 0, result.stderr);
    const body = box.written();
    if (!written) assert.equal(body, undefined);
    else assert.match(body, /Play this version[^]*\| nodes \| 1 & 2 \|\n[^]*\n\n<img width="600" alt="start"/);
    assert.doesNotMatch(body ?? "", /still making them/);
  }
});

test("without a comparison only the scenes of the pull request are shown", async (context) => {
  const pictured = ["start", "archer", "boss", "marks", "town"];
  const body = "Text\r\n\r\nPictures: boss, ../secret, nothing\r\n";
  const box = preview(context, { comment: await waiting(context), pictured, scenes: ["marks"], body });
  const comment = await box.details();
  assert.deepEqual(headings(comment), ["boss", "marks"]);
  assert.equal(box.calls().filter((call) => call.method === "PUT").length, 4); // wide and upright
});

test("an edited script shows every scene that uses it", async (context) => {
  const files = {
    "game/tests/scenes/hints.gd": "script",
    "game/tests/scenes/hint_walk.tscn": 'path="res://tests/scenes/hints.gd"',
    "game/tests/scenes/hint_dash.tscn": 'path="res://tests/scenes/hints.gd"',
    "game/tests/scenes/boss.tscn": 'path="res://tests/scenes/boss.gd"',
  };
  const box = preview(context, { comment: await waiting(context), pictured: ["boss", "hint_dash", "hint_walk"], files, scenes: [] });
  box.git(".", "commit", "--quiet", "--allow-empty", "-m", "scenes already there");
  box.write("game/tests/scenes/hints.gd", "changed");
  box.git(".", "commit", "--quiet", "-am", "pull request");
  assert.deepEqual(headings(await box.details()), ["hint_dash", "hint_walk"]);
});

test("a comparison that failed is told, except into night, where none is made", async (context) => {
  for (const [base, told] of [["develop", true], ["night", false]]) {
    const comment = await preview(context, { comment: await waiting(context), base }).details();
    assert.equal(comment.includes("comparison with the base did not run"), told, base);
  }
});

test("a pull request without scenes of its own shows no picture and says how to ask for one", async (context) => {
  const comment = await preview(context, { comment: await waiting(context), pictured: ["start", "boss"] }).details();
  assert.doesNotMatch(comment, /<img/);
  assert.match(comment, /`Pictures: /);
});

test("a comparison shows the scenes that changed most and folds the rest", async (context) => {
  const scenes = ["a", "b", "c", "d", "e", "f", "g", "h"];
  const box = preview(context, { comment: await waiting(context), pictured: [...scenes, "same", "loading"] });
  const changed = scenes.map((scene, index) => ({ scene, text: `${index}%`, shares: { wide: index / 100, upright: 0 } }));
  box.json("build/screens/changes/result.json", { changed, new: [], gone: [], same: ["same"] });
  for (const scene of scenes) box.write(`build/screens/changes/${scene}.png`, "png");
  const comment = await box.details();
  const shown = headings(unfolded(comment)).map((heading) => heading.slice(0, "Changed: h".length));
  assert.deepEqual(shown, ["Changed: h", "Changed: g", "Changed: f", "Changed: e", "Changed: d", "Changed: c"]);
  for (const folded of ["Changed: a", "Unchanged: same", "Not compared: loading"]) assert.ok(comment.includes(folded), folded);
});

test("a few changes stay open, and the unchanged names are folded", async (context) => {
  const box = preview(context, { comment: await waiting(context), pictured: ["a", "same"] });
  box.json("build/screens/changes/result.json", { changed: [], new: ["a"], gone: [], same: ["same"] });
  const comment = await box.details();
  assert.match(unfolded(comment), /New: a/);
  assert.doesNotMatch(unfolded(comment), /Unchanged/);
});

test("closing a pull request forgets the folded pictures", async (context) => {
  const comment = '<!-- pr-preview -->\n#### boss\n<img alt="boss">\n<details><summary>More</summary>\n\n#### town\n<img alt="town">\n</details>';
  const box = preview(context, { comment });
  await box.run("remove");
  assert.deepEqual(headings(box.written()), ["boss"]);
});

test("the laboratory gets an address of its own from the name of its branch", async (context) => {
  const box = preview(context);
  box.write("build/web/index.service.worker.js", "worker");
  box.write("game.txt", "worker"); // what the address serves
  const extra = { VERCEL_TOKEN: "stand-in", GITHUB_STEP_SUMMARY: `${box.dir}/summary.md` };
  const result = await box.runScript("preview.sh", ["lab", "lab/descent"], { extra });
  assert.equal(result.status, 0, result.stderr);
  assert.match(result.stdout, /https:\/\/arpg-live-lab-descent\.vercel\.app/);
  assert.equal(box.deploys(), 1);
  for (const branch of ["develop", "lab/", "lab/A b", "lab/a/b"]) {
    assert.notEqual((await box.runScript("preview.sh", ["lab", branch], { extra })).status, 0, branch);
  }
  assert.equal(box.deploys(), 1);
});

test("closing a pull request deletes its previews and keeps the screenshots", async (context) => {
  const box = preview(context, { comment: '<!-- pr-preview -->\n#### start\n<img alt="start">' });
  box.json("vercel.json", { previews: ["old-preview.vercel.app"] });
  const result = await box.run("remove");
  assert.equal(result.status, 0, result.stderr);
  assert.deepEqual(box.removed(), ["old-preview.vercel.app"]);
  assert.match(box.written(), /its preview was deleted[^]*#### start[^]*<img alt="start">/);
});

for (const missing of ["panel", "web"]) {
  test(`the script stops when the task export:${missing} is missing`, async (context) => {
    const box = preview(context, { taskfile: taskfile.replace(`export:${missing}:`, "other:") });
    const result = await box.run("publish");
    assert.notEqual(result.status, 0);
    assert.match(result.stderr, new RegExp(`export:${missing}`));
    assert.equal(box.deploys(), 0);
  });
}
