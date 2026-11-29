# Поворот машинки на 360° в GIF: рендер стопки слоёв функцией скилла (render_stack_image), ×6 без сглаживания.
import sys
import numpy as np
from PIL import Image
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[2] / ".claude/skills/sprite-stacking/scripts"))
from views_to_slices import render_stack_image

N = 18
strip = np.array(Image.open("slices.png").convert("RGBA"))
w = strip.shape[1] // N
vol = np.stack([strip[:, z * w:(z + 1) * w] for z in range(N)])

frames = []
for a in range(0, 360, 6):
    im = render_stack_image(vol, a, squash=0.75, spacing=1.0)
    bg = Image.new("RGBA", im.size, (43, 47, 58, 255))
    bg.alpha_composite(im)
    frames.append(bg.convert("RGB").resize((im.size[0] * 6, im.size[1] * 6), Image.NEAREST))
frames[0].save("car_turntable.gif", save_all=True, append_images=frames[1:], duration=50, loop=0)
print("car_turntable.gif", frames[0].size, len(frames), "кадров")
