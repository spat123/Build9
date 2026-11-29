# Интерфейс «Меч и миска» в пикселях — всё, что Build9 показывал ИИ-картинками:
#   рамки карт (девятисрез: исходник 16×16, в игре ×4, поля 5 px — углы не тянутся), рубашка колоды 17×22 (×4 = 68×88),
#   лапа-эмблема для рубашки большой карты, значки развилок 14×14 (×2 = 28), замысел врага 20×20 (×2 = 40),
#   припасы 12×12 (×2 = 24), логотип 80×45 (×4 = 320×180): меч в кошачьей миске, как меч в камне.
# Размеры подобраны так, чтобы в игре увеличение было целым. Рисует pixel-art-studio.
# Править этот файл, не PNG: `python3 build.py`. Готовое — в assets/ui/px/ (пути — в assets/ASSETS_MANIFEST.json).
import sys
from pathlib import Path
HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
sys.path.insert(0, str(ROOT / ".claude/skills/pixel-art-studio/scripts"))
sys.path.insert(0, str(ROOT / "pixel-art"))
from pixelstudio import Sprite
from PIL import Image
from palette import OUT, GREY, WHITE, PALE, COPPER, RED, PINK, GREEN, BRASS, METAL, LED

GAME = ROOT / "assets/ui/px"
PANEL = "#1c2230"            # фон карты = UiKit.C_PANEL
PANEL_SH = "#141924"
sheet = []                   # (имя, спрайт, масштаб показа) — для обзорного листа


def out(name, s, scale, game_scale=1):
    s.save_png(str(GAME / f"{name}.png"), scale=game_scale)
    sheet.append((name, s, scale))


# ---------------------------------------------------------------- рамки карт (девятисрез)

FRAME_ACCENTS = {                    # тип карты → (тень, основа, свет)
    "hero": (COPPER[0], COPPER[1], COPPER[2]),          # оружие — золото
    "action": (GREY[1], GREY[2], GREY[3]),              # приём — сталь
    "patch": (GREEN[1], GREEN[2], GREEN[3]),            # привычка — зелень
    "glitch": (RED[0], RED[1], RED[2]),                 # проказа — красное
    "role": (LED[0], LED[1], LED[2]),                   # повадка — бирюза
    "consequence": ("#5a3f63", "#7d5a86", PINK),        # последствие — сливовое
    "back": (BRASS[0], BRASS[1], BRASS[2]),             # рубашка
}


def frame(kind):
    sh, base, hi = FRAME_ACCENTS[kind]
    s = Sprite(16, 16)
    s.rect(0, 0, 15, 15, OUT)
    s.rect(1, 1, 14, 14, base)
    s.line(1, 1, 14, 1, hi); s.line(1, 1, 1, 14, hi)                # свет сверху слева
    s.line(2, 14, 14, 14, sh); s.line(14, 2, 14, 14, sh)            # тень снизу справа
    s.rect(2, 2, 13, 13, sh)
    s.rect(3, 3, 12, 12, OUT)
    s.rect(4, 4, 11, 11, PANEL if kind != "back" else "#232a44")
    s.px(2, 2, hi); s.px(13, 2, base); s.px(2, 13, base); s.px(13, 13, sh)   # заклёпки в углах
    return s


for kind in FRAME_ACCENTS:
    out(f"card_frame_{kind}", frame(kind), 8, game_scale=4)

# ---------------------------------------------------------------- рубашка колоды 17×22 и эмблема-лапа

def paw(s, cx, cy, c, c_hi):
    s.ellipse(cx - 3, cy, cx + 3, cy + 4, c)                       # подушка
    s.px(cx - 2, cy + 1, c_hi)
    for dx, dy in ((-4, -2), (-1, -4), (2, -4), (4, -1)):          # пальцы
        s.rect(cx + dx - 1, cy + dy, cx + dx, cy + dy + 1, c)
    s.px(cx - 5, cy - 2, c_hi)


back = Sprite(17, 22)
back.rect(0, 0, 16, 21, OUT)
back.rect(1, 1, 15, 20, BRASS[1]); back.line(1, 1, 15, 1, BRASS[2]); back.line(1, 1, 1, 20, BRASS[2])
back.rect(2, 2, 14, 19, OUT); back.rect(3, 3, 13, 18, "#232a44")
for x in range(4, 13, 2):                                          # узор
    back.px(x, 4, "#2f3858"); back.px(x + 1, 17, "#2f3858")
paw(back, 8, 10, COPPER[1], COPPER[2])
out("card_back", back, 8)

emblem = Sprite(14, 12)
paw(emblem, 7, 5, COPPER[1], COPPER[2])
emblem.outline(OUT, where="outside") if False else None
out("card_back_emblem", emblem, 8)

# ---------------------------------------------------------------- значки развилок 14×14 (×2)

def icon14():
    return Sprite(14, 14)


i = icon14()                                                       # бой — три следа когтей
for k in range(3):
    i.line(3 + k * 3, 2, 7 + k * 3, 11, RED[2]); i.line(4 + k * 3, 2, 8 + k * 3, 11, RED[1])
i.outline(OUT, where="outside"); out("path_combat", i, 8)

i = icon14()                                                       # событие — облачко с многоточием
i.ellipse(1, 2, 12, 10, PALE[1]); i.polygon([(3, 9), (6, 9), (2, 12)], PALE[1])
i.ellipse(1, 2, 12, 10, PALE[0], only=None) if False else None
i.line(2, 9, 11, 9, PALE[0], only=PALE[1])
for x in (4, 7, 10):
    i.px(x - 1, 6, OUT)
i.outline(OUT, where="outside"); out("path_event", i, 8)

i = icon14()                                                       # лавка — миска с хрустиками
i.polygon([(1, 7), (12, 7), (10, 11), (3, 11)], RED[1]); i.line(1, 7, 12, 7, RED[2]); i.line(3, 11, 10, 11, RED[0])
for x, y in ((3, 6), (5, 5), (7, 6), (9, 5), (10, 6), (6, 4)):
    i.px(x, y, COPPER[1])
i.px(5, 4, COPPER[2]); i.px(9, 4, COPPER[0])
i.outline(OUT, where="outside"); out("path_shop", i, 8)

i = icon14()                                                       # поручение — жёлтая табличка «!»
i.rect(3, 1, 10, 11, COPPER[2]); i.line(3, 1, 10, 1, WHITE); i.line(10, 2, 10, 11, COPPER[1])
i.rect(6, 3, 7, 7, OUT); i.rect(6, 9, 7, 10, OUT)
i.outline(OUT, where="outside"); out("path_quest", i, 8)

i = icon14()                                                       # элита — злые глаза с рогами
i.ellipse(1, 3, 12, 12, RED[0]); i.ellipse(1, 3, 11, 11, RED[1], only=RED[0])
i.polygon([(2, 5), (1, 0), (5, 3)], RED[1]); i.polygon([(11, 5), (12, 0), (8, 3)], RED[1])
i.line(3, 6, 5, 7, OUT); i.line(10, 6, 8, 7, OUT); i.px(4, 7, COPPER[2]); i.px(9, 7, COPPER[2])
i.line(4, 10, 9, 10, OUT); i.px(5, 9, WHITE); i.px(8, 9, WHITE)
i.outline(OUT, where="outside"); out("path_elite", i, 8)

# ---------------------------------------------------------------- замысел врага 20×20 (×2): чутьё и подготовка

i = Sprite(20, 20)                                                 # раскрыт — кошачий глаз
i.ellipse(1, 5, 18, 14, COPPER[1]); i.ellipse(2, 6, 17, 13, COPPER[2], only=COPPER[1])
i.rect(9, 5, 10, 14, OUT); i.px(7, 7, WHITE); i.px(6, 8, WHITE)
i.outline(OUT, where="outside"); out("intent_revealed", i, 6)

i = Sprite(20, 20)                                                 # готовит — песочные часы
i.rect(4, 1, 15, 2, BRASS[2]); i.rect(4, 17, 15, 18, BRASS[1])
i.polygon([(5, 3), (14, 3), (10, 9), (9, 9)], LED[1]); i.polygon([(9, 10), (10, 10), (14, 16), (5, 16)], LED[0])
i.polygon([(7, 4), (12, 4), (10, 7), (9, 7)], LED[2]); i.polygon([(8, 13), (11, 13), (13, 16), (6, 16)], LED[2])
i.line(9, 9, 9, 13, LED[2])
i.outline(OUT, where="outside"); out("intent_prepare", i, 6)

# ---------------------------------------------------------------- припасы 12×12 (×2)

i = Sprite(12, 12)                                                 # вкусняшка — рыбка-лакомство
i.ellipse(1, 3, 8, 8, COPPER[1]); i.polygon([(8, 5), (11, 2), (11, 9)], COPPER[0])
i.line(2, 4, 6, 4, COPPER[2]); i.px(3, 5, OUT)
i.outline(OUT, where="outside"); out("consumable_heal", i, 8)

i = Sprite(12, 12)                                                 # шарик из фольги
i.circle(5, 6, 4, GREY[2], fill=True); i.circle(4, 5, 2, GREY[3], fill=True)
i.px(3, 4, WHITE); i.px(6, 8, GREY[1]); i.px(7, 5, GREY[1]); i.px(4, 8, GREY[3])
i.outline(OUT, where="outside"); out("consumable_bomb", i, 8)

i = Sprite(12, 12)                                                 # кошачья мята — веточка
i.line(5, 10, 6, 2, GREEN[0])
for (x, y) in ((3, 3), (8, 4), (3, 7), (8, 8)):
    i.ellipse(x - 2, y - 1, x + 1, y + 1, GREEN[2]); i.px(x - 1, y - 1, GREEN[3])
i.outline(OUT, where="outside"); out("consumable_scanner", i, 8)

# ---------------------------------------------------------------- логотип 80×45 (×4): меч в миске

L = Sprite(80, 45)
L.ellipse(14, 26, 65, 43, RED[0])                                  # миска
L.ellipse(13, 25, 64, 41, RED[1], only=RED[0])
L.ellipse(16, 24, 62, 31, RED[0])                                  # край миски
L.ellipse(18, 25, 60, 30, "#3a1c22", only=RED[0])                  # внутри — тень
L.line(18, 33, 60, 33, RED[2], only=RED[1]); L.line(22, 37, 56, 37, RED[2], only=RED[1])
for x, y in ((24, 27), (29, 26), (34, 28), (46, 27), (52, 26), (56, 28)):   # хрустики
    L.rect(x, y, x + 1, y + 1, COPPER[1]); L.px(x, y, COPPER[2])
L.polygon([(25, 35), (30, 32), (35, 35), (30, 38)], RED[2], only=RED[1])  # рыбка на боку миски
L.px(27, 35, OUT)
# меч воткнут в корм
L.rect(38, 3, 41, 27, GREY[2]); L.line(38, 3, 38, 27, GREY[3]); L.line(41, 3, 41, 27, GREY[1])
L.polygon([(38, 3), (41, 3), (39, 0)], GREY[3])
L.rect(32, 18, 47, 20, COPPER[1]); L.line(32, 18, 47, 18, COPPER[2]); L.line(32, 20, 47, 20, COPPER[0])
L.rect(38, 21, 41, 24, BRASS[0]); L.rect(37, 25, 42, 26, COPPER[1])
for (x, y) in ((50, 6), (28, 10), (56, 14)):                       # блики-искры
    L.px(x, y, WHITE); L.px(x - 1, y, COPPER[2]); L.px(x + 1, y, COPPER[2]); L.px(x, y - 1, COPPER[2]); L.px(x, y + 1, COPPER[2])
L.outline(OUT, where="outside")
out("logo", L, 6, game_scale=4)

# ---------------------------------------------------------------- обзорный лист (рабочий файл)

GAME.mkdir(parents=True, exist_ok=True)
tiles = []
for name, s, sc in sheet:
    im = Image.open(GAME / f"{name}.png").convert("RGBA") if False else None
for name, s, sc in sheet:
    s.save_png(str(HERE / "_t.png"), scale=sc)
    tiles.append(Image.open(HERE / "_t.png").convert("RGBA").copy())
W = 1200; x = y = 10; rowh = 0
over = Image.new("RGBA", (W, 900), "#2b2f3a")
for t in tiles:
    if x + t.width > W - 10:
        x = 10; y += rowh + 10; rowh = 0
    over.alpha_composite(t, (x, y)); x += t.width + 10; rowh = max(rowh, t.height)
over.crop((0, 0, W, y + rowh + 10)).convert("RGB").save(HERE / "overview.png")
(HERE / "_t.png").rename(HERE / "_last_tile.png")
print("ok", len(sheet))
