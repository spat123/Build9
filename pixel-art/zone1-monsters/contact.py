# Лист-обзор: все кадры каждого чудовища + «правда» рядом, ×5 на тёмном фоне (рабочий файл, не для игры).
import json
from PIL import Image, ImageDraw
S = 5
ids = ["cucumber", "laser_dot", "doorbell", "robo_vacuum"]
rows = []
for i in ids:
    sh = Image.open(f"{i}_sheet.png").convert("RGBA"); meta = json.load(open(f"{i}_sheet.json"))
    fr = [sh.crop((f["frame"]["x"], 0, f["frame"]["x"] + f["frame"]["w"], f["frame"]["h"])) for f in meta["frames"]]
    rows.append(fr + [Image.open(f"{i}_truth.png").convert("RGBA")])
W = max(sum(f.width * S + 12 for f in r) for r in rows) + 12
H = sum(max(f.height for f in r) * S + 12 for r in rows) + 12
out = Image.new("RGBA", (W, H), "#2b2f3a"); d = ImageDraw.Draw(out); y = 12
for r in rows:
    x = 12; h = max(f.height for f in r) * S
    for k, f in enumerate(r):
        big = f.resize((f.width * S, f.height * S), Image.NEAREST)
        bg = "#3b3326" if k == len(r) - 1 else "#353a48"
        d.rectangle((x, y, x + big.width - 1, y + big.height - 1), fill=bg)
        out.alpha_composite(big, (x, y)); x += big.width + 12
    y += h + 12
out.convert("RGB").save("contact.png"); print(out.size)
