class_name HeroAnimSprite
extends PixelSheetSprite
## Пиксельный герой (Мави): лист из манифеста. Рыцарские позы рисует `pixel-art/mavi-knight/build.js`.
## Режимы сцены: run — бег, combat — боевая стойка, idle — сидит, sleep — уснул.
## Разовые анимации: play_once("attack" | "hurt"), после них — снова текущий режим.

const MODE_TAGS := {"run": "run", "combat": "ready", "idle": "sit", "sleep": "sleep"}

var mode: String = "run"


func configure(width: float, height: float) -> void:
	load_sheet(ContentDB.hero_sheet_path())
	# лапы — на нижней кромке места героя (width × height), по центру, по сетке пикселей игры
	place_bottom_center(Rect2(Vector2.ZERO, Vector2(width, height)))
	play(str(MODE_TAGS.get(mode, "run")))


func set_mode(next_mode: String) -> void:
	if mode == next_mode:
		return
	mode = next_mode
	play(str(MODE_TAGS.get(mode, "run")))
