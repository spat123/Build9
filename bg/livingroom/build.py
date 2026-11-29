# Фон зоны 1 «Солнечные Земли» — гостиная, для раннера. Три слоя параллакса, каждый зациклен по ширине:
#   livingroom_far.png   320×180 — стена: обои, окно с солнцем, картина, часы (едет медленно, ×0.2);
#   livingroom_mid.png   640×180 — мебель на полу, прозрачный (×0.5);
#   livingroom_floor.png 320×180 — паркет и ковёр, прозрачный сверху (×1.0, со скоростью бега);
#   livingroom.png       320×180 — всё вместе, неподвижный фон для событий, лавки и т.п.
# Линия пола (где стоят лапы) — y=138 (552 на экране ×4). Свет — из окна, сверху слева. Фон без чёрного контура.
# Рисует pixel-art-studio (интерьер — прямоугольники, генераторы природы codixel тут не нужны).
# Править этот файл, не PNG: `python3 build.py`. Готовое — в assets/zones/.
import sys
from pathlib import Path
HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
sys.path.insert(0, str(ROOT / ".claude/skills/pixel-art-studio/scripts"))
sys.path.insert(0, str(ROOT / "pixel-art"))
from pixelstudio import Sprite
from PIL import Image
from palette import WOOD, GREEN, RED, COPPER, BRASS, GREY, PALE, WHITE

W, H, FLOOR = 320, 180, 138
WALL = ["#7d6457", "#9a7a66", "#b8987a", "#cdb08c"]        # тёплые обои: тень → свет
WALL_STRIPE = "#c2a482"
TRIM = ["#8f8678", "#c9c0ae", "#e6dfcf"]                    # плинтус, рама окна, подоконник
SKY = ["#9cc3d8", "#b9d6e3", "#d6e8ee"]
SOFA = ["#3c5552", "#4f6b62", "#67857a", "#86a394"]          # приглушённый зелёный диван
RUG = ["#6e2f35", "#8e3c40", "#b0594f", "#d08a64"]
PLANK = WOOD                                                # паркет


# ---------------------------------------------------------------- дальний слой: стена

def far():
    s = Sprite(W, H)
    s.rect(0, 0, W - 1, FLOOR - 1, WALL[2])
    for x in range(0, W, 16):                                   # полосы обоев, период делит 320
        s.rect(x + 6, 0, x + 7, FLOOR - 12, WALL_STRIPE)
        s.px(x + 13, 0, WALL[3])
    s.rect(0, 0, W - 1, 5, WALL[1])                              # тень под потолком
    s.rect(0, 6, W - 1, 7, WALL[2])
    # окно со светом
    wx0, wy0, wx1, wy1 = 34, 18, 118, 96
    s.rect(wx0 - 4, wy0 - 4, wx1 + 4, wy1, TRIM[1])
    s.gradient_dither(wx0, wy0, wx1, wy1, SKY[::-1] if False else [SKY[2], SKY[1], SKY[0]][::-1])
    s.ellipse(wx1 - 24, wy0 + 8, wx1 - 10, wy0 + 22, "#f6efd2")   # солнце
    s.ellipse(wx1 - 22, wy0 + 10, wx1 - 12, wy0 + 20, "#fff8e4")
    for (cx, cy, r) in ((wx0 + 14, wy1 - 6, 14), (wx0 + 30, wy1 - 2, 12), (wx0 + 4, wy1 - 2, 10)):   # крона за окном
        s.circle(cx, cy, r, GREEN[2], fill=True, only="opaque")
        s.circle(cx - 3, cy - 3, r - 5, GREEN[3], fill=True, only=GREEN[2])
    s.rect(wx0, wy0, wx1, wy1, TRIM[2], fill=False)
    s.rect((wx0 + wx1) // 2 - 1, wy0, (wx0 + wx1) // 2, wy1, TRIM[2])   # переплёт
    s.rect(wx0, (wy0 + wy1) // 2 - 1, wx1, (wy0 + wy1) // 2, TRIM[2])
    s.rect(wx0 - 8, wy1, wx1 + 8, wy1 + 4, TRIM[2])              # подоконник
    s.rect(wx0 - 8, wy1 + 5, wx1 + 8, wy1 + 6, TRIM[0])
    # шторы
    for x0 in (wx0 - 14, wx1 + 6):
        s.rect(x0, wy0 - 8, x0 + 8, wy1 + 14, RED[0])
        s.rect(x0 + 1, wy0 - 8, x0 + 6, wy1 + 14, RED[1], only=RED[0])
        for k in range(x0 + 2, x0 + 7, 3):
            s.line(k, wy0 - 6, k, wy1 + 13, RED[2], only=RED[1])
    s.rect(wx0 - 18, wy0 - 10, wx1 + 18, wy0 - 9, BRASS[1])      # карниз
    # солнечные лучи на стене — светлее справа-снизу от окна
    for k in range(3):
        x = wx1 + 18 + k * 14
        s.polygon([(x, wy0 + 4), (x + 8, wy0 + 4), (x + 40, FLOOR - 12), (x + 30, FLOOR - 12)], WALL[3], only=WALL[2])
    # картина «предок» и часы
    s.rect(176, 34, 214, 70, WOOD[1]); s.rect(178, 36, 212, 68, BRASS[2], fill=False)
    s.rect(180, 38, 210, 66, "#3f4a5e")
    s.ellipse(186, 44, 204, 66, GREY[1]); s.ellipse(187, 45, 199, 58, GREY[2], only=GREY[1])
    s.polygon([(188, 48), (190, 40), (193, 47)], GREY[1]); s.polygon([(197, 47), (200, 40), (202, 48)], GREY[1])
    s.px(191, 52, COPPER[1]); s.px(197, 52, COPPER[1])
    s.circle(266, 40, 10, TRIM[0], fill=True); s.circle(266, 40, 8, TRIM[2], fill=True)
    s.line(266, 40, 266, 34, "#3a3030"); s.line(266, 40, 270, 42, "#3a3030")
    # полка с книгами
    s.rect(236, 82, 300, 84, WOOD[2]); s.rect(236, 85, 300, 85, WOOD[0])
    x = 240
    for i, c in enumerate([RED[1], SOFA[1], BRASS[1], "#4a5a7a", RED[0], SOFA[2], WOOD[3]]):
        h = 12 + (i * 5) % 6
        s.rect(x, 82 - h, x + 4, 81, c); s.line(x, 82 - h, x, 81, WALL[0], only=c)
        x += 6 + (i % 2)
    # плинтус
    s.rect(0, FLOOR - 10, W - 1, FLOOR - 1, TRIM[1])
    s.rect(0, FLOOR - 10, W - 1, FLOOR - 9, TRIM[2])
    s.rect(0, FLOOR - 2, W - 1, FLOOR - 1, TRIM[0])
    return s


# ---------------------------------------------------------------- средний слой: мебель (640 в цикле)

def mid():
    s = Sprite(640, H)
    # диван
    x0, x1 = 24, 170
    s.rect(x0 + 6, 84, x1 - 6, 112, SOFA[1]); s.rect(x0 + 6, 84, x1 - 6, 88, SOFA[2])          # спинка
    for cx in range(x0 + 10, x1 - 10, 36):
        s.rect(cx, 90, cx + 32, 110, SOFA[2]); s.rect(cx + 1, 91, cx + 30, 94, SOFA[3], only=SOFA[2])
    s.rect(x0, 106, x1, 128, SOFA[1]); s.rect(x0 + 2, 106, x1 - 2, 109, SOFA[2])                # сиденье
    s.rect(x0, 96, x0 + 12, 128, SOFA[0]); s.rect(x0 + 1, 96, x0 + 11, 99, SOFA[2])            # подлокотники
    s.rect(x1 - 12, 96, x1, 128, SOFA[0]); s.rect(x1 - 11, 96, x1 - 1, 99, SOFA[2])
    s.rect(x0 + 4, 129, x0 + 7, FLOOR - 1, WOOD[0]); s.rect(x1 - 7, 129, x1 - 4, FLOOR - 1, WOOD[0])
    s.rect(x0 + 40, 92, x0 + 58, 106, RED[2]); s.rect(x0 + 41, 93, x0 + 56, 96, RED[3], only=RED[2])  # подушка
    # торшер
    s.rect(206, 54, 208, FLOOR - 2, BRASS[0]); s.rect(200, FLOOR - 3, 214, FLOOR - 1, BRASS[0])
    s.polygon([(196, 54), (218, 54), (213, 36), (201, 36)], "#e4cf9a"); s.line(201, 37, 199, 53, "#f4e6b8")
    # фикус в горшке
    s.rect(262, 116, 280, FLOOR - 1, "#a65a3c"); s.rect(260, 114, 282, 117, "#c06d46")
    for (cx, cy, r) in ((271, 100, 9), (263, 92, 7), (279, 90, 7), (270, 82, 6)):
        s.circle(cx, cy, r, GREEN[1], fill=True); s.circle(cx - 2, cy - 2, r - 3, GREEN[2], fill=True, only=GREEN[1])
    s.line(271, 113, 271, 94, GREEN[0])
    # кресло
    x0, x1 = 350, 420
    s.rect(x0 + 8, 86, x1 - 8, 114, RUG[1]); s.rect(x0 + 8, 86, x1 - 8, 89, RUG[2])
    s.rect(x0, 108, x1, 128, RUG[1]); s.rect(x0 + 2, 108, x1 - 2, 111, RUG[2])
    s.rect(x0, 98, x0 + 10, 128, RUG[0]); s.rect(x1 - 10, 98, x1, 128, RUG[0])
    s.rect(x0 + 4, 129, x0 + 7, FLOOR - 1, WOOD[0]); s.rect(x1 - 7, 129, x1 - 4, FLOOR - 1, WOOD[0])
    # тумба с телевизором
    s.rect(470, 112, 560, FLOOR - 1, WOOD[1]); s.rect(470, 112, 560, 114, WOOD[2])
    s.rect(474, 118, 513, FLOOR - 4, WOOD[0], fill=False); s.rect(517, 118, 556, FLOOR - 4, WOOD[0], fill=False)
    s.rect(478, 70, 552, 108, "#22252f"); s.rect(480, 72, 550, 106, "#30343f")
    s.line(482, 74, 500, 74, "#474c5c"); s.rect(510, 108, 520, 111, "#22252f")
    # аквариум — «рыбка-оракул» живёт здесь
    s.rect(586, 96, 630, 126, PALE[0]); s.rect(587, 97, 629, 125, "#5f9fb3")
    s.rect(587, 97, 629, 100, "#8cc4d2"); s.rect(587, 120, 629, 125, BRASS[1])
    s.rect(604, 106, 610, 109, COPPER[1]); s.px(603, 107, COPPER[2]); s.px(611, 107, COPPER[0])
    s.rect(584, 127, 632, FLOOR - 1, WOOD[2]); s.rect(584, 127, 632, 128, WOOD[3])
    return s


# ---------------------------------------------------------------- передний слой: паркет

def floor():
    s = Sprite(W, H)
    rows = [(FLOOR, 5), (FLOOR + 6, 6), (FLOOR + 13, 7), (FLOOR + 21, 9), (FLOOR + 31, 11)]   # ближе — шире
    for k, (y, h) in enumerate(rows):
        c = PLANK[2] if k % 2 == 0 else PLANK[1]
        s.rect(0, y, W - 1, min(H - 1, y + h - 1), c)
        s.line(0, y, W - 1, y, PLANK[3] if k == 0 else PLANK[0])
        step = 40 + k * 8
        off = (k * 23) % step
        for x in range(off, W, step):
            if x < W:
                s.line(x, y + 1, x, min(H - 1, y + h - 1), PLANK[0])
        s.line(0, min(H - 1, y + h - 1), W - 1, min(H - 1, y + h - 1), PLANK[0])
    # ковёр
    rx0, rx1, ry0, ry1 = 150, 300, FLOOR + 8, FLOOR + 30
    s.polygon([(rx0 + 8, ry0), (rx1 - 8, ry0), (rx1, ry1), (rx0, ry1)], RUG[0])
    s.polygon([(rx0 + 10, ry0 + 2), (rx1 - 10, ry0 + 2), (rx1 - 3, ry1 - 2), (rx0 + 3, ry1 - 2)], RUG[1])
    s.polygon([(rx0 + 30, ry0 + 6), (rx1 - 30, ry0 + 6), (rx1 - 24, ry1 - 6), (rx0 + 24, ry1 - 6)], RUG[2])
    s.line(rx0 + 36, (ry0 + ry1) // 2, rx1 - 36, (ry0 + ry1) // 2, RUG[3])
    for x in range(rx0 + 2, rx1 - 1, 3):                           # бахрома
        s.px(x, ry1 + 1, RUG[3])
    # солнечное пятно на полу
    s.polygon([(40, FLOOR + 2), (92, FLOOR + 2), (118, FLOOR + 20), (60, FLOOR + 20)], PLANK[3], only=PLANK[2])
    s.polygon([(40, FLOOR + 2), (92, FLOOR + 2), (118, FLOOR + 20), (60, FLOOR + 20)], PLANK[2], only=PLANK[1])
    return s


def save(sprite, name):
    sprite.save_png(str(HERE / f"{name}.png"))
    sprite.save_png(str(ROOT / "assets/zones" / f"{name}.png"))
    return Image.open(HERE / f"{name}.png").convert("RGBA")


a, b, c = save(far(), "livingroom_far"), save(mid(), "livingroom_mid"), save(floor(), "livingroom_floor")
comp = a.copy(); comp.alpha_composite(b.crop((0, 0, W, H))); comp.alpha_composite(c)
comp.save(HERE / "livingroom.png"); comp.save(ROOT / "assets/zones/livingroom.png")
comp.resize((W * 4, H * 4), Image.NEAREST).save(HERE / "livingroom_4x.png")
wide = Image.new("RGBA", (640, H)); wide.alpha_composite(a, (0, 0)); wide.alpha_composite(a, (320, 0))
wide.alpha_composite(b); wide.alpha_composite(c, (0, 0)); wide.alpha_composite(c, (320, 0))
wide.resize((640 * 2, H * 2), Image.NEAREST).save(HERE / "livingroom_wide_2x.png")
print("ok")
