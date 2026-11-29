// «Меч и миска»: атака Зелёного Гада (огурец) — он возник из ниоткуда. Белый хлопок, облако круглых клубов
// с одним общим контуром разлетается и тает, штрихи испуга, пара зелёных крошек. Стоит на полу (y = 0) там,
// где появился огурец. Клубы — по мотивам spawn/poof, но плотные, со светом сверху слева и контуром.
import { burst, fly, seg, ease, clamp, TAU } from "../../core/index.js";
import { Layer, GAME, cols, col, burstStar } from "./_lib.js";

export const meta = {
  name: "Cucumber pop (Mavi)",
  desc: "Внезапное появление Зелёного Гада: белый хлопок, облако клубов разлетается и тает, штрихи испуга, зелёные крошки.",
  tags: ["mavi", "spawn", "poof", "surprise", "one-shot"],
  size: [48, 48],
  origin: [24, 47],
  duration: 0.75,
  loop: false,
  fps: 20,
  bg: "ground",
  options: { palette: GAME.PALE, smoke: GAME.GREY, white: GAME.WHITE, leaf: GAME.GREEN, out: GAME.OUT, seed: 4 },
};

const CY = -15;

export function draw(p, t, o) {
  const P = cols(o.palette), S = cols(o.smoke), W = col(o.white), G = cols(o.leaf), OUT = col(o.out);
  const BALL = [S[2], P[0], P[P.length - 1], W];
  const L = new Layer(-24, -47, 48, 48);
  // хлопок
  if (t < 0.1) {
    const k = seg(t, 0, 0.1);
    burstStar(L, 0, CY, 4 + 2 * k, 13 - 3 * k, 8, 0.3, () => W, 0.35, 1);
  }
  // облако: клубы летят от центра, тормозят, всплывают и тают
  burst(11, o.seed, (r, i) => {
    const inner = i < 3;                                     // три клуба в середине, чтобы облако было без дырки
    const t0 = 0.02 + r.range(0, 0.05), age = t - t0, life = r.range(0.48, 0.66) - (inner ? 0.08 : 0);
    if (age < 0 || age > life) return;
    const a = ((i - 3) / 8) * TAU + r.range(-0.35, 0.35), sp = inner ? r.range(10, 35) : r.range(85, 135);
    let [x, y] = fly(Math.cos(a) * 3, CY + Math.sin(a) * 3, Math.cos(a) * sp, Math.sin(a) * sp * 0.75, age, -40, 9);
    y = Math.min(y, -r.range(2, 4) - 2);                     // не уходят под пол
    const u = age / life, rmax = inner ? r.range(6, 8) : r.range(4.5, 7);
    const rad = u < 0.2 ? rmax * ease.outBack(u / 0.2) : rmax * (1 - ease.inQuad(seg(u, 0.45, 1)));
    if (rad > 0.4) L.ball(x, Math.min(y, -rad - 1), rad, BALL);
  });
  // штрихи испуга
  if (t > 0.03 && t < 0.2) {
    const u = seg(t, 0.03, 0.2), r0 = 14 + 6 * ease.outCubic(u), len = 4 * Math.sin(u * Math.PI);
    for (let q = 0; q < 6; q++) {
      const a = -Math.PI / 2 + (q - 2.5) * 0.52;
      if (len > 0.8) L.line(Math.cos(a) * r0, CY + Math.sin(a) * r0, Math.cos(a) * (r0 + len), CY + Math.sin(a) * (r0 + len), W);
    }
  }
  // зелёные крошки — разлетаются и падают
  burst(4, o.seed + 9, (r, i) => {
    const age = t - 0.04, life = r.range(0.4, 0.55);
    if (age < 0 || age > life) return;
    const a = -Math.PI / 2 + r.range(-1.3, 1.3), sp = r.range(90, 140);
    const [x, y] = fly(0, CY, Math.cos(a) * sp, Math.sin(a) * sp, age, 420, 2);
    if (y > -1) return;
    L.rect(Math.floor(x), Math.floor(y), 2, 2, G[3]);
    L.px(Math.floor(x) + 1, Math.floor(y) + 1, G[2]);
  });
  L.flush(p, OUT);
}
