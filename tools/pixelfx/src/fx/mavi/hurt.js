// «Меч и миска»: Мави получил удар. Рваная звезда удара на груди (белый кадр, остывает в медь и красное),
// искры брызгают в стороны, над головой выскакивает красный «!» и дрожит. Кадр ставится низом по центру
// на кадр Мави (48×32): тело Мави — x 8..55, y 32..63 этого кадра.
import { burst, fly, flyV, seg, ease, clamp } from "../../core/index.js";
import { Layer, GAME, cols, col, burstStar } from "./_lib.js";

export const meta = {
  name: "Hurt (Mavi)",
  desc: "Мави получил удар: звезда удара на груди, искры, над головой выскакивает красный «!» и дрожит.",
  tags: ["mavi", "impact", "hurt", "exclamation", "one-shot"],
  size: [64, 64],
  origin: [32, 63],
  duration: 0.6,
  loop: false,
  fps: 20,
  bg: "dark",
  options: { palette: GAME.RED, hot: GAME.COPPER, white: GAME.WHITE, out: GAME.OUT, seed: 5 },
};

const HX = 15, HY = -14;           // точка удара: грудь Мави в позе hurt
const BX = 9, BY = -47;            // «!» над головой (низ точки — на 8 px выше макушки)

// «!» 4×12: h — свет (левый край), m — середина, d — тень
const BANG = ["hmmd", "hmmd", "hmmd", "hmmd", "hmmd", ".mmd", ".mmd", ".md.", "....", ".hm.", ".md.", "...."];

export function draw(p, t, o) {
  const R = cols(o.palette), C = cols(o.hot), W = col(o.white), OUT = col(o.out);
  const L = new Layer(-32, -63, 64, 64);

  // звезда удара
  if (t < 0.26) {
    const k = ease.outQuad(seg(t, 0.04, 0.26));
    const r1 = 10 - 6 * k, r0 = 4 - 2.5 * k, white = t < 0.05;
    burstStar(L, HX, HY, r0, r1, 7, t < 0.1 ? 0.2 : 0.6, (d) =>
      white ? W : d < 0.4 ? W : d < 0.72 ? C[2] : R[2], 0.4, 2);
  }
  // искры: короткие черточки по скорости
  burst(6, o.seed, (r, i) => {
    const t0 = 0.03 + (i % 3) * 0.015, age = t - t0, life = r.range(0.2, 0.32);
    if (age < 0 || age > life) return;
    const a = r.range(-2.1, 0.8), sp = r.range(110, 170);
    const vx = Math.cos(a) * sp, vy = Math.sin(a) * sp;
    const [x, y] = fly(HX, HY, vx, vy, age, 380, 5), [ux, uy] = flyV(vx, vy, age, 380, 5);
    const n = Math.hypot(ux, uy) || 1, len = clamp(Math.hypot(ux, uy) / 45, 1, 3);
    L.line(x, y, x - (ux / n) * len, y - (uy / n) * len, (q) => (q < 0.4 ? W : i % 2 ? C[2] : R[3]));
  });
  // «!» выскакивает с пружиной, дрожит, в конце белеет и исчезает
  if (t > 0.04 && t < 0.56) {
    const a = t - 0.04;
    const lift = Math.round(4 * Math.exp(-a * 9) * Math.cos(a * 24));
    const shake = t < 0.34 ? (Math.floor(t * 20) % 2 ? 1 : 0) : 0;
    const white = a < 0.05 || t > 0.5;
    const pal = white ? { h: W, m: W, d: W } : { h: R[3], m: R[2], d: R[1] };
    L.sprite(BANG, pal, BX - 1 + shake, BY + lift);
    if (!white) L.px(BX - 1 + shake, BY + lift, W), L.px(BX - 1 + shake, BY + lift + 1, W);
    // штрихи испуга
    if (a < 0.2) {
      const u = a / 0.2, r0 = 7 + 3 * u, len = 2.5 * Math.sin(u * Math.PI);
      for (const an of [-2.75, -2.2, -0.94, -0.39]) {
        const cx = BX + 1, cy = BY + 5;
        if (len > 0.8) L.line(cx + Math.cos(an) * r0, cy + Math.sin(an) * r0, cx + Math.cos(an) * (r0 + len), cy + Math.sin(an) * (r0 + len), W);
      }
    }
  }
  L.flush(p, OUT);
}
