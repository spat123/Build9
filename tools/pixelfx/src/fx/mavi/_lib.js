// Общее для эффектов «Меч и миска» (файлы с _ — помощники, не эффекты).
// Стиль игры, а не стандартный pixelfx: светлая тёплая гостиная, поэтому почти без свечения; формы плотные,
// свет сверху слева, тёмный контур 1 px снаружи (OUT), только цвета палитры игры (pixel-art/palette.py).
//
// Layer — слой в пикселях эффекта: фигуры пишутся в него, а flush() рисует их в кадр одним контуром
// вокруг всего слоя (как правило «контур один раз по готовому кадру» из CLAUDE.md).

import { hex } from "../../core/index.js";

// палитра игры — копия pixel-art/palette.py (по умолчанию; сборка fx/tools передаёт её же из palette.py)
export const GAME = {
  OUT: "#1a1320",
  GREY: ["#3d4357", "#59627a", "#7c869c", "#a5aec0"],
  WHITE: "#f3ede6",
  PALE: ["#9fb0c8", "#d8e2ee"],
  COPPER: ["#b5602a", "#e8963c", "#f2c75c"],
  RED: ["#7a2734", "#b83a44", "#e0605a", "#ff9a8a"],
  PINK: "#b98a99",
  GREEN: ["#1f3a2c", "#2f5e3a", "#4f8a3e", "#8cbf4e", "#c9e07a"],
  BRASS: ["#6b4a2a", "#a8762e", "#d9a84a", "#f2d68a"],
  METAL: ["#22252f", "#30343f", "#474c5c"],
  LED: ["#2a8a9a", "#5fd3e0", "#c8f6fa"],
  WOOD: ["#4a2f2a", "#6e4536", "#94603f", "#b98458"],
};

/** Рампа опции (строки #hex или числа) → числа цветов. */
export const cols = (r) => (Array.isArray(r) ? r : [r]).map((c) => (typeof c === "number" ? c : hex(c)));
/** Один цвет опции. */
export const col = (c) => (typeof c === "number" ? c : hex(c));

/** Слой пикселей в локальных координатах эффекта: (x0, y0) — левый верх, размер w×h. */
export class Layer {
  constructor(x0, y0, w, h) {
    this.x0 = Math.floor(x0); this.y0 = Math.floor(y0); this.w = w; this.h = h;
    this.c = new Uint32Array(w * h);
  }
  at(x, y) {
    const i = Math.floor(x) - this.x0, j = Math.floor(y) - this.y0;
    return i < 0 || j < 0 || i >= this.w || j >= this.h ? 0 : this.c[j * this.w + i];
  }
  px(x, y, c) {
    if (!c) return;
    const i = Math.floor(x) - this.x0, j = Math.floor(y) - this.y0;
    if (i < 0 || j < 0 || i >= this.w || j >= this.h) return;
    this.c[j * this.w + i] = c;
  }
  rect(x, y, w, h, c) {
    for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) this.px(x + i, y + j, c);
  }
  /** Попиксельно по клеткам [x0..x1]×[y0..y1]: fn(cx, cy) — центр клетки — возвращает цвет или 0. */
  shade(x0, y0, x1, y1, fn) {
    for (let y = Math.floor(y0); y <= Math.ceil(y1); y++)
      for (let x = Math.floor(x0); x <= Math.ceil(x1); x++) {
        const c = fn(x + 0.5, y + 0.5);
        if (c) this.px(x, y, c);
      }
  }
  /** Шар со светом сверху слева: R = [тень, середина, свет, блик]. */
  ball(cx, cy, r, R) {
    if (r < 0.75) return this.px(cx, cy, R[2]);
    const L = Math.SQRT1_2;
    this.shade(cx - r - 1, cy - r - 1, cx + r + 1, cy + r + 1, (x, y) => {
      const dx = (x - cx) / r, dy = (y - cy) / r, d2 = dx * dx + dy * dy;
      if (d2 > 1) return 0;
      const nz = Math.sqrt(1 - d2), lit = (-dx * L - dy * L) * 0.75 + nz * 0.45;
      if (r >= 2.5 && Math.hypot(dx + 0.42, dy + 0.42) < 0.24) return R[3];
      return lit > 0.62 ? R[2] : lit > 0.12 ? R[1] : R[0];
    });
  }
  /** Толстая линия: кружки диаметром w вдоль отрезка. */
  line(x0, y0, x1, y1, c, w = 1) {
    const n = Math.max(1, Math.ceil(Math.hypot(x1 - x0, y1 - y0) * 2));
    for (let k = 0; k <= n; k++) {
      const x = x0 + ((x1 - x0) * k) / n, y = y0 + ((y1 - y0) * k) / n;
      if (w <= 1) this.px(x, y, typeof c === "function" ? c(k / n) : c);
      else this.dot(x, y, w, typeof c === "function" ? c(k / n) : c);
    }
  }
  /** Круг радиуса r (клетки, чьи центры внутри). */
  disc(cx, cy, r, c) {
    if (r < 0.5) return this.px(cx, cy, c);
    this.shade(cx - r - 1, cy - r - 1, cx + r + 1, cy + r + 1, (x, y) => ((x - cx) ** 2 + (y - cy) ** 2 <= r * r + 0.01 ? c : 0));
  }
  /** Квадратная «точка» ширины w с центром в (x, y). */
  dot(x, y, w, c) {
    const h = (w - 1) / 2;
    for (let j = 0; j < w; j++) for (let i = 0; i < w; i++) this.px(x - h + i, y - h + j, c);
  }
  /** Спрайт из строк: символ → цвет по pal; '.' и ' ' пусто. Левый верх в (x, y). */
  sprite(rows, pal, x, y) {
    for (let j = 0; j < rows.length; j++)
      for (let i = 0; i < rows[j].length; i++) {
        const ch = rows[j][i];
        if (ch === "." || ch === " ") continue;
        this.px(x + i, y + j, pal[ch]);
      }
  }
  /** Нарисовать слой в кадр: сначала контур out вокруг всего залитого (4 соседа), потом заливку. */
  flush(p, out, a = 1) {
    const { w, h, c } = this;
    if (out) {
      // контур — только внутри слоя (слой = холст эффекта): за краем кадра всё равно обрезается
      for (let j = 0; j < h; j++)
        for (let i = 0; i < w; i++) {
          if (c[j * w + i]) continue;
          const on = (a2, b2) => a2 >= 0 && b2 >= 0 && a2 < w && b2 < h && c[b2 * w + a2];
          if (on(i - 1, j) || on(i + 1, j) || on(i, j - 1) || on(i, j + 1)) p.dot(this.x0 + i, this.y0 + j, out, a);
        }
    }
    for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) if (c[j * w + i]) p.dot(this.x0 + i, this.y0 + j, c[j * w + i], a);
  }
}

/** Четырёхлучевая звезда-искра: лучи длины arm, центр 1 px (или 3 px «ромбик» при arm ≥ 3). */
export function star4(L, x, y, arm, core, ray) {
  x = Math.floor(x); y = Math.floor(y);
  for (let k = 1; k <= arm; k++) {
    const c = k <= Math.ceil(arm / 2) ? core : ray;
    L.px(x + k, y, c); L.px(x - k, y, c); L.px(x, y + k, c); L.px(x, y - k, c);
  }
  L.px(x, y, core);
  if (arm >= 3) { L.px(x + 1, y + 1, core); L.px(x - 1, y - 1, core); L.px(x + 1, y - 1, core); L.px(x - 1, y + 1, core); }
}

/** Рваная звезда удара: n лучей между радиусами r0 и r1, fill(d 0..1 от центра, луч) → цвет. */
export function burstStar(L, cx, cy, r0, r1, n, rot, fill, jag = 0.35, seed = 1) {
  const R = Math.max(r0, r1) + 1;
  L.shade(cx - R, cy - R, cx + R, cy + R, (x, y) => {
    const dx = x - cx, dy = y - cy, d = Math.hypot(dx, dy);
    let a = Math.atan2(dy, dx) - rot;
    a = ((a % (Math.PI * 2)) + Math.PI * 2) % (Math.PI * 2);
    const seg = (a / (Math.PI * 2)) * n, k = Math.floor(seg), f = seg - k;
    const tip = r1 * (1 - jag * (((k * 7 + seed * 3) % 5) / 5));
    const rr = r0 + (tip - r0) * (1 - Math.abs(f - 0.5) * 2);
    if (d > rr) return 0;
    return fill(d / Math.max(1, rr), k);
  });
}

/** Сердечко по размеру s: 0 — 3×3, 1 — 5×5, 2 — 7×7, 3 — 9×8. R = { h: тело, hi: свет, sh: тень, sp: блик }. */
const HEARTS = [
  ["h.h", "hhh", ".h."],
  [".h.h.", "hlhhh", "hhhhh", ".hhd.", "..d.."],
  [".hh.hh.", "hshhhhh", "hlhhhhh", "hhhhhhd", ".hhhhd.", "..hhd..", "...d..."],
  [".hh...hh.", "hshh.hhhh", "hlhhhhhhh", "hhhhhhhhd", ".hhhhhhd.", "..hhhhd..", "...hhd...", "....d...."],
];
export function heart(L, x, y, s, R) {
  const rows = HEARTS[s], W = rows[0].length;
  L.sprite(rows, { h: R.h, l: R.hi, s: R.sp, d: R.sh }, Math.round(x - W / 2), Math.round(y - rows.length / 2));
}

/** Нота ♪ (восьмая): головка 3×2, штиль 5 px, флажок. R = { body, hi }. */
export function note(L, x, y, R) {
  x = Math.round(x); y = Math.round(y);
  L.sprite(["...bb.", "...bfb", "...b.f", "...b..", ".bbb..", "bbbb..", ".bb..."], { b: R.body, f: R.body }, x - 3, y - 4);
  L.px(x - 2, y + 1, R.hi);
}
