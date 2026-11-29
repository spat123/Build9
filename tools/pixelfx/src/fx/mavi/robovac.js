// «Меч и миска»: атака Железного Жука (робот-пылесос). Жук наезжает справа: из-под щётки влево вылетают клубы
// пыли и катятся по полу, щётка сыплет медными искрами, по полу — штрихи скорости. Стоит на полу (y = 0);
// начало координат — под щёткой у левого края жука.
import { stream, fly, flyV, seg, ease, clamp } from "../../core/index.js";
import { Layer, GAME, cols, col, burstStar } from "./_lib.js";

export const meta = {
  name: "Robovac dust (Mavi)",
  desc: "Атака робота-пылесоса: из-под щётки влево вылетают и катятся клубы пыли, сыплются медные искры, штрихи скорости по полу.",
  tags: ["mavi", "dust", "sparks", "grind", "one-shot"],
  size: [64, 32],
  origin: [44, 31],
  duration: 0.8,
  loop: false,
  fps: 20,
  bg: "ground",
  options: { palette: GAME.GREY, pale: GAME.PALE, white: GAME.WHITE, spark: GAME.COPPER, out: GAME.OUT, seed: 6 },
};

const EMIT = 0.32;           // сколько секунд щётка «скребёт»

export function draw(p, t, o) {
  const G = cols(o.palette), PL = cols(o.pale), W = col(o.white), S = cols(o.spark), OUT = col(o.out);
  const DUST = [G[2], G[3], PL[PL.length - 1], W];        // пыль светлее жука и Мави, чтобы не слиться
  const dust = new Layer(-44, -31, 64, 32), sp = new Layer(-44, -31, 64, 32);
  // пыль: клубы рождаются под щёткой и катятся влево, всплывая
  stream(t, 0, EMIT, 30, o.seed, (r) => r.range(0.36, 0.5), (age, life, r) => {
    const [x, y] = fly(r.range(-3, 2), -4, -r.range(60, 150), -r.range(15, 75), age, -20, 4.5);
    const u = age / life, rmax = r.range(4, 7.5);
    const rad = u < 0.25 ? rmax * ease.outBack(u / 0.25) : rmax * (1 - ease.inQuad(seg(u, 0.4, 1)));
    if (rad > 0.4) dust.ball(x, Math.min(y, -rad), rad, DUST);
  });
  // штрихи скорости по полу
  stream(t, 0, EMIT, 14, o.seed + 3, 0.16, (age, life, r) => {
    const y = -r.int(1, 7), x = -4 - age * 160 - r.range(0, 6), len = 3 + r.int(0, 3);
    sp.line(x, y, x - len, y, r.next() < 0.5 ? W : G[3]);
  });
  // искры: из-под щётки вверх-влево, падают и гаснут
  stream(t, 0, EMIT, 36, o.seed + 7, (r) => r.range(0.2, 0.32), (age, life, r) => {
    const a = -Math.PI + r.range(0.5, 1.75), v = r.range(170, 260);
    const vx = Math.cos(a) * v, vy = Math.sin(a) * v;
    const [x, y] = fly(1, -6, vx, vy, age, 600, 3), [ux, uy] = flyV(vx, vy, age, 600, 3);
    if (y > 0) return;
    const n = Math.hypot(ux, uy) || 1, len = clamp(n / 55, 1, 4);
    sp.line(x, y, x - (ux / n) * len, y - (uy / n) * len, (q) => (q < 0.4 ? W : age < life * 0.5 ? S[2] : S[1]));
  });
  // толчок наезда: короткая белая звезда у щётки, в такт с глухим ударом в sfx/robovac.wav
  if (t < 0.12) {
    const k = seg(t, 0, 0.12);
    burstStar(sp, -2, -8, 2 + k, 8 - 4 * k, 6, 0.4, (d) => (d < 0.5 || t < 0.05 ? W : S[2]), 0.4, 3);
  }
  dust.flush(p, OUT);
  sp.flush(p, OUT);
}
