// Демо гибрида pixel-game: все четыре инструмента в одном кадре 320×180.
//   кошка — плоский спрайт pixel-art-studio (pixel-art/cat), машинка — стопка sprite-stacking (stacks/car),
//   листопад, дым, искры и монеты — эффекты pixelfx живым кодом, звуки — earshot (sfx/*.wav).
// Одно событие = эффект + звук (CLAUDE.md, «Гибрид»). Клик: по машине — гудок и облачко, по кошке — «мяу»
// и вспышка, по траве — монеты.
import { createFrame, clearFrame, createFx, composite } from "pixelfx";
import * as leaves from "pixelfx/fx/weather/falling-leaves.js";
import * as poof from "pixelfx/fx/spawn/poof.js";
import * as burst from "pixelfx/fx/pickups/collect-burst.js";
import * as coins from "pixelfx/fx/spawn/coin-drop.js";
import { loadStack, drawStack } from "./stack.js";

const GW = 320, GH = 180, SQUASH = 0.75;
const view = document.getElementById("game");
const ctx = view.getContext("2d");
const fxCanvas = Object.assign(document.createElement("canvas"), { width: GW, height: GH });
const fxCtx = fxCanvas.getContext("2d");

const img = (src) => new Promise((ok, no) => { const i = new Image(); i.onload = () => ok(i); i.onerror = () => no(new Error("нет " + src)); i.src = src; });
const pixels = (i) => { const c = Object.assign(document.createElement("canvas"), { width: i.width, height: i.height }); const g = c.getContext("2d"); g.drawImage(i, 0, 0); return g.getImageData(0, 0, i.width, i.height).data; };
const sound = (name) => { const a = new Audio(`../sfx/${name}.wav`); a.preload = "auto"; return () => { const b = a.cloneNode(); b.volume = 0.8; b.play().catch(() => {}); }; };

// целый множитель под окно: только 1×, 2×, 3×… — пиксели не размазываются
function fit() {
  const k = Math.max(1, Math.floor(Math.min((innerWidth - 32) / GW, (innerHeight - 120) / GH)));
  view.style.width = GW * k + "px"; view.style.height = GH * k + "px";
}
addEventListener("resize", fit); fit();

// ---- фон: трава с кочками и земляное кольцо, по которому ездит машина ----
const TRACK = { x: 214, y: 98, r: 62 };
function makeGround() {
  const bg = new ImageData(GW, GH), d = bg.data;
  const hash = (x, y) => { let n = x * 374761393 + y * 668265263; n = (n ^ (n >>> 13)) * 1274126177; return ((n ^ (n >>> 16)) >>> 0) / 4294967296; };
  for (let y = 0; y < GH; y++) {
    for (let x = 0; x < GW; x++) {
      const i = (y * GW + x) * 4, n = hash(x, y), m = hash(x >> 3, y >> 3);
      let c = m > 0.5 ? [79, 143, 60] : [74, 136, 57];
      if (n > 0.93) c = [106, 168, 74]; else if (n < 0.05) c = [60, 116, 49];
      const r = Math.hypot(x - TRACK.x, (y - TRACK.y) / SQUASH);
      if (Math.abs(r - TRACK.r) < 9) c = n > 0.85 ? [150, 118, 78] : [168, 138, 92];
      else if (Math.abs(r - TRACK.r) < 10) c = [122, 98, 66];
      d[i] = c[0]; d[i + 1] = c[1]; d[i + 2] = c[2]; d[i + 3] = 255;
    }
  }
  return bg;
}

async function main() {
  const [catImg, catSheet, carImg] = await Promise.all([
    img("../pixel-art/cat/cat_sheet.png"),
    fetch("../pixel-art/cat/cat_sheet.json").then((r) => r.json()),
    img("../stacks/car/slices.png"),
  ]);
  const catPx = pixels(catImg), car = loadStack(carImg, 18);
  const catFrames = catSheet.frames.map((f) => ({ ...f.frame, ms: f.duration }));
  const ground = makeGround();
  const sfx = { horn: sound("horn"), meow: sound("meow"), coin: sound("coin"), poof: sound("poof") };

  const frame = createFrame(GW, GH), fxImg = new ImageData(GW, GH);
  const effects = [createFx(leaves, { x: 160, y: 170 })];       // фон живёт сам: листопад по кругу
  const scr = new Uint8ClampedArray(GW * GH * 4);
  const cat = { x: 78, y: 132 };                                  // точка у лап
  let theta = 0, carPos = { x: 0, y: 0 }, catT = 0, catF = 0, last = performance.now();

  function blitCat(fr) {
    const x0 = Math.round(cat.x - 16), y0 = Math.round(cat.y - 30);
    // тень под кошкой — та же полупрозрачная темнота, что у стопки
    for (let y = -2; y <= 2; y++) for (let x = -9; x <= 9; x++) {
      if ((x * x) / 81 + (y * y) / 4 > 1) continue;
      const i = ((cat.y + y) * GW + cat.x + x) * 4; scr[i] *= 0.68; scr[i + 1] *= 0.68; scr[i + 2] *= 0.8;
    }
    for (let y = 0; y < fr.h; y++) for (let x = 0; x < fr.w; x++) {
      const k = ((fr.y + y) * catImg.width + fr.x + x) * 4;
      if (catPx[k + 3] === 0) continue;
      const X = x0 + x, Y = y0 + y; if (X < 0 || Y < 0 || X >= GW || Y >= GH) continue;
      const i = (Y * GW + X) * 4; scr[i] = catPx[k]; scr[i + 1] = catPx[k + 1]; scr[i + 2] = catPx[k + 2]; scr[i + 3] = 255;
    }
  }

  function tick(now) {
    const dt = Math.min(0.05, (now - last) / 1000); last = now;
    // машина едет по кольцу; поворот стопки — по направлению скорости (перёд слоя смотрит вниз)
    theta += dt * 0.55;
    carPos = { x: TRACK.x + TRACK.r * Math.cos(theta), y: TRACK.y + TRACK.r * Math.sin(theta) * SQUASH };
    const vx = -Math.sin(theta), vy = Math.cos(theta);
    const angle = Math.atan2(-vx, vy);
    // кошка: кадры по длительностям из листа
    catT += dt * 1000; while (catT > catFrames[catF].ms) { catT -= catFrames[catF].ms; catF = (catF + 1) % catFrames.length; }

    scr.set(ground.data);
    const drawCar = () => drawStack(scr, GW, GH, car, carPos.x, carPos.y, angle, { squash: SQUASH });
    const drawCat = () => blitCat(catFrames[catF]);
    if (carPos.y < cat.y) { drawCar(); drawCat(); } else { drawCat(); drawCar(); }    // сортировка по земле
    ctx.putImageData(new ImageData(scr, GW, GH), 0, 0);

    clearFrame(frame);
    for (const f of effects) { f.update(dt); f.draw(frame, "back"); f.draw(frame, "front"); }
    for (let i = effects.length - 1; i >= 0; i--) if (effects[i].done?.()) effects.splice(i, 1);
    composite(frame, fxImg.data, null);
    fxCtx.putImageData(fxImg, 0, 0);
    ctx.drawImage(fxCanvas, 0, 0);
    requestAnimationFrame(tick);
  }

  view.addEventListener("click", (e) => {
    const r = view.getBoundingClientRect();
    const x = ((e.clientX - r.left) / r.width) * GW, y = ((e.clientY - r.top) / r.height) * GH;
    if (Math.hypot(x - carPos.x, (y - (carPos.y - 10)) / 1.2) < 24) {
      effects.push(createFx(poof, { x: Math.round(carPos.x), y: Math.round(carPos.y + 4) })); sfx.horn(); sfx.poof();
    } else if (Math.abs(x - cat.x) < 14 && y > cat.y - 32 && y < cat.y + 4) {
      effects.push(createFx(burst, { x: cat.x, y: cat.y - 4 })); sfx.meow();
    } else {
      effects.push(createFx(coins, { x: Math.round(x), y: Math.round(y) + 8, seed: Math.floor(Math.random() * 1e6) })); sfx.coin();
    }
  });

  document.getElementById("status").textContent = "Клик: по машине — гудок, по кошке — «мяу», по траве — монеты.";
  requestAnimationFrame(tick);
}

main().catch((e) => { document.getElementById("status").textContent = "Ошибка: " + e.message; console.error(e); });
