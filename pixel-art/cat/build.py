# Проба pixel-art-studio (2026-11-26): трёхцветная кошка из Game (Ref/…5.png), 32×32, сидит анфас, ожидание —
# дыхание, хвост, моргание. Рисует библиотека скилла scripts/pixelstudio.py (только Pillow).
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[2] / ".claude/skills/pixel-art-studio/scripts"))
from pixelstudio import Sprite

OUT = "#1a1320"                                   # контур и зрачки
FUR_SH, FUR, FUR_HI = "#271f33", "#3b2f4a", "#574a6b"  # тёмная шерсть: тень (холоднее), основа, блик
WH_SH, WH = "#c4bcd6", "#f3ede6"                   # белое: тень сиреневая, основа тёплая
OR_SH, OR = "#b0633a", "#e0955a"                   # рыжие пятна
PINK, AMBER = "#e48a98", "#e8a73c"
PAL = [OUT, FUR_SH, FUR, FUR_HI, WH_SH, WH, OR_SH, OR, PINK, AMBER]

s = Sprite(32, 32, palette=PAL)
TAILS = {0: [(7, 28), (5, 28), (3, 27), (2, 25), (3, 23)],
         1: [(7, 28), (5, 28), (3, 27), (2, 25), (2, 23)],
         2: [(7, 28), (5, 28), (3, 27), (3, 25), (4, 23)]}


def draw(b=0, tail=0, blink=False):
    s.clear()
    # ---- силуэт: тень целиком, основа сдвинута к свету (слева сверху) ----
    for c, dx, dy in ((FUR_SH, 0, 0), (FUR, -1, -1)):
        o = "opaque" if c == FUR else None
        s.ellipse(6 + dx, 20 + dy, 25 + dx, 29 + dy, c, only=o)        # бёдра
        s.ellipse(9 + dx, 13 + b + dy, 22 + dx, 28 + dy, c, only=o)    # грудь и спина
        s.ellipse(7 + dx, 4 + b + dy, 24 + dx, 17 + b + dy, c, only=o)  # голова
    for c in (FUR_SH,):                                                # уши — тень, основа ниже
        s.polygon([(8, 9 + b), (9, 1 + b), (14, 5 + b)], c)
        s.polygon([(23, 9 + b), (22, 1 + b), (17, 5 + b)], c)
    s.polygon([(8, 9 + b), (9, 2 + b), (13, 5 + b)], FUR, only="opaque")
    s.polygon([(9, 6 + b), (10, 3 + b), (12, 5 + b)], PINK)             # внутри ушей
    s.polygon([(22, 6 + b), (21, 3 + b), (19, 5 + b)], PINK)
    # хвост: из-под бедра влево и вверх, кончик белый
    pts = TAILS[tail]
    for i, (x, y) in enumerate(pts):
        s.rect(x - 1, y - 1, x, y, FUR if i < 3 else WH)
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):                        # без щелей между квадратами
        s.line(x0, y0, x1, y1, FUR if (x1, y1) in pts[:3] else WH)
    # блик шерсти — пятно у света на голове и на спине
    s.ellipse(8, 5 + b, 13, 8 + b, FUR_HI, only=FUR)
    s.ellipse(9, 15 + b, 11, 19 + b, FUR_HI, only=FUR)
    # ---- рыжие пятна (несимметрично, как у трёхцветной) ----
    s.ellipse(6, 22, 10, 27, OR_SH, only="opaque")
    s.ellipse(6, 22, 9, 26, OR, only=OR_SH)
    s.ellipse(21, 19 + b, 24, 23 + b, OR_SH, only="opaque")
    s.ellipse(21, 19 + b, 23, 22 + b, OR, only=OR_SH)
    # ---- белое: проточина на морде, мордочка, грудь, лапы ----
    s.polygon([(15, 5 + b), (16, 5 + b), (17, 11 + b), (14, 11 + b)], WH)
    s.ellipse(11, 12 + b, 20, 17 + b, WH)
    s.ellipse(12, 16 + b, 19, 27, WH_SH)
    s.ellipse(11, 15 + b, 18, 26, WH, only=WH_SH)
    s.ellipse(10, 26, 14, 29, WH_SH); s.ellipse(17, 26, 21, 29, WH_SH)
    s.ellipse(10, 26, 13, 28, WH, only=WH_SH); s.ellipse(17, 26, 20, 28, WH, only=WH_SH)
    s.px(12, 28, OUT); s.px(19, 28, OUT)                               # пальцы
    # ---- глаза, нос, рот ----
    if blink:
        for x0 in (10, 19):
            s.line(x0, 10 + b, x0 + 2, 10 + b, OUT); s.px(x0 + 1, 11 + b, OUT)
    else:
        for x0 in (10, 19):
            s.rect(x0, 8 + b, x0 + 2, 11 + b, AMBER)
            s.line(x0, 8 + b, x0 + 2, 8 + b, OUT)                      # веко
            s.rect(x0 + 1, 9 + b, x0 + 2, 10 + b, OUT)                 # зрачок
            s.px(x0 + 1, 9 + b, WH)                                     # блик слева сверху
    s.px(15, 13 + b, PINK); s.px(16, 13 + b, PINK)
    s.px(14, 14 + b, OUT); s.px(15, 15 + b, OUT); s.px(16, 15 + b, OUT); s.px(17, 14 + b, OUT)
    # ---- контур снаружи ----
    s.outline(OUT, where="outside")


FRAMES = [(0, 0, False, 420), (1, 1, False, 420), (0, 2, False, 420), (0, 0, True, 140)]
for i, (b, t, bl, ms) in enumerate(FRAMES):
    if i:
        s.add_frame(copy=False)
    draw(b, t, bl)
    s.set_duration(ms)
s.tag("idle", 1, len(FRAMES))

s.preview("preview.png", scale=10)
s.save_silhouette("silhouette.png", frame=0)
s.stats()
s.save_png("cat_1x.png", frame=0)
s.save_png("cat_8x.png", frame=0, scale=8)
s.save_gif("cat_idle.gif", scale=8, bg="#2b2f3a")
s.save_spritesheet("cat_sheet.png", layout="row")
