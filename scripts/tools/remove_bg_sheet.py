#!/usr/bin/env python3
"""Split a 2x2 icon sheet and remove checkerboard/dark neutral backgrounds."""

from __future__ import annotations

import sys
from collections import deque
from pathlib import Path

from PIL import Image


def is_background_pixel(r: int, g: int, b: int) -> bool:
	"""Checkerboard + near-neutral dark grays."""
	if abs(r - g) > 22 or abs(g - b) > 22:
		return False
	avg = (r + g + b) / 3.0
	if avg < 72:
		return True
	return 82 <= avg <= 175


def flood_remove_background(img: Image.Image) -> Image.Image:
	out = img.convert("RGBA")
	w, h = out.size
	px = out.load()
	seen: set[tuple[int, int]] = set()
	q: deque[tuple[int, int]] = deque()

	for x in range(w):
		for y in (0, h - 1):
			if is_background_pixel(*px[x, y][:3]):
				q.append((x, y))
	for y in range(h):
		for x in (0, w - 1):
			if is_background_pixel(*px[x, y][:3]):
				q.append((x, y))

	while q:
		x, y = q.popleft()
		if x < 0 or x >= w or y < 0 or y >= h:
			continue
		if (x, y) in seen:
			continue
		r, g, b, _a = px[x, y]
		if not is_background_pixel(r, g, b):
			continue
		seen.add((x, y))
		px[x, y] = (r, g, b, 0)
		q.extend(((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)))

	return out


def trim_transparent(img: Image.Image, pad: int = 2) -> Image.Image:
	bbox = img.getbbox()
	if bbox is None:
		return img
	x0, y0, x1, y1 = bbox
	x0 = max(0, x0 - pad)
	y0 = max(0, y0 - pad)
	x1 = min(img.width, x1 + pad)
	y1 = min(img.height, y1 + pad)
	return img.crop((x0, y0, x1, y1))


def process_sheet(src: Path, out_dir: Path, names: list[str]) -> None:
	img = Image.open(src)
	w, h = img.size
	hw, hh = w // 2, h // 2
	boxes = [(0, 0), (hw, 0), (0, hh), (hw, hh)]
	out_dir.mkdir(parents=True, exist_ok=True)

	for name, (x, y) in zip(names, boxes):
		crop = img.crop((x, y, x + hw, y + hh))
		cut = flood_remove_background(crop)
		cut = trim_transparent(cut)
		out_path = out_dir / f"{name}_nobg.png"
		cut.save(out_path)
		print(f"OK {out_path} ({cut.width}x{cut.height})")


def main() -> int:
	root = Path(__file__).resolve().parents[2]
	src = root / "assets" / "ui" / "icons_resources.png"
	out = root / "assets" / "ui" / "cutouts"
	names = ["res_stability", "res_focus", "res_gold", "res_ticket"]
	if len(sys.argv) > 1:
		src = Path(sys.argv[1])
	if len(sys.argv) > 2:
		out = Path(sys.argv[2])
	process_sheet(src, out, names)
	return 0


if __name__ == "__main__":
	raise SystemExit(main())
