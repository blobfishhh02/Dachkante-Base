extends Node3D
## Power-up-Plattformen und ihre Wirkung.
##
## Wer eine aktive Plattform betritt, bekommt das Power-up, das darueber schwebt. Danach laedt sie
## neu und bietet das naechste an. Im Mehrspieler entscheidet der Host, wer es bekommt; die Wirkung
## laeuft dann nur beim Sammler (Durchblick, Silent Aim und Fliegen betreffen nur die eigene Sicht).

const Player := preload("res://scripts/player.gd")
const Match := preload("res://scripts/match.gd")
const Weapons := preload("res://scripts/weapons.gd")
const Avatar := preload("res://scripts/avatar.gd")
const Sounds := preload("res://scripts/sounds.gd")
const PixelFont := preload("res://scripts/pixelfont.gd")
const PAD := preload("res://models/powerup_pad.glb")

const PINK := Color(1.0, 0.25, 0.55)
const CYAN := Color(0.3, 0.9, 0.95)
const KINDS := [
	{"key": "xray", "name": "X-RAY", "time": 10.0, "color": PINK},
	{"key": "silent", "name": "SILENT AIM", "time": 10.0, "color": CYAN},
	{"key": "flight", "name": "FLIGHT", "time": 15.0, "color": Color(0.75, 0.92, 1.0)},
]
const SILENT_KILLS := 2
const COOLDOWN := 20.0
const REACH := 1.9            # so nah an der Mitte zaehlt als draufstehen

var player: Player
var game: Match
var weapons: Weapons

var active := {}              # Schluessel -> Restzeit
var kills_left := 0           # Silent Aim: so viele Kills noch
var _pads: Array = []         # {at, taken, wait, node, gem, label}
var _claimed := -1.0          # Gast: kurz nicht erneut anfragen
var _paint := 0.0
var _overlay: StandardMaterial3D
var _time := 0.0


func _ready() -> void:
	weapons.powerups = self
	player.respawned.connect(clear)
	game.scored.connect(_on_kill)
	game.started.connect(_on_started)
	game.ended.connect(func(_reason):
		clear()
		_reset_pads())
	_overlay = StandardMaterial3D.new()
	_overlay.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_overlay.albedo_color = Color(1.0, 0.08, 0.1, 0.92)
	_overlay.no_depth_test = true
	_overlay.render_priority = 10


## Plattformen der Map aufbauen.
func use_map(spots: Array) -> void:
	clear()
	for pad in _pads:
		pad.node.queue_free()
	_pads.clear()
	for i in spots.size():
		var node: Node3D = PAD.instantiate()
		node.position = spots[i]
		add_child(node)
		var gem := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3.ONE * 0.6
		gem.mesh = box
		gem.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gem.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		node.add_child(gem)
		var label := Label3D.new()
		label.font = PixelFont.bold()
		label.font_size = 64
		label.pixel_size = 0.009
		label.outline_size = 16
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.position.y = 2.5
		node.add_child(label)
		_pads.append({"at": spots[i], "taken": 0, "wait": 0.0, "node": node, "gem": gem, "label": label})
		_show(i)


func kind_of(pad: int) -> int:
	return (pad + _pads[pad].taken) % KINDS.size()


func _show(i: int) -> void:
	var pad: Dictionary = _pads[i]
	var kind: Dictionary = KINDS[kind_of(i)]
	var ready: bool = pad.wait <= 0.0
	pad.gem.visible = ready
	var material := StandardMaterial3D.new()
	material.albedo_color = kind.color
	material.emission_enabled = true
	material.emission = kind.color
	material.emission_energy_multiplier = 1.6
	pad.gem.material_override = material
	pad.label.modulate = kind.color if ready else Color(1, 1, 1, 0.45)
	pad.label.text = kind.name if ready else str(ceili(pad.wait))


func has(key: String) -> bool:
	return active.has(key)


func grant(kind: int) -> void:
	var entry: Dictionary = KINDS[kind]
	active[entry.key] = entry.time
	if entry.key == "silent":
		kills_left = SILENT_KILLS
	elif entry.key == "flight":
		player.set_flying(true)
	Sounds.play(self, "powerup")


func clear() -> void:
	for key in active.keys():
		_end(key)


func _end(key: String) -> void:
	active.erase(key)
	if key == "flight":
		player.set_flying(false)
	elif key == "xray":
		_paint_enemies(null)


func _on_kill(_gain: int) -> void:
	if has("silent"):
		kills_left -= 1
		if kills_left <= 0:
			_end("silent")


func _process(delta: float) -> void:
	_time += delta
	_claimed -= delta
	for i in _pads.size():
		var pad: Dictionary = _pads[i]
		pad.gem.position.y = 1.45 + sin(_time * 2.5 + i) * 0.15
		pad.gem.rotation = Vector3(0.62, _time * 1.6 + i, 0.78)
		if pad.wait > 0.0:
			pad.wait -= delta
			_show(i)
		elif _standing_on(pad):
			_take(i)
	if not player.alive:
		clear()
		return
	for key in active.keys():
		active[key] -= delta
		if active[key] <= 0.0:
			_end(key)
	if has("xray"):
		_paint -= delta
		if _paint <= 0.0:      # regelmaessig, falls jemand dazukommt oder die Figur wechselt
			_paint = 0.25
			_paint_enemies(_overlay)


func _standing_on(pad: Dictionary) -> bool:
	if not player.alive or not player.controls:
		return false
	var d: Vector3 = player.global_position - pad.at
	return Vector2(d.x, d.z).length() < REACH and d.y > -0.3 and d.y < 2.6


func _take(i: int) -> void:
	if not game.online:
		grant(kind_of(i))
		_use_up(i)
	elif multiplayer.is_server():
		_give(i, 1)
	elif _claimed <= 0.0:
		_claimed = 0.5
		_claim.rpc_id(1, i)


func _use_up(i: int) -> void:
	_pads[i].taken += 1
	_pads[i].wait = COOLDOWN
	_show(i)


func _reset_pads() -> void:
	for i in _pads.size():
		_pads[i].taken = 0
		_pads[i].wait = 0.0
		_show(i)


@rpc("any_peer", "reliable")
func _claim(i: int) -> void:
	if multiplayer.is_server():
		_give(i, multiplayer.get_remote_sender_id())


func _give(i: int, peer: int) -> void:
	if i < 0 or i >= _pads.size() or _pads[i].wait > 0.0:
		return
	if not game.roster.has(peer) or game.roster[peer].hp <= 0:
		return
	if peer != 1 and (not game.avatars.has(peer)
			or game.avatars[peer].target_position.distance_to(_pads[i].at) > 8.0):
		return
	_taken.rpc(i, peer)


@rpc("authority", "call_local", "reliable")
func _taken(i: int, peer: int) -> void:
	if i >= _pads.size():
		return
	if peer == game.my_id():
		grant(kind_of(i))
	_use_up(i)


## Wer spaeter dazukommt, fragt den Stand der Plattformen ab.
func _on_started() -> void:
	clear()
	_reset_pads()
	if not multiplayer.is_server():
		_ask.rpc_id(1)


@rpc("any_peer", "reliable")
func _ask() -> void:
	if multiplayer.is_server():
		_state.rpc_id(multiplayer.get_remote_sender_id(),
				_pads.map(func(p): return [p.taken, maxf(0.0, p.wait)]))


@rpc("authority", "reliable")
func _state(values: Array) -> void:
	for i in mini(values.size(), _pads.size()):
		_pads[i].taken = values[i][0]
		_pads[i].wait = values[i][1]
		_show(i)


## Durchblick: alle Mitspieler rot, auch durch Waende. null nimmt die Farbe wieder weg.
func _paint_enemies(material: Material) -> void:
	for avatar: Avatar in game.avatars.values():
		for mesh: MeshInstance3D in avatar.find_children("*", "MeshInstance3D", true, false):
			mesh.material_overlay = material


## Silent Aim: der sichtbare Gegner, der dem Fadenkreuz am naechsten ist, oder Vector3.INF.
func silent_target() -> Vector3:
	var best := Vector3.INF
	if not has("silent"):
		return best
	var camera := player.camera
	var from := camera.global_position
	var forward := -camera.global_basis.z
	var smallest := INF
	for avatar: Avatar in game.avatars.values():
		if not avatar.alive:
			continue
		var at := avatar.global_position
		if not camera.is_position_in_frustum(at):
			continue
		var hit := weapons.trace(from, (at - from).normalized(), Weapons.RANGE)
		if not hit or hit.collider.get_meta("peer", 0) != avatar.peer:
			continue           # eine Wand ist dazwischen
		var angle := forward.angle_to(at - from)
		if angle < smallest:
			smallest = angle
			best = at
	return best
