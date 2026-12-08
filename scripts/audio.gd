extends Node
class_name GameAudio

## Простой пул аудиоплееров: короткие SFX без наложения/обрывов.

const KEYS := ["hit", "shoot", "boom", "poof", "spawn", "deploy", "coin", "lose"]

var streams: Dictionary = {}
var players: Array = []
var next_i: int = 0
var enabled: bool = true

func _ready() -> void:
	for k in KEYS:
		var path := "res://assets/sfx/%s.wav" % String(k)
		if ResourceLoader.exists(path):
			streams[String(k)] = load(path)
	for i in 12:
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		players.append(p)

func play(key: String, volume_db: float = -10.0, pitch: float = 1.0) -> void:
	if not enabled or players.is_empty() or not streams.has(key):
		return
	var p: AudioStreamPlayer = players[next_i]
	next_i = (next_i + 1) % players.size()
	p.stream = streams[key]
	p.volume_db = volume_db
	p.pitch_scale = clampf(pitch, 0.6, 1.6)
	p.play()
