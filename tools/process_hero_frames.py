from collections import deque
from pathlib import Path

from PIL import Image

SRC = Path(r"C:\Users\Игорь\.cursor\projects\C-Users-Projects-build-09\assets")
DST = Path(r"C:\Users\Игорь\Projects\build-09\assets\heroes")
REFS = Path(r"C:\Users\Игорь\Projects\build-09\docs\art_refs")
DST.mkdir(parents=True, exist_ok=True)
REFS.mkdir(parents=True, exist_ok=True)

FILES = [
    "hero_idle_front.png",
    "hero_run_1.png",
    "hero_run_2.png",
    "hero_run_3.png",
    "hero_run_4.png",
    "hero_combat.png",
]
CANVAS = (768, 1024)
FOOT_PAD = 18


def is_bg(c, seed):
    r, g, b, _a = c
    sr, sg, sb, _ = seed
    if abs(r - sr) + abs(g - sg) + abs(b - sb) > 36:
        return False
    luma = 0.299 * r + 0.587 * g + 0.114 * b
    return luma > 150


def key_and_fit(src: Path, dst: Path) -> None:
    im = Image.open(src).convert("RGBA")
    w, h = im.size
    px = im.load()
    seed = px[2, 2]
    visited = [[False] * w for _ in range(h)]
    q = deque()
    for x, y in ((0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1), (w // 2, 0), (w // 2, h - 1)):
        q.append((x, y))
        visited[y][x] = True
    while q:
        x, y = q.popleft()
        if not is_bg(px[x, y], seed):
            continue
        px[x, y] = (0, 0, 0, 0)
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            nx, ny = x + dx, y + dy
            if 0 <= nx < w and 0 <= ny < h and not visited[ny][nx]:
                visited[ny][nx] = True
                if is_bg(px[nx, ny], seed):
                    q.append((nx, ny))
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            if r > 200 and g > 200 and b > 200:
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < w and 0 <= ny < h and px[nx, ny][3] == 0:
                        px[x, y] = (r, g, b, 0)
                        break
    bbox = im.getbbox()
    if bbox is None:
        im.save(dst)
        return
    crop = im.crop(bbox)
    cw, ch = crop.size
    scale = min((CANVAS[0] - 24) / cw, (CANVAS[1] - FOOT_PAD - 8) / ch)
    nw, nh = max(1, int(cw * scale)), max(1, int(ch * scale))
    resized = crop.resize((nw, nh), Image.Resampling.NEAREST)
    canvas = Image.new("RGBA", CANVAS, (0, 0, 0, 0))
    canvas.paste(resized, ((CANVAS[0] - nw) // 2, CANVAS[1] - nh - FOOT_PAD), resized)
    canvas.save(dst, "PNG")
    print(dst.name, canvas.size, canvas.getbbox())


def main() -> None:
    for name in FILES:
        key_and_fit(SRC / name, DST / name)
        if name == "hero_idle_front.png":
            key_and_fit(SRC / name, REFS / name)
        if name == "hero_run_1.png":
            key_and_fit(SRC / name, DST / "hero_runner.png")
    print("ok")


if __name__ == "__main__":
    main()
