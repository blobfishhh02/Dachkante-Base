extends RefCounted
## Einstellungen und Tastenbelegung, gespeichert in user://einstellungen.cfg.

const PATH := "user://einstellungen.cfg"
const ACTIONS := [
	["vor", "Vorwärts"], ["zurueck", "Rückwärts"], ["links", "Links"], ["rechts", "Rechts"],
	["sprung", "Springen"], ["sprint", "Gehen / Sprinten"], ["rutschen", "Rutschen / Stampfer"],
	["dash", "Dash"], ["haken", "Schwingen (halten)"], ["zip", "Zip zum Ziel"], ["neustart", "Neustart (Einzelspieler)"],
	["slot1", "Slot 1: Haken"], ["slot2", "Slot 2: Desert Eagle"], ["slot3", "Slot 3: Sniper"], ["slot4", "Slot 4: Messer"],
	["feuer", "Schießen / Stechen"], ["zielen", "Zielfernrohr / Stich"], ["nachladen", "Nachladen"],
	["inspizieren", "Waffe ansehen"], ["punkte", "Punktestand"],
]
# Maustasten duerfen doppelt belegt sein: Der Haken gilt nur in Slot 1, die Waffen nur in Slot 2 bis 4.
const HOOK_ACTIONS := ["haken", "zip"]
const WEAPON_ACTIONS := ["feuer", "zielen"]
# Zahlen unter 32 sind Maustasten, alles andere physische Tasten (Leertaste = 32).
const FIRST_KEY := 32
const DEFAULT_BINDS := {
	"vor": KEY_W, "zurueck": KEY_S, "links": KEY_A, "rechts": KEY_D, "sprung": KEY_SPACE,
	"sprint": KEY_SHIFT, "rutschen": KEY_CTRL, "dash": KEY_E, "haken": MOUSE_BUTTON_LEFT,
	"zip": MOUSE_BUTTON_RIGHT, "neustart": KEY_BACKSPACE, "slot1": KEY_1, "slot2": KEY_2, "slot3": KEY_3,
	"slot4": KEY_4, "feuer": MOUSE_BUTTON_LEFT, "zielen": MOUSE_BUTTON_RIGHT, "nachladen": KEY_R,
	"inspizieren": KEY_F, "punkte": KEY_TAB,
}
const DEFAULTS := {
	"sensitivity": 1.0, "fov": 78.0, "always_sprint": true, "camera_effects": true,
	"invert_y": false, "fullscreen": false, "player_name": "Spieler", "address": "127.0.0.1",
	"skin_pistole": 0, "skin_sniper": 0, "skin_messer": 0, "figur": 0,
}

static var values: Dictionary = DEFAULTS.duplicate()
static var binds: Dictionary = DEFAULT_BINDS.duplicate()


static func load_settings() -> void:
	values = DEFAULTS.duplicate()
	binds = DEFAULT_BINDS.duplicate()
	var file := ConfigFile.new()
	if file.load(PATH) == OK:
		for key in DEFAULTS:
			values[key] = file.get_value("allgemein", key, DEFAULTS[key])
		for action in DEFAULT_BINDS:
			binds[action] = file.get_value("tasten", action, DEFAULT_BINDS[action])
		# Aeltere Einstellungen: R gehoert jetzt zum Nachladen.
		if not file.has_section_key("tasten", "nachladen") and binds.neustart == KEY_R:
			binds.neustart = KEY_BACKSPACE
	apply()


static func save_settings() -> void:
	var file := ConfigFile.new()
	for key in values:
		file.set_value("allgemein", key, values[key])
	for action in binds:
		file.set_value("tasten", action, binds[action])
	file.save(PATH)


static func apply() -> void:
	for action in binds:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		InputMap.action_erase_events(action)
		InputMap.action_add_event(action, _event(binds[action]))
	if DisplayServer.get_name() != "headless":
		var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if values.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		if (DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN) != values.fullscreen:
			DisplayServer.window_set_mode(mode)


static func _event(code: int) -> InputEvent:
	if code < FIRST_KEY:
		var mouse := InputEventMouseButton.new()
		mouse.button_index = code
		return mouse
	var key := InputEventKey.new()
	key.physical_keycode = code
	return key


## Belegt eine Aktion neu. War die Taste schon vergeben, wird getauscht.
static func rebind(action: String, code: int) -> void:
	for other in binds:
		var shared: bool = (action in HOOK_ACTIONS and other in WEAPON_ACTIONS) \
				or (action in WEAPON_ACTIONS and other in HOOK_ACTIONS)
		if other != action and binds[other] == code and not shared:
			binds[other] = binds[action]
	binds[action] = code
	apply()
	save_settings()


static func reset() -> void:
	values = DEFAULTS.duplicate()
	binds = DEFAULT_BINDS.duplicate()
	apply()
	save_settings()


static func key_name(code: int) -> String:
	var mouse_names := {MOUSE_BUTTON_LEFT: "Linke Maustaste", MOUSE_BUTTON_RIGHT: "Rechte Maustaste",
		MOUSE_BUTTON_MIDDLE: "Mittlere Maustaste", MOUSE_BUTTON_XBUTTON1: "Maustaste 4",
		MOUSE_BUTTON_XBUTTON2: "Maustaste 5", MOUSE_BUTTON_WHEEL_UP: "Mausrad hoch",
		MOUSE_BUTTON_WHEEL_DOWN: "Mausrad runter"}
	if code < FIRST_KEY:
		return mouse_names.get(code, "Maustaste %d" % code)
	var names := {KEY_SPACE: "Leertaste", KEY_SHIFT: "Shift", KEY_CTRL: "Strg", KEY_ALT: "Alt", KEY_TAB: "Tab",
		KEY_BACKSPACE: "Rücktaste"}
	if names.has(code):
		return names[code]
	if DisplayServer.get_name() != "headless":
		code = DisplayServer.keyboard_get_keycode_from_physical(code)
	return OS.get_keycode_string(code)
