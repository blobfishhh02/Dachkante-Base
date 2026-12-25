extends MultiplayerPeerExtension
## Mehrspieler ueber das Relay in relay/ (WebSocket). Fuer Godot verhaelt er sich wie ENet:
## der Host ist die 1, Gaeste reden nur mit ihm und er reicht weiter. Das geht auch im Browser.
## Pakete werden gesammelt und hoechstens 30 Mal je Sekunde verschickt, weil Cloudflare jede
## Nachricht zaehlt.

signal opened       # der Raum steht, bzw. man ist drin

## Adresse des eigenen Workers, z. B. "wss://ledgefire-relay.NAME.workers.dev".
## Solange sie leer ist, gibt es kein Online-Spiel (im Browser dann gar keinen Mehrspieler).
const URL := ""
const CODE_LETTERS := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"    # ohne I, O, 0 und 1
const CODE_LENGTH := 5
const FLUSH_MSEC := 33
const PING_MSEC := 20000
const CONNECT_MSEC := 10000
const HEADER := 10

var code := ""
var error_text := ""      # warum die Verbindung nicht (mehr) steht, soweit das Relay es sagt

var _socket := WebSocketPeer.new()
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


static func new_code() -> String:
	var result := ""
	for i in CODE_LENGTH:
		result += CODE_LETTERS[randi() % CODE_LETTERS.length()]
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
	_socket.inbound_buffer_size = 1 << 19
	_socket.outbound_buffer_size = 1 << 19
	var result := _socket.connect_to_url("%s/room/%s%s" % [address(), room, "?host" if hosting else ""])
	if result == OK:
		_status = MultiplayerPeer.CONNECTION_CONNECTING
		_started = Time.get_ticks_msec()
	return result


func _poll() -> void:
	if _status == MultiplayerPeer.CONNECTION_DISCONNECTED:
		return
	_socket.poll()
	var now := Time.get_ticks_msec()
	while _socket.get_available_packet_count() > 0:
		var data := _socket.get_packet()
		if _socket.was_string_packet():
			_control(data.get_string_from_utf8())
		else:
			_unpack(data)
		if _status == MultiplayerPeer.CONNECTION_DISCONNECTED:
			return
	var state := _socket.get_ready_state()
	if state == WebSocketPeer.STATE_CLOSED:
		_status = MultiplayerPeer.CONNECTION_DISCONNECTED
	elif _status == MultiplayerPeer.CONNECTION_CONNECTING and now - _started > CONNECT_MSEC:
		error_text = "Can't reach the online server."
		_close()
	elif state == WebSocketPeer.STATE_OPEN:
		if now - _flushed >= FLUSH_MSEC:
			_flush()
		if now - _pinged >= PING_MSEC:
			_pinged = now
			_socket.send_text("ping")


func _control(text: String) -> void:
	var data: Variant = JSON.parse_string(text) if text != "pong" else null
	if not data is Dictionary:
		return
	match data.get("t"):
		"welcome":
			_id = int(data.id)
			_status = MultiplayerPeer.CONNECTION_CONNECTED
			if not _host:
				peer_connected.emit(1)
			opened.emit()
		"join":
			if _refuse:
				_disconnect_peer(int(data.id), true)
			else:
				peer_connected.emit(int(data.id))
		"leave":
			peer_disconnected.emit(int(data.id))
		"error":
			error_text = str(data.get("reason", ""))
			_socket.close()
			_status = MultiplayerPeer.CONNECTION_DISCONNECTED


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
	if _outgoing.get_size() == 0 or _socket.get_ready_state() != WebSocketPeer.STATE_OPEN:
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
	_socket.send_text(JSON.stringify({"t": "kick", "id": peer}))
	if not force:
		peer_disconnected.emit(peer)


func _close() -> void:
	if _status == MultiplayerPeer.CONNECTION_DISCONNECTED:
		return
	_flush()
	_socket.close()
	_socket.poll()
	_status = MultiplayerPeer.CONNECTION_DISCONNECTED
	_incoming.clear()
