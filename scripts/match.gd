extends Node3D
## Deathmatch fuer bis zu 4 Spieler. Einer hostet und entscheidet ueber Leben, Tode und Punkte.
## Bewegung und Treffer meldet jeder Rechner selbst - gedacht fuer Runden unter Freunden.

signal started
signal ended(reason: String)
signal notice(text: String)
signal killed(killer: String, victim: String, weapon: int, tags: Array, involves_me: bool, gain: int)
signal scored(gain: int)      # eigener Kill: so viele Punkte
signal hit_confirmed(kill: bool)
signal map_changed(index: int)   # beim Gast: die Map des Hosts laden

const Settings := preload("res://scripts/settings.gd")
const Player := preload("res://scripts/player.gd")
const Weapons := preload("res://scripts/weapons.gd")
const Avatar := preload("res://scripts/avatar.gd")
const Sounds := preload("res://scripts/sounds.gd")
const Skins := preload("res://scripts/skins.gd")
const Combo := preload("res://scripts/combo.gd")
const Characters := preload("res://scripts/characters.gd")
const Shatter := preload("res://scripts/shatter.gd")
const RelayPeer := preload("res://scripts/relay_peer.gd")

const PORT := 24545
const MAX_PLAYERS := 4
const VERSION := 8
const HEALTH := 100
const RESPAWN_TIME := 2.5
const ROUND_MINUTES := [3, 5, 10]   # zur Wahl beim Hosten; wer dann die meisten Punkte hat, gewinnt
const KILL_POINTS := 100      # Grundwert, dazu kommt die Kombo
const MAX_COMBO := 20000
const SEND_INTERVAL := 1.0 / 30.0
var player: Player
var map := 0               # geladene Map, beim Host gilt sie fuer alle
var spawns: Array = []
var weapons: Weapons
var combo: Combo
var online := false
var room_code := ""        # Code des Online-Raums, leer im lokalen Netz
var roster := {}          # Nummer -> {name, skins, figur, score, kills, deaths, hp, look}
var avatars := {}         # Nummer -> Avatar (nur die anderen)
var over := false         # Runde vorbei, die Auswertung wird gezeigt
var winner := ""          # Sieger der Runde, leer bei Gleichstand
var time_left := 0.0      # Restzeit der Runde in Sekunden
var _round := 0.0         # Host: Laenge einer Runde in Sekunden
var dead_for := 0.0       # Restzeit bis zum Wiedereinstieg
var killer_name := ""

var _send := 0.0
var _last_hit := {}       # Host: Schutz gegen zu schnelle Treffer
var _respawns := {}       # Host: Nummer -> Restzeit
var _restart := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	multiplayer.peer_connected.connect(func(_id): pass)
	multiplayer.peer_disconnected.connect(_on_peer_left)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(func(): leave(_lost("Connection failed. Is the address right?")))
	multiplayer.server_disconnected.connect(func(): leave(_lost("The connection to the online server was lost." 
			if room_code and multiplayer.is_server() else "The host closed the game.")))
	weapons.hit.connect(claim_hit)


func my_id() -> int:
	return multiplayer.get_unique_id() if online else 1


func _my_info() -> Dictionary:
	var name: String = str(Settings.values.player_name).strip_edges().left(16)
	return {"name": name if name else "Player",
		"skins": Skins.KEYS.map(func(k): return Settings.values[k]), "figur": Settings.values.figur}


func host(port := PORT) -> String:
	var peer := ENetMultiplayerPeer.new()
	if peer.create_server(port, MAX_PLAYERS - 1) != OK:
		return "Can't host: port %d is already in use." % port
	multiplayer.multiplayer_peer = peer
	online = true
	room_code = ""
	_start_hosting()
	return ""


func _start_hosting() -> void:
	roster.clear()
	_add_to_roster(1, _my_info())
	var minutes: int = Settings.values.match_minutes
	_round = (minutes if minutes in ROUND_MINUTES else ROUND_MINUTES[1]) * 60.0
	time_left = _round
	_begin()
	_do_spawn(1, _pick_spawn(1))


## Online ueber das Relay. Anders als im lokalen Netz beginnt die Runde erst, wenn der Raum steht.
func host_online(code := "") -> String:
	var peer := RelayPeer.new()
	if peer.open(code if code else RelayPeer.new_code(), true) != OK:
		return "Can't reach the online server."
	peer.opened.connect(_start_hosting, CONNECT_ONE_SHOT)
	_use_relay(peer)
	return ""


func join_online(code: String) -> String:
	var room := RelayPeer.clean_code(code)
	if room == "":
		return "A room code has %d letters and digits." % RelayPeer.CODE_LENGTH
	var peer := RelayPeer.new()
	if peer.open(room, false) != OK:
		return "Can't reach the online server."
	_use_relay(peer)
	return ""


func _use_relay(peer: RelayPeer) -> void:
	multiplayer.multiplayer_peer = peer
	online = true
	room_code = peer.code
	roster.clear()


## Sagt das Relay, woran es lag, zaehlt das mehr als die allgemeine Meldung.
func _lost(fallback: String) -> String:
	var peer := multiplayer.multiplayer_peer
	return peer.error_text if peer is RelayPeer and peer.error_text else fallback


func join(address: String, port := PORT) -> String:
	var peer := ENetMultiplayerPeer.new()
	if address.strip_edges() == "" or peer.create_client(address.strip_edges(), port) != OK:
		return "That address doesn't work."
	multiplayer.multiplayer_peer = peer
	online = true
	room_code = ""
	roster.clear()
	return ""


func leave(reason := "") -> void:
	if not online:
		return
	online = false
	if multiplayer.multiplayer_peer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	for id in avatars:
		avatars[id].queue_free()
	avatars.clear()
	roster.clear()
	_respawns.clear()
	_last_hit.clear()
	over = false
	winner = ""
	dead_for = 0.0
	player.alive = true
	ended.emit(reason)


func _begin() -> void:
	over = false
	winner = ""
	dead_for = 0.0
	combo.reset()
	weapons.select(Weapons.HOOK)
	weapons.refill()
	started.emit()


func _add_to_roster(id: int, info: Dictionary) -> void:
	var used := roster.values().map(func(p): return p.look)
	var look := 0
	while look in used:
		look += 1
	roster[id] = {"name": info.name, "skins": info.skins, "figur": info.figur, "score": 0, "kills": 0, "deaths": 0, "hp": HEALTH, "look": look}


func _on_connected() -> void:
	_hello.rpc_id(1, _my_info(), VERSION)
	_begin()


@rpc("any_peer", "reliable")
func _hello(info: Dictionary, version: int) -> void:
	if not multiplayer.is_server():
		return
	var id := multiplayer.get_remote_sender_id()
	if version != VERSION or roster.size() >= MAX_PLAYERS:
		multiplayer.multiplayer_peer.disconnect_peer(id)
		return
	var look := _clean_look(info)
	look.name = str(info.get("name", "Player")).left(16)
	_add_to_roster(id, look)
	_use_map.rpc_id(id, map)      # zuerst die Map, dann die Plaetze darauf
	_roster.rpc(roster)
	_clock.rpc_id(id, time_left, over, winner)
	notice.emit("%s joined" % roster[id].name)
	_spawn.rpc(id, _pick_spawn(id))
	for other in roster:          # dem Neuen zeigen, wo die anderen stehen
		if other != id:
			var pos: Vector3 = player.global_position if other == 1 else avatars[other].target_position
			_spawn.rpc_id(id, other, pos)


## Der Neue erfaehrt, wie weit die Runde ist.
@rpc("authority", "reliable")
func _clock(seconds: float, ended_already: bool, name: String) -> void:
	time_left = seconds
	over = ended_already
	winner = name


@rpc("authority", "reliable")
func _use_map(index: int) -> void:
	map_changed.emit(index)


## Figur und Waffenskins eines Mitspielers, auf gueltige Werte gebracht.
func _clean_look(info: Dictionary) -> Dictionary:
	var skins: Variant = info.get("skins")
	if not skins is Array or skins.size() != 3:
		skins = [0, 0, 0]
	return {"skins": range(3).map(func(i): return clampi(int(skins[i]), 0, Skins.count(i + 1) - 1)),
		"figur": clampi(int(info.get("figur", 0)), 0, Characters.LIST.size() - 1)}


## Im Menue wurde etwas anderes ausgewaehlt: allen Bescheid geben.
func update_look() -> void:
	if not online or not roster.has(my_id()):
		return
	if multiplayer.is_server():
		_apply_look(1, _my_info())
	else:
		_change_look.rpc_id(1, _my_info())


@rpc("any_peer", "reliable")
func _change_look(info: Dictionary) -> void:
	if multiplayer.is_server():
		_apply_look(multiplayer.get_remote_sender_id(), info)


func _apply_look(id: int, info: Dictionary) -> void:
	if not roster.has(id):
		return
	roster[id].merge(_clean_look(info), true)
	_sync_avatars()
	_roster.rpc(roster)


@rpc("authority", "reliable")
func _roster(data: Dictionary) -> void:
	roster = data
	_sync_avatars()


func _sync_avatars() -> void:
	for id in avatars.keys():
		if not roster.has(id):
			avatars[id].queue_free()
			avatars.erase(id)
	for id in roster:
		var old: Avatar = avatars.get(id)
		if old and (old.figur != roster[id].figur or old.skins != roster[id].skins):
			old.queue_free()
			avatars.erase(id)
		if id != my_id() and not avatars.has(id):
			var avatar := Avatar.new()
			avatar.peer = id
			avatar.look_index = roster[id].look % Avatar.COLORS.size()
			avatar.display_name = roster[id].name
			avatar.skins = roster[id].skins
			avatar.figur = roster[id].figur
			avatar.target_position = old.target_position if old else Vector3(0, -50, 0)
			add_child(avatar)
			avatar.set_alive(roster[id].hp > 0)
			avatars[id] = avatar


func _on_peer_left(id: int) -> void:
	if not online or not multiplayer.is_server() or not roster.has(id):
		return
	notice.emit("%s left the game" % roster[id].name)
	roster.erase(id)
	_respawns.erase(id)
	_sync_avatars()
	_roster.rpc(roster)


## Der Platz, der am weitesten von allen lebenden Gegnern weg ist (mit etwas Zufall).
func _pick_spawn(id: int) -> Vector3:
	var best: Array = []
	for spawn: Vector3 in spawns:
		var nearest := 1000.0
		for other in roster:
			if other != id and roster[other].hp > 0:
				var pos: Vector3 = player.global_position if other == 1 else (
					avatars[other].target_position if avatars.has(other) else Vector3(0, -500, 0))
				nearest = minf(nearest, pos.distance_to(spawn))
		best.append([nearest + randf() * 25.0, spawn])
	best.sort_custom(func(a, b): return a[0] > b[0])
	return best[0][1]


@rpc("authority", "call_local", "reliable")
func _spawn(id: int, pos: Vector3) -> void:
	_do_spawn(id, pos)


func _do_spawn(id: int, pos: Vector3) -> void:
	_sync_avatars()
	if roster.has(id):
		roster[id].hp = HEALTH
	if id == my_id():
		dead_for = 0.0
		player.alive = true
		player.spawn_point = pos
		player.respawn()
		# Zur Stadtmitte schauen.
		player.yaw = atan2(pos.x, pos.z)
	elif avatars.has(id):
		avatars[id].set_alive(true)
		avatars[id].teleport(pos)


# ------------------------------------------------------------ Bewegung und Schuesse

func _physics_process(delta: float) -> void:
	if not online or multiplayer.multiplayer_peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return
	dead_for = maxf(0.0, dead_for - delta)
	if not over and roster.size() > 1:      # allein laeuft die Uhr noch nicht
		time_left = maxf(0.0, time_left - delta)
	_send -= delta
	if _send <= 0.0 and roster.has(my_id()) and roster.size() > 1:
		_send = SEND_INTERVAL
		var hooked := player.state == Player.State.SWING or player.state == Player.State.ZIP
		_state.rpc(player.global_position, player.velocity, player.yaw, player.pitch, weapons.slot,
			not player.is_on_floor(), player.state == Player.State.SLIDE, player.anchor if hooked else null)
	if multiplayer.is_server():
		_host_tick(delta)


@rpc("any_peer", "unreliable_ordered")
func _state(pos: Vector3, vel: Vector3, yaw: float, pitch: float, slot: int, airborne: bool,
		sliding: bool, anchor: Variant) -> void:
	var avatar: Avatar = avatars.get(multiplayer.get_remote_sender_id())
	if not avatar:
		return
	avatar.target_position = pos
	avatar.velocity = vel
	avatar.yaw = yaw
	avatar.pitch = pitch
	avatar.slot = slot
	avatar.airborne = airborne
	avatar.sliding = sliding
	avatar.anchor = anchor


## Eigener Schuss: Leuchtspur und Knall, auch bei den anderen.
func shot_fired(slot: int, from: Vector3, to: Vector3) -> void:
	_show_shot(slot, from, to, my_id())
	if online and roster.size() > 1:
		_remote_shot.rpc(slot, from, to)


@rpc("any_peer", "unreliable")
func _remote_shot(slot: int, from: Vector3, to: Vector3) -> void:
	_show_shot(slot, from, to, multiplayer.get_remote_sender_id())


func _show_shot(slot: int, from: Vector3, to: Vector3, shooter: int) -> void:
	var own := shooter == my_id()
	Sounds.play(self, Weapons.DATA[slot].model, null if own else from)
	var span := to - from
	if span.length() < 1.0:
		return
	var skin := 0
	if own:
		skin = Settings.values[Skins.KEYS[slot - 1]]
	elif roster.has(shooter):
		skin = roster[shooter].skins[slot - 1]
		if avatars.has(shooter):
			avatars[shooter].fire(slot)
	if Skins.shot(self, slot, skin, from, to):
		return
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.008 if slot == Weapons.PISTOL else 0.014
	mesh.bottom_radius = mesh.top_radius
	mesh.height = span.length()
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(1.0, 0.85, 0.45, 0.7)
	mesh.material = material
	var tracer := MeshInstance3D.new()
	tracer.mesh = mesh
	add_child(tracer)
	var up := span.normalized()
	var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	tracer.global_transform = Transform3D(Basis(side, up, side.cross(up)), from + span * 0.5)
	var tween := tracer.create_tween()
	tween.tween_property(material, "albedo_color:a", 0.0, 0.12 if slot == Weapons.PISTOL else 0.45)
	tween.tween_callback(tracer.queue_free)


# ------------------------------------------------------------ Treffer (der Host entscheidet)

func claim_hit(victim: int, head: bool, tags: Array) -> void:
	if not online or dead_for > 0.0 or over:
		return
	Sounds.play(self, "treffer")
	hit_confirmed.emit(false)
	var value := combo.value_with(tags)
	if multiplayer.is_server():
		_apply_hit(1, victim, weapons.slot, head, tags, value)
	else:
		_claim.rpc_id(1, victim, weapons.slot, head, tags, value)


@rpc("any_peer", "reliable")
func _claim(victim: int, weapon: int, head: bool, tags: Array, value: int) -> void:
	if multiplayer.is_server():
		_apply_hit(multiplayer.get_remote_sender_id(), victim, weapon, head, tags, value)


func _apply_hit(attacker: int, victim: int, weapon: int, head: bool, tags: Array, value: int) -> void:
	if attacker == victim or over or not Weapons.DATA.has(weapon):
		return
	if not roster.has(attacker) or not roster.has(victim) or roster[attacker].hp <= 0 or roster[victim].hp <= 0:
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - _last_hit.get(attacker, -10.0) < Weapons.DATA[weapon].interval * 0.6:
		return
	_last_hit[attacker] = now
	_health.rpc(victim, maxi(0, roster[victim].hp - Weapons.damage(weapon, head, tags)))
	if roster[victim].hp <= 0:
		_respawns[victim] = RESPAWN_TIME
		_died.rpc(victim, attacker, weapon, tags.slice(0, 5), KILL_POINTS + clampi(value, 0, MAX_COMBO))


## Aus der Welt gefallen.
func report_fall() -> void:
	if not online or dead_for > 0.0:
		return
	dead_for = RESPAWN_TIME
	player.alive = false
	if multiplayer.is_server():
		_apply_fall(1)
	else:
		_fell.rpc_id(1)


@rpc("any_peer", "reliable")
func _fell() -> void:
	if multiplayer.is_server():
		_apply_fall(multiplayer.get_remote_sender_id())


func _apply_fall(id: int) -> void:
	if not roster.has(id) or roster[id].hp <= 0:
		return
	_health.rpc(id, 0)
	_respawns[id] = RESPAWN_TIME
	_died.rpc(id, id, -1, [], 0)


@rpc("authority", "call_local", "reliable")
func _health(id: int, value: int) -> void:
	if roster.has(id):
		roster[id].hp = value


@rpc("authority", "call_local", "reliable")
func _died(victim: int, attacker: int, weapon: int, tags: Array, gain: int) -> void:
	if not roster.has(victim) or not roster.has(attacker):
		return
	var me := my_id()
	roster[victim].deaths += 1
	if attacker != victim:
		roster[attacker].kills += 1
		roster[attacker].score += gain
	if victim == me:
		killer_name = "" if attacker == victim else roster[attacker].name
		dead_for = RESPAWN_TIME
		player.alive = false
	elif avatars.has(victim):
		var avatar: Avatar = avatars[victim]
		if weapon >= 0 and avatar.alive:     # nicht bei Abstuerzen
			var from: Vector3 = player.global_position if attacker == me else \
					(avatars[attacker].global_position if avatars.has(attacker) else avatar.global_position)
			var push := (avatar.global_position - from) * Vector3(1, 0, 1)
			Shatter.burst(self, avatar.global_position, roster[victim].figur, push.normalized())
			Sounds.play(self, "zerplatzen", avatar.global_position)
		avatar.set_alive(false)
	if attacker == me and victim != me:
		hit_confirmed.emit(true)
		combo.reset()           # eingeloest
		Sounds.play(self, "kill")
		scored.emit(gain)
	killed.emit(roster[attacker].name, roster[victim].name, weapon, tags, me == victim or me == attacker, gain)


func _host_tick(delta: float) -> void:
	for id in _respawns.keys():
		_respawns[id] -= delta
		if _respawns[id] <= 0.0 and not over:
			_respawns.erase(id)
			_spawn.rpc(id, _pick_spawn(id))
	if not over and time_left <= 0.0:
		_restart = 8.0
		_end_round.rpc(_leader())
	elif over:
		_restart -= delta
		if _restart <= 0.0:
			_new_round.rpc(_round)
			_respawns.clear()
			for id in roster:
				_spawn.rpc(id, _pick_spawn(id))


## Name des Spielers mit den meisten Punkten; leer, wenn sich mehrere die Spitze teilen.
func _leader() -> String:
	var best := -1
	var name := ""
	for p: Dictionary in roster.values():
		if p.score > best:
			best = p.score
			name = p.name
		elif p.score == best:
			name = ""
	return name


@rpc("authority", "call_local", "reliable")
func _end_round(name: String) -> void:
	over = true
	winner = name
	time_left = 0.0


@rpc("authority", "call_local", "reliable")
func _new_round(seconds: float) -> void:
	time_left = seconds
	over = false
	winner = ""
	for id in roster:
		roster[id].score = 0
		roster[id].kills = 0
		roster[id].deaths = 0
		roster[id].hp = HEALTH
