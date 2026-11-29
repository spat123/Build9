// Статический сервер для demo/ и игры: ES-модули, картинки и звуки не грузятся через file://.
//   node /Volumes/Work/pixel-game/tools/serve.mjs [порт]   → http://localhost:8793/demo/
import http from "node:http";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
const PORT = Number(process.env.PORT || process.argv[2] || 8793);   // PORT от панели браузера важнее
const TYPES = { ".html": "text/html; charset=utf-8", ".js": "text/javascript; charset=utf-8", ".mjs": "text/javascript; charset=utf-8",
  ".json": "application/json; charset=utf-8", ".png": "image/png", ".gif": "image/gif", ".wav": "audio/wav", ".mp3": "audio/mpeg",
  ".ogg": "audio/ogg", ".webm": "audio/webm", ".css": "text/css; charset=utf-8", ".glb": "model/gltf-binary" };

http.createServer((req, res) => {
  let u = decodeURIComponent(req.url.split("?")[0]);
  if (u === "/") { res.writeHead(302, { Location: "/demo/" }); return res.end(); }
  if (u.endsWith("/")) u += "index.html";
  const file = path.join(ROOT, u);
  if (!file.startsWith(ROOT + path.sep) || !fs.existsSync(file) || fs.statSync(file).isDirectory()) { res.writeHead(404); return res.end("нет " + u); }
  res.writeHead(200, { "Content-Type": TYPES[path.extname(file)] || "application/octet-stream", "Cache-Control": "no-store" });
  fs.createReadStream(file).pipe(res);
}).listen(PORT, () => console.log(`pixel-game: http://localhost:${PORT}/demo/`));
