// «Меч и миска»: атака Колокола-Банши (дверной звонок). Два удара — «динь» и «дон»: от колокола влево (к Мави)
// расходятся латунные звуковые кольца, рваные и дрожащие; на «дон» кольца толще и темнее.
// Точка pivot (60, 32) — на левый край колокола на середине его высоты; кольца открыты влево.
import { seg, ease, TAU } from "../../core/index.js";
import { Layer, GAME, cols, col } from "./_lib.js";

export const meta = {
  name: "Doorbell rings (Mavi)",
  desc: "Атака Колокола-Банши: «динь-дон» — два залпа рваных латунных звуковых колец, расходятся влево от колокола.",
  tags: ["mavi", "sound", "rings", "shockwave", "one-shot"],
  size: [64, 64],
  origin: [60, 32],
  duration: 1.0,
  loop: false,
  fps: 20,
  bg: "dark",
  options: { palette: GAME.BRASS, white: GAME.WHITE, out: GAME.OUT, seed: 2 },
};

const LIFE = 0.42, SPAN = 0.82;
// [начало, толщина, тяжёлый ли удар]: «динь» — две тонкие светлые волны, «дон» — три толстые тёмные
const WAVES = [[0, 2, 0], [0.09, 2, 0], [0.34, 3, 1], [0.43, 3, 1], [0.52, 2, 1]];   // «дон» в 0,34 с — как в sfx/doorbell.wav

export function draw(p, t, o) {
  const B = cols(o.palette), W = col(o.white), OUT = col(o.out);
  const L = new Layer(-60, -32, 64, 64);
  const frame = Math.floor(t * 20);
  for (const [t0, th, heavy] of WAVES) {
    const a = t - t0;
    if (a < 0 || a > LIFE) continue;
    const u = a / LIFE, r = 4 + 36 * ease.outQuad(u), w = Math.max(1, th * (1 - 0.55 * u));
    const span = SPAN * (0.8 + 0.2 * u), broken = u > 0.8;
    const core = heavy ? B[2] : u < 0.3 ? W : B[3], edge = heavy ? B[1] : B[2];
    L.shade(-r - 3, -r - 3, 0, r + 3, (x, y) => {
      const ang = Math.atan2(y, x), off = Math.abs(Math.abs(ang) - Math.PI);
      if (off > span) return 0;
      // рваный край: радиус скачет ступеньками по углу, ступени сдвигаются каждый кадр — кольцо дрожит
      const step = Math.floor((ang * r) / 6 + frame), jag = heavy ? (step % 3 === 0 ? 1 : 0) : 0;
      const d = Math.hypot(x, y) - r - jag;
      if (Math.abs(d) > w / 2 + 0.25) return 0;
      if (broken && Math.floor((ang * r) / 3) % 2 === 0) return 0;
      return d < 0 && w > 1.6 ? edge : core;
    });
  }
  L.flush(p, OUT);
}
