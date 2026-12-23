extends MultiplayerPeerExtension
## Koop ueber den Vermittler auf der Website: alle verbinden sich nach draussen, niemand braucht offene Ports.
## Text-Nachrichten steuern (code/id/join/leave/err), Binaer-Nachrichten sind Spielpakete.

signal room_ready(code: String)
signal failed(why: String)

const MAX_PACKET := 1 << 18

var code := ""
var _ws := WebSocketPeer.new()
var _host := false
var _id := 0
var _status := MultiplayerPeer.CONNECTION_CONNECTING
var _in: Array = []  # [absender, daten]
var _target := 0
var _mode := MultiplayerPeer.TRANSFER_MODE_RELIABLE
var _channel := 0
var _refuse := false
var _peers := {}
var _t0 := Time.get_ticks_msec()


## Macht aus "abc.trycloudflare.com" oder einem kopierten Link die Socket-Adresse
static func socket_url(address: String) -> String:
	var a := address.strip_edges()
	var plain := a.begins_with("http://") or a.begins_with("ws://")
	for p in ["https://", "http://", "wss://", "ws://"]:
		a = a.trim_prefix(p)
	a = a.get_slice("/", 0).get_slice("#", 0)
	return ("ws://" if plain else "wss://") + a + "/spiel"


func open(address: String, room := "") -> Error:
	_host = room == ""
	_id = 1 if _host else 0
	code = room.to_upper()
	_ws.inbound_buffer_size = 1 << 20
	_ws.outbound_buffer_size = 1 << 20
	_ws.max_queued_packets = 4096
	return _ws.connect_to_url(socket_url(address) + ("?rolle=host" if _host else "?rolle=gast&raum=" + code.uri_encode()))


func _poll() -> void:
	if _status == MultiplayerPeer.CONNECTION_DISCONNECTED:
		return
	_ws.poll()
	while _ws.get_available_packet_count() > 0:
		var d := _ws.get_packet()
		if _ws.was_string_packet():
			_control(d.get_string_from_utf8())
		elif _host:
			if d.size() > 4 and _peers.has(d.decode_s32(0)):
				_in.append([d.decode_s32(0), d.slice(4)])
		elif _status == MultiplayerPeer.CONNECTION_CONNECTED:
			_in.append([1, d])
	var st := _ws.get_ready_state()
	if st == WebSocketPeer.STATE_CLOSED:
		_lost("Der Spielserver ist nicht erreichbar." if _status == MultiplayerPeer.CONNECTION_CONNECTING else "")
	elif _status == MultiplayerPeer.CONNECTION_CONNECTING and Time.get_ticks_msec() - _t0 > 15000:
		_lost("Der Spielserver antwortet nicht.")


func _control(t: String) -> void:
	var arg := t.get_slice(":", 1)
	match t.get_slice(":", 0):
		"code":
			code = arg
			_status = MultiplayerPeer.CONNECTION_CONNECTED
			room_ready.emit(code)
		"id":
			_id = int(arg)
			_status = MultiplayerPeer.CONNECTION_CONNECTED
			_peers[1] = true
			peer_connected.emit(1)
		"join":
			_peers[int(arg)] = true
			peer_connected.emit(int(arg))
		"leave":
			if _peers.erase(int(arg)):
				peer_disconnected.emit(int(arg))
		"err":
			_lost(arg)


func _lost(why: String) -> void:
	var was := _status
	_status = MultiplayerPeer.CONNECTION_DISCONNECTED
	_ws.close()
	if was == MultiplayerPeer.CONNECTION_CONNECTING:
		failed.emit(why)
	elif not _host:
		peer_disconnected.emit(1)
	else:
		for p in _peers.keys():
			peer_disconnected.emit(p)
	_peers.clear()


func _put_packet_script(buf: PackedByteArray) -> Error:
	if _status != MultiplayerPeer.CONNECTION_CONNECTED:
		return ERR_UNCONFIGURED
	# Unwichtiges weglassen, wenn die Leitung nicht hinterherkommt
	if _mode != MultiplayerPeer.TRANSFER_MODE_RELIABLE and _ws.get_current_outbound_buffered_amount() > 60000:
		return OK
	if not _host:
		return _ws.send(buf, WebSocketPeer.WRITE_MODE_BINARY)
	if _peers.is_empty():
		return OK
	var h := PackedByteArray()
	h.resize(4)
	h.encode_s32(0, _target)
	h.append_array(buf)
	return _ws.send(h, WebSocketPeer.WRITE_MODE_BINARY)


func _get_packet_script() -> PackedByteArray:
	return _in.pop_front()[1] if not _in.is_empty() else PackedByteArray()


func _get_available_packet_count() -> int:
	return _in.size()


func _get_packet_peer() -> int:
	return _in[0][0] if not _in.is_empty() else 0


func _get_packet_channel() -> int:
	return 0


func _get_packet_mode() -> MultiplayerPeer.TransferMode:
	return MultiplayerPeer.TRANSFER_MODE_RELIABLE


func _get_max_packet_size() -> int:
	return MAX_PACKET


func _get_unique_id() -> int:
	return _id


func _is_server() -> bool:
	return _host


func _is_server_relay_supported() -> bool:
	return true


func _get_connection_status() -> MultiplayerPeer.ConnectionStatus:
	return _status


func _set_target_peer(p: int) -> void:
	_target = p


func _set_transfer_mode(m: MultiplayerPeer.TransferMode) -> void:
	_mode = m


func _get_transfer_mode() -> MultiplayerPeer.TransferMode:
	return _mode


func _set_transfer_channel(c: int) -> void:
	_channel = c


func _get_transfer_channel() -> int:
	return _channel


func _set_refuse_new_connections(on: bool) -> void:
	_refuse = on


func _is_refusing_new_connections() -> bool:
	return _refuse


func _disconnect_peer(_p: int, _force: bool) -> void:
	pass


func _close() -> void:
	_status = MultiplayerPeer.CONNECTION_DISCONNECTED
	_ws.close()
	_peers.clear()
