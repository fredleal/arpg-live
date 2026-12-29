import assert from "node:assert/strict";
import { test } from "node:test";
import { compareScreens, comparisonPicture, diffPixels, failures } from "./screen-diff.mjs";

const BLACK = [0, 0, 0, 255];
const WHITE = [255, 255, 255, 255];
const picture = (width, height, pixels) => ({ width, height, data: Uint8Array.from(pixels.flat()) });
const black = picture(2, 2, [BLACK, BLACK, BLACK, BLACK]);
const oneWhite = picture(2, 2, [BLACK, WHITE, BLACK, BLACK]);
const screens = (wide, upright = black) => ({ wide, upright });

test("equal pictures have no changed pixels", () => {
  assert.equal(diffPixels(black, black).share, 0);
});

test("the share is the changed pixels of all pixels", () => {
  const { share, changed } = diffPixels(black, oneWhite);
  assert.equal(share, 0.25);
  assert.deepEqual([...changed], [0, 1, 0, 0]);
});

test("pictures of another size changed everywhere", () => {
  assert.equal(diffPixels(black, picture(1, 1, [BLACK])).share, 1);
});

test("scenes are listed as changed, new, gone or the same", () => {
  const before = new Map([["a", screens(black)], ["b", screens(black)], ["old", screens(black)]]);
  const after = new Map([["b", screens(black, oneWhite)], ["a", screens(black)], ["new", screens(black)]]);
  assert.deepEqual(compareScreens(before, after), {
    changed: [{ scene: "b", shares: { wide: 0, upright: 0.25 } }],
    new: ["new"],
    gone: ["old"],
    same: ["a"],
  });
});

test("the picture has before, after and difference side by side at half size", () => {
  const { width, height, data } = comparisonPicture([[black, oneWhite]]);
  assert.deepEqual([width, height], [1 + 16 + 1 + 16 + 1, 1]);
  const at = (x) => [...data.slice(x * 4, x * 4 + 4)];
  assert.deepEqual(at(0), BLACK);
  assert.deepEqual(at(17), [64, 64, 64, 255]);
  assert.deepEqual(at(34), [255, 0, 255, 255]);
});

test("each changed shape is a row of the picture", () => {
  const { height } = comparisonPicture([[black, oneWhite], [black, oneWhite]]);
  assert.equal(height, 1 + 16 + 1);
});

test("a small picture is shown at its own size, with the changed pixels marked", () => {
  const { width, data } = comparisonPicture([[black, oneWhite]], true);
  assert.equal(width, 3 * 2 + 2 * 16);
  // The second pixel of the difference, after two pictures and two gaps.
  assert.deepEqual([...data.slice((2 * (2 + 16) + 1) * 4, (2 * (2 + 16) + 2) * 4)], [255, 0, 255, 255]);
  assert.deepEqual(oneWhite.data.slice(0, 4), Uint8Array.from(BLACK));
});

test("every scene that differs from its approved pictures is a failure that names it", () => {
  const result = { changed: [{ scene: "loot", shares: { wide: 0.02 }, text: "wide 2.00%" }], new: ["boss"], gone: ["looks"], same: ["dungeon"] };
  assert.deepEqual(failures(result), [
    "loot changed (wide 2.00%)",
    "boss has no approved picture",
    "looks was not pictured",
  ]);
  assert.deepEqual(failures({ changed: [], new: [], gone: [], same: ["dungeon"] }), []);
});

test("a few stray pixels in each picture are no failure, one more is", () => {
  const changed = (pixels) => ({
    changed: [{ scene: "floor_2", shares: { wide: 0, upright: pixels / (360 * 640) }, text: "" }], new: [], gone: [], same: [],
  });
  assert.deepEqual(failures(changed(1)), []);
  assert.deepEqual(failures(changed(5)), []);
  assert.equal(failures(changed(6)).length, 1);
});
