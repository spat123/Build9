// Рендер стопки слоёв (sprite-stacking) в пиксельный буфер игры. Тот же цикл, что в скилле
// (.claude/skills/sprite-stacking/SKILL.md, «Render»): снизу вверх каждый слой повёрнут на один угол, сжат по
// вертикали под наклон камеры и поднят на 1 px; контур — один раз по готовому силуэту, не по слоям.
// Центр поворота симметричный ((w - 1) / 2) и выборка Math.round — иначе предмет «плавает» на поворотах.

/** img — полоса слоёв (слой у земли слева), count — сколько слоёв */
export function loadStack(img, count) {
  const c = document.createElement("canvas");
  c.width = img.width; c.height = img.height;
  const g = c.getContext("2d");
  g.drawImage(img, 0, 0);
  const w = img.width / count, h = img.height;
  if (!Number.isInteger(w)) throw new Error(`полоса ${img.width} px не делится на ${count} слоёв`);
  const d = g.getImageData(0, 0, img.width, img.height).data;
  // след на земле: где есть хоть один слой — под тень
  const foot = new Uint8Array(w * h);
  for (let z = 0; z < count; z++)
    for (let y = 0; y < h; y++)
      for (let x = 0; x < w; x++) if (d[(y * img.width + z * w + x) * 4 + 3] > 0) foot[y * w + x] = 1;
  return { d, W: img.width, w, h, count, foot };
}

/**
 * Рисует стопку в буфер экрана scr (Uint8ClampedArray sw×sh×4).
 * gx, gy — точка опоры на экране (центр у земли), angle — поворот в радианах (перёд слоя смотрит вниз, +y),
 * squash — наклон камеры (0,75 — вид сверху под углом), ink — цвет контура.
 */
export function drawStack(scr, sw, sh, s, gx, gy, angle, { squash = 0.75, spacing = 1, ink = [26, 19, 32], shadow = 0.32 } = {}) {
  const { d, W, w, h, count, foot } = s;
  const diag = Math.ceil(Math.hypot(w, h)) + 4;
  const lift = Math.ceil((count - 1) * spacing);
  const cw = diag + 4, ch = Math.ceil(diag * squash) + lift + 6;
  const cx = cw >> 1, base = ch - Math.ceil((diag * squash) / 2) - 3;
  const ca = Math.cos(angle), sa = Math.sin(angle), hw = (w - 1) / 2, hh = (h - 1) / 2;
  const loc = new Uint8ClampedArray(cw * ch * 4);
  const ox = Math.round(gx) - cx, oy = Math.round(gy) - base;

  // тень: след на земле, сдвинут вправо-вниз, полупрозрачной темнотой прямо в экран
  if (shadow > 0) {
    for (let y = 0; y < ch; y++) {
      const dy = (y - (base + 2)) / squash;
      if (Math.abs(dy) > diag / 2) continue;
      for (let x = 0; x < cw; x++) {
        const dx = x - (cx + 2);
        const u = Math.round(dx * ca + dy * sa + hw), v = Math.round(-dx * sa + dy * ca + hh);
        if (u < 0 || u >= w || v < 0 || v >= h || !foot[v * w + u]) continue;
        const X = ox + x, Y = oy + y;
        if (X < 0 || Y < 0 || X >= sw || Y >= sh) continue;
        const i = (Y * sw + X) * 4;
        scr[i] *= 1 - shadow; scr[i + 1] *= 1 - shadow; scr[i + 2] *= 1 - shadow * 0.6;
      }
    }
  }

  // слои снизу вверх
  for (let z = 0; z < count; z++) {
    const top = base - Math.round(z * spacing);
    for (let y = 0; y < ch; y++) {
      const dy = (y - top) / squash;
      if (Math.abs(dy) > diag / 2) continue;
      for (let x = 0; x < cw; x++) {
        const dx = x - cx;
        const u = Math.round(dx * ca + dy * sa + hw), v = Math.round(-dx * sa + dy * ca + hh);
        if (u < 0 || u >= w || v < 0 || v >= h) continue;
        const k = (v * W + z * w + u) * 4;
        if (d[k + 3] === 0) continue;
        const j = (y * cw + x) * 4;
        loc[j] = d[k]; loc[j + 1] = d[k + 1]; loc[j + 2] = d[k + 2]; loc[j + 3] = 255;
      }
    }
  }

  // контур один раз по силуэту, затем перенос в экран
  const A = (x, y) => x >= 0 && y >= 0 && x < cw && y < ch && loc[(y * cw + x) * 4 + 3] > 0;
  for (let y = 0; y < ch; y++) {
    for (let x = 0; x < cw; x++) {
      const X = ox + x, Y = oy + y;
      if (X < 0 || Y < 0 || X >= sw || Y >= sh) continue;
      const j = (y * cw + x) * 4, i = (Y * sw + X) * 4;
      if (loc[j + 3]) { scr[i] = loc[j]; scr[i + 1] = loc[j + 1]; scr[i + 2] = loc[j + 2]; scr[i + 3] = 255; }
      else if (A(x - 1, y) || A(x + 1, y) || A(x, y - 1) || A(x, y + 1)) { scr[i] = ink[0]; scr[i + 1] = ink[1]; scr[i + 2] = ink[2]; scr[i + 3] = 255; }
    }
  }
}
