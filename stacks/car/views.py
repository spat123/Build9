# Проба sprite-stacking (2026-11-26): городская машинка для улицы Game. Путь (c) скилла: четыре вида рисуем сами
# в пикселях (сверху, сбоку, спереди, сзади), один масштаб, контур 1 px, ×8 на белом в один ряд.
import numpy as np
from PIL import Image

OUT = (20, 18, 28)
R_SH, R, R_HI = (138, 31, 51), (214, 60, 60), (242, 115, 90)
G_SH, G_HI = (43, 58, 85), (159, 211, 232)
TYRE, HUB, CHROME = (74, 74, 90), (150, 155, 168), (199, 204, 214)
HEAD, TAIL, PLATE = (255, 224, 138), (255, 74, 74), (240, 236, 220)
L, W, H = 40, 20, 16


def canvas(w, h):
    return np.zeros((h, w, 4), np.uint8)


def put(a, x0, y0, x1, y1, c):
    a[y0:y1 + 1, x0:x1 + 1] = (*c, 255)


def outlined(a):
    """контур 1 px снаружи: вид становится на 2 px шире и выше — одинаково у всех четырёх"""
    h, w = a.shape[:2]
    o = canvas(w + 2, h + 2)
    o[1:-1, 1:-1] = a
    al = o[..., 3] > 0
    p = np.pad(al, 1)
    ring = ~al & (p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:])
    o[ring] = (*OUT, 255)
    return o


def cut_corners(a, n=2):
    h, w = a.shape[:2]
    for i in range(n):
        for j in range(n - i):
            for (x, y) in ((j, i), (w - 1 - j, i), (j, h - 1 - i), (w - 1 - j, h - 1 - i)):
                a[y, x] = 0


# ---- сверху: перёд вниз ----
top = canvas(W, L)
put(top, 0, 0, W - 1, L - 1, R)
put(top, 0, 0, 1, L - 1, R_SH); put(top, W - 2, 0, W - 1, L - 1, R_SH)    # борта уходят вниз — темнее
put(top, 3, 23, 16, 28, G_SH); put(top, 5, 24, 7, 24, G_HI)               # лобовое
put(top, 3, 11, 16, 22, R_HI); put(top, 4, 12, 15, 12, (255, 160, 130))   # крыша — ближе к свету
put(top, 2, 11, 2, 28, G_SH); put(top, 17, 11, 17, 28, G_SH)              # боковые стёкла сверху
put(top, 4, 7, 15, 10, G_SH); put(top, 5, 8, 6, 8, G_HI)                  # заднее стекло
put(top, 8, 31, 11, 37, R_HI)                                             # блик на капоте
put(top, 2, 38, 4, 39, HEAD); put(top, 15, 38, 17, 39, HEAD)
put(top, 2, 0, 4, 1, TAIL); put(top, 15, 0, 17, 1, TAIL)
cut_corners(top, 2)

# ---- сбоку: перёд влево ----
side = canvas(L, H)
put(side, 0, 8, L - 1, 13, R)
put(side, 1, 7, 12, 7, R); put(side, 31, 7, L - 2, 7, R)
put(side, 0, 11, L - 1, 13, R_SH)                                          # низ кузова в тени
for y in range(1, 8):                                                      # кабина: лобовое наклонное, корма почти вертикальная
    x0 = 9 + max(0, 7 - y) * 4 // 6 + (0 if y > 1 else 3)
    x0 = 13 - (y - 1) * 4 // 6 if y < 8 else 9
    put(side, x0, y, 33 - (1 if y < 3 else 0), y, R)
put(side, 13, 1, 31, 1, R_HI)                                              # кромка крыши
put(side, 14, 2, 20, 6, G_SH); put(side, 22, 2, 30, 6, G_SH)               # окна, стойка между
put(side, 15, 2, 16, 3, G_HI); put(side, 23, 2, 24, 3, G_HI)
put(side, 21, 8, 21, 12, R_SH)                                             # шов двери
put(side, 2, 8, 38, 8, R_HI)                                               # блик по поясу
put(side, 0, 8, 1, 9, HEAD); put(side, 38, 8, 39, 9, TAIL)
for cx in (8, 31):                                                         # колёса
    for y in range(10, 16):
        for x in range(cx - 3, cx + 4):
            if (x - cx) ** 2 + (y - 12.5) ** 2 <= 11:
                side[y, x] = (*TYRE, 255)
    put(side, cx - 1, 12, cx, 13, HUB)
cut_corners(side, 1)

# ---- спереди и сзади ----
def end(front):
    a = canvas(W, H)
    put(a, 0, 7, W - 1, 12, R); put(a, 0, 11, W - 1, 12, R_SH)
    for y in range(1, 7):
        put(a, 3 if y > 2 else 4, y, 16 if y > 2 else 15, y, R)
    put(a, 4, 1, 15, 1, R_HI)
    put(a, 5, 2, 14, 6, G_SH); put(a, 6, 3, 7, 3, G_HI)
    put(a, 1, 7, W - 2, 7, R_HI)
    if front:
        put(a, 1, 8, 4, 9, HEAD); put(a, 15, 8, 18, 9, HEAD)
        put(a, 6, 9, 13, 10, OUT[:1] * 3 if False else (52, 40, 60))      # решётка
    else:
        put(a, 1, 8, 3, 9, TAIL); put(a, 16, 8, 18, 9, TAIL)
        put(a, 7, 9, 12, 10, PLATE)
    put(a, 0, 13, W - 1, 13, CHROME)
    put(a, 1, 13, 3, 15, TYRE); put(a, 16, 13, 18, 15, TYRE)
    return a


front, back = end(True), end(False)

views = [outlined(v) for v in (top, side, front, back)]
S, GAP = 8, 48
big = [np.array(Image.fromarray(v).resize((v.shape[1] * S, v.shape[0] * S), Image.NEAREST)) for v in views]
hh = max(b.shape[0] for b in big)
ww = sum(b.shape[1] for b in big) + GAP * 5
sheet = Image.new("RGB", (ww, hh + GAP * 2), (255, 255, 255))
x = GAP
for b in big:
    im = Image.fromarray(b)
    sheet.paste(im, (x, GAP + (hh - b.shape[0]) // 2), im)
    x += b.shape[1] + GAP
sheet.save("views.png")
print("views.png", sheet.size, "высота сбоку с контуром:", views[1].shape[0])
