// Lists the scenes that changed, are new or are gone between two folders of screenshots, and draws one picture
// per changed scene. A folder has the wide screenshots, and the upright ones in `upright/`.
// Usage: node compare.mjs <before-dir> <after-dir> <output-dir> [full]   `full`: draw the pictures at their own size
import { existsSync, mkdirSync, readdirSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { join } from "node:path";
import { PNG } from "pngjs";
import { SHAPES } from "./build.mjs";
import { compareScreens, comparisonPicture } from "./screen-diff.mjs";

const [beforeDir, afterDir, outputDir, size] = process.argv.slice(2);

const percent = (share) => `${share > 0 && share < 0.0001 ? "<0.01" : (share * 100).toFixed(2)}%`;

// Each scene with its screenshots by shape. A folder without any is an error: every scene would look new or gone.
function read(dir) {
  const scenes = new Map();
  for (const { name: shape, folder } of SHAPES) {
    for (const file of readdirSync(join(dir, folder)).filter((name) => name.endsWith(".png"))) {
      const scene = file.slice(0, -".png".length);
      scenes.set(scene, { ...scenes.get(scene), [shape]: PNG.sync.read(readFileSync(join(dir, folder, file))) });
    }
  }
  if (scenes.size === 0) throw new Error(`${dir} has no screenshots`);
  return scenes;
}

for (const dir of [beforeDir, afterDir]) if (!existsSync(dir)) throw new Error(`${dir} does not exist`);
const before = read(beforeDir);
const after = read(afterDir);
const result = compareScreens(before, after);
// The preview comment shows this text too (scripts/preview.sh).
for (const change of result.changed) {
  change.text = Object.entries(change.shares).map(([shape, share]) => `${shape} ${percent(share)}`).join(", ");
}
rmSync(outputDir, { recursive: true, force: true });
mkdirSync(outputDir, { recursive: true });
for (const { scene, shares } of result.changed) {
  const pairs = Object.entries(shares)
    .filter(([, share]) => share > 0)
    .map(([shape]) => [before.get(scene)[shape], after.get(scene)[shape]]);
  const { width, height, data } = comparisonPicture(pairs, size === "full");
  const png = new PNG({ width, height });
  png.data = Buffer.from(data);
  writeFileSync(join(outputDir, `${scene}.png`), PNG.sync.write(png));
}
writeFileSync(join(outputDir, "result.json"), `${JSON.stringify(result)}\n`);

for (const { scene, text } of result.changed) console.log(`changed: ${scene} (${text})`);
for (const scene of result.new) console.log(`new: ${scene}`);
for (const scene of result.gone) console.log(`gone: ${scene}`);
console.log(`${result.changed.length} changed, ${result.new.length} new, ${result.gone.length} gone, ${result.same.length} the same`);
