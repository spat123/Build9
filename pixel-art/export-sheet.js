"use strict";

const fs = require("node:fs");
const P = require("../.claude/skills/codixel/core/pixel.js");

function exportSheet(destination, sequences) {
  const pictures = [];
  const frameTags = [];
  for (const { name, poses, duration } of sequences) {
    const from = pictures.length;
    for (let i = 0; i < poses.length; i++) {
      pictures.push({ buf: poses[i], duration: Array.isArray(duration) ? duration[i] : duration });
    }
    frameTags.push({ name, from, to: pictures.length - 1, direction: "forward" });
  }

  const columns = Math.min(8, pictures.length);
  const { w, h } = pictures[0].buf;
  const atlas = new P.Buf(columns * w, Math.ceil(pictures.length / columns) * h);
  const frames = pictures.map(({ buf, duration }, index) => {
    const x = index % columns * w;
    const y = Math.floor(index / columns) * h;
    atlas.sprite(buf, x, y);
    return { frame: { x, y, w, h }, duration };
  });
  P.save(atlas, destination + ".png");
  fs.writeFileSync(destination + ".json", JSON.stringify({ frames, meta: { frameTags } }, null, 2) + "\n");
}

module.exports = exportSheet;
