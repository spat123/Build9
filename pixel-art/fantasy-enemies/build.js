"use strict";

const path = require("node:path");
const P = require("../../.claude/skills/codixel/core/pixel.js");
const exportSheet = require("../export-sheet.js");
const output = path.join(__dirname, "../../assets/enemies");
const ink = [24, 19, 30];
const straw = [[92, 58, 44], [146, 95, 52], [190, 134, 67], [222, 171, 93]];
const oak = [[66, 43, 40], [105, 69, 49], [141, 98, 60]];
const moon = [[33, 34, 53], [47, 48, 69], [65, 66, 86], [87, 88, 106]];
const wine = [[47, 24, 44], [76, 34, 59], [112, 44, 68], [145, 65, 81]];
const ember = [253, 161, 64];
const red = [233, 100, 66];

function scarecrow({ wave = 0, draw = 0, shock = 0, rank = false, calm = false } = {}) {
  const buf = new P.Buf(104, 82);
  const colors = rank ? wine : moon;
  if (calm) {
    buf.line(51, 27, 51, 80, ink, 4);
    buf.line(52, 27, 52, 79, oak[1], 2);
    buf.line(23, 35, 79, 37, ink, 4);
    buf.line(25, 34, 77, 35, oak[1], 2);
    buf.poly([[29, 34], [43, 32], [61, 33], [73, 36], [78, 47], [65, 42], [64, 61], [53, 58], [39, 62], [38, 46], [23, 49]], colors[1]);
    buf.line(40, 36, 35, 53, colors[2], 2);
    buf.line(57, 37, 62, 55, colors[0], 2);
    buf.poly([[42, 30], [40, 26], [47, 18], [57, 19], [64, 28], [60, 31]], straw[1]);
    buf.line(39, 28, 66, 31, oak[0], 2);
    return buf;
  }

  const c = 54 + shock - draw;
  const y = 29 + wave;
  const p = (points, color) => buf.poly(points.map(([dx, dy]) => [c + dx, y + dy]), color);
  buf.poly([[48, 81], [47, 77], [50, y], [57, y + 7], [55, 77], [55, 81]], ink);
  buf.line(52, y + 9, 51, 79, oak[1], 3);
  buf.line(53, y + 11, 53, 75, oak[2]);
  buf.line(49, 70, 45, 65, straw[1], 2);
  buf.line(54, 73, 59, 66, straw[2], 2);
  buf.line(49, 76, 43, 72, straw[2], 1);

  const branch = (dir, reach, droop) => {
    const shoulder = [c + dir * 10, y + 3];
    const elbow = [c + dir * (22 + reach / 3), y + (dir < 0 ? 2 : -5)];
    const wrist = [c + dir * (36 + reach), y + droop];
    buf.line(...shoulder, ...elbow, ink, 6);
    buf.line(...elbow, ...wrist, ink, 7);
    buf.line(...shoulder, ...elbow, oak[1], 4);
    buf.line(...elbow, ...wrist, oak[2], 4);
    buf.line(elbow[0], elbow[1] - 1, wrist[0], wrist[1] - 1, straw[2], 1);
    for (let i = 0; i < 4; i++) {
      const base = [wrist[0] + dir * i * 2, wrist[1] + i];
      const joint = [base[0] + dir * (5 + i), base[1] + 3 + i];
      const end = [joint[0] - dir * (i > 0 ? 2 : 0), joint[1] + 5 + (3 - i) * 2 + Math.round(draw / 2)];
      buf.line(...wrist, ...base, oak[0], 3);
      buf.line(...base, ...joint, ink, 3);
      buf.line(...joint, ...end, ink, 2);
      buf.line(...base, ...joint, straw[1], 1);
      buf.line(...joint, ...end, oak[2], 1);
    }
  };
  branch(1, 0, -7 + wave);
  branch(-1, Math.round(draw / 2), 3 - Math.round(draw / 2));

  p([[-20, 0], [-11, -5], [9, -8], [22, -4], [30, 15], [42 - wave, 31], [32, 28], [34, 37], [23, 32], [24, 40], [12, 35], [8, 42], [4, 32], [-4, 31], [-12, 37], [-12, 31], [-26, 38], [-23, 29], [-32 + wave, 34], [-23, 20], [-27, 24]], ink);
  p([[-20, 2], [-10, -4], [9, -7], [21, -2], [29, 16], [39 - wave, 29], [30, 27], [32, 34], [22, 30], [22, 37], [11, 33], [8, 38], [5, 30], [-5, 30], [-11, 34], [-10, 28], [-24, 34], [-21, 26], [-29 + wave, 31], [-21, 18]], colors[1]);
  p([[-20, 1], [-11, -4], [-5, 5], [-15, 15], [-23, 32], [-19, 16], [-24, 24]], colors[2]);
  p([[10, -6], [20, -3], [28, 16], [36, 27], [20, 17], [14, 12], [6, 4]], colors[2]);
  p([[9, 4], [16, 11], [19, 21], [23, 31], [18, 27], [12, 17], [10, 30], [7, 19], [3, 20]], colors[0]);
  p([[-10, 11], [-4, 8], [8, 9], [9, 20], [14, 29], [10, 31], [8, 27], [1, 37], [0, 32], [-5, 35], [-4, 29], [-12, 36], [-8, 27], [-12, 28], [-8, 19]], straw[0]);
  for (let i = 0; i < 8; i++) {
    const tx = c - 10 + i * 3;
    buf.line(tx, y + 15, tx - 4 + i, y + 29 + (i * 3) % 7, straw[i % 3], 1);
  }
  buf.line(c - 7, y + 18, c + 8, y + 16, oak[0], 3);
  buf.line(c - 7, y + 17, c + 7, y + 15, straw[2], 1);

  // The hood rocks with the body, while the pole stays planted on the same ground pixel.
  p([[-18, -6], [-17, -16], [-10, -24], [-3, -28], [10, -27], [15, -24], [20, -18], [16, -15], [13, -18], [10, -12], [13, -5], [9, 0], [0, 3], [-12, 2], [-19, -3]], ink);
  p([[-16, -6], [-15, -17], [-9, -23], [-3, -26], [9, -25], [14, -23], [17, -19], [15, -18], [12, -20], [9, -12], [11, -6], [8, -2], [-5, -1], [-13, 0]], straw[1]);
  p([[-15, -13], [-13, -18], [-7, -22], [-2, -24], [9, -24], [13, -22], [5, -21], [-3, -19], [-12, -11]], straw[2]);
  p([[-16, -8], [-11, -12], [-4, -14], [6, -14], [10, -10], [8, -5], [0, -2], [-11, -2], [-15, -4]], ink);
  const glow = rank ? red : ember;
  p([[-12, -8], [-7, -8], [-3, -6], [-7, -5], [-11, -6]], glow);
  p([[1, -8], [6, -10], [8, -10], [6, -7], [3, -6]], glow);
  buf.line(c - 7, y - 1, c + 2, y + 8, straw[3], 1);
  buf.line(c - 7, y - 1, c - 12, y + 5, straw[2], 1);
  return buf;
}

function armor({ wave = 0, draw = 0, shock = 0, rank = false } = {}) {
  const buf = new P.Buf(98, 82);
  const x = 51 - draw + shock;
  const y = 17 + wave;
  const colors = rank ? [[50, 37, 43], [88, 66, 66], [126, 93, 85], [170, 137, 116]] : [[42, 43, 59], [64, 66, 82], [99, 102, 114], [152, 146, 146]];
  const p = (points, color) => buf.poly(points.map(([dx, dy]) => [x + dx, y + dy]), color);
  buf.line(53, 43, 52, 77, ink, 6);
  buf.line(52, 44, 52, 76, oak[1], 4);
  buf.poly([[49, 73], [55, 73], [66, 80], [40, 80]], oak[0]);
  buf.line(44, 78, 59, 78, oak[2], 1);
  p([[-24, 14], [-12, 7], [10, 6], [27, 16], [25, 37], [15, 47], [13, 55], [4, 51], [-3, 53], [-8, 49], [-16, 53], [-14, 42], [-24, 31]], ink);
  p([[-21, 15], [-12, 8], [10, 7], [24, 15], [22, 33], [11, 44], [10, 49], [3, 46], [-6, 49], [-11, 46], [-11, 39], [-19, 30]], colors[1]);
  p([[-16, 16], [-10, 11], [7, 10], [15, 14], [12, 25], [5, 31], [-5, 31], [-13, 26]], colors[2]);
  p([[-13, 17], [-10, 13], [8, 13], [12, 15], [3, 18], [-7, 20]], colors[3]);
  for (let i = 0; i < 3; i++) {
    buf.line(x - 10 + i, y + 32 + i * 5, x + 12 - i, y + 30 + i * 5, colors[i % 2], 2);
  }

  for (const dir of [-1, 1]) {
    const hand = [x + dir * (23 + (dir === -1 ? draw : 0)), y + 40 - (dir === -1 ? draw : 0)];
    const shoulder = [x + dir * 20, y + 17];
    const elbow = [x + dir * 27, y + 29 - Math.round(draw / 3)];
    buf.line(...shoulder, ...elbow, ink, 10);
    buf.line(...elbow, ...hand, ink, 9);
    buf.line(...shoulder, ...elbow, colors[1], 7);
    buf.line(...elbow, ...hand, colors[2], 6);
    buf.blob(shoulder[0], shoulder[1] - 2, 9, ink);
    buf.blob(shoulder[0], shoulder[1] - 3, 7, colors[2]);
    buf.line(shoulder[0] - 5, shoulder[1] - 4, shoulder[0] + 3, shoulder[1] - 7, colors[3]);
    buf.blob(hand[0], hand[1], 4.4, colors[0]);
    buf.line(hand[0] - 2, hand[1] - 2, hand[0] + 2, hand[1] - 1, colors[3], 1);
  }

  p([[-12, 7], [-14, -4], [-10, -12], [0, -15], [11, -12], [13, -4], [12, 10], [3, 14], [-7, 12]], ink);
  p([[-10, 7], [-12, -4], [-9, -10], [0, -13], [9, -11], [11, -3], [10, 9], [2, 12], [-6, 10]], colors[2]);
  p([[-11, -4], [-8, -10], [-1, -12], [3, -11], [2, -7], [-6, -6], [-8, -1]], colors[3]);
  p([[-12, 0], [-5, -2], [7, -4], [9, -3], [7, 1], [-9, 3]], ink);
  buf.line(x - 8, y + 1, x + 5, y - 2, rank ? red : ember, 2);
  for (let i = -7; i < 9; i += 4) buf.line(x + i, y + 5, x + i + 1, y + 8, colors[0]);
  return buf;
}

function bell({ wave = 0, draw = 0, shock = 0, rank = false, calm = false } = {}) {
  const buf = new P.Buf(104, 82);
  const x = 56 - draw + shock;
  const y = 30 + wave;
  const bronze = rank ? [[70, 40, 47], [116, 62, 54], [163, 96, 66], [210, 131, 80]] : [[65, 43, 45], [113, 74, 52], [163, 112, 66], [223, 168, 91]];
  const p = (points, color) => buf.poly(points.map(([dx, dy]) => [x + dx, y + dy]), color);

  if (calm) {
    buf.poly([[16, 2], [91, 2], [98, 5], [97, 12], [18, 13], [14, 9]], ink);
    buf.poly([[17, 4], [92, 4], [96, 6], [94, 9], [19, 11]], oak[1]);
    buf.line(19, 4, 92, 4, oak[2], 1);
    buf.line(20, 8, 39, 8, oak[0], 1);
    buf.line(73, 8, 91, 7, oak[0], 1);
  }
  for (const side of calm ? [] : [-1, 1]) {
    const chain = [[x + side * 15, y - 8], [x + side * 26, y + 4], [x + side * 34, y + 24], [52 + side * 39, 72], [52 + side * 45, 78]];
    for (let i = 1; i < chain.length; i++) {
      buf.line(...chain[i - 1], ...chain[i], ink, 7);
      buf.line(...chain[i - 1], ...chain[i], bronze[1], 4);
      const [ax, ay] = chain[i - 1];
      const [bx, by] = chain[i];
      for (let t = 0.25; t < 1; t += 0.27) {
        buf.ring(P.lerp(ax, bx, t), P.lerp(ay, by, t), 2.5, 1, bronze[2], 1, 0.8);
      }
    }
  }

  p([[-25, 25], [-24, 18], [-20, 12], [-18, 2], [-16, -12], [-11, -19], [-7, -20], [-6, -27], [4, -27], [9, -24], [9, -20], [14, -18], [18, -10], [21, 10], [28, 20], [28, 26], [20, 31], [-10, 31], [-22, 29]], ink);
  p([[-23, 24], [-22, 18], [-17, 12], [-16, 1], [-14, -11], [-9, -17], [9, -18], [14, -15], [17, -8], [19, 10], [26, 20], [26, 24], [17, 28], [-10, 29], [-20, 27]], bronze[1]);
  p([[-14, -10], [-8, -16], [6, -16], [11, -13], [9, -3], [8, 9], [6, 15], [-9, 18], [-19, 19], [-15, 8]], bronze[2]);
  p([[-14, -7], [-10, -12], [-4, -14], [-3, -12], [-8, -7], [-11, 4], [-13, 6]], bronze[3]);
  p([[-23, 23], [-15, 20], [4, 18], [25, 20], [25, 24], [15, 28], [-10, 29], [-20, 27]], bronze[3]);
  p([[-21, 25], [-9, 23], [9, 22], [24, 23], [17, 29], [10, 33], [-9, 34], [-20, 30]], ink);
  buf.line(x + 3, y + 23, x - 1 - Math.round(draw / 3), y + 35, bronze[1], 2);
  buf.blob(x - 1 - Math.round(draw / 3), y + 34, 4, bronze[2]);
  buf.pset(x - 2 - Math.round(draw / 3), y + 32, bronze[3]);
  p([[-6, -20], [-4, -25], [4, -25], [7, -23], [7, -20], [4, -20], [3, -22], [-2, -22], [-3, -19]], bronze[2]);
  if (calm) {
    p([[-18, 13], [-4, 11], [12, 10], [21, 12], [22, 14], [8, 13], [-6, 14], [-19, 16]], bronze[0]);
    p([[-17, 13], [-4, 11], [8, 10], [9, 11], [-7, 13], [-18, 15]], bronze[3]);
    return buf;
  }
  p([[-16, 1], [-9, 1], [-3, 5], [-6, 8], [-12, 6]], ink);
  p([[4, 4], [12, -1], [17, -2], [16, 3], [9, 7], [7, 7]], ink);
  buf.line(x - 13, y + 3, x - 7, y + 6, ember, 2);
  buf.line(x + 8, y + 5, x + 15, y + 1, rank ? red : ember, 2);
  return buf;
}

function bellRope() {
  const buf = new P.Buf(104, 82);
  const points = [[55, 63], [62, 65], [73, 67], [83, 70], [95, 72], [98, 77]];
  for (let i = 1; i < points.length; i++) {
    buf.line(...points[i - 1], ...points[i], ink, 4);
    buf.line(...points[i - 1], ...points[i], straw[2], 2);
    buf.pset(points[i][0], points[i][1] - 1, straw[3]);
  }
  buf.blob(55, 63, 2, straw[2]);
  buf.line(97, 78, 96, 81, ink, 2);
  buf.line(98, 76, 99, 80, straw[1], 2);
  return buf;
}

function dragon({ wave = 0, draw = 0, shock = 0, calm = false } = {}) {
  const scales = [[36, 34, 54], [55, 52, 76], [80, 77, 102], [116, 112, 132]];
  const belly = [[92, 62, 52], [138, 92, 62], [186, 134, 82], [220, 174, 104]];
  const wing = [[48, 24, 41], [82, 34, 54], [118, 48, 66]];
  if (calm) {
    const buf = new P.Buf(48, 46);
    buf.poly([[16, 44], [18, 32], [30, 32], [32, 44]], scales[1]);
    buf.line(18, 34, 30, 34, scales[2], 2);
    buf.line(24, 15, 24, 33, ink, 3);
    buf.line(24, 15, 24, 32, scales[2], 1);
    buf.line(11, 25, 37, 25, ink, 2);
    buf.pset(11, 24, belly[2]);
    buf.pset(37, 24, belly[2]);
    buf.poly([[8, 16], [13, 13], [21, 15], [29, 13], [35, 9], [38, 12], [32, 16], [26, 18], [16, 18]], ink);
    buf.poly([[10, 16], [14, 14], [22, 16], [30, 13], [36, 11], [31, 15], [19, 17]], scales[2]);
    buf.poly([[20, 14], [24, 5], [31, 8], [26, 14]], wing[1]);
    buf.poly([[13, 15], [9, 12], [12, 17]], belly[2]);
    return buf;
  }

  const buf = new P.Buf(116, 88);
  const x = 61 - draw + shock;
  const y = 47 + wave;
  const footY = 81;
  const p = (points, color) => buf.poly(points.map(([dx, dy]) => [x + dx, y + dy]), color);

  // Back wing (flares on attack/guard)
  const flare = draw > 2 ? 4 : draw < 0 ? -3 : 0;
  p([[-4, -14], [10, -34 - flare], [32 + flare, -38 - flare], [44 + flare, -22], [35, -14], [28, -20], [20, -10], [10, -16], [4, -4]], ink);
  p([[-2, -13], [11, -31 - flare], [30 + flare, -35 - flare], [40 + flare, -21], [32, -16], [26, -22], [18, -13], [9, -18], [4, -7]], wing[1]);
  p([[6, -24], [24, -31 - flare], [34 + flare, -22], [22, -20], [11, -18]], wing[2]);
  buf.line(x + 11, y - 31 - flare, x + 32 + flare, y - 20, ink, 1);

  // Coiled tail on the right
  const tail = [[x + 16, footY - 4], [x + 30, footY - 1], [x + 42, footY - 9], [x + 44, footY - 20], [x + 36, y + 4 + wave]];
  for (let i = 1; i < tail.length; i++) buf.line(...tail[i - 1], ...tail[i], ink, 8);
  for (let i = 1; i < tail.length; i++) buf.line(...tail[i - 1], ...tail[i], scales[1], 5);
  for (let i = 1; i < tail.length; i++) buf.line(tail[i - 1][0], tail[i - 1][1] - 1, tail[i][0], tail[i][1] - 1, scales[2], 2);
  p([[35, 3 + wave], [41, -3 + wave], [44, 5 + wave]], belly[2]);

  // Body & chest plates
  p([[-20, 8], [-12, -12], [8, -14], [24, -2], [26, 20], [20, 35], [-18, 35], [-24, 22]], ink);
  p([[-18, 8], [-10, -10], [7, -12], [22, -1], [23, 19], [17, 33], [-15, 33], [-21, 21]], scales[1]);
  p([[-14, -4], [-4, -9], [10, -6], [17, 8], [10, 18], [-8, 18]], scales[2]);
  p([[-18, 8], [-9, 4], [2, 6], [6, 20], [2, 32], [-13, 32], [-19, 21]], belly[1]);
  for (let i = 0; i < 4; i++) {
    buf.line(x - 15, y + 9 + i * 6, x + 2, y + 10 + i * 6, belly[2], 2);
    buf.line(x - 15, y + 11 + i * 6, x + 2, y + 12 + i * 6, belly[0], 1);
  }

  // Front wing folded forward slightly
  p([[10, -8], [26, -26 - Math.round(flare / 2)], [46, -18], [40, -4], [32, -8], [24, 4], [14, 4]], ink);
  p([[12, -8], [26, -23 - Math.round(flare / 2)], [42, -16], [37, -7], [30, -10], [22, 1], [14, 1]], wing[0]);
  p([[17, -11], [27, -20 - Math.round(flare / 2)], [38, -14], [28, -11]], wing[1]);

  // Claws planted firmly at footY (never clipped)
  for (const fx of [-18, 9]) {
    buf.poly([[x + fx - 7, footY - 2], [x + fx + 8, footY - 3], [x + fx + 10, footY + 4], [x + fx - 9, footY + 4]], ink);
    buf.poly([[x + fx - 6, footY - 1], [x + fx + 7, footY - 2], [x + fx + 8, footY + 2], [x + fx - 7, footY + 2]], scales[2]);
    for (let c = -4; c <= 6; c += 5) buf.line(x + fx + c, footY + 2, x + fx + c - 2, footY + 4, belly[3], 1);
  }

  // Neck & horned head facing left
  const hx = -14 - draw;
  const hy = -20 + Math.round(wave * 0.7);
  const jawOpen = draw > 2 ? 3 : 0;
  p([[hx - 3, hy + 18], [hx - 6, hy + 4], [hx + 6, hy - 8], [hx + 18, hy - 4], [hx + 16, hy + 18], [hx + 4, hy + 26]], ink);
  p([[hx - 1, hy + 17], [hx - 4, hy + 5], [hx + 6, hy - 6], [hx + 15, hy - 2], [hx + 14, hy + 17], [hx + 4, hy + 24]], scales[1]);
  p([[hx - 28, hy + 3], [hx - 23, hy - 7], [hx - 9, hy - 14], [hx + 6, hy - 14], [hx + 14, hy - 5], [hx + 11, hy + 9 + jawOpen], [hx - 4, hy + 13 + jawOpen], [hx - 19, hy + 12 + jawOpen], [hx - 27, hy + 9]], ink);
  p([[hx - 26, hy + 3], [hx - 21, hy - 6], [hx - 8, hy - 12], [hx + 5, hy - 12], [hx + 11, hy - 4], [hx + 9, hy + 7], [hx - 4, hy + 11], [hx - 17, hy + 10], [hx - 24, hy + 7]], scales[2]);
  p([[hx - 20, hy - 5], [hx - 7, hy - 10], [hx + 4, hy - 10], [hx + 7, hy - 4], [hx - 12, hy - 2]], scales[3]);
  // Horns & crest
  p([[hx + 2, hy - 12], [hx + 11, hy - 24], [hx + 14, hy - 22], [hx + 8, hy - 9]], ink);
  p([[hx + 4, hy - 12], [hx + 11, hy - 22], [hx + 7, hy - 10]], belly[2]);
  p([[hx - 6, hy - 13], [hx - 1, hy - 23], [hx + 2, hy - 21], [hx - 1, hy - 11]], belly[1]);
  // Jaw & glowing eye
  p([[hx - 25, hy + 7 + jawOpen], [hx - 11, hy + 7 + jawOpen], [hx - 5, hy + 12 + jawOpen], [hx - 19, hy + 12 + jawOpen]], belly[1]);
  buf.line(x + hx - 22, y + hy + 7, x + hx - 9, y + hy + 7 + jawOpen, ink, 2 + jawOpen);
  buf.pset(x + hx - 20, y + hy + 8 + jawOpen, belly[3]);
  buf.pset(x + hx - 15, y + hy + 8 + jawOpen, belly[3]);
  p([[hx - 14, hy - 2], [hx - 7, hy - 4], [hx - 5, hy - 1], [hx - 11, hy + 1]], ink);
  buf.line(x + hx - 12, y + hy - 2, x + hx - 7, y + hy - 2, ember, 2);
  buf.pset(x + hx - 10, y + hy - 2, [255, 232, 138]);
  if (draw > 2) {
    buf.blob(x + hx - 31, y + hy + 7, 5, red, 0.9);
    buf.blob(x + hx - 33, y + hy + 7, 3, ember, 1);
  }
  return buf;
}

function animation(id, drawFrame, rank, reach) {
  const pose = (options) => drawFrame({ ...options, rank });
  const rest = pose({});
  exportSheet(path.join(output, id), [
    { name: "idle", poses: [rest, pose({ wave: -1 }), rest, pose({ wave: 1 })], duration: [320, 180, 300, 200] },
    { name: "attack", poses: [pose({ draw: -2, wave: -2 }), pose({ draw: reach, wave: 1 }), pose({ draw: Math.round(reach / 2), wave: 1 }), rest], duration: [150, 80, 130, 90] },
    { name: "guard", poses: [pose({ wave: -3, draw: -2 }), pose({ wave: -2, draw: -1 }), rest], duration: [120, 220, 100] },
    { name: "hurt", poses: [pose({ shock: 4, wave: 2 }), pose({ shock: 2, wave: 1 }), rest], duration: [80, 100, 100] },
  ]);
}

animation("moonroad_scarecrow", scarecrow, false, 7);
animation("moonroad_warden", scarecrow, true, 8);
animation("fortress_armor", armor, false, 7);
animation("fortress_warden", armor, true, 8);
animation("belfry_bell", bell, false, 7);
animation("belfry_chime", bell, true, 10);
animation("belfry_dragon", dragon, false, 8);
P.save(bell({ calm: true }), path.join(output, "belfry_chime_truth.png"));
P.save(bellRope(), path.join(output, "belfry_chime_rope.png"));
P.save(scarecrow({ calm: true }), path.join(output, "moonroad_scarecrow_truth.png"));
P.save(dragon({ calm: true }), path.join(output, "belfry_dragon_truth.png"));
