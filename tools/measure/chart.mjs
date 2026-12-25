// The SVG chart of one number over merges, for the README of the branch `metrics` (docs/metrics.md).
// One file serves the light and the dark theme: the background is clear and every colour reads on both.
const WIDTH = 360;
const HEIGHT = 180;
const PLOT = { left: 12, right: 348, top: 56, bottom: 144 };
const TEXT = "#767e87";
const LINE = "#2f81f7";
const MARK = "#d1731a";

const has = (point) => Number.isFinite(point?.value);
const rounded = (value) => Number(value.toFixed(1));

function scale(points) {
  const values = points.filter(has).map((point) => point.value);
  const low = Math.min(...values);
  const high = Math.max(...values);
  const step = (PLOT.right - PLOT.left) / Math.max(points.length - 1, 1);
  const x = (index) => rounded(points.length === 1 ? WIDTH / 2 : PLOT.left + index * step);
  const share = (value) => (high === low ? 0.5 : (value - low) / (high - low));
  const y = (value) => rounded(PLOT.bottom - share(value) * (PLOT.bottom - PLOT.top));
  return { low, high, x, y };
}

const text = (x, y, content, extra = "") => `<text x="${x}" y="${y}" fill="${TEXT}"${extra}>${content}</text>`;

// The points between two gaps.
function runs(points) {
  const found = [[]];
  points.forEach((point, index) => {
    if (has(point)) found.at(-1).push({ ...point, index });
    else found.push([]);
  });
  return found.filter((run) => run.length > 0);
}

function lines(points, { x, y }) {
  const paths = runs(points).filter((run) => run.length > 1).map((run) => {
    const corners = run.map((point) => `${x(point.index)},${y(point.value)}`).join(" ");
    return `<polyline points="${corners}" fill="none" stroke="${LINE}" stroke-width="2"/>`;
  });
  const dots = runs(points).flat().map((point) => {
    return `<circle class="value" cx="${x(point.index)}" cy="${y(point.value)}" r="2.5" fill="${LINE}"/>`;
  });
  return [...paths, ...dots];
}

// The merge that differs most from the one right before it. Across a gap or a new format, no single merge did it.
function biggest(points) {
  let found = null;
  points.forEach((point, index) => {
    const before = points[index - 1];
    if (!has(point) || !has(before) || point.format !== before.format) return;
    const by = point.value - before.value;
    if (by !== 0 && Math.abs(by) >= Math.abs(found?.by ?? 0)) found = { index, by, before: before.value, point };
  });
  return found;
}

function mark(points, { x, y }) {
  const found = biggest(points);
  if (!found) return [];
  const { index, by, before, point } = found;
  const signed = (number) => `${number > 0 ? "+" : ""}${rounded(number)}`;
  const percent = before === 0 ? "" : ` (${signed((by / before) * 100)}%)`;
  const label = `${point.merge}: ${signed(by)}${percent}`;
  return [
    `<circle cx="${x(index)}" cy="${y(point.value)}" r="6" fill="none" stroke="${MARK}" stroke-width="2"/>`,
    `<text class="biggest" x="${WIDTH - 12}" y="22" text-anchor="end" fill="${MARK}">${label}</text>`,
  ];
}

function axes(points, { low, high }) {
  const first = points[0];
  const last = points.at(-1);
  const range = low === high ? [] : [text(PLOT.left, PLOT.top - 10, rounded(high)), text(PLOT.left, PLOT.bottom + 16, rounded(low))];
  const newest = points.filter(has).at(-1).value;
  return [
    ...range,
    text(PLOT.right, PLOT.top - 10, `now ${rounded(newest)}`, ' text-anchor="end"'),
    text(PLOT.left, HEIGHT - 4, `${first.merge} ${first.date}`),
    points.length > 1 ? text(PLOT.right, HEIGHT - 4, `${last.merge} ${last.date}`, ' text-anchor="end"') : "",
  ];
}

// `points` are `{ value, merge, date, format }`, oldest first. A value that is not a number leaves a gap.
export function chart(title, points) {
  const body = points.some(has)
    ? [...axes(points, scale(points)), ...lines(points, scale(points)), ...mark(points, scale(points))]
    : [text(WIDTH / 2, 100, "no numbers", ' text-anchor="middle"')];
  return [
    `<svg xmlns="http://www.w3.org/2000/svg" width="${WIDTH}" height="${HEIGHT}" viewBox="0 0 ${WIDTH} ${HEIGHT}" font-family="sans-serif" font-size="13">`,
    text(PLOT.left, 22, title, ' font-weight="bold" font-size="15"'),
    ...body.filter(Boolean),
    "</svg>",
    "",
  ].join("\n");
}
