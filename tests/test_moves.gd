extends SceneTree
## Automatischer Test der Bewegungen (ohne Fenster).

var player
var tricks: Array[String] = []
var failed := 0


func _initialize() -> void:
	_run()


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _tap(action: String) -> void:
	Input.action_press(action)
	await _frames(6)
	Input.action_release(action)


func _check(label: String, ok: bool, info := "") -> void:
	print("OK    " if ok else "FEHLER", "  ", label, "  ", info)
	if not ok:
		failed += 1


func _place(pos: Vector3, yaw: float) -> void:
	for a in ["vor", "zurueck", "sprint", "haken", "zip", "sprung", "rutschen"]:
		Input.action_release(a)
	player.global_position = pos
	player.velocity = Vector3.ZERO
	player.yaw = yaw
	player.pitch = 0.0
	player._set_state(0)
	player.reset_physics_interpolation()
	tricks.clear()
	await _frames(60)


func _run() -> void:
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await _frames(20)
	player = main.player
	var settings = load("res://scripts/settings.gd")
	settings.values = settings.DEFAULTS.duplicate()
	settings.binds = settings.DEFAULT_BINDS.duplicate()
	settings.apply()
	_check("startet im Hauptmenue", paused)
	main.menu.start_game()
	player.trick.connect(func(n, _p): tricks.append(n))

	await _frames(120)
	_check("steht auf dem Boden", player.is_on_floor(), str(player.global_position))

	var start: Vector3 = player.global_position
	Input.action_press("vor")
	await _frames(90)
	_check("sprintet", start.z - player.global_position.z > 6.0, str(player.global_position))

	await _place(Vector3(-27, 1.2, 20), 0.0)
	await _tap("sprung")
	await _frames(24)
	await _tap("sprung")
	var top := 0.0
	for i in 120:
		await physics_frame
		top = maxf(top, player.global_position.y)
	_check("Doppelsprung", "Double Jump" in tricks and top > 3.0, "Hoehe %.1f" % top)

	# Turm am Platz: Suedwand bei z = -7.5 (Sockel). Frontal hochlaufen.
	await _place(Vector3(2.0, 1.2, -5.0), 0.0)
	Input.action_press("vor")
	await _tap("sprung")
	await _frames(80)
	_check("Wandlauf oder Kantenschwung", "Wall Climb" in tricks or "Ledge Swing" in tricks,
		"%s %s" % [tricks, player.global_position])

	# Wallrun an der Ostwand des Turmschafts (x = 3.5).
	await _place(Vector3(4.2, 10.0, -8.0), 0.0)
	player.global_position = Vector3(4.2, 10.0, -8.0)
	player.velocity = Vector3(-1.0, 3.0, -14.0)
	Input.action_press("vor")
	await _frames(16)
	_check("Wallrun", "Wallrun" in tricks, "%s %s" % [tricks, player.global_position])
	await _tap("sprung")
	await _frames(10)
	_check("Wandsprung", "Wall Jump" in tricks, str(tricks))

	# Haken: nach oben auf den Turm zielen.
	await _place(Vector3(0, 1.2, 12), 0.0)
	player.pitch = 0.7
	await _frames(40)
	_check("Ziel gefunden", player.has_aim, str(player.aim_point))
	Input.action_press("haken")
	var max_y := 0.0
	for i in 180:
		await physics_frame
		max_y = maxf(max_y, player.global_position.y)
	_check("Schwingen", "Swing" in tricks and max_y > 3.0, "Hoehe %.1f" % max_y)
	Input.action_release("haken")

	await _place(Vector3(0, 1.2, 12), 0.0)
	player.pitch = 0.7
	await _frames(40)
	var before: float = player.global_position.distance_to(player.aim_point)
	var goal: Vector3 = player.aim_point
	await _tap("zip")
	await _frames(40)
	_check("Zip", player.global_position.distance_to(goal) < before - 5.0,
		"%.1f -> %.1f" % [before, player.global_position.distance_to(goal)])

	await _place(Vector3(-27, 1.2, 20), 0.0)
	Input.action_press("vor")
	await _frames(60)
	Input.action_press("rutschen")
	await _frames(20)
	_check("Slide", "Slide" in tricks and player.state == 5, str(player.velocity.length()))
	Input.action_release("rutschen")
	await _frames(60)
	_check("steht wieder auf", player.state == 0)

	await _place(Vector3(-27, 30, 20), 0.0)
	player.global_position.y = 30
	await _tap("dash")
	_check("Dash", "Dash" in tricks, str(tricks))
	Input.action_press("rutschen")
	await _frames(150)
	_check("Stampfer", "Ground Pound" in tricks and player.is_on_floor(), str(tricks))

	# Vom Strassenniveau auf den Gehweg: darf nicht bremsen.
	await _place(Vector3(-27, 1.0, 10), -PI / 2)
	Input.action_press("vor")
	await _frames(100)
	_check("Bordstein ohne Haenger", player.global_position.x > -17.0, str(player.global_position))

	# Ueber den Brunnenrand (0,7 m hoch) einfach drueberlaufen.
	await _place(Vector3(0, 1.3, 14), 0.0)
	await _place(Vector3(2.5, 1.3, 12), 0.0)
	Input.action_press("vor")
	await _frames(100)
	_check("Vault ueber den Brunnenrand", "Vault" in tricks, "%s %s" % [tricks, player.global_position])

	# Echte Tastendruecke (nicht nur Aktionen) muessen ankommen.
	await _place(Vector3(-4, 1.2, 20), 0.0)
	for pair in [["vor", KEY_W], ["zurueck", KEY_S], ["links", KEY_A], ["rechts", KEY_D],
			["sprung", KEY_SPACE], ["rutschen", KEY_CTRL], ["dash", KEY_E], ["neustart", KEY_BACKSPACE], ["nachladen", KEY_R], ["slot3", KEY_3], ["inspizieren", KEY_F]]:
		_key(pair[1])
		await process_frame
		await process_frame
		_check("Taste fuer " + pair[0], Input.is_action_pressed(pair[0]))
		_key(pair[1], false)
		await _frames(20)

	await _place(Vector3(-4, 1.2, 20), 0.0)
	_key(KEY_ESCAPE)
	await process_frame
	await process_frame
	_check("Esc pausiert", paused)
	_key(KEY_ESCAPE)
	await process_frame
	await process_frame
	_check("Esc setzt fort", not paused)

	var saved := FileAccess.get_file_as_bytes(settings.PATH) if FileAccess.file_exists(settings.PATH) else PackedByteArray()
	settings.rebind("sprung", KEY_E)
	_check("Umbelegen tauscht", settings.binds.sprung == KEY_E and settings.binds.dash == KEY_SPACE)
	if saved.is_empty():
		DirAccess.remove_absolute(settings.PATH)
	else:
		FileAccess.open(settings.PATH, FileAccess.WRITE).store_buffer(saved)

	# Der Haken darf nur nahe am Fadenkreuz greifen.
	var worst := 0.0
	var hits := 0
	for i in 40:
		await _place(Vector3(-27, 1.2, 40.0 - i * 2.0), i * TAU / 40.0)
		player.pitch = 0.1 + (i % 5) * 0.2
		await _frames(30)
		if player.has_aim:
			hits += 1
			var eye: Vector3 = player.global_position + Vector3(0, 0.65, 0)
			var look: Vector3 = Basis.from_euler(Vector3(player.pitch, player.yaw, 0)) * Vector3.FORWARD
			worst = maxf(worst, rad_to_deg(look.angle_to(player.aim_point - eye)))
	_check("Haken greift am Fadenkreuz", hits > 5 and worst < 6.5, "%d Treffer, max. %.1f Grad daneben" % [hits, worst])

	print("Fehlgeschlagen: ", failed)
	quit(1 if failed else 0)


func _key(code: Key, down := true) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)
