"use strict";

// Use the current Magnific sources for the road and near plane. The night-grade pass
// prepares far and field straight from their raw sources and draws the wood at game resolution.
const path = require("node:path");
const { execFileSync } = require("node:child_process");

execFileSync(process.execPath, [
  path.join(__dirname, "../import_magnific.js"), "moonroad", "--only=road,near", "--auto-seam",
], { stdio: "inherit" });
execFileSync(process.execPath, [path.join(__dirname, "enhance_back.js")], { stdio: "inherit" });
