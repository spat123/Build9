// «Меч и миска»: мурчание — лечение Мави. Над спиной и головой по очереди появляются сердечки и ноты,
// растут ступеньками (3 → 5 → 7 → 9 px), всплывают, покачиваясь, и сдуваются обратно в точку.
// Кадр ставится низом по центру на кадр Мави (48×32): тело Мави — x 8..55, y 32..63 этого кадра.
import { seg, ease, TAU } from "../../core/index.js";
import { Layer, GAME, cols, col, heart, note } from "./_lib.js";

export const meta = {
  name: "Purr (Mavi)",
  desc: "Мурчание: над Мави по очереди всплывают сердечки и ноты, покачиваясь, растут и сдуваются.",
  tags: ["mavi", "heal", "hearts", "notes", "one-shot"],
  size: [64, 64],
  origin: [32, 63],
  duration: 1.4,
  loop: false,
  fps: 15,
  bg: "dark",
  options: { palette: GAME.RED, note: GAME.COPPER, white: GAME.WHITE, out: GAME.OUT, seed: 8 },
};

// [вид, начало, x, y, подъём, сторона качания]
const ITEMS = [
  ["heart", 0.0, 4, -28, 30, 1],
  ["note", 0.14, 24, -22, 26, -1],
  ["heart", 0.3, -10, -24, 28, -1],
  ["note", 0.44, -17, -24, 22, 1],
  ["heart", 0.56, 10, -32, 24, 1],
];
const LIFE = 0.8;

export function draw(p, t, o) {
  const R = cols(o.palette), N = cols(o.note), W = col(o.white), OUT = col(o.out);
  const H = { h: R[2], hi: R[3], sh: R[1], sp: W };
  const L = new Layer(-32, -63, 64, 64);
  for (const [kind, t0, x0, y0, rise, side] of ITEMS) {
    const a = t - t0;
    if (a < 0 || a > LIFE) continue;
    const u = a / LIFE;
    const y = y0 - rise * ease.outQuad(u), x = x0 + side * 2.2 * Math.sin(u * TAU * 1.2);
    // размер ступеньками: появился маленьким, вырос, в конце сдулся
    const s = u < 0.07 ? 0 : u < 0.14 ? 1 : u < 0.21 ? 2 : u < 0.8 ? 3 : u < 0.88 ? 2 : u < 0.95 ? 1 : 0;
    if (kind === "heart") heart(L, x, y, s, H);
    else if (s >= 2) note(L, x, y, { body: N[1], hi: N[2] });
    else if (s === 1) L.rect(Math.round(x) - 1, Math.round(y), 2, 2, N[1]);
    else L.px(x, y, N[2]);
  }
  L.flush(p, OUT);
}
