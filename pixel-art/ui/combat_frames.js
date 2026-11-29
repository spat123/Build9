"use strict";

const path = require("node:path");
const P = require("../../.claude/skills/codixel/core/pixel.js");

const out = path.join(__dirname, "../../assets/ui/px");
const dimensions = [32, 28];

function panel(name, colors, corners = false) {
  const [w, h] = dimensions;
  const [shadow, rim, light, face, lower] = colors;
  const tile = new P.Buf(w, h);
  const inset = (d, color, corner) => tile.poly([
    [d, d + corner], [d + corner, d], [w - 1 - d - corner, d], [w - 1 - d, d + corner],
    [w - 1 - d, h - 1 - d - corner], [w - 1 - d - corner, h - 1 - d],
    [d + corner, h - 1 - d], [d, h - 1 - d - corner],
  ], color);
  inset(0, shadow, 3);
  inset(1, rim, 3);
  inset(2, light, 2);
  inset(3, lower, 2);
  inset(4, face, 2);
  tile.line(7, 3, w - 8, 3, rim);
  tile.line(7, h - 4, w - 8, h - 4, shadow);
  if (corners) {
    for (const x of [5, w - 6]) {
      for (const y of [5, h - 6]) {
        tile.pset(x, y, light);
        tile.pset(x - 1, y, rim);
        tile.pset(x + 1, y, rim);
        tile.pset(x, y - 1, rim);
        tile.pset(x, y + 1, rim);
      }
    }
  }
  P.save(tile.scaled(2), path.join(out, "ornate_" + name + ".png"));
}

panel("plate", [[14, 17, 26], [59, 77, 83], [122, 126, 110], [24, 37, 48], [35, 49, 58]]);
panel("steel", [[13, 17, 24], [55, 77, 89], [120, 153, 156], [29, 48, 61], [38, 63, 73]], true);
panel("paper", [[37, 25, 29], [104, 73, 49], [188, 151, 99], [225, 199, 151], [188, 146, 98]], true);
panel("spent", [[18, 24, 33], [58, 71, 85], [113, 129, 142], [66, 77, 89], [79, 94, 104]], true);
panel("wine", [[29, 17, 28], [108, 55, 53], [200, 139, 83], [111, 45, 49], [144, 70, 56]], true);
panel("bronze", [[37, 26, 29], [120, 81, 50], [214, 169, 99], [83, 56, 45], [111, 77, 50]]);

const band = new P.Buf(12, 14);
for (let y = 0; y < band.h; y++) {
  const stops = [[115, 134, 132], [51, 66, 68], [25, 35, 46], [21, 30, 41], [19, 28, 38]];
  const color = y < 2 ? stops[y] : P.ramp(stops.slice(2), (y - 2) / 12);
  band.rect(0, y, band.w, y + 1, color);
}
P.save(band.scaled(2), path.join(out, "ornate_tray.png"));

const stack = new P.Buf(19, 20);
for (const [x, y] of [[5, 1], [3, 3], [1, 5]]) {
  stack.poly([[x, y + 2], [x + 2, y], [x + 11, y + 1], [x + 12, y + 3], [x + 11, y + 13], [x + 1, y + 14]], [24, 32, 41]);
  stack.line(x + 2, y + 1, x + 10, y + 2, [154, 156, 140]);
  stack.line(x + 1, y + 2, x + 1, y + 12, [133, 145, 138]);
  stack.line(x + 2, y + 12, x + 10, y + 12, [113, 129, 130]);
  stack.line(x + 10, y + 3, x + 10, y + 11, [79, 101, 111]);
}
stack.poly([[4, 10], [7, 8], [10, 10], [9, 13], [5, 13]], [124, 144, 143]);
P.save(stack, path.join(out, "battle_stack.png"));
