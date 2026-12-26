extends SceneTree
## Zwei Daumen: die Sicht darf sich nur um den Weg des eigenen Fingers drehen, egal was in
## event.relative steht (im Browser ist das falsch). Aufruf:
## godot --headless --path . -s tests/test_touch.gd -- --touch

var failed := 0


func _initialize() -> void:
	_run()


func _check(label: String, ok: bool, info := "") -> void:
	print("OK    " if ok else "FEHLER", "  [touch] ", label, "  ", info)
	if not ok:
		failed += 1


func _touch(touch: Node, finger: int, at: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = finger
	event.position = at
	event.pressed = pressed
	touch._input(event)


func _drag(touch: Node, finger: int, at: Vector2, relative: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = finger
	event.position = at
	event.relative = relative
	touch._input(event)


func _run() -> void:
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.menu.start_game()
	await process_frame
	var touch: Node
	for child in main.get_children():
		if child.has_method("_button_at"):
			touch = child
	_check("Touch-Steuerung ist da", touch != null)
	var player = main.player
	var view: Vector2 = touch._canvas.size
	var left := Vector2(view.x * 0.15, view.y * 0.7)
	var right := Vector2(view.x * 0.6, view.y * 0.3)
	_touch(touch, 0, left, true)
	_touch(touch, 1, right, true)
	_drag(touch, 0, left + Vector2(0, -60), Vector2(0, -60))
	var yaw: float = player.yaw
	var pitch: float = player.pitch
	# So meldet es der Browser: "relative" ist der Abstand zum anderen Daumen.
	_drag(touch, 1, right + Vector2(5, 0), right + Vector2(5, 0) - left)
	var speed: float = touch.LOOK_SPEED * touch.Settings.values.sensitivity
	_check("dreht nur um 5 Pixel", is_equal_approx(angle_difference(yaw, player.yaw), -5 * speed),
			str(angle_difference(yaw, player.yaw)))
	_check("kein Sprung nach oben oder unten", is_equal_approx(player.pitch, pitch), str(player.pitch - pitch))
	_drag(touch, 1, right + Vector2(5, 20), Vector2(999, 999))
	_check("zweite Bewegung zaehlt ab der letzten Stelle", is_equal_approx(player.pitch - pitch, -20 * speed),
			str(player.pitch - pitch))
	_touch(touch, 0, left, false)
	_touch(touch, 1, right, false)
	_check("Joystick losgelassen", not Input.is_action_pressed("vor"))
	print("[touch] Fehlgeschlagen: ", failed)
	quit(1 if failed else 0)
