// Compares screenshots as plain pixels: `{ width, height, data }` with 4 bytes per pixel. It reads no file.
const GAP = 16;
const MARK = [255, 0, 255, 255];
const BACKGROUND = [128, 128, 128, 255];

// A pixel changed if any of its values did: two runs of the same build draw the same bytes.
export function diffPixels(before, after) {
  const changed = new Uint8Array(after.width * after.height);
  if (before.width !== after.width || before.height !== after.height) {
    return { share: 1, changed: changed.fill(1) };
  }
  let count = 0;
  for (let i = 0; i < changed.length; i++) {
    for (let byte = i * 4; byte < i * 4 + 4; byte++) {
      if (before.data[byte] === after.data[byte]) continue;
      changed[i] = 1;
      count++;
      break;
    }
  }
  return { share: count / changed.length, changed };
}

// `before` and `after` map a scene to its screenshots by shape, such as `{ wide, upright }`.
export function compareScreens(before, after) {
  const result = { changed: [], new: [], gone: [...before.keys()].filter((scene) => !after.has(scene)).sort(), same: [] };
  for (const scene of [...after.keys()].sort()) {
    if (!before.has(scene)) {
      result.new.push(scene);
      continue;
    }
    const shares = {};
    for (const [shape, image] of Object.entries(after.get(scene))) {
      shares[shape] = diffPixels(before.get(scene)[shape], image).share;
    }
    if (Object.values(shares).some((share) => share > 0)) result.changed.push({ scene, shares });
    else result.same.push(scene);
  }
  return result;
}

// The share of a half-size picture that may differ: 5 of its 640 x 360 pixels. The same game drawn on another machine
// can differ by one or two beside a light.
const STRAY = 5 / (640 * 360);
const isStray = ({ shares }) => Object.values(shares).every((share) => share <= STRAY);

// What `compareScreens` found, as one line for each scene that does not look like its approved picture. `text` is
// the share of changed pixels, which compare.mjs adds.
export const failures = (result) => [
  ...result.changed.filter((change) => !isStray(change)).map(({ scene, text }) => `${scene} changed (${text})`),
  ...result.new.map((scene) => `${scene} has no approved picture`),
  ...result.gone.map((scene) => `${scene} was not pictured`),
];

const blank = (width, height) => ({ width, height, data: new Uint8Array(width * height * 4).fill(255) });

// Half the width and height, each pixel the average of four.
export function half(image) {
  const small = blank(Math.ceil(image.width / 2), Math.ceil(image.height / 2));
  for (let y = 0; y < small.height; y++) {
    for (let x = 0; x < small.width; x++) {
      const columns = [2 * x, Math.min(2 * x + 1, image.width - 1)];
      const rows = [2 * y, Math.min(2 * y + 1, image.height - 1)];
      for (let value = 0; value < 4; value++) {
        const sum = rows.flatMap((row) => columns.map((column) => image.data[(row * image.width + column) * 4 + value]));
        small.data[(y * small.width + x) * 4 + value] = Math.round(sum.reduce((total, each) => total + each) / 4);
      }
    }
  }
  return small;
}

// A copy, because `difference` draws into what it gets.
const whole = (image) => ({ ...image, data: Uint8Array.from(image.data) });

// The new picture in dim gray, with the changed pixels in a color that stands out.
function difference(before, after, shrink) {
  const { changed } = diffPixels(before, after);
  const image = shrink(after);
  const scale = Math.round(after.width / image.width);
  for (let i = 0; i < image.data.length; i += 4) {
    const gray = 64 + Math.round((image.data[i] + image.data[i + 1] + image.data[i + 2]) / 12);
    image.data.set([gray, gray, gray, 255], i);
  }
  changed.forEach((isChanged, i) => {
    if (!isChanged) return;
    const x = Math.floor((i % after.width) / scale);
    const y = Math.floor(i / after.width / scale);
    image.data.set(MARK, (y * image.width + x) * 4);
  });
  return image;
}

function paste(target, image, left, top) {
  for (let y = 0; y < image.height; y++) {
    const row = image.data.subarray(y * image.width * 4, (y + 1) * image.width * 4);
    target.data.set(row, ((top + y) * target.width + left) * 4);
  }
}

// One row per pair of `[before, after]`: before, after and the difference, at half size, or as they are with
// `fullSize`, for pictures that are already small.
export function comparisonPicture(pairs, fullSize = false) {
  const shrink = fullSize ? whole : half;
  const rows = pairs.map(([before, after]) => [shrink(before), shrink(after), difference(before, after, shrink)]);
  const widthOf = (row) => row.reduce((sum, image) => sum + image.width + GAP, -GAP);
  const heightOf = (row) => Math.max(...row.map((image) => image.height));
  const picture = blank(Math.max(...rows.map(widthOf)), rows.reduce((sum, row) => sum + heightOf(row) + GAP, -GAP));
  for (let i = 0; i < picture.data.length; i += 4) picture.data.set(BACKGROUND, i);
  let top = 0;
  for (const row of rows) {
    let left = 0;
    for (const image of row) {
      paste(picture, image, left, top);
      left += image.width + GAP;
    }
    top += heightOf(row) + GAP;
  }
  return picture;
}
