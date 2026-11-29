# Мави — серый британец, герой «Меч и миска». Вид сбоку, смотрит вправо (раннер бежит вправо).
# Кадр 48×32, земля — y=30 (низ лап), опорная точка — середина низа кадра (24, 31) для всех кадров.
# Рисует скилл pixel-art-studio (scripts/pixelstudio.py). Править этот файл, не PNG: `python3 build.py`.
# Анимации (теги): sit — сидит (хаб, ожидание), ready — стойка в бою, run — бег, attack — удар лапой,
# hurt — получил удар, sleep — уснул (Бодрость 0). Лист и JSON с тегами выгружаются в assets/heroes/
# (их читает scripts/ui/HeroAnimSprite.gd).
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[2] / ".claude/skills/pixel-art-studio/scripts"))
from pixelstudio import Sprite

W, H = 48, 32

OUT = "#1a1320"                                            # контур игры (общий с образцом кошки)
FUR_DK, FUR_SH, FUR, FUR_HI = "#3d4357", "#59627a", "#7c869c", "#a5aec0"  # голубая шерсть: тени холоднее
EYE_SH, EYE = "#b5602a", "#e8963c"                          # медные глаза (и жетон на ошейнике)
WHITE, PINK = "#f3ede6", "#b98a99"                          # блик глаза и когти, ухо внутри
RED_SH, RED = "#7a2734", "#b83a44"                          # ошейник — «рыцарский орден»
PAL = [OUT, FUR_DK, FUR_SH, FUR, FUR_HI, EYE_SH, EYE, WHITE, PINK, RED_SH, RED]

s = Sprite(W, H, palette=PAL)


# ---------------------------------------------------------------- детали

def limb(x0, y0, x1, y1, c, w=3, only=None):
    """Толстая лапа/хвост: линия шириной w поперёк основного направления."""
    horiz = abs(x1 - x0) > abs(y1 - y0)
    for o in range(-(w // 2), w - w // 2):
        if horiz:
            s.line(x0, y0 + o, x1, y1 + o, c, only=only)
        else:
            s.line(x0 + o, y0, x1 + o, y1, c, only=only)


def paw(x, y, c, only=None):
    s.rect(x - 1, y - 1, x + 2, y, c, only=only)                # лапа чуть вперёд — смотрит вправо


def hind(ax, ay, fx, fy, c):
    """Задняя лапа с изгибом: бедро → скакательный сустав (назад) → лапа."""
    hx, hy = fx - 2, min(fy - 3, ay + 3)
    limb(ax, ay, hx, hy, c); limb(hx, hy, fx, fy, c); paw(fx, fy, c)


def tail(pts, c, w=3):
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        limb(x0, y0, x1, y1, c, w)
    x, y = pts[-1]
    s.rect(x - 1, y - 1, x + 1, y + 1, c)                        # толстый круглый кончик


def head_shape(x, y, c, d=0, only=None):
    s.ellipse(x - 7 + d, y - 6 + d, x + 5 + d, y + 6 + d, c, only=only)            # круглый лоб и затылок
    s.ellipse(x - 5 + d, y - 1 + d, x + 6 + d, y + 7 + d, c, only=only)            # толстые щёки британца
    s.ellipse(x + 3 + d, y + 1 + d, x + 7 + d, y + 5 + d, c, only=only)            # короткая круглая морда


def ears(x, y, kind="up"):
    if kind == "flat":                                                            # испуг: уши прижаты назад
        s.rect(x - 8, y - 6, x - 5, y - 5, FUR_DK); s.px(x - 8, y - 6, None)
        s.rect(x - 4, y - 7, x + 0, y - 6, FUR_SH); s.px(x - 4, y - 7, None)
        return
    s.rect(x - 5, y - 8, x - 3, y - 5, FUR_DK); s.px(x - 5, y - 8, None)          # дальнее ухо
    s.rect(x + 0, y - 9, x + 3, y - 5, FUR_SH); s.px(x + 3, y - 9, None); s.px(x + 0, y - 9, None)
    s.rect(x + 0, y - 8, x + 1, y - 6, FUR, only=FUR_SH)
    s.px(x + 2, y - 7, PINK); s.px(x + 2, y - 6, PINK)


def face(x, y, eye="open"):
    if eye == "open":                                                             # крупный круглый медный глаз
        s.rect(x + 1, y - 3, x + 4, y + 0, EYE)
        s.px(x + 1, y - 3, FUR); s.px(x + 4, y + 0, FUR); s.px(x + 1, y + 0, FUR)  # скругление
        s.line(x + 2, y - 3, x + 4, y - 3, EYE_SH)
        s.line(x + 1, y - 4, x + 4, y - 4, OUT)                                    # веко
        s.rect(x + 3, y - 2, x + 4, y - 1, OUT)                                    # зрачок — смотрит вперёд
        s.px(x + 2, y - 2, WHITE)                                                  # блик со стороны света
    elif eye == "fierce":                                                         # прищур охотника
        s.rect(x + 1, y - 2, x + 4, y + 0, EYE)
        s.px(x + 1, y + 0, FUR); s.px(x + 4, y + 0, FUR)
        s.line(x + 1, y - 3, x + 4, y - 2, OUT)                                    # веко опущено
        s.rect(x + 3, y - 1, x + 3, y + 0, OUT)
    elif eye == "closed":
        s.line(x + 1, y - 1, x + 4, y - 1, OUT)
        s.px(x + 2, y, OUT); s.px(x + 3, y, OUT)
    elif eye == "squint":                                                         # больно: глаз-«>»
        s.line(x + 1, y - 3, x + 3, y - 1, OUT)
        s.line(x + 1, y + 1, x + 3, y - 1, OUT)
    s.px(x + 7, y + 2, OUT)                                                       # нос
    s.px(x + 6, y + 4, OUT); s.px(x + 5, y + 5, FUR_DK)                           # рот
    s.line(x + 4, y + 3, x + 5, y + 3, FUR_HI, only=FUR)                          # подушечки усов


def collar(x, y):
    for o, c in ((0, RED), (-1, RED), (-2, RED_SH)):
        s.line(x - 6 + o, y + 4, x - 3 + o, y + 8, c, only="opaque")
    s.rect(x - 2, y + 8, x - 1, y + 9, EYE); s.px(x - 1, y + 9, EYE_SH)          # жетон — «орден»


def head(x, y, eye="open", ear="up"):
    """Голова поверх тела: тень, основа со сдвигом к свету, блик, уши, морда, ошейник."""
    head_shape(x, y, FUR_SH)
    head_shape(x, y, FUR, -1, only=FUR_SH)
    s.ellipse(x - 6, y - 6, x - 1, y - 3, FUR_HI, only=FUR)
    ears(x, y, ear)
    face(x, y, eye)
    collar(x, y)


def claws(x, y):
    for dx, dy in ((2, -1), (3, 0), (2, 1)):
        s.px(x + dx, y + dy, WHITE)


# ---------------------------------------------------------------- стоит / бежит / бьёт / получил удар

def body_shape(p, c, d=0, only=None):
    hx, cx, top, bot, arch = p["hip"], p["chest"], p["top"], p["bot"], p["arch"]
    s.ellipse(hx - 7 + d, top + 1 + d, hx + 5 + d, bot + 1 + d, c, only=only)      # круп
    s.ellipse(cx - 6 + d, top + d, cx + 5 + d, bot + d, c, only=only)              # грудь
    s.ellipse(hx - 1 + d, top - arch + d, cx + 1 + d, bot - 1 + d, c, only=only)   # спина между ними
    s.ellipse(hx - 7 + d, top + 4 + d, hx + 2 + d, bot + 3 + d, c, only=only)      # бедро задней лапы


def draw_body(p):
    sh, ch = p["hip"], p["chest"]
    hip_a, sho_a = (sh - 2, p["bot"] - 1), (ch + 1, p["bot"] - 2)
    L = p["legs"]
    tail(p["tail"], FUR_SH)                                                       # хвост и дальние лапы — за телом
    limb(sho_a[0] - 2, sho_a[1], *L["ff"], FUR_DK); paw(*L["ff"], FUR_DK)
    hind(hip_a[0] + 2, hip_a[1], *L["fh"], FUR_DK)
    body_shape(p, FUR_SH)                                                         # тень целиком,
    body_shape(p, FUR, -1, only=FUR_SH)                                           # основа — к свету
    hind(*hip_a, *L["nh"], FUR_SH)
    s.ellipse(sh - 6, p["top"] + 1, sh + 3, p["top"] + 4, FUR_HI, only=FUR)       # блик на спине
    hx, hy = p["head"]
    nf = L["nf"]

    def near_front():
        limb(*sho_a, *nf, FUR_SH); paw(*nf, FUR_SH)
        limb(sho_a[0] - 1, sho_a[1], nf[0] - 1, nf[1] - 1, FUR, w=2)
        if p.get("claws"):
            claws(*nf)
    if p.get("swipe"):                     # удар: лапа идёт за головой, видна перед мордой — глаз не закрыт
        near_front()
    head(hx, hy, p.get("eye", "open"), p.get("ears", "up"))
    if not p.get("swipe"):
        near_front()


def pose(by=0, hip=19, chest=30, top=12, bot=23, arch=1, head=(37, 10), legs=None, tail=None, **kw):
    p = dict(hip=hip, chest=chest, top=top + by, bot=bot + by, arch=arch,
             head=(head[0], head[1] + by), legs=legs, tail=tail)
    p.update(kw)
    return p


STAND_TAIL = [(12, 15), (9, 17), (7, 17), (5, 15)]

RUN = [  # галоп: вытянулся в прыжке / передние приземлились / собрался / толчок задними
    pose(by=-1, hip=17, chest=31, arch=0, head=(38, 10),
         legs=dict(nf=(40, 25), ff=(38, 26), nh=(8, 26), fh=(11, 27)),
         tail=[(11, 14), (7, 14), (3, 13)]),
    pose(by=0, hip=18, chest=30, arch=1, head=(37, 11),
         legs=dict(nf=(34, 30), ff=(31, 30), nh=(17, 25), fh=(14, 24)),
         tail=[(11, 15), (7, 14), (4, 12)]),
    pose(by=0, hip=20, chest=29, arch=3, head=(36, 11),
         legs=dict(nf=(27, 30), ff=(29, 30), nh=(24, 30), fh=(21, 29)),
         tail=[(13, 14), (10, 12), (7, 11)]),
    pose(by=1, hip=19, chest=30, arch=1, head=(37, 11),
         legs=dict(nf=(37, 24), ff=(35, 25), nh=(13, 30), fh=(16, 30)),
         tail=[(12, 15), (8, 15), (4, 14)]),
]

ATTACK = [  # присел перед выпадом / выпад: лапа вперёд под подбородком / держится / назад
    pose(by=2, hip=18, chest=29, head=(35, 11), eye="fierce", arch=3,
         legs=dict(nf=(33, 28), ff=(29, 30), nh=(18, 30), fh=(14, 30)), tail=[(11, 16), (8, 14), (6, 11)]),
    pose(by=-1, hip=20, chest=32, head=(38, 10), eye="fierce", arch=0, claws=True,
         legs=dict(nf=(43, 20), ff=(32, 30), nh=(16, 30), fh=(13, 30)), tail=[(13, 14), (9, 14), (5, 13)]),
    pose(by=-1, hip=20, chest=32, head=(38, 10), eye="fierce", arch=0, claws=True,
         legs=dict(nf=(43, 21), ff=(32, 30), nh=(16, 30), fh=(13, 30)), tail=[(13, 14), (9, 14), (5, 14)]),
    pose(hip=19, chest=30, head=(37, 10), eye="open",
         legs=dict(nf=(34, 27), ff=(29, 30), nh=(19, 30), fh=(15, 30)), tail=STAND_TAIL),
]

READY = [  # боевая стойка: дышит, кончик хвоста ходит
    pose(hip=19, chest=30, head=(37, 10), eye="fierce", arch=1,
         legs=dict(nf=(32, 30), ff=(29, 30), nh=(19, 30), fh=(15, 30)), tail=[(12, 15), (9, 13), (8, 10)]),
    pose(hip=19, chest=30, head=(37, 11), eye="fierce", arch=2,
         legs=dict(nf=(32, 30), ff=(29, 30), nh=(19, 30), fh=(15, 30)), tail=[(12, 15), (9, 13), (9, 10)]),
]

HURT = [  # отпрянул назад, уши прижаты
    pose(by=1, hip=17, chest=28, head=(34, 11), eye="squint", ears="flat", arch=3,
         legs=dict(nf=(30, 30), ff=(27, 30), nh=(17, 30), fh=(13, 30)), tail=[(10, 16), (7, 13), (6, 10)]),
    pose(by=1, hip=17, chest=28, head=(35, 11), eye="squint", ears="flat", arch=3,
         legs=dict(nf=(31, 30), ff=(27, 30), nh=(17, 30), fh=(13, 30)), tail=[(10, 16), (7, 13), (6, 10)]),
]


# ---------------------------------------------------------------- сидит

def draw_sit(b=0, blink=False, tip=0):
    hx, hy = 31, 10 + b
    limb(27, 21, 27, 30, FUR_DK); paw(27, 30, FUR_DK)                            # дальняя передняя
    for c, d in ((FUR_SH, 0), (FUR, -1)):
        o = FUR_SH if d else None
        s.ellipse(12 + d, 17 + d, 27 + d, 30 + d, c, only=o)                      # бедро и круп
        s.ellipse(19 + d, 11 + b + d, 32 + d, 29 + d, c, only=o)                  # грудь — прямо
    s.ellipse(13, 17, 19, 21, FUR_HI, only=FUR)                                   # блик на бедре
    s.ellipse(20, 12 + b, 23, 17, FUR_HI, only=FUR)
    head(hx, hy, "closed" if blink else "open")
    limb(30, 20, 30, 30, FUR_SH); paw(30, 30, FUR_SH)                             # ближняя передняя
    limb(29, 20, 29, 29, FUR, w=2)
    tail([(14, 29), (22, 30), (31, 30), (35, 29 - tip)], FUR_SH)                  # хвост обвит вокруг лап
    s.line(15, 29, 31, 29, FUR, only=FUR_SH)


# ---------------------------------------------------------------- спит

def draw_sleep(b=0):
    tail([(11, 28), (16, 30), (26, 30), (32, 30)], FUR_DK)
    for c, d in ((FUR_SH, 0), (FUR, -1)):
        o = FUR_SH if d else None
        s.ellipse(11 + d, 16 - b + d, 33 + d, 31 + d, c, only=o)                  # калачик
        s.ellipse(9 + d, 21 + d, 20 + d, 31 + d, c, only=o)                       # круп
    s.ellipse(13, 17 - b, 23, 20 - b, FUR_HI, only=FUR)
    head(33, 22, "closed")
    s.rect(33, 28, 39, 30, FUR_SH); s.rect(33, 28, 38, 29, FUR, only=FUR_SH)     # лапа под подбородком


# ---------------------------------------------------------------- кадры

def fill_holes(c):
    """Прозрачные пиксели, не связанные с краем кадра, — дырка в силуэте: закрасить тенью."""
    seen, stack = set(), [(x, y) for x in range(W) for y in (0, H - 1)] + [(x, y) for y in range(H) for x in (0, W - 1)]
    while stack:
        x, y = stack.pop()
        if (x, y) in seen or not (0 <= x < W and 0 <= y < H) or s.get(x, y) is not None:
            continue
        seen.add((x, y))
        stack += [(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)]
    for y in range(H):
        for x in range(W):
            if (x, y) not in seen and s.get(x, y) is None:
                s.px(x, y, c)


_started = [False]


def frame(fn, ms, *a, flash=False, **k):
    if _started[0]:
        s.add_frame(copy=False)
    _started[0] = True
    s.clear()
    fn(*a, **k)
    fill_holes(FUR_DK)
    s.outline(OUT, where="outside")
    if flash:                                                                     # вспышка удара — светлее
        for old, new in ((FUR, FUR_HI), (FUR_SH, FUR), (FUR_DK, FUR_SH)):
            s.replace(old, new)
    s.set_duration(ms)
    return s.n_frames


tags = {}
first = frame(draw_sit, 420); frame(draw_sit, 420, 1); frame(draw_sit, 420, 0, tip=1); frame(draw_sit, 140, 0, True)
tags["sit"] = (first, s.n_frames, "forward")
first = s.n_frames + 1
frame(draw_body, 450, READY[0]); frame(draw_body, 450, READY[1])
tags["ready"] = (first, s.n_frames, "forward")
first = s.n_frames + 1
for p in RUN:
    frame(draw_body, 90, p)
tags["run"] = (first, s.n_frames, "forward")
first = s.n_frames + 1
for p, ms in zip(ATTACK, (140, 50, 110, 140)):
    frame(draw_body, ms, p)
tags["attack"] = (first, s.n_frames, "forward")
first = s.n_frames + 1
frame(draw_body, 70, HURT[0], flash=True); frame(draw_body, 120, HURT[1])
tags["hurt"] = (first, s.n_frames, "forward")
first = s.n_frames + 1
frame(draw_sleep, 700); frame(draw_sleep, 700, 1)
tags["sleep"] = (first, s.n_frames, "pingpong")
for name, (a, b, d) in tags.items():
    s.tag(name, a, b, d)

s.preview("preview.png", scale=6, cols=6)
s.save_silhouette("silhouette.png", frame=tags["run"][0])
s.stats()
s.save_png("mavi_1x.png", frame=1)
s.save_png("mavi_8x.png", frame=1, scale=8)
s.save_spritesheet("mavi_sheet.png", layout="horizontal")
GAME = Path(__file__).resolve().parents[2] / "assets/heroes"                     # готовый лист — в игру
s.save_spritesheet(str(GAME / "mavi_sheet.png"), layout="horizontal")
for name in tags:
    s.save_gif(f"mavi_{name}.gif", scale=6, tag=name, bg="#2b2f3a")
