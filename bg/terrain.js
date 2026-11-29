"use strict";

const path = require("node:path");
const P = require("../.claude/skills/codixel/core/pixel.js");
const height = 180;
const viewportWidth = 320;

function saveScene(name, layers) {
  const output = path.join(__dirname, "../assets/zones");
  const preview = new P.Buf(viewportWidth, height);
  for (const [suffix, layer] of layers) {
    P.save(layer, path.join(output, `${name}_${suffix}.png`));
    preview.sprite(layer, 0, 0);
  }
  P.save(preview, path.join(output, name + ".png"));
}

function hills(buf, base, amplitude, period, color, seed) {
  for (let x = 0; x < buf.w; x++) {
    const angle = x * 2 * Math.PI / buf.w;
    const y = base + amplitude * (P.noise(Math.cos(angle) * period, Math.sin(angle) * period, seed) - 0.5);
    buf.rect(x, y, x + 1, buf.h, color);
  }
}

function keep(buf, x, ground, color, light, outline) {
  for (const [dx, w, height] of [[-24, 16, 18], [-11, 17, 30], [5, 12, 22], [22, 13, 14]]) {
    const y = ground - height;
    buf.rect(x + dx, y, x + dx + w, ground + 2, color);
    buf.rect(x + dx + 1, y + 2, x + dx + 4, ground, light);
    for (let start = 0; start < w - 1; start += 5) buf.rect(x + dx + start, y - 3, x + dx + start + 3, y, color);
    buf.rect(x + dx + Math.floor(w / 2), y + 5, x + dx + Math.floor(w / 2) + 2, y + 10, outline);
  }
  buf.rect(x - 19, ground - 11, x + 32, ground + 2, color);
  buf.line(x - 7, ground - 28, x - 7, ground - 41, outline, 1);
  buf.poly([[x - 7, ground - 41], [x + 3, ground - 38], [x - 7, ground - 35]], outline);
}

function nightSky(buf, { purple = false, tower = true } = {}) {
  const blue = purple
    ? [[93, 90, 154], [73, 75, 137], [52, 57, 109], [34, 37, 78], [23, 25, 60]]
    : [[78, 122, 146], [50, 93, 121], [37, 71, 104], [26, 52, 83], [18, 39, 66]];
  P.sky(buf, { cols: blue, y0: 0, y1: height });
  const random = P.rng(497);
  for (let i = 0; i < buf.w / 5; i++) {
    const x = Math.floor(random() * buf.w);
    const y = Math.floor(random() ** 1.22 * 75);
    buf.pset(x, y, P.mix(blue[1], [177, 191, 207], random() * 0.7));
  }

  const x = purple ? 71 : 159;
  const y = purple ? 45 : 25;
  const halo = purple ? [[69, 72, 133], [83, 85, 152]] : [[38, 75, 105], [49, 94, 123]];
  buf.blob(x, y, 23, halo[0], 0.74, 0.18);
  buf.blob(x, y, 20, halo[1], 1, 0.12);
  buf.blob(x, y, 13, [165, 196, 214], 1, 0);
  buf.blob(x - 1, y - 2, 11, [193, 219, 225], 1, 0);
  for (let py = -12; py <= 12; py++) {
    for (let px = -12; px <= 12; px++) {
      if (px * px + py * py > 132) continue;
      const value = P.noise(px * 0.37, py * 0.38, 47);
      if (value < 0.37) buf.pset(x + px, y + py, [145, 181, 209]);
      else if (value < 0.43) buf.pset(x + px, y + py, [176, 202, 219]);
    }
  }
  P.clouds(buf, { base: 53, h: 13, cols: [blue[2], blue[1], blue[0]], seed: 8, amount: 0.9, t: 0, T: 1 });
  hills(buf, 69, 33, 2, blue[2], 26);
  hills(buf, 81, 33, 3, blue[3], 58);
  if (tower) keep(buf, purple ? 124 : 229, 84, blue[3], blue[2], blue[4]);
  hills(buf, 99, 35, 3, blue[4], 79);
}

function stoneFloor(width, palette, seed) {
  const floor = new P.Buf(width, height);
  floor.rect(0, 129, width, height, palette[0]);
  const random = P.rng(seed);
  let row = 0;
  for (let y = 129; y < height; row++) {
    const depth = (y - 129) / 50;
    const h = 3 + Math.floor(depth * 11);
    for (let x = -36 + random() * 12; x < width; ) {
      const w = 5 + random() * 9 + depth * (13 + random() * 20);
      const side = x + w;
      const base = 1 + Math.floor(random() * (palette.length - 2));
      floor.poly([[x, y + 1], [side - 2, y], [side, y + h - 2], [x + 1, y + h - 1]], palette[base]);
      floor.line(x + 1, y + 1, side - 3, y, palette[Math.min(base + 1, palette.length - 1)]);
      if (w > 10) floor.line(x + 2, y + h - 2, side - 3, y + h - 3, palette[Math.max(base - 1, 0)]);
      x = side + 2;
    }
    y += h + 1;
  }
  return floor;
}

function tallPine(buf, positions, seed, colors) {
  const random = P.rng(seed);
  for (const x of positions) {
    const base = 155 + random() * 10;
    const width = 6 + random() * 4;
    buf.poly([[x - width, base + 4], [x - width / 2, base - 24], [x - width * 0.23, 27], [x + 1, 0], [x + width * 0.6, 0], [x + width * 0.4, 48], [x + width * 0.66, base - 15], [x + width, base + 4]], colors[0]);
    buf.line(x - 2, 21, x - 4, base - 6, colors[1], 2);
    buf.line(x + 1, 65, x - 1, base - 3, colors[1], 1);
    for (let n = 0; n < 4; n++) {
      const y = 11 + n * 12;
      for (const side of [-1, 1]) {
        const spread = 19 + random() * 25;
        const end = x + side * spread;
        buf.poly([[x, y + 3], [end, y - 10 - random() * 5], [end + side * 9, y - 12], [x + side * 11, y + 7], [x, y + 13]], colors[0]);
        for (let b = 1; b < 5; b++) {
          const u = b / 5;
          const tip = P.lerp(x, end, u);
          const top = P.lerp(y + 3, y - 12, u);
          buf.poly([[tip - 4, top + 4], [tip + side * (3 + random() * 6), top - 7], [tip + side * 9, top - 7], [tip + side * 4, top + 5]], colors[n % colors.length]);
        }
      }
    }
  }
}

module.exports = { P, height, saveScene, hills, keep, nightSky, stoneFloor, tallPine };
