#!/usr/bin/env node
// Сборка листов эффектов для игры: эффект pixelfx → fx/<имя>.png (кадры в одну строку, 1× пиксели игры)
// + fx/<имя>.json в формате scripts/ui/PixelSheetSprite.gd (frames[].frame, frames[].duration, meta.frameTags «play»).
//
//   node fx/tools/build_fx.mjs            все эффекты из fx/tools/effects.json
//   node fx/tools/build_fx.mjs claw hurt  только эти
//
// Цвета опций берутся по именам из pixel-art/palette.py («RED», «RED[2]», «OUT»). После рендера каждый пиксель
// сводится к палитре игры (ближайший цвет), полупрозрачное — порогом 50 %: в игре нет полупрозрачных пикселей.
// Одинаковые подряд кадры склеиваются (длительности складываются).

import { readFileSync, writeFileSync, mkdirSync } from "node:fs";
import { join, dirname } from "node:path";
import { fileURLToPath } from "node:url";

const HERE = dirname(fileURLToPath(import.meta.url));
const ROOT = join(HERE, "..", "..");
const PFX = join(ROOT, "tools", "pixelfx");
const { loadEffect } = await import(join(PFX, "tools/lib/fxlib.mjs"));
const { encodePNG } = await import(join(PFX, "tools/lib/png.mjs"));
const { createFrame, clearFrame, createFx, composite } = await import(join(PFX, "src/core/index.js"));

// ---- палитра игры из pixel-art/palette.py
function readPalette(file) {
  const src = readFileSync(file, "utf8"), pal = {};
  for (const m of src.matchAll(/^([A-Z_]+)\s*=\s*(\[[^\]]*\]|"#[0-9a-fA-F]{6}")/gm))
    pal[m[1]] = m[2].startsWith("[") ? [...m[2].matchAll(/"(#[0-9a-fA-F]{6})"/g)].map((x) => x[1]) : m[2].slice(1, -1);
  return pal;
}
const PAL = readPalette(join(ROOT, "pixel-art", "palette.py"));
const ALL = Object.values(PAL).flat().map((h) => [parseInt(h.slice(1, 3), 16), parseInt(h.slice(3, 5), 16), parseInt(h.slice(5, 7), 16)]);

function resolve(v) {
  if (typeof v !== "string") return v;
  const m = v.match(/^([A-Z_]+)(?:\[(\d+)\])?$/);
  if (!m || !(m[1] in PAL)) return v;
  return m[2] !== undefined ? PAL[m[1]][+m[2]] : PAL[m[1]];
}

function nearest(r, g, b) {
  let best = 0, bd = Infinity;
  for (let i = 0; i < ALL.length; i++) {
    const [R, G, B] = ALL[i], d = (r - R) ** 2 * 0.3 + (g - G) ** 2 * 0.59 + (b - B) ** 2 * 0.11;
    if (d < bd) (bd = d), (best = i);
  }
  return [ALL[best], bd];
}

// ---- рендер одного эффекта
async function build(e) {
  const fx = await loadEffect(e.id, join(PFX, "src", "fx"));
  const { meta } = fx, [W, H] = meta.size, [OX, OY] = meta.origin;
  if (W > 64 || H > 64) throw new Error(`${e.name}: кадр ${W}×${H} больше 64×64`);
  const fps = e.fps ?? meta.fps, D = meta.duration;
  const opts = Object.fromEntries(Object.entries(e.opts ?? {}).map(([k, v]) => [k, resolve(v)]));
  const inst = createFx(fx.mod, { x: OX, y: OY, seed: e.seed ?? meta.options?.seed ?? 1, ...opts });
  const n = Math.max(1, Math.round(D * fps) + (meta.loop ? 0 : 1));
  const frame = createFrame(W, H);
  let off = 0, soft = 0;
  const frames = [];
  for (let i = 0; i < n; i++) {
    if (i > 0) inst.update(1 / fps);
    clearFrame(frame);
    inst.draw(frame);
    const rgba = composite(frame, new Uint8ClampedArray(W * H * 4), null);
    for (let j = 0; j < W * H; j++) {
      const a = rgba[j * 4 + 3];
      if (a === 0) continue;
      if (a < 255) soft++;
      if (a < 128) { rgba.fill(0, j * 4, j * 4 + 4); continue; }
      const [c, d] = nearest(rgba[j * 4], rgba[j * 4 + 1], rgba[j * 4 + 2]);
      if (d > 1) off++;
      rgba[j * 4] = c[0]; rgba[j * 4 + 1] = c[1]; rgba[j * 4 + 2] = c[2]; rgba[j * 4 + 3] = 255;
    }
    frames.push({ rgba, ms: 1000 / fps });
  }
  // разовый эффект: хвост пустых кадров не нужен (последний кадр pixelfx всегда пустой)
  const empty = (f) => !f.rgba.some((v, j) => j % 4 === 3 && v);
  if (!meta.loop) {
    while (frames.length > 1 && empty(frames[frames.length - 1])) frames.pop();
    while (frames.length > 1 && empty(frames[0])) frames.shift();      // и пустое начало тоже
  }
  // склеить одинаковые подряд кадры
  const out = [];
  for (const f of frames) {
    const last = out[out.length - 1];
    if (last && Buffer.compare(Buffer.from(last.rgba.buffer), Buffer.from(f.rgba.buffer)) === 0) last.ms += f.ms;
    else out.push({ ...f });
  }
  // длительности в целых мс так, чтобы сумма не уплыла
  let acc = 0, prev = 0;
  for (const f of out) { acc += f.ms; const r = Math.round(acc); f.dur = r - prev; prev = r; }

  const N = out.length, sheet = new Uint8ClampedArray(N * W * H * 4);
  out.forEach((f, k) => {
    for (let y = 0; y < H; y++) sheet.set(f.rgba.subarray(y * W * 4, (y + 1) * W * 4), (y * N * W + k * W) * 4);
  });
  mkdirSync(join(ROOT, "fx"), { recursive: true });
  writeFileSync(join(ROOT, "fx", `${e.name}.png`), encodePNG(N * W, H, sheet));
  const json = {
    frames: out.map((f, k) => ({
      filename: `${e.name}_${k}`, frame: { x: k * W, y: 0, w: W, h: H }, rotated: false, trimmed: false,
      spriteSourceSize: { x: 0, y: 0, w: W, h: H }, sourceSize: { w: W, h: H }, duration: f.dur,
    })),
    meta: {
      app: "pixelfx → fx/tools/build_fx.mjs", image: `${e.name}.png`, format: "RGBA8888",
      size: { w: N * W, h: H }, scale: "1",
      frameTags: [{ name: "play", from: 0, to: N - 1, direction: "forward" }],
      pixelfx: { id: e.id, fps, loop: !!meta.loop, frameSize: [W, H], pivot: meta.origin, anchor: e.anchor, desc: meta.desc },
    },
  };
  writeFileSync(join(ROOT, "fx", `${e.name}.json`), JSON.stringify(json, null, 1) + "\n");
  const total = out.reduce((s, f) => s + f.dur, 0);
  console.log(`${e.name.padEnd(9)} ${W}×${H}  ${N} кадров  ${total} мс  ${meta.loop ? "цикл" : "разово"}` +
    `${off ? `  вне палитры ${off}` : ""}${soft ? `  полупрозрачных ${soft}` : ""}`);
}

const list = JSON.parse(readFileSync(join(HERE, "effects.json"), "utf8")).effects;
const want = process.argv.slice(2);
let failed = 0;
for (const e of list.filter((e) => !want.length || want.includes(e.name))) {
  try { await build(e); } catch (err) { failed++; console.error(`${e.name}: ОШИБКА ${err.stack ?? err}`); }
}
process.exit(failed ? 1 : 0);
