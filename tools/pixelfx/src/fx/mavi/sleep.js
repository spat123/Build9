// «Меч и миска»: Мави уснул (Бодрость 0). Над головой одна за другой всплывают буквы Z, покачиваясь и
// вырастая ступеньками (4 → 5 → 7 px), наверху лопаются в две точки. Цикл без шва.
// Кадр ставится низом по центру на кадр Мави (48×32) в позе sleep: голова — около x 37..48, y 44 этого кадра.
// Буквы с контуром и светом сверху, как значки status/sleep, но плотнее и в палитре игры.
import { seg, TAU } from "../../core/index.js";
import { Layer, GAME, cols, col } from "./_lib.js";

export const meta = {
  name: "Sleep Z (Mavi)",
  desc: "Мави уснул: над головой одна за другой всплывают буквы Z, покачиваются, растут и лопаются наверху. Цикл.",
  tags: ["mavi", "status", "sleep", "zzz", "loop"],
  size: [64, 64],
  origin: [32, 63],
  duration: 2.4,
  loop: true,
  fps: 10,
  bg: "dark",
  options: { palette: GAME.PALE, shade: GAME.GREY, white: GAME.WHITE, out: GAME.OUT, seed: 3 },
};

const D = meta.duration, NZ = 3;
// буква в трёх размерах: w — свет (верх), m — середина, d — низ
const ZS = [
  ["wwww", "..m.", ".m..", "dddd"],
  ["wwwww", "...m.", "..m..", ".m...", "ddddd"],
  ["wwwwwww", "mmmmmmm", "....mm.", "...mm..", "..mm...", "mmmmmmm", "ddddddd"],
];

export function draw(p, t, o) {
  const P = cols(o.palette), G = cols(o.shade), W = col(o.white), OUT = col(o.out);
  const pal = { w: W, m: P[P.length - 1], d: P[0] };
  for (let i = 0; i < NZ; i++) {
    const u = ((((t - (i * D) / NZ) % D) + D) % D) / D;    // возраст буквы 0..1, у каждой свой сдвиг
    const L = new Layer(-32, -63, 64, 64);                   // своя обводка у каждой буквы
    const x = 11 + 9 * u + 2 * Math.sin(u * TAU * 1.1 + i * 2), y = -21 - 36 * Math.pow(u, 0.85);
    if (u < 0.05) { L.px(x, y, pal.m); }
    else if (u < 0.9) {
      const z = ZS[u < 0.25 ? 0 : u < 0.5 ? 1 : 2];
      L.sprite(z, pal, Math.round(x - z[0].length / 2), Math.round(y - z.length / 2));
    } else {
      // лопнула: две точки разлетаются
      const k = seg(u, 0.9, 1) * 4;
      L.px(x - 2 - k, y - k * 0.5, pal.m);
      L.px(x + 2 + k, y - k * 0.3, G[3]);
    }
    L.flush(p, OUT);
  }
}
