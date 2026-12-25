extends CanvasLayer
## Touch-Steuerung fuer Handy und Tablet: links ein Joystick, rechts Umsehen per Wischen und
## Knoepfe. Alles drueckt dieselben Aktionen wie Tastatur und Maus.

const Settings := preload("res://scripts/settings.gd")
const Player := preload("res://scripts/player.gd")
const Weapons := preload("res://scripts/weapons.gd")
const PixelFont := preload("res://scripts/pixelfont.gd")

const PINK := Color(1.0, 0.25, 0.55)
const CYAN := Color(0.25, 0.92, 0.95)
const INK := Color(0.05, 0.06, 0.1)
const STICK_RADIUS := 130.0
const LOOK_SPEED := 0.0045      # Bogenmass je Pixel
const SLOT_SIZE := Vector2(150, 84)

var player: Player
var weapons: Weapons
var menu: CanvasLayer

var _canvas: Control
var _font: Font
var _fingers := {}              # Finger -> Name des Knopfs, "stick" oder "look"
# Finger -> letzte Stelle. event.relative taugt im Browser nicht: Godot merkt sich dort die alte
# Stelle nach der Reihenfolge im Paket statt nach dem Finger, mit zwei Daumen springt die Sicht.
var _last := {}
var _stick_origin := Vector2.ZERO
var _stick := Vector2.ZERO
var _aim_on := false            # das Zielfernrohr bleibt an, bis man noch einmal tippt


## Nur im Browser auf Handy und Tablet; "--touch" zeigt es zum Ausprobieren auch am PC.
static func wanted() -> bool:
	if "--touch" in OS.get_cmdline_user_args():
		return true
	if not (OS.has_feature("web") and DisplayServer.is_touchscreen_available()):
		return false
	# Android meldet sich zugleich als Linux, ein iPad als Mac.
	if OS.has_feature("web_android") or OS.has_feature("web_ios"):
		return true
	return not OS.has_feature("web_windows") and not OS.has_feature("web_linuxbsd")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 8
	_font = PixelFont.bold()
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw)
	add_child(_canvas)


func _playing() -> bool:
	return player.controls and not _portrait()


func _portrait() -> bool:
	var size := _canvas.size
	return size.y > size.x


func _center(button: String) -> Vector2:
	var view := _canvas.size
	match button:
		"main":
			return view - Vector2(250, 250)
		"second":
			return view - Vector2(150, 470)
		"sprung":
			return view - Vector2(100, 105)
		"rutschen":
			return view - Vector2(450, 120)
		"dash":
			return view - Vector2(480, 310)
		"nachladen":
			return view - Vector2(390, 480)
	return Vector2.ZERO


func _radius(button: String) -> float:
	return 105.0 if button == "main" else 78.0


func _buttons() -> Array:
	var list := ["main", "second", "sprung", "rutschen", "dash"]
	if weapons.ammo.has(weapons.slot):
		list.append("nachladen")
	return list


func _slot_rect(index: int) -> Rect2:
	var x := _canvas.size.x - 24 - (4 - index) * (SLOT_SIZE.x + 8) - 112
	return Rect2(Vector2(x, 20), SLOT_SIZE)


func _pause_rect() -> Rect2:
	return Rect2(Vector2(_canvas.size.x - 24 - 100, 20), Vector2(100, SLOT_SIZE.y))


func _button_at(at: Vector2) -> String:
	if _pause_rect().grow(8).has_point(at):
		return "pause"
	for i in 4:
		if _slot_rect(i).grow(4).has_point(at):
			return "slot%d" % (i + 1)
	for button in _buttons():
		if at.distance_to(_center(button)) <= _radius(button) + 12:
			return button
	if at.x < _canvas.size.x * 0.4 and not _fingers.values().has("stick"):
		return "stick"
	return "look"


## Welche Aktion ein Knopf gerade ausloest: mit dem Haken in der Hand anders als mit Waffe.
func _action(button: String) -> String:
	match button:
		"main":
			return "haken" if weapons.slot == Weapons.HOOK else "feuer"
		"second":
			return "zip" if weapons.slot == Weapons.HOOK else "zielen"
		"stick", "look", "pause":
			return ""
	return button


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			if _playing():
				_press(event.index, event.position)
		else:
			_release(event.index)
	elif event is InputEventScreenDrag and _fingers.has(event.index) and _playing():
		var moved: Vector2 = event.position - _last[event.index]
		_last[event.index] = event.position
		if _fingers[event.index] == "stick":
			_move_stick(event.position)
		else:
			# Auch mit dem Finger auf einem Knopf kann man sich umsehen.
			_look(moved)


func _press(finger: int, at: Vector2) -> void:
	var button := _button_at(at)
	_fingers[finger] = button
	_last[finger] = at
	if button == "stick":
		_stick_origin = at
		_stick = Vector2.ZERO
	elif button == "second" and weapons.slot == Weapons.SNIPER:
		_aim_on = not _aim_on
		if _aim_on:
			Input.action_press("zielen")
		else:
			Input.action_release("zielen")
	elif _action(button) != "":
		var action := _action(button)
		_fingers[finger] = action if button in ["main", "second"] else button
		Input.action_press(action)


func _release(finger: int) -> void:
	if not _fingers.has(finger):
		return
	var held: String = _fingers[finger]
	_fingers.erase(finger)
	match held:
		"stick":
			_stick = Vector2.ZERO
			_apply_stick()
		"pause":
			# Erst beim Loslassen, sonst trifft derselbe Finger gleich einen Menueknopf.
			if player.controls:
				menu.pause.call_deferred()
		"look", "second":
			pass
		_:
			if not _fingers.values().has(held):
				Input.action_release(held)


func _move_stick(at: Vector2) -> void:
	_stick = ((at - _stick_origin) / STICK_RADIUS).limit_length(1.0)
	_apply_stick()


func _apply_stick() -> void:
	for entry in [["links", -_stick.x], ["rechts", _stick.x], ["vor", -_stick.y], ["zurueck", _stick.y]]:
		if entry[1] > 0.15:
			Input.action_press(entry[0], entry[1])
		else:
			Input.action_release(entry[0])


func _look(relative: Vector2) -> void:
	var speed: float = LOOK_SPEED * Settings.values.sensitivity
	var invert := -1.0 if Settings.values.invert_y else 1.0
	if player.camera.fov < 40.0:
		speed *= player.camera.fov / float(Settings.values.fov)    # ruhiger im Zielfernrohr
	player.yaw = wrapf(player.yaw - relative.x * speed, -PI, PI)
	player.pitch = clampf(player.pitch - relative.y * speed * invert, -1.5, 1.5)


func _release_all() -> void:
	for finger in _fingers.keys():
		var held: String = _fingers[finger]
		if held not in ["stick", "look", "pause", "second"]:
			Input.action_release(held)
	_fingers.clear()
	_stick = Vector2.ZERO
	_apply_stick()
	if _aim_on:
		_aim_on = false
		Input.action_release("zielen")


func _process(_delta: float) -> void:
	if not _playing() and (not _fingers.is_empty() or _aim_on):
		_release_all()
	elif _aim_on and weapons.slot != Weapons.SNIPER:
		_aim_on = false
		Input.action_release("zielen")
	# Hochkant darf kein Tippen zum verdeckten Menue durchkommen.
	_canvas.mouse_filter = Control.MOUSE_FILTER_STOP if _portrait() else Control.MOUSE_FILTER_IGNORE
	_canvas.queue_redraw()


func _label(at: Vector2, text: String, size: int, color := Color.WHITE) -> void:
	size = PixelFont.size(size)
	var width := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var pos := (at + Vector2(-width / 2, size * 0.35)).round()
	_canvas.draw_string_outline(_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 5, Color(0, 0, 0, 0.6))
	_canvas.draw_string(_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


func _draw() -> void:
	var view := _canvas.size
	if _portrait():
		_canvas.draw_rect(Rect2(Vector2.ZERO, view), INK)
		_label(view / 2, "Turn your phone sideways", 44)
		return
	if not player.controls:
		return
	var hook := weapons.slot == Weapons.HOOK
	var names := {"main": "SWING" if hook else ("SLASH" if weapons.slot == Weapons.KNIFE else "FIRE"),
		"second": "ZIP" if hook else ("STAB" if weapons.slot == Weapons.KNIFE else "SCOPE"),
		"sprung": "JUMP", "rutschen": "SLIDE", "dash": "DASH", "nachladen": "RELOAD"}
	for button in _buttons():
		var down: bool = _fingers.values().has(_action(button)) or (button == "second" and _aim_on)
		var at := _center(button)
		_canvas.draw_circle(at, _radius(button), Color(PINK, 0.6) if down else Color(INK, 0.4))
		_canvas.draw_arc(at, _radius(button), 0, TAU, 64, PINK if button == "main" else Color(1, 1, 1, 0.6), 4.0, true)
		_label(at, names[button], 26)
	for i in 4:
		var rect := _slot_rect(i)
		var active := i == weapons.slot
		_canvas.draw_rect(rect, Color(0.2, 0.08, 0.18, 0.85) if active else Color(INK, 0.6))
		if active:
			_canvas.draw_rect(rect, PINK, false, 4.0)
		_label(rect.get_center(), ["HOOK", "DEAGLE", "SNIPER", "KNIFE"][i], 22)
	var pause := _pause_rect()
	_canvas.draw_rect(pause, Color(INK, 0.6))
	for x in [-14, 6]:
		_canvas.draw_rect(Rect2(pause.get_center() + Vector2(x, -18), Vector2(9, 36)), Color.WHITE)
	var origin := _stick_origin if _fingers.values().has("stick") else Vector2(260, view.y - 250)
	_canvas.draw_circle(origin, STICK_RADIUS, Color(INK, 0.3))
	_canvas.draw_arc(origin, STICK_RADIUS, 0, TAU, 64, Color(1, 1, 1, 0.45), 4.0, true)
	_canvas.draw_circle(origin + _stick * STICK_RADIUS, 56.0, Color(CYAN, 0.55))
