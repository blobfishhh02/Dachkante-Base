extends Node3D
## Uebungsmodus: Tafel am Uhrenturm, mit der man Zielscheiben und Flugringe ein- und ausschaltet.
## Anvisieren und klicken. Im Hauptmenue und im Mehrspieler ist alles weg.

const Player := preload("res://scripts/player.gd")
const Weapons := preload("res://scripts/weapons.gd")
const Match := preload("res://scripts/match.gd")
const Menu := preload("res://scripts/menu.gd")
const PixelFont := preload("res://scripts/pixelfont.gd")
const Sounds := preload("res://scripts/sounds.gd")

const INK := Color(0.05, 0.06, 0.1)
const PINK := Color(1.0, 0.25, 0.55)
const CYAN := Color(0.3, 0.9, 0.95)
const BUTTON_LAYER := 16
const BUTTON_RANGE := 60.0
const RING_RADIUS := 3.0
const RING_COUNT := 10
const TARGET_COUNT := 9
const TARGET_BACK := 3.0       # Sekunden, bis eine getroffene Scheibe wieder da ist

var player: Player
var weapons: Weapons
var game: Match
var menu: Menu
var map: Dictionary = preload("res://scripts/maps.gd").LIST[0].training   # siehe maps.gd

var targets_on := false
var rings_on := false
var hits := 0
var next_ring := 0
var rounds := 0
var best_time := 0.0
var rings: Array[Vector3] = []  # Kurs in Flugreihenfolge, beim Einschalten neu gewuerfelt

var _time := 0.0               # laufende Runde, ab dem ersten Ring
var _last := Vector3.ZERO
var _board: Node3D
var _buttons := {}             # "ziele" / "ringe" -> {area, face, frame, label}
var _info: Label3D
var _rings: Array[MeshInstance3D] = []
var _numbers: Array[Label3D] = []
var _targets: Array = []       # [Area3D, Wartezeit]
var _ring_materials := {}
var _random := RandomNumberGenerator.new()


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	process_physics_priority = -5      # vor dem Spieler, damit ein Klick auf die Tafel nicht schwingt
	process_mode = Node.PROCESS_MODE_ALWAYS    # sonst bliebe die Tafel im Hauptmenue stehen
	for entry in [["jetzt", PINK, 1.0], ["spaeter", CYAN, 0.35]]:
		var material := _flat(Color(entry[1], entry[2]))
		material.emission_enabled = true
		material.emission = entry[1]
		material.emission_energy_multiplier = 0.6 * entry[2]
		_ring_materials[entry[0]] = material
	_build_board()
	_build_rings()
	_build_targets()
	player.respawned.connect(_restart_course)
	_refresh()


func active() -> bool:
	return menu.practicing and not game.online


func _flat(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	if color.a < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return material


func _box(parent: Node3D, size: Vector3, at: Vector3, color: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = _flat(color)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	parent.add_child(node)
	return node


func _text(parent: Node3D, text: String, size: int, at: Vector3, color := Color.WHITE, bold := false) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font = PixelFont.bold() if bold else PixelFont.regular()
	label.font_size = size
	label.outline_size = 0
	label.pixel_size = 0.01
	label.modulate = color
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	label.position = at
	parent.add_child(label)
	return label


func _build_board() -> void:
	var board := Node3D.new()
	board.position = map.board
	board.scale = Vector3.ONE * map.board_scale
	add_child(board)
	_board = board
	_box(board, Vector3(8.4, 4.8, 0.2), Vector3(0, 0, -0.14), PINK)
	_box(board, Vector3(8.1, 4.5, 0.22), Vector3(0, 0, -0.1), INK)
	for x in [-3.0, 3.0]:
		_box(board, Vector3(0.2, 0.2, 1.4), Vector3(x, 1.5, -0.8), INK)
		_box(board, Vector3(0.2, 0.2, 1.4), Vector3(x, -1.5, -0.8), INK)
	_text(board, "ÜBUNGSPLATZ", 100, Vector3(0, 1.55, 0.04), Color.WHITE, true)
	_info = _text(board, "", 40, Vector3(0, -1.55, 0.04), CYAN)
	_info.line_spacing = 10
	for entry in [["ziele", -1.95], ["ringe", 1.95]]:
		var at := Vector3(entry[1], -0.05, 0.04)
		var frame := _box(board, Vector3(3.74, 1.64, 0.04), at - Vector3(0, 0, 0.02), CYAN)
		var face := _box(board, Vector3(3.56, 1.46, 0.08), at, INK)
		var label := _text(board, "", 40, at + Vector3(0, 0, 0.07))
		var area := Area3D.new()
		area.collision_layer = BUTTON_LAYER
		area.collision_mask = 0
		area.monitoring = false
		area.set_meta("knopf", entry[0])
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(3.7, 1.6, 0.2)
		shape.shape = box
		area.add_child(shape)
		area.position = at + Vector3(0, 0, 0.05)
		board.add_child(area)
		_buttons[entry[0]] = {"area": area, "face": face, "frame": frame, "label": label}


## Jeder Ring steht quer zur Strecke vom vorigen zum naechsten.
func ring_normal(index: int) -> Vector3:
	var before: Vector3 = rings[index - 1] if index > 0 else map.course_start
	var after: Vector3 = rings[(index + 1) % rings.size()]
	return (after - before).normalized()


func _build_rings() -> void:
	rings.assign(map.course)
	for i in RING_COUNT:
		var torus := TorusMesh.new()
		torus.inner_radius = RING_RADIUS - 0.25
		torus.outer_radius = RING_RADIUS
		var ring := MeshInstance3D.new()
		ring.mesh = torus
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ring)
		_rings.append(ring)
		var number := _text(self, str(i + 1), 120, Vector3.ZERO, Color.WHITE, true)
		number.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_numbers.append(number)
	_place_rings()


func _place_rings() -> void:
	for i in _rings.size():
		_rings[i].position = rings[i]
		# Der Torus liegt flach, seine Achse (Y) soll in Flugrichtung zeigen.
		_rings[i].quaternion = Quaternion(Vector3.UP, ring_normal(i))
		_numbers[i].position = rings[i]


## Kein Haus oder anderes Hindernis in diesem Umkreis?
func _free(at: Vector3, radius: float) -> bool:
	var ball := SphereShape3D.new()
	ball.radius = radius
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = ball
	query.transform.origin = at
	query.collision_mask = 1
	query.exclude = [player.get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


## Freie Sichtlinie. So landet auch nichts im Inneren eines Hauses.
func _sees(from: Vector3, to: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from, to, 1, [player.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


## Andere Map: Tafel umhaengen, alles ausschalten.
func use_map(training: Dictionary) -> void:
	map = training
	_board.position = map.board
	_board.scale = Vector3.ONE * map.board_scale
	targets_on = false
	rings_on = false
	hits = 0
	rounds = 0
	best_time = 0.0
	rings.assign(map.course)
	_place_rings()
	for target in _targets:
		target[1] = 0.0
	_restart_course()


## Ein neuer Kurs: jeder Ring ein Stueck vom vorigen entfernt und von dort aus zu sehen.
func _random_course() -> Array[Vector3]:
	for attempt in 30:
		var course: Array[Vector3] = []
		var last: Vector3 = map.course_start
		var area: float = map.ring_area
		for tries in 600:
			var at := Vector3(_random.randf_range(-area, area), _random.randf_range(map.ring_low, map.ring_high),
					_random.randf_range(-area, area))
			var step := at.distance_to(last)
			if step < 14.0 or step > 30.0 or absf(at.y - last.y) > 8.0:
				continue
			if course.any(func(other): return at.distance_to(other) < 12.0):
				continue
			# Nicht gleich wieder zurueck, sonst muesste man auf der Stelle wenden.
			if course:
				var before: Vector3 = course[-2] if course.size() > 1 else map.course_start
				if (last - before).normalized().dot((at - last).normalized()) < -0.2:
					continue
			if not _free(at, RING_RADIUS + 0.5) or not _sees(last, at):
				continue
			course.append(at)
			last = at
			if course.size() == RING_COUNT:
				return course
	var fixed: Array[Vector3] = []
	fixed.assign(map.course)
	return fixed


## Zielscheibe an eine neue freie Stelle setzen, mit Blick zu einem Punkt auf dem Platz.
func _place_target(index: int) -> void:
	var area: Area3D = _targets[index][0]
	for tries in 300:
		var view: Vector3 = map.target_view + Vector3(_random.randf_range(-12, 12), 0, _random.randf_range(-7, 7))
		var at := Vector3(_random.randf_range(-30, 30), _random.randf_range(map.target_low, map.target_high),
				_random.randf_range(-30, 26))
		if at.distance_to(view) < 9.0 or at.distance_to(map.board) < 9.0:
			continue
		var crowded := false
		for other in _targets:
			if other[0] != area and other[0].position.distance_to(at) < 6.0:
				crowded = true
		if crowded or not _free(at, 1.2) or not _sees(view, at):
			continue
		area.position = at
		area.look_at(Vector3(view.x, at.y, view.z), Vector3.UP, true)
		return


func _build_targets() -> void:
	for n in TARGET_COUNT:
		var area := Area3D.new()
		area.collision_layer = 0
		area.collision_mask = 0
		area.monitoring = false
		add_child(area)
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(1.5, 1.5, 0.25)
		shape.shape = box
		area.add_child(shape)
		for i in 3:
			var disc := CylinderMesh.new()
			disc.top_radius = [0.75, 0.5, 0.22][i]
			disc.bottom_radius = disc.top_radius
			disc.height = 0.1 + i * 0.03
			disc.material = _flat([PINK, Color.WHITE, PINK][i])
			var mesh := MeshInstance3D.new()
			mesh.mesh = disc
			mesh.rotation.x = PI / 2
			area.add_child(mesh)
		var index := _targets.size()
		area.set_meta("ziel", func(): _target_hit(index))
		_targets.append([area, 0.0])


func _target_hit(index: int) -> void:
	_targets[index][1] = TARGET_BACK
	hits += 1
	game.hit_confirmed.emit(false)
	Sounds.play(self, "treffer")
	_refresh()


## Ein- oder ausschalten, "name" ist "ziele" oder "ringe".
func toggle(name_of: String) -> void:
	if name_of == "ziele":
		targets_on = not targets_on
		hits = 0
		for i in _targets.size():
			_targets[i][1] = 0.0
			if targets_on:
				_place_target(i)
	else:
		rings_on = not rings_on
		rounds = 0
		best_time = 0.0
		if rings_on:
			rings = _random_course()
			_place_rings()
		_restart_course()
	Sounds.play(self, "combo")
	_refresh()


func _restart_course() -> void:
	next_ring = 0
	_time = 0.0
	_refresh()


func _refresh() -> void:
	for key in _buttons:
		var on := targets_on if key == "ziele" else rings_on
		var button: Dictionary = _buttons[key]
		button.label.text = "%s\n%s" % ["ZIELSCHEIBEN" if key == "ziele" else "FLUGRINGE", "AN" if on else "AUS"]
		button.face.mesh.material.albedo_color = Color(0.85, 0.18, 0.45) if on else Color(0.13, 0.14, 0.2)
	var lines: Array[String] = []
	if targets_on:
		lines.append("Treffer: %d" % hits)
	if rings_on:
		var best := "  ·  Bestzeit %.1f s" % best_time if best_time > 0.0 else ""
		lines.append("Ring %d/%d  ·  Runden %d%s" % [next_ring + 1, rings.size(), rounds, best])
	_info.text = "\n".join(lines) if lines else "Anvisieren und klicken"
	for i in _rings.size():
		_rings[i].material_override = _ring_materials["jetzt" if i == next_ring else "spaeter"]
		_numbers[i].modulate = PINK if i == next_ring else Color(CYAN, 0.6)


## Name des Knopfs in der Bildschirmmitte, "" wenn keiner.
func aimed_button() -> String:
	var camera := player.camera
	var from := camera.global_position
	var query := PhysicsRayQueryParameters3D.create(from, from - camera.global_basis.z * BUTTON_RANGE,
		1 | BUTTON_LAYER, [player.get_rid()])
	query.collide_with_areas = true
	var result := get_world_3d().direct_space_state.intersect_ray(query)
	return str(result.collider.get_meta("knopf", "")) if result else ""


func _physics_process(delta: float) -> void:
	var on := active()
	visible = on
	if get_tree().paused:
		delta = 0.0      # im Pausenmenue stehen die Uhren
	for key in _buttons:
		_buttons[key].area.collision_layer = BUTTON_LAYER if on else 0
	for i in _rings.size():
		_rings[i].visible = rings_on
		_numbers[i].visible = rings_on
	for i in _targets.size():
		var target: Array = _targets[i]
		if target[1] > 0.0 and target[1] <= delta:
			_place_target(i)
		target[1] = maxf(0.0, target[1] - delta)
		var up: bool = on and targets_on and target[1] == 0.0
		target[0].visible = up
		target[0].collision_layer = Weapons.HITBOX_MASK if up else 0

	var aimed := aimed_button() if on and player.controls else ""
	player.hook_blocked = aimed != ""
	for key in _buttons:
		_buttons[key].frame.visible = key == aimed
	if aimed != "" and (Input.is_action_just_pressed("haken") or Input.is_action_just_pressed("feuer")):
		toggle(aimed)

	var at := player.global_position
	if on and rings_on:
		if next_ring > 0:
			_time += delta
		if _passed(_last, at, next_ring):
			_advance()
	_last = at


## Ist die Strecke dieses Schritts durch den Ring gegangen?
func _passed(from: Vector3, to: Vector3, index: int) -> bool:
	if from.distance_to(to) > 10.0:       # Neustart, kein Flug
		return false
	var normal := ring_normal(index)
	var before := normal.dot(from - rings[index])
	var after := normal.dot(to - rings[index])
	if before == after or before * after > 0.0:
		return false
	return from.lerp(to, before / (before - after)).distance_to(rings[index]) < RING_RADIUS


func _advance() -> void:
	next_ring += 1
	if next_ring == rings.size():
		rounds += 1
		best_time = _time if best_time == 0.0 else minf(best_time, _time)
		next_ring = 0
		_time = 0.0
		Sounds.play(self, "kill")
	else:
		Sounds.play(self, "treffer")
	_refresh()
