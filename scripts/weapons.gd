extends Node3D
## Inventar mit 4 Slots, Ego-Ansicht der Waffen, Schiessen, Zoom, Messer und Inspizieren.
## Alle Schuesse gehen ohne Streuung genau in die Bildschirmmitte.

signal hit(target: int, head: bool, tags: Array)

const Settings := preload("res://scripts/settings.gd")
const Player := preload("res://scripts/player.gd")
const Skins := preload("res://scripts/skins.gd")
const Characters := preload("res://scripts/characters.gd")
const Sounds := preload("res://scripts/sounds.gd")

enum { HOOK, PISTOL, SNIPER, KNIFE }

const NAMES := ["Hook", "Desert Eagle", "Sniper", "Knife"]
const DATA := {
	PISTOL: {"model": "pistole", "body": 55, "head": 55, "ammo": 7, "interval": 0.27, "reload": 1.8, "draw": 0.3,
		"pos": Vector3(0.18, -0.19, -0.45), "kick": 1.0},
	SNIPER: {"model": "sniper", "body": 100, "head": 100, "ammo": 5, "interval": 1.2, "reload": 2.6, "draw": 0.4,
		"pos": Vector3(0.21, -0.245, -0.36), "kick": 1.7},
	KNIFE: {"model": "messer", "body": 45, "head": 45, "ammo": 0, "interval": 0.5, "reload": 0.0, "draw": 0.3,
		"pos": Vector3(0.205, -0.185, -0.43), "kick": 0.0},
}
# Messerhaltungen: [Position der Faust, Richtung der Klinge, Richtung des Saegerueckens].
# Die Ruhehaltung passt zum Arm aus weapons.py.
const KNIFE_IDLE := [Vector3(0.205, -0.185, -0.43), Vector3(-0.94, 0.24, -0.24), Vector3(-0.23, -0.97, 0.0)]
const KNIFE_SHOW_A := [Vector3(0.22, -0.17, -0.5), Vector3(0.1, 0.98, -0.16), Vector3(0.77, 0.0, 0.64)]
const KNIFE_SHOW_B := [Vector3(0.2, -0.15, -0.5), Vector3(0.24, 0.95, -0.2), Vector3(-0.64, 0.0, 0.77)]
# Schlag: kurz ausholen, dann im Bogen in die rechte untere Ecke schwingen, die Klinge dreht dabei mit.
const KNIFE_SWING_UP := [Vector3(0.11, -0.01, -0.45), Vector3(-0.15, 0.95, -0.28), Vector3(-0.28, 0.23, 0.93)]
const KNIFE_SWING_HIGH := [Vector3(0.19, -0.04, -0.49), Vector3(-0.55, 0.72, -0.42), Vector3(-0.83, -0.42, 0.37)]
const KNIFE_SWING_MID := [Vector3(0.29, -0.12, -0.51), Vector3(-0.82, 0.27, -0.50), Vector3(-0.19, -0.96, -0.20)]
const KNIFE_SWING_LOW := [Vector3(0.39, -0.23, -0.48), Vector3(-0.75, -0.20, -0.63), Vector3(0.40, -0.89, -0.19)]
const KNIFE_SWING_END := [Vector3(0.52, -0.39, -0.44), Vector3(-0.55, -0.52, -0.65), Vector3(0.71, -0.71, -0.03)]
const KNIFE_BELOW := [Vector3(0.24, -0.56, -0.43), KNIFE_IDLE[1], KNIFE_IDLE[2]]
# Starker Stich: ausholen, zustossen.
const KNIFE_WIND_UP := [Vector3(0.27, -0.13, -0.36), Vector3(-0.3, 0.75, -0.58), Vector3(-0.9, -0.35, 0.1)]
const KNIFE_THRUST := [Vector3(0.05, -0.13, -0.66), Vector3(-0.3, 0.16, -0.94), Vector3(-0.4, -0.9, 0.0)]
const KNIFE_TILT := 0.65      # Klinge samt Faust mit der scharfen Seite nach vorne gekippt (Bogenmass)
const LEFT_HAND_REST := Vector3(-0.215, -0.255, -0.52)   # etwas hinter der Schlagbahn
# Nachladen: in diesem Anteil der Zeit erklingt welches Geraeusch.
const RELOAD_SOUNDS := {PISTOL: [[0.08, "mag_raus"], [0.62, "mag_rein"], [0.78, "schlitten"]],
	SNIPER: [[0.12, "sniper_mag_raus"], [0.6, "sniper_mag_rein"], [0.76, "kammer"]]}
# Haltung beim Nachladen [Position, Drehung]: nur etwas nach vorn und unten rechts am Rand,
# damit die Bildmitte frei bleibt.
const RELOAD_POSE := {PISTOL: [Vector3(0.24, -0.155, -0.5), Vector3(0.32, 0.45, 0.4)],
	SNIPER: [Vector3(0.36, -0.235, -0.44), Vector3(0.2, -0.02, 0.5)]}
const BOLT_AXIS := Vector3(0, 0.066, 0)     # Drehpunkt der Kammer im Sniper-Modell
const BOLT_TRAVEL := 0.072
const BOLT_LIFT := 0.6
const HEAVY_DAMAGE := 70
const BACKSTAB_DAMAGE := 100
const KNIFE_RANGE := 2.4
const RANGE := 500.0
const INSPECT_TIME := 3.6
const SCOPE_FOV := 22.0
const VIEW_SCALE := 0.4       # klein und nah an der Kamera, damit nichts in Waenden steckt
const WORLD_MASK := 1
const HITBOX_MASK := 8

var player: Player
var powerups: Node           # fuer Silent Aim
var slot := HOOK
var ammo := {PISTOL: 7, SNIPER: 5}
var scoped := false

var _models := {}
var _flash: MeshInstance3D
var _cooldown := 0.0
var _reload := 0.0
var _draw := 0.0
var _kick := 0.0
var _inspect := -1.0
var _slash := -1.0
var _heavy := false
var _scope_time := 0.0
var _air_turn := 0.0
var _last_yaw := 0.0
var _sway := Vector2.ZERO
var _parts := {}       # Slot -> bewegliche Teile des Modells
var _knife_left: Node3D


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	process_priority = 5      # nach der Kamera
	for index in DATA:
		var model: Node3D = load("res://models/weapons/%s.glb" % DATA[index].model).instantiate()
		model.visible = false
		add_child(model)
		for mesh in model.find_children("*", "MeshInstance3D", true, false):
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_models[index] = model
		var parts := {}
		for part in ["Schlitten", "Magazin", "Kammer", "Linke"]:
			parts[part] = model.find_child(part, true, false)
		_parts[index] = parts
		if index == PISTOL:
			parts.Linke.visible = false     # die linke Hand kommt nur zum Nachladen
	# Die linke Hand haengt nicht am Messer, sie bleibt unten links.
	_knife_left = _parts[KNIFE].Linke
	_models[KNIFE].remove_child(_knife_left)
	_knife_left.visible = false
	add_child(_knife_left)
	apply_skins()
	var flash_mesh := SphereMesh.new()
	flash_mesh.radius = 0.012
	flash_mesh.height = 0.024
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(1.0, 0.82, 0.35)
	flash_mesh.material = glow
	_flash = MeshInstance3D.new()
	_flash.mesh = flash_mesh
	_flash.visible = false
	add_child(_flash)
	player.respawned.connect(refill)


func apply_skins() -> void:
	for index in DATA:
		Skins.apply(_models[index], Settings.values[Skins.KEYS[index - 1]], index)
		Characters.apply_arm(_models[index], Settings.values.figur)
	Characters.apply_arm(_knife_left, Settings.values.figur)
	player.apply_character()


func refill() -> void:
	ammo = {PISTOL: DATA[PISTOL].ammo, SNIPER: DATA[SNIPER].ammo}
	_reload = 0.0
	_cooldown = 0.0


func select(index: int) -> void:
	if index == slot or index < HOOK or index > KNIFE:
		return
	slot = index
	_reload = 0.0
	_inspect = -1.0
	_slash = -1.0
	_draw = DATA[index].draw if DATA.has(index) else 0.0
	_cooldown = _draw
	scoped = false
	player.set_hook_equipped(index == HOOK)


func is_reloading() -> bool:
	return _reload > 0.0


## 0 = gerade angefangen, 1 = fertig.
func reload_progress() -> float:
	return clampf(1.0 - _reload / DATA[slot].reload, 0.0, 1.0) if _reload > 0.0 else 0.0


func inspecting() -> bool:
	return _inspect >= 0.0


func _physics_process(delta: float) -> void:
	if not player.controls:
		scoped = false
		return
	for i in 4:
		if Input.is_action_just_pressed("slot%d" % (i + 1)):
			select(i)
	_cooldown -= delta
	if _reload > 0.0:
		var before := reload_progress()
		_reload -= delta
		for entry in RELOAD_SOUNDS[slot]:
			if before < entry[0] and reload_progress() >= entry[0]:
				Sounds.play(self, entry[1])
		if _reload <= 0.0:
			ammo[slot] = DATA[slot].ammo

	# Drehung in der Luft mitzaehlen (fuer 360er).
	if player.is_on_floor():
		_air_turn = 0.0
	else:
		_air_turn = _air_turn * exp(-delta * 0.7) + wrapf(player.yaw - _last_yaw, -PI, PI)
	_last_yaw = player.yaw

	scoped = slot == SNIPER and Input.is_action_pressed("zielen") and _reload <= 0.0 and _draw <= 0.0
	_scope_time = _scope_time + delta if scoped else 0.0

	if slot == HOOK:
		return
	if Input.is_action_just_pressed("inspizieren") and _reload <= 0.0 and not scoped:
		_inspect = 0.0
	if Input.is_action_just_pressed("nachladen"):
		start_reload()
	if slot == KNIFE:
		if Input.is_action_pressed("feuer"):
			_stab(false)
		elif Input.is_action_pressed("zielen"):
			_stab(true)
	elif Input.is_action_just_pressed("feuer"):
		fire()


func start_reload() -> void:
	if not ammo.has(slot) or _reload > 0.0 or ammo[slot] >= DATA[slot].ammo or _draw > 0.0:
		return
	_reload = DATA[slot].reload
	_inspect = -1.0


func fire() -> bool:
	if _cooldown > 0.0 or _reload > 0.0:
		return false
	if ammo[slot] <= 0:
		Sounds.play(self, "leer")
		start_reload()
		return false
	ammo[slot] -= 1
	_cooldown = DATA[slot].interval
	_inspect = -1.0
	_kick = DATA[slot].kick
	var fx := Skins.Fx.driver(_models[slot])
	if fx:
		fx.fire()

	var camera := player.camera
	var from := camera.global_position
	var dir := -camera.global_basis.z
	if powerups:
		var target: Vector3 = powerups.silent_target()
		if target.is_finite():
			dir = (target - from).normalized()
	var result := trace(from, dir, RANGE)
	var end: Vector3 = result.position if result else from + dir * RANGE
	var muzzle := from + camera.global_basis * Vector3(0.0 if scoped else 0.09, -0.07, -0.45)
	_match_call("shot_fired", [slot, muzzle, end])
	if result and result.collider.has_meta("peer"):
		var head: bool = result.collider.get_meta("head") or _head_behind(result, from, dir)
		hit.emit(result.collider.get_meta("peer"), head, tags(head))
	elif result and result.collider.has_meta("ziel"):
		result.collider.get_meta("ziel").call()
	if ammo[slot] == 0:
		start_reload.call_deferred()
	return true


## Strahl gegen die Stadt und die Trefferzonen der Mitspieler.
func trace(from: Vector3, dir: Vector3, length: float) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, from + dir * length, WORLD_MASK | HITBOX_MASK,
		[player.get_rid()])
	query.collide_with_areas = true
	return get_world_3d().direct_space_state.intersect_ray(query)


## Haelt der Gegner Arm oder Waffe vors Gesicht, zaehlt ein Schuss auf den Kopf trotzdem als Kopftreffer.
func _head_behind(hit_result: Dictionary, from: Vector3, dir: Vector3) -> bool:
	if not hit_result.collider.get_meta("limb", false):
		return false
	var query := PhysicsRayQueryParameters3D.create(from, hit_result.position + dir * 0.7, WORLD_MASK | HITBOX_MASK,
		[player.get_rid()])
	query.collide_with_areas = true
	for i in 4:
		var next := get_world_3d().direct_space_state.intersect_ray(query)
		if not next or next.collider.get_meta("peer", 0) != hit_result.collider.get_meta("peer"):
			return false
		if not next.collider.get_meta("limb"):
			return next.collider.get_meta("head")
		query.exclude = query.exclude + [next.rid]
	return false


## Besondere Umstaende eines Treffers, fuer die Kill-Anzeige.
func tags(head: bool) -> Array:
	var result := []
	if head:
		result.append("Headshot")
	if not player.is_on_floor():
		result.append("Airborne")
		if absf(_air_turn) > TAU * 0.92:
			result.append("360")
	if slot == SNIPER:
		if not scoped:
			result.append("No-Scope")
		elif _scope_time < 0.35:
			result.append("Quickscope")
	return result


func _stab(heavy: bool) -> void:
	if _cooldown > 0.0:
		return
	_cooldown = 1.0 if heavy else DATA[KNIFE].interval
	_heavy = heavy
	_slash = 0.0
	_inspect = -1.0
	var fx := Skins.Fx.driver(_models[KNIFE])
	if fx:
		fx.fire()
	Sounds.play(self, "messer")
	var camera := player.camera
	var from := camera.global_position
	# Ein paar Strahlen nebeneinander, damit die Klinge nicht haarscharf zielen muss.
	for offset: float in [0.0, -0.18, 0.18]:
		var dir := (-camera.global_basis.z + camera.global_basis.x * offset).normalized()
		var result := trace(from, dir, KNIFE_RANGE)
		if result and result.collider.has_meta("peer"):
			var back: bool = result.collider.get_parent().is_behind(player.global_position)
			var info := tags(false)
			if back:
				info.append("Backstab")
			elif heavy:
				info.append("Stab")
			hit.emit(result.collider.get_meta("peer"), false, info)
			return
		elif result and result.collider.has_meta("ziel"):
			result.collider.get_meta("ziel").call()
			return


## Schaden, den ein Treffer anrichtet (entscheidet der Host).
static func damage(weapon: int, head: bool, info: Array) -> int:
	if weapon == KNIFE:
		return BACKSTAB_DAMAGE if "Backstab" in info else (HEAVY_DAMAGE if "Stab" in info else DATA[KNIFE].body)
	return DATA[weapon].head if head else DATA[weapon].body


func _match_call(method: String, args: Array) -> void:
	var game := get_parent().get_node_or_null("Match")
	if game:
		game.callv(method, args)


# ------------------------------------------------------------ Darstellung

func _process(delta: float) -> void:
	global_transform = player.camera.global_transform
	_draw = maxf(0.0, _draw - delta)
	_kick = move_toward(_kick, 0.0, delta * (2.0 + _kick * 6.0))
	if _inspect >= 0.0:
		_inspect += delta
		if _inspect > INSPECT_TIME:
			_inspect = -1.0
	if _slash >= 0.0:
		_slash += delta / (0.75 if _heavy else 0.8)
		if _slash > 1.0:
			_slash = -1.0
	if scoped:
		player.camera.fov = SCOPE_FOV
	for index in _models:
		_models[index].visible = index == slot and player.controls and not scoped
	var fx: Skins.Fx.Driver = Skins.Fx.driver(_models[slot]) if DATA.has(slot) else null
	if fx and ammo.has(slot):
		fx.ammo = float(ammo[slot]) / DATA[slot].ammo
	# Manche Skins bringen ihr eigenes Muendungsfeuer mit.
	_flash.visible = DATA.has(slot) and slot != KNIFE and _kick > DATA[slot].kick * 0.75 and not scoped \
			and not (fx and fx.flash)
	_knife_left.visible = slot == KNIFE and player.controls
	if slot == KNIFE:
		_animate_knife(_models[slot], delta)
	elif DATA.has(slot):
		_animate(_models[slot], delta)
	if fx and slot == KNIFE:
		_swing_fx(fx, delta)


## Eigene Schlagspur des Messer-Skins, solange die Klinge durchs Bild zieht.
func _swing_fx(fx: Skins.Fx.Driver, delta: float) -> void:
	var from := 0.24 if _heavy else 0.14
	var until := 0.5 if _heavy else 0.46
	if _slash < from or _slash > until or not player.controls:
		return
	var model: Node3D = _models[KNIFE]
	var blade: Transform3D = model.transform * (model.find_child("Waffe", true, false) as Node3D).transform
	fx.set_script_ref.swing(fx, fx.number, self, _beside_center(blade * fx.tip), _beside_center(blade * fx.hilt), delta)


## Die Spur bleibt rechts neben dem Fadenkreuz, auch wenn die Klinge selbst durch die Mitte zieht.
static func _beside_center(point: Vector3) -> Vector3:
	point.x = maxf(point.x, -point.z * 0.14)
	return point


func _animate(model: Node3D, delta: float) -> void:
	var data: Dictionary = DATA[slot]
	var pos: Vector3 = data.pos
	var rot := Vector3.ZERO
	# Ziehen: von unten ins Bild.
	var draw: float = _draw / data.draw
	pos.y -= draw * draw * 0.22
	rot.x -= draw * 0.9
	# Rueckstoss (nur optisch, die Zielrichtung bleibt).
	pos.z += _kick * 0.055
	rot.x += _kick * 0.16
	var bolt := 0.0      # 0 = zu, 1 = Verschluss ganz hinten
	if _reload > 0.0:
		var t := reload_progress()
		# Waffe leicht vorschieben und kippen, damit man das Magazin sieht.
		var tilt := smoothstep(0.0, 0.14, t) * (1.0 - smoothstep(0.86, 1.0, t))
		pos = pos.lerp(RELOAD_POSE[slot][0], tilt)
		rot += RELOAD_POSE[slot][1] * tilt
		# Kurzer Ruck, wenn das neue Magazin einrastet.
		pos.y += sin(clampf((t - 0.6) / 0.1, 0.0, 1.0) * PI) * 0.022
		bolt = sin(clampf((t - 0.76) / 0.18, 0.0, 1.0) * PI)
	# Sniper: Kammern nach dem Schuss.
	if slot == SNIPER and _reload <= 0.0 and _cooldown > 0.2 and _cooldown < 0.95:
		bolt = sin((_cooldown - 0.2) / 0.75 * PI)
		rot.z += bolt * 0.22
		pos.z += bolt * 0.02
	_move_parts(bolt)
	if _inspect >= 0.0:
		var t := _inspect / INSPECT_TIME
		var show := smoothstep(0.0, 0.14, t) * (1.0 - smoothstep(0.86, 1.0, t))
		pos = pos.lerp(Vector3(0.07, -0.09, -0.34 if slot != SNIPER else -0.52), show)
		# Erst die linke Seite zeigen, dann die rechte.
		rot.y += lerpf(1.15, -0.75, smoothstep(0.38, 0.62, t)) * show
		rot.z += (0.35 - 0.7 * smoothstep(0.38, 0.62, t)) * show
		rot.x += 0.2 * show
	_sway = _sway.lerp(Vector2.ZERO, minf(1.0, delta * 8.0))
	model.position = pos * VIEW_SCALE
	model.basis = Basis.from_euler(rot).scaled(Vector3.ONE * VIEW_SCALE)
	var muzzle: float = 0.96 if slot == SNIPER else 0.26
	_flash.position = model.position + model.basis * Vector3(0, 0.06, -muzzle)


static func _pose(key: Array) -> Transform3D:
	var forward: Vector3 = key[1].normalized()
	var spine: Vector3 = key[2]
	spine = (spine - forward * spine.dot(forward)).normalized()
	return Transform3D(Basis(spine.cross(-forward), spine, -forward), key[0])


## Haltung zum Zeitpunkt t aus Schluesselbildern [[Zeit, Haltung], ...].
static func _keyframes(keys: Array, t: float) -> Transform3D:
	for i in range(1, keys.size()):
		if t <= keys[i][0]:
			# Mit "true" markierte Abschnitte laufen gleichmaessig durch, ohne abzubremsen.
			var w := inverse_lerp(keys[i - 1][0], keys[i][0], t) if keys[i].size() > 2 \
					else smoothstep(keys[i - 1][0], keys[i][0], t)
			return _pose(keys[i - 1][1]).interpolate_with(_pose(keys[i][1]), w)
	return _pose(keys[-1][1])


func _animate_knife(model: Node3D, delta: float) -> void:
	var pose := _pose(KNIFE_IDLE)
	var left := LEFT_HAND_REST
	var time := Time.get_ticks_msec() * 0.001
	if _inspect >= 0.0:
		var t := _inspect / INSPECT_TIME
		pose = _keyframes([[0.0, KNIFE_IDLE], [0.15, KNIFE_SHOW_A], [0.42, KNIFE_SHOW_A], [0.56, KNIFE_SHOW_B],
				[0.76, KNIFE_SHOW_B], [0.86, KNIFE_SHOW_A], [1.0, KNIFE_IDLE]], t)
		# Beim Betrachten leicht hin und her kippen, damit das Licht ueber die Klinge laeuft.
		var held := smoothstep(0.15, 0.22, t) * (1.0 - smoothstep(0.78, 0.86, t))
		pose.basis = Basis(Vector3.RIGHT, sin(t * 26.0) * 0.07 * held) * pose.basis
		left += Vector3(-0.08, -0.22, 0.05) * smoothstep(0.0, 0.14, t) * (1.0 - smoothstep(0.86, 1.0, t))
	elif _slash >= 0.0:
		if _heavy:
			pose = _keyframes([[0.0, KNIFE_IDLE], [0.24, KNIFE_WIND_UP], [0.42, KNIFE_THRUST],
					[0.62, KNIFE_THRUST], [1.0, KNIFE_IDLE]], _slash)
		else:
			pose = _keyframes([[0.0, KNIFE_IDLE], [0.14, KNIFE_SWING_UP], [0.2, KNIFE_SWING_HIGH, true],
					[0.27, KNIFE_SWING_MID, true], [0.34, KNIFE_SWING_LOW, true], [0.43, KNIFE_SWING_END, true],
					[0.64, KNIFE_BELOW], [1.0, KNIFE_IDLE]], _slash)
		if _heavy:
			left += Vector3(-0.06, -0.1, 0.03) * sin(_slash * PI)
	# Beim Ansehen faellt die Kippung weg, dort zeigen die Haltungen die Seiten selbst.
	var tilt := KNIFE_TILT
	if _inspect >= 0.0:
		var t := _inspect / INSPECT_TIME
		tilt *= 1.0 - smoothstep(0.0, 0.15, t) * (1.0 - smoothstep(0.86, 1.0, t))
	for part in ["Waffe", "Faust"]:
		(model.find_child(part, true, false) as Node3D).rotation.z = -tilt
	var pos := pose.origin
	# Ruhiges Atmen.
	pos.y += sin(time * 1.7) * 0.0035
	left.y += sin(time * 1.7 + 0.8) * 0.0045
	var draw: float = _draw / DATA[KNIFE].draw
	pos.y -= draw * draw * 0.22
	left.y -= draw * draw * 0.18
	var basis := Basis(Vector3.RIGHT, -draw * 0.9) * pose.basis
	_sway = _sway.lerp(Vector2.ZERO, minf(1.0, delta * 8.0))
	model.position = pos * VIEW_SCALE
	model.basis = basis.scaled(Vector3.ONE * VIEW_SCALE)
	_knife_left.position = left * VIEW_SCALE
	_knife_left.basis = Basis.from_euler(Vector3(-draw * 0.5, 0, 0)).scaled(Vector3.ONE * VIEW_SCALE)


## Magazin, Verschluss und linke Hand waehrend des Nachladens bewegen.
func _move_parts(bolt: float) -> void:
	var parts: Dictionary = _parts[slot]
	var t := reload_progress()
	var hand := Vector3.ZERO
	var magazine := Vector3.ZERO
	var reloading := _reload > 0.0
	# Richtung, in der das Magazin aus der Waffe gleitet.
	var down := Vector3(0, -0.96, 0.27) if slot == PISTOL else Vector3(0, -1, 0)
	if slot == PISTOL:
		# Altes Magazin faellt, die linke Hand bringt ein neues von unten.
		if t < 0.34:
			magazine = down * pow(clampf((t - 0.06) / 0.24, 0.0, 1.0), 2.0) * 0.6
		else:
			magazine = down * (1.0 - smoothstep(0.4, 0.62, t)) * 0.4 + down * (1.0 - smoothstep(0.58, 0.66, t)) * 0.03
		hand = magazine + Vector3(-0.25, -0.2, 0.0) * (1.0 - smoothstep(0.3, 0.5, t) + smoothstep(0.66, 0.82, t))
		parts.Magazin.visible = not reloading or t < 0.3 or t > 0.36
		parts.Linke.visible = reloading and t > 0.3 and t < 0.84
		# Leer geschossen bleibt der Schlitten hinten.
		if ammo[PISTOL] == 0 and (not reloading or t < 0.76):
			bolt = 1.0
		bolt = maxf(bolt, clampf(_kick * 1.6, 0.0, 1.0))
		parts.Schlitten.position.z = bolt * 0.055
	else:
		# Die linke Hand holt das Magazin, taucht ab und setzt ein neues ein.
		var at_magazine := Vector3(0, -0.112, 0.25)
		var out := smoothstep(0.14, 0.3, t) * (1.0 - smoothstep(0.42, 0.6, t))
		magazine = down * out * 0.45
		hand = at_magazine * (smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(0.64, 0.8, t))) + magazine
		parts.Magazin.visible = not reloading or t < 0.3 or t > 0.42
		# Erst den Stengel hochdrehen, dann die Kammer gerade nach hinten ziehen.
		parts.Kammer.position = BOLT_AXIS + Vector3(0, 0, BOLT_TRAVEL * smoothstep(0.3, 1.0, bolt))
		parts.Kammer.rotation.z = BOLT_LIFT * smoothstep(0.0, 0.35, bolt)
	parts.Magazin.position = magazine if reloading else Vector3.ZERO
	parts.Linke.position = hand if reloading else Vector3.ZERO
