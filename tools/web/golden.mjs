// The golden pictures (docs/golden.md): shrinks new screenshots to the size the approved ones are kept at, and
// turns the result of compare.mjs into failures. scripts/golden.sh runs it.
// Usage: node golden.mjs shrink <screenshot-dir> <output-dir>
//        node golden.mjs check <result.json>   fails if any scene differs from its approved pictures
import { mkdirSync, readdirSync, readFileSync, writeFileSync } from "node:fs";
import { join, resolve } from "node:path";
import { fileURLToPath } from "node:url";
import { PNG } from "pngjs";
import { SHAPES } from "./build.mjs";
import { half } from "./screen-diff.mjs";

export function shrinkFolder(fromDir, toDir) {
  for (const { folder } of SHAPES) {
    mkdirSync(join(toDir, folder), { recursive: true });
    for (const file of readdirSync(join(fromDir, folder)).filter((name) => name.endsWith(".png"))) {
      const { width, height, data } = half(PNG.sync.read(readFileSync(join(fromDir, folder, file))));
      const small = new PNG({ width, height });
      small.data = Buffer.from(data);
      // The pictures are opaque: without the fourth value of each pixel the files are smaller.
      writeFileSync(join(toDir, folder, file), PNG.sync.write(small, { colorType: 2 }));
    }
  }
}

export const failures = (result) => [
  ...result.changed.map(({ scene, text }) => `${scene} changed (${text})`),
  ...result.new.map((scene) => `${scene} has no approved picture`),
  ...result.gone.map((scene) => `${scene} was not pictured`),
];

function check(resultFile) {
  const found = failures(JSON.parse(readFileSync(resultFile, "utf8")));
  for (const failure of found) console.log(`::error::Golden picture: ${failure}`);
  if (found.length === 0) return console.log("The pictures are the approved ones.");
  console.log("Before, after and difference of each scene are in build/golden/changes (in CI: the artifact `golden`).");
  console.log("If the change is on purpose: task golden:accept, then commit tools/web/golden (docs/golden.md).");
  process.exitCode = 1;
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  const [command, ...paths] = process.argv.slice(2);
  if (command === "shrink") shrinkFolder(...paths);
  else if (command === "check") check(...paths);
  else throw new Error(`Unknown command: ${command}`);
}
