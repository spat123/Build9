// Проба codixel: фон кодом его генераторами — небо, облака, дальний лес в дымке, деревья, трава — 320×180,
// и кот из anim.js поверх. Цвета — тёплый день; один свет сверху слева.
const P = require("/Volumes/Work/pixel-game/.claude/skills/codixel/core/pixel.js");
const W = 320, H = 180, GROUND = 150;
const b = new P.Buf(W, H);

const SKY = [[214, 232, 238], [186, 218, 236], [150, 196, 226], [120, 170, 214]];   // у горизонта светлее, вверху синее
P.sky(b, { cols: SKY, y0: 0, y1: GROUND });
P.clouds(b, { base: 58, h: 26, cols: [[176, 190, 214], [214, 222, 236], [244, 246, 250]], seed: 7, amount: 1.1, t: 0, T: 1 });   // без t и T облака дают NaN — время нужно и для неподвижных

const LEAF = [[38, 70, 52], [52, 98, 58], [78, 128, 62], [118, 160, 70], [164, 188, 92]];
const BARK = [[58, 42, 38], [86, 62, 48], [118, 88, 64]];
const HAZE = [178, 204, 222];
// дальний ряд ёлок в дымке
for (let i = 0; i < 16; i++) P.conifer(b, { x: 6 + i * 21 + (i % 3) * 4, base: GROUND - 18, h: 30 + (i * 7) % 12, rx: 11, width: 2, cols: LEAF, bark: BARK, haze: 0.55, hazeCol: HAZE, seed: 10 + i });
// земля
for (let y = GROUND - 20; y < H; y++) for (let x = 0; x < W; x++) {
  const top = GROUND - 18 + Math.round(2 * Math.sin(x * 0.04));
  if (y < top) continue;
  const v = P.clamp(0.75 - (y - top) / 50 + (P.fbm(x * 0.05, y * 0.08, 2, 3) - 0.5) * 0.3);
  const G = [[62, 96, 50], [84, 128, 58], [110, 152, 66]];
  b.pset(x, y, P.col(G[P.ditherIndex(v, G.length, x, y, 0.2)]));
}
// два дерева среднего плана
P.branchTree(b, { x: 60, base: GROUND - 4, trunk: 26, width: 4, depth: 4, spread: 0.55, up: 0.15, cols: LEAF, bark: BARK, seed: 3 });
P.branchTree(b, { x: 262, base: GROUND - 2, trunk: 30, width: 4.5, depth: 4, spread: 0.6, up: 0.12, cols: LEAF, bark: BARK, seed: 9 });
// трава у переднего края
P.grass(b, { x0: 0, x1: W, count: 900, ground: (x) => GROUND + 6 + Math.round(2 * Math.sin(x * 0.04)), hmin: 2, hmax: 6, cols: [[52, 90, 48], [84, 134, 60], [132, 176, 78]], seed: 5 });

// кот-образец из пробы анимации, на землю
const sheet = P.load("../../pixel-art/cat-ref/cat_idle_sheet.png"), cat = P.crop(sheet, 0, 0, 52, 56);
b.sprite(cat, 140, GROUND + 6 - 54);

P.save(b, "scene_1x.png");
P.save(b.scaled(4), "scene_4x.png");
console.log("сцена", W, "x", H);
