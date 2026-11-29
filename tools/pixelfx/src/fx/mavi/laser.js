// «Меч и миска»: атака Блуждающего Огонька (лазерная указка). Красная точка тремя прыжками перескакивает
// к цели, вспыхивает крестом-искрой с кольцом и брызгами, потом ещё дважды мигает на месте — и пропала.
// Ставится центром на цель (Мави).
import { burst, fly, seg, ease, clamp, TAU } from "../../core/index.js";
import { Layer, GAME, cols, col } from "./_lib.js";

export const meta = {
  name: "Laser zap (Mavi)",
  desc: "Атака лазерного Огонька: красная точка прыжками подбирается к цели, вспыхивает крестом с кольцом и искрами, мигает и пропадает.",
  tags: ["mavi", "laser", "spark", "zap", "one-shot"],
  size: [48, 48],
  origin: [24, 24],
  duration: 0.62,
  loop: false,
  fps: 20,
  bg: "dark",
  options: { palette: GAME.RED, white: GAME.WHITE, out: GAME.OUT, seed: 7 },
};

const HOPS = [[19, -9, 0], [8, 6, 0.05], [3, -3, 0.1], [0, 0, 0.15]];
const FLASH = 0.15;                 // вспышка — в такт со звуком sfx/laser.wav (его «зззип» кончается щелчком в 0,15 с)

function dot(L, x, y, R, W, big) {
  x = Math.round(x); y = Math.round(y);
  if (big) { L.rect(x - 1, y - 1, 3, 3, R[2]); L.px(x - 1, y - 1, W); L.px(x, y - 1, R[3]); L.px(x - 1, y, R[3]); L.px(x + 1, y + 1, R[1]); }
  else { L.rect(x - 1, y - 1, 2, 2, R[2]); L.px(x - 1, y - 1, W); }
}

export function draw(p, t, o) {
  const R = cols(o.palette), W = col(o.white), OUT = col(o.out);
  const L = new Layer(-24, -24, 48, 48);
  // прыжки точки к цели, с пунктиром там, где она только что была
  if (t < FLASH) {
    let k = 0;
    while (k + 1 < HOPS.length && t >= HOPS[k + 1][2]) k++;
    const [x, y] = HOPS[k];
    if (k > 0 && t - HOPS[k][2] < 0.05) {
      const [px, py] = HOPS[k - 1];
      for (let q = 0.2; q < 0.85; q += 0.2) L.px(px + (x - px) * q, py + (y - py) * q, R[1]);
    }
    dot(L, x, y, R, W, true);
  }
  // вспышка: крест с длинными лучами по горизонтали и вертикали, короткими — по диагоналям
  const fa = t - FLASH;
  if (fa >= 0 && fa < 0.24) {
    const k = 1 - ease.outQuad(seg(fa, 0.04, 0.24)), white = fa < 0.05;
    const long = Math.round(3 + 9 * k), short = Math.round(1 + 3 * k);
    for (let i = 1; i <= long; i++) {
      const c = white ? W : i <= long * 0.35 ? W : i <= long * 0.7 ? R[3] : R[2];
      L.px(i, 0, c); L.px(-i, 0, c); L.px(0, i, c); L.px(0, -i, c);
      if (i <= long * 0.5) { L.px(i, 1, c === W ? R[3] : R[2]); L.px(-i, -1, c === W ? R[3] : R[2]); L.px(1, -i, c === W ? R[3] : R[2]); L.px(-1, i, c === W ? R[3] : R[2]); }
    }
    for (let i = 1; i <= short; i++) for (const [sx, sy] of [[1, 1], [1, -1], [-1, 1], [-1, -1]]) L.px(sx * i, sy * i, white ? W : R[2]);
    L.rect(-1, -1, 3, 3, W);
    if (k > 0.55) L.disc(0, 0, 2.5, W);
  }
  // кольцо — четыре дуги по диагоналям, расходятся и тают
  if (fa > 0.03 && fa < 0.2) {
    const u = seg(fa, 0.03, 0.2), r = 5 + 8 * ease.outCubic(u), half = 0.42 * (1 - 0.5 * u);
    for (let q = 0; q < 4; q++) {
      const c0 = Math.PI / 4 + (q * Math.PI) / 2;
      for (let a = c0 - half; a <= c0 + half; a += 0.5 / r) L.px(Math.cos(a) * r, Math.sin(a) * r, u < 0.5 ? R[3] : R[2]);
    }
  }
  // искры
  burst(7, o.seed, (r, i) => {
    const age = fa - 0.02, life = r.range(0.16, 0.26);
    if (age < 0 || age > life) return;
    const a = (i / 7) * TAU + r.range(-0.3, 0.3), sp = r.range(120, 180);
    const [x, y] = fly(0, 0, Math.cos(a) * sp, Math.sin(a) * sp, age, 120, 7);
    if (age < life * 0.5) L.rect(Math.floor(x), Math.floor(y), 2, 1, i % 2 ? W : R[3]);
    else L.px(x, y, R[2]);
  });
  // точка остаётся и дважды мигает
  if (fa >= 0.24 && fa < 0.44 && Math.floor((fa - 0.24) / 0.05) % 2 === 0) dot(L, 0, 0, R, W, false);
  L.flush(p, OUT);
}
