"use strict";

const path = require("node:path");
const P = require("../../.claude/skills/codixel/core/pixel.js");
const white = [255, 255, 255];
const dir = path.resolve(__dirname, "../../assets/ui/px");

function icon(name, draw) {
  const buf = new P.Buf(20, 20);
  draw(buf);
  P.save(buf, path.join(dir, `battle_${name}.png`));
}

icon("heart", buf => {
  buf.poly([[3, 3], [7, 3], [10, 6], [13, 3], [17, 3], [19, 5], [19, 9], [10, 18], [1, 9], [1, 5]], white);
});
icon("paw", buf => {
  for (const [x, y] of [[4, 7], [8, 4], [12, 4], [16, 7]]) buf.blob(x, y, 2, white, 1.0, 0, 1.35);
  buf.poly([[5, 15], [6, 12], [9, 9], [11, 9], [14, 12], [15, 15], [13, 17], [10, 16], [7, 17]], white);
});
icon("sword", buf => {
  buf.poly([[6, 11], [14, 3], [18, 2], [17, 6], [9, 14]], white);
  buf.line(4, 10, 10, 16, white, 2);
  buf.line(7, 13, 3, 17, white, 2);
});
icon("shield", buf => {
  buf.poly([[3, 3], [17, 3], [16, 12], [10, 18], [4, 12]], white);
  buf.poly([[5, 5], [15, 5], [14, 11], [10, 15], [6, 11]], [164, 174, 190]);
});
icon("skill", buf => {
  buf.poly([[10, 1], [12, 6], [17, 9], [12, 11], [10, 18], [7, 12], [2, 9], [7, 7]], white);
});
icon("claw", buf => {
  for (let i = 0; i < 3; i++) {
    const x = 7 + i * 5;
    buf.poly([[x + 1, 2], [x + 2, 4], [x - 3, 11], [x - 6, 17], [x - 6, 12]], white);
  }
});
icon("leap", buf => {
  buf.poly([[2, 10], [6, 7], [11, 7], [13, 5], [15, 5], [15, 3], [17, 5], [19, 7], [17, 9], [17, 12], [15, 12], [13, 10], [9, 11], [6, 15], [3, 15]], white);
  buf.line(4, 10, 1, 7, white);
  buf.line(10, 11, 12, 15, white);
});
icon("rest", buf => {
  buf.poly([[2, 9], [18, 9], [16, 14], [13, 16], [7, 16], [4, 14]], white);
  buf.line(8, 7, 6, 3, white);
  buf.line(13, 7, 12, 4, white);
});
