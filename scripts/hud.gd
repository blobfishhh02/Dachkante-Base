extends CanvasLayer
## Anzeige im Spiel, komplett selbst gezeichnet: Fadenkreuz, Inventar, Leben, Munition,
## Kombo, Punktestand und Kill-Meldungen.

const Player := preload("res://scripts/player.gd")
const PixelFont := preload("res://scripts/pixelfont.gd")
const Weapons := preload("res://scripts/weapons.gd")
const Match := preload("res://scripts/match.gd")
const Combo := preload("res://scripts/combo.gd")
const Settings := preload("res://scripts/settings.gd")
const Sounds := preload("res://scripts/sounds.gd")

const PINK := Color(1.0, 0.25, 0.55)
const CYAN := Color(0.25, 0.92, 0.95)
const GOLD := Color(1.0, 0.82, 0.3)
const DIM := Color(1, 1, 1, 0.55)
const INK := Color(0.05, 0.06, 0.1)
const TAPE_ANGLE := -0.0384    # 2,2 Grad, wie der Streifen auf der Website
const PANEL := Color(0.05, 0.06, 0.1, 0.72)
const HOOK_PIXELS := [
	".......####..",
	".........###.",
	".##.......##.",
	"#..##########",
	".##.......##.",
	".........###.",
	".......####..",
]

var player: Player
var weapons: Weapons
var powerups: Node
var game: Match
var combo: Combo

var _canvas: Control
var _font: Font
var _bold: Font
var _box := StyleBoxFlat.new()
var _marker := 0.0
var _marker_kill := false
var _feed: Array = []       # [Textteile [Text, hervorgehoben], Restzeit, betrifft mich]
var _popup := 0             # zuletzt eingeloeste Punkte
var _popup_time := 0.0
var _lost := 0
var _lost_time := 0.0
var _pulse := 0.0
var _shown_health := 100.0


func _ready() -> void:
	_font = PixelFont.regular()
	_bold = PixelFont.bold()
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw)
	add_child(_canvas)
	combo.changed.connect(func(): _pulse = 1.0)
	combo.lost.connect(func(value):
		_lost = value
		_lost_time = 1.6)
	game.scored.connect(func(gain):
		_popup = gain
		_popup_time = 2.2)
	game.killed.connect(_on_killed)
	game.notice.connect(func(text): _feed.append([[[text, false]], 5.0, false]))
	game.ended.connect(func(_reason):
		_feed.clear()
		_popup_time = 0.0)
	game.hit_confirmed.connect(func(kill):
		_marker = 0.45 if kill else 0.18
		_marker_kill = kill)


func _on_killed(killer: String, victim: String, weapon: int, tags: Array, mine: bool, gain: int) -> void:
	var parts: Array = [[victim, false], ["fell", true]]
	if weapon >= 0:
		parts = [[killer, false], [Weapons.NAMES[weapon], true], [victim, false]]
		if tags:
			parts.append([", ".join(tags), true])
	if gain > 0:
		parts.append(["+%d" % gain, true])
	_feed.append([parts, 6.0, mine])
	if _feed.size() > 5:
		_feed.pop_front()


func _process(delta: float) -> void:
	_marker -= delta
	_popup_time -= delta
	_lost_time -= delta
	_pulse = move_toward(_pulse, 0.0, delta * 4.0)
	for entry in _feed:
		entry[1] -= delta
	_feed = _feed.filter(func(e): return e[1] > 0.0)
	_canvas.queue_redraw()


# ------------------------------------------------------------ Zeichenhilfen

func _panel(rect: Rect2, color := PANEL, border := Color.TRANSPARENT, radius := 8) -> void:
	_box.bg_color = color
	_box.border_color = border
	_box.set_border_width_all(2 if border.a > 0.0 else 0)
	_box.set_corner_radius_all(radius)
	_canvas.draw_style_box(_box, rect)


## Text mit Umriss; "align": 0 links, 0.5 mittig, 1 rechts von "at". "at.y" ist die Grundlinie.
func _text(at: Vector2, text: String, size: int, color := Color.WHITE, align := 0.0, bold := false) -> float:
	var font: Font = _bold if bold else _font
	size = PixelFont.size(size)
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var pos := (at - Vector2(width * align, 0)).round()
	_canvas.draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 5, Color(0, 0, 0, 0.55 * color.a))
	_canvas.draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
	return width


func _draw() -> void:
	var view := _canvas.size
	_draw_cross(view)
	_draw_powerups(view)
	_draw_slots(view)
	_draw_combo(view)
	_draw_feed(view)
	if not Settings.touch:       # dort liegen die Knoepfe
		_text(Vector2(view.x - 24, view.y - 24), "%d km/h" % roundi(player.velocity.length() * 3.6), 18, DIM, 1.0)
	if game.online:
		_draw_match(view)
	elif combo.total > 0:
		_panel(Rect2(20, 18, 210, 70))
		_text(Vector2(34, 48), "SCORE  %d" % combo.total, 22, Color.WHITE, 0.0, true)
		_text(Vector2(34, 74), "Best combo %d" % combo.best, 16, DIM)


func _draw_cross(view: Vector2) -> void:
	var center := view / 2
	if weapons.scoped:
		# Zielfernrohr: alles ausserhalb des Kreises schwarz.
		var radius := view.y * 0.46
		_canvas.draw_arc(center, radius + view.length() * 0.5, 0, TAU, 128, Color.BLACK, view.length(), false)
		_canvas.draw_arc(center, radius, 0, TAU, 128, Color.BLACK, 6.0, true)
		_canvas.draw_line(Vector2(center.x - radius, center.y), Vector2(center.x + radius, center.y), Color.BLACK, 1.5)
		_canvas.draw_line(Vector2(center.x, center.y - radius), Vector2(center.x, center.y + radius), Color.BLACK, 1.5)
		_canvas.draw_circle(center, 2.0, Color(1.0, 0.2, 0.3))
	elif player.alive:
		if weapons.slot == Weapons.HOOK:
			_canvas.draw_circle(center, 2.5, Color(1, 1, 1, 0.8))
		else:
			for dir in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
				_canvas.draw_line(center + dir * 4.0, center + dir * 11.0, Color(0.4, 1.0, 0.6), 2.0)
			_canvas.draw_circle(center, 1.2, Color(0.4, 1.0, 0.6))
	if _marker > 0.0:
		var color := Color(1.0, 0.25, 0.25) if _marker_kill else Color.WHITE
		for dir in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			_canvas.draw_line(center + dir * 7.0, center + dir * 17.0, color, 3.0)
	if weapons.is_reloading():
		_canvas.draw_arc(center, 24.0, -PI / 2, -PI / 2 + TAU * weapons.reload_progress(), 48, CYAN, 3.0, true)
	# Der Ring sitzt dort, wo der Haken wirklich greifen wird.
	if player.alive and player.has_aim and not weapons.scoped and not player.camera.is_position_behind(player.aim_point):
		var pos := player.camera.unproject_position(player.aim_point)
		if Rect2(Vector2.ZERO, view).has_point(pos):
			var strong := 1.0 if weapons.slot == Weapons.HOOK else 0.45
			_canvas.draw_arc(pos, 10, 0, TAU, 32, Color(PINK, strong), 2.5, true)


func _draw_slots(view: Vector2) -> void:
	var size := Vector2(152, 56)
	var gap := 8.0
	var x := view.x - 24 - size.x * 4 - gap * 3
	var y := view.y - 112
	# Am Handy zeichnet touch.gd die Plaetze oben, hier bleibt nur die Munition daneben.
	for i in (0 if Settings.touch else 4):
		var rect := Rect2(Vector2(x + i * (size.x + gap), y), size)
		var active := i == weapons.slot
		_panel(rect, Color(0.12, 0.08, 0.16, 0.85) if active else PANEL, PINK if active else Color.TRANSPARENT)
		_text(rect.position + Vector2(8, 17), Settings.key_name(Settings.binds["slot%d" % (i + 1)]), 13, DIM)
		_draw_icon(i, rect.position + Vector2(size.x / 2, 24), Color.WHITE if active else DIM)
		_text(rect.position + Vector2(size.x / 2, 49), Weapons.NAMES[i], 13, Color.WHITE if active else DIM, 0.5)

	if weapons.ammo.has(weapons.slot):
		var left: int = weapons.ammo[weapons.slot]
		var full: int = Weapons.DATA[weapons.slot].ammo
		var right := view.x - 24
		if Settings.touch:
			y = 186.0            # oben rechts, unten ist alles voller Knoepfe
		if weapons.is_reloading():
			_text(Vector2(right, y - 18), "Reloading …", 28, CYAN, 1.0, true)
		else:
			var width := _text(Vector2(right, y - 16), "/ %d" % full, 22, DIM, 1.0)
			_text(Vector2(right - width - 8, y - 16), str(left), 52, PINK if left == 0 else Color.WHITE, 1.0, true)
		for i in full:
			_panel(Rect2(right - (full - i) * 11.0, y - 10, 7, 5), Color.WHITE if i < left else Color(1, 1, 1, 0.18),
					Color.TRANSPARENT, 2)


## Kleine Symbole fuer die vier Slots.
func _draw_icon(index: int, c: Vector2, color: Color) -> void:
	match index:
		0:
			# Wurfhaken als Pixel-Art: ein "#" ist ein Kaestchen von 3 x 3 Pixeln.
			for row in HOOK_PIXELS.size():
				for col in HOOK_PIXELS[row].length():
					if HOOK_PIXELS[row][col] == "#":
						_canvas.draw_rect(Rect2((c + Vector2(col * 3 - 19, row * 3 - 11)).round(), Vector2(3, 3)), color)
		1:
			_canvas.draw_rect(Rect2(c + Vector2(-15, -9), Vector2(30, 7)), color)
			_canvas.draw_colored_polygon([c + Vector2(-13, -2), c + Vector2(-3, -2), c + Vector2(-8, 11),
					c + Vector2(-17, 11)], color)
		2:
			_canvas.draw_colored_polygon([c + Vector2(-27, -3), c + Vector2(-13, -3), c + Vector2(-13, 3),
					c + Vector2(-20, 3), c + Vector2(-27, 8)], color)          # Schaft
			_canvas.draw_rect(Rect2(c + Vector2(-13, -3), Vector2(19, 6)), color)   # Gehaeuse
			_canvas.draw_rect(Rect2(c + Vector2(6, -2), Vector2(18, 3)), color)     # Lauf
			_canvas.draw_rect(Rect2(c + Vector2(24, -3), Vector2(3, 5)), color)     # Muendung
			_canvas.draw_rect(Rect2(c + Vector2(-11, -10), Vector2(18, 4)), color)  # Zielfernrohr
			for x in [-8, 2]:
				_canvas.draw_rect(Rect2(c + Vector2(x, -6), Vector2(2, 3)), color)
			_canvas.draw_rect(Rect2(c + Vector2(-2, 3), Vector2(5, 6)), color)      # Magazin
			_canvas.draw_colored_polygon([c + Vector2(-12, 3), c + Vector2(-8, 3), c + Vector2(-11, 10),
					c + Vector2(-15, 10)], color)                              # Griff
		3:
			_canvas.draw_colored_polygon([c + Vector2(-22, -7), c + Vector2(8, -3), c + Vector2(8, 5),
					c + Vector2(-12, 3)], color)
			_canvas.draw_rect(Rect2(c + Vector2(8, -6), Vector2(3, 14)), color)
			_canvas.draw_rect(Rect2(c + Vector2(11, -2), Vector2(13, 6)), color)


func _draw_combo(view: Vector2) -> void:
	var middle := view.x / 2
	if combo.count > 0:
		var bottom := view.y - 176     # ueber den Waffenplaetzen, sonst kreuzt der Text sie
		var color := CYAN.lerp(GOLD, clampf(combo.factor() / 8.0, 0.0, 1.0))
		_text(Vector2(middle, bottom - 54), "  +  ".join(combo.recent), 16, DIM, 0.5)
		var size := 44 + int(_pulse * 10.0)
		var width := _text(Vector2(middle - 8, bottom - 10), str(combo.value()), size, color, 0.5, true)
		_text(Vector2(middle + width / 2 + 4, bottom - 10), "×%d" % combo.factor(), 24, PINK, 0.0, true)
		# Zeitbalken: laeuft er leer, ist die Kombo im Mehrspieler weg.
		_panel(Rect2(middle - 110, bottom + 2, 220, 6), Color(0, 0, 0, 0.45), Color.TRANSPARENT, 3)
		_panel(Rect2(middle - 110, bottom + 2, 220 * combo.time_left(), 6),
				PINK if combo.time_left() < 0.35 else color, Color.TRANSPARENT, 3)
		if game.online:
			_text(Vector2(middle, bottom + 28), "Get a kill to bank the points", 14, DIM, 0.5)
	elif _lost_time > 0.0 and _lost > 0:
		_text(Vector2(middle, view.y - 176), "Combo lost  (%d)" % _lost, 20,
				Color(1.0, 0.45, 0.45, minf(1.0, _lost_time)), 0.5)
	if _popup_time > 0.0:
		var fade := minf(1.0, _popup_time * 2.0)
		var rise := (2.2 - _popup_time) * 14.0
		_text(Vector2(middle, view.y * 0.34 - rise), "+%d" % _popup, 56, Color(GOLD, fade), 0.5, true)


## Laufende Power-ups oben in der Mitte, mit Restzeit.
func _draw_powerups(view: Vector2) -> void:
	if not powerups:
		return
	var y := 30.0
	for kind in powerups.KINDS:
		if not powerups.has(kind.key):
			continue
		var left: float = powerups.active[kind.key]
		var title: String = "%s  %d s" % [kind.name, ceili(left)]
		if kind.key == "silent":
			title += "  ·  %d kills" % powerups.kills_left
		var middle := view.x / 2
		_text(Vector2(middle, y), title, 22, kind.color, 0.5, true)
		_panel(Rect2(middle - 110, y + 10, 220, 6), Color(0, 0, 0, 0.45), Color.TRANSPARENT, 3)
		_panel(Rect2(middle - 110, y + 10, 220 * clampf(left / kind.time, 0.0, 1.0), 6), kind.color,
				Color.TRANSPARENT, 3)
		y += 44


## Kill-Meldungen als schraege pinke Streifen wie das Band auf der Website: Namen weiss,
## Waffe, Tricks und Punkte dunkel. Eigene Meldungen haben eine hellblaue Kante.
func _draw_feed(view: Vector2) -> void:
	var size := PixelFont.size(18)
	var gap := 16.0
	var y := 240.0 if Settings.touch else 36.0     # am Handy liegen oben rechts die Waffenknoepfe
	for entry in _feed:
		var fade := minf(1.0, entry[1])
		var widths: Array = entry[0].map(func(part):
			return _bold.get_string_size(part[0].to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
		var width: float = gap * (widths.size() - 1)
		for w: float in widths:
			width += w
		# Gedreht um die Mitte des Textes; rechts laeuft der Streifen aus dem Bild.
		var middle := Vector2(view.x - 30 - width / 2, y)
		_canvas.draw_set_transform(middle, TAPE_ANGLE)
		var left := -width / 2 - 18
		var length := width / 2 + view.x - middle.x + 20 - left
		_canvas.draw_rect(Rect2(left, -17, length, 34), Color(PINK, fade))
		if entry[2]:
			_canvas.draw_rect(Rect2(left, 17, length, 4), Color(CYAN, fade))
		var x := -width / 2
		for i in widths.size():
			var part: Array = entry[0][i]
			_canvas.draw_string(_bold, Vector2(x, 7).round(), part[0].to_upper(), HORIZONTAL_ALIGNMENT_LEFT,
					-1, size, Color(INK if part[1] else Color.WHITE, fade))
			x += widths[i] + gap
		y += 44
	_canvas.draw_set_transform(Vector2.ZERO)


func _ranking() -> Array:
	var list: Array = game.roster.keys()
	list.sort_custom(func(a, b):
		var x: Dictionary = game.roster[a]
		var z: Dictionary = game.roster[b]
		return x.score > z.score or (x.score == z.score and x.deaths < z.deaths))
	return list


func _draw_match(view: Vector2) -> void:
	var me: Dictionary = game.roster.get(game.my_id(), {})
	if me.is_empty():
		return
	# Punktestand oben links: ein Balken je Spieler bis zum Ziel.
	var ranking := _ranking()
	_panel(Rect2(20, 18, 290, 40 + ranking.size() * 34))
	var seconds := ceili(game.time_left)
	var urgent := seconds <= 30 and not game.over
	_text(Vector2(34, 42), "TIME", 14, DIM)
	_text(Vector2(296, 44), "%d:%02d" % [seconds / 60, seconds % 60], 22, PINK if urgent else Color.WHITE, 1.0, true)
	# Die Balken zeigen den Abstand zum Fuehrenden.
	var top := 1
	for p: Dictionary in game.roster.values():
		top = maxi(top, p.score)
	var y := 56.0
	for id in ranking:
		var p: Dictionary = game.roster[id]
		var color: Color = PINK if id == game.my_id() else CYAN
		_text(Vector2(34, y + 14), p.name, 17, Color.WHITE, 0.0, id == game.my_id())
		_text(Vector2(296, y + 14), str(p.score), 17, Color.WHITE, 1.0, true)
		_panel(Rect2(34, y + 20, 262, 4), Color(1, 1, 1, 0.14), Color.TRANSPARENT, 2)
		_panel(Rect2(34, y + 20, 262 * clampf(float(p.score) / top, 0.0, 1.0), 4), color,
				Color.TRANSPARENT, 2)
		y += 34

	# Leben unten links.
	_shown_health = lerpf(_shown_health, me.hp, 0.2)
	var health_color := Color(1.0, 0.3, 0.35) if me.hp <= 40 else Color(0.4, 1.0, 0.6)
	_panel(Rect2(20, view.y - 78, 300, 58))
	_text(Vector2(34, view.y - 34), str(me.hp), 34, health_color, 0.0, true)
	_panel(Rect2(106, view.y - 54, 198, 12), Color(1, 1, 1, 0.14), Color.TRANSPARENT, 4)
	_panel(Rect2(106, view.y - 54, 198 * clampf(_shown_health / Match.HEALTH, 0.0, 1.0), 12), health_color,
			Color.TRANSPARENT, 4)

	var middle := view.x / 2
	if not player.alive:
		_canvas.draw_rect(Rect2(Vector2.ZERO, view), Color(0.25, 0.0, 0.05, 0.28))
		var reason := "Eliminated by %s" % game.killer_name if game.killer_name else "You fell"
		_text(Vector2(middle, view.y * 0.6), reason, 34, Color.WHITE, 0.5, true)
		_text(Vector2(middle, view.y * 0.6 + 38), "Respawn in %.1f s" % game.dead_for, 20, DIM, 0.5)
	elif game.roster.size() < 2:
		_text(Vector2(middle, view.y * 0.62), "Waiting for players …", 24, DIM, 0.5)
		if game.room_code:
			_text(Vector2(middle, view.y * 0.62 + 46), "Room code: %s" % game.room_code, 34, CYAN, 0.5, true)

	if game.over or Input.is_action_pressed("punkte"):
		var rect := Rect2(middle - 310, view.y * 0.2, 620, 120 + ranking.size() * 44)
		_panel(rect, Color(0.05, 0.06, 0.1, 0.94), PINK, 14)
		var title := "Scoreboard"
		if game.over:
			title = "%s wins!" % game.winner if game.winner else "Draw!"
		_text(Vector2(middle, rect.position.y + 48), title, 34, GOLD if game.over else Color.WHITE, 0.5, true)
		var head := rect.position.y + 86
		var columns := [[rect.position.x + 380, "SCORE"], [rect.position.x + 480, "KILLS"], [rect.position.x + 570, "DEATHS"]]
		_text(Vector2(rect.position.x + 40, head), "PLAYER", 13, DIM)
		for column in columns:
			_text(Vector2(column[0], head), column[1], 13, DIM, 1.0)
		var row := head + 38
		for id in ranking:
			var p: Dictionary = game.roster[id]
			var color: Color = PINK if id == game.my_id() else Color.WHITE
			_text(Vector2(rect.position.x + 40, row), p.name, 22, color, 0.0, true)
			var values := [p.score, p.kills, p.deaths]
			for i in 3:
				_text(Vector2(columns[i][0], row), str(values[i]), 22, color, 1.0)
			row += 44
