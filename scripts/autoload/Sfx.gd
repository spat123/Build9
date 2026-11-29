extends Node
## Звуки игры по имени: `Sfx.play("claw")` → `res://sfx/claw.wav` (делает earshot, рецепты — `sfx/recipes/`).
## Файла нет — тихо ничего не делаем (звуки дорисовываются позже, игра не должна падать).
## Правило CLAUDE.md «Гибрид» п. 6: одно событие игры — эффект pixelfx (PixelFx) + звук earshot в одном кадре.

const POOL_SIZE := 6

var _players: Array[AudioStreamPlayer] = []
var _cache: Dictionary = {}
var _next := 0


func _ready() -> void:
	for i in range(POOL_SIZE):
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)


func play(sound_name: String, volume_db: float = 0.0) -> void:
	if sound_name == "" or _players.is_empty():
		return
	var stream: AudioStream = _stream(sound_name)
	if stream == null:
		return
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = stream
	p.volume_db = volume_db
	p.play()


func _stream(sound_name: String) -> AudioStream:
	if _cache.has(sound_name):
		return _cache[sound_name]
	var path := "res://sfx/%s.wav" % sound_name
	var stream: AudioStream = load(path) as AudioStream if ResourceLoader.exists(path) else null
	_cache[sound_name] = stream
	return stream
