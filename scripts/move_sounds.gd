extends Node
## Geraeusche der eigenen Bewegung. Schaut dem Spieler nur zu, aendert nichts an ihm.

const Player := preload("res://scripts/player.gd")
const Sounds := preload("res://scripts/sounds.gd")

const STEP_LENGTH := 2.7       # Meter je Schritt

var player: Player

var _wind: AudioStreamPlayer
var _slide: AudioStreamPlayer
var _walked := 0.0
var _grounded := true
var _fall := 0.0
var _last_state := 0
var _last_position := Vector3.ZERO


func _ready() -> void:
	process_physics_priority = 20     # nach dem Spieler
	_wind = _loop("wind")
	_slide = _loop("rutschen")
	player.trick.connect(_on_trick)


func _loop(kind: String) -> AudioStreamPlayer:
	var sound := AudioStreamPlayer.new()
	sound.stream = Sounds.get_loop(kind)
	sound.volume_db = -80.0
	add_child(sound)
	return sound


func _on_trick(trick_name: String, _points: int) -> void:
	match trick_name:
		"Double Jump": Sounds.play(self, "doppelsprung")
		"Super Jump": Sounds.play(self, "doppelsprung", null, 2.0)
		"Wall Jump", "Wall Kick", "Vault", "Ledge Swing": Sounds.play(self, "wandsprung")
		"Dash": Sounds.play(self, "dash")
		"Ground Pound": Sounds.play(self, "stampfer")


func _physics_process(delta: float) -> void:
	var moved := player.global_position - _last_position
	_last_position = player.global_position
	var active := player.alive and player.controls and moved.length() < 5.0   # Sprung = neu eingesetzt
	var speed := player.velocity.length() if active else 0.0
	var state: int = player.state
	var floored := player.is_on_floor()

	if active:
		if state != _last_state and (state == Player.State.SWING or state == Player.State.ZIP):
			Sounds.play(self, "haken")
		if floored and not _grounded and _fall > 7.0:
			Sounds.play(self, "landen", null, clampf((_fall - 18.0) * 0.3, -6.0, 3.0))
		elif _grounded and not floored and player.velocity.y > 4.0 and not player.flying:
			Sounds.play(self, "sprung")
		if (floored and state == Player.State.NORMAL) or state == Player.State.WALLRUN:
			_walked += Vector2(moved.x, moved.z).length()
			if _walked >= STEP_LENGTH:
				_walked = 0.0
				Sounds.play(self, "schritt")
		else:
			_walked = STEP_LENGTH * 0.6      # der erste Schritt nach der Landung kommt bald
	_grounded = floored
	_fall = maxf(0.0, -player.velocity.y)
	_last_state = state

	# Fahrtwind ab etwa 11 m/s, je schneller desto lauter und heller.
	var rush := clampf((speed - 11.0) / 30.0, 0.0, 1.0)
	_fade(_wind, rush * 0.9, delta)
	_wind.pitch_scale = 0.85 + rush * 0.5
	_fade(_slide, clampf(speed / 14.0, 0.0, 1.0) if active and state == Player.State.SLIDE else 0.0,
			delta)


func _fade(sound: AudioStreamPlayer, target: float, delta: float) -> void:
	var now := move_toward(db_to_linear(sound.volume_db) if sound.playing else 0.0, target, delta * 3.0)
	if now <= 0.001:
		sound.stop()
		return
	sound.volume_db = linear_to_db(now)
	if not sound.playing:
		sound.play()
