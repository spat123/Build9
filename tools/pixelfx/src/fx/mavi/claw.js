// «Меч и миска»: удар лапой Мави. Три следа когтей прорезают врага сверху справа вниз влево один за другим,
// белые в первый миг, остывают до бледно-голубого и закрываются с хвоста; с острия летят крошки.
// Приёмы (полосы по очереди, закрытие с концов) — по образцу melee/claw-swipe, но плотными формами с контуром.
import { burst, fly, seg, ease, clamp } from "../../core/index.js";
import { Layer, GAME, cols, col, star4 } from "./_lib.js";

export const meta = {
  name: "Claw (Mavi)",
  desc: "Удар лапой Мави: три следа когтей прорезают цель по очереди, белые, остывают и закрываются, с острия летят крошки.",
  tags: ["mavi", "melee", "claw", "slash", "one-shot"],
  size: [48, 48],
  origin: [24, 24],
  duration: 0.5,
  loop: false,
  fps: 20,
  bg: "dark",
  options: { palette: GAME.PALE, white: GAME.WHITE, spark: GAME.COPPER, out: GAME.OUT, seed: 3 },
};

const N = 3, GAP = 7, STAG = 0.04;

// след i: точка на кривой при s (0 — верх справа, 1 — низ слева) и толщина
function path(i, s) {
  const o = (i - 1) * GAP;
  const sx = 8 + o * 0.85, sy = -15 + o * 0.5, ex = -9 + o * 0.85, ey = 14 + o * 0.5;
  const bow = 3.5 * Math.sin(Math.PI * s);
  return [sx + (ex - sx) * s + bow * 0.86, sy + (ey - sy) * s + bow * 0.5];
}

export function draw(p, t, o) {
  const P = cols(o.palette), W = col(o.white), S = cols(o.spark), OUT = col(o.out);
  const L = new Layer(-24, -24, 48, 48);
  for (let i = 0; i < N; i++) {
    const t0 = i * STAG, age = t - t0;
    if (age < 0) continue;
    const head = ease.outQuart(seg(age, 0, 0.09));
    const tail = ease.inQuad(seg(age, 0.17, 0.36));
    if (tail >= head) continue;
    const thin = 1 - 0.55 * seg(age, 0.12, 0.34);
    const hot = age < 0.07, cool = age > 0.2;
    const mid = i === 1 ? 1 : 0.85;
    for (let s = tail; s <= head; s += 1 / 80) {
      const [x, y] = path(i, s), w = 3.4 * mid * thin * Math.pow(Math.sin(Math.PI * s), 0.55);
      if (w < 0.6) { L.px(x, y, cool ? P[0] : W); continue; }
      L.disc(x, y, w / 2, hot ? W : cool ? P[0] : P[P.length - 1]);
    }
    for (let s = tail; s <= head; s += 1 / 80) {
      const [x, y] = path(i, s), w = 3.4 * mid * thin * Math.pow(Math.sin(Math.PI * s), 0.55);
      if (w > 2.2) L.disc(x - 0.4, y - 0.4, (w - 1.6) / 2, cool ? P[P.length - 1] : W);
    }
  }
  // вспышка в миг удара — в центре среднего следа
  if (t > 0.02 && t < 0.16) {
    const k = 1 - seg(t, 0.02, 0.16);
    star4(L, 1, -1, Math.round(2 + 6 * k), W, k > 0.5 ? W : S[2]);
  }
  // крошки: летят вправо-вниз от середины следов
  burst(6, o.seed, (r, i) => {
    const t0 = 0.05 + i * 0.012, age = t - t0, life = r.range(0.22, 0.34);
    if (age < 0 || age > life) return;
    const a = r.range(-0.9, 0.7), sp = r.range(70, 130);
    const [x, y] = fly(r.range(-4, 6), r.range(-6, 6), Math.cos(a) * sp, Math.sin(a) * sp, age, 260, 4);
    const c = i % 3 === 0 ? S[2] : W, big = age < life * 0.55 && i % 2 === 0;
    if (big) L.rect(Math.floor(x), Math.floor(y), 2, 2, c);
    else L.px(x, y, c);
  });
  L.flush(p, OUT);
}
