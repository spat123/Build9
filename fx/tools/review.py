#!/usr/bin/env python3
"""Проверка эффектов глазами: каждый кадр эффекта в сцене боя — фон гостиной, Мави и чудовище, всё ×N
ближайшим соседом, эффект поставлен по своему якорю (anchor из fx/tools/effects.json).

    python3 fx/tools/review.py                 обзор всех: fx/tools/_overview.png (рабочий файл; в fx/ Godot его импортировал)
    python3 fx/tools/review.py claw --scale 4  лист кадров одного эффекта в $TMPDIR/fx_review/claw.png
"""
import json, os, sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
FX = ROOT / "fx"
TMP = Path(os.environ.get("TMPDIR", "/Volumes/Work/lab/_времянка/tmp")) / "fx_review"
FONT = ImageFont.truetype(str(ROOT / "assets/fonts/PressStart2P-Regular.ttf"), 16)

BG = Image.open(ROOT / "bg/livingroom/livingroom.png").convert("RGBA")
FLOOR = 164                       # линия пола сцены (низ кадров Мави и чудовищ)
HERO_X, MON_X = 92, 158           # левый край кадра Мави и чудовища


def sheet(path):
    img = Image.open(path).convert("RGBA")
    meta = json.loads(Path(path).with_suffix(".json").read_text())
    frames = [img.crop((f["frame"]["x"], f["frame"]["y"], f["frame"]["x"] + f["frame"]["w"], f["frame"]["y"] + f["frame"]["h"]))
              for f in meta["frames"]]
    tags = {t["name"]: (t["from"], t["to"]) for t in meta["meta"].get("frameTags", [])}
    return frames, [f["duration"] for f in meta["frames"]], tags, meta["meta"]


MAVI, _, MAVI_TAGS, _ = sheet(ROOT / "pixel-art/mavi/mavi_sheet.png")
MON = {k: sheet(ROOT / f"pixel-art/zone1-monsters/{k}_sheet.png")[0][0]
       for k in ["cucumber", "laser_dot", "doorbell", "robo_vacuum"]}

# сцена каждого эффекта: поза Мави, чудовище, на кого ставится эффект
SCENES = {
    "claw":     dict(pose=("attack", 2), mon="cucumber", on="mon"),
    "hurt":     dict(pose=("hurt", 0), mon="cucumber", on="hero"),
    "laser":    dict(pose=("hurt", 0), mon="laser_dot", on="hero"),
    "doorbell": dict(pose=("ready", 0), mon="doorbell", on="mon"),
    "cucumber": dict(pose=("hurt", 0), mon="cucumber", on="mon"),
    "robovac":  dict(pose=("hurt", 1), mon="robo_vacuum", on="mon"),
    "purr":     dict(pose=("ready", 0), mon=None, on="hero"),
    "win":      dict(pose=("ready", 0), mon="laser_dot", on="mon"),
    "sleep":    dict(pose=("sleep", 0), mon=None, on="hero"),
}


def scene(name, k):
    """Фон + Мави + чудовище (кадр k нужен только позам, которые меняются: сон дышит)."""
    sc = SCENES[name]
    img = BG.copy()
    tag, off = sc["pose"]
    a, b = MAVI_TAGS[tag]
    hero = MAVI[a + (off + (k // 6 if tag == "sleep" else 0)) % (b - a + 1)]
    img.alpha_composite(hero, (HERO_X, FLOOR - hero.height))
    mon = MON.get(sc["mon"]) if sc["mon"] else None
    if mon is not None:
        img.alpha_composite(mon, (MON_X, FLOOR - mon.height))
    return img, hero, mon


def place(name, meta, hero, mon):
    """Левый верх кадра эффекта в сцене по его якорю."""
    W, H = meta["pixelfx"]["frameSize"]
    px, py = meta["pixelfx"]["pivot"]
    anchor = meta["pixelfx"]["anchor"]
    if anchor == "hero_bottom":                       # низ по центру на низ кадра Мави
        return HERO_X + (hero.width - W) // 2, FLOOR - H
    box_x, box = (MON_X, mon) if SCENES[name]["on"] == "mon" else (HERO_X, hero)
    bb = box.getbbox()
    if anchor == "target_center":                     # центр видимой части цели
        cx, cy = box_x + (bb[0] + bb[2]) // 2, FLOOR - box.height + (bb[1] + bb[3]) // 2
        return cx - px, cy - py
    if anchor == "floor":                             # на полу под серединой цели / у её левого края (пылесос)
        x = box_x + (bb[0] + 6 if name == "robovac" else (bb[0] + bb[2]) // 2)
        return x - px, FLOOR - 1 - py
    if anchor == "bell_mouth":                        # левый край колокола на середине высоты
        return box_x + bb[0] - px, FLOOR - box.height + (bb[1] + bb[3]) // 2 - py
    raise ValueError(anchor)


def frames_in_scene(name, crop=None):
    fr, durs, _, meta = sheet(FX / f"{name}.png")
    out = []
    for k, f in enumerate(fr):
        img, hero, mon = scene(name, k)
        x, y = place(name, meta, hero, mon)
        img.alpha_composite(f, (x, y))
        out.append((img, (x, y, f.width, f.height), durs[k]))
    return out, meta


def contact(name, scale=4, cols=6, only=None, box=None):
    shots, meta = frames_in_scene(name)
    x0, y0, W, H = box or (72, 92, 168, 80)          # кусок сцены: Мави, чудовище и воздух над ними
    if only:
        shots = [shots[k] for k in only if k < len(shots)]
    n = len(shots)
    rows = (n + cols - 1) // cols
    pad, lab = 8, 26
    sheet_img = Image.new("RGB", (cols * (W * scale + pad) + pad, rows * (H * scale + pad + lab) + pad + 30), "#1b1a22")
    d = ImageDraw.Draw(sheet_img)
    W0, H0 = meta["pixelfx"]["frameSize"]
    d.text((pad, 8), f"{name}  {W0}x{H0}  {n} fr  {sum(s[2] for s in shots)} ms  x{scale}", font=FONT, fill="#f3ede6")
    for k, (img, box, dur) in enumerate(shots):
        part = img.crop((x0, y0, x0 + W, y0 + H)).resize((W * scale, H * scale), Image.NEAREST)
        X = pad + (k % cols) * (W * scale + pad)
        Y = 30 + pad + (k // cols) * (H * scale + pad + lab)
        d.text((X, Y), f"{k}  {dur}ms", font=FONT, fill="#a5aec0")
        sheet_img.paste(part, (X, Y + lab))
        bx, by, bw, bh = box
        d.rectangle((X + (bx - x0) * scale, Y + lab + (by - y0) * scale,
                     X + (bx - x0 + bw) * scale - 1, Y + lab + (by - y0 + bh) * scale - 1), outline="#5fd3e0")
    TMP.mkdir(parents=True, exist_ok=True)
    p = TMP / f"{name}{'_part' if only or box else ''}.png"
    sheet_img.save(p)
    print(p, sheet_img.size)


def overview(names, scale=3, max_frames=12):
    """Обзор: строка на эффект — кадры (до 12, равномерно) на своём куске сцены ×3, рамка кадра эффекта."""
    rows = []
    for name in names:
        shots, meta = frames_in_scene(name)
        n = len(shots)
        pick = list(range(n)) if n <= max_frames else sorted({round(i * (n - 1) / (max_frames - 1)) for i in range(max_frames)})
        W0, H0 = meta["pixelfx"]["frameSize"]
        tiles = []
        for k in pick:
            img, (bx, by, bw, bh), dur = shots[k]
            m = 6
            tile = img.crop((bx - m, by - m, bx + bw + m, by + bh + m)).resize(((bw + 2 * m) * scale, (bh + 2 * m) * scale), Image.NEAREST)
            dd = ImageDraw.Draw(tile)
            dd.rectangle((m * scale - 1, m * scale - 1, (m + bw) * scale, (m + bh) * scale), outline="#5fd3e0")
            tiles.append((k, tile))
        total = sum(s[2] for s in shots)
        label = f"{name}  {W0}x{H0}  {n} кадр.  {total} мс  {'цикл' if meta['pixelfx']['loop'] else 'разово'}  якорь {meta['pixelfx']['anchor']}"
        rows.append((label, tiles))
    pad, lab = 10, 30
    Wt = max(sum(t.width + pad for _, t in tiles) for _, tiles in rows) + pad
    Ht = sum(max(t.height for _, t in tiles) + lab + pad + 18 for _, tiles in rows) + pad
    out = Image.new("RGB", (Wt, Ht), "#1b1a22")
    d = ImageDraw.Draw(out)
    y = pad
    for label, tiles in rows:
        d.text((pad, y + 6), label, font=FONT, fill="#f3ede6")
        x = pad
        for k, t in tiles:
            d.text((x, y + lab), str(k), font=FONT, fill="#7c869c")
            out.paste(t, (x, y + lab + 18))
            x += t.width + pad
        y += max(t.height for _, t in tiles) + lab + pad + 18
    out.save(FX / "tools" / "_overview.png")
    print(FX / "tools" / "_overview.png", out.size)


if __name__ == "__main__":
    args = sys.argv[1:]
    scale = 4
    only = box = None
    cols = 6
    if "--cols" in args:
        i = args.index("--cols"); cols = int(args[i + 1]); del args[i:i + 2]
    if "--scale" in args:
        i = args.index("--scale"); scale = int(args[i + 1]); del args[i:i + 2]
    if "--frames" in args:
        i = args.index("--frames"); only = [int(v) for v in args[i + 1].split(",")]; del args[i:i + 2]
    if "--box" in args:
        i = args.index("--box"); box = tuple(int(v) for v in args[i + 1].split(",")); del args[i:i + 2]
    allnames = [e["name"] for e in json.loads((FX / "tools/effects.json").read_text())["effects"]]
    if args:
        for a in args:
            contact(a, scale, cols=cols, only=only, box=box)
    else:
        overview([n for n in allnames if (FX / f"{n}.png").exists()])
