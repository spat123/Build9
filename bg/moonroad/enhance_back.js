"use strict";

/**
 * Пост-обработка задних слоёв «Лунной дороги» (far, wood, field)
 * под ночную палитру и контраст передних планов (road, near).
 *
 * Запуск:
 *   node bg/moonroad/enhance_back.js --preview-only
 *   node bg/moonroad/enhance_back.js
 */

const fs = require("node:fs");
const path = require("node:path");
const P = require("../../.claude/skills/codixel/core/pixel.js");
const M = require("../import_magnific.js");
const { hills } = require("../terrain.js");

const HEIGHT = M.HEIGHT;
const WIDTH = 323;
const WOOD_WIDTH = 646;

function clamp(v, lo = 0, hi = 255) {
  return Math.max(lo, Math.min(hi, v));
}

function smoothstep(t) {
  const x = clamp(t, 0, 1);
  return x * x * (3 - 2 * x);
}

function lerpRgb(a, b, t) {
  return [
    Math.round(a[0] + (b[0] - a[0]) * t),
    Math.round(a[1] + (b[1] - a[1]) * t),
    Math.round(a[2] + (b[2] - a[2]) * t),
  ];
}

function sampleRamp(stops, t) {
  const c = clamp(t, 0, 1);
  for (let i = 0; i < stops.length - 1; i++) {
    const [t0, c0] = stops[i];
    const [t1, c1] = stops[i + 1];
    if (c <= t1) {
      const f = (c - t0) / Math.max(0.0001, t1 - t0);
      return lerpRgb(c0, c1, f);
    }
  }
  return stops[stops.length - 1][1];
}

function buildNightFar(rawPath) {
  const raw = P.load(rawPath);
  const w = raw.w;
  const h = raw.h;
  const graded = new P.Buf(w, h);
  graded.px.set(raw.px);

  for (let y = 0; y < h; y++) {
    const yn = y / h;
    // Глубина ночного неба сверху
    const zenithDark = yn < 0.24 ? (1 - yn / 0.24) * 0.48 : 0;
    // Светящийся туман долины за лесом (пик на y ≈ 84..110 из 180)
    let mistFactor = 0;
    let mistTarget = [92, 142, 180];
    if (yn >= 0.37) {
      mistFactor = smoothstep((yn - 0.37) / 0.16) * 0.92;
      if (yn > 0.56) {
        const lowerT = smoothstep((yn - 0.56) / 0.22);
        mistFactor = Math.max(mistFactor, 0.96);
        mistTarget = lerpRgb([92, 142, 180], [50, 90, 124], lowerT);
      }
    }

    for (let x = 0; x < w; x++) {
      const idx = y * w + x;
      let [r, g, b] = P.unpack(graded.px[idx]);

      // Убираем тёплый розовый закат на дальних холмах
      if (yn > 0.24 && yn < 0.58 && r > g + 2 && b >= g) {
        r = Math.min(r, Math.round(g * 0.68 + b * 0.14));
      }

      // Усиливаем ночную глубину верхнего неба (не трогая яркую луну/блики)
      const lum = 0.299 * r + 0.587 * g + 0.114 * b;
      if (zenithDark > 0 && lum < 120) {
        [r, g, b] = lerpRgb([r, g, b], [10, 26, 54], zenithDark);
      }

      // Лунный туман в нижней долине для контраста со слоем wood
      if (mistFactor > 0) {
        [r, g, b] = lerpRgb([r, g, b], mistTarget, mistFactor);
      }

      graded.px[idx] = P.col([r, g, b]);
    }
  }

  const seamed = M.blendSeamX(graded, Math.round((14 * w) / WIDTH), false);
  const quantized = P.quantize(seamed, 24, { dither: false });
  const out = P.resize(quantized.buf, WIDTH, HEIGHT, { mode: true, alpha: 0.45 });

  // Тонкие пиксельные звёзды в верхнем чистом небе (вдали от луны и облаков)
  const rng = P.rng(77);
  const moonX = 144;
  const moonY = 18;
  let placed = 0;
  for (let attempt = 0; attempt < 260 && placed < 26; attempt++) {
    const sx = 6 + Math.floor(rng() * (WIDTH - 12));
    const sy = 3 + Math.floor(rng() * 38);
    if ((sx - moonX) ** 2 + (sy - moonY) ** 2 < 24 ** 2) continue;
    const [r, g, b] = P.unpack(out.px[sy * WIDTH + sx]);
    if (r > 30 || g > 68 || b > 112) continue;
    let crowded = false;
    for (let dy = -3; dy <= 3 && !crowded; dy++) {
      for (let dx = -3; dx <= 3; dx++) {
        if (!dx && !dy) continue;
        const ny = sy + dy;
        const nx = sx + dx;
        if (ny < 0 || ny >= HEIGHT || nx < 0 || nx >= WIDTH) continue;
        const [nr, ng, nb] = P.unpack(out.px[ny * WIDTH + nx]);
        if (nr > 100 && ng > 130) {
          crowded = true;
          break;
        }
      }
    }
    if (crowded) continue;
    const starCol = placed % 5 === 0 ? [184, 214, 246] : [116, 156, 198];
    out.pset(sx, sy, starCol);
    placed++;
  }

  console.log(`  [far] ${w}x${h} -> ${out.w}x${out.h}, цветов: ${P.colorCount(out).length}, звёзд: ${placed}`);
  return out;
}

function coniferWrapped(buf, opt) {
  const W = buf.w;
  for (const offset of [0, -W, W]) {
    P.conifer(buf, { ...opt, x: opt.x + offset });
  }
}

function buildCrispWood() {
  const wood = new P.Buf(WOOD_WIDTH, HEIGHT);
  const backRng = P.rng(104);
  const frontRng = P.rng(209);

  // 1) Сплошной дальний ярус леса (поднятый до y≈95..106 чтобы стволы не торчали «палками»)
  const backPine = [[40, 78, 108], [48, 88, 118], [58, 100, 130]];
  const backBark = [[34, 68, 96], [42, 78, 106]];
  hills(wood, 96, 8, 3, backPine[0], 41);
  for (let x = 0; x < WOOD_WIDTH; x += 4 + Math.round(backRng() * 3)) {
    const uDip =
      Math.exp(-(((x - 134) / 48) ** 2)) * 0.55 +
      Math.exp(-(((x - 462) / 56) ** 2)) * 0.42;
    const cluster = 0.72 + 0.35 * (0.5 + 0.5 * Math.sin(x * 0.095 + 1.2));
    const base = 98 + Math.round(uDip * 14 + backRng() * 4);
    const h = Math.max(8, Math.round((16 + backRng() * 14) * cluster * (1 - uDip * 0.68)));
    coniferWrapped(wood, {
      x,
      base,
      h,
      rx: 3.5 + h * 0.24,
      cols: backPine,
      bark: backBark,
      seed: Math.round(x) + 17,
    });
  }

  // 2) Плотный передний еловый гребень с гладкой U-ложбиной в центре
  const frontPine = [[17, 42, 66], [23, 52, 78], [32, 66, 92]];
  const frontBark = [[14, 34, 54], [19, 44, 66]];
  const frontMask = new P.Buf(WOOD_WIDTH, HEIGHT);
  hills(frontMask, 104, 7, 4, frontPine[0], 83);
  for (let x = 2; x < WOOD_WIDTH; x += 4 + Math.round(frontRng() * 3)) {
    const uDip =
      Math.exp(-(((x - 134) / 52) ** 2)) * 0.62 +
      Math.exp(-(((x - 460) / 58) ** 2)) * 0.44;
    const cluster = 0.68 + 0.42 * (0.5 + 0.5 * Math.sin(x * 0.11 + 0.4));
    const base = 104 + Math.round(uDip * 12 + frontRng() * 4);
    const h = Math.max(8, Math.round((17 + frontRng() * 16) * cluster * (1 - uDip * 0.7)));
    coniferWrapped(frontMask, {
      x,
      base,
      h,
      rx: 3.8 + h * 0.24,
      cols: frontPine,
      bark: frontBark,
      seed: Math.round(x) + 73,
    });
  }
  wood.sprite(frontMask, 0, 0);

  // Сплошной низ до y=155 чтобы под field не светило небо
  for (let y = 108; y < 156; y++) {
    const lowCol = y > 132 ? [14, 34, 54] : frontPine[0];
    for (let x = 0; x < WOOD_WIDTH; x++) {
      if (!(wood.px[y * WOOD_WIDTH + x] >>> 24)) {
        wood.px[y * WOOD_WIDTH + x] = P.col(lowCol);
      }
    }
  }

  console.log(`  [wood] procedural U-valley -> ${wood.w}x${wood.h}, цветов: ${P.colorCount(wood).length}`);
  return wood;
}

function removeCenterTreeFromField(buf) {
  // На исходнике field.png одинокое дерево стоит в центре (x ≈ 426..522, y < ~320)
  const w = buf.w;
  const h = buf.h;
  const out = new P.Buf(w, h);
  out.px.set(buf.px);

  const x0 = 424;
  const x1 = 524;
  const findTop = (x) => {
    for (let y = 0; y < h; y++) {
      if (out.px[y * w + x] >>> 24) return y;
    }
    return h;
  };
  const leftTop = findTop(x0 - 4);
  const rightTop = findTop(x1 + 4);

  for (let x = x0; x <= x1; x++) {
    const t = (x - x0) / (x1 - x0);
    const hillY = Math.round(leftTop + (rightTop - leftTop) * t + Math.sin(t * Math.PI) * 2);
    const lx = x0 - 4 - ((x - x0) % 28);
    const rx = x1 + 4 + ((x1 - x) % 28);
    const lTop = findTop(lx);
    const rTop = findTop(rx);
    for (let y = 0; y < hillY; y++) {
      out.px[y * w + x] = 0;
    }
    for (let dy = 0; dy < 44 && hillY + dy < h; dy++) {
      const lc = buf.px[Math.min(h - 1, lTop + dy) * w + lx];
      const rc = buf.px[Math.min(h - 1, rTop + dy) * w + rx];
      if ((lc >>> 24) && (rc >>> 24)) {
        out.px[(hillY + dy) * w + x] = P.col(lerpRgb(P.unpack(lc), P.unpack(rc), smoothstep(t)));
      } else if (lc >>> 24) {
        out.px[(hillY + dy) * w + x] = lc;
      } else if (rc >>> 24) {
        out.px[(hillY + dy) * w + x] = rc;
      }
    }
  }
  return out;
}

function buildNightField(rawPath) {
  const raw = P.load(rawPath);
  const stripped = M.stripBackground(raw, { erode: 0, tol: 68 });
  const cleared = removeCenterTreeFromField(stripped.buf);
  const w = cleared.w;
  const h = cleared.h;

  // Ночные палитры, согласованные с road (road чуть теплее и контрастнее спереди, field глубже сзади)
  const grassRamp = [
    [0.0, [13, 30, 48]],
    [0.35, [22, 50, 64]],
    [0.7, [38, 70, 74]],
    [1.0, [64, 94, 86]],
  ];
  const timberRamp = [
    [0.0, [14, 21, 34]],
    [0.45, [28, 40, 54]],
    [1.0, [68, 86, 98]],
  ];

  const night = new P.Buf(w, h);
  for (let i = 0; i < w * h; i++) {
    const c = cleared.px[i];
    if (!(c >>> 24)) continue;
    const [r, g, b] = P.unpack(c);
    const lum = 0.299 * r + 0.587 * g + 0.114 * b;
    const t = smoothstep((lum - 36) / 138);
    // Столбы забора и камни почти нейтральные; трава и стога с тёплым зелено-жёлтым сдвигом
    const warm = clamp((Math.max(r, g) - b - 10) / 42, 0, 1);
    const grassCol = sampleRamp(grassRamp, t);
    const woodCol = sampleRamp(timberRamp, t);
    let rgb = lerpRgb(woodCol, grassCol, warm);

    // Едва заметный лунно-соломенный оттенок на светлых верхушках стогов
    if (r > g - 6 && lum > 132) {
      rgb = lerpRgb(rgb, [84, 102, 86], 0.32);
    }
    night.px[i] = P.col(rgb);
  }

  const seamed = M.blendSeamX(night, Math.round((14 * w) / WIDTH), true);
  const quantized = P.quantize(seamed, 20, { dither: false });
  let out = P.resize(quantized.buf, WIDTH, HEIGHT, { mode: true, alpha: 0.36 });
  out = P.cleanup(out, { tol: 20 });
  out = P.smoothEdge(out);

  console.log(`  [field] ${w}x${h} -> ${out.w}x${out.h}, цветов: ${P.colorCount(out).length}`);
  return out;
}

function main() {
  const previewOnly = process.argv.includes("--preview-only");
  const rootDir = path.join(__dirname, "../..");
  const rawDir = path.join(__dirname, "raw");
  const outZonesDir = path.join(rootDir, "assets/zones");

  console.log("Улучшение задних планов Лунной дороги...");
  const far = buildNightFar(path.join(rawDir, "far.png"));
  const wood = buildCrispWood();
  const field = buildNightField(path.join(rawDir, "field.png"));
  const road = P.load(path.join(outZonesDir, "moonroad_road.png"));
  const near = P.load(path.join(outZonesDir, "moonroad_near.png"));

  const comp = new P.Buf(WIDTH, HEIGHT);
  for (const layer of [far, wood, field, road, near]) {
    comp.sprite(layer, 0, 0);
  }

  const sheet = P.sheet(
    [
      { buf: far, label: "FAR (NIGHT+MIST)" },
      { buf: wood, label: "WOOD (CRISP)" },
      { buf: field, label: "FIELD (MOON)" },
      { buf: road, label: "ROAD" },
      { buf: near, label: "NEAR" },
      { buf: comp, label: "COMPOSITE" },
    ],
    { cols: 2, fit: 220 }
  );
  P.save(sheet, path.join(__dirname, "preview_layers.png"));
  P.save(comp, path.join(__dirname, "preview_composite.png"));
  console.log("Превью обновлено: bg/moonroad/preview_layers.png и preview_composite.png");

  if (!previewOnly) {
    P.save(far, path.join(outZonesDir, "moonroad_far.png"));
    P.save(wood, path.join(outZonesDir, "moonroad_wood.png"));
    P.save(field, path.join(outZonesDir, "moonroad_field.png"));
    P.save(comp, path.join(outZonesDir, "moonroad.png"));
    console.log("Экспортировано в assets/zones/ (moonroad_far, moonroad_wood, moonroad_field, moonroad.png)");
  }
}

main();
