class_name PixelFx
extends RefCounted
## Пиксельный эффект: `fx/<имя>.png` + `.json` (свои эффекты pixelfx, исходники — `tools/pixelfx/src/fx/mavi/`,
## сборка — `node fx/tools/build_fx.mjs`). ×4 без сглаживания. Опорная точка эффекта (`meta.pixelfx.pivot`, в пикселях
## кадра) ставится в точку `at` (экранные координаты родителя). Разовый эффект удаляется сам, `loop` — крутится.
## Вместе со звуком: PixelFx.burst(host, "claw", pos) — эффект + `Sfx.play("claw")` (CLAUDE.md «Гибрид» п. 6).


static func play(host: Control, fx_name: String, at: Vector2, z: int = 300) -> PixelSheetSprite:
	var path := "res://fx/%s.png" % fx_name
	if host == null or not ResourceLoader.exists(path) or not PixelSheetSprite.has_sheet(path):
		return null
	var spr := PixelSheetSprite.new()
	if not spr.load_sheet(path):
		return null
	var fx: Dictionary = spr.meta.get("pixelfx", {})
	var pivot := Vector2(spr.frame_size) / 2.0
	var pv = fx.get("pivot", null)
	if typeof(pv) == TYPE_ARRAY and pv.size() == 2:
		pivot = Vector2(float(pv[0]), float(pv[1]))
	var pos := at - pivot * spr.pixel_scale
	spr.position = Vector2(roundf(pos.x / 4.0) * 4.0, roundf(pos.y / 4.0) * 4.0)
	spr.z_index = z
	host.add_child(spr)
	var tag := "play" if spr.has_tag("play") else ""
	if bool(fx.get("loop", false)):
		spr.play(tag)
	else:
		spr.once_finished.connect(spr.queue_free)
		spr.play_once(tag)
	return spr


static func burst(host: Control, fx_name: String, at: Vector2, sound: String = "", z: int = 300) -> PixelSheetSprite:
	var spr := play(host, fx_name, at, z)
	Sfx.play(sound if sound != "" else fx_name)
	return spr
