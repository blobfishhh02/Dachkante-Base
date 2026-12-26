extends CanvasLayer
## Hauptmenue, Pausenmenue und Einstellungen.

signal restart_requested
signal map_chosen(index: int)
signal playing_changed(playing: bool)

const Settings := preload("res://scripts/settings.gd")
const Player := preload("res://scripts/player.gd")
const Weapons := preload("res://scripts/weapons.gd")
const Match := preload("res://scripts/match.gd")
const Skins := preload("res://scripts/skins.gd")
const Characters := preload("res://scripts/characters.gd")
const Avatar := preload("res://scripts/avatar.gd")
const Outline := preload("res://scripts/outline.gd")
const PixelFont := preload("res://scripts/pixelfont.gd")
const Maps := preload("res://scripts/maps.gd")
const Sounds := preload("res://scripts/sounds.gd")
const RelayPeer := preload("res://scripts/relay_peer.gd")

enum Screen { NONE, MAIN, PAUSE, SETTINGS, ONLINE, SKINS, CHARACTER, PRACTICE }

# Ein dunkler Balken links mit schraeger pinker Kante, keine runden Ecken.
const INK := Color(0.05, 0.06, 0.1)
const PAPER := Color(0.91, 0.91, 0.93)
const PINK := Color(1.0, 0.25, 0.55)
const PINK_FILL := Color(0.85, 0.18, 0.45)
const CYAN := Color(0.3, 0.9, 0.95)
const GREY := Color(0.6, 0.61, 0.68)
const SLANT := 130.0          # so viel schmaler ist der Balken unten als oben

var player: Player
var weapons: Weapons
var game: Match

var practicing := false       # Uebungsmodus gestartet
var chosen_map := 0            # eigene Wahl fuer Uebung und Hosten
var _lan := false              # am PC: lokales Netz statt Online-Raum
var _map := 0                  # gerade geladene Map, fuer die Kamera im Hintergrund
var _screen := Screen.MAIN
var _back_to := Screen.MAIN
var _sample: Node            # Hoerprobe der Lautstaerkeregler
var _root: Control
var _shade: ColorRect
var _panel: PanelContainer
var _holder: Control          # Balken samt Inhalt, faehrt beim Oeffnen herein
var _backdrop: Control
var _width := 0.0             # gezeichnete Breite, gleitet zur Breite des Inhalts
var _box: VBoxContainer
var _waiting_for := ""
var _bind_buttons := {}
var _tab := 0
var _orbit: Camera3D
var _angle := 0.6
var _message := ""
var _preview: Node3D
var _skin_weapon := 0
var _skin_scroll := 0
var _font: Font
var _font_bold: Font


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 5
	_orbit = Camera3D.new()
	_orbit.fov = 55
	_orbit.far = 900
	_orbit.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_orbit)

	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.theme = _make_theme()
	add_child(_root)
	_shade = ColorRect.new()
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_shade)
	_holder = Control.new()
	_holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_holder)
	_backdrop = Control.new()
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_backdrop.draw.connect(_draw_backdrop)
	_holder.add_child(_backdrop)
	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	_panel.custom_minimum_size.x = 620
	_holder.add_child(_panel)
	show_screen(Screen.MAIN)


func _flat(color: Color, left := 14.0, top := 6.0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.content_margin_left = left
	style.content_margin_right = 14
	style.content_margin_top = top
	style.content_margin_bottom = top
	return style


func _make_theme() -> Theme:
	_font = PixelFont.regular()
	_font_bold = PixelFont.bold()
	var theme := Theme.new()
	theme.default_font = _font
	theme.default_font_size = PixelFont.size(30) if Settings.touch else 20     # am Handy lesbar

	var clear := Color(0, 0, 0, 0)
	theme.set_stylebox("normal", "Button", _flat(clear))
	theme.set_stylebox("hover", "Button", _flat(PINK_FILL))
	var focus := _flat(clear)
	focus.set_border_width_all(2)
	focus.border_color = CYAN
	theme.set_stylebox("focus", "Button", focus)
	theme.set_stylebox("pressed", "Button", _flat(Color(0.65, 0.12, 0.34)))
	# "disabled" markiert den offenen Reiter (Waffenwahl).
	var open := _flat(clear)
	open.border_width_bottom = 4
	open.border_color = PINK
	theme.set_stylebox("disabled", "Button", open)
	theme.set_color("font_color", "Button", PAPER)
	theme.set_color("font_disabled_color", "Button", Color.WHITE)
	for state in ["font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		theme.set_color(state, "Button", Color.WHITE)

	# Tastenbelegung: als Feld erkennbar, auch ohne Maus darauf.
	theme.set_type_variation("KeyButton", "Button")
	theme.set_stylebox("normal", "KeyButton", _flat(Color(1, 1, 1, 0.07)))

	theme.set_color("font_color", "Label", PAPER)
	theme.set_stylebox("panel", "TabContainer", _flat(clear, 0.0, 16.0))
	theme.set_stylebox("tabbar_background", "TabContainer", _flat(clear, 0.0, 0.0))
	theme.set_stylebox("tab_selected", "TabContainer", open)
	theme.set_stylebox("tab_unselected", "TabContainer", _flat(clear))
	theme.set_stylebox("tab_hovered", "TabContainer", _flat(Color(1, 1, 1, 0.07)))
	theme.set_stylebox("tab_focus", "TabContainer", _flat(clear))
	theme.set_color("font_selected_color", "TabContainer", Color.WHITE)
	theme.set_color("font_unselected_color", "TabContainer", GREY)
	theme.set_color("font_hovered_color", "TabContainer", PAPER)

	theme.set_stylebox("normal", "LineEdit", _flat(Color(1, 1, 1, 0.07)))
	var typing := _flat(clear)
	typing.set_border_width_all(2)
	typing.border_color = CYAN
	theme.set_stylebox("focus", "LineEdit", typing)
	theme.set_color("font_color", "LineEdit", PAPER)
	theme.set_color("caret_color", "LineEdit", CYAN)

	# Schalter sollen nicht den gelben Balken der Knoepfe erben.
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		theme.set_stylebox(state, "CheckButton", _flat(clear, 0.0))
	theme.set_stylebox("focus", "CheckButton", _flat(Color(1, 1, 1, 0.07), 0.0))

	theme.set_stylebox("slider", "HSlider", _flat(Color(1, 1, 1, 0.15), 0.0, 2.0))
	theme.set_stylebox("grabber_area", "HSlider", _flat(PINK, 0.0, 2.0))
	theme.set_stylebox("grabber_area_highlight", "HSlider", _flat(PINK, 0.0, 2.0))

	# Den Balken selbst zeichnet _draw_backdrop; rechts bleibt Platz fuer die Schraege.
	var panel := _flat(Color(0, 0, 0, 0), 80.0, 40.0)
	panel.content_margin_right = SLANT + 30.0
	theme.set_stylebox("panel", "PanelContainer", panel)
	return theme


## Schraeger Balken: oben breit, unten um SLANT schmaler, pinke Kante und tuerkise Linie daneben.
func _draw_backdrop() -> void:
	var height := _backdrop.size.y
	var top := Vector2(_width, 0)
	var bottom := Vector2(_width - SLANT, height)
	_backdrop.draw_colored_polygon(PackedVector2Array([Vector2.ZERO, top, bottom, Vector2(0, height)]), Color(INK, 0.93))
	_backdrop.draw_line(top, bottom, PINK, 8.0, true)
	_backdrop.draw_line(top + Vector2(18, 0), bottom + Vector2(18, 0), CYAN, 2.0, true)


func _set_width(width: float) -> void:
	_width = width
	_backdrop.queue_redraw()


## Balken gleitet auf die neue Breite, die Eintraege kommen nacheinander von links.
func _animate_in(opening: bool) -> void:
	var width := maxf(_panel.get_combined_minimum_size().x, _panel.custom_minimum_size.x)
	if opening:
		_set_width(width)
		_holder.position.x = -width
		create_tween().tween_property(_holder, "position:x", 0.0, 0.35).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	else:
		create_tween().tween_method(_set_width, _width, width, 0.3).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	var delay := 0.08 if opening else 0.0
	for child: Control in _box.get_children():
		var rest := Vector2(14, 0) if child is Button and child.has_focus() else Vector2.ZERO
		child.offset_transform_enabled = true
		child.offset_transform_position = Vector2(-60, 0)
		child.modulate.a = 0.0
		var tween := child.create_tween().set_parallel()
		tween.tween_property(child, "offset_transform_position", rest, 0.28) \
				.set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_property(child, "modulate:a", 1.0, 0.18).set_delay(delay)
		delay += 0.035


## Der ausgewaehlte Knopf rueckt ein Stueck nach rechts.
func _nudge(button: Button, x: float) -> void:
	if button.is_inside_tree():
		button.offset_transform_enabled = true
		button.create_tween().tween_property(button, "offset_transform_position", Vector2(x, 0), 0.12) \
				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func start_game() -> void:
	show_screen(Screen.NONE)


## Fuer den Pause-Knopf am Handy.
func pause() -> void:
	show_screen(Screen.PAUSE)


func show_screen(screen: Screen) -> void:
	# Nur beim Wechsel animieren, nicht wenn z. B. ein Skin angeklickt wird.
	var previous := _screen if _box else Screen.NONE
	_screen = screen
	if screen == Screen.MAIN:
		practicing = false
	_waiting_for = ""
	_bind_buttons.clear()
	if _box:
		_panel.remove_child(_box)
		_box.queue_free()
		_box = null
	var playing := screen == Screen.NONE
	_root.visible = not playing
	# Im Mehrspieler laeuft die Welt hinter dem Menue weiter.
	get_tree().paused = not playing and not _online()
	_preview = null
	if player:
		player.controls = playing
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if playing and not Settings.touch else Input.MOUSE_MODE_VISIBLE
	var in_main := screen in [Screen.MAIN, Screen.ONLINE, Screen.PRACTICE] \
			or (screen in [Screen.SETTINGS, Screen.SKINS, Screen.CHARACTER] and _back_to == Screen.MAIN)
	if in_main:
		_orbit.make_current()
	elif player:
		player.camera.make_current()
	_shade.color = Color(0, 0, 0, 0.15 if in_main else 0.45)
	playing_changed.emit(playing)
	if playing:
		return
	_box = VBoxContainer.new()
	_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_box.add_theme_constant_override("separation", 4)
	_panel.add_child(_box)
	match screen:
		Screen.MAIN:
			_title("LEDGEFIRE", 128, PAPER)
			if _message:
				_title(_message, 22, CYAN)
			_gap(28)
			_entry("Practice", func(): show_screen(Screen.PRACTICE)).grab_focus()
			# Im Browser geht Mehrspieler nur ueber das Relay, und "Quit" gibt es dort nicht.
			if not OS.has_feature("web") or RelayPeer.address():
				_entry("Multiplayer", func(): _message = ""; show_screen(Screen.ONLINE))
			_entry("Character", _open_character)
			_entry("Weapon Skins", _open_skins)
			_entry("Settings", _open_settings)
			_gap(28)
			if not OS.has_feature("web"):
				_entry("Quit", func(): get_tree().quit())
			var updater := get_node_or_null("/root/Updater")
			if updater and updater.build:
				_title("Build %d" % updater.build, 14, GREY)
		Screen.PAUSE:
			_title("PAUSED", 84)
			if _online() and game.room_code:
				_title("Room code: %s" % game.room_code, 26, CYAN)
			_gap(20)
			_entry("Resume", start_game).grab_focus()
			if not _online():
				_entry("Back to Start", func(): restart_requested.emit(); start_game())
			_entry("Character", _open_character)
			_entry("Weapon Skins", _open_skins)
			_entry("Settings", _open_settings)
			_gap(28)
			if _online():
				_entry("Leave Match", func(): game.leave())
			else:
				_entry("Main Menu", func(): show_screen(Screen.MAIN))
			if not OS.has_feature("web"):
				_entry("Quit", func(): get_tree().quit())
		Screen.SETTINGS:
			_build_settings()
		Screen.ONLINE:
			_build_online()
		Screen.PRACTICE:
			_build_practice()
		Screen.SKINS:
			_build_skins()
		Screen.CHARACTER:
			_build_character()
	# Breite wieder auf den neuen Inhalt zusammenziehen.
	_panel.offset_right = 0.0
	if screen != previous:
		_animate_in(previous == Screen.NONE)
	else:
		_set_width(maxf(_panel.get_combined_minimum_size().x, _panel.custom_minimum_size.x))


func show_main(message := "") -> void:
	_message = message
	show_screen(Screen.MAIN)


func _online() -> bool:
	return game != null and game.online


func _build_online() -> void:
	_title("Multiplayer", 56)
	_gap(12)
	if not Settings.touch:       # am Handy braucht die Meldung darunter den Platz
		_title("Deathmatch for up to %d players. Build a combo, get a kill, most points when time runs out wins." % Match.MAX_PLAYERS, 18)
	# Online-Raum (auch Handy und Browser) oder, nur am PC, direkt im lokalen Netz.
	var relay := RelayPeer.address() != ""
	var lan := not relay or (_lan and not OS.has_feature("web"))
	if relay and not OS.has_feature("web"):
		var row := HBoxContainer.new()
		_box.add_child(row)
		for choice in [["Online", false], ["Local network", true]]:
			var button := _button(choice[0], func():
				game.leave()
				_lan = choice[1]
				_message = ""
				show_screen(Screen.ONLINE), row)
			button.custom_minimum_size.x = 250
			if _lan == choice[1]:
				_mark(button)
	var name_edit := _edit("Your name", "player_name", 16)
	_gap(12)
	_title("Map (used when you host)", 18, GREY)
	_map_picker(Screen.ONLINE)
	_gap(8)
	_title("Round length (used when you host)", 18, GREY)
	_time_picker()
	_gap(8)
	_button("Host Game", func():
		_connect(game.host() if lan else game.host_online()))
	if lan:
		var addresses := Array(IP.get_local_addresses()).filter(func(a):
			return a.begins_with("192.168.") or a.begins_with("10.") or (a.begins_with("172.") and int(a.get_slice(".", 1)) in range(16, 32)))
		_title("Your address on the local network: %s" % (", ".join(addresses) if addresses else "unknown"), 16)
		_gap(20)
		_edit("Host address", "address", 64)
	else:
		_gap(20)
		_edit("Room code", "room", RelayPeer.CODE_LENGTH)
	_button("Join", func():
		_connect(game.join(Settings.values.address) if lan else game.join_online(Settings.values.room)))
	if _message:
		_title(_message, 20, CYAN)
	_gap(20)
	_button("Back", func(): game.leave(); _message = ""; show_screen(Screen.MAIN))
	if not Settings.touch:       # sonst springt am Handy sofort die Tastatur auf
		name_edit.grab_focus()


## Nach "Host Game" oder "Join": Fehler zeigen, oder warten, bis die Runde beginnt.
func _connect(error: String) -> void:
	_message = error
	if not error:
		if Settings.touch:       # Vollbild geht nur direkt nach einem Tippen
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		if _screen == Screen.NONE:     # im lokalen Netz laeuft die Runde beim Host sofort
			return
		_message = "Connecting …"
	show_screen(Screen.ONLINE)


func _build_practice() -> void:
	_title("Practice", 56)
	_gap(12)
	_title("Choose a map.", 18)
	_map_picker(Screen.PRACTICE)
	_gap(24)
	_entry("Start", func():
		practicing = true
		if Settings.touch:       # Vollbild geht nur direkt nach einem Tippen
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		restart_requested.emit()
		start_game()).grab_focus()
	_button("Back", func(): show_screen(Screen.MAIN))


func _time_picker() -> void:
	var row := HBoxContainer.new()
	_box.add_child(row)
	for minutes: int in Match.ROUND_MINUTES:
		var button := _button("%d min" % minutes, func():
			Settings.values.match_minutes = minutes
			Settings.save_settings()
			show_screen(Screen.ONLINE), row)
		button.custom_minimum_size.x = 164
		if Settings.values.match_minutes == minutes:
			_mark(button)


## Die Maps nebeneinander; die gewaehlte wird sofort geladen und hinter dem Menue gezeigt.
func _map_picker(screen: Screen) -> void:
	var row := HBoxContainer.new()
	_box.add_child(row)
	for i in Maps.LIST.size():
		var button := _button(Maps.LIST[i].name, func():
			choose_map(i)
			show_screen(screen), row)
		button.custom_minimum_size.x = 250
		if chosen_map == i:
			_mark(button)


func choose_map(index: int) -> void:
	chosen_map = clampi(index, 0, Maps.LIST.size() - 1)
	map_chosen.emit(chosen_map)


func use_map(index: int) -> void:
	_map = index


func _edit(text: String, key: String, limit: int) -> LineEdit:
	var edit := LineEdit.new()
	edit.text = str(Settings.values[key])
	edit.max_length = limit
	edit.text_changed.connect(func(value):
		Settings.values[key] = value
		Settings.save_settings())
	_row(_box, text, edit)
	return edit


func _open_skins() -> void:
	_back_to = _screen
	show_screen(Screen.SKINS)


func _build_skins() -> void:
	_title("Weapon Skins", 56)
	_gap(12)
	var weapon_row := HBoxContainer.new()
	_box.add_child(weapon_row)
	for i in 3:
		var button := _button(Weapons.NAMES[i + 1], func(): _skin_weapon = i; show_screen(Screen.SKINS), weapon_row)
		button.custom_minimum_size.x = 200
		button.disabled = i == _skin_weapon
	var row := HBoxContainer.new()
	_box.add_child(row)
	var key: String = Skins.KEYS[_skin_weapon]
	var chosen := clampi(Settings.values[key], 0, Skins.count(_skin_weapon + 1) - 1)
	# 34 Eintraege: die Liste scrollt und bleibt beim Neuaufbau an ihrer Stelle.
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(300, 480)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	row.add_child(scroll)
	var list := GridContainer.new()
	list.columns = 1
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	var selected: Button
	for i in Skins.count(_skin_weapon + 1):
		var button := _button(Skins.skin_name(_skin_weapon + 1, i), func():
			_skin_scroll = scroll.scroll_vertical
			Settings.values[key] = i
			Settings.save_settings()
			weapons.apply_skins()
			game.update_look()
			show_screen(Screen.SKINS), list)
		button.custom_minimum_size.x = 260
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.mouse_filter = Control.MOUSE_FILTER_PASS      # am Handy ueber die Knoepfe wischen
		if chosen == i:
			_mark(button)
			selected = button
	var side := VBoxContainer.new()
	row.add_child(side)
	side.add_child(_make_preview(_skin_weapon + 1, chosen))
	var text := Label.new()
	text.text = Skins.description(_skin_weapon + 1, chosen)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size = Vector2(520, 0)
	text.add_theme_color_override("font_color", GREY)
	side.add_child(text)
	_button("Back", func(): show_screen(_back_to))
	selected.grab_focus.call_deferred()
	_restore_scroll.call_deferred(scroll, selected)


## Die Liste erst setzen, wenn die Groessen feststehen.
func _restore_scroll(scroll: ScrollContainer, selected: Button) -> void:
	await get_tree().process_frame
	if is_instance_valid(scroll) and is_instance_valid(selected):
		scroll.scroll_vertical = _skin_scroll
		scroll.ensure_control_visible(selected)


func _open_character() -> void:
	_back_to = _screen
	show_screen(Screen.CHARACTER)


func _build_character() -> void:
	_title("Character", 56)
	_gap(12)
	var row := HBoxContainer.new()
	_box.add_child(row)
	var list := GridContainer.new()
	list.columns = 1
	row.add_child(list)
	for i in Characters.LIST.size():
		var button := _button(Characters.LIST[i][0], func():
			Settings.values.figur = i
			Settings.save_settings()
			weapons.apply_skins()
			game.update_look()
			show_screen(Screen.CHARACTER), list)
		button.custom_minimum_size.x = 260
		if Settings.values.figur == i:
			_mark(button)
	var model: Node3D = load(Characters.model_path(Settings.values.figur)).instantiate()
	model.rotation.y = PI - 0.45          # mit dem Gesicht zur Kamera anfangen
	row.add_child(_preview_box(model, Vector2i(420, 480), Vector3(0, 0.98, 4.1), 30.0, 0.0))
	var animation: AnimationPlayer = model.find_child("AnimationPlayer", true, false)
	animation.play("idle")
	_button("Back", func(): show_screen(_back_to)).grab_focus()


## Drehende Vorschau der Waffe mit dem gewaehlten Skin.
func _make_preview(weapon: int, skin: int) -> Control:
	var model: Node3D = load("res://models/weapons/%s.glb" % Weapons.DATA[weapon].model).instantiate()
	Avatar.hide_hands(model)
	Skins.apply(model, skin, weapon)
	var fx := Skins.Fx.driver(model)
	if fx:
		fx.demo = true        # Schuss- und Schlageffekte in der Vorschau vorfuehren
	model.position.z = [0.09, 0.27, 0.11][weapon - 1]
	var distance: float = [0.72, 2.6, 0.78][weapon - 1]
	var height: float = [0.08, 0.08, 0.08][weapon - 1]
	return _preview_box(model, Vector2i(520, 420), Vector3(distance, height, 0), 30.0, PI / 2)


## Kleine eigene 3D-Welt, in der sich das Modell dreht.
func _preview_box(model: Node3D, size: Vector2i, eye: Vector3, fov: float, turn: float) -> Control:
	var container := SubViewportContainer.new()
	var viewport := SubViewport.new()
	viewport.size = size
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.msaa_3d = Viewport.MSAA_4X
	container.add_child(viewport)
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.24, 0.27, 0.36)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.85, 0.88, 1.0)
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.sky = Sky.new()
	environment.sky.sky_material = ProceduralSkyMaterial.new()
	var world := WorldEnvironment.new()
	world.environment = environment
	viewport.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 40, 0)
	viewport.add_child(sun)
	_preview = Node3D.new()
	viewport.add_child(_preview)
	_preview.add_child(model)
	var camera := Camera3D.new()
	camera.fov = fov
	camera.position = eye
	camera.rotation = Vector3(-0.08 if turn != 0.0 else 0.0, turn, 0)
	viewport.add_child(camera)
	camera.make_current()
	return container


func _open_settings() -> void:
	_back_to = _screen
	show_screen(Screen.SETTINGS)


func _title(text: String, size: int, color := PAPER) -> void:
	var label := Label.new()
	label.text = text
	if size >= 40:
		label.add_theme_font_override("font", _font_bold)
	else:
		# Fliesstext umbrechen, statt das Menue in die Breite zu ziehen.
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.x = 400
	if Settings.touch and size < 40:
		size = 30
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", PixelFont.size(size))
	_box.add_child(label)


func _gap(height: int) -> void:
	var space := Control.new()
	space.custom_minimum_size.y = height
	_box.add_child(space)


func _button(text: String, action: Callable, parent: Control = null) -> Button:
	var button := Button.new()
	button.text = text
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size = Vector2(340, 0)
	button.pressed.connect(action)
	if Settings.touch:       # in Listen etwas flacher, sonst passen die Skins nicht auf den Schirm
		button.custom_minimum_size.y = 58 if parent is GridContainer else 72
		button.add_theme_font_size_override("font_size", PixelFont.size(30))
	# Maus und Tastatur teilen sich eine Auswahl; beim Tippen bleibt das Textfeld aktiv.
	button.mouse_entered.connect(func():
		if not button.disabled and not get_viewport().gui_get_focus_owner() is LineEdit:
			button.grab_focus())
	button.focus_entered.connect(_nudge.bind(button, 14.0))
	button.focus_exited.connect(_nudge.bind(button, 0.0))
	(parent if parent else _box).add_child(button)
	return button


## Grosser Eintrag in Haupt- und Pausenmenue.
func _entry(text: String, action: Callable) -> Button:
	var button := _button(text.to_upper(), action)
	button.add_theme_font_override("font", _font_bold)
	button.add_theme_font_size_override("font_size", 40)
	if Settings.touch:
		button.custom_minimum_size.y = 84     # mit dem Daumen treffbar
	return button


## Die gewaehlte Zeile in einer Liste.
func _mark(button: Button) -> void:
	var style := _flat(Color(1, 1, 1, 0.07))
	style.border_width_left = 6
	style.border_color = PINK
	button.add_theme_stylebox_override("normal", style)
	button.add_theme_color_override("font_color", Color.WHITE)


func _row(parent: Control, text: String, control: Control) -> void:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.text = text
	label.custom_minimum_size = Vector2(400, 0)
	row.add_child(label)
	control.custom_minimum_size = Vector2(300, 56 if Settings.touch else 0)     # mit dem Daumen treffbar
	row.add_child(control)
	parent.add_child(row)


func _build_settings() -> void:
	_title("Settings", 56)
	_gap(12)
	var tabs := TabContainer.new()
	tabs.custom_minimum_size = Vector2(740, 520)
	_box.add_child(tabs)

	var scroll := ScrollContainer.new()
	scroll.name = "Controls"
	tabs.add_child(scroll)
	if Settings.touch:       # ohne Tastatur gibt es nichts zu belegen
		tabs.set_tab_hidden(0, true)
		_tab = 1
	var keys := VBoxContainer.new()
	keys.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	keys.add_theme_constant_override("separation", 6)
	scroll.add_child(keys)
	for entry in Settings.ACTIONS:
		var action: String = entry[0]
		var button := Button.new()
		button.theme_type_variation = "KeyButton"
		button.pressed.connect(_wait_for_key.bind(action))
		_bind_buttons[action] = button
		_row(keys, entry[1], button)
	_refresh_binds()

	var general := VBoxContainer.new()
	general.name = "General"
	general.add_theme_constant_override("separation", 14)
	tabs.add_child(general)
	_slider(general, "Look sensitivity" if Settings.touch else "Mouse sensitivity", "sensitivity", 0.2, 3.0, 0.05)
	_slider(general, "Field of view", "fov", 60.0, 100.0, 1.0)
	_check(general, "Always sprint", "always_sprint")
	_check(general, "Camera effects (tilt, bob)", "camera_effects")
	_check(general, "Invert look Y" if Settings.touch else "Invert mouse Y", "invert_y")
	_outline_colors(general)
	if not Settings.touch:
		_check(general, "Fullscreen", "fullscreen")

	var sound := VBoxContainer.new()
	sound.name = "Sound"
	sound.add_theme_constant_override("separation", 14)
	tabs.add_child(sound)
	_volume(sound, "Master volume (%)", "volume", "combo")
	_volume(sound, "Weapons (%)", "volume_weapons", "pistole")
	_volume(sound, "Movement (%)", "volume_movement", "doppelsprung")
	_volume(sound, "Hits and kills (%)", "volume_hits", "kill")
	_volume(sound, "Combo and power-ups (%)", "volume_rewards", "powerup")

	tabs.current_tab = _tab
	tabs.tab_changed.connect(func(i): _tab = i)
	_button("Restore Defaults", func(): Settings.reset(); Outline.refresh(); show_screen(Screen.SETTINGS))
	_button("Back", func(): show_screen(_back_to)).grab_focus()


## Lautstaerkeregler, der beim Verstellen eine Hoerprobe spielt.
func _volume(parent: Control, text: String, key: String, sample: String) -> void:
	_slider(parent, text, key, 0.0, 100.0, 5.0).value_changed.connect(func(_value):
		if is_instance_valid(_sample):
			_sample.queue_free()
		_sample = Sounds.play(self, sample))


func _slider(parent: Control, text: String, key: String, low: float, high: float, step: float) -> HSlider:
	var box := HBoxContainer.new()
	var slider := HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = step
	slider.value = Settings.values[key]
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var number := Label.new()
	number.custom_minimum_size = Vector2(60, 0)
	number.text = str(int(slider.value)) if step >= 1.0 else str(slider.value)
	slider.value_changed.connect(func(v):
		Settings.values[key] = v
		number.text = str(int(v)) if step >= 1.0 else str(v)
		Settings.save_settings())
	box.add_child(slider)
	box.add_child(number)
	_row(parent, text, box)
	return slider


## Farbfelder fuer den Umriss der Gegner, das erste schaltet ihn aus.
func _outline_colors(parent: Control) -> void:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	var fields: Array[Button] = []
	var mark := func():
		for i in fields.size():
			var chosen: bool = i == int(Settings.values.outline)
			var style := StyleBoxFlat.new()
			style.bg_color = Outline.COLORS[i][1] if i > 0 else Color(0, 0, 0, 0.35)
			style.border_color = PAPER if chosen else Color(0, 0, 0, 0.5)
			style.set_border_width_all(4 if chosen else 1)
			for state in ["normal", "hover", "pressed", "focus"]:
				fields[i].add_theme_stylebox_override(state, style)
	for i in Outline.COLORS.size():
		var field := Button.new()
		field.custom_minimum_size = Vector2(60 if i == 0 else 36, 36)
		field.tooltip_text = Outline.COLORS[i][0]
		field.text = Outline.COLORS[i][0] if i == 0 else ""
		field.pressed.connect(func():
			Settings.values.outline = i
			Outline.refresh()
			Settings.save_settings()
			mark.call())
		fields.append(field)
		box.add_child(field)
	mark.call()
	_row(parent, "Enemy outline", box)


func _check(parent: Control, text: String, key: String) -> void:
	var check := CheckButton.new()
	check.button_pressed = Settings.values[key]
	check.toggled.connect(func(on):
		Settings.values[key] = on
		Settings.apply()
		Settings.save_settings())
	_row(parent, text, check)


func _wait_for_key(action: String) -> void:
	_refresh_binds()
	_waiting_for = action
	_bind_buttons[action].text = "Press a key … (Esc cancels)"


func _refresh_binds() -> void:
	for action in _bind_buttons:
		_bind_buttons[action].text = Settings.key_name(Settings.binds[action])


func _input(event: InputEvent) -> void:
	if _waiting_for != "":
		var code := 0
		if event is InputEventKey and event.pressed and not event.echo:
			code = 0 if event.physical_keycode == KEY_ESCAPE else event.physical_keycode
		elif event is InputEventMouseButton and event.pressed:
			code = event.button_index
		else:
			return
		if code:
			Settings.rebind(_waiting_for, code)
		_waiting_for = ""
		_refresh_binds()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE:
		match _screen:
			Screen.NONE:
				show_screen(Screen.PAUSE)
			Screen.PAUSE:
				start_game()
			Screen.SETTINGS, Screen.SKINS, Screen.CHARACTER:
				show_screen(_back_to)
			Screen.ONLINE:
				game.leave()
				show_screen(Screen.MAIN)
			Screen.PRACTICE:
				show_screen(Screen.MAIN)
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	# Beim Wegklicken aus dem Fenster pausieren.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and _screen == Screen.NONE and _root:
		show_screen.call_deferred(Screen.PAUSE)


func _process(delta: float) -> void:
	if is_instance_valid(_preview):
		_preview.rotation.y += delta * 0.7
	if _orbit.current:
		_angle += delta * 0.05
		var orbit: Dictionary = Maps.LIST[_map].orbit
		_orbit.position = Vector3(cos(_angle) * orbit.radius, orbit.height, sin(_angle) * orbit.radius)
		_orbit.look_at(orbit.look)
