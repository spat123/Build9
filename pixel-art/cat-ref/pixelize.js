// Проба codixel, шаг 1–2: образец кошки из Game/Ref → пиксели. Фон-шахматку сняли заранее (ref_clean.png),
// дальше — библиотека codixel: обрезка, цвета на полном размере, уменьшение «по самому частому цвету», чистка.
const P = require("/Volumes/Work/pixel-game/.claude/skills/codixel/core/pixel.js");

const ref = P.trim(P.load("ref_clean.png"), 0);
console.log("образец", ref.w, "x", ref.h);

const H = 48;                                    // кот-герой ~48 px в высоту сидя
const W = Math.round((ref.w * H) / ref.h);
// цвета режем на полном размере, чтобы глаз не превратился в серое пятно, потом уменьшаем по частому цвету
const q = P.quantize(ref, 12, { dither: false });
let px = P.resize(q.buf, W, H, { mode: true });
px = P.cleanup(px, { tol: 20 });
px = P.smoothEdge(px);
console.log("пиксели", px.w, "x", px.h, "цвета", P.colorCount(px).length, "края", JSON.stringify(P.edgeCheck(px)).slice(0, 120));

// глаз при уменьшении слился с краем морды — ставим его руками, как велит codixel: деталь = сдвиг на шаг палитры
const AMBER = P.rgb(232, 167, 60), PUPIL = P.rgb(26, 19, 32), GLINT = P.rgb(250, 246, 240);
px.pset(36, 10, AMBER); px.pset(36, 11, AMBER); px.pset(37, 11, AMBER); px.pset(37, 10, PUPIL); px.pset(36, 9, PUPIL); px.pset(37, 9, PUPIL);
px.pset(36, 10, GLINT);
P.save(px, "cat_px.png");
P.save(P.sheet([{ buf: ref, label: "REF" }, { buf: px, label: "PX 48" }, { buf: px, label: "1X", scale: 1 }], { fit: 240 }), "step2.png");
