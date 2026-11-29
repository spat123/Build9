"use strict";

const { P, height, saveScene, hills, keep, stoneFloor } = require("../terrain");
const far = new P.Buf(640, height);
const aqueduct = new P.Buf(640, height);
const wall = new P.Buf(640, height);
const near = new P.Buf(840, height);
const stone = [[57, 48, 57], [90, 73, 73], [124, 99, 85], [155, 122, 100], [191, 147, 108], [223, 174, 128]];
P.sky(far, { cols: [[244, 190, 132], [229, 156, 121], [197, 122, 116], [154, 93, 113], [111, 72, 104]], y0: 0, y1: 130 });
far.blob(118, 58, 13, [255, 207, 134], 1);
P.clouds(far, { base: 39, h: 18, cols: [[152, 92, 112], [216, 129, 114], [244, 171, 128]], seed: 29, amount: 1, t: 0, T: 1 });
hills(far, 82, 41, 2, [162, 115, 129], 12);
hills(far, 96, 43, 3, [137, 103, 121], 64);
keep(far, 220, 83, [113, 84, 102], [151, 107, 116], [86, 62, 85]);
keep(far, 445, 94, [118, 89, 103], [148, 106, 110], [103, 73, 92]);
hills(far, 103, 27, 3, [111, 87, 106], 19);
hills(far, 115, 26, 2, [122, 101, 107], 90);

for (let x = 0; x < aqueduct.w; x++) {
  const dx = x % 64 - 32;
  const threshold = 118 - Math.sqrt(Math.max(0, 1 - (dx / 25) ** 2)) * 25;
  for (let y = 81; y < 132; y++) {
    if (Math.abs(dx) <= 25 && y > threshold) continue;
    const row = Math.floor((y - 81) / 4);
    const tile = Math.floor((x + row % 2 * 5) / 10);
    const shade = P.hash(tile, row, 27);
    const isJoint = y % 4 === 0 || (x + row % 2 * 5) % 10 === 0;
    const base = isJoint ? [86, 71, 88] : [115 + shade * 17, 88 + shade * 12, 94 + shade * 8];
    aqueduct.pset(x, y, P.mix(base, [129, 109, 116], Math.max(0, (y - 110) / 25)));
  }
  if (x % 18 < 10) aqueduct.rect(x, 78, x + 1, 81, [108, 86, 98]);
}

const random = P.rng(114);
for (let x = 0; x < wall.w; x += 18) {
  const rise = P.noise(x * 0.013, 0, 116);
  const top = 129 - 5 - Math.floor(rise * 5) * 7;
  for (let y = top; y < 134; y += 7) {
    const color = 1 + Math.floor(random() * 3);
    wall.rect(x, y, x + 18, y + 7, stone[0]);
    wall.rect(x + 1, y, x + 17, y + 6, stone[color]);
    wall.line(x + 1, y, x + 16, y, stone[color + 1]);
    if (random() > 0.5) wall.line(x + 2, y + 4, x + 7, y + 4, stone[color - 1]);
  }
  for (let i = 0; i < 4; i++) {
    const px = x + Math.floor(random() * 17);
    wall.line(px, top, px + (i % 3 - 1), top + random() * 8, i < 2 ? [94, 97, 64] : [156, 129, 70]);
  }
}

for (const x of [179, 382, 587]) {
  wall.rect(x - 15, 75, x + 19, 132, stone[1]);
  wall.rect(x - 13, 77, x + 17, 131, stone[2]);
  wall.rect(x - 15, 75, x + 18, 78, stone[4]);
  for (let y = 82; y < 132; y += 6) {
    wall.line(x - 13, y, x + 17, y, stone[1]);
    wall.line(x - 13, y + 1, x + 14, y + 1, stone[3]);
  }
  wall.poly([[x - 9, 90], [x + 12, 90], [x + 11, 118], [x + 2, 112], [x - 8, 117]], [120, 42, 52]);
  wall.rect(x - 4, 96, x + 7, 100, [213, 151, 84]);
  wall.line(x + 2, 93, x + 2, 106, [213, 151, 84], 2);
}
for (const x of [10, 319, 508, 723]) {
  near.poly([[x - 12, 179], [x - 9, 143], [x - 3, 135], [x + 12, 134], [x + 15, 146], [x + 19, 179]], [42, 33, 45]);
  near.line(x - 7, 144, x + 12, 143, [80, 58, 58], 2);
  near.line(x - 7, 157, x + 16, 156, [68, 48, 51], 2);
  for (let i = 0; i < 16; i++) {
    const tip = x + Math.round(random() * 44 - 22);
    const y = 176 - Math.round(random() * 27);
    near.line(x, 179, tip, y, [43, 27, 44]);
    near.poly([[tip, y + 2], [tip - 4, y - 3], [tip + 2, y - 6], [tip + 5, y - 1]], [75, 43, 54]);
  }
}

saveScene("fortress", [["far", far], ["aqueduct", aqueduct], ["wall", wall], ["floor", stoneFloor(640, stone, 17)], ["near", near]]);
