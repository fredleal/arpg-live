import assert from "node:assert/strict";
import { mkdirSync, mkdtempSync, readFileSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { test } from "node:test";
import { PNG } from "pngjs";
import { failures, shrinkFolder } from "./golden.mjs";

test("every scene that differs from its approved pictures is a failure that names it", () => {
  const result = { changed: [{ scene: "loot", text: "wide 2.00%" }], new: ["boss"], gone: ["looks"], same: ["dungeon"] };
  assert.deepEqual(failures(result), [
    "loot changed (wide 2.00%)",
    "boss has no approved picture",
    "looks was not pictured",
  ]);
});

test("equal pictures are no failure", () => {
  assert.deepEqual(failures({ changed: [], new: [], gone: [], same: ["dungeon"] }), []);
});

test("the pictures of both shapes are kept at half size", () => {
  const dir = mkdtempSync(join(tmpdir(), "golden-"));
  for (const folder of ["full/upright", "small"]) mkdirSync(join(dir, folder), { recursive: true });
  const picture = PNG.sync.write(new PNG({ width: 4, height: 2 }));
  writeFileSync(join(dir, "full", "loot.png"), picture);
  writeFileSync(join(dir, "full", "upright", "loot.png"), picture);
  shrinkFolder(join(dir, "full"), join(dir, "small"));
  for (const file of ["loot.png", "upright/loot.png"]) {
    const { width, height } = PNG.sync.read(readFileSync(join(dir, "small", file)));
    assert.deepEqual([width, height], [2, 1]);
  }
});
