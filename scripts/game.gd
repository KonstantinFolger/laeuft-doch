extends Node3D
## Spielablauf und Netzwerk. Der Server (auch allein) entscheidet, alle anderen fragen per req_* an.
## "Ding-Nummern": Spieler = Peer-ID (> 0), Besucher = -1 bis -99, Gegenstaende ab -101, 0 = nichts.

const World := preload("res://scripts/world.gd")
const Carousel := preload("res://scripts/carousel.gd")
const Player := preload("res://scripts/player.gd")
const Actor := preload("res://scripts/actor.gd")
const Prop := preload("res://scripts/prop.gd")
const Voice := preload("res://scripts/voice.gd")
const Hud := preload("res://scripts/hud.gd")
const Sfx := preload("res://scripts/sfx.gd")
const Relay := preload("res://scripts/relay_peer.gd")
const Dienstcart := preload("res://scripts/dienstcart.gd")
const Dev := preload("res://scripts/dev.gd")

enum Phase { MENU, WORK, RESULT }

const VERSION := "laeuft-doch-32" # Neue Geländeformen, Hof-Aufträge und Cart-Bewegungszustand.
var rejected_motion_samples:=0
var rejected_motion_kinds:=PackedInt32Array([0,0,0]) # nonfinite, rotation, outlier
var last_result:Dictionary={}
var pa_intro_done:=false
var pa_intro_t:=0.
var pa_rng:=RandomNumberGenerator.new()
var smoke:Node
var gamble:Node
var parkton:Node
var river := preload("res://scripts/stroemung.gd").new()
const PORT := 24817
const SPAWNS: Array[Vector3] = [Vector3(-52.0, 0.1, 1.6), Vector3(-53.3, 0.1, 2.2), Vector3(-50.7, 0.1, 2.2), Vector3(-52.0, 0.1, 3.2)]
const GUESTS := 26
const QUEUE_MAX := 14
const DOOR := Vector3(-47.6, 0.05, 24.0)   # freie Spur westlich der Bank an z=21,5
const DAY_TIME := 360.0
const RIDE_TIME := 40.0
const FARE := 0.12          # Euro je Fahrgast, Sekunde und Tempostufe
const PATIENCE := 80.0
const KO_FINE := 40

const SERVICE_NAMES := ["Geisterbahn","Wilde Hilde","Riesenrad"]
const SERVICE_POS := [Vector3(-42,2,-63),Vector3(64,12,-49),Vector3(62,-2,0)]
const SERVICE_DEPOT := Vector3(5.2,.55,-40.0)
const SERVICE_PAY := 75
const SERVICE_EXTRA_PAY := 50
const SERVICE_RELAY_PAY := 10
const SERVICE_REST := 35.0
const SERVICE_LIMIT := 4
const SHOP := {
	"tape": {"name": "PANZERTAPE", "cost": 40, "info": "4 Streifen. Flickt Sitze sofort, hält eine Minute. Klebt auch den Hebel fest."},
	"turbo": {"name": "TURBOMOTOR", "cost": 250, "info": "Stufe 6 und 7. Der TÜV weiß von nichts."},
	"barrow": {"name": "SCHUBKARRE", "cost": 120, "info": "Bewusstlose allein wegfahren. Nicht rennen."},
	"gurte": {"name": "BILLIGGURTE", "cost": 95, "info": "Mehr Fahrgeld, weniger Ausrutscher, etwas mehr Verschleiß."},
	"fett": {"name": "SCHMIERFETT", "cost": 140, "info": "Nebenfahrgeschäfte verschleißen 35 % langsamer."},
}

var events:Node
var side: Node
var repair:Node
var world: World
var car: Carousel
var voice: Voice
var hud: Hud
var sfx: Sfx
var phase := Phase.MENU
var players := {}
var names := {}
var actors: Array[Actor] = []
var carts: Array[Dienstcart] = []
var _cart_push_claims: Dictionary = {}
var job := -1
var jobs_done := 0
var service_paid := 0
var _service_signs: Array[Label3D] = []
var service_handlers: Array = []
var service_next_at := -1.0 # Tageszeit des nächsten Auftrags, nicht lokaler Timer.
var _service_depot_sign: Label3D
var props: Array[Prop] = []      # 0 Eimer, 1 Schubkarre, ab 2 abgerissene Sitze
var seats: Array = []            # Ding-Nummer je Sitz
var hangs := {}                  # Peer -> Sitz, an dem er haengt
var friend_tape:Dictionary={}
var friend_cooldown:Dictionary={}
var guest_shove_cd:Dictionary={}
var carry_grace:Dictionary={}
var holds := {}                  # Peer -> Ding-Nummer
var cargo := 0                   # Ding in der Schubkarre
var bucket_full := false
var dixi := PackedInt32Array([0, 0, 0, 0, 0])
var up := {}
var tape := 0
var day := 0
var money := 0
var quota := 300
var earned := 0
var spent := 0
var stolen_today:=0
var bonus_today:=0
var event_fines_today:=0
var crew_peak:=1
var opening_cash:=0
var daily_stats:Dictionary={}
var time_left := DAY_TIME
var pot_show := 0.0
var lying := 0
var shake := 0.0
var my_name := "Aushilfe"
var room := ""
var menu_cam: Camera3D
var quiet := false  # Tests: keine Zufallsereignisse
var fired := false

var _line: Array[int] = []
var _spawn_t := 0.0
var _tick := 0.0
var _menu_t := 0.0
var _warned := 0
var _crowd: AudioStreamPlayer3D
var _puddles: Array = []
var _barrow_yaw := 0.0
var _barrow_tilt := 0.0


var _closing:=false

func _ready() -> void:
	get_tree().auto_accept_quit=false
	# Gameplay, movement and voice now all go through explicit host RPCs.
	# Avoid SceneMultiplayer's extra peer-to-peer forwarding and peer-list
	# gossip, which can address an ENet channel while a peer is leaving.
	if multiplayer is SceneMultiplayer:
		(multiplayer as SceneMultiplayer).server_relay=false
	pa_rng.randomize()
	_input_map()
	seats.resize(Carousel.SEATS)
	seats.fill(0)
	sfx = Sfx.new()
	add_child(sfx)
	world = World.new()
	add_child(world)
	var wagon: Node3D = world.style_model(preload("res://assets/models/kirmes/wagen_neu.glb"))
	add_child(wagon)
	wagon.global_transform = world.track.frame(0.0)
	menu_cam = Camera3D.new()
	menu_cam.fov = 62.0
	menu_cam.far = 190.0
	add_child(menu_cam)
	hud = Hud.new()
	hud.game = self
	add_child(hud)
	car = Carousel.new()
	add_child(car)
	car.setup(self)
	side=preload("res://scripts/nebenfahrten.gd").new()
	add_child(side)
	side.setup(self,wagon)
	events=preload("res://scripts/ereignisse.gd").new()
	add_child(events)
	events.setup(self)
	gamble=preload("res://scripts/spielglueck.gd").new()
	add_child(gamble)
	gamble.setup(self)
	for i in GUESTS:
		var a := Actor.new()
		add_child(a)
		a.setup(self, i)
		actors.append(a)
	for i in 15 + Carousel.SEATS:
		var p := Prop.new()
		add_child(p)
		var kind:="seat"
		if i==0:kind="bucket"
		elif i==1:kind="barrow"
		elif i==2+Carousel.SEATS:kind="service"
		elif i>2+Carousel.SEATS and i<6+Carousel.SEATS:kind="side_part"
		elif i==6+Carousel.SEATS:kind="cigpack"
		elif i<23 and i>6+Carousel.SEATS:kind="kippe"
		elif i>=23:kind=["wurst","kaugummi","dixituer","schraube"][i-23]
		p.setup(self,i,kind)
		props.append(p)
	repair=preload("res://scripts/reparieren.gd").new()
	add_child(repair)
	repair.setup(self)
	for i in 3:
		var cart := Dienstcart.new()
		add_child(cart)
		cart.setup(self,i,Vector3(-39,0,10) if i==0 else Vector3(5.5 if i==1 else 12.0,0,-27.1))
		carts.append(cart)
	_build_service_spots()
	smoke=preload("res://scripts/rauchpause.gd").new()
	add_child(smoke)
	smoke.setup(self)
	parkton=preload("res://scripts/parkton.gd").new()
	add_child(parkton)
	parkton.setup(self)
	voice = Voice.new()
	add_child(voice)
	voice.setup(self)
	sfx.looped("wind", self, -20.0, false)
	_crowd = sfx.looped("crowd", self, -80.0)
	_crowd.position = _slot(4) + Vector3(0, 1.5, 0)
	_crowd.unit_size = 6.0
	_crowd.max_distance = 60.0
	multiplayer.peer_disconnected.connect(_on_peer_left)
	multiplayer.connected_to_server.connect(func() -> void: rpc_id(1, "hello", my_name, VERSION))
	multiplayer.connection_failed.connect(func() -> void: to_menu("Keine Verbindung zum Host."))
	multiplayer.server_disconnected.connect(func() -> void: to_menu("Der Host hat Feierabend gemacht."))
	if Dev.wanted():
		var d := Dev.new()
		d.game = self
		add_child(d)


func _notification(what:int)->void:
	if what==NOTIFICATION_WM_CLOSE_REQUEST and is_inside_tree():
		shutdown()


func shutdown(exit_code:int=0)->void:
	if _closing:return
	_closing=true
	# Stop existing playback before the scene and AudioServer are torn down.
	# In particular, short coin/spark/crash samples can still be active when
	# the player closes the game or an automated check finishes.
	get_tree().paused=false
	phase=Phase.MENU
	process_mode=Node.PROCESS_MODE_DISABLED
	# Normal exits notify the ENet transport before the engine tears down
	# sockets. Keep the tree alive briefly so the disconnect can be pumped.
	var transport:=multiplayer.multiplayer_peer
	if transport is ENetMultiplayerPeer and transport.get_connection_status()==MultiplayerPeer.CONNECTION_CONNECTED:
		var enet:=transport as ENetMultiplayerPeer
		if is_server():
			for id in multiplayer.get_peers():
				var ep:ENetPacketPeer=enet.get_peer(id)
				if ep!=null and ep.get_state()==ENetPacketPeer.STATE_CONNECTED:enet.disconnect_peer(id,false)
		else:
			var ep:ENetPacketPeer=enet.get_peer(1)
			if ep!=null and ep.get_state()==ENetPacketPeer.STATE_CONNECTED:enet.disconnect_peer(1,false)
	for type in ["AudioStreamPlayer","AudioStreamPlayer3D","AudioStreamPlayer2D"]:
		for node in find_children("*",type,true,false):
			node.stop()
			node.stream=null
	if is_instance_valid(sfx):sfx.release_cache()
	await get_tree().create_timer(.33,true,false,true).timeout
	if is_instance_valid(transport) and transport is ENetMultiplayerPeer:transport.close()
	get_tree().quit(exit_code)


func _input_map() -> void:
	var keys := {"forward": [KEY_W, KEY_UP], "back": [KEY_S, KEY_DOWN], "left": [KEY_A, KEY_LEFT], "right": [KEY_D, KEY_RIGHT],
		"run": [KEY_SHIFT], "jump": [KEY_SPACE], "use": [KEY_E], "alt": [KEY_R], "lamp": [KEY_F], "talk": [KEY_V], "winch":[KEY_Q],"shove":[KEY_G],"friend_tape":[KEY_T],"gamble_yes":[KEY_J],"gamble_no":[KEY_N],"smoke_flick":[KEY_C],"smoke_pass":[KEY_H]}
	for a in keys:
		if InputMap.has_action(a):
			continue
		InputMap.add_action(a)
		for k in keys[a]:
			var e := InputEventKey.new()
			e.physical_keycode = k
			InputMap.action_add_event(a, e)
	if not InputMap.has_action("throw"):
		InputMap.add_action("throw")
		var m := InputEventMouseButton.new()
		m.button_index = MOUSE_BUTTON_LEFT
		InputMap.action_add_event("throw", m)

	var buttons:Dictionary={"jump":JOY_BUTTON_A,"use":JOY_BUTTON_X,"alt":JOY_BUTTON_Y,"shove":JOY_BUTTON_B,
		"run":JOY_BUTTON_LEFT_SHOULDER,"throw":JOY_BUTTON_RIGHT_SHOULDER,"lamp":JOY_BUTTON_DPAD_UP,
		"winch":JOY_BUTTON_DPAD_DOWN,"friend_tape":JOY_BUTTON_DPAD_LEFT,"talk":JOY_BUTTON_DPAD_RIGHT}
	for action in buttons:
		var event:=InputEventJoypadButton.new()
		event.button_index=buttons[action]
		InputMap.action_add_event(action,event)
	var axes:Dictionary={"left":[JOY_AXIS_LEFT_X,-1.],"right":[JOY_AXIS_LEFT_X,1.],
		"forward":[JOY_AXIS_LEFT_Y,-1.],"back":[JOY_AXIS_LEFT_Y,1.],
		"look_left":[JOY_AXIS_RIGHT_X,-1.],"look_right":[JOY_AXIS_RIGHT_X,1.],
		"look_up":[JOY_AXIS_RIGHT_Y,-1.],"look_down":[JOY_AXIS_RIGHT_Y,1.]}
	for action in axes:
		if not InputMap.has_action(action):InputMap.add_action(action,.21)
		var event:=InputEventJoypadMotion.new()
		event.axis=axes[action][0]
		event.axis_value=axes[action][1]
		InputMap.action_add_event(action,event)


# ------------------------------------------------------------------ Verbindung
func is_server() -> bool:
	return multiplayer.is_server()


func me() -> Player:
	if _closing:return null
	var transport:=multiplayer.multiplayer_peer
	if transport is ENetMultiplayerPeer and transport.get_connection_status()!=MultiplayerPeer.CONNECTION_CONNECTED:return null
	return players.get(multiplayer.get_unique_id())


func start_solo(display_name: String) -> void:
	my_name = display_name
	room = ""
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	_begin_as_server()


func start_host(display_name: String) -> bool:
	my_name = display_name
	room = ""
	var p := ENetMultiplayerPeer.new()
	if p.create_server(PORT, 3) != OK:
		hud.menu_message("Port %d ist belegt. Läuft das Spiel schon?" % PORT)
		return false
	multiplayer.multiplayer_peer = p
	_begin_as_server()
	return true


## Raum auf dem Vermittler der Website eroeffnen
func start_room(display_name: String, address: String) -> void:
	my_name = display_name
	var p := Relay.new()
	p.room_ready.connect(func(c: String) -> void:
		room = c
		_begin_as_server())
	p.failed.connect(func(why: String) -> void: to_menu.call_deferred(why))
	if p.open(address) != OK:
		hud.menu_message("Diese Server-Adresse klappt nicht.")
		return
	multiplayer.multiplayer_peer = p
	hud.menu_message("Raum wird eröffnet …")


func start_join(display_name: String, where: String, address := "") -> void:
	my_name = display_name
	where = where.strip_edges()
	room = ""
	if where.is_valid_ip_address() or where == "localhost":
		var p := ENetMultiplayerPeer.new()
		if p.create_client(where, PORT) != OK:
			hud.menu_message("Diese Adresse klappt nicht.")
			return
		multiplayer.multiplayer_peer = p
		hud.menu_message("Verbinde mit %s …" % where)
		return
	if where.length() != 4:
		hud.menu_message("Der Raum-Code hat 4 Zeichen.")
		return
	var r := Relay.new()
	r.failed.connect(func(why: String) -> void: to_menu.call_deferred(why))
	if r.open(address, where) != OK:
		hud.menu_message("Diese Server-Adresse klappt nicht.")
		return
	room = where.to_upper()
	multiplayer.multiplayer_peer = r
	hud.menu_message("Suche Raum %s …" % room)


func _begin_as_server() -> void:
	pa_intro_done=false
	pa_intro_t=0.
	names = {1: my_name}
	_fresh_game()


func _fresh_game() -> void:
	money = 0
	up = {}
	tape = 2
	day = 0
	new_day()


func to_menu(msg := "") -> void:
	if _closing:return
	get_tree().paused=false
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	for p in players.values():
		p.stop_voice()
		p.queue_free()
	players = {}
	names = {}
	room = ""
	_clear_yard()
	phase = Phase.MENU
	menu_cam.current = true
	hud.show_menu(msg)


func _on_peer_left(id: int) -> void:
	if _closing or not is_server() or not names.has(id):
		return
	river.active.erase(id)
	var who: String = names[id]
	var cart := cart_for(id)
	if cart:
		if cart.driver==id: cart.driver=0
		if cart.passenger==id: cart.passenger=0
	names.erase(id)
	_let_go_of(id)
	holds.erase(id)
	hangs.erase(id)
	friend_tape.erase(id)
	friend_cooldown.erase(id)
	guest_shove_cd.erase(id)
	carry_grace.erase(id)
	smoke.puff.erase(id)
	smoke.calm.erase(id)
	smoke.cough_due.erase(id)
	gamble.votes.erase(id)
	var k := seats.find(id)
	if k >= 0:
		seats[k] = 0
	# Remove the local representation now; broadcast only after ENet has
	# finished removing the peer from the transport.
	_apply(day)
	_peer_left_sync.call_deferred(who)


# ENet may mark a peer disconnected just before SceneMultiplayer delivers
# peer_disconnected. Avoid broadcasting another frame to that stale channel.
# Custom relay peers already expose their logical peer list.
func _live_host_peers()->PackedInt32Array:
	var ids:=PackedInt32Array()
	var transport:=multiplayer.multiplayer_peer
	if transport==null or transport.get_connection_status()!=MultiplayerPeer.CONNECTION_CONNECTED:return ids
	for id in multiplayer.get_peers():
		if not names.has(id):continue
		if transport is ENetMultiplayerPeer:
			var packet_peer:ENetPacketPeer= (transport as ENetMultiplayerPeer).get_peer(id)
			if packet_peer==null or packet_peer.get_state()!=ENetPacketPeer.STATE_CONNECTED:continue
		ids.append(id)
	return ids


func _peer_left_sync(who:String)->void:
	if not is_server() or phase==Phase.MENU:return
	push()
	var text:="%s hat gekündigt."%who
	say(text)
	for id in _live_host_peers():
		rpc_id(id,"say",text)


@rpc("any_peer", "call_remote", "reliable")
func hello(display_name: String, version := "") -> void:
	if not is_server():
		return
	var id := multiplayer.get_remote_sender_id()
	if version != VERSION:
		rpc_id(id, "refused", "Der Host hat eine andere Version. Ladet beide die neueste.")
		return
	if names.size()>=4 and not names.has(id):
		rpc_id(id,"refused","Vier Aushilfen sind schon zu viel.")
		return
	names[id] = display_name.strip_edges().left(16) if display_name.strip_edges() != "" else "Aushilfe %d" % names.size()
	if phase==Phase.WORK and time_left>DAY_TIME*.7 and names.size()>crew_peak:
		crew_peak=names.size()
		quota=crew_quota(day,crew_peak)
	push()
	if phase==Phase.RESULT and not last_result.is_empty():
		rpc_id(id,"result",last_result["head"],last_result["lines"],last_result["money"],last_result["good"],last_result["day"])
	rpc("say", "%s ist zum Dienst erschienen." % names[id])


@rpc("authority", "call_remote", "reliable")
func refused(why: String) -> void:
	to_menu.call_deferred(why)


## Anfrage an den Server; Server und Solo-Spieler rufen direkt auf
func ask(method: String, args: Array) -> void:
	if is_server():
		callv(method, args)
	else:
		callv("rpc_id", [1, method] + args)


func _sender() -> int:
	var id := multiplayer.get_remote_sender_id()
	return id if id != 0 else multiplayer.get_unique_id()


## Etwas nur bei einem Spieler ausloesen (auch bei sich selbst)
func tell(id: int, method: String, args: Array) -> void:
	if id == multiplayer.get_unique_id():
		callv(method, args)
	elif id in _live_host_peers():
		callv("rpc_id",[id,method]+args)


# ------------------------------------------------------------------ Zustand verteilen
func push() -> void:
	if not is_server():
		return
	var d := {"phase": phase, "names": names, "seats": seats, "hangs": hangs, "holds": holds, "cargo": cargo, "bucket": bucket_full, "dixi": dixi,
		"up": up, "tape": tape, "day": day, "money": money, "earned":earned, "quota": quota, "time": time_left, "lying": lying,
		"level": car.level, "jam": car.jam, "bars": car.bars, "lt": car.lever_tape, "seat": car.seat, "carts": carts.map(func(c: Dienstcart) -> Array: return c.pack()), "job":job, "jobs_done":jobs_done, "service_paid":service_paid,"service_next_at":service_next_at,"service_handlers":service_handlers,"side":side.state_pack(),"events":events.state_pack(),"friend_tape":friend_tape,"gamble":gamble.state_pack(),"smoke":smoke.state_pack(),"repair":repair.state_pack()}
	for id in _live_host_peers():
		rpc_id(id,"_state",d)
	_apply(day)


@rpc("authority", "call_remote", "reliable")
func _state(d: Dictionary) -> void:
	if _closing:return
	var was := day if phase == Phase.WORK else -1
	phase = d["phase"]
	names = d["names"]
	seats = d["seats"]
	hangs = d["hangs"]
	holds = d["holds"]
	cargo = d["cargo"]
	bucket_full = d["bucket"]
	dixi = d["dixi"]
	up = d["up"]
	tape = d["tape"]
	day = d["day"]
	if phase==Phase.WORK and was!=day:last_result.clear()
	money = d["money"]
	earned = int(d.get("earned",0))
	quota = d["quota"]
	time_left = d["time"]
	lying = d["lying"]
	car.level = d["level"]
	car.jam = d["jam"]
	car.bars = d["bars"]
	car.lever_tape = d["lt"]
	car.seat = d["seat"]
	job = int(d.get("job",-1))
	jobs_done = int(d.get("jobs_done",0))
	service_paid = int(d.get("service_paid",0))
	service_next_at = float(d.get("service_next_at",-1.))
	service_handlers = d.get("service_handlers",[])
	side.state_unpack(d.get("side",[]))
	events.state_unpack(d.get("events",[]))
	friend_tape=d.get("friend_tape",{})
	gamble.state_unpack(d.get("gamble",{}))
	smoke.state_unpack(d.get("smoke",{}))
	repair.state_unpack(d.get("repair",{}))
	_update_service_signs()
	for i in mini(carts.size(),d.get("carts",[]).size()):
		carts[i].unpack(d["carts"][i])
	_apply(was)


## was: Tag, der hier schon laeuft; bei einem neuen Tag wird alles auf Anfang gestellt
func _apply(was: int) -> void:
	var my_id := multiplayer.get_unique_id()
	var fresh := was != day or players.is_empty()
	for id in players.keys():
		if not names.has(id):
			players[id].stop_voice()
			players[id].queue_free()
			players.erase(id)
	for id in names:
		if not players.has(id):
			var p := Player.new()
			add_child(p)
			p.setup(self, id, id == my_id, names[id])
			players[id] = p
			p.place(_spawn(id), 0.0)
	if fresh and phase == Phase.WORK and players.has(my_id):
		me().place(_spawn(my_id), 0.0)
		me().ko_t = 0.0
		me().wet=0
		me().current_t=0
		me().cam.current = true
		_clear_puddles()
		hud.show_game()


func _spawn(id: int) -> Vector3:
	var ids := names.keys()
	ids.sort()
	return SPAWNS[maxi(ids.find(id), 0) % SPAWNS.size()]


# ------------------------------------------------------------------ Abfragen
func _busy() -> bool:
	return phase != Phase.WORK


func guest(code: int) -> Actor:
	return actors[-code - 1] if code < 0 and code >= -GUESTS else null


func prop(code: int) -> Prop:
	return props[-code - 101] if code <= -101 and code > -101 - props.size() else null


func guest_on(i: int) -> Actor:
	return guest(seats[i])


func seat_of(id: int) -> int:
	return seats.find(id)


func hang_of(id: int) -> int:
	return hangs.get(id, -1)


func held(id: int) -> int:
	return holds.get(id, 0)


## Traeger eines Dings, in der Reihenfolge des Zupackens
func holders(code: int) -> Array:
	var out := []
	for id in holds:
		if holds[id] == code:
			out.append(id)
	return out


func is_ko(code: int) -> bool:
	if code > 0:
		return players.has(code) and players[code].state == Player.RAG
	var a := guest(code)
	return a != null and a.ko


## Wohin ein getragener Koerper gezogen wird; INF, wenn ihn niemand hat
func hold_point(code: int) -> Vector3:
	var loaded := cart_for_cargo(code)
	if loaded:
		return loaded.load_pos()
	if code != 0 and cargo == code:
		return props[1].global_position + Vector3(0, 0.42, 0)
	var hs := holders(code)
	if hs.is_empty():
		return Vector3.INF
	var h := 1.15
	if is_ko(code):
		h = 0.95 if hs.size() > 1 else 0.5
	var sum := Vector3.ZERO
	var n := 0
	for id in hs:
		if players.has(id):
			var p: Player = players[id]
			sum += p.global_position + Basis(Vector3.UP, p.facing()) * Vector3(0, h, -0.85)
			n += 1
	return sum / n if n > 0 else Vector3.INF


## Wie schnell man mit dem laufen kann, was man gerade schleppt
func load_factor(id: int) -> float:
	var c := held(id)
	if c == 0:
		return 0.20 if friend_tape.has(id) else 1.0
	if friend_tape.has(id):return .20
	if c <= -101:
		return 0.85 if c == props[1].code() else 0.95
	if not is_ko(c):
		return 0.8
	var a:=guest(c)
	return 0.85 if holders(c).size() > 1 else (.42*float(a.persona()["carry"]) if a else .42)


## Augenhoehe und Blickrichtung (-z) eines Sitzes
func seat_xf(k: int) -> Transform3D:
	var s := car.swings[k].global_transform
	return Transform3D(s.basis * Basis(Vector3.UP, -PI / 2), s * Vector3(-0.04, -4.78, 0))


## Dasselbe fuer jemanden, der aussen am Sitz haengt
func hang_xf(k: int) -> Transform3D:
	var s := car.swings[k].global_transform
	return Transform3D(s.basis, s * Vector3(0.05, -4.75, 0.72))


func someone_near(pos: Vector3, reach: float) -> bool:
	for p in players.values():
		if p.state == Player.WALK and Vector2(p.global_position.x - pos.x, p.global_position.z - pos.z).length() < reach:
			return true
	return false


func _slot(n: int) -> Vector3:
	return Vector3(-45.6 + (0.9 if n % 2 else 0.0), 0.05, -0.6 + n * 0.75)


# ------------------------------------------------------------------ Tagesablauf (nur Server)
func _clear_yard() -> void:
	_cart_push_claims.clear()
	pa_intro_t=0.
	river.active.clear()
	seats.fill(0)
	hangs = {}
	holds = {}
	friend_tape.clear()
	friend_cooldown.clear()
	guest_shove_cd.clear()
	carry_grace.clear()
	cargo = 0
	bucket_full = false
	dixi = PackedInt32Array([0, 0, 0, 0, 0])
	_line.clear()
	car.reset()
	side.reset()
	events.reset()
	gamble.reset()
	smoke.reset()
	repair.reset()
	job=-1
	jobs_done=0
	service_paid=0
	service_next_at=-1.
	service_handlers.clear()
	_update_service_signs()
	for cart in carts:
		cart.reset()
	for a in actors:
		a.gone()
	for p in props:
		p.put_away()
	_clear_puddles()


func _clear_puddles() -> void:
	for q in _puddles:
		q["node"].queue_free()
	_puddles.clear()


static func quota_for(d:int)->int:
	# Age the goal gradually instead of demanding an extra 600 € from
	# a six-minute shift overnight. Actual five-day wins at every crew
	# size and a seven-day solo win are recorded in NACHTSCHICHT.md;
	# later team days remain open.
	var fix:=[300,700,1100,1200,1350]
	if d<=0:return fix[0]
	if d<=fix.size():return fix[d-1]
	return 1350+150*(d-5)


static func crew_quota(day:int,crew:int)->int:
	var slot:=clampi(crew,1,4)-1
	if day<=1:return [300,400,550,650][slot]
	if day==2:return [700,800,1000,1100][slot]
	# Four-player day three has been won repeatedly. The less fortunate
	# solo run ended at 1,110 €, so keep the early crew values and adjust
	# only the solo slot of the existing goal.
	if day==3:return [1100,1225,1250,1275][slot]
	# Actual upgraded four-person day four ended at 1,946 € before goal,
	# not anywhere near the old 2,300 €. The new 1,850 € is fixed at start.
	return quota_for(day)+[0,250,450,650][slot]


static func fare_factor(day:int,crew:int)->float:
	# Fixed late-shift price factors, not dynamic assistance based on money.
	# Actual solo day three at 640 € earned and 264 € carryover fell 232 €
	# short; the lone operator receives the existing solo supplement earlier.
	if crew==1:
		if day<=2:return 1.25
		if day==3:return 1.75
		if day<=5:return 2.2+.12*float(day-4)
		# First real sixth solo shift: 1351 in fares, 89 carryover,
		# minus 45 stolen = 1395 before the 1500 quota. At that actual
		# pace 2.75 instead of 2.44 leaves about 63–67 €.
		return minf(2.75+.25*float(day-6),3.3)
	# One/two side operators cannot run all three attractions at once.
	# Actual day-3 totals: duo 909/1225 and trio 1100/1250. Fixed
	# supplements yield ~66/~79€ extra reserve at the measured pace.
	if crew==2 and day>=3:return minf(1.55+.30*float(day-3),2.6)
	if crew==3 and day>=3:return minf(1.25+.25*float(day-3),2.3)
	# Four-person day 1–4 already won. Three full fifth shifts ended
	# −235, −130 and now −4 € at the 2,000 € quote. A small additional
	# 0.05 factor would leave ~62 € on the latest measured performance.
	return 1. if day<=4 else minf(1.45+.10*float(day-5),2.)


static func side_fare_factor(day:int,crew:int)->float:
	# Solo supplement is for the main ride, not a second payment on the
	# rare extra side trip. Teams receive the same late ticket uplift.
	return 1. if crew==1 else fare_factor(day,crew)

func stat(id:int,key:String,amount:=1)->void:
	if not is_server() or not names.has(id):return
	if not daily_stats.has(id):daily_stats[id]={}
	daily_stats[id][key]=int(daily_stats[id].get(key,0))+amount


func day_awards()->Array:
	var result:Array=[]
	var ids:Array=daily_stats.keys()
	ids.sort()
	for pair in [["gamble","SPIELSÜCHTIGER DES TAGES"],["repariert","SCHRAUBENSCHLÜSSEL DES TAGES"],["dixi","DIXI-ZAUBERER"],["service","KIRMES-KURIER"],["shove","SCHUBS-GEWERKSCHAFT"]]:
		var best:=0
		var count:=0
		for id in ids:
			if not names.has(id):continue
			var value:int=daily_stats[id].get(pair[0],0)
			if value>count:count=value;best=id
		if count>0:
			result.append(["%s: %s (%d)"%[pair[1],names[best],count],null])
		if result.size()>=3:break
	return result


func new_day() -> void:
	opening_cash=money
	_clear_yard()
	last_result.clear()
	day += 1
	crew_peak=maxi(1,names.size())
	quota = crew_quota(day,crew_peak)
	phase = Phase.WORK
	time_left = DAY_TIME
	earned = 0
	spent = 0
	stolen_today=0
	bonus_today=0
	event_fines_today=0
	daily_stats.clear()
	for a in actors:a.stole_this_day=false
	lying = 0
	fired = false
	_warned = 0
	_spawn_t = 0.5
	props[0].appear(Transform3D(Basis.IDENTITY, Carousel.BARREL + Vector3(-0.8, 0.3, 0.6)))
	smoke.start_day()
	repair.start_day()
	if up.get("barrow", false):
		props[1].appear(Transform3D(Basis.IDENTITY, Carousel.PANEL + Vector3(-2.6, 0.5, 1.6)))
	if not quiet:
		_start_service()
		for i in 5:  # die Ersten stehen schon da
			actors[i].arrive(_slot(i))
			_line.append(i)
	push()
	_apply(-1)
	effect("pa",Vector3.ZERO,0)
	if day==1 and not pa_intro_done:pa_intro_t=7.6
	if not quiet:
		if day>=3 and crew_peak==1:shout("CHEF: Solo-Spätschicht. Höheres Fahrgeld, gleiche Haftung.")
		elif day>=3 and crew_peak in [2,3]:shout("CHEF: Kleine Crew, höhere Fahrpreise. Der Rost bleibt gratis.")
		elif day>=5:shout("CHEF: Spät am Abend sind die Karten teurer. Der Rost bleibt gratis.")


@rpc("any_peer", "call_remote", "reliable")
func req_next() -> void:
	if is_server() and phase == Phase.RESULT:
		if fired:
			_fresh_game()
		else:
			new_day()


func _end_day() -> void:
	side.finish_day()
	for i in Carousel.SEATS:  # wer noch sitzt, zahlt das bisher Verdiente
		var a := guest_on(i)
		if a:
			_collect(a)
	gamble.finish_day()
	var bodies := 0
	for a in actors:
		if a.state != Actor.HIDDEN and a.ko:
			bodies += 1
	var stashed := 0
	for count in dixi:stashed+=count
	var side_total:=0
	for s in side.states:side_total+=int(s["total"])
	var lines:Array=[]
	if day>1:lines.append(["Rücklage vom Vortag",opening_cash])
	lines.append(["Fahrgeld Drehwurm",earned-side_total-bonus_today])
	# Separate the real attraction earnings so the crew knows which jobs
	# paid off. These three rows still sum to the same existing side_total.
	for i in side.states.size():
		var fares:int=int(side.states[i]["total"])
		if fares>0:lines.append(["Fahrgeld "+side.NAMES[i],fares])
	if bonus_today>0:lines.append(["Bonus",bonus_today])
	if event_fines_today>0:lines.append(["TÜV (bereits abgezogen)",-event_fines_today])
	if service_paid>0:
		lines.append(["Serviceaufträge",service_paid])
	if stolen_today>0:
		lines.append(["Geklautes Geld (bereits abgezogen)",-stolen_today])
	if spent > 0:
		lines.append(["Einkäufe (schon bezahlt)", -spent])
	if gamble.net_loss!=0:lines.append(["Bandit & Hütchen (bereits verrechnet)",-gamble.net_loss])
	if gamble.coin_accepted:lines.append(["Münzwurf des Chefs",gamble.coin_net])
	var fine := bodies * KO_FINE
	if bodies > 0:
		lines.append(["%d Bewusstlose lagen offen rum" % bodies, -fine])
	if stashed > 0:
		lines.append(["%d Personen im Dixi (nie gesehen)" % stashed, 0])
	money -= fine
	lines.append(["Quote für den Chef", -quota])
	lines.append_array(day_awards())
	var ok := money >= quota
	money -= quota
	fired = not ok
	phase = Phase.RESULT
	var head:="LÄUFT DOCH!" if ok else "GEFEUERT."
	last_result={"head":head,"lines":lines.duplicate(true),"money":money,"good":ok,"day":day}
	push()
	effect("pa",Vector3.ZERO,9)
	rpc("result",head,lines,money,ok,day)


@rpc("authority", "call_local", "reliable")
func result(head: String, lines: Array, total: int, good: bool, d: int) -> void:
	# The same host receipt used by the UI and late join is available
	# locally. No client recomputes prizes, fines, purchases or payouts.
	last_result={"head":head,"lines":lines.duplicate(true),"money":total,"good":good,"day":d}
	fired=not good
	sfx.ui("stamp", 0.0)
	hud.show_result(head, lines, total, good, d)


func _collect(a: Actor) -> int:
	var n := int(round(a.pot))
	a.pot = 0.0
	money += n
	earned += n
	return n


# ------------------------------------------------------------------ Karussell-Ereignisse (nur Server)
func ride_over() -> void:
	var sum := 0
	for i in Carousel.SEATS:
		var a := guest_on(i)
		if a and a.ridden > 8.0:
			sum += _collect(a)
			a.paid = not a.ko
			if a.ko:
				a.ridden = 0.0
	if sum > 0:
		shout("Fahrt vorbei: +%d €" % sum)
		effect("coin", Carousel.PANEL + Vector3.UP)
	push()


## Bezahlte Gäste steigen sofort aus, anschließend einzeln neue einsteigen.
## Sonst versperren bezahlte Gäste minutenlang Sitzplätze ohne Fahrgeld.
func board_next() -> void:
	var exited:=false
	for i in Carousel.SEATS:
		var a := guest_on(i)
		if a and a.paid and not a.ko:
			seats[i] = 0
			a.home(car.seat_foot(i), 0.0, Actor.LEAVE)
			exited=true
	if exited:push()
	if _line.is_empty() or quiet:
		return
	var free := _free_seat()
	if free < 0:
		return
	for n in _line.size():
		var a := actors[_line[n]]
		if a.state == Actor.QUEUE and a.global_position.distance_to(_slot(n)) < 2.0:
			_line.remove_at(n)
			a.state = Actor.BOARD
			a.t=0.
			a.link = free
			return


func _free_seat() -> int:
	var order := range(Carousel.SEATS)
	order.shuffle()
	for i in order:
		if seats[i] != 0 or car.seat[i] == Carousel.TORN:
			continue
		var taken := false
		for a in actors:
			taken = taken or (a.state == Actor.BOARD and a.link == i)
		if not taken:
			return i
	return -1


## Wer auf dem Sitz sitzt, fliegt raus
func throw_seat(i: int, vel: Vector3) -> void:
	var c: int = seats[i]
	if c == 0:
		return
	seats[i] = 0
	var a := guest(c)
	if a:
		var xf := seat_xf(i)
		a.pot = 0.0
		a.grumpy = true
		a.limp(vel, vel.length() > 5.5, Transform3D(xf.basis.orthonormalized(), xf.origin - xf.basis.y * 1.32))
		effect("scream", xf.origin, randi_range(0, 2))
	else:
		tell(c, "fling", [vel, vel.length() > 7.0])
	push()


func seat_torn(i: int) -> void:
	repair._clear_sessions(i)
	repair.patch[i]=0
	var xf := car.swings[i].global_transform
	var vel := car.seat_velocity(i)
	effect("snap", car.seat_pos(i))
	for p in props.slice(2,2+Carousel.SEATS):
		if not p.active:
			p.appear(Transform3D(xf.basis.orthonormalized(), car.seat_pos(i)), vel + Vector3.UP * 2.0)
			break
	shout("SITZ %d IST WEG." % (i + 1))
	_shake_off(i, vel + Vector3.UP * 3.0)
	throw_seat(i, vel + Vector3.UP * 3.0)
	push()


## Wer aussen haengt, fliegt
func _shake_off(i: int, vel: Vector3) -> void:
	for id in hangs.keys():
		if hangs[id] == i:
			hangs.erase(id)
			tell(id, "fling", [vel, vel.length() > 7.0])


func puke(i: int) -> void:
	var p := car.seat_pos(i)
	effect("puke", world.safe_ground(p,0.0))


func on_knocked(a: Actor) -> void:
	effect("thud", a.centre())
	push()


# ------------------------------------------------------------------ Anfragen der Spieler
@rpc("any_peer", "call_remote", "reliable")
func req_lever(d: int) -> void:
	if _busy() or not is_server():
		return
	if world.power<.2:
		say_to(_sender(),"Kein Strom. Sicherung am Betriebshof!")
		return
	effect("clack", Carousel.PANEL + Vector3.UP)
	if car.jam:
		say_to(_sender(), "Klemmt!")
		return
	if car.stop_t > 0.0 and d > 0:
		return
	if car.level == 0 and d > 0 and car.heat > 0.75:
		say_to(_sender(), "Motor ist noch zu heiß. Wasser!")
		return
	var was := car.level
	car.level = clampi(car.level + signi(d), 0, car.top_level_now())
	car.lever_tape = false
	car.alone = 0.0
	if was == 0 and car.level == 1:
		effect("horn", Carousel.PANEL + Vector3.UP)
	push()


@rpc("any_peer", "call_remote", "reliable")
func req_estop() -> void:
	if _busy() or not is_server():
		return
	effect("button", Carousel.PANEL + Vector3.UP)
	var was := car.omega
	car.level = 0
	car.jam = false
	car.lever_tape = false
	if was > 0.3:
		car.stop_t = 2.0
		effect("brake", Carousel.PANEL + Vector3(0, 3, -4))
		shout("NOTAUS! Fahrgeld gibt's dafür keins.")
		for i in Carousel.SEATS:
			var vel := car.seat_velocity(i) * 1.1 + Vector3.UP * 2.0
			var a := guest_on(i)
			if a:
				a.pot = 0.0
			if was > 0.9:
				_shake_off(i, vel)
				if not car.bars or randf() < 0.12:
					throw_seat(i, vel)
	push()


@rpc("any_peer", "call_remote", "reliable")
func req_bars() -> void:
	if _busy() or not is_server():
		return
	car.bars = not car.bars
	effect("tight", Carousel.PANEL + Vector3.UP)
	push()


## seat -1 = Hebel festkleben
@rpc("any_peer", "call_remote", "reliable")
func req_tape(i: int) -> void:
	if _busy() or not is_server() or i < -1 or i >= Carousel.SEATS:
		return
	if tape <= 0:
		say_to(_sender(), "Kein Panzertape mehr. Gibt's an der Werkzeugbude.")
		return
	if i < 0:
		if car.lever_tape or car.level == 0:
			return
		car.lever_tape = true
	else:
		if car.seat[i] != Carousel.LOOSE or not repair._near(_sender(),i):return
		tape-=1
		repair.apply_patch(i,1,_sender())
		return
	tape -= 1
	effect("tape", Carousel.PANEL + Vector3.UP)
	push()


@rpc("any_peer", "call_remote", "reliable")
func req_fix(i: int) -> void:
	# Legacy RPC can only begin physical work, never complete it.
	if not _busy() and is_server():repair.begin(_sender(),i)


func _seat_ok(id: int, i: int) -> bool:
	return is_server() and not _busy() and players.has(id) and i >= 0 and i < Carousel.SEATS and car.seat[i] != Carousel.TORN and held(id) == 0


@rpc("any_peer", "call_remote", "reliable")
func req_sit(i: int) -> void:
	var id := _sender()
	if not _seat_ok(id, i) or seats[i] != 0 or not car.still() or seat_of(id) >= 0:
		return
	seats[i] = id
	push()


@rpc("any_peer", "call_remote", "reliable")
func req_hang(i: int) -> void:
	var id := _sender()
	if not _seat_ok(id,i) or seat_of(id)>=0 or cart_for(id)!=null or players[id].state==Player.RAG:return
	var old:=hang_of(id)
	if old<0:
		if (players[id].global_position+Vector3.UP*1.35).distance_to(car.seat_pos(i))>5.0:return
	elif i!=posmod(old-1,Carousel.SEATS) and i!=posmod(old+1,Carousel.SEATS):return
	repair.hang_start(id,old)
	hangs[id] = i
	push()


@rpc("any_peer", "call_remote", "reliable")
func req_leave() -> void:
	if not is_server():
		return
	var id := _sender()
	hangs.erase(id)
	var k := seats.find(id)
	if k >= 0:
		seats[k] = 0
	push()


func _friend_tick(delta:float)->void:
	for id in friend_cooldown.keys():
		friend_cooldown[id]-=delta
		if friend_cooldown[id]<=0.:friend_cooldown.erase(id)
	for id in carry_grace.keys():
		carry_grace[id]-=delta
		if carry_grace[id]<=0.:carry_grace.erase(id)
	var changed:=false
	for id in friend_tape.keys():
		friend_tape[id]-=delta
		if friend_tape[id]<=0. or not players.has(id):
			friend_tape.erase(id)
			changed=true
	if changed:push()


@rpc("any_peer","call_remote","reliable")
func req_friend_action(pid:int,action:String)->void:
	if _busy() or not is_server():return
	var id:=_sender()
	if action=="free" and pid==id:
		friend_tape.erase(id)
		push()
		return
	if id==pid or not players.has(id) or not players.has(pid) or friend_cooldown.has(id):return
	var p:Player=players[id]
	var other:Player=players[pid]
	if p.state!=Player.WALK or other.state!=Player.WALK or p.global_position.distance_to(other.global_position)>2.8 or held(id)!=0 or cart_for(id)!=null or cart_for(pid)!=null:return
	var dir:=other.global_position-p.global_position
	dir.y=0.
	if dir.length_squared()<.02:dir=Vector3.FORWARD
	dir=dir.normalized()
	match action:
		"shove":
			friend_cooldown[id]=1.7
			stat(id,"shove")
			tell(pid,"fling",[dir*3.0+Vector3.UP*1.1,false])
			effect("slap",other.global_position+Vector3.UP)
		"carry":
			if not holders(pid).is_empty():return
			friend_cooldown[id]=1.2
			carry_grace[id]=.95
			holds[id]=pid
			tell(pid,"friend_trip",[6.0])
			push()
		"tape":
			if tape<=0 or friend_tape.has(pid):return
			tape-=1
			friend_tape[pid]=5.
			friend_cooldown[id]=2.
			effect("tape",other.global_position+Vector3.UP)
			say_to(pid,"FESTGETAPET. [T] Lösen.")
			push()
		"highfive":
			friend_cooldown[id]=1.
			rpc("friend_highfive",id,pid)


@rpc("authority","call_remote","reliable")
func friend_trip(duration:float)->void:
	if me():
		me().rag(Vector3.UP*.7,false)
		me().ko_t=maxf(me().ko_t,clampf(duration,0.0,6.0))
		me().friend_carry_t=clampf(duration,0.,6.)


@rpc("authority","call_local","reliable")
func friend_highfive(a:int,b:int)->void:
	for id in [a,b]:
		if players.has(id):players[id].highfive_t=.9
	if players.has(a):sfx.at("slap",players[a].global_position+Vector3.UP,-8.,1.4,14.)


@rpc("any_peer", "call_remote", "reliable")
func req_grab(code: int) -> void:
	var id := _sender()
	if _busy() or not is_server() or held(id) != 0 or code == id or code == 0 or cart_for(id)!=null:
		return
	var loaded := cart_for_cargo(code)
	if loaded:
		return # Ladung wird über den Cart-Ladeflächenpunkt ausgeladen.
	var hs := holders(code)
	var p := prop(code)
	if p:
		if not p.active or hs.size() > 0:
			return
		if repair.has_stock(code) or p.kind in ["schraube","service"]:
			if not players.has(id) or players[id].state!=Player.WALK or hang_of(id)>=0 or seat_of(id)>=0 or (players[id].global_position+Vector3.UP*.8).distance_to(p.global_position)>3.25:return
	else:
		if hs.size() >= 2:
			return
		var a := guest(code)
		if a:
			if a.state in [Actor.HIDDEN,Actor.SIDE]:
				return
		elif not players.has(code) or players[code].state != Player.RAG and seats.find(code) < 0:
			return
		var k := seats.find(code)
		if k >= 0:
			if a == null or not car.still():
				return
			seats[k] = 0
		if cargo == code:
			cargo = 0
		if a:
			if a.state==Actor.THIEF and (not players.has(id) or players[id].global_position.distance_to(a.global_position)>3.6):return
			if a.stolen_cash>0:
				money+=a.stolen_cash
				stolen_today=maxi(0,stolen_today-a.stolen_cash)
				shout("Kasse gerettet: %d € zurück!"%a.stolen_cash)
				a.stolen_cash=0
			_line.erase(a.idx)
			if a.state != Actor.RAG:
				a.limp(Vector3.UP * 1.5)
				effect("oof", a.centre())
	holds[id] = code
	if p and p.kind=="service":_service_handled(id)
	push()


# ------------------------------------------------------------------ Dienstcarts, nur der Host entscheidet
func cart_for(id: int) -> Dienstcart:
	if id==0:
		return null
	for cart in carts:
		if cart.driver==id or cart.passenger==id:
			return cart
	return null


func cart_for_cargo(code: int) -> Dienstcart:
	if code==0:
		return null
	for cart in carts:
		if cart.cargo==code:
			return cart
	return null


func _cart_near(id: int,index: int) -> bool:
	return index>=0 and index<carts.size() and players.has(id) and players[id].global_position.distance_to(carts[index].global_position)<3.8


@rpc("any_peer","call_remote","reliable")
func req_cart_enter(index: int) -> void:
	var id := _sender()
	if not is_server() or _busy() or not _cart_near(id,index) or cart_for(id) or held(id)!=0 or cart_for_cargo(id) or seat_of(id)>=0 or hang_of(id)>=0 or players[id].state==Player.RAG:
		return
	var cart := carts[index]
	if cart.tipped or cart.stuck or absf(cart.speed)>2.0:
		say_to(id,"Erst anhalten oder den Wagen freischieben.")
		return
	if cart.driver==0:
		cart.driver=id
	elif cart.passenger==0:
		cart.passenger=id
	else:
		return
	push()


@rpc("any_peer","call_remote","unreliable_ordered")
func req_cart_drive(index: int,axes: Vector2,brake: bool) -> void:
	if not is_server() or _busy() or index<0 or index>=carts.size() or not axes.is_finite():
		return
	var cart := carts[index]
	if cart.driver==_sender():
		cart.drive(axes,brake)


@rpc("any_peer","call_remote","reliable")
func req_cart_leave() -> void:
	var id := _sender()
	var cart := cart_for(id)
	if not is_server() or not cart:
		return
	var pos := cart.exit_pos(id)
	var forward := -Basis(Vector3.UP,cart.heading).z
	var kick := forward*cart.speed + Vector3.UP*2.0 if absf(cart.speed)>4.5 else Vector3.ZERO
	if cart.driver==id:
		cart.driver=0
		cart.throttle=0
		cart.command_t=0
	else:
		cart.passenger=0
	push()
	tell(id,"cart_exit_at",[pos,cart.heading,kick])


@rpc("authority","call_remote","reliable")
func cart_exit_at(pos: Vector3,yaw: float,kick: Vector3) -> void:
	if me():
		me().place(pos,yaw)
		if kick.length()>3.5:
			me().rag(kick,false)


func _can_push_cart(id:int,index:int)->bool:
	return _cart_near(id,index) and not cart_for(id) and not cart_for_cargo(id) and held(id)==0 and seat_of(id)<0 and hang_of(id)<0 and players[id].state==Player.WALK


@rpc("any_peer","call_remote","unreliable_ordered")
func req_cart_push(index: int) -> void:
	var id := _sender()
	if not is_server() or _busy() or not _can_push_cart(id,index):
		return
	var cart := carts[index]
	if cart.tipped or cart.stuck:
		_cart_push_claims[id]=[index,.38]


func _cart_recovery_tick(delta:float)->void:
	var counts:Dictionary={}
	for id in _cart_push_claims.keys():
		var claim:Array=_cart_push_claims[id]
		var i:int=claim[0]
		claim[1]-=delta
		if claim[1]<=0. or not _can_push_cart(id,i) or not (carts[i].tipped or carts[i].stuck):
			_cart_push_claims.erase(id)
		else:
			counts[i]=int(counts.get(i,0))+1
	for cart in carts:
		var n:int=counts.get(cart.idx,0)
		if not (cart.tipped or cart.stuck):
			cart.push_progress=0.
			continue
		if n==0:
			cart.push_progress=move_toward(cart.push_progress,0.,delta*.6)
			continue
		cart.push_progress=minf(1.,cart.push_progress+delta*(1.+.65*mini(n-1,2))/(3. if cart.tipped else 2.2))
		if cart.push_progress<1.:continue
		cart.tipped=false
		cart.stuck=false
		cart.wobble=0.
		cart.bog=0.
		cart.push_progress=0.
		cart.recovery_grace=2.2
		cart.position=world.safe_ground(cart.global_position,.04)
		effect("clack",cart.global_position)
		shout("Kartendienst: wieder auf vier Rädern.")
		push()


@rpc("any_peer","call_remote","reliable")
func req_cart_load(index: int) -> void:
	var id := _sender()
	if not is_server() or _busy() or not _cart_near(id,index) or cart_for(id):
		return
	var cart := carts[index]
	var code := held(id)
	if code==0 or code==props[1].code() or cart.cargo!=0 or cart.tipped or absf(cart.speed)>1.5:
		return
	if prop(code)==null and guest(code)==null and not is_ko(code):
		return
	_let_go_of(code)
	cart.cargo=code
	effect("thud",cart.load_pos())
	push()


@rpc("any_peer","call_remote","reliable")
func req_cart_unload(index: int) -> void:
	var id := _sender()
	if not is_server() or _busy() or not _cart_near(id,index) or held(id)!=0 or cart_for(id):
		return
	var cart := carts[index]
	if cart.cargo==0 or absf(cart.speed)>1.5:
		return
	var code := cart.cargo
	cart.cargo=0
	holds[id]=code
	if code==service_crate().code():_service_handled(id)
	push()


func cart_spill(cart: Dienstcart,vel: Vector3) -> void:
	if not is_server() or cart.cargo==0:
		return
	var code := cart.cargo
	cart.cargo=0
	var p := prop(code)
	if p:
		p.release(vel.limit_length(12))
	else:
		var a := guest(code)
		if a and a.doll:
			a.doll.kick(vel)
		elif code>0 and players.has(code):
			tell(code,"fling",[vel,false])
	effect("thud",cart.load_pos())
	shout("Ladung verloren. Hat niemand gesehen.")
	push()


func cart_tip(cart: Dienstcart,vel: Vector3) -> void:
	if not is_server() or cart.tipped:
		return
	cart_spill(cart,vel)
	var occupants := [cart.driver,cart.passenger]
	var exits := [cart.exit_pos(cart.driver),cart.exit_pos(cart.passenger)]
	cart.driver=0
	cart.passenger=0
	cart.speed=0
	cart.tipped=true
	push()
	for i in 2:
		if int(occupants[i])!=0 and players.has(occupants[i]):
			tell(occupants[i],"cart_exit_at",[exits[i],cart.heading,vel])
	effect("thud",cart.global_position)
	shout("Dienstcart umgekippt. Das war Absicht.")


@rpc("authority","call_remote","unreliable_ordered")
func _cart_motion(data: Array) -> void:
	for i in mini(data.size(),carts.size()):
		carts[i].motion(data[i])


# ------------------------------------------------------------------ Serviceaufträge als optionaler Grund für Transporte
func service_crate() -> Prop:
	return props[2+Carousel.SEATS]


func _build_service_spots() -> void:
	for i in SERVICE_NAMES.size():
		var marker := world.style_model(preload("res://assets/models/kirmes/rad_schild.glb"),false)
		add_child(marker)
		marker.position=SERVICE_POS[i]
		var l := world.label("SERVICE",.15,Color("ffe0a6"),marker)
		l.position=Vector3(0,1.51,.165)
		_service_signs.append(l)
		world.add_spot("deliver",i,marker,Vector3(0,.95,.1),.85,3.3)
	# The dispatch board is visible with or without a free HUD lane.
	var board:=Node3D.new()
	add_child(board)
	board.position=Vector3(5.2,0,-41.0)
	var panel:=BoxMesh.new()
	panel.size=Vector3(2.1,1.05,.10)
	world.prim(panel,"wood",board,Vector3(0,1.50,0))
	for x in [-.84,.84]:
		var post:=BoxMesh.new()
		post.size=Vector3(.09,2.1,.09)
		world.prim(post,"wood",board,Vector3(x,1.05,-.05))
	_service_depot_sign=world.label("",.13,Color("ffe0a6"),board)
	_service_depot_sign.position=Vector3(0,1.5,.07)
	_service_depot_sign.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	_update_service_signs()


func _update_service_signs() -> void:
	for i in _service_signs.size():
		_service_signs[i].text="HIER ABLADEN" if job==i else "SERVICE"
	if _service_depot_sign:
		if job>=0:_service_depot_sign.text="BETRIEBSHOF · ABHOLUNG\n%s → %s\n%d € · zu Fuß oder Cart"%[service_load(),SERVICE_NAMES[job],service_pay()]
		elif service_next_at>=0.:_service_depot_sign.text="BETRIEBSHOF\nNÄCHSTE KISTE BALD"
		else:_service_depot_sign.text="BETRIEBSHOF\nKEIN AUFTRAG"


func service_pay() -> int:
	return SERVICE_PAY if jobs_done<2 else SERVICE_EXTRA_PAY+(_service_relay_bonus())


func _service_relay_bonus() -> int:
	return SERVICE_RELAY_PAY if jobs_done>=2 and service_handlers.size()>=2 else 0


func _service_handled(id:int) -> void:
	if not is_server() or not players.has(id) or job<0 or jobs_done<2 or id in service_handlers:return
	service_handlers.append(id)
	_update_service_signs()


func service_load() -> String:
	return ["Ersatzteile","Ersatzteile","Ticketrollen","Schmiermittel"][clampi(jobs_done,0,3)]


func _start_service() -> void:
	if not is_server() or jobs_done>=SERVICE_LIMIT or job>=0:
		return
	job=(maxi(day,1)-1+jobs_done)%SERVICE_NAMES.size()
	service_next_at=-1.
	service_handlers.clear()
	service_crate().appear(Transform3D(Basis.IDENTITY,SERVICE_DEPOT))
	_update_service_signs()


func _service_tick() -> void:
	# Two original contracts remain unchanged; later optional work refreshes
	# after a breather. No deadline, no missing-supply punishment for solo.
	if service_next_at>=0. and time_left<=service_next_at and job<0:
		_start_service()
		shout("Betriebshof: neue Kiste abholen.")
		push()


func service_text(id:=0) -> String:
	if job<0:
		return "Hof · nächste Kiste in %d s"%ceili(maxf(0.,time_left-service_next_at)) if service_next_at>=0. else ""
	var reward:=service_pay()
	var relay_text:=" · Staffel +%d €"%SERVICE_RELAY_PAY if jobs_done>=2 and _service_relay_bonus()==0 else ""
	var destination:String=SERVICE_NAMES[job]
	var crate:=service_crate()
	if not is_instance_valid(crate) or not crate.active:return "SERVICE: %s · %d €"%[destination,reward]
	var code:int=crate.code()
	var who:=holders(code)
	var cart:=cart_for_cargo(code)
	if id in who or (cart!=null and id in [cart.driver,cart.passenger]):
		return "KISTE → %s · %d €"%[destination,reward]+relay_text
	if not who.is_empty():
		return "%s liefert → %s"%[str(names.get(who[0],"Crew")).left(12),destination]
	if cart and cart.driver!=0:
		return "%s fährt Kiste → %s"%[str(names.get(cart.driver,"Crew")).left(12),destination]
	if cart:return "Kiste auf Cart → %s"%destination
	var crate_pos:Vector3=crate.global_position if is_server() else crate._net_pos
	if crate_pos.distance_to(SERVICE_DEPOT)<3.:
		return "%s vom Betriebshof → %s · %d €"%["Kiste" if jobs_done<2 else service_load(),destination,reward]+relay_text
	if players.has(id):return "Kiste liegt %d m entfernt → %s"%[roundi(players[id].global_position.distance_to(crate_pos)),destination]
	return "SERVICE: %s · %d €"%[destination,reward]


@rpc("any_peer","call_remote","reliable")
func req_service(target: int) -> void:
	var id := _sender()
	if not is_server() or _busy() or target!=job or target<0 or target>=SERVICE_POS.size() or not players.has(id):
		return
	if held(id)!=service_crate().code() or not service_crate().active or players[id].global_position.distance_to(SERVICE_POS[target])>3.7:
		return
	var reward:=service_pay()
	var load_name:=service_load()
	var relay:=_service_relay_bonus()
	_let_go_of(service_crate().code())
	service_crate().put_away()
	money+=reward
	service_paid+=reward
	jobs_done+=1
	stat(id,"service")
	job=-1
	effect("coin",SERVICE_POS[target]+Vector3.UP)
	shout("%s geliefert. %d € extra.%s" % [load_name,reward," Staffellauf!" if relay>0 else ""])
	if jobs_done>2:
		# Dispatch and the local crew can work together; supplies unlock
		# the same optional maintenance round, never a new mandatory timer.
		var ride:Dictionary=side.states[[2,1,0][target]]
		if ride["level"]>0 and not ride["fault"]:ride["check_ready"]=true
	service_handlers.clear()
	if jobs_done<2:
		_start_service()
	elif jobs_done<SERVICE_LIMIT and not quiet and time_left>100.:
		service_next_at=time_left-SERVICE_REST
	_update_service_signs()
	push()


## Was jemand wirklich dabei hat; bei der Schubkarre die Ladung
func _load_of(id: int) -> int:
	var c := held(id)
	return cargo if c == props[1].code() and cargo != 0 else c


func _let_go_of(code: int) -> void:
	for id in holders(code):
		holds.erase(id)
	if cargo == code:
		cargo = 0
	var loaded := cart_for_cargo(code)
	if loaded:
		loaded.cargo=0


@rpc("any_peer", "call_remote", "reliable")
func req_drop(vel: Vector3) -> void:
	var id := _sender()
	if not is_server() or not players.has(id) or held(id)==0 or not vel.is_finite() or not is_finite(vel.length_squared()):
		return
	var c:=held(id)
	holds.erase(id)
	vel=vel.limit_length(14.0)
	var p := prop(c)
	if p:
		p.release(vel if c != props[1].code() else Vector3.ZERO)
	elif holders(c).is_empty() and vel.length() > 5.0:
		if is_ko(c):
			vel *= 0.6
		var a := guest(c)
		if a and a.doll:
			a.doll.kick(vel - a.doll.torso.linear_velocity)
			a.grumpy = true
			if not a.ko:
				effect("scream", a.centre(), randi_range(0, 2))
		elif c > 0:
			tell(c, "fling", [vel, false])
	push()


## Getragenes irgendwo reintun: Sitz, Dixi oder Schubkarre
@rpc("any_peer", "call_remote", "reliable")
func req_put(kind: String, arg: int) -> void:
	var id := _sender()
	if _busy() or not is_server():
		return
	var c := _load_of(id)
	var a := guest(c)
	match kind:
		"swing":
			if arg < 0 or arg >= Carousel.SEATS or not car.still():
				return
			var p := prop(c)
			if p and p.kind == "seat" and car.seat[arg] == Carousel.TORN:
				holds.erase(id)
				p.put_away()
				repair._clear_sessions(arg)
				repair.patch[arg]=0
				car.seat[arg] = Carousel.LOOSE
				car.tear[arg] = 0.2
				effect("clack", car.seat_pos(arg))
			elif p == null and c != 0 and seats[arg] == 0 and car.seat[arg] != Carousel.TORN:
				_let_go_of(c)
				seats[arg] = c
				if a:
					a.paid = false
					a.ridden = 0.0
					a.board(arg)
				effect("thud", car.seat_pos(arg))
		"dixi":
			if a == null or arg < 0 or arg >= dixi.size():
				return
			if arg>=3 and (not players.has(id) or players[id].global_position.distance_to(Carousel.DIXI[arg]+Vector3.UP)>3.3):
				return
			if dixi[arg] >= Carousel.DIXI_ROOM:
				say_to(id, "Da passt keiner mehr rein. Echt nicht.")
				return
			dixi[arg] += 1
			stat(id,"dixi")
			_let_go_of(c)
			a.gone()
			effect("slap", Carousel.DIXI[arg] + Vector3.UP)
			say_to(id, "Nie gesehen." if a.ko else "Er klopft. Einfach ignorieren.")
		"barrow":
			if c == 0 or prop(c) or cargo != 0 or not props[1].active:
				return
			_let_go_of(c)
			cargo = c
			effect("thud", props[1].global_position)
	push()


@rpc("any_peer", "call_remote", "reliable")
func req_fill() -> void:
	if _busy() or not is_server() or held(_sender()) != props[0].code():
		return
	bucket_full = true
	effect("splash", Carousel.BARREL + Vector3.UP)
	push()


@rpc("any_peer", "call_remote", "reliable")
func req_splash(pos: Vector3, dir: Vector3) -> void:
	var id := _sender()
	if _busy() or not is_server() or not players.has(id) or held(id)!=props[0].code() or not bucket_full:
		return
	if not pos.is_finite() or not dir.is_finite() or not is_finite(dir.length_squared()) or dir.length_squared()<.001:return
	if multiplayer.get_remote_sender_id()!=0 and pos.distance_to(players[id].global_position+Vector3.UP*1.4)>3.2:return
	dir=dir.normalized()
	bucket_full=false
	effect("splash", pos + dir * 1.6)
	smoke.extinguish(id,pos,dir)
	var hit := func(q: Vector3, r: float) -> bool:
		var d := q - pos
		return d.length() < r and d.normalized().dot(dir) > 0.55
	if hit.call(Carousel.MOTOR + Vector3(0, 0.6, 0), 4.2):
		car.heat = maxf(0.0, car.heat - 0.7)
		if car.jam:
			car.jam = false
			car.level = mini(car.level, 3)
			shout("Zisch! Der Regler geht wieder.")
	for a in actors:
		if a.state == Actor.HIDDEN or not hit.call(a.centre(), 4.0):
			continue
		if a.ko:
			_let_go_of(a.code())
			var k := seats.find(a.code())
			if k >= 0:
				if not car.still():
					continue
				seats[k] = 0
				a.ko = false
				a.home(car.seat_foot(k), 0.0, Actor.LEAVE)
			else:
				a.stand_up(Actor.LEAVE)
			shout("„Wo bin ich? War's schon vorbei?“")
		elif a.state == Actor.QUEUE:
			a.wait += 40.0
	for pid in players:
		if pid != id and hit.call(players[pid].body_pos(), 4.0):
			tell(pid, "wet", [dir])
	push()


@rpc("any_peer", "call_remote", "reliable")
func req_wake(pid: int) -> void:
	if not is_server() or not players.has(pid):
		return
	_let_go_of(pid)
	effect("slap", players[pid].body_pos())
	tell(pid, "wake", [])
	push()


## Getragener Spieler ist wieder wach und macht sich los
@rpc("any_peer", "call_remote", "reliable")
func req_free() -> void:
	if is_server():
		_let_go_of(_sender())
		push()


@rpc("any_peer", "call_remote", "reliable")
func req_buy(item: String) -> void:
	if _busy() or not is_server() or not SHOP.has(item):
		return
	var id := _sender()
	if item in ["gurte","fett"]:
		var near_shop:=false
		for sp in world.spots:
			if sp["kind"]=="buy_"+item and players.has(id):
				var q:Vector3=sp["node"].global_transform*sp["off"]
				if players[id].global_position.distance_to(q)<3.4:near_shop=true
		if not near_shop:return
	var cost: int = SHOP[item]["cost"]
	if item != "tape" and up.get(item, false):
		return
	if money < cost:
		say_to(id, "Kasse sagt nein. Es fehlen %d €." % (cost - money))
		return
	money -= cost
	spent += cost
	if item == "tape":
		tape += 4
	else:
		up[item] = true
	if item == "barrow":
		props[1].appear(Transform3D(Basis.IDENTITY, Vector3(7.0, 0.6, -39.4)))
	effect("coin", players[id].global_position + Vector3.UP)
	push()
	shout("%s hat %s gekauft (−%d €)." % [names[id], SHOP[item]["name"], cost])


# ------------------------------------------------------------------ Besucher (nur Server)
@rpc("authority", "call_local", "reliable")
func guest_line(index:int,text:String)->void:
	if index>=0 and index<actors.size():actors[index].say_line(text.left(60))


func _guest_macke(a:Actor,delta:float)->void:
	if a.state not in [Actor.QUEUE,Actor.RIDE,Actor.SIDE]:return
	a.behavior_clock-=delta
	if a.behavior_clock>0:return
	a.behavior_clock=13.+float((a.idx+day)%5)*2.
	var persona:Dictionary=a.persona()
	if a.state==Actor.QUEUE and not a.misbehaved:
		if a.fig.kind=="anzug" and not a.stole_this_day and a.wait>15. and money>=12 and not someone_near(a.global_position,4.0):
			a.misbehaved=true
			a.stole_this_day=true
			a.stolen_cash=mini(maxi(4,money/3),9+day)
			money-=a.stolen_cash
			stolen_today+=a.stolen_cash
			a.state=Actor.THIEF
			a.t=0.
			_line.erase(a.idx)
			rpc("guest_line",a.idx,"ICH WAR DAS NICHT!")
			shout("Der Anzugtyp hat %d € geklaut! Schnappt ihn!"%a.stolen_cash)
			push()
			return
		if a.fig.kind=="tourist" and a.wait>12.:
			a.misbehaved=true
			a.state=Actor.LOST
			a.lost_target=world.safe_ground(Vector3(-33.,0,8.),.05)
			a.t=0.
			_line.erase(a.idx)
			rpc("guest_line",a.idx,"WO GEHT'S ZUR SCHLANGE?")
			return
		if a.fig.kind=="junggeselle" and a.wait>8.:
			a.misbehaved=true
			effect("puke",world.safe_ground(a.global_position,0.))
			a.sick_t=3.2
			rpc("guest_line",a.idx,"DAS WAR NUR DIE BRATWURST.")
			return
	rpc("guest_line",a.idx,persona["line"])


func _guests_tick(delta: float) -> void:
	for id in guest_shove_cd.keys():
		guest_shove_cd[id]=float(guest_shove_cd[id])-delta
		if guest_shove_cd[id]<=0.:guest_shove_cd.erase(id)
	lying = 0
	for a in actors:
		if a.ko and a.state == Actor.RAG and cargo != a.code() and cart_for_cargo(a.code())==null and holders(a.code()).is_empty():
			lying += 1
	_spawn_t -= delta
	if _spawn_t <= 0.0 and not quiet:
		_spawn_t = maxf(2.2, 3.5 - day * 0.25) * (1.0 + 0.5 * lying)
		if _line.size() < QUEUE_MAX:
			for a in actors:
				if a.state == Actor.HIDDEN:
					a.arrive(DOOR + Vector3(randf_range(-0.8, 0.8), 0, 0))
					_line.append(a.idx)
					break
	for a in actors:
		if not quiet:_guest_macke(a,delta)
		match a.state:
			Actor.RAG:
				if a.doll:
					a.rag_tick(delta)
			Actor.QUEUE:
				var n := _line.find(a.idx)
				if n < 0:
					_line.append(a.idx)
					n = _line.size() - 1
				if a.walk_to(_slot(n), 2.6*float(a.persona()["walk"]), delta):
					a.face(car.hub, delta)
				a.wait += delta
				if a.wait > PATIENCE*float(a.persona()["patience"])*(1.25 if day==1 and crew_peak==1 else 1.) and not quiet:
					a.state = Actor.ANGRY
					a.t = 0.0
					_line.erase(a.idx)
					if randf() < 0.5:
						effect("boss", a.centre())
			Actor.BOARD:
				a.t+=delta
				if not car.still() or car.bars or seats[a.link] != 0 or car.seat[a.link] == Carousel.TORN or a.t>13.:
					a.state = Actor.QUEUE
					a.t=0.
					_line.push_front(a.idx)
				elif a.walk_to(car.seat_foot(a.link), 2.6, delta, 0.6):
					seats[a.link] = a.code()
					a.ridden = 0.0
					a.board(a.link)
					push()
			Actor.LEAVE:
				if a.side_leaving:
					a.t+=delta
					if a.walk_to(a.side_exit,2.4,delta,.55) or a.t>7.0:
						a.gone()
				else:
					a.t+=delta
					if a.walk_to(DOOR,2.4,delta,1.2) or (a.t>28. and not someone_near(a.global_position,10.)):
						a.gone()
			Actor.ANGRY:
				_angry(a, delta)
			Actor.THIEF:
				a.t+=delta
				if a.walk_to(DOOR,3.8,delta,1.1) or a.t>35.:a.gone()
			Actor.LOST:
				a.t+=delta
				if a.walk_to(a.lost_target,2.2,delta) or a.t>17.:
					a.state=Actor.QUEUE
					_line.append(a.idx)
					rpc("guest_line",a.idx,"AH DA WAR'S JA.")


func _angry(a: Actor, delta: float) -> void:
	a.t += delta
	var best: Player = null
	for p in players.values():
		if p.state == Player.WALK and (best == null or a.global_position.distance_to(p.global_position) < a.global_position.distance_to(best.global_position)):
			best = p
	if best == null or a.t > 16.0:
		a.state = Actor.LEAVE
		a.t=0.
		return
	if a.walk_to(best.global_position, 4.3*float(a.persona()["walk"]), delta, 1.0):
		var d := best.global_position - a.global_position
		d.y = 0.0
		if not guest_shove_cd.has(best.id):
			guest_shove_cd[best.id]=10. if crew_peak==1 else 8.
			tell(best.id,"fling",[d.normalized()*(5.0*float(a.persona()["shove"]))+Vector3.UP*3.0,false])
			effect("slap",best.global_position+Vector3.UP*1.2)
			if a.fig.kind=="oma":rpc("guest_line",a.idx,"DAS WAR DIE HANDTASCHE!")
		else:
			rpc("guest_line",a.idx,"ICH WARTE NICHT NOCHMAL!")
		a.state = Actor.LEAVE
		a.t=0.


## Schubkarre kippt bei Tempo oder scharfen Kurven
func _barrow_tick(delta: float) -> void:
	var hs := holders(props[1].code())
	if hs.is_empty() or not players.has(hs[0]):
		_barrow_tilt = 0.0
		return
	var p: Player = players[hs[0]]
	var turn := absf(wrapf(p.facing() - _barrow_yaw, -PI, PI)) / maxf(delta, 0.001)
	_barrow_yaw = p.facing()
	_barrow_tilt = maxf(0.0, _barrow_tilt + (minf(turn, 12.0) * 0.35 + maxf(0.0, p.pace_now - 3.4) * 1.5 - 1.0) * delta)
	if cargo == 0:
		_barrow_tilt = 0.0
	if _barrow_tilt > 1.0:
		_barrow_tilt = 0.0
		var c := cargo
		cargo = 0
		var side := Basis(Vector3.UP, p.facing()) * Vector3(randf_range(-3, 3), 2.5, -3.0)
		var a := guest(c)
		if a and a.doll:
			a.doll.kick(side)
		elif c > 0:
			tell(c, "fling", [side, false])
		effect("thud", props[1].global_position)
		shout("Schubkarre umgekippt.")
		push()


## Wer zu weit vom Getragenen weg ist, verliert den Griff
func _grip_tick() -> void:
	for id in holds.keys():
		var c: int = holds[id]
		if c <= -101 or not players.has(id):
			continue
		var lost := false
		if c > 0:
			if carry_grace.has(id):continue
			# frisch umgefallene Mitspieler melden sich erst mit dem naechsten Paket
			lost = not players.has(c) or players[c].state != Player.RAG or players[c].body_pos().distance_to(players[id].global_position) > 3.8
		else:
			lost = guest(c).centre().distance_to(players[id].global_position) > 3.8
		if lost:
			holds.erase(id)
			push()


func _announce() -> void:
	var marks := [120.0, 60.0, 20.0]
	var texts := ["CHEF: Noch 2 Minuten! Wo ist mein Geld?", "CHEF: Eine Minute! Stufe 5, hab ich gesagt!", "CHEF: Ich zähle schon."]
	while _warned < marks.size() and time_left <= marks[_warned]:
		if money < quota:
			shout(texts[_warned])
		_warned += 1


func _physics_process(delta: float) -> void:
	if not is_server() or _busy():
		return
	repair.tick(delta)
	car.tick(delta)
	side.tick(delta)
	_service_tick()
	events.tick(delta)
	gamble.tick(delta)
	smoke.tick(delta)
	_pa_tick(delta)
	for cart in carts:
		cart.tow_velocity=Vector3.ZERO
	for cart in carts:
		if cart.owner_id:
			cart.reel(delta)
	_cart_recovery_tick(delta)
	for cart in carts:
		cart.tick(delta)
	_guests_tick(delta)
	_barrow_tick(delta)
	river.tick(self,delta)
	_friend_tick(delta)
	_grip_tick()
	pot_show = 0.0
	for i in Carousel.SEATS:
		var a := guest_on(i)
		if a:
			pot_show += a.pot
	if not quiet:
		_announce()


# ------------------------------------------------------------------ Lage der Dinge uebertragen
func _send_world() -> void:
	var live:=_live_host_peers()
	if live.is_empty():return
	var a := PackedFloat32Array([time_left, car.omega, car.ang, car.heat, car.stop_t, pot_show, lying])
	for x in actors:
		if x.state != Actor.HIDDEN:
			x.pack(a)
	for p in props:
		if p.active:
			p.pack(a)
	var side_motion:PackedFloat32Array=side.motion_pack()
	var cart_motion:Array=carts.map(func(c:Dienstcart)->Array:return [c.global_position,c.heading,c.roll,c.speed,c.spin_level(),c.push_progress])
	for id in live:
		rpc_id(id,"_world",a)
		rpc_id(id,"_side_motion",side_motion)
		rpc_id(id,"_event_motion",events.remaining)
		rpc_id(id,"_cart_motion",cart_motion)


@rpc("authority", "call_remote", "unreliable_ordered")
func _event_motion(remaining:float)->void:
	if phase==Phase.WORK and events.current>=0:events.remaining=remaining


@rpc("any_peer","call_remote","reliable")
func req_smoke(kind:String,arg:int=0)->void:
	if is_server() and not _busy():smoke.action(_sender(),kind,arg)


@rpc("any_peer","call_remote","reliable")
func req_gamble(kind:String,arg:int=0)->void:
	if is_server() and not _busy():gamble.action(_sender(),kind,arg)


@rpc("any_peer", "call_remote", "reliable")
func req_event_action(index:int)->void:
	if is_server() and not _busy():events.action(_sender(),index)


@rpc("authority", "call_remote", "unreliable_ordered")
func _side_motion(data:PackedFloat32Array)->void:
	if phase==Phase.WORK:side.motion_unpack(data)


@rpc("any_peer", "call_remote", "reliable")
func req_side_control(index:int,direction:int)->void:
	if is_server() and not _busy():side.control(_sender(),index,direction)


@rpc("any_peer", "call_remote", "reliable")
func req_side_repair(index:int)->void:
	if is_server() and not _busy() and index>=0 and index<3:
		if side.states[index]["fault"]:repair.begin(_sender(),100+index)
		else:side.patrol(_sender(),index)


@rpc("any_peer","call_remote","reliable")
func req_repair(what:String,k:int,value:float=0.,flag:bool=false)->void:
	if is_server() and not _busy():repair.action(_sender(),what,k,value,flag)


@rpc("authority", "call_remote", "unreliable_ordered")
func _world(a: PackedFloat32Array) -> void:
	if a.size() < 7 or (a.size() - 7) % 10 != 0 or phase != Phase.WORK:
		return
	time_left = a[0]
	car.correct(a)
	pot_show = a[5]
	lying = int(a[6])
	var seen := {}
	for o in range(7, a.size(), 10):
		var k := int(a[o])
		seen[k] = true
		if k >= 200 and k < 200 + props.size():
			props[k - 200].unpack(a, o)
		elif k >= 0 and k < actors.size():
			actors[k].unpack(a, o)
	for x in actors:
		if x.state != Actor.HIDDEN and not seen.has(x.idx):
			x.gone()
	for p in props:
		if p.active and not seen.has(200 + p.idx):
			p.put_away()


# Send client inputs only to the host, then unicast the validated movement
# to live peers. ENet's automatic broadcast relay can otherwise forward a
# packet to a peer that is just disappearing (channel 0, max channels 0).
func _host_connection_live()->bool:
	var transport:=multiplayer.multiplayer_peer
	if transport==null or transport.get_connection_status()!=MultiplayerPeer.CONNECTION_CONNECTED:return false
	if transport is ENetMultiplayerPeer:
		var ep:ENetPacketPeer=(transport as ENetMultiplayerPeer).get_peer(1)
		return ep!=null and ep.get_state()==ENetPacketPeer.STATE_CONNECTED
	return true


func send_player(pos:Vector3,qt:Quaternion,pitch:float,speed:float,flags:int)->void:
	if _closing or names.size()<=1:return
	if is_server():
		_send_player_to_peers(1,pos,qt,pitch,speed,flags)
	elif _host_connection_live():
		rpc_id(1,"_player",pos,qt,pitch,speed,flags)


func _send_player_to_peers(source:int,pos:Vector3,qt:Quaternion,pitch:float,speed:float,flags:int)->void:
	for id in _live_host_peers():
		if id!=source:rpc_id(id,"_player_from_host",source,pos,qt,pitch,speed,flags)


@rpc("any_peer","call_remote","unreliable_ordered")
func _player(pos:Vector3,qt:Quaternion,pitch:float,speed:float,flags:int)->void:
	if _closing or not is_server():return
	var source:=multiplayer.get_remote_sender_id()
	var p:Player=players.get(source)
	if p==null or p.is_me:return
	if not pos.is_finite() or not qt.is_finite() or not is_finite(pitch) or not is_finite(speed):
		rejected_motion_samples+=1;rejected_motion_kinds[0]+=1;return
	if qt.length_squared()<.001 or not is_finite(qt.length_squared()):
		rejected_motion_samples+=1;rejected_motion_kinds[1]+=1;return
	if pos.length_squared()>1000000.:
		rejected_motion_samples+=1;rejected_motion_kinds[2]+=1;return
	qt=qt.normalized()
	pitch=clampf(pitch,-1.45,1.45)
	speed=clampf(speed,0.,20.)
	flags=flags&7
	p.net_state(pos,qt,pitch,speed,flags)
	_send_player_to_peers(source,pos,qt,pitch,speed,flags)


@rpc("authority","call_remote","unreliable_ordered")
func _player_from_host(source:int,pos:Vector3,qt:Quaternion,pitch:float,speed:float,flags:int)->void:
	if _closing:return
	var p:Player=players.get(source)
	if p and not p.is_me:p.net_state(pos,qt,pitch,speed,flags)


func send_voice(pkt:PackedByteArray)->void:
	if _closing or pkt.is_empty() or pkt.size()>Voice.CHUNK:return
	if is_server():
		_send_voice_to_peers(1,pkt)
	elif _host_connection_live():
		rpc_id(1,"_voice",pkt)


func _send_voice_to_peers(source:int,pkt:PackedByteArray)->void:
	for id in _live_host_peers():
		if id!=source:rpc_id(id,"_voice_from_host",source,pkt)


@rpc("any_peer","call_remote","unreliable_ordered",2)
func _voice(pkt:PackedByteArray)->void:
	if _closing or not is_server() or pkt.is_empty() or pkt.size()>Voice.CHUNK:return
	var source:=multiplayer.get_remote_sender_id()
	var p:Player=players.get(source)
	if p and not p.is_me:
		p.hear(pkt)
		_send_voice_to_peers(source,pkt)


@rpc("authority","call_remote","unreliable_ordered",2)
func _voice_from_host(source:int,pkt:PackedByteArray)->void:
	if _closing:return
	var p:Player=players.get(source)
	if p and not p.is_me and pkt.size()<=Voice.CHUNK:p.hear(pkt)


# ------------------------------------------------------------------ Nur bei einem Spieler
@rpc("authority", "call_remote", "reliable")
func fling(vel: Vector3, knock: bool) -> void:
	if me():
		me().rag(vel, knock)


@rpc("authority", "call_remote", "reliable")
func wake() -> void:
	if me():
		me().ko_t = 0.0


@rpc("authority", "call_remote", "reliable")
func wet(dir: Vector3) -> void:
	if me() == null:
		return
	hud.glitch(0.6)
	if me().state == Player.RAG:
		me().ko_t = 0.0
	else:
		me().rag(dir * 4.0 + Vector3.UP * 2.0, false)


func say_to(id: int, text: String) -> void:
	tell(id, "say", [text])


# ------------------------------------------------------------------ Effekte (alle)
func shout(text: String) -> void:
	rpc("say", text)


static func pa_variant(index:int,roll:float,late:bool)->int:
	if not late or roll>=.055:return index
	match index:
		2:return 12
		5:return 13
		9:return 14
	return index


func _pa_tick(delta:float)->void:
	if not is_server() or phase!=Phase.WORK or pa_intro_done or pa_intro_t<=0.:return
	pa_intro_t-=delta
	if pa_intro_t<=0.:
		pa_intro_done=true
		effect("pa",Vector3.ZERO,11)
		shout("ANSAGER: Der Ansager wurde eingespart. Ich war im Angebot.")


func effect(kind: String, pos: Vector3, k := 0) -> void:
	var local_k:=k
	if kind=="pa" and is_server() and not quiet:
		local_k=pa_variant(k,pa_rng.randf(),day>1 or time_left<DAY_TIME-120.)
	rpc("fx", kind, pos, local_k)


@rpc("authority", "call_local", "reliable")
func say(text: String) -> void:
	if not _closing:hud.toast(text)


@rpc("authority", "call_local", "reliable")
func fx(kind: String, pos: Vector3, k: int) -> void:
	if _closing:return
	match kind:
		"rauchwolk":
			smoke.puff_visual(pos,k)
			sfx.at("rauch_atem",pos,-5.,1.,18.)
		"pa":
			parkton.announce(k)
		"snap":
			world.spark(pos, 90, 8.0)
			sfx.at("spark", pos, 2.0, 0.8, 80.0)
			sfx.at("crash", pos, 0.0, 1.4, 80.0)
			_shake_near(pos, 0.9)
		"tight":
			sfx.at("tight", pos, -2.0, 1.0, 30.0)
		"tape":
			sfx.at("tape_riss", pos, 0.0, 1.0, 30.0)
		"thud":
			sfx.at("thud", pos, 4.0, 1.0, 45.0)
			sfx.at("oof", pos, 0.0, randf_range(0.8, 1.3), 35.0)
		"scream":
			sfx.at("scream%d" % k, pos, 3.0, 1.0, 80.0)
		"boss":
			sfx.at("boss%d" % randi_range(0, 2), pos + Vector3.UP * 0.7, 2.0, 1.1, 30.0)
		"horn":
			sfx.at("horn", pos, 0.0, 1.0, 90.0)
		"splash":
			sfx.at("splash", pos, 2.0, 1.0, 35.0)
			_droplets(pos)
		"puke":
			# Lokaler Ausdruck aus dem vorhandenen Effekt und Sitzstatus, kein zusätzliches Netzwerkfeld.
			var naechster: Actor
			var dist := INF
			for gast: Actor in actors:
				if gast.state in [Actor.HIDDEN,Actor.RAG]:
					continue
				var q:Vector3 = car.seat_pos(gast.link) if gast.state==Actor.RIDE else gast.global_position
				var d := Vector2(q.x-pos.x,q.z-pos.z).length_squared()
				if d < dist:
					naechster = gast
					dist = d
			if naechster and dist < 6.25:
				naechster.sick_t = 3.2
			sfx.at("vomit", pos + Vector3.UP * 2.0, 3.0, randf_range(0.85, 1.2), 40.0)
			_droplets(pos + Vector3.UP * 1.35,true)
			_puddle(pos)
		_:
			sfx.at(kind, pos, 0.0, 1.0, 40.0)


func _droplets(pos: Vector3, puke := false) -> void:
	var p := CPUParticles3D.new()
	var m := SphereMesh.new()
	m.radius = 0.035
	m.height = 0.07
	m.radial_segments = 6
	m.rings = 3
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(.48,.53,.12) if puke else Color(0.48, 0.76, 0.88, .80)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.1
	mat.emission_enabled = true
	mat.emission = Color(.08,.09,.015) if puke else Color(0.10, 0.18, 0.25)
	m.material = mat
	p.mesh = m
	p.amount = maxi(12,roundi((38. if puke else 90.)*[.36,.62,1.,1.2][world.graphics_quality]))
	p.lifetime = 0.7 if puke else 0.9
	p.one_shot = true
	p.explosiveness = 0.95
	p.direction = Vector3.UP
	p.spread = 80.0
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 2.2 if puke else 4.5
	p.scale_amount_min = .4
	p.scale_amount_max = 1.35
	add_child(p)
	p.global_position = pos
	p.emitting = true
	get_tree().create_timer(1.6).timeout.connect(p.queue_free)


func _puddle(pos: Vector3) -> void:
	var n := MeshInstance3D.new()
	# Unregelmäßige nasse Fläche, die Spielflächenprüfung bleibt ein Radius von .55.
	var surf := SurfaceTool.new()
	surf.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 48:
		var a := i*TAU/48.0
		var b := (i+1)*TAU/48.0
		var ra := .55 + .045*sin(a*7.0) + .035*cos(a*3.0)
		var rb := .55 + .045*sin(b*7.0) + .035*cos(b*3.0)
		surf.set_normal(Vector3.UP)
		surf.add_vertex(Vector3.ZERO)
		surf.set_normal(Vector3.UP)
		surf.add_vertex(Vector3(cos(b)*rb,0,sin(b)*rb))
		surf.set_normal(Vector3.UP)
		surf.add_vertex(Vector3(cos(a)*ra,0,sin(a)*ra))
	n.mesh = surf.commit()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(.43,.48,.12)
	m.roughness = 0.19
	m.clearcoat_enabled = true
	m.clearcoat = .85
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	n.material_override = m
	add_child(n)
	n.global_position = world.safe_ground(pos,.012)
	n.scale = Vector3(randf_range(0.8, 1.3), 1, randf_range(0.8, 1.3))
	_puddles.append({"node": n, "t": 60.0})


func in_puddle(p: Vector3) -> bool:
	for q in _puddles:
		var c: Vector3 = q["node"].global_position
		if Vector2(p.x - c.x, p.z - c.z).length() < 0.55:
			return true
	return false


func _shake_near(pos: Vector3, amount: float) -> void:
	if me():
		shake = maxf(shake, amount * clampf(1.0 - me().global_position.distance_to(pos) / 18.0, 0.0, 1.0))


func _process(delta: float) -> void:
	shake = maxf(0.0, shake - delta * 1.7)
	if phase == Phase.WORK:
		time_left = maxf(0.0, time_left - delta)
		if is_server() and time_left <= 0.0:
			_end_day()
	if is_server() and names.size() > 1 and phase == Phase.WORK:
		_tick -= delta
		if _tick <= 0.0:
			_tick = 0.066
			_send_world()
	# abends geht es los, mit der Zeit wird es dunkel
	var dusk := 0.62 * clampf(time_left / DAY_TIME, 0.0, 1.0) if phase == Phase.WORK else 0.3
	world.dawn = lerpf(world.dawn, dusk, minf(1.0, delta * 0.8))
	var people := 0
	for a in actors:
		people += 1 if a.state == Actor.QUEUE else 0
	_crowd.volume_db = linear_to_db(maxf(people / 14.0, 0.0001)) + 1.0
	for q in _puddles.duplicate():
		q["t"] -= delta
		if q["t"] <= 0.0:
			q["node"].queue_free()
			_puddles.erase(q)
	if phase == Phase.MENU:
		_menu_t += delta * 0.05
		menu_cam.position = Vector3(-52, 0, -10) + Vector3(sin(_menu_t + 0.5) * 19.0, 5.0 + sin(_menu_t * 0.7) * 1.2, cos(_menu_t + 0.5) * 19.0)
		menu_cam.look_at(Vector3(-54, 4.2, -10))


func _unhandled_input(e: InputEvent) -> void:
	if phase == Phase.MENU or me() == null:
		return
	if e is InputEventJoypadButton and e.pressed and e.button_index==JOY_BUTTON_START:
		get_viewport().set_input_as_handled()
		hud.toggle_pause()
	elif e is InputEventJoypadButton and e.pressed and e.is_action("lamp"):
		me().lamp_on=not me().lamp_on
	elif e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		me().look(e.relative)
	elif e is InputEventMouseButton and e.pressed and not _busy() and not hud.paused():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif e is InputEventKey and e.pressed and not e.echo:
		if e.physical_keycode == KEY_F1:
			hud.toggle_tutorial()
		elif e.physical_keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			hud.toggle_pause()
		elif e.is_action("lamp"):
			me().lamp_on = not me().lamp_on
			sfx.ui("button", -12.0, 1.6)

@rpc("authority","call_remote","reliable")
func river_push(flow: Vector3, splash: bool) -> void:
	var player:=me()
	if player and not _busy() and not cart_for(player.id):
		player.current=flow
		player.current_t=.36 if flow!=Vector3.ZERO else 0.0
		if splash:
			player.wet=8.0
			hud.toast("Verdammt! Sogar die Socken sind nass!")
			hud.glitch(.42)

# Positiv = registrierter Baum/Fels, negativ = anderer Wagen, 0 = lösen.
# Der Client sendet keine Weltposition und keine Zugkraft.
@rpc("any_peer","call_remote","reliable")
func req_winch(index: int, hook: int) -> void:
	var id:=_sender()
	if not is_server() or _busy() or not players.has(id) or index<0 or index>=carts.size():
		return
	var cart:=carts[index]
	if hook==0:
		if cart.owner_id==id or (cart.owner_id and cart.driver==id):
			cart.detach()
		return
	if cart.owner_id or held(id)!=0 or cart.passenger==id:
		return
	if cart.driver!=id and (cart.driver or cart_for(id) or not _cart_near(id,index) or players[id].state!=Player.WALK):
		return
	if hook>world.ufer.anchors.size() or hook< -carts.size() or hook==-index-1:
		return
	for other in carts:
		if other.owner_id==id or other.hook_id==-index-1 or (hook<0 and (other.hook_id==hook or (other.idx==-hook-1 and other.owner_id))):
			return
	var target:=cart.anchor(hook)
	if not cart.can_attach(hook,target):
		say_to(id,"Kein freier Zugweg. Versuch einen anderen Haken.")
		return
	cart.owner_id=id
	cart.hook_id=hook
	cart.reel_left=8
	cart.last_gap=cart.global_position.distance_to(target)
	cart.no_progress=0
	effect("ratchet",cart.global_position)
	push()
