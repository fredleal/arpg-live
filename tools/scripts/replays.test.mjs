// Tests which recordings `task replay:gif` draws (docs/recordings.md).
import assert from "node:assert/strict";
import { test } from "node:test";
import { sandbox } from "./sandbox.mjs";

const folder = "game/tests/recordings";

// A repository with three recordings and one commit after them, which `change` makes.
function repository(context, change) {
  const box = sandbox(context);
  for (const name of ["boss", "dungeon_win", "walk"]) {
    box.write(`${folder}/${name}.json`, "{}");
    box.write(`${folder}/${name}.hash`, "1");
  }
  const commit = () => {
    box.git(".", "add", "--all");
    box.git(".", "commit", "--quiet", "--allow-empty", "--message", "test: a commit");
  };
  box.git(".", "init", "--quiet");
  commit();
  change(box);
  commit();
  return async (...args) => {
    const { status, stdout, stderr } = await box.run("replays.sh", args);
    assert.equal(status, 0, stderr);
    return stdout.trim().split("\n").map((path) => path.replace(`${folder}/`, ""));
  };
}

test("without a ref all recordings are drawn", async (context) => {
  const drawn = repository(context, () => {});
  assert.deepEqual(await drawn(), ["boss.json", "dungeon_win.json", "walk.json"]);
});

test("without a changed recording one whole run is still drawn", async (context) => {
  const drawn = repository(context, (box) => box.write("game/a.gd", "pass"));
  assert.deepEqual(await drawn("HEAD^1"), ["dungeon_win.json"]);
});

test("a new recording and one with a new hash are drawn", async (context) => {
  const drawn = repository(context, (box) => {
    box.write(`${folder}/new.json`, "{}");
    box.write(`${folder}/walk.hash`, "2");
  });
  assert.deepEqual(await drawn("HEAD^1"), ["dungeon_win.json", "new.json", "walk.json"]);
});

test("a recording that was removed is not drawn", async (context) => {
  const drawn = repository(context, (box) => box.git(".", "rm", "--quiet", `${folder}/boss.json`, `${folder}/boss.hash`));
  assert.deepEqual(await drawn("HEAD^1"), ["dungeon_win.json"]);
});

test("the parts share out all recordings, and none is drawn twice", async (context) => {
  const drawn = repository(context, () => {});
  assert.deepEqual(await drawn("", "1/2"), ["boss.json", "walk.json"]);
  assert.deepEqual(await drawn("", "2/2"), ["dungeon_win.json"]);
});

test("a part can be empty, when fewer recordings changed than there are parts", async (context) => {
  const drawn = repository(context, () => {});
  assert.deepEqual(await drawn("HEAD^1", "1/2"), ["dungeon_win.json"]);
  assert.deepEqual(await drawn("HEAD^1", "2/2"), [""]);
});

test("a part that does not exist is refused", async (context) => {
  const drawn = repository(context, () => {});
  for (const part of ["0/2", "3/2", "half"]) await assert.rejects(drawn("", part), /There is no part/);
});
