extends MultiplayerPeerExtension
## Mehrspieler ueber das Relay in api/relay.js (WebSocket). Fuer Godot verhaelt er sich wie ENet:
## der Host ist die 1, Gaeste reden nur mit ihm und er reicht weiter. Das geht auch im Browser.
## Pakete werden gesammelt und hoechstens 30 Mal je Sekunde verschickt.
## Vercel trennt jede Verbindung nach fuenf Minuten: kurz vorher wird eine neue aufgebaut, die den
## Platz uebernimmt. Bricht sie von selbst ab, wird ebenfalls neu verbunden.

signal opened       # der Raum steht, bzw. man ist drin

const URL := "wss://ledgefire.vercel.app/api/relay"
const CODE_LETTERS := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"    # ohne I, O, 0 und 1
const NEW_LETTERS := "ABCDEFHJKLMNPRSTUVWXYZ234579"    # neue Codes: ohne G, Q, 6 und 8, in der Pixelschrift zu leicht verwechselt
const CODE_LENGTH := 5
const FLUSH_MSEC := 33
const PING_MSEC := 20000
const CONNECT_MSEC := 15000
const ROTATE_MSEC := 270000     # neu verbinden, bevor Vercel nach 300 s trennt
const RETRY_MSEC := 700
const LOST_MSEC := 12000        # so lange wird nach einem Abbruch neu versucht
const JOIN_TRIES := 6           # der Raum kann auf einer anderen Instanz liegen
const HEADER := 10

var code := ""
var error_text := ""      # warum die Verbindung nicht (mehr) steht, soweit das Relay es sagt

var _socket: WebSocketPeer
var _next: WebSocketPeer      # die neue Verbindung, waehrend die alte noch laeuft
var _token := ""              # Schluessel, um den eigenen Platz wieder zu uebernehmen
var _ready := false           # das Relay hat diese Verbindung angenommen
var _connected_at := 0
var _tried_at := 0
var _lost_at := 0             # 0: nichts verloren
var _tries := 0
var _status := MultiplayerPeer.CONNECTION_DISCONNECTED
var _id := 0
var _host := false
var _target := 0
var _channel := 0
var _mode := MultiplayerPeer.TRANSFER_MODE_RELIABLE
var _refuse := false
var _incoming: Array = []     # [Absender, Modus, Kanal, Daten]
var _outgoing := StreamPeerBuffer.new()
var _flushed := 0
var _pinged := 0
var _started := 0


## Adresse des Relays; "--relay=ws://127.0.0.1:8787" ersetzt sie zum Testen.
static func address() -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--relay="):
			return arg.trim_prefix("--relay=")
	return URL


## "--rotate=3000" verbindet zum Testen schon nach 3 s neu.
static func rotate_msec() -> int:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--rotate="):
			return int(arg.trim_prefix("--rotate="))
	return ROTATE_MSEC


static func new_code() -> String:
	var result := ""
	for i in CODE_LENGTH:
		result += NEW_LETTERS[randi() % NEW_LETTERS.length()]
	return result


## Macht aus dem Getippten einen Code; leer, wenn es keiner sein kann.
static func clean_code(text: String) -> String:
	var result := text.strip_edges().to_upper()
	if result.length() != CODE_LENGTH:
		return ""
	for letter in result:
		if not letter in CODE_LETTERS:
			return ""
	return result


func open(room: String, hosting: bool) -> Error:
	code = room
	_host = hosting
	_id = 1 if hosting else 0
	_socket = _dial()
	var result := OK if _socket else ERR_CANT_CONNECT
	if result == OK:
		_status = MultiplayerPeer.CONNECTION_CONNECTING
		_started = Time.get_ticks_msec()
	return result


## Neue Verbindung; mit Schluessel uebernimmt sie den alten Platz.
func _dial() -> WebSocketPeer:
	var socket := WebSocketPeer.new()
	socket.inbound_buffer_size = 1 << 19
	socket.outbound_buffer_size = 1 << 19
	var query := "?room=%s&role=%s" % [code, "host" if _host else "join"]
	if _token:
		query += "&id=%d&token=%s" % [_id, _token]
	_tried_at = Time.get_ticks_msec()
	return socket if socket.connect_to_url(address() + query) == OK else null


func _poll() -> void:
	if _status == MultiplayerPeer.CONNECTION_DISCONNECTED:
		return
	var now := Time.get_ticks_msec()
	if _next:
		_next.poll()     # gelesen wird sie erst, wenn die alte fertig ist
	if _socket:
		var socket := _socket
		socket.poll()
		while socket == _socket and socket.get_available_packet_count() > 0:
			var data := socket.get_packet()
			if socket.was_string_packet():
				_control(data.get_string_from_utf8())
			else:
				_unpack(data)
			if _status == MultiplayerPeer.CONNECTION_DISCONNECTED:
				return
	if _status == MultiplayerPeer.CONNECTION_CONNECTING:
		_poll_connecting(now)
	else:
		_poll_connected(now)


func _poll_connecting(now: int) -> void:
	if now - _started > CONNECT_MSEC or (not _socket and _tries >= JOIN_TRIES):
		if error_text == "":
			error_text = "Can't reach the online server."
		_drop()
	elif not _socket:
		if now - _tried_at >= RETRY_MSEC:
			_socket = _dial()
			_tries += 1
	elif _socket.get_ready_state() == WebSocketPeer.STATE_CLOSED:
		_drop()


func _poll_connected(now: int) -> void:
	var alive := _socket != null and _socket.get_ready_state() == WebSocketPeer.STATE_OPEN
	if _next and _next.get_ready_state() == WebSocketPeer.STATE_CLOSED:
		_next = null
	# Die alte Verbindung ist weg: die neue rueckt nach, sobald sie steht.
	if _next and (not _socket or _socket.get_ready_state() == WebSocketPeer.STATE_CLOSED):
		_switch()
		return
	if _socket and _socket.get_ready_state() == WebSocketPeer.STATE_CLOSED:
		_socket = null
		_ready = false
	if (not _ready or not alive) and _lost_at == 0 and not _socket:
		_lost_at = now
	if _lost_at and now - _lost_at > LOST_MSEC:
		_drop()
		return
	var due := not _socket or (_ready and now - _connected_at > rotate_msec())
	if due and not _next and now - _tried_at >= RETRY_MSEC:
		_next = _dial()
	if alive and _ready:
		if now - _flushed >= FLUSH_MSEC:
			_flush()
		if now - _pinged >= PING_MSEC:
			_pinged = now
			_socket.send_text("ping")


func _switch() -> void:
	if _socket:
		_socket.close()
	_socket = _next
	_next = null
	_ready = false


## Endgueltig getrennt.
func _drop() -> void:
	for socket in [_socket, _next]:
		if socket:
			socket.close()
	_socket = null
	_next = null
	_status = MultiplayerPeer.CONNECTION_DISCONNECTED


func _control(text: String) -> void:
	var data: Variant = JSON.parse_string(text) if text != "pong" else null
	if not data is Dictionary:
		return
	match data.get("t"):
		"welcome":
			_id = int(data.id)
			_token = str(data.token)
			_ready = true
			_lost_at = 0
			_connected_at = Time.get_ticks_msec()
			if _status == MultiplayerPeer.CONNECTION_CONNECTING:
				_status = MultiplayerPeer.CONNECTION_CONNECTED
				error_text = ""
				if not _host:
					peer_connected.emit(1)
				opened.emit()
		"moved":         # die neue Verbindung hat uebernommen
			if _next:
				_switch()
		"end":           # hinausgeworfen, oder der Host ist gegangen
			_drop()
		"join":
			if _refuse:
				_disconnect_peer(int(data.id), true)
			else:
				peer_connected.emit(int(data.id))
		"leave":
			peer_disconnected.emit(int(data.id))
		"error":
			var reason := str(data.get("reason", ""))
			_socket.close()
			_socket = null
			_ready = false
			if _status == MultiplayerPeer.CONNECTION_CONNECTING:
				error_text = reason
				# Nur beim Beitreten lohnt ein neuer Versuch.
				if _host or reason != "No game with that code.":
					_drop()


func _unpack(data: PackedByteArray) -> void:
	var at := 0
	while at + HEADER <= data.size():
		var length := data.decode_u32(at + 6)
		if at + HEADER + length > data.size():
			return
		_incoming.append([data.decode_s32(at), data.decode_u8(at + 4), data.decode_u8(at + 5),
				data.slice(at + HEADER, at + HEADER + length)])
		at += HEADER + length


func _flush() -> void:
	if _outgoing.get_size() == 0 or not _ready or not _socket \
			or _socket.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return
	_socket.send(_outgoing.data_array)
	_outgoing.clear()
	_flushed = Time.get_ticks_msec()


func _put_packet_script(buffer: PackedByteArray) -> Error:
	if _status != MultiplayerPeer.CONNECTION_CONNECTED:
		return ERR_UNCONFIGURED
	if _outgoing.get_size() + buffer.size() > 1 << 17:
		_flush()
	_outgoing.put_32(_target)
	_outgoing.put_u8(_mode)
	_outgoing.put_u8(_channel)
	_outgoing.put_u32(buffer.size())
	_outgoing.put_data(buffer)
	return OK


func _get_available_packet_count() -> int:
	return _incoming.size()


func _get_packet_script() -> PackedByteArray:
	return _incoming.pop_front()[3] if not _incoming.is_empty() else PackedByteArray()


# Die naechsten drei beschreiben das Paket, das _get_packet_script als naechstes liefert.
func _get_packet_peer() -> int:
	return _incoming[0][0] if not _incoming.is_empty() else 0


func _get_packet_mode() -> MultiplayerPeer.TransferMode:
	return _incoming[0][1] as MultiplayerPeer.TransferMode if not _incoming.is_empty() \
			else MultiplayerPeer.TRANSFER_MODE_RELIABLE


func _get_packet_channel() -> int:
	return _incoming[0][2] if not _incoming.is_empty() else 0


func _get_max_packet_size() -> int:
	return 1 << 17


func _set_target_peer(peer: int) -> void:
	_target = peer


func _set_transfer_channel(channel: int) -> void:
	_channel = channel


func _get_transfer_channel() -> int:
	return _channel


func _set_transfer_mode(mode: MultiplayerPeer.TransferMode) -> void:
	_mode = mode


func _get_transfer_mode() -> MultiplayerPeer.TransferMode:
	return _mode


func _get_unique_id() -> int:
	return _id


func _is_server() -> bool:
	return _host


func _is_server_relay_supported() -> bool:
	return true


func _set_refuse_new_connections(enable: bool) -> void:
	_refuse = enable


func _is_refusing_new_connections() -> bool:
	return _refuse


func _get_connection_status() -> MultiplayerPeer.ConnectionStatus:
	return _status


func _disconnect_peer(peer: int, force: bool) -> void:
	_flush()
	if _socket:
		_socket.send_text(JSON.stringify({"t": "kick", "id": peer}))
	if not force:
		peer_disconnected.emit(peer)


func _close() -> void:
	if _status == MultiplayerPeer.CONNECTION_DISCONNECTED:
		return
	_flush()
	if _socket and _socket.get_ready_state() == WebSocketPeer.STATE_OPEN:
		_socket.send_text(JSON.stringify({"t": "bye"}))
		_socket.poll()
	_drop()
	_incoming.clear()
