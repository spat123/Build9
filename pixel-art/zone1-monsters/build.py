# Чудовища гостиной (зона 1, «Солнечные Земли») — по два вида у каждого:
#   <id>_sheet.png + .json — чудовище глазами Мави (тег idle), смотрит влево, на героя;
#   <id>_truth.png        — что это на самом деле, для кадра «взгляд хозяина» (в масштабе Мави 48×32).
# id: cucumber (Зелёный Гад — огурец), laser_dot (Блуждающий Огонёк — лазерная указка),
#     doorbell (Колокол-Банши — дверной звонок), robo_vacuum (Железный Жук — робот-пылесос, элита).
# Рисует скилл pixel-art-studio. Править этот файл, не PNG: `python3 build.py`. Готовое — в assets/enemies/.
import math
import sys
from pathlib import Path
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[1] / ".claude/skills/pixel-art-studio/scripts"))
sys.path.insert(0, str(HERE.parent))
from pixelstudio import Sprite
from palette import OUT, GREY, WHITE, PALE, COPPER, RED, PINK, GREEN, BRASS, METAL, LED

GAME = HERE.parents[1] / "assets/enemies"


def stamp_path(s, pts, radii, c, d=0, only=None):
    """Тело-«колбаса»: круги вдоль ломаной, радиус меняется плавно."""
    for (x0, y0, r0), (x1, y1, r1) in zip(zip(*zip(*pts), radii), list(zip(*zip(*pts), radii))[1:]):
        n = max(abs(x1 - x0), abs(y1 - y0), 1)
        for i in range(n + 1):
            t = i / n
            x, y, r = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, r0 + (r1 - r0) * t
            s.circle(round(x) + d, round(y) + d, max(1, round(r)), c, fill=True, only=only)


def finish(s, frames_ms, name, truth=None):
    for i, ms in enumerate(frames_ms):
        s.set_duration(ms, frames=[i + 1])
    s.tag("idle", 1, len(frames_ms))
    s.preview(str(HERE / f"{name}_preview.png"), scale=6)
    s.stats(print_=False)
    s.save_spritesheet(str(HERE / f"{name}_sheet.png"), layout="horizontal")
    s.save_spritesheet(str(GAME / f"{name}_sheet.png"), layout="horizontal")
    s.save_gif(str(HERE / f"{name}.gif"), scale=5, tag="idle", bg="#2b2f3a")
    if truth is not None:
        truth.save_png(str(HERE / f"{name}_truth.png"))
        truth.save_png(str(HERE / f"{name}_truth_6x.png"), scale=6)
        truth.save_png(str(GAME / f"{name}_truth.png"))


def frames(s, n, draw):
    for i in range(n):
        if i:
            s.add_frame(copy=False)
        s.clear()
        draw(i)
        s.outline(OUT, where="outside")


# ---------------------------------------------------------------- Зелёный Гад (огурец)

def cucumber():
    s = Sprite(48, 44)
    G = GREEN
    spine = [(41, 39), (31, 40), (21, 39), (15, 35), (15, 29), (20, 24), (25, 19), (25, 13), (20, 9)]
    radii = [2, 4, 5, 5, 5, 5, 5, 4, 4]

    def draw(i):
        bob = (0, -1, -1, 0)[i]
        sp = [(x, y + (bob if k >= 4 else 0)) for k, (x, y) in enumerate(spine)]
        hx, hy = 14, 9 + bob
        stamp_path(s, sp, radii, G[0])
        stamp_path(s, sp, radii, G[2], -1, only=G[0])
        stamp_path(s, sp, [max(1, r - 3) for r in radii], G[3], -2, only=G[2])   # полоса огурца к свету
        for k in range(1, len(sp) - 1):                                         # пупырышки огурца
            x, y = sp[k]
            s.px(x - 2, y - 2, G[4], only=G[3]); s.px(x + 1, y + 1, G[1], only=G[2])
        # голова: смотрит влево
        s.ellipse(hx - 7, hy - 5, hx + 7, hy + 5, G[0])
        s.ellipse(hx - 8, hy - 6, hx + 6, hy + 4, G[2], only=G[0])
        s.ellipse(hx - 6, hy - 6, hx + 2, hy - 3, G[3], only=G[2])
        s.px(hx - 9, hy - 1, COPPER[2]); s.px(hx - 9, hy, COPPER[1])           # засохший цветок на носу — намёк
        # глаз: жёлтый, зрачок-щель
        s.rect(hx - 3, hy - 3, hx - 1, hy - 1, COPPER[2]); s.line(hx - 2, hy - 3, hx - 2, hy - 1, OUT)
        s.line(hx - 4, hy - 4, hx, hy - 4, OUT)                                 # злая бровь
        # пасть с клыками
        s.line(hx - 8, hy + 2, hx + 1, hy + 2, OUT)
        s.rect(hx - 7, hy + 3, hx - 1, hy + 4, RED[0])
        s.px(hx - 6, hy + 3, WHITE); s.px(hx - 3, hy + 3, WHITE)
        if i == 2:                                                              # язык
            s.line(hx - 11, hy + 3, hx - 8, hy + 3, RED[2]); s.px(hx - 12, hy + 2, RED[2]); s.px(hx - 12, hy + 4, RED[2])
        s.rect(42, 38, 43, 39, G[1])                                            # хвост-плодоножка

    frames(s, 4, draw)

    t = Sprite(48, 32)                                                          # правда: огурец на полу
    t.ellipse(14, 24, 35, 30, G[1]); t.ellipse(14, 24, 34, 29, G[2], only=G[1])
    t.line(17, 25, 31, 25, G[3], only=G[2])
    for x in (18, 23, 28, 32):
        t.px(x, 27, G[4], only=G[2])
    t.px(13, 27, COPPER[1]); t.px(36, 27, G[0])
    t.outline(OUT, where="outside")
    finish(s, [380, 260, 300, 380], "cucumber", t)


# ---------------------------------------------------------------- Блуждающий Огонёк (лазерная указка)

def laser():
    s = Sprite(36, 44)

    def draw(i):
        cy = 20 + (0, -1, -2, -1)[i]
        cx = 18
        flick = [(-3, 9), (0, 12), (3, 8)] if i % 2 == 0 else [(-3, 8), (0, 11), (4, 9)]
        for dx, h in flick:                                                     # языки пламени вверх
            s.polygon([(cx + dx - 3, cy - 2), (cx + dx + (1 if i % 2 else -1), cy - h - 3), (cx + dx + 3, cy - 2)], RED[1])
        for k in range(5):                                                      # хвост-шлейф вниз вправо
            r = 4 - k * 0.8
            s.circle(cx + 2 + k * 2, cy + 6 + k * 3, max(1, round(r)), RED[1], fill=True)
        s.circle(cx, cy, 8, RED[1], fill=True)
        s.circle(cx - 1, cy - 1, 6, RED[2], fill=True)
        s.circle(cx - 2, cy - 2, 3, RED[3], fill=True)
        s.circle(cx - 2, cy - 2, 1, WHITE, fill=True)
        s.rect(cx - 5, cy - 1, cx - 4, cy + 2, OUT); s.rect(cx + 1, cy - 1, cx + 2, cy + 2, OUT)  # глаза
        for k, (sx, sy) in enumerate([(4, 10), (30, 8), (28, 34), (6, 30)]):     # искры мигают
            if (k + i) % 2 == 0:
                s.px(sx, sy + (i % 2), RED[3])

    frames(s, 4, draw)
    for i in range(4):                                                          # искры — без контура (это свет)
        s.use(frame=i + 1)
        for (sx, sy) in [(4, 10), (30, 8), (28, 34), (6, 30)]:
            for yy in (sy, sy + 1):
                if s.get(sx, yy) is not None and s.get(sx, yy)[:3] == (0xff, 0x9a, 0x8a):
                    for nx, ny in ((sx - 1, yy), (sx + 1, yy), (sx, yy - 1), (sx, yy + 1)):
                        if s.get(nx, ny) is not None and s.get(nx, ny)[:3] == (0x1a, 0x13, 0x20):
                            s.px(nx, ny, None)

    t = Sprite(48, 32)                                                          # правда: красная точка на полу
    t.rect(22, 28, 24, 29, RED[2]); t.px(23, 28, RED[3])
    finish(s, [110, 110, 110, 110], "laser_dot", t)


# ---------------------------------------------------------------- Колокол-Банши (дверной звонок)

def doorbell():
    s = Sprite(44, 52)
    B = BRASS

    def draw(i):
        sq = (0, 1, 0, 1)[i]                                                    # крик: колокол чуть сжимается
        # призрачные хвосты под колоколом
        for k, x in enumerate((12, 18, 24, 30)):
            wob = 1 if (k + i) % 2 else -1
            s.polygon([(x - 3, 34), (x + 3, 34), (x + wob + 1, 46 + (k % 2) * 3), (x + wob - 1, 46 + (k % 2) * 3)], PALE[0])
            s.line(x - 1, 35, x + wob, 44 + (k % 2) * 3, PALE[1], only=PALE[0])
        # колокол
        s.polygon([(21, 5), (14, 9 + sq), (11, 20), (8, 30), (5, 34), (37, 34), (34, 30), (31, 20), (28, 9 + sq)], B[0])
        s.polygon([(20, 5), (13, 9 + sq), (10, 20), (7, 30), (4, 33), (35, 33), (32, 29), (29, 20), (27, 9 + sq)], B[1], only=B[0])
        s.polygon([(19, 7), (14, 11), (12, 20), (11, 27), (15, 27), (16, 18), (19, 11)], B[2], only=B[1])
        s.line(14, 13, 13, 22, B[3], only=B[2])
        s.rect(4, 32, 37, 34, B[0]); s.rect(4, 32, 36, 33, B[2], only=B[0])     # обод
        s.rect(19, 1, 23, 4, B[1]); s.rect(19, 1, 21, 2, B[3], only=B[1])        # ушко
        # лицо банши: пустые глаза и кричащий рот
        s.ellipse(13, 15, 17, 20, OUT); s.ellipse(25, 15, 29, 20, OUT)
        s.px(14, 16, PALE[1]); s.px(26, 16, PALE[1])
        s.ellipse(17, 22 - sq, 25, 31, OUT); s.ellipse(19, 25, 23, 31, RED[0], only=OUT)
        # звуковые волны слева — бьют в героя
        for k in range(2):
            r = 6 + k * 5 + i % 2 * 2
            for a in range(-50, 51, 8):
                x = round(6 - r * math.cos(math.radians(a))) + 2
                y = round(22 + r * math.sin(math.radians(a)))
                if 0 <= x < 44:
                    s.px(x, y, PALE[1])

    frames(s, 4, draw)

    t = Sprite(48, 32)                                                          # правда: кнопка звонка на стене
    t.rect(20, 6, 29, 19, PALE[1]); t.rect(21, 7, 29, 19, GREY[3], only=PALE[1])
    t.rect(21, 7, 27, 17, PALE[1], only=GREY[3])
    t.circle(24, 12, 2, GREY[1], fill=True); t.px(23, 11, WHITE)
    t.outline(OUT, where="outside")
    finish(s, [220, 160, 220, 160], "doorbell", t)


# ---------------------------------------------------------------- Железный Жук (робот-пылесос), элита

def robovac():
    s = Sprite(60, 40)
    M = METAL

    def draw(i):
        # лапки (тонкие, тёмные, 2 px)
        for k, x in enumerate((18, 30, 42)):
            lift = 1 if (k + i) % 2 else 0
            s.line(x, 30, x - 3, 36 - lift, M[2]); s.line(x + 1, 30, x - 2, 36 - lift, M[2])
            s.rect(x - 5, 36 - lift, x - 2, 37 - lift, M[2])
        # панцирь-купол: тёмный металл, свет сверху слева, светлая кромка
        s.ellipse(10, 6, 56, 34, M[1])
        s.ellipse(9, 5, 54, 32, GREY[0], only=M[1])
        s.ellipse(12, 6, 38, 17, GREY[1], only=GREY[0])
        s.ellipse(14, 7, 28, 11, GREY[2], only=GREY[1])
        s.line(16, 8, 24, 7, GREY[3], only=GREY[2])
        s.line(33, 6, 33, 31, M[0], only="opaque")                              # шов надкрылий
        s.line(34, 7, 34, 25, GREY[1], only=GREY[0])
        s.rect(10, 26, 56, 31, M[1]); s.line(10, 26, 55, 26, GREY[2], only=M[1])  # бампер
        s.rect(20, 28, 48, 29, RED[1], only=M[1])                               # полоса на бампере
        # голова и глаза-светодиоды, злой прищур
        s.ellipse(3, 17, 17, 31, M[1]); s.ellipse(2, 16, 16, 29, GREY[0], only=M[1])
        s.ellipse(3, 17, 9, 21, GREY[1], only=GREY[0])
        on = LED[2] if i % 2 == 0 else LED[1]
        s.rect(4, 21, 7, 22, on); s.rect(10, 21, 13, 22, on)
        s.line(4, 20, 7, 21, OUT); s.line(13, 20, 10, 21, OUT)
        s.px(5, 23, LED[0]); s.px(12, 23, LED[0])
        s.px(40, 12, LED[2] if i % 2 else LED[1])                               # индикатор на спине
        # жвала — боковые щётки, крутятся
        cx, cy = 5, 33
        for a in range(0, 360, 60):
            ang = math.radians(a + i * 30)
            x1, y1 = round(cx + 5 * math.cos(ang)), round(cy + 3 * math.sin(ang))
            s.line(cx, cy, x1, y1, COPPER[0] if a % 120 == 0 else GREY[2])
        s.rect(cx - 1, cy - 1, cx + 1, cy + 1, M[2])

    frames(s, 4, draw)

    t = Sprite(48, 32)                                                          # правда: робот-пылесос — диск
    t.ellipse(8, 22, 40, 31, METAL[1]); t.ellipse(8, 21, 40, 29, GREY[0], only=METAL[1])
    t.line(12, 23, 34, 23, GREY[2], only=GREY[0])
    t.rect(8, 27, 40, 29, METAL[1], only="opaque"); t.line(14, 28, 34, 28, RED[1], only=METAL[1])
    t.px(30, 24, LED[1])
    t.outline(OUT, where="outside")
    finish(s, [120, 120, 120, 120], "robo_vacuum", t)


GAME.mkdir(parents=True, exist_ok=True)
for fn in (cucumber, laser, doorbell, robovac):
    fn()
print("ok")
