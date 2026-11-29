"use strict";

const path = require("node:path");
const P = require("../../.claude/skills/codixel/core/pixel.js");
const exportSheet = require("../export-sheet.js");

const output = path.join(__dirname, "../../assets");
const ink = [21, 19, 32];
const mail = [39, 43, 57];
const steel = [[38, 43, 60], [58, 67, 88], [82, 99, 119], [117, 139, 154], [152, 172, 181], [200, 208, 200]];
const fur = [[54, 53, 71], [81, 86, 105], [108, 115, 133], [140, 148, 160], [165, 170, 175]];
const cloth = [[51, 23, 40], [79, 31, 50], [112, 44, 64], [143, 64, 74]];
const brass = [[88, 60, 45], [147, 107, 64], [196, 150, 88], [227, 185, 118]];

function drawHead(buf, x, y, { blink = false, hurt = false } = {}) {
  const p = (points, color) => buf.poly(points.map(([a, b]) => [x + a, y + b]), color);
  const l = (ax, ay, bx, by, color) => buf.line(x + ax, y + ay, x + bx, y + by, color);

  p([[0, 8], [1, 3], [1, -1], [3, -1], [9, 3], [15, 3], [19, 0], [22, 0], [23, 7], [24, 8], [25, 12], [25, 15], [26, 16], [26, 20], [24, 22], [19, 24], [10, 24], [5, 22], [2, 18], [0, 14]], ink);
  p([[2, 9], [2, 2], [3, 1], [8, 5], [15, 5], [20, 2], [21, 2], [22, 8], [24, 10], [23, 15], [25, 17], [25, 20], [22, 22], [18, 23], [10, 23], [5, 21], [3, 18]], fur[2]);
  p([[3, 3], [6, 5], [7, 7], [4, 9]], [146, 101, 116]);
  p([[20, 3], [21, 3], [21, 7], [18, 6]], [127, 84, 102]);
  p([[3, 15], [7, 14], [9, 17], [9, 19], [13, 21], [19, 22], [17, 23], [9, 23], [5, 21]], fur[1]);
  p([[10, 17], [15, 17], [18, 18], [21, 17], [24, 18], [24, 21], [21, 22], [14, 22], [11, 20]], fur[3]);
  p([[17, 18], [20, 17], [23, 18], [23, 20], [20, 21], [16, 20]], fur[4]);
  l(22, 17, 24, 17, [115, 77, 86]);
  buf.pset(x + 23, y + 18, [51, 32, 44]);
  l(20, 21, 23, 21, [64, 56, 69]);
  l(18, 19, 13, 18, fur[4]);
  l(17, 20, 12, 20, fur[3]);
  buf.pset(x + 25, y + 20, fur[3]);

  // Steel brow and raised central rib. The steel colours differ from the fur beneath.
  p([[1, 12], [2, 8], [8, 4], [15, 4], [20, 6], [23, 9], [25, 12], [22, 13], [16, 12], [10, 13], [5, 16], [2, 16]], ink);
  p([[2, 12], [4, 8], [9, 5], [15, 5], [19, 7], [22, 9], [23, 11], [18, 10], [13, 10], [7, 12], [4, 14]], steel[2]);
  p([[5, 8], [10, 6], [15, 6], [19, 8], [18, 9], [13, 8], [8, 10], [5, 11]], steel[3]);
  l(9, 5, 13, 5, steel[4]);
  l(6, 7, 10, 6, steel[4]);
  p([[13, 5], [16, 5], [19, 8], [20, 10], [18, 10], [17, 8], [15, 6]], steel[4]);
  l(4, 13, 12, 10, steel[4]);
  l(13, 10, 17, 10, steel[5]);
  l(19, 10, 23, 11, steel[3]);
  buf.pset(x + 5, y + 13, steel[5]);
  buf.pset(x + 10, y + 12, steel[0]);
  buf.pset(x + 19, y + 11, steel[5]);

  if (blink || hurt) {
    l(12, 15, 17, 16, fur[0]);
    l(22, 15, 24, 15, fur[0]);
  } else {
    p([[10, 15], [13, 14], [18, 15], [17, 17], [13, 17], [11, 16]], ink);
    l(12, 15, 16, 16, [235, 166, 70]);
    buf.pset(x + 13, y + 15, [253, 213, 110]);
    buf.pset(x + 15, y + 15, [59, 35, 35]);
    buf.pset(x + 22, y + 14, ink);
    l(22, 15, 24, 15, [196, 132, 59]);
    buf.pset(x + 23, y + 15, [65, 39, 38]);
  }
}

function shapedLimb(buf, start, end, startWidth, endWidth, bright) {
  const [ax, ay] = start;
  const [bx, by] = end;
  const length = Math.max(1, Math.hypot(bx - ax, by - ay));
  const nx = (by - ay) / length;
  const ny = -(bx - ax) / length;
  const a = (u, v) => [P.lerp(ax, bx, u) + nx * v, P.lerp(ay, by, u) + ny * v];
  const p = (list, color) => buf.poly(list.map(([u, v]) => a(u, v)), color);
  p([[0, -startWidth], [0, startWidth], [0.83, endWidth + 0.4], [1, endWidth - 0.5], [1, -endWidth]], ink);
  p([[0.09, -startWidth + 1], [0.06, startWidth - 1], [0.84, endWidth - 0.8], [0.93, -endWidth + 1]], steel[bright ? 2 : 1]);
  p([[0.12, -startWidth + 1.2], [0.26, -0.2], [0.8, 0.4], [0.9, -endWidth + 1.2]], steel[bright ? 3 : 2]);
  buf.line(...a(0.23, -startWidth + 1.35), ...a(0.75, -endWidth + 1), steel[bright ? 4 : 3]);
  buf.line(...a(0.89, -endWidth + 1), ...a(0.87, endWidth - 0.4), steel[bright ? 1 : 0]);
}

function boot(buf, x, y, near) {
  const p = (points, color) => buf.poly(points.map(([a, b]) => [x + a, y + b]), color);
  p([[-5, -4], [2, -4], [4, -2], [8, -1], [10, 1], [9, 3], [-6, 3], [-6, 1]], ink);
  p([[-4, -3], [2, -3], [4, -1], [7, 0], [9, 2], [-5, 2]], steel[near ? 2 : 1]);
  p([[-4, -2], [0, -2], [3, 0], [7, 0], [8, 1], [1, 1], [-4, 0]], steel[near ? 3 : 2]);
  if (near) buf.line(x + 2, y, x + 7, y + 1, steel[4]);
}

function drawLeg(buf, hip, foot, near) {
  const knee = P.ik(...hip, ...foot, 12, 12, 1);
  shapedLimb(buf, hip, knee, 5.6, 4.2, near);
  shapedLimb(buf, knee, foot, 4.3, 3.3, near);
  buf.blob(knee[0], knee[1], 4.8, ink, 1, 0, 0.95);
  buf.blob(knee[0] - 0.3, knee[1] - 0.5, 3.65, steel[near ? 3 : 2], 1, 0, 0.95);
  buf.pset(knee[0] - 1, knee[1] - 2, steel[near ? 4 : 3]);
  boot(buf, ...foot, near);
}

function drawSword(buf, grip, angle) {
  const [x, y] = grip;
  const cos = Math.cos(angle);
  const sin = Math.sin(angle);
  const a = (u, v) => [x + u * cos - v * sin, y + u * sin + v * cos];
  const p = (list, color) => buf.poly(list.map(([u, v]) => a(u, v)), color);
  p([[6, -3], [27, -3], [34, 0], [27, 3], [6, 3]], ink);
  p([[7, -2], [27, -2], [32, 0], [27, 2], [7, 2]], steel[3]);
  p([[7, -1.9], [26, -1.9], [31, -0.2], [7, 0.2]], steel[5]);
  buf.line(...a(11, 1), ...a(27, 0), steel[2]);
  buf.line(...a(5, -6), ...a(5, 5.5), ink, 3);
  buf.line(...a(5, -5), ...a(5, 4.1), brass[2], 2);
  buf.pset(...a(5, -5), brass[3]);
  buf.line(...a(-5, 0), ...a(4, 0), [67, 43, 45], 3);
  buf.blob(...a(-5, 0), 1.65, brass[2]);
}

function drawShield(buf, x, y, tilt) {
  const p = (list, color) => buf.poly(list.map(([u, v]) => [x + u + v * tilt, y + v]), color);
  p([[-10, -10], [2, -13], [10, -9], [12, -2], [10, 7], [2, 13], [-7, 10], [-11, 4], [-12, -4]], ink);
  p([[-9, -9], [2, -12], [9, -8], [11, -2], [9, 7], [2, 12], [-6, 9], [-10, 3], [-11, -4]], steel[3]);
  p([[-8, -7], [2, -10], [8, -6], [9, -1], [7, 6], [2, 10], [-5, 7], [-8, 3], [-9, -4]], steel[1]);
  p([[-8, -7], [2, -10], [6, -7], [2, -6], [-4, -5], [-7, -1], [-9, -1]], steel[2]);
  p([[-8, -7], [2, -10], [6, -9], [1, -8], [-4, -6], [-8, -4]], steel[4]);
  p([[-7, 5], [-3, 7], [1, 8], [5, 6], [7, 4], [6, 8], [2, 10], [-5, 8]], steel[0]);
  p([[-6, 2], [-4, 1], [-3, 5], [-4, 7], [-6, 5]], steel[2]);
  p([[2, -5], [5, -1], [3, 4], [-1, 3], [-3, 0], [-1, -3]], steel[0]);
  p([[1, -4], [4, -1], [2, 3], [-1, 2], [-2, 0]], brass[2]);
  p([[0, -3], [1, -3], [1, -1], [-1, 0], [-1, -2]], brass[3]);
  for (const [u, v] of [[-7, -8], [4, -9], [8, 4], [1, 9], [-7, 5]]) {
    buf.pset(x + u + v * tilt, y + v, steel[4]);
  }
}

function pose(options = {}) {
  const { lean = 0, bob = 0, stride = 0, heel = 0, toe = 0, wind = 0, swing = -0.69, guard = false, hurt = false, blink = false, rest = false } = options;
  const img = new P.Buf(94, 76);
  const x = 43 + lean;
  const y = 49 + bob + (rest ? 8 : 0);
  const p = (list, color) => img.poly(list.map(([u, v]) => [x + u, y + v]), color);
  const l = (u, v, a, b, color, width = 1) => img.line(x + u, y + v, x + a, y + b, color, width);

  const tail = [[-9, 3], [-16, 7], [-23, 6], [-28, 2], [-30, -4 - wind / 2], [-27, -9 - wind / 2], [-23, -12 - wind / 2]];
  for (let i = 1; i < tail.length; i++) l(...tail[i - 1], ...tail[i], ink, 6);
  for (let i = 1; i < tail.length; i++) l(...tail[i - 1], ...tail[i], fur[1], 4);
  for (let i = 2; i < tail.length; i++) {
    const [ax, ay] = tail[i - 1];
    const [bx, by] = tail[i];
    l(ax, ay - 1, bx, by - 1, fur[2]);
  }

  drawLeg(img, [x - 5, y], [34 - stride, 72 - heel], false);
  p([[-8, -22], [-17, -18], [-19, -8], [-19 - wind, 6], [-25 - wind, 13], [-19 - wind, 14], [-14, 11], [-8, 13], [0, 8], [6, -13]], ink);
  p([[-9, -20], [-15, -16], [-17, -7], [-17 - wind, 6], [-22 - wind, 12], [-18, 12], [-14, 9], [-7, 11], [-2, 7], [3, -12]], cloth[1]);
  p([[-10, -19], [-14, -15], [-15, -6], [-16 - wind, 4], [-20 - wind, 11], [-16, 7], [-12, -2], [-9, -11], [-5, -17]], cloth[2]);
  p([[-13, -15], [-15, -11], [-15 - wind, 3], [-17 - wind, 8], [-13, 2], [-11, -9], [-9, -15]], cloth[3]);
  p([[-8, -12], [-7, -6], [-8, 2], [-13, 9], [-8, 9], [-5, 4], [-3, -5]], cloth[0]);

  drawLeg(img, [x + 5, y], [50 + stride, 72 - toe], true);

  const farHand = [x + 13, y - 10 - (guard ? 12 : hurt ? 7 : 0)];
  shapedLimb(img, [x + 9, y - 20], farHand, 4.5, 3.2, false);

  p([[-12, -22], [-4, -26], [8, -25], [14, -21], [15, -15], [11, -8], [10, -3], [7, 1], [8, 6], [2, 8], [-3, 6], [-9, 8], [-12, 4], [-10, -4], [-10, -9], [-15, -15]], ink);
  p([[-11, -21], [-4, -24], [7, -24], [12, -21], [13, -16], [10, -9], [9, -4], [6, -1], [-8, 1], [-9, -4], [-9, -10], [-13, -15]], steel[1]);
  p([[-10, -20], [-4, -23], [6, -23], [11, -20], [11, -15], [9, -12], [4, -9], [-3, -8], [-8, -10], [-11, -13]], steel[2]);
  p([[-8, -19], [-3, -22], [5, -21], [8, -19], [6, -16], [1, -14], [-5, -12], [-8, -14]], steel[3]);
  l(-4, -21, 3, -21, steel[4]);
  l(-8, -16, -3, -19, steel[4]);
  l(-1, -18, 4, -19, steel[4]);
  l(2, -15, 6, -15, steel[2]);
  l(-6, -11, 1, -10, steel[0]);
  l(1, -10, 8, -13, steel[0]);
  l(0, -9, 7, -12, steel[3]);
  p([[-9, 0], [7, -1], [7, 3], [4, 5], [-1, 4], [-8, 6], [-10, 3]], steel[1]);
  l(-9, 2, -3, 2, steel[3]);
  l(0, 2, 6, 1, steel[2]);
  for (const [u, v] of [[-7, -11], [8, -14], [-8, 3], [-3, 3], [4, 2]]) {
    img.pset(x + u, y + v, steel[4]);
  }
  for (let i = -7; i < 8; i += 2) {
    img.pset(x + i, y - 5 - (i > 1 ? 1 : 0), steel[2]);
    img.pset(x + i + 1, y - 4 - (i > 1 ? 1 : 0), mail);
  }
  l(-9, -1, 8, -2, brass[0], 3);
  l(-8, -2, 8, -3, brass[1]);
  img.rect(x + 2, y - 4, x + 6, y, brass[2]);
  img.rect(x + 3, y - 3, x + 5, y - 1, ink);

  drawShield(img, farHand[0] + 4, farHand[1], guard ? -0.04 : 0.10);
  const shoulder = [x - 10, y - 20];
  const reach = swing > -0.57 && swing < 0.41 && !rest ? 7 : 0;
  const hand = [x + 2 + reach + stride / 4, y - 9 + (hurt ? 5 : 0) + (rest ? 3 : 0)];
  const elbow = [x - 9 + reach / 3, y - 12];
  shapedLimb(img, shoulder, elbow, 6, 4.5, true);
  shapedLimb(img, elbow, hand, 4.4, 3.4, true);
  p([[-16, -18], [-15, -22], [-11, -25], [-6, -25], [-3, -22], [-4, -20], [-9, -17], [-14, -16]], ink);
  p([[-15, -18], [-14, -22], [-10, -24], [-6, -24], [-4, -22], [-7, -20], [-11, -18]], steel[3]);
  p([[-13, -22], [-10, -24], [-7, -23], [-9, -22], [-13, -20]], steel[4]);
  l(-13, -20, -12, -18, steel[2]);
  img.blob(elbow[0], elbow[1], 4.3, steel[1], 1, 0, 0.8);
  img.line(elbow[0] - 3, elbow[1] - 1, elbow[0] + 1, elbow[1] - 3, steel[3]);
  drawSword(img, hand, swing);
  img.blob(hand[0], hand[1], 2.8, steel[2], 1, 0, 0.9);
  img.line(hand[0] - 1, hand[1] - 2, hand[0] + 1, hand[1] - 1, steel[4]);

  p([[-14, -23], [-8, -29], [4, -27], [9, -24], [7, -21], [1, -21], [-4, -24], [-10, -21]], cloth[0]);
  p([[-12, -23], [-7, -27], [3, -26], [7, -24], [5, -22], [-3, -25], [-9, -22]], cloth[2]);
  l(-11, -24, -6, -26, cloth[3]);
  img.blob(x - 5, y - 22, 1.55, brass[2]);
  img.pset(x - 5, y - 23, brass[3]);
  drawHead(img, x - 9 - (hurt ? 3 : 0), y - 46 + (rest ? 3 : 0), { blink: blink || rest, hurt });
  return img;
}

function run() {
  return Array.from({ length: 8 }, (_, i) => {
    const angle = i * Math.PI / 4;
    return pose({
      lean: 2,
      bob: -Math.round(Math.abs(Math.cos(angle)) * 2),
      stride: Math.round(Math.sin(angle) * 8),
      heel: Math.round(Math.max(0, Math.cos(angle)) * 6),
      toe: Math.round(Math.max(0, -Math.cos(angle)) * 6),
      swing: -0.51 + Math.sin(angle) * 0.12,
      wind: 5 + Math.round(Math.cos(angle) * 2),
    });
  });
}

const stance = pose();
const cast = (options) => pose(options);
exportSheet(path.join(output, "heroes/mavi_knight"), [
  { name: "ready", poses: [stance, cast({ bob: 1 }), cast({ blink: true })], duration: [860, 330, 95] },
  { name: "run", poses: run(), duration: 74 },
  { name: "attack", poses: [cast({ lean: -3, swing: -1.84 }), cast({ lean: 4, stride: 4, swing: -0.25, wind: 3 }), cast({ lean: 3, stride: 2, swing: 0.29, wind: 4 }), stance], duration: [93, 77, 106, 95] },
  { name: "guard", poses: [cast({ lean: -2, guard: true, swing: 0.15 }), cast({ lean: -3, guard: true, bob: 2, swing: 0.31 }), stance], duration: [110, 150, 105] },
  { name: "hurt", poses: [cast({ lean: -4, bob: 2, hurt: true, swing: 0.65 }), cast({ lean: -2, bob: 1, hurt: true }), stance], duration: [105, 140, 90] },
  { name: "sit", poses: [stance, cast({ blink: true, bob: 1 })], duration: [1000, 110] },
  { name: "sleep", poses: [cast({ rest: true, swing: 0.58 }), cast({ rest: true, bob: 1, swing: 0.58 })], duration: 540 },
]);

const portrait = new P.Buf(38, 38);
portrait.poly([[2, 34], [6, 29], [12, 24], [23, 25], [35, 35], [35, 38], [2, 38]], cloth[1]);
portrait.poly([[5, 34], [13, 26], [24, 27], [29, 32], [21, 34], [13, 31]], cloth[2]);
drawHead(portrait, 4, 6);
portrait.blob(17, 33, 1.8, brass[2]);
P.save(portrait, path.join(output, "portraits/mavi_knight.png"));
