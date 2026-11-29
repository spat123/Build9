// Проба codixel, шаги 3–4: кости на полноразмерном образце (голова и хвост), ожидание в 8 кадров,
// потом каждый кадр переводим в пиксели одной палитрой (как велит скилл для спрайтов меньше 64 px).
const P = require("/Volumes/Work/pixel-game/.claude/skills/codixel/core/pixel.js");

const ref = P.trim(P.load("ref_clean.png"), 0);
const M = 24;                                   // запас по краям: голова при повороте выходит за рамку
const rig = new P.Rig(ref)
  .bone("body", null, 150, 300, 200, 160)
  .bone("head", "body", 215, 150, 315, 95)
  .bone("tail", "body", 78, 338, 20, 318)
  .bind({
    joint: 3,
    paint: {
      head: [[168, 0], [327, 0], [327, 150], [262, 150], [220, 158], [190, 162], [168, 150]],
      tail: [[0, 270], [74, 270], [74, 363], [0, 363]],
      body: [[74, 162], [190, 164], [220, 160], [262, 152], [327, 152], [327, 363], [74, 363]],
    },
  });

// кто чем владеет — проверка до анимации (раздел скилла «Bones»)
const own = P.ruler(rig.ownerMap(), 1, { step: 40 });
rig.drawBones(own, 0, 0, {}, { scale: 1 });
P.save(P.sheet([own, rig.legend()], { fit: 360 }), "owners.png");

const N = 8, H = 48;
const full = [], poses = [];
for (let i = 0; i < N; i++) {
  const t = i / N, s = Math.sin(t * Math.PI * 2);
  // хвост машет; голову не крутим — поворот маленького спрайта «кипит» (проход 1: 11–28 % точек головы за кадр)
  const pose = { tail: 0.2 * s, head: 0 };
  const b = new P.Buf(ref.w + 2 * M, ref.h + 2 * M);
  rig.draw(b, M, M, pose);
  full.push(b); poses.push(pose);
}

// пиксели: палитра с первого кадра на полном размере, остальные кадры — в неё же
const W = Math.round(((ref.w + 2 * M) * H) / ref.h);
const HH = Math.round(((ref.h + 2 * M) * H) / ref.h);
const pal = P.quantize(full[0], 12, { dither: false }).palette;
const AMBER = P.rgb(232, 167, 60), PUPIL = P.rgb(26, 19, 32), GLINT = P.rgb(250, 246, 240);
const sx = W / (ref.w + 2 * M), sy = HH / (ref.h + 2 * M);
const frames = full.map((f, i) => {
  let px = P.resize(P.quantize(f, 12, { palette: pal }).buf, W, HH, { mode: true });
  px = P.smoothEdge(P.cleanup(px, { tol: 20 }));
  // глаз едет вместе с головой: точку глаза образца поворачиваем вокруг шеи на угол головы
  const a = poses[i].head, cx = 215, cy = 150, ex = 289, ey = 95;
  const rx = cx + (ex - cx) * Math.cos(a) - (ey - cy) * Math.sin(a), ry = cy + (ex - cx) * Math.sin(a) + (ey - cy) * Math.cos(a);
  const X = Math.round((rx + M) * sx) - 1, Y = Math.round((ry + M) * sy) - 1;
  if (i === 5) {                                           // моргание на одном кадре
    px.pset(X, Y + 1, PUPIL); px.pset(X + 1, Y + 1, PUPIL);
    const lid = px.get(X - 3, Y + 1);   // веко — цвет шерсти головы левее глаза px.pset(X, Y, lid); px.pset(X + 1, Y, lid); px.pset(X, Y + 2, lid); px.pset(X + 1, Y + 2, lid);
  } else {
    px.pset(X, Y, PUPIL); px.pset(X + 1, Y, PUPIL);
    px.pset(X, Y + 1, GLINT); px.pset(X + 1, Y + 1, PUPIL);
    px.pset(X, Y + 2, AMBER); px.pset(X + 1, Y + 2, AMBER);
  }
  return px;
});

const outl = frames.map((f) => P.outline(f, PUPIL));       // контур 1 px — правило нашей игры, ставим после костей
P.save(P.sheet(outl.map((f, i) => ({ buf: f, label: String(i + 1) })), { cols: 8, scale: 5 }), "frames.png");
P.save(P.sheet([{ buf: full[0], label: "FULL 1" }, { buf: full[2], label: "FULL 3" }, { buf: full[6], label: "FULL 7" }], { fit: 200 }), "full.png");
const bg = (f) => { const b = new P.Buf(f.w, f.h); b.rect(0, 0, f.w, f.h, P.rgb(43, 47, 58)); b.sprite(f, 0, 0); return b; };
require("fs").writeFileSync("cat_idle.gif", P.gif(outl.map(bg), { delay: [140, 140, 140, 140, 140, 90, 140, 140], scale: 6 }));
const sheet = P.pack(outl, { cols: 8 });
P.save(sheet, "cat_idle_sheet.png");
console.log("кадр", outl[0].w, "x", outl[0].h, "кадров", outl.length, "лист", sheet.w, "x", sheet.h);
