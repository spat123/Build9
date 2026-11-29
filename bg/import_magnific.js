"use strict";

/**
 * Импортёр 5-слойного параллакса из картинок Magnific Pro (Imagen / Nano Banana) через codixel.
 *
 * Куда класть исходники (любые 1..5 слоёв — отсутствующие пропускаются):
 *   bg/<zone>/raw/far.png    — дальний фон (небо, луна, горы; сплошной)
 *   bg/<zone>/raw/wood.png   — второй задний фон (дальний лес / акведук; хромакей)
 *   bg/<zone>/raw/field.png  — первый задний фон (луг, изгородь, стены; хромакей)
 *   bg/<zone>/raw/road.png   — земля, где бежит герой (Y ≈ 130..180, низ кадра; хромакей)
 *   bg/<zone>/raw/near.png   — ближний силуэтный план (стволы/трава по краям; хромакей)
 *
 * Команды (из корня проекта):
 *   1) Сдвинуть исходники на 50% по X для бесшовной правки стыка в Nano Banana:
 *      node bg/import_magnific.js moonroad --prep-seam
 *      (создаст bg/moonroad/raw/*_seam.png; после правки центрального шва сохраните обратно в raw/*.png)
 *
 *   2) Собрать превью без перезаписи ассетов игры:
 *      node bg/import_magnific.js moonroad --preview-only
 *
 *   3) Собрать и выгрузить слои в assets/zones/ (перезаписывает только те слои, что есть в raw/):
 *      node bg/import_magnific.js moonroad
 *      Доп. флаги: --only=wood,road  --auto-seam  --colors=24  --erode=1
 */

const fs = require("node:fs");
const path = require("node:path");
const P = require("../.claude/skills/codixel/core/pixel.js");

const HEIGHT = 180;

const LAYER_SPECS = [
  { key: "far", chromakey: false, colors: 28, dither: 0.22, smooth: false, alpha: 0.45, haze: 0.0, darken: 0.0 },
  { key: "wood", chromakey: true, colors: 18, dither: false, smooth: true, alpha: 0.45, haze: 0.16, darken: 0.0 },
  { key: "field", chromakey: true, colors: 22, dither: false, smooth: true, alpha: 0.36, haze: 0.14, darken: 0.0 },
  { key: "road", chromakey: true, colors: 24, dither: false, smooth: false, alpha: 0.42, haze: 0.0, darken: 0.0 },
  { key: "near", chromakey: true, colors: 10, dither: false, smooth: false, alpha: 0.14, haze: 0.0, darken: 0.25 },
];

function parseArgs(argv) {
  const opts = {
    zone: "moonroad",
    prepSeam: false,
    previewOnly: false,
    autoSeam: false,
    only: null,
    colorsOverride: 0,
    erode: null,
    tol: 68,
    rawDir: null,
    previewDir: null,
    outDir: null,
  };
  for (const arg of argv.slice(2)) {
    if (!arg.startsWith("--")) {
      opts.zone = arg;
    } else if (arg === "--prep-seam") {
      opts.prepSeam = true;
    } else if (arg === "--preview-only") {
      opts.previewOnly = true;
    } else if (arg === "--auto-seam") {
      opts.autoSeam = true;
    } else if (arg.startsWith("--only=")) {
      opts.only = new Set(arg.slice(7).split(",").map((s) => s.trim()).filter(Boolean));
    } else if (arg.startsWith("--colors=")) {
      opts.colorsOverride = Math.max(4, parseInt(arg.slice(9), 10) || 24);
    } else if (arg.startsWith("--erode=")) {
      opts.erode = Math.max(0, parseInt(arg.slice(8), 10) || 0);
    } else if (arg.startsWith("--tol=")) {
      opts.tol = Math.max(8, parseInt(arg.slice(6), 10) || 68);
    } else if (arg.startsWith("--raw-dir=")) {
      opts.rawDir = arg.slice(10);
    } else if (arg.startsWith("--preview-dir=")) {
      opts.previewDir = arg.slice(14);
    } else if (arg.startsWith("--out-dir=")) {
      opts.outDir = arg.slice(10);
    }
  }
  return opts;
}

function shiftHalfX(buf) {
  const out = new P.Buf(buf.w, buf.h);
  const half = Math.floor(buf.w / 2);
  for (let y = 0; y < buf.h; y++) {
    for (let x = 0; x < buf.w; x++) {
      const sx = (x + half) % buf.w;
      out.px[y * buf.w + x] = buf.px[y * buf.w + sx];
    }
  }
  return out;
}

function detectEdgeColor(buf) {
  const counts = new Map();
  const add = (x, y) => {
    const c = buf.px[y * buf.w + x];
    if (!(c >>> 24)) return;
    const [r, g, b] = P.unpack(c);
    const key = ((r >> 4) << 8) | ((g >> 4) << 4) | (b >> 4);
    const entry = counts.get(key) || [0, 0, 0, 0];
    entry[0] += r;
    entry[1] += g;
    entry[2] += b;
    entry[3] += 1;
    counts.set(key, entry);
  };
  for (let x = 0; x < buf.w; x += 2) {
    add(x, 0);
    add(x, Math.min(buf.h - 1, 6));
  }
  for (let y = 0; y < Math.floor(buf.h * 0.65); y += 2) {
    add(0, y);
    add(buf.w - 1, y);
  }
  let top = null;
  for (const entry of counts.values()) {
    if (!top || entry[3] > top[3]) top = entry;
  }
  if (!top) return [255, 0, 255];
  return [top[0] / top[3], top[1] / top[3], top[2] / top[3]];
}

function isVividChromakey([r, g, b]) {
  return Math.max(r, g, b) - Math.min(r, g, b) > 85;
}

function findCleanNeighbor(buf, pxIdx, isClean, maxRad = 4) {
  const w = buf.w;
  const h = buf.h;
  const x = pxIdx % w;
  const y = Math.floor(pxIdx / w);
  let r = 0, g = 0, b = 0, n = 0;
  for (let rad = 1; rad <= maxRad; rad++) {
    for (let dy = -rad; dy <= rad; dy++) {
      const ny = y + dy;
      if (ny < 0 || ny >= h) continue;
      for (let dx = -rad; dx <= rad; dx++) {
        const nx = x + dx;
        if (nx < 0 || nx >= w) continue;
        const ni = ny * w + nx;
        const nc = buf.px[ni];
        if (!(nc >>> 24)) continue;
        const rgb = P.unpack(nc);
        if (!isClean(rgb, ni)) continue;
        r += rgb[0];
        g += rgb[1];
        b += rgb[2];
        n++;
      }
    }
    if (n > 0) return [Math.round(r / n), Math.round(g / n), Math.round(b / n)];
  }
  return null;
}

function hasTransparentNeighbor(buf, pxIdx, radius = 2) {
  const w = buf.w;
  const h = buf.h;
  const x = pxIdx % w;
  const y = Math.floor(pxIdx / w);
  for (let dy = -radius; dy <= radius; dy++) {
    const ny = y + dy;
    if (ny < 0 || ny >= h) continue;
    for (let dx = -radius; dx <= radius; dx++) {
      const nx = x + dx;
      if (nx < 0 || nx >= w) continue;
      if (!(buf.px[ny * w + nx] >>> 24)) return true;
    }
  }
  return false;
}

function cutBrightMagentaHalo(r, g, b) {
  const mag = Math.min(r, b) - g;
  if (mag <= 48) return false;
  // Keep very dark thin pine twigs/needles (low g, low max channel) for despill instead of deleting
  if (r < 115 && b < 135 && g <= 15) return false;
  return (r > 130 && b > 130) || (g > 15 && b > 140);
}

function stripSpill(buf, bg) {
  const isMagenta = bg[0] > 160 && bg[2] > 160 && bg[1] < 110;
  const isGreen = bg[1] > 160 && bg[0] < 110 && bg[2] < 110;
  if (!isMagenta && !isGreen) return buf;
  const cut = new P.Buf(buf.w, buf.h);
  cut.px.set(buf.px);
  for (let i = 0; i < cut.px.length; i++) {
    const c = cut.px[i];
    if (!(c >>> 24)) continue;
    const [r, g, b] = P.unpack(c);
    if (isMagenta) {
      if (cutBrightMagentaHalo(r, g, b)) cut.px[i] = 0;
    } else if (isGreen && hasTransparentNeighbor(buf, i, 2)) {
      if (g - Math.max(r, b) > 55) cut.px[i] = 0;
    }
  }
  const interiorClean = new Uint8Array(cut.px.length);
  for (let i = 0; i < cut.px.length; i++) {
    const c = cut.px[i];
    if (!(c >>> 24)) continue;
    const [r, g, b] = P.unpack(c);
    if (isMagenta) {
      const mag = Math.min(r, b) - g;
      const pinkCast = r > g + 22 && b >= g - 10;
      const lavenderCast = r >= g - 10 && b > g + 24;
      if (mag <= 0 && !pinkCast && !lavenderCast && !hasTransparentNeighbor(cut, i, 2)) interiorClean[i] = 1;
    } else if (g - Math.max(r, b) <= 18 && !hasTransparentNeighbor(cut, i, 1)) {
      interiorClean[i] = 1;
    }
  }
  const isStrictClean = (_rgb, ni) => interiorClean[ni] === 1;
  const isBasicClean = isMagenta
    ? ([r, g, b]) => Math.min(r, b) - g <= 0 && !(r >= g - 10 && b > g + 24)
    : ([r, g, b]) => g - Math.max(r, b) <= 18;
  const out = new P.Buf(buf.w, buf.h);
  out.px.set(cut.px);
  for (let i = 0; i < cut.px.length; i++) {
    const c = cut.px[i];
    if (!(c >>> 24)) continue;
    const [r, g, b] = P.unpack(c);
    if (isMagenta) {
      const mag = Math.min(r, b) - g;
      const borderSpill =
        (hasTransparentNeighbor(cut, i, 2) && (mag > 0 || (r > g + 22 && b >= g - 12))) ||
        (r >= g - 10 && b > g + 24 && hasTransparentNeighbor(cut, i, 6));
      if (mag > 6 || borderSpill) {
        const nb = findCleanNeighbor(cut, i, isStrictClean, 6) || findCleanNeighbor(cut, i, isBasicClean, 4);
        if (nb) {
          out.px[i] = P.col(nb);
        } else {
          out.px[i] = P.col([Math.min(r, g + 8), g, Math.min(b, g + 14)]);
        }
      }
    } else if (isGreen && g - Math.max(r, b) > 22 && hasTransparentNeighbor(cut, i, 2)) {
      const nb = findCleanNeighbor(cut, i, isStrictClean, 3) || findCleanNeighbor(cut, i, isBasicClean, 2);
      if (nb) out.px[i] = P.col(nb);
    }
  }
  return out;
}

function stripBackground(buf, opts) {
  const bg = detectEdgeColor(buf);
  const vivid = isVividChromakey(bg);
  const erodeN = opts.erode !== null ? opts.erode : (vivid ? 0 : 1);
  let clean = P.removeBg(buf, {
    color: bg,
    tol: opts.tol,
    flood: !vivid,
    erode: erodeN,
  });
  if (vivid) clean = stripSpill(clean, bg);
  return { buf: clean, bg, vivid };
}

function blendSeamX(buf, span = 12, matchContour = false) {
  const out = new P.Buf(buf.w, buf.h);
  out.px.set(buf.px);
  const w = buf.w;
  const half = Math.min(span, Math.floor(w / 6));
  const findTopY = (x) => {
    for (let y = 0; y < buf.h; y++) {
      if (out.px[y * w + x] >>> 24) return y;
    }
    return buf.h;
  };
  if (matchContour) {
    const edgeSpan = Math.min(Math.max(half, Math.floor(w / 10)), Math.floor(w / 4));
    const topL = findTopY(0);
    const topR = findTopY(w - 1);
    const targetTop = Math.max(topL, topR);
    const smoothstep = (t) => t * t * (3 - 2 * t);
    if (topR < targetTop) {
      for (let dx = 0; dx < edgeSpan; dx++) {
        const x = w - 1 - dx;
        const colTop = findTopY(x);
        const capY = Math.round(colTop + (targetTop - colTop) * (1 - smoothstep(dx / edgeSpan)));
        for (let y = 0; y < capY; y++) out.px[y * w + x] = 0;
      }
    }
    if (topL < targetTop) {
      for (let dx = 0; dx < edgeSpan; dx++) {
        const x = dx;
        const colTop = findTopY(x);
        const capY = Math.round(colTop + (targetTop - colTop) * (1 - smoothstep(dx / edgeSpan)));
        for (let y = 0; y < capY; y++) out.px[y * w + x] = 0;
      }
    }
  }
  for (let y = 0; y < buf.h; y++) {
    const leftC = out.px[y * w];
    const rightC = out.px[y * w + (w - 1)];
    if (!(leftC >>> 24) || !(rightC >>> 24)) continue;
    const mid = P.mix(P.unpack(leftC), P.unpack(rightC), 0.5);
    for (let dx = 0; dx < half; dx++) {
      const weight = 1 - dx / half;
      const li = y * w + dx;
      const ri = y * w + (w - 1 - dx);
      if (out.px[li] >>> 24) out.px[li] = P.col(P.mix(P.unpack(out.px[li]), mid, weight));
      if (out.px[ri] >>> 24) out.px[ri] = P.col(P.mix(P.unpack(out.px[ri]), mid, weight));
    }
  }
  return out;
}

function applyTone(buf, spec, hazeCol) {
  if (!spec.haze && !spec.darken) return buf;
  const out = new P.Buf(buf.w, buf.h);
  for (let i = 0; i < buf.px.length; i++) {
    const c = buf.px[i];
    if (!(c >>> 24)) continue;
    let rgb = P.unpack(c);
    if (spec.haze > 0 && hazeCol) rgb = P.mix(rgb, hazeCol, spec.haze);
    if (spec.darken > 0) rgb = P.mix(rgb, [14, 18, 28], spec.darken);
    out.px[i] = P.col(rgb);
  }
  return out;
}

function averageSkyColor(farBuf) {
  let r = 0, g = 0, b = 0, n = 0;
  for (let y = Math.floor(farBuf.h * 0.25); y < Math.floor(farBuf.h * 0.5); y++) {
    for (let x = 0; x < farBuf.w; x += 4) {
      const c = farBuf.px[y * farBuf.w + x];
      if (!(c >>> 24)) continue;
      const [cr, cg, cb] = P.unpack(c);
      r += cr;
      g += cg;
      b += cb;
      n++;
    }
  }
  return n ? [Math.round(r / n), Math.round(g / n), Math.round(b / n)] : [38, 66, 94];
}

function processLayer(srcBuf, spec, opts, hazeCol) {
  let work = srcBuf;
  let info = "";
  if (spec.chromakey) {
    const stripped = stripBackground(work, opts);
    work = stripped.buf;
    info = `bg=[${stripped.bg.map(Math.round).join(",")}] holes=${stripped.vivid ? "all" : "edge"}`;
  }
  const colorLimit = opts.colorsOverride || spec.colors;
  const targetW = Math.max(320, Math.round((work.w * HEIGHT) / work.h));
  if (opts.autoSeam) {
    const rawSpan = Math.max(12, Math.round((12 * work.w) / targetW));
    const matchContour = spec.key === "wood" || spec.key === "field" || spec.key === "road";
    work = blendSeamX(work, rawSpan, matchContour);
  }
  const quantized = P.quantize(work, colorLimit, { dither: spec.dither });
  let px = P.resize(quantized.buf, targetW, HEIGHT, { mode: true, alpha: spec.alpha ?? 0.45 });
  px = P.cleanup(px, { tol: 22 });
  if (spec.smooth) px = P.smoothEdge(px);
  px = applyTone(px, spec, hazeCol);
  const used = P.colorCount(px).length;
  console.log(`  [${spec.key}] ${srcBuf.w}x${srcBuf.h} -> ${px.w}x${px.h}, цветов: ${used}${info ? ", " + info : ""}`);
  return px;
}

function main() {
  const opts = parseArgs(process.argv);
  const zoneDir = opts.previewDir ? path.resolve(opts.previewDir) : path.join(__dirname, opts.zone);
  const rawDir = opts.rawDir ? path.resolve(opts.rawDir) : path.join(__dirname, opts.zone, "raw");
  const outZonesDir = opts.outDir ? path.resolve(opts.outDir) : path.join(__dirname, "../assets/zones");

  if (!fs.existsSync(rawDir)) {
    fs.mkdirSync(rawDir, { recursive: true });
    console.log(`Создана папка для исходников Magnific Pro: ${rawDir}`);
    console.log("Положите туда файлы: far.png, wood.png, field.png, road.png, near.png (любые из них) и запустите снова.");
    return;
  }

  if (opts.prepSeam) {
    let count = 0;
    for (const spec of LAYER_SPECS) {
      if (opts.only && !opts.only.has(spec.key)) continue;
      const srcPath = path.join(rawDir, `${spec.key}.png`);
      if (!fs.existsSync(srcPath)) continue;
      const shifted = shiftHalfX(P.load(srcPath));
      const dstPath = path.join(rawDir, `${spec.key}_seam.png`);
      P.save(shifted, dstPath);
      console.log(`  [seam] ${path.relative(process.cwd(), dstPath)}`);
      count++;
    }
    if (!count) console.log(`В ${rawDir} нет PNG-файлов (far.png, wood.png, ...).`);
    return;
  }

  const built = [];
  let hazeCol = null;
  for (const spec of LAYER_SPECS) {
    if (opts.only && !opts.only.has(spec.key)) continue;
    const srcPath = path.join(rawDir, `${spec.key}.png`);
    if (!fs.existsSync(srcPath)) continue;
    const raw = P.load(srcPath);
    const layer = processLayer(raw, spec, opts, hazeCol);
    if (spec.key === "far") hazeCol = averageSkyColor(layer);
    built.push({ key: spec.key, buf: layer });
  }

  if (!built.length) {
    console.log(`В ${rawDir} пока нет файлов слоёв (far.png, wood.png, field.png, road.png, near.png).`);
    return;
  }

  const comp = new P.Buf(320, HEIGHT);
  for (const item of built) {
    comp.sprite(item.buf, 0, 0);
  }

  const previewSheet = P.sheet(
    built.map((b) => ({ buf: b.buf, label: b.key.toUpperCase() })).concat([{ buf: comp, label: "COMPOSITE" }]),
    { cols: 2, fit: 220 }
  );
  fs.mkdirSync(zoneDir, { recursive: true });
  P.save(previewSheet, path.join(zoneDir, "preview_layers.png"));
  P.save(comp, path.join(zoneDir, "preview_composite.png"));
  console.log(`Превью сохранено: bg/${opts.zone}/preview_layers.png и preview_composite.png`);

  if (!opts.previewOnly) {
    fs.mkdirSync(outZonesDir, { recursive: true });
    for (const item of built) {
      const dst = path.join(outZonesDir, `${opts.zone}_${item.key}.png`);
      P.save(item.buf, dst);
      console.log(`  -> ${path.relative(path.join(__dirname, ".."), dst)}`);
    }
    if (!opts.only) {
      const mainDst = path.join(outZonesDir, `${opts.zone}.png`);
      P.save(comp, mainDst);
      console.log(`  -> ${path.relative(path.join(__dirname, ".."), mainDst)}`);
    }
    console.log("Готово! Если добавились новые файлы в assets/zones/, запустите: Godot --headless --path . --import");
  }
}

if (require.main === module) main();

module.exports = {
  HEIGHT,
  LAYER_SPECS,
  stripBackground,
  blendSeamX,
  averageSkyColor,
  processLayer,
};
