// Turns the screen in the middle of a fight, from upright to wide and back, in the sizes of two phones, with the
// scene `turn` (game/tests/scenes/turn.gd). Fails if the run does not go on, a button leaves the screen, a tap on
// a drawn button does not reach it, or a finger that was down leaves the hero walking. The page has no
// `viewport-fit=cover` (checked by phone.mjs), so the browser keeps the whole of it inside the safe area.
// Saves screenshots before, during and after each turn.
import { mkdirSync } from "node:fs";
import { join } from "node:path";
import { callScene, waitForStart } from "./build.mjs";

const PHONES = [
  { name: "iphone", width: 390, height: 844 },
  { name: "android", width: 412, height: 915 },
];
// Parts of the names of the buttons that a fight shows. The pause is there too.
const BUTTONS = ["Menu/Pause", "Dash/Layer/Button", "PotionButton/Drink", "Attack/Button", "Skills/Skill1"];
// The ways to drag the thumb, right and down, and how many pixels.
const WAYS = [[0, 1], [0, -1], [1, 0], [-1, 0]];
const DRAGGED = 60;
const TIMEOUT_MS = 30_000;
const WALK_MS = 5_000;
// `SimActor.Order.NONE` and `MOVE`.
const [STANDS, WALKS] = [0, 1];
// The run is watched for this many ticks after a turn, or a few more on a slow machine.
const WATCHED_TICKS = 30;
// In meters per tick. A hero who walks makes 0.067 (4 meters a second), and the short steps of the sword's hits
// (`StrideRules`), which need no order, make 0.023 at most.
const WALKING_PACE = 0.033;

function expect(condition, message) {
  if (!condition) throw new Error(message);
}

const read = (page) => callScene(page, "turnState", [], "turnStateAnswer", TIMEOUT_MS);

async function until(page, what, holds, timeout = TIMEOUT_MS) {
  const deadline = performance.now() + timeout;
  let state;
  while (!holds((state = await read(page)))) {
    expect(performance.now() < deadline, `${what}: ${JSON.stringify(state)}`);
    await page.waitForTimeout(100);
  }
  return state;
}

// Where the middle of a button is, in the pixels of the page.
async function middle(page, state, name) {
  const found = Object.keys(state.buttons).find((path) => path.includes(name));
  expect(found, `there is no button ${name}: ${Object.keys(state.buttons)}`);
  const canvas = await page.locator("#canvas").boundingBox();
  const scale = canvas.width / state.screen[0];
  const [x, y, width, height] = state.buttons[found];
  return [canvas.x + (x + width / 2) * scale, canvas.y + (y + height / 2) * scale];
}

// A finger on the page. `touch` is the session that made the page a touchscreen.
const down = (touch, [x, y]) => touch.send("Input.dispatchTouchEvent", { type: "touchStart", touchPoints: [{ x, y }] });
const drag = (touch, [x, y]) => touch.send("Input.dispatchTouchEvent", { type: "touchMove", touchPoints: [{ x, y }] });
const up = (touch) => touch.send("Input.dispatchTouchEvent", { type: "touchEnd", touchPoints: [] });

async function tap(page, touch, state, name) {
  await down(touch, await middle(page, state, name));
  await up(touch);
}

// Every button is on the screen, and a tap where the dash and the pause are drawn reaches them.
async function checkButtons(page, touch, shape) {
  const state = await until(page, `${shape}: the dash is not ready`, (now) => now.tick >= now.dashReady);
  const [wide, high] = state.screen;
  const { width, height } = page.viewportSize();
  expect(wide > high === width > height, `${shape}: the game did not take the new shape: ${state.screen}`);
  for (const name of BUTTONS) await middle(page, state, name);
  for (const [name, [x, y, w, h]] of Object.entries(state.buttons)) {
    expect(x >= 0 && y >= 0 && x + w <= wide && y + h <= high, `${shape}: ${name} leaves the screen`);
  }
  await tap(page, touch, state, "Dash/Layer/Button");
  await until(page, `${shape}: a tap on the dash does nothing`, (now) => now.dashReady > state.dashReady);
  await tap(page, touch, state, "Menu/Pause");
  const paused = await until(page, `${shape}: a tap on the pause does nothing`, (now) => now.paused);
  await tap(page, touch, paused, "Resume");
  await until(page, `${shape}: a tap on resume does nothing`, (now) => !now.paused);
}

// Drags a thumb and leaves it down, and gives the state in which the hero walks. A hero beside a wall does not walk
// into it, so another way is tried then.
async function dragThumb(page, touch, shape) {
  const [x, y] = [page.viewportSize().width * 0.2, page.viewportSize().height * 0.6];
  let failure;
  for (const [right, low] of WAYS) {
    await down(touch, [x, y]);
    await drag(touch, [x + right * DRAGGED, y + low * DRAGGED]);
    try {
      return await until(page, `${shape}: a dragged thumb does not walk the hero`, (now) => now.order === WALKS, WALK_MS);
    } catch (error) {
      failure = error;
      await up(touch);
    }
  }
  throw failure;
}

// Turns the screen while a thumb walks the hero.
async function turn(page, touch, size, shape, picture) {
  const before = await dragThumb(page, touch, shape);
  await page.screenshot({ path: picture("before") });
  await page.setViewportSize(size);
  await page.screenshot({ path: picture("during") });
  const going = await until(page, `${shape}: the run does not go on`, (now) => !now.held && now.tick > before.tick);
  // At once, not when it gets to where the finger was.
  const after = await until(page, `${shape}: the run stopped`, (now) => now.tick > going.tick + 2);
  expect(after.order === STANDS, `${shape}: the hero still walks`);
  const later = await until(page, `${shape}: the run stopped`, (now) => now.tick > after.tick + WATCHED_TICKS);
  const moved = Math.hypot(later.hero[0] - after.hero[0], later.hero[1] - after.hero[1]);
  const walked = moved > (later.tick - after.tick) * WALKING_PACE;
  expect(later.order === STANDS && !walked, `${shape}: the hero walks on, ${moved.toFixed(2)} m`);
  await up(touch);
  await page.screenshot({ path: picture("after") });
  await checkButtons(page, touch, shape);
}

async function checkPhone(page, { name, width, height }, folder) {
  const touch = await page.context().newCDPSession(page);
  await touch.send("Emulation.setTouchEmulationEnabled", { enabled: true, maxTouchPoints: 5 });
  // The game asks only when it starts whether the screen is touched.
  await page.reload();
  await waitForStart(page);
  await page.waitForFunction(() => window.turnState, null, { timeout: TIMEOUT_MS });
  const tip = await until(page, `${name}: the first upright run says nothing about playing wide`, (now) => now.tip);
  await page.screenshot({ path: join(folder, `${name}-tip.png`) });
  await tap(page, touch, tip, "TurnGuard");
  await until(page, `${name}: the tip does not close`, (now) => !now.tip);
  const picture = (way) => (moment) => join(folder, `${name}-${way}-${moment}.png`);
  await turn(page, touch, { width: height, height: width }, `${name} to wide`, picture("to-wide"));
  await turn(page, touch, { width, height }, `${name} to upright`, picture("to-upright"));
  expect(!(await read(page)).tip, `${name}: the tip came back`);
}

export async function checkTurns(site, folder) {
  mkdirSync(folder, { recursive: true });
  for (const phone of PHONES) {
    const viewport = { width: phone.width, height: phone.height };
    const { page, context, logs, errors } = await site.loadPage(viewport, "?scene=turn&light=low", "en-US");
    try {
      await checkPhone(page, phone, folder);
      expect(errors.length === 0, `${phone.name}: the game printed errors to the browser console`);
    } catch (error) {
      throw new Error(`${error.message}\n${logs.join("\n")}`);
    } finally {
      await context.close();
    }
  }
}
