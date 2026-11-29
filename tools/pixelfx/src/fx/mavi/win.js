// «Меч и миска»: чудовище повержено. Белая вспышка-крест, золотые искорки-звёздочки разлетаются кольцом,
// тормозят и мигают, потом то тут, то там вспыхивают поздние искорки — и всё гаснет. Центр — на чудовище.
// Без фанфар: коротко и тихо, как «дзынь».
import { burst, fly, seg, ease, TAU } from "../../core/index.js";
import { Layer, GAME, cols, col, star4 } from "./_lib.js";

export const meta = {
  name: "Win sparkle (Mavi)",
  desc: "Победа над чудовищем: белая вспышка-крест, кольцо золотых искорок разлетается, мигает, поздние искорки вспыхивают и гаснут.",
  tags: ["mavi", "sparkle", "victory", "pickup", "one-shot"],
  size: [64, 64],
  origin: [32, 32],
  duration: 1.0,
  loop: false,
  fps: 20,
  bg: "dark",
  options: { palette: GAME.COPPER, white: GAME.WHITE, out: GAME.OUT, seed: 11 },
};

export function draw(p, t, o) {
  const C = cols(o.palette), W = col(o.white), OUT = col(o.out);
  const L = new Layer(-32, -32, 64, 64);
  // вспышка
  if (t < 0.16) {
    const k = 1 - seg(t, 0, 0.16);
    star4(L, 0, 0, Math.round(3 + 8 * k), W, k > 0.6 ? W : C[2]);
    if (k > 0.5) L.disc(0, 0, 2.2, W);
  }
  // кольцо искорок
  burst(9, o.seed, (r, i) => {
    const t0 = 0.03 + r.range(0, 0.04), age = t - t0, life = r.range(0.55, 0.8);
    if (age < 0 || age > life) return;
    const a = (i / 9) * TAU + r.range(-0.2, 0.2), sp = r.range(150, 210);
    const [x, y] = fly(0, 0, Math.cos(a) * sp, Math.sin(a) * sp, age, -18, 6.5);
    const u = age / life, tw = Math.floor(age * 20 + i) % 3;    // мигание: раз в три кадра звезда меньше
    const arm = u < 0.15 ? 3 : u > 0.8 ? 0 : tw === 0 ? 1 : 2;
    star4(L, x, y, arm, W, u < 0.5 ? C[2] : C[1]);
  });
  // мелкие золотые точки между искорками
  burst(5, o.seed + 5, (r, i) => {
    const age = t - 0.05, life = r.range(0.3, 0.5);
    if (age < 0 || age > life) return;
    const a = r.range(0, TAU), sp = r.range(50, 100);
    const [x, y] = fly(0, 0, Math.cos(a) * sp, Math.sin(a) * sp, age, 60, 5);
    L.px(x, y, i % 2 ? C[2] : W);
  });
  // поздние искорки вспыхивают на месте
  burst(5, o.seed + 9, (r, i) => {
    const t0 = 0.3 + i * 0.09, age = t - t0;
    if (age < 0 || age > 0.25) return;
    const x = r.range(-24, 24), y = r.range(-26, 18), arm = Math.round(2.6 * Math.sin((age / 0.25) * Math.PI));
    if (arm > 0) star4(L, x, y, arm, W, C[2]);
  });
  L.flush(p, OUT);
}
