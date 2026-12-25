extends SceneTree
## Zweite Map (Himmelsinseln): Laden, Spawns, Bruecken, Absturz, Uebungsmodus, Zurueck zur Stadt.

const Maps := preload("res://scripts/maps.gd")

var main
var player
var failed := 0


func _initialize() -> void:
	_run()


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _check(label: String, ok: bool, info := "") -> void:
	print("OK    " if ok else "FEHLER", "  ", label, "  ", info)
	if not ok:
		failed += 1


func _place(pos: Vector3, yaw := 0.0) -> void:
	player.global_position = pos
	player.velocity = Vector3.ZERO
	player.yaw = yaw
	player.pitch = 0.0
	player._set_state(0)
	player.reset_physics_interpolation()
	await _frames(90)


func _run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await _frames(20)
	player = main.player
	var settings = load("res://scripts/settings.gd")
	settings.values = settings.DEFAULTS.duplicate()
	settings.binds = settings.DEFAULT_BINDS.duplicate()
	settings.apply()
	_check("beginnt in der Stadt", main.map_index == 0 and main.crowd != null)

	main.menu.choose_map(Maps.ISLANDS)
	main.menu.practicing = true
	main.menu.restart_requested.emit()
	main.menu.start_game()
	await _frames(90)
	var map: Dictionary = Maps.LIST[Maps.ISLANDS]
	_check("Inseln geladen, ohne Autos und Leute", main.map_index == 1 and main.crowd == null and main.traffic == null)
	_check("steht am Start", player.is_on_floor(), str(player.global_position))

	for spawn: Vector3 in map.spawns:
		await _place(spawn)
		_check("Spawn %s" % spawn, player.is_on_floor() and absf(player.global_position.y - spawn.y) < 1.0,
				str(player.global_position))

	# Zu Fuss ueber jede Bruecke, von Inselmitte zu Inselmitte.
	for way in [[Vector3(-22, 1.2, 44), Vector3(0, 2.7, 24)], [Vector3(0, 2.7, 24), Vector3(0, 5.2, -8)],
			[Vector3(0, 5.2, -8), Vector3(34, 4.2, 6)], [Vector3(11, 1.2, 50), Vector3(36, 2.2, 42)]]:
		var to: Vector3 = way[1] - way[0]
		await _place(way[0], atan2(-to.x, -to.z))
		var lowest := 100.0
		var closest := 1000.0
		Input.action_press("vor")
		for i in 420:
			await physics_frame
			lowest = minf(lowest, player.global_position.y)
			closest = minf(closest, Vector2(player.global_position.x - way[1].x, player.global_position.z - way[1].z).length())
			if closest < 4.0:
				break
		Input.action_release("vor")
		_check("Bruecke nach %s" % way[1], closest < 6.0 and lowest > minf(way[0].y, way[1].y) - 1.5,
				"Abstand %.1f, tiefster Punkt %.1f" % [closest, lowest])

	await _place(Vector3(-70, 5, 60))
	await _frames(240)
	_check("Absturz bringt zum Start zurueck", player.global_position.distance_to(map.start) < 3.0, str(player.global_position))

	var training = main.training
	var course: Array = map.training.course
	var last: Vector3 = map.training.course_start
	var blocked := []
	for at: Vector3 in course:
		if not training._free(at, 3.5) or not training._sees(last, at):
			blocked.append(at)
		last = at
	_check("fester Ringkurs ist frei", blocked.is_empty(), str(blocked))
	training.toggle("ringe")
	_check("Zufallskurs gefunden", training.rings.size() == 10 and training.rings != course)
	training.toggle("ziele")
	var placed := 0
	for target in training._targets:
		placed += int(target[0].position != Vector3.ZERO)
	_check("Zielscheiben verteilt", placed == 9, str(placed))

	main.menu.show_main()
	main.menu.choose_map(Maps.CITY)
	await _frames(10)
	_check("zurueck in der Stadt", main.map_index == 0 and main.traffic != null and not training.targets_on)
	main.menu.start_game()
	await _frames(120)
	_check("steht wieder in der Stadt", player.is_on_floor(), str(player.global_position))
	print("Fehlgeschlagen: ", failed)
	quit(1 if failed else 0)
