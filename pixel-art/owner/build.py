# Хозяин — его не видно, только вещи в кадре «взгляд хозяина»: тапки (снизу кадра, вид от первого лица).
# Рисует pixel-art-studio. Править этот файл, не PNG: `python3 build.py`. Готовое — в assets/ui/.
import sys
from pathlib import Path
HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
sys.path.insert(0, str(ROOT / ".claude/skills/pixel-art-studio/scripts"))
sys.path.insert(0, str(ROOT / "pixel-art"))
from pixelstudio import Sprite
from palette import OUT, GREY, WHITE

FELT = ["#3a4a6a", "#4f6390", "#6f86b4"]     # синие клетчатые тапки, взрослые и уставшие


def slipper(s, x0, flip=False):
    # тапок носком вверх: вид сверху вниз, из глаз хозяина
    s.ellipse(x0, 2, x0 + 13, 30, FELT[0])
    s.ellipse(x0 + 1, 2, x0 + 12, 28, FELT[1], only=FELT[0])
    s.ellipse(x0 + 2, 3, x0 + 7, 12, FELT[2], only=FELT[1])
    for y in range(6, 28, 5):                                   # клетка
        s.line(x0 + 1, y, x0 + 12, y, FELT[0], only=FELT[1])
    for x in range(x0 + 4, x0 + 12, 4):
        s.line(x, 4, x, 27, FELT[0], only=FELT[1])
    s.ellipse(x0 + 2, 14, x0 + 11, 30, GREY[1])                 # пятка — носок хозяина
    s.ellipse(x0 + 3, 15, x0 + 10, 30, GREY[2], only=GREY[1])


s = Sprite(40, 32)
slipper(s, 4)
slipper(s, 22)
s.outline(OUT, where="outside")
s.save_png(str(HERE / "slippers.png"))
s.save_png(str(HERE / "slippers_8x.png"), scale=8)
s.save_png(str(ROOT / "assets/ui/owner_slippers.png"))
print("ok")
