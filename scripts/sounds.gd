extends RefCounted
## Die Geraeusche des Spiels: kurze, zurueckhaltende Aufnahmen aus res://sounds/.

const Settings := preload("res://scripts/settings.gd")

# Regler im Menue "Sound": welche Geraeusche zu welchem gehoeren.
const GROUPS := {
	"volume_weapons": ["pistole", "sniper", "messer", "leer", "mag_raus", "mag_rein", "schlitten",
		"sniper_mag_raus", "sniper_mag_rein", "kammer"],
	"volume_hits": ["treffer", "kill", "zerplatzen"],
	"volume_rewards": ["combo", "powerup"],
	"volume_movement": ["schritt", "sprung", "doppelsprung", "landen", "haken", "dash", "wandsprung", "stampfer",
			"wind", "rutschen"],
}

# Art -> Fassungen. Die Dateien liegen in res://sounds/, Herkunft in sounds/QUELLEN.md. Lautstaerke
# und Zuschnitt stecken schon in den Dateien.
const KINDS := {
	"pistole": 1, "sniper": 1, "messer": 1, "leer": 1, "mag_raus": 1, "mag_rein": 1, "schlitten": 1,
	"sniper_mag_raus": 1, "sniper_mag_rein": 1, "kammer": 1,
	"treffer": 2, "kill": 1, "combo": 1, "zerplatzen": 1, "powerup": 1,
	"schritt": 3, "sprung": 1, "doppelsprung": 1, "landen": 1, "dash": 1, "wandsprung": 1, "stampfer": 1,
}

static var _cache := {}


## Alle Geraeusche einmal laden, damit der erste Schuss nicht ruckelt.
static func warm_up() -> void:
	for kind in KINDS:
		for i in KINDS[kind]:
			get_stream(kind, i)
	get_loop("rutschen")


static func get_stream(kind: String, variant := 0) -> AudioStreamWAV:
	var file := kind + (str(variant) if KINDS[kind] > 1 else "")
	if not _cache.has(file):
		_cache[file] = load("res://sounds/%s.wav" % file)
	return _cache[file]


## Endlos laufende Geraeusche (Rutschen).
static func get_loop(kind: String) -> AudioStreamWAV:
	if not _cache.has(kind):
		var stream: AudioStreamWAV = load("res://sounds/%s.wav" % kind).duplicate()
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = int(stream.get_length() * stream.mix_rate)
		_cache[kind] = stream
	return _cache[kind]


## Eingestellte Lautstaerke eines Geraeuschs, 0 bis 1.
static func volume(kind: String) -> float:
	var result: float = Settings.values.volume / 100.0
	for key: String in GROUPS:
		if kind in GROUPS[key]:
			result *= Settings.values[key] / 100.0
	return clampf(result, 0.0, 1.0)


## Gibt den Abspieler zurueck, oder null, wenn das Geraeusch stumm gestellt ist.
static func play(parent: Node, kind: String, position: Variant = null, volume_db := 0.0) -> Node:
	var level := volume(kind)
	if level <= 0.0:
		return null
	var player: Node
	if position == null:
		player = AudioStreamPlayer.new()
		player.volume_db = -3.0 + volume_db
	else:
		player = AudioStreamPlayer3D.new()
		player.volume_db = volume_db
		player.unit_size = 14.0
		player.max_distance = 260.0
	player.volume_db += linear_to_db(level)
	player.stream = get_stream(kind, randi() % int(KINDS[kind]))
	player.pitch_scale = randf_range(0.96, 1.04)
	player.finished.connect(player.queue_free)
	parent.add_child(player)
	if position != null:
		player.global_position = position
	player.play()
	return player
