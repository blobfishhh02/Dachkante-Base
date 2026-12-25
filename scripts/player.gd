extends CharacterBody3D
## Ego-Parkour: Laufen, Doppelsprung, Klettern ueber Kanten, Wallrun, Wandlauf,
## Greifhaken (Schwingen und Zip), Dash, Rutschen und Stampfer.

signal trick(trick_name: String, points: int)
signal respawned

const Settings := preload("res://scripts/settings.gd")
const Characters := preload("res://scripts/characters.gd")

const RUN_SPEED := 14.0
const WALK_SPEED := 7.0
const GROUND_ACCEL := 90.0
const GROUND_FRICTION := 75.0
const MOMENTUM_DRAG := 12.0     # so langsam verliert man am Boden Extra-Tempo
const AIR_ACCEL := 38.0
const MAX_SPEED := 52.0
const GRAVITY_UP := 27.0
const GRAVITY_DOWN := 32.0
const JUMP_SPEED := 11.5
const DOUBLE_JUMP_SPEED := 11.0
const COYOTE_TIME := 0.15
const JUMP_BUFFER := 0.16
const HOOK_BUFFER := 0.22
const WALLRUN_TIME := 2.0
const WALLCLIMB_TIME := 0.75
const HOOK_RANGE := 75.0
const AIM_ASSIST_DEG := 4.0
const ZIP_SPEED := 46.0
const SWING_GRAVITY := 26.0
const SWING_CRUISE := 22.0      # bis zu diesem Tempo gibt das Seil von selbst Anschwung
const SWING_MAX := 32.0
const SWING_CLEARANCE := 3.0    # so hoch ueber dem Boden soll der tiefste Punkt liegen
const SWING_CUSHION := 6.0
const DASH_SPEED := 30.0
const DASH_TIME := 0.16
const FLY_SPEED := 20.0
const FLY_CEILING := 90.0
const WORLD_LIMIT := 140.0
const BARRIER_LAYER := 16     # unsichtbare Wand am Stadtrand: haelt nur den Koerper auf, nicht Blick und Haken
const HALF_HEIGHT := 0.9
const EYE_HEIGHT := 0.65
const ARM_SCALE := 0.4
const ARM_REST := Vector3(0.07, -0.07, -0.16)

enum State { NORMAL, WALLRUN, WALLCLIMB, SWING, ZIP, SLIDE, POUND, MANTLE }

var kill_below := -10.0      # tiefer gefallen: zurueck (je nach Map)
var state := State.NORMAL
var spawn_point := Vector3.ZERO
var yaw := 0.0
var pitch := 0.0
var anchor := Vector3.ZERO
var rope_length := 0.0
var aim_point := Vector3.ZERO
var has_aim := false
var hook_blocked := false     # Klick gilt der Uebungstafel, nicht dem Haken
var camera: Camera3D
var controls := true          # false: Menue offen oder tot
var alive := true
var online := false           # im Mehrspieler gibt es keinen Neustart
var hook_equipped := true     # Slot 1
var flying := false           # Power-up

var _coyote := 0.0
var _wall_coyote := 0.0
var _buffer := 0.0
var _hook_buffer := 0.0
var _zip_buffer := 0.0
var _aim_hold := 0.0
var _air_jumps := 1
var _dash_ready := true
var _dash_time := 0.0
var _dash_exit_speed := 0.0
var _climb_ready := true
var _state_time := 0.0
var _wall_normal := Vector3.ZERO
var _wall_side := 0.0
var _last_wall_normal := Vector3.ZERO
var _wall_lock := 0.0
var _super_window := 0.0
var _slide_boost_lock := 0.0
var _mantle_from := Vector3.ZERO
var _mantle_to := Vector3.ZERO
var _mantle_time := 0.0
var _mantle_velocity := Vector3.ZERO
var _rope_out := 1.0
var _was_on_floor := true
var _fall_speed := 0.0

var _eye := EYE_HEIGHT
var _step_offset := 0.0
var _dip := 0.0
var _roll := 0.0
var _bob := 0.0

var _shape: CollisionShape3D
var _capsule: CapsuleShape3D
var _arm_model: Node3D
var _muzzle: Node3D
var _rope: MeshInstance3D
var _hook: MeshInstance3D


func apply_character() -> void:
	Characters.apply_arm(_arm_model, Settings.values.figur)


func _ready() -> void:
	spawn_point = position
	collision_layer = 2
	collision_mask = 1 | BARRIER_LAYER
	floor_snap_length = 0.4
	floor_max_angle = deg_to_rad(50)
	wall_min_slide_angle = 0.0

	_capsule = CapsuleShape3D.new()
	_capsule.radius = 0.4
	_capsule.height = HALF_HEIGHT * 2
	_shape = CollisionShape3D.new()
	_shape.shape = _capsule
	add_child(_shape)

	# Die Kamera laeuft in jedem Bild mit, unabhaengig vom Physik-Takt.
	camera = Camera3D.new()
	camera.top_level = true
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	camera.near = 0.05
	camera.far = 600
	add_child(camera)

	_arm_model = (load("res://models/hand.glb") as PackedScene).instantiate()
	# Klein und nah an der Kamera: sieht gleich aus, steckt aber nicht in Waenden.
	_arm_model.scale = Vector3.ONE * ARM_SCALE
	_arm_model.position = ARM_REST * ARM_SCALE
	camera.add_child(_arm_model)
	for mesh in _arm_model.find_children("*", "MeshInstance3D", true, false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	apply_character()
	_muzzle = Node3D.new()
	_muzzle.position = (Vector3(0.255, -0.19, -0.62) + ARM_REST) * ARM_SCALE
	camera.add_child(_muzzle)

	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.02
	cylinder.bottom_radius = 0.02
	cylinder.height = 1.0
	_rope = _make_mesh(cylinder, Color(0.95, 0.95, 0.9))
	var sphere := SphereMesh.new()
	sphere.radius = 0.18
	sphere.height = 0.36
	_hook = _make_mesh(sphere, Color(1.0, 0.2, 0.55))
	_update_camera(1.0)


func _just(action: String) -> bool:
	return controls and Input.is_action_just_pressed(action)


func _held(action: String) -> bool:
	return controls and Input.is_action_pressed(action)


func _move_input() -> Vector2:
	return Input.get_vector("links", "rechts", "vor", "zurueck") if controls else Vector2.ZERO


## Am Haken haengen geht nur, solange der Haken in der Hand ist (Slot 1).
func _hook_held() -> bool:
	return hook_equipped and _held("haken")


func set_hook_equipped(value: bool) -> void:
	hook_equipped = value
	_arm_model.visible = value
	_hook_buffer = 0.0
	_zip_buffer = 0.0


func _make_mesh(mesh: PrimitiveMesh, color: Color) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 0.6
	mesh.material = material
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.top_level = true
	node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	node.visible = false
	add_child(node)
	return node


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var speed: float = 0.0022 * Settings.values.sensitivity
		var invert := -1.0 if Settings.values.invert_y else 1.0
		if not controls:
			return
		speed *= camera.fov / float(Settings.values.fov) if camera.fov < 40.0 else 1.0    # ruhiger im Zielfernrohr
		yaw = wrapf(yaw - event.screen_relative.x * speed, -PI, PI)
		pitch = clampf(pitch - event.screen_relative.y * speed * invert, -1.5, 1.5)


func set_flying(on: bool) -> void:
	flying = on
	_set_state(State.NORMAL)
	_dash_time = 0.0
	_fall_speed = 0.0
	if not on:
		_air_jumps = 1
		_dash_ready = true


## Fliegen: in Blickrichtung, Leertaste hoch, Strg runter.
func _move_flight(delta: float) -> void:
	var input := _move_input()
	var wish := camera.global_basis * Vector3(input.x, 0, input.y)
	if controls:
		wish.y += Input.get_action_strength("sprung") - Input.get_action_strength("rutschen")
	var target := wish.limit_length(1.0) * FLY_SPEED
	if global_position.y > FLY_CEILING:
		target.y = minf(target.y, 0.0)
	velocity = velocity.move_toward(target, 90.0 * delta)
	move_and_slide()
	has_aim = false


func respawn() -> void:
	global_position = spawn_point
	velocity = Vector3.ZERO
	yaw = 0.0
	pitch = 0.0
	_set_state(State.NORMAL)
	_dash_time = 0.0
	_step_offset = 0.0
	_fall_speed = 0.0
	reset_physics_interpolation()
	respawned.emit()


func _physics_process(delta: float) -> void:
	if not alive:
		velocity = Vector3.ZERO
		return
	var outside := global_position.y < kill_below \
			or absf(global_position.x) > WORLD_LIMIT or absf(global_position.z) > WORLD_LIMIT
	if outside and online:
		get_parent().get_node("Match").report_fall()
		return
	if outside or (_just("neustart") and not online):
		respawn()
		return
	if flying:
		_move_flight(delta)
		return

	_coyote -= delta
	_wall_coyote -= delta
	_buffer -= delta
	_hook_buffer -= delta
	_zip_buffer -= delta
	_wall_lock -= delta
	_super_window -= delta
	_slide_boost_lock -= delta
	_state_time += delta
	if _just("sprung"):
		_buffer = JUMP_BUFFER
	if hook_equipped and not hook_blocked and _just("haken"):
		_hook_buffer = HOOK_BUFFER
	if hook_equipped and _just("zip"):
		_zip_buffer = HOOK_BUFFER

	var input := _move_input()
	var wish := (Basis(Vector3.UP, yaw) * Vector3(input.x, 0, input.y)).limit_length(1.0)

	_update_aim(delta)
	_handle_hook()

	if state == State.MANTLE:
		_move_mantle(delta)
		return

	_handle_dash(wish)
	# Strg bricht einen Dash in der Luft ab und stampft sofort.
	if _dash_time > 0.0 and not is_on_floor() and _just("rutschen") \
			and _ground_distance(6.0) >= 4.5:
		_dash_time = 0.0
		_set_state(State.POUND)

	if _dash_time > 0.0:
		_dash_time -= delta
		if _dash_time <= 0.0:
			var flat := _horizontal().limit_length(_dash_exit_speed)
			velocity.x = flat.x
			velocity.z = flat.z
	else:
		match state:
			State.NORMAL:
				_move_normal(delta, wish, input)
			State.SLIDE:
				_move_slide(delta, wish)
			State.WALLRUN:
				_move_wallrun(delta, input, wish)
			State.WALLCLIMB:
				_move_wallclimb(delta, input)
			State.SWING:
				_move_swing(delta, wish)
			State.ZIP:
				_move_zip(delta)
			State.POUND:
				velocity = Vector3(velocity.x * 0.96, -45.0, velocity.z * 0.96)

	if state == State.MANTLE:
		return
	velocity = velocity.limit_length(MAX_SPEED)
	if is_on_floor() and velocity.y <= 0.0:
		_try_step()
	_fall_speed = maxf(0.0, -velocity.y)
	move_and_slide()
	_after_move()


func _set_state(new_state: State) -> void:
	if state == new_state:
		return
	if state == State.SLIDE:
		_capsule.height = HALF_HEIGHT * 2
		_shape.position.y = 0.0
	state = new_state
	_state_time = 0.0
	if state == State.SLIDE:
		_capsule.height = 0.9
		_shape.position.y = -0.45


func _horizontal() -> Vector3:
	return Vector3(velocity.x, 0, velocity.z)


func _look_flat() -> Vector3:
	return Basis(Vector3.UP, yaw) * Vector3.FORWARD


func _look() -> Vector3:
	return Basis.from_euler(Vector3(pitch, yaw, 0)) * Vector3.FORWARD


func _target_speed() -> float:
	var fast: bool = Settings.values.always_sprint != _held("sprint")
	return RUN_SPEED if fast else WALK_SPEED


func _ray(from: Vector3, offset: Vector3, back_faces := true) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, from + offset, 1, [get_rid()])
	query.hit_back_faces = back_faces
	return get_world_3d().direct_space_state.intersect_ray(query)


func _ground_distance(limit: float) -> float:
	var hit := _ray(global_position, Vector3.DOWN * (limit + HALF_HEIGHT))
	return global_position.y - HALF_HEIGHT - hit.position.y if hit else limit


# ------------------------------------------------------------ Kanten

## Oberkante eines Hindernisses in Richtung dir: {height, target} oder leer.
func _find_ledge(dir: Vector3, reach: float, lowest: float, highest: float) -> Dictionary:
	var feet := global_position.y - HALF_HEIGHT
	for h in [0.06, 0.5, 1.0, 1.6]:
		if h > highest:
			break
		var from := Vector3(global_position.x, feet + h, global_position.z)
		var wall := _ray(from, dir * reach)
		if not wall or absf(wall.normal.y) > 0.3:
			continue
		var inside: Vector3 = wall.position - wall.normal * 0.18
		var top := _ray(Vector3(inside.x, feet + highest + 0.05, inside.z),
			Vector3.DOWN * (highest - lowest + 0.1), false)
		if not top or top.normal.y < 0.7:
			continue
		var height: float = top.position.y - feet
		if height < lowest or height > highest:
			continue
		var target: Vector3 = wall.position - wall.normal * 0.35
		target.y = top.position.y + HALF_HEIGHT + 0.04
		if _is_free(target):
			return {"height": height, "target": target}
	return {}


func _is_free(pos: Vector3) -> bool:
	var probe := CapsuleShape3D.new()
	probe.radius = 0.34
	probe.height = 1.66
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = probe
	query.transform = Transform3D(Basis.IDENTITY, pos + Vector3(0, 0.07, 0))
	query.collision_mask = 1
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


## Bordsteine und kleine Stufen ohne Tempoverlust hochgehen.
func _try_step() -> void:
	var flat := _horizontal()
	if flat.length() < 0.5:
		return
	var ledge := _find_ledge(flat.normalized(), 0.62, 0.06, 0.45)
	if ledge:
		var rise: float = ledge.height + 0.02
		global_position.y += rise
		_step_offset -= rise
		reset_physics_interpolation()


func _try_mantle(wish: Vector3, input: Vector2) -> bool:
	if input.y >= 0 or wish == Vector3.ZERO:
		return false
	var on_floor := is_on_floor()
	if not on_floor and velocity.y > 8.0:
		return false
	var speed := _horizontal().length()
	var reach := 0.65 + clampf(speed * 0.03, 0.0, 0.45)
	var ledge := _find_ledge(wish.normalized(), reach, 0.45, 1.4 if on_floor else 2.5)
	if not ledge:
		return false
	_mantle_from = global_position
	_mantle_to = ledge.target
	_mantle_velocity = wish.normalized() * maxf(speed, 8.0)
	var distance := _mantle_from.distance_to(_mantle_to)
	_mantle_time = clampf(distance / maxf(speed, 9.0), 0.1, 0.28)
	_set_state(State.MANTLE)
	_refresh_moves()
	trick.emit("Vault" if ledge.height < 1.4 else "Ledge Swing", 30)
	return true


func _move_mantle(delta: float) -> void:
	var t := minf(1.0, _state_time / _mantle_time)
	var up := sin(t * PI * 0.5)            # erst hoch ...
	var forward := pow(t, 1.6)             # ... dann nach vorne
	var pos := _mantle_from.lerp(_mantle_to, forward)
	pos.y = lerpf(_mantle_from.y, _mantle_to.y, up)
	global_position = pos
	velocity = _mantle_velocity
	if t >= 1.0:
		_set_state(State.NORMAL)
		_coyote = COYOTE_TIME
		if _buffer > 0.0:
			_jump(Vector3.ZERO)


# ------------------------------------------------------------ Laufen und Springen

func _move_normal(delta: float, wish: Vector3, input: Vector2) -> void:
	var on_floor := is_on_floor()
	var target := _target_speed()
	var flat := _horizontal()
	if on_floor:
		if wish == Vector3.ZERO:
			flat = flat.move_toward(Vector3.ZERO, GROUND_FRICTION * delta)
		elif flat.length() > target + 0.5 and flat.dot(wish) > 0.0:
			# Schwung aus Haken oder Slide mitnehmen.
			var speed := move_toward(flat.length(), target, MOMENTUM_DRAG * delta)
			flat = flat.normalized().slerp(wish.normalized(), minf(1.0, 9.0 * delta)) * speed
		else:
			flat = flat.move_toward(wish * target, GROUND_ACCEL * delta)
	elif wish != Vector3.ZERO:
		var keep := maxf(flat.length(), target)
		flat = (flat + wish * AIR_ACCEL * delta).limit_length(keep)
	else:
		flat = flat.move_toward(Vector3.ZERO, 3.0 * delta)
	velocity.x = flat.x
	velocity.z = flat.z
	velocity.y -= (GRAVITY_UP if velocity.y > 0.0 else GRAVITY_DOWN) * delta

	if _buffer > 0.0:
		_jump(wish)
	if _try_mantle(wish, input):
		return

	if on_floor:
		if _just("rutschen") and _horizontal().length() > 6.0:
			_start_slide()
	else:
		# Stampfer nur aus der Hoehe, knapp ueber dem Boden heisst Strg "gleich rutschen".
		if _just("rutschen") and _ground_distance(6.0) >= 4.5:
			_set_state(State.POUND)
		else:
			_try_walls(wish, input)


func _jump(wish: Vector3) -> void:
	if is_on_floor() or _coyote > 0.0:
		var speed := JUMP_SPEED
		if _super_window > 0.0:
			speed = 19.0
			trick.emit("Super Jump", 120)
		velocity.y = speed
		_coyote = 0.0
		_buffer = 0.0
	elif _wall_coyote > 0.0:
		_wall_jump()
	elif _air_jumps > 0:
		velocity.y = DOUBLE_JUMP_SPEED
		# Mit dem Doppelsprung kann man die Richtung sofort wechseln.
		if wish != Vector3.ZERO:
			var flat := wish.normalized() * maxf(_horizontal().length(), RUN_SPEED * 0.8)
			velocity.x = flat.x
			velocity.z = flat.z
		_air_jumps -= 1
		_buffer = 0.0
		trick.emit("Double Jump", 30)


func _start_slide() -> void:
	var flat := _horizontal()
	if _slide_boost_lock <= 0.0:
		flat = flat.normalized() * maxf(flat.length() + 4.0, 18.0)
		velocity.x = flat.x
		velocity.z = flat.z
		_slide_boost_lock = 1.0
	_set_state(State.SLIDE)
	trick.emit("Slide", 20)


func _move_slide(delta: float, wish: Vector3) -> void:
	var flat := _horizontal().move_toward(Vector3.ZERO, 6.0 * delta)
	if wish != Vector3.ZERO and flat.length() > 0.1:
		flat = flat.slerp(wish.normalized() * flat.length(), minf(1.0, 2.0 * delta))
	velocity.x = flat.x
	velocity.z = flat.z
	velocity.y -= GRAVITY_DOWN * delta
	var can_stand := not _ray(global_position + Vector3(0, -0.2, 0), Vector3.UP * 1.2)
	if _buffer > 0.0 and can_stand:
		_set_state(State.NORMAL)
		_jump(wish)
	elif can_stand and (not _held("rutschen") or flat.length() < 5.0):
		_set_state(State.NORMAL)
	elif not can_stand and flat.length() < 5.0:
		var push := _look_flat() * 5.0
		velocity.x = push.x
		velocity.z = push.z


# ------------------------------------------------------------ Waende

func _try_walls(wish: Vector3, input: Vector2) -> void:
	if wish == Vector3.ZERO:
		return
	var flat := _horizontal()
	var move_dir := flat.normalized() if flat.length() > 2.0 else _look_flat()

	# Frontal gegen die Wand: hochlaufen.
	var front := _ray(global_position, wish.normalized() * 0.8)
	if front and _climb_ready and input.y < 0 and absf(front.normal.y) < 0.2 \
			and _look_flat().dot(-front.normal) > 0.82 and velocity.y > -14.0:
		_wall_normal = front.normal
		_climb_ready = false
		_set_state(State.WALLCLIMB)
		trick.emit("Wall Climb", 50)
		return

	# Seitlich an der Wand: Wallrun.
	if flat.length() < 4.0 or velocity.y > 12.0 or _ground_distance(2.0) < 0.9:
		return
	for angle in [90.0, -90.0, 55.0, -55.0, 125.0, -125.0]:
		var dir := move_dir.rotated(Vector3.UP, deg_to_rad(angle))
		var hit := _ray(global_position, dir * 0.95)
		if not hit or absf(hit.normal.y) > 0.2 or move_dir.dot(-hit.normal) > 0.88:
			continue
		if _wall_lock > 0.0 and hit.normal.dot(_last_wall_normal) > 0.9:
			continue
		_wall_normal = hit.normal
		# Das Tempo entlang der Wand beim Andocken behalten.
		var along := flat.slide(_wall_normal)
		if along.length() < 1.0:
			continue
		along = along.normalized() * maxf(flat.length(), RUN_SPEED + 1.0)
		velocity = Vector3(along.x, clampf(velocity.y, 2.5, 6.0), along.z)
		_refresh_moves()
		_set_state(State.WALLRUN)
		trick.emit("Wallrun", 60)
		return


func _move_wallrun(delta: float, input: Vector2, wish: Vector3) -> void:
	var hit := _ray(global_position, -_wall_normal * 1.1)
	var pushing_away := wish.dot(_wall_normal) > 0.75
	if not hit or is_on_floor() or input == Vector2.ZERO or input.y > 0 or pushing_away \
			or _state_time > WALLRUN_TIME:
		_leave_wall()
		return
	_wall_normal = hit.normal
	var along := _horizontal().slide(_wall_normal)
	if along.length() < 3.0:
		_leave_wall()
		return
	_wall_side = signf(_wall_normal.dot(Basis(Vector3.UP, yaw) * Vector3.RIGHT))
	along = along.normalized() * maxf(along.length(), RUN_SPEED + 1.0)
	velocity.x = along.x - _wall_normal.x * 2.0
	velocity.z = along.z - _wall_normal.z * 2.0
	velocity.y -= lerpf(3.0, 18.0, _state_time / WALLRUN_TIME) * delta
	if _buffer > 0.0:
		_wall_jump()


## Abspringen geht dorthin, wo man hinschaut, aber immer ein Stueck von der Wand weg.
func _wall_jump() -> void:
	var speed := maxf(_horizontal().length(), RUN_SPEED)
	var dir := _look_flat()
	if dir.dot(_wall_normal) < -0.3:
		dir = dir.bounce(_wall_normal)
	var out := dir * speed
	var away := out.dot(_wall_normal)
	if away < 7.0:
		out += _wall_normal * (7.0 - away)
	velocity = Vector3(out.x, 11.5, out.z)
	_buffer = 0.0
	_wall_coyote = 0.0
	_air_jumps = 1
	_leave_wall()
	trick.emit("Wall Jump", 50)


func _leave_wall() -> void:
	_last_wall_normal = _wall_normal
	_wall_lock = 0.35
	if _buffer <= 0.0 and velocity.y < 11.0:
		_wall_coyote = 0.2
	_set_state(State.NORMAL)


func _move_wallclimb(delta: float, input: Vector2) -> void:
	if _buffer > 0.0:
		velocity = _wall_normal * 11.0 + Vector3.UP * 12.0
		yaw = atan2(-_wall_normal.x, -_wall_normal.z)
		_buffer = 0.0
		_air_jumps = 1
		_set_state(State.NORMAL)
		trick.emit("Wall Kick", 70)
		return
	if _try_mantle(-_wall_normal, input):
		return
	if not _ray(global_position + Vector3(0, -0.5, 0), -_wall_normal * 1.0) \
			or input.y >= 0 or _state_time > WALLCLIMB_TIME:
		_set_state(State.NORMAL)
		return
	velocity = -_wall_normal * 2.0 + Vector3.UP * (12.0 - _state_time * 9.0 - delta)


# ------------------------------------------------------------ Greifhaken

## Der Haken geht dorthin, wo man hinzielt. Trifft die Mitte ins Leere, wird nur
## ganz knapp daneben gesucht (hoechstens AIM_ASSIST_DEG Grad), z. B. an Kanten.
func _update_aim(delta: float) -> void:
	var from := global_position + Vector3(0, EYE_HEIGHT, 0)
	var look := Basis.from_euler(Vector3(pitch, yaw, 0))
	_aim_hold -= delta
	for degrees in [0.0, AIM_ASSIST_DEG * 0.5, AIM_ASSIST_DEG]:
		var ring := tan(deg_to_rad(degrees))
		for i in (1 if degrees == 0.0 else 8):
			var a := PI * 0.5 - i * TAU / 8.0
			var dir: Vector3 = (-look.z + look.x * cos(a) * ring + look.y * sin(a) * ring).normalized()
			var hit := _ray(from, dir * HOOK_RANGE)
			if hit and hit.position.distance_to(from) > 4.0:
				aim_point = hit.position
				has_aim = true
				_aim_hold = 0.1
				return
	# Wer beim Druecken gerade knapp abrutscht, trifft noch das eben Anvisierte.
	has_aim = _aim_hold > 0.0 and (aim_point - from).angle_to(-look.z) < deg_to_rad(AIM_ASSIST_DEG * 1.5)


func _handle_hook() -> void:
	if state == State.SWING:
		if not _hook_held():
			_release_swing(4.0)
		elif _buffer > 0.0:
			_buffer = 0.0
			_release_swing(9.0)
	elif state == State.ZIP and not hook_equipped:
		_set_state(State.NORMAL)    # Waffe gezogen: Zip bricht ab
	if has_aim and _zip_buffer > 0.0:
		_zip_buffer = 0.0
		anchor = aim_point
		_refresh_moves()
		_set_state(State.ZIP)
		trick.emit("Zip", 35)
	elif has_aim and state != State.SWING and _hook_buffer > 0.0 and _hook_held():
		_hook_buffer = 0.0
		anchor = aim_point
		rope_length = global_position.distance_to(anchor)
		_rope_out = 0.0
		if is_on_floor():
			velocity.y = maxf(velocity.y, 12.0)
		velocity += _look_flat() * 5.0
		_refresh_moves()
		_set_state(State.SWING)
		trick.emit("Swing", 25)


## Loslassen traegt den Schwung weiter und lenkt ihn etwas in Blickrichtung.
func _release_swing(up_boost: float) -> void:
	var flat := _horizontal()
	if flat.length() > 3.0:
		var dir := flat.normalized()
		if dir.dot(_look_flat()) > -0.2:
			dir = dir.slerp(_look_flat(), 0.35).normalized()
		flat = dir * minf(flat.length() * 1.06, maxf(flat.length(), SWING_MAX))
		velocity.x = flat.x
		velocity.z = flat.z
	if velocity.y > -8.0:
		velocity.y = maxf(velocity.y, 0.0) + up_boost
	_set_state(State.NORMAL)


func _refresh_moves() -> void:
	_air_jumps = 1
	_dash_ready = true
	_climb_ready = true


func _move_swing(delta: float, wish: Vector3) -> void:
	velocity.y -= SWING_GRAVITY * (1.15 if velocity.y < 0.0 else 1.0) * delta
	var n := (global_position - anchor).normalized()
	var look := _look_flat()
	var input := _move_input()

	# Anschwung entlang des Bogens, auch ohne Taste. W gibt mehr, S bremst.
	if input.y > 0.0:
		velocity.x *= 1.0 - 1.6 * delta
		velocity.z *= 1.0 - 1.6 * delta
	elif _horizontal().dot(look) < SWING_CRUISE:
		var push := 26.0 if input.y < 0.0 else 14.0
		velocity += look.slide(n).normalized() * push * delta
	if input.x != 0.0:
		var right := look.cross(Vector3.UP)
		velocity += right.slide(n).normalized() * input.x * 22.0 * delta

	_avoid_walls(delta)
	_adjust_rope(delta)

	# Seil straff halten, ohne dabei Tempo zu verschlucken.
	var distance := global_position.distance_to(anchor)
	if distance > rope_length:
		var away := velocity.dot(n)
		if away > 0.0:
			var speed := velocity.length()
			velocity -= n * away
			if velocity.length() > 0.5:
				velocity = velocity.normalized() * lerpf(velocity.length(), speed, 0.75)
		velocity -= n * minf((distance - rope_length) * 60.0, 180.0) * delta

	if velocity.length() > SWING_MAX:
		velocity = velocity.normalized() * move_toward(velocity.length(), SWING_MAX, 30.0 * delta)


## Das Seil verkuerzt sich so, dass man nicht am Boden aufschlaegt.
func _adjust_rope(delta: float) -> void:
	var distance := global_position.distance_to(anchor)
	rope_length = maxf(5.0, minf(rope_length, distance + 1.0) - 2.0 * delta)
	var ground := _ray(global_position, Vector3.DOWN * 40.0)
	if not ground:
		return
	# Polster: kurz ueber dem Boden wird das Fallen weich abgefangen.
	var height: float = global_position.y - HALF_HEIGHT - ground.position.y
	if height < SWING_CUSHION:
		var max_fall := -maxf(0.0, height - 1.2) * 5.0
		if velocity.y < max_fall:
			velocity.y = move_toward(velocity.y, max_fall, 220.0 * delta)
	var longest: float = anchor.y - ground.position.y - HALF_HEIGHT - SWING_CLEARANCE
	if longest > 5.0 and rope_length > longest:
		rope_length = move_toward(rope_length, longest, 24.0 * delta)


## Fassaden voraus schieben einen sanft ab, statt den Schwung zu stoppen.
func _avoid_walls(delta: float) -> void:
	var speed := velocity.length()
	if speed < 4.0:
		return
	var reach := clampf(speed * 0.25, 1.5, 7.0)
	var hit := _ray(global_position, velocity / speed * reach)
	if not hit or absf(hit.normal.y) > 0.5:
		return
	var closeness: float = 1.0 - global_position.distance_to(hit.position) / reach
	var into: float = -velocity.dot(hit.normal)
	if into > 0.0:
		velocity += hit.normal * into * minf(1.0, (4.0 + closeness * 10.0) * delta)
	velocity += hit.normal * 30.0 * closeness * delta


func _move_zip(delta: float) -> void:
	var to := anchor - global_position
	velocity = velocity.move_toward(to.normalized() * ZIP_SPEED, 260.0 * delta)
	var blocked := _state_time > 0.12 and get_slide_collision_count() > 0 and to.length() < 7.0
	if to.length() < 2.0 or blocked or _state_time > 2.2 or _buffer > 0.0:
		var forward := Vector3(to.x, 0, to.z).normalized()
		velocity = forward * 10.0 + Vector3.UP * 13.0
		_buffer = 0.0
		_set_state(State.NORMAL)


# ------------------------------------------------------------ Dash

func _handle_dash(wish: Vector3) -> void:
	if not _just("dash") or not _dash_ready:
		return
	var dir := wish.normalized() if wish != Vector3.ZERO else _look_flat()
	_dash_exit_speed = maxf(_horizontal().length(), RUN_SPEED + 4.0)
	velocity = dir * maxf(DASH_SPEED, _horizontal().length())
	velocity.y = 2.0
	_dash_ready = false
	_dash_time = DASH_TIME
	_set_state(State.NORMAL)
	trick.emit("Dash", 25)


func _after_move() -> void:
	var on_floor := is_on_floor()
	if on_floor:
		_coyote = COYOTE_TIME
		_wall_coyote = 0.0
		_refresh_moves()
		_wall_lock = 0.0
		if not _was_on_floor:
			_dip = -clampf((_fall_speed - 8.0) * 0.01, 0.0, 0.35)
			if state == State.NORMAL and _held("rutschen") and _horizontal().length() > 8.0:
				_start_slide()
		if state == State.POUND:
			_super_window = 0.35
			_set_state(State.NORMAL)
			trick.emit("Ground Pound", 40)
		elif state == State.WALLRUN or state == State.WALLCLIMB:
			_set_state(State.NORMAL)
	_was_on_floor = on_floor


# ------------------------------------------------------------ Kamera und Seil

func _process(delta: float) -> void:
	_update_camera(delta)
	var hooked := state == State.SWING or state == State.ZIP
	_rope.visible = hooked
	_hook.visible = hooked
	if hooked:
		var start := _muzzle.global_position
		_rope_out = minf(1.0, _rope_out + delta * 11.0) if state == State.SWING else 1.0
		var end := start.lerp(anchor, _rope_out)
		var span := end - start
		var length := maxf(span.length(), 0.01)
		var up := span / length
		var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
		_rope.global_transform = Transform3D(Basis(side, up * length, side.cross(up)), start + span * 0.5)
		_hook.global_position = end


func _update_camera(delta: float) -> void:
	var effects: bool = Settings.values.camera_effects
	var blend := minf(1.0, 14.0 * delta)
	_eye = lerpf(_eye, -0.15 if state == State.SLIDE else EYE_HEIGHT, blend)
	_step_offset = lerpf(_step_offset, 0.0, minf(1.0, 12.0 * delta))
	_dip = lerpf(_dip, 0.0, minf(1.0, 8.0 * delta))

	var roll := 0.0
	var bob := 0.0
	if effects:
		if state == State.SWING:
			var right := Basis(Vector3.UP, yaw) * Vector3.RIGHT
			roll = -(anchor - global_position).normalized().dot(right) * 0.1
		elif state == State.WALLRUN:
			roll = -0.17 * _wall_side
		elif state == State.SLIDE:
			roll = 0.05
		else:
			roll = -_move_input().x * 0.018
		if is_on_floor() and state == State.NORMAL and _horizontal().length() > 2.0:
			_bob += delta * _horizontal().length() * 0.75
			bob = sin(_bob) * 0.035
	_roll = lerpf(_roll, roll, minf(1.0, 9.0 * delta))

	var base := get_global_transform_interpolated().origin if is_inside_tree() else position
	camera.global_position = base + Vector3(0, _eye + _step_offset + (_dip + bob if effects else 0.0), 0)
	camera.rotation = Vector3(pitch, yaw, _roll)
	var fov: float = Settings.values.fov
	if effects:
		fov += clampf((velocity.length() - RUN_SPEED) * 0.55, 0.0, 16.0)
	camera.fov = lerpf(camera.fov, fov, minf(1.0, 5.0 * delta))

	# Arm: hebt sich beim Haken, beim Laufen bleibt er ruhig.
	var hooked := state == State.SWING or state == State.ZIP
	var lift := Vector3(-0.04, 0.08, -0.04) if hooked else Vector3.ZERO
	var arm_pos := (ARM_REST + lift) * ARM_SCALE
	_arm_model.position = _arm_model.position.lerp(arm_pos, blend)
