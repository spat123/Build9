"use strict";

const { P, height, saveScene, nightSky, stoneFloor } = require("../terrain");
const far = new P.Buf(640, height);
const rail = new P.Buf(640, height);
const arcade = new P.Buf(640, height);
const front = new P.Buf(880, height);
const palette = [[32, 29, 46], [48, 40, 58], [68, 49, 65], [95, 62, 69], [136, 83, 72], [175, 112, 77]];
nightSky(far, { purple: true });

for (let x = 0; x < rail.w; x++) {
  const dx = x % 56 - 28;
  const opening = 122 - Math.sqrt(Math.max(0, 1 - (dx / 22) ** 2)) * 18;
  for (let y = 99; y < 132; y++) {
    if (Math.abs(dx) < 22 && y > opening) continue;
    const grain = P.hash(Math.floor(x / 7), Math.floor(y / 4), 25);
    rail.pset(x, y, [48 + grain * 11, 47 + grain * 10, 89 + grain * 11]);
  }
}

for (let x = 0; x < arcade.w; x++) {
  const local = x % 128;
  const dx = Math.min(local, 128 - local);
  const doorX = local - 64;
  const arch = 68 - Math.sqrt(Math.max(0, 1 - (doorX / 49) ** 2)) * 43;
  const archCurve = Math.hypot(doorX / 49, (68 - 1) / 43);
  for (let y = 0; y < 136; y++) {
    const jamb = dx < 15 + (y > 116 ? 3 : 0);
    if (!jamb && y > arch) continue;
    const row = Math.floor(y / 7);
    const radial = Math.hypot(doorX / 49, (68 - y) / 43);
    const arcBorder = y <= 68 && radial > 0.96 && radial < 1.35;
    const brick = Math.floor((x + row % 2 * 6) / 12);
    const angle = Math.atan2((68 - y) / 43, doorX / 49);
    const mortar = y % 7 === 0 || (x + row % 2 * 6) % 12 === 0;
    const light = Math.max(0, 1 - Math.hypot(dx - 7, y - 76) / 49);
    const shade = Math.min(palette.length - 1, 1 + Math.floor(light * 2 + P.hash(brick, row, 99) * 1.7));
    if (arcBorder) {
      const ring = Math.floor((radial - 0.96) / 0.115);
      const seam = Math.abs((angle * 9) % 1) < 0.13;
      arcade.pset(x, y, palette[Math.max(0, Math.min(5, shade + (seam ? -2 : ring % 2)))]);
    } else if (jamb && (y === 65 || y === 68 || y === 73 || y === 118 || y === 123)) arcade.pset(x, y, palette[Math.min(5, shade + 1)]);
    else arcade.pset(x, y, palette[Math.max(0, shade + (mortar ? -1 : 0))]);
  }
}
for (let x = 0; x < arcade.w; x += 128) {
  const y = 77;
  arcade.line(x - 5, y + 10, x - 4, y + 1, palette[0], 3);
  arcade.line(x - 4, y + 2, x + 3, y, palette[0], 3);
  arcade.poly([[x + 1, y + 1], [x - 1, y - 4], [x + 4, y - 12], [x + 6, y - 9], [x + 6, y - 3], [x + 8, y - 6], [x + 9, y - 2], [x + 7, y + 1]], [247, 143, 69]);
  arcade.poly([[x + 3, y], [x + 2, y - 3], [x + 5, y - 7], [x + 7, y - 1]], [255, 209, 113]);
}
for (const [x, length, slope] of [[12, 93, 0.13], [311, 61, -0.13], [512, 105, 0.22], [731, 57, -0.25]]) {
  for (let y = -6; y < length; y += 7) {
    const px = x + Math.round(y * slope);
    front.ring(px, y, 3.3, 1.6, [27, 22, 38], 1, 1.38);
    front.line(px - 3, y - 3, px - 3, y + 1, [71, 51, 58]);
  }
  front.poly([[x - 22, 179], [x - 21, 159], [x - 16, 149], [x + 8, 148], [x + 13, 151], [x + 17, 180]], palette[0]);
  front.line(x - 17, 151, x + 9, 151, palette[2], 2);
  front.line(x - 19, 164, x + 13, 164, palette[1], 2);
}

saveScene("belfry", [["far", far], ["rail", rail], ["arcade", arcade], ["floor", stoneFloor(640, palette, 24)], ["near", front]]);
