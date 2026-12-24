extends CharacterBody3D
## Aushilfe. Eigene Figur wird lokal gesteuert, fremde Figuren kommen aus Netzpaketen.

const Figure := preload("res://scripts/figure.gd")
const Ragdoll := preload("res://scripts/ragdoll.gd")
const Voice := preload("res://scripts/voice.gd")
const Actor := preload("res://scripts/actor.gd")
const Carousel := preload("res://scripts/carousel.gd")

enum { WALK, SEAT, HANG, RAG, CART }

const EYE := 1.62
const LAYER_HAND := 4
const LAYER_MIRROR := 8

var game: Node
var id := 1
var is_me := false
var state := WALK
var yaw := 0.0
var pitch := 0.0
var lamp_on := false
var working := false
var talking := false
var target := {}
var _work_lost:=0.
var progress := 0.0
var cam: Camera3D
var controls := true
var highfive_t:=0.0
var _friend_bands:Node3D
var friend_carry_t:=0.0
var ko_t := 0.0        # Restzeit bewusstlos
var _repair_key:=-1
var _repair_send:=0.
var _repair_angle:=0.
var _repair_angle_set:=false
var _repair_turn:=0.
var _grip_send:=0.
var _help_send:=0.
var _cart_push_send:=0.
var grip := 1.0        # Kraft beim Haengen
var pace_now := 0.0    # Laufgeschwindigkeit, auch bei Mitspielern
var doll: Ragdoll

var _fig: Figure
var _lamp: SpotLight3D
var _wrench: Node3D
var _grip_l: Node3D
var _grip_r: Node3D
var _carried_preview: Node3D
var _carried_water: MeshInstance3D
var _carried_tip:MeshInstance3D
var _carried_code := 0
var _masked_meshes := {}
const HAND_STIL := preload("res://assets/models/kirmes/hand_schluessel.glb")
const CIG_HAND := preload("res://assets/models/kirmes/hand_kippe.glb")
const PACK_HAND := preload("res://assets/models/kirmes/hand_schachtel.glb")
const GRIFF_STIL := preload("res://assets/models/kirmes/hand_griff.glb")
var _name_tag: Label3D
var _speaker: AudioStreamPlayer3D
var _rag_t := 0.0
var _phase := 0.0
var _step_side := false
var _cam_basis := Basis.IDENTITY
var _aim_origin := Vector3.ZERO
var _cart_send := 0.0
var _net_pos := Vector3.ZERO
var _net_quat := Quaternion.IDENTITY
var _send := 0.0
var _ratchet := 0.0
var _place := -1       # Sitz oder Haengeplatz
var _leaving := 0.0    # Abmeldung vom Sitz ist unterwegs
var _talk_peak:=0.
var _talk_t := 0.0
var _slip_t := 0.0
var _hop_t := 0.0
var current := Vector3.ZERO
var current_t:=0.0
var wet:=0.0


func setup(g: Node, peer: int, me: bool, display_name: String) -> void:
	game = g
	id = peer
	is_me = me
	var c := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.75
	c.shape = cap
	c.position.y = 0.875
	add_child(c)
	collision_layer = 2 if me else 0
	collision_mask = 1
	floor_snap_length = 0.3
	_fig = Figure.new()
	add_child(_fig)
	_fig.setup(g.world, {}, "aushilfe")
	_build_friend_bands()
	var ids: Array = g.names.keys()
	ids.sort()
	_fig.set_worker_slot(maxi(ids.find(id),0))
	_lamp = SpotLight3D.new()
	_lamp.light_color = Color(1.0, 0.96, 0.88)
	_lamp.light_energy = 4.6
	_lamp.spot_range = 24.0
	_lamp.spot_angle = 27.0
	_lamp.spot_angle_attenuation = 0.7
	_lamp.spot_attenuation = 1.1
	if me:
		_fig.set_layers(LAYER_MIRROR, false)
		cam = Camera3D.new()
		cam.fov = g.hud.field_of_view
		cam.near = 0.06
		cam.far = 190.0
		cam.cull_mask = 0xFFFFF & ~LAYER_MIRROR
		cam.top_level = true
		add_child(cam)
		cam.add_child(_lamp)
		_lamp.position = Vector3(0.18, -0.12, 0.0)
		_lamp.shadow_enabled = true
		_lamp.shadow_bias = 0.06
		_wrench = g.world.style_model(HAND_STIL)
		cam.add_child(_wrench)
		_wrench.scale = Vector3.ONE * .71
		_grip_r = g.world.style_model(GRIFF_STIL)
		_grip_l = g.world.style_model(GRIFF_STIL)
		cam.add_child(_grip_r)
		cam.add_child(_grip_l)
		_grip_l.scale = Vector3(-.77,.77,.77)
		_grip_r.scale = Vector3.ONE*.77
		for hand in [_wrench, _grip_l, _grip_r]:
			for mi: MeshInstance3D in hand.find_children("*","MeshInstance3D",true,false):
				mi.layers = LAYER_HAND
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_grip_l.visible = false
		_grip_r.visible = false
	else:
		add_child(_lamp)
		_lamp.position = Vector3(0, 1.35, -0.25)
		_name_tag = g.world.label(display_name, 0.16, Color(0.9, 0.95, 0.9), self)
		_name_tag.position.y = 2.05
		_name_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_speaker = Voice.make_speaker()
		add_child(_speaker)
		_speaker.position.y = 1.6


func _build_friend_bands()->void:
	_friend_bands=Node3D.new()
	_friend_bands.name="FreundTape"
	_fig.add_child(_friend_bands)
	var tape_mat:=StandardMaterial3D.new()
	tape_mat.albedo_color=Color("bbb6a2")
	tape_mat.roughness=.76
	for y in [.91,1.08]:
		var band:=CylinderMesh.new()
		band.top_radius=.265
		band.bottom_radius=.265
		band.height=.075
		band.radial_segments=16
		var piece:=MeshInstance3D.new()
		piece.mesh=band
		piece.material_override=tape_mat
		piece.position.y=y
		piece.scale.z=.74
		piece.layers=LAYER_MIRROR if is_me else 2
		_friend_bands.add_child(piece)
	_friend_bands.visible=false


func _drop_doll() -> void:
	friend_carry_t=0.0
	if doll:
		doll.end()
		doll = null


func place(pos: Vector3, look_yaw: float) -> void:
	_drop_doll()
	collision_layer = 2 if is_me else 0
	collision_mask = 1
	global_transform = Transform3D(Basis.IDENTITY if is_me else Basis(Vector3.UP, look_yaw), pos)
	_net_pos = pos
	_net_quat = Quaternion(Vector3.UP, look_yaw)
	yaw = look_yaw
	pitch = 0.0
	velocity = Vector3.ZERO
	pace_now=0.
	state = WALK
	_place = -1
	_cam_basis = Basis(Vector3.UP, yaw)
	# Spawn, recovery and getting out of a cart must not leave the camera
	# pointing from the previous location for a physics/input tick.
	if is_me and is_instance_valid(cam):
		_aim_origin=global_position+Vector3.UP*EYE
		cam.global_transform=Transform3D(_cam_basis,_aim_origin)


func facing() -> float:
	return yaw if is_me else global_rotation.y


func body_pos() -> Vector3:
	return doll.torso.global_position if doll else global_position + Vector3(0, 0.9, 0)


func look(rel: Vector2) -> void:
	if _repair_key>=0 and Input.is_action_pressed("use"):
		# Clockwise mouse/joystick circle, not a held button. Reversing
		# direction reverses the wrench. View stays on the actual screw.
		if rel.length_squared()>=.8:
			var a:=rel.angle()
			if _repair_angle_set:_repair_turn+=clampf(wrapf(a-_repair_angle,-PI,PI),-.65,.65)
			_repair_angle=a;_repair_angle_set=true
		return
	var sens:float=game.hud.sensitivity
	yaw -= rel.x * 0.0024*sens
	pitch = clampf(pitch - rel.y * 0.0024*sens, -1.45, 1.45)


func hear(pkt: PackedByteArray) -> void:
	if not is_instance_valid(_speaker):return
	Voice.feed(_speaker,pkt)
	var peak:=0.
	for i in range(0,pkt.size(),8):peak=maxf(peak,absf(Voice.decode(pkt[i])))
	_talk_peak=clampf(peak*2.4,0.,1.)
	_talk_t=.3


# ------------------------------------------------------------------ Eigene Figur
## Umfallen; knock = danach bewusstlos
func rag(vel: Vector3, knock: bool) -> void:
	if knock:
		ko_t = maxf(ko_t, 5.0 if game.names.size() < 2 else 25.0)
	if state == RAG:
		doll.kick(vel)
		return
	if state == SEAT or state == HANG:
		_place = -1
		_leaving = 1.0
		yaw = atan2(-vel.x, -vel.z)
		game.ask("req_leave", [])
	state = RAG
	_rag_t = 0.0
	target = {}
	progress = 0.0
	working = false
	doll = Ragdoll.new()
	add_child(doll)
	doll.setup(_fig, Transform3D(Basis(Vector3.UP, yaw), global_position), vel)
	if game.held(id) != 0:
		game.ask("req_drop", [Vector3.ZERO])
	game.hud.glitch(0.8)
	game.sfx.at("oof", global_position + Vector3.UP, -2.0, 1.0, 30.0)


func _stand_up() -> void:
	var p := doll.torso.global_position
	var y := doll.yaw()
	if game.holders(id).size() > 0 or game.cargo == id:
		game.ask("req_free", [])
	place(game.world.safe_ground(p, maxf(.05,p.y-.9-game.world.ground_height(p.x,p.z))), y)


func _rag_tick(delta: float) -> void:
	friend_carry_t=maxf(0.,friend_carry_t-delta)
	if friend_carry_t>0. and Input.is_action_just_pressed("jump") and not game.holders(id).is_empty():
		ko_t=0.
		friend_carry_t=0.
		_stand_up()
		return
	_rag_t += delta
	global_position = doll.torso.global_position - Vector3(0, 0.9, 0)
	var goal: Vector3 = game.hold_point(id)
	if goal != Vector3.INF:
		doll.pull(goal)
		if ko_t <= 0.0 and _rag_t > 1.0:
			_stand_up()
	elif current_t>0:
		doll.torso.sleeping=false
		doll.torso.linear_velocity=current+Vector3.UP*clampf((-1.0-doll.torso.global_position.y)*6+.6,-1.0,3.8)
	elif ko_t <= 0.0 and ((_rag_t > 1.2 and doll.torso.linear_velocity.length() < 0.9) or _rag_t > 7.0):
		_stand_up()


func _physics_process(delta: float) -> void:
	if game == null:
		return
	if not is_me:
		if doll:
			doll.pull(_net_pos, 14.0, 30.0)
		return
	if game.phase != game.Phase.WORK:
		return
	if controls:
		if game.gamble.vote_active:
			if Input.is_action_just_pressed("gamble_yes"):game.ask("req_gamble",["vote",1])
			elif Input.is_action_just_pressed("gamble_no"):game.ask("req_gamble",["vote",0])
		var joy:=Input.get_vector("look_left","look_right","look_up","look_down",.21)
		if joy.length_squared()>.001:look(joy*920.*delta)
	current_t=maxf(0,current_t-delta)
	wet=maxf(0,wet-delta)
	_leaving = maxf(0.0, _leaving - delta)
	ko_t = maxf(0.0, ko_t - delta)
	_sync_place()
	if state==WALK or state==CART:
		_winch()
	match state:
		WALK:
			_walk(delta)
			_bumped()
		SEAT:
			global_position = game.seat_xf(_place).origin - Vector3(0, EYE, 0)
			pace_now = 0.0
		HANG:
			_hang(delta)
		RAG:
			_rag_tick(delta)
		CART:
			_cart_tick(delta)
	if state != RAG and state != CART:
		_interact(delta)
	elif _repair_key>=0:_finish_repair()
	talking = game.voice.talking
	_send -= delta
	if _send <= 0.0:
		_send = 0.05
		var flags := (1 if lamp_on else 0) | (2 if state == RAG else 0) | (4 if working else 0)
		var xf := doll.root_xf() if doll else Transform3D(Basis(Vector3.UP, yaw), global_position)
		game.send_player(xf.origin, Quaternion(xf.basis.orthonormalized()), pitch, pace_now, flags)


## Der Server sagt, ob wir sitzen oder haengen
func _sync_place() -> void:
	var cart = game.cart_for(id)
	if cart:
		if state!=CART:
			_drop_doll()
			state=CART
			collision_mask=0
			collision_layer=0
			yaw=0
			pitch=0
		global_position=cart.seat_pos(id)
		velocity=Vector3.ZERO
		return
	elif state==CART:
		place(game.world.safe_ground(global_position,.05),yaw)
	var seat: int = game.seat_of(id)
	var hang: int = game.hang_of(id)
	if seat < 0 and hang < 0:
		_leaving = 0.0
		if state == SEAT or state == HANG:
			_off()
		return
	if _leaving > 0.0:
		return
	var st := SEAT if seat >= 0 else HANG
	if state != st:
		_drop_doll()
		ko_t = minf(ko_t, 3.0)
		state = st
		yaw = 0.0
		pitch = 0.0
		target = {}
	_place = seat if seat >= 0 else hang


func _cart_tick(delta: float) -> void:
	var cart = game.cart_for(id)
	if not cart:
		return
	global_position=cart.seat_pos(id)
	pace_now=0
	target={"kind":"cart_drive","arg":cart.idx}
	_cart_send -= delta
	if cart.driver==id and _cart_send<=0:
		var axes := Input.get_vector("left","right","forward","back") if controls else Vector2.ZERO
		game.ask("req_cart_drive",[cart.idx,axes,not controls or Input.is_action_pressed("run")])
		_cart_send=.05
	if controls and (Input.is_action_just_pressed("use") or Input.is_action_just_pressed("jump")):
		game.ask("req_cart_leave",[])


func _off() -> void:
	var k := _place
	var vel: Vector3 = game.car.seat_velocity(k)
	_place = -1
	if vel.length() > 2.5:
		state = WALK
		yaw = atan2(-vel.x, -vel.z)
		rag(vel + Vector3.UP * 2.0, vel.length() > 9.0)
	else:
		var f: Vector3 = game.car.seat_foot(k)
		var out: Vector3 = f - game.car.hub
		place(f + Vector3(out.x, 0, out.z).normalized() * 0.4, atan2(out.x, out.z))


func _hang(delta: float) -> void:
	global_position = game.hang_xf(_place).origin - Vector3(0, EYE, 0)
	pace_now = 0.0
	grip=float(game.repair.grips.get(id,1.))
	_grip_send-=delta
	if _grip_send<=0.:
		_grip_send=.12
		game.ask("req_repair",["grip",_place,0.,controls and (Input.is_action_pressed("use") or Input.is_action_pressed("run"))])
	_hop_t -= delta
	if not controls:return
	# A second worker can catch the hanging colleague even during a fast ride
	# by hanging nearby. They still have to secure their own grip with Shift.
	if Input.is_action_pressed("friend_tape"):
		_help_send-=delta
		if _help_send<=0.:
			_help_send=.14
			var best:=2.35;var other:=0
			for who in game.hangs:
				if who==id:continue
				var distance:float=(global_position+Vector3.UP).distance_to(game.hang_xf(game.hang_of(who)).origin-Vector3.UP*1.05)
				if distance<best:best=distance;other=who
			if other:game.ask("req_repair",["help",other])
	if Input.is_action_just_pressed("jump"):
		game.ask("req_leave", [])
	elif _hop_t <= 0.0:
		var d := int(Input.is_action_pressed("right")) - int(Input.is_action_pressed("left"))
		if d != 0:
			_hop_t = 0.8
			var k := posmod(_place + d, Carousel.SEATS)
			if game.car.seat[k] == Carousel.TORN:
				game.hud.toast("Da ist kein Sitz mehr.")
			else:
				game.sfx.at("clack", global_position, -6.0, 1.5, 20.0)
				game.ask("req_hang", [k])


## Kreisende Sitze hauen einen um
func _bumped() -> void:
	var c = game.car
	if state != WALK or c.omega < 0.3:
		return
	var mid := global_position + Vector3(0, 1.0, 0)
	for i in Carousel.SEATS:
		if c.seat[i] == Carousel.TORN:
			continue
		var d: Vector3 = c.seat_pos(i) - mid
		if absf(d.y) < 1.0 and Vector2(d.x, d.z).length() < 0.62:
			var v: Vector3 = c.seat_velocity(i)
			if v.length() > 1.8:
				game.sfx.at("thud", global_position + Vector3.UP, 2.0)
				rag(v * 0.9 + Vector3.UP * 3.0, v.length() > 6.0)
				game.hud.toast(["Vom Kettenkarussell geküsst.", "Kopf einziehen wäre eine Option.", "Sitz 1, Aushilfe 0."].pick_random())
			return


func _walk(delta: float) -> void:
	grip = minf(1.0, grip + delta * 0.25)
	_slip_t = maxf(0.0, _slip_t - delta)
	var dir := Vector2.ZERO
	var run := false
	if controls:
		dir = Input.get_vector("left", "right", "forward", "back")
		run = Input.is_action_pressed("run")
	var pace: float = (5.6 if run else 3.3) * game.load_factor(id)
	var want := Basis(Vector3.UP, yaw) * Vector3(dir.x, 0, dir.y) * pace
	if working:
		want *= 0.15
	if current_t>0:
		# Schwung zum Ufer, Spieler dürfen seitlich gegensteuern.
		want+=current*(1.0-.78*dir.length())
	var acc := 11.0 if is_on_floor() else 2.5
	velocity.x = lerpf(velocity.x, want.x, 1.0 - exp(-acc * delta))
	velocity.z = lerpf(velocity.z, want.z, 1.0 - exp(-acc * delta))
	velocity.y -= 14.0 * delta
	if controls and is_on_floor() and Input.is_action_just_pressed("jump"):
		velocity.y = 5.2
	move_and_slide()
	pace_now = Vector2(velocity.x, velocity.z).length()
	if is_on_floor() and pace_now > 0.4:
		_phase += delta * (3.6 + pace_now * 1.35)
		var side := sin(_phase) > 0.0
		if side != _step_side:
			_step_side = side
			game.sfx.at("step%d" % randi_range(0, 2), global_position, -13.0 if pace_now < 4 else -8.0, 1.0, 16.0)
		if run and pace_now > 4.3 and _slip_t <= 0.0 and game.in_puddle(global_position):
			_slip_t = 4.0
			game.sfx.at("splash", global_position, -4.0, 0.8, 20.0)
			rag(velocity * 1.3 + Vector3.UP * 2.5, false)
			game.hud.toast("In die Kotze getreten.")


# ------------------------------------------------------------------ Interaktion
func _aim(pos: Vector3, radius: float, reach: float, vertical:=1.) -> float:
	var d:=pos-_aim_origin
	var fwd:=-_cam_basis.z
	var along:=d.dot(fwd)
	if along < 0.1 or d.length() > reach:
		return INF
	var off:=d-fwd*along
	# Control-panel switches are next to each other horizontally. Forgive
	# a little vertical movement when stepping off a curb, not left/right
	# movement which would accidentally hit the neighbouring stop switch.
	var error:=Vector2(off.dot(_cam_basis.x),off.dot(_cam_basis.y)/vertical).length()/radius
	return error if error<1. else INF


## Was an einer festen Stelle gerade moeglich ist; code = was man in der Hand hat
func _spot(sp: Dictionary, code: int) -> Dictionary:
	var kind: String = sp["kind"]
	var arg: int = sp["arg"]
	var c = game.car
	var body: bool = code > -101 and code != 0 or (code == game.props[1].code() and game.cargo != 0)
	match kind:
		"swing":
			var torn: bool = c.seat[arg] == Carousel.TORN
			if code != 0:
				var p = game.prop(code)
				if not torn and c.seat[arg]==Carousel.LOOSE and game.repair.has_stock(code) and c.still():return {"kind":"repair_patch","arg":arg}
				if not c.still():
					return {}
				if p and p.kind == "seat":
					return {"kind": "mount", "arg": arg} if torn else {}
				return {"kind": "stuff", "arg": arg} if body and not torn and game.seats[arg] == 0 else {}
			if torn:
				return {"kind": "missing", "arg": arg} if c.still() else {}
			if not c.still():
				return {"kind": "hang", "arg": arg}
			if c.seat[arg] == Carousel.LOOSE:
				return {"kind": "fix", "arg": arg}
			var who: int = game.seats[arg]
			if who == 0:
				return {"kind": "sit", "arg": arg}
			return {"kind": "pull", "arg": arg, "code": who} if who < 0 else {}
		"dixi":
			return {"kind": "dixi", "arg": arg} if body else {}
		"deliver":
			return {"kind":"deliver","arg":arg} if arg==game.job and code==game.service_crate().code() else {}
		"event_action":
			return {"kind":kind,"arg":arg} if code==0 and game.events.active_action(arg) else {}
		"gamble_shell_start":
			return {"kind":kind,"arg":arg} if code==0 and game.gamble.shell_phase==0 else {}
		"gamble_shell_pick":
			return {"kind":kind,"arg":arg} if code==0 and game.gamble.shell_phase==2 and game.gamble.shell_owner==id else {}
		"gamble_shell_shove":
			return {"kind":kind,"arg":arg} if code==0 and game.gamble.shell_refund>0. else {}
		"side_control":
			return {"kind":kind,"arg":arg} if code==0 else {}
		"side_repair":
			if game.repair.has_stock(code) and game.side.states[arg]["fault"]:return {"kind":"repair_patch","arg":100+arg}
			if code==0 or (arg==1 and code==game.side.part(arg).code()):return {"kind":kind,"arg":arg}
			return {}
		"repair_cable":
			if code==0 and game.side.states[2]["fault"] and game.side.states[2]["repair"]==1:return {"kind":kind,"arg":arg}
			return {}
		"barrel":
			return {"kind": "barrel"} if code == game.props[0].code() and not game.bucket_full else {}
	if code != 0 or (kind.begins_with("buy_") and game.up.get(kind.trim_prefix("buy_"), false)):
		return {}
	return {"kind": kind, "arg": arg}


func find_target() -> Dictionary:
	if state == SEAT:
		return {"kind": "seated"}
	if state == HANG:
		return {"kind": "fix" if game.car.seat[_place] == Carousel.LOOSE else "hanging", "arg": _place}
	var code: int = game.held(id)
	var best:Dictionary={}
	var score:=INF
	var control:Dictionary={}
	var control_score:=.63
	var blocked_control:=false
	var moving:bool=not game.car.still()
	for sp in game.world.spots:
		var pos:Vector3=sp["node"].global_transform*sp["off"]
		if pos.distance_squared_to(cam.global_position)>30.:continue
		var fly:bool=moving and sp["kind"]=="swing"
		var panel_button:bool=sp["kind"] in ["lever","bars","estop"]
		var station_button:bool=sp["kind"] in ["event_action","side_control","side_repair","repair_cable"]
		var vertical:=1.75 if panel_button else (1.45 if station_button else 1.)
		var q:=_aim(pos,1.1 if fly else sp["radius"],4.6 if fly else sp["reach"],vertical)
		var button:bool=code==0 and sp["kind"] in ["lever","bars","estop","side_control","event_action","repair_cable"]
		if code!=0 and q<.85 and sp["kind"] in ["lever","bars","estop","side_control","side_repair","event_action"]:
			if sp["kind"]!="event_action" or game.events.active_action(sp["arg"]):blocked_control=true
		if q>=score and (not button or q>=control_score):continue
		var t:=_spot(sp,code)
		if t.is_empty():continue
		if q<score:
			score=q
			best=t
		if button and q<control_score:
			control=t
			control_score=q
	# Exact buttons win over a passing swing or guest, even if both are
	# among the fixed spots. Aiming away from the button still grabs the ride.
	if not control.is_empty():return control
	for cart in game.carts:
		var aim := _aim(cart.global_position+Vector3.UP*.85,1.25,3.8)
		var rear := _aim(cart.load_pos(),.66,3.5)
		if code!=0 and rear<score and cart.cargo==0:
			score=rear
			best={"kind":"cart_load","arg":cart.idx}
		elif code==0:
			if cart.cargo!=0 and rear<score and rear<=aim:
				score=rear
				best={"kind":"cart_unload","arg":cart.idx}
			elif aim<score:
				score=aim
				best={"kind":"cart_push" if cart.stuck or cart.tipped else "cart_enter","arg":cart.idx}
	if code != 0:
		if code > -101 and game.props[1].active and game.cargo == 0:
			if _aim(game.props[1].global_position + Vector3(0, 0.2, 0), 0.8, 2.9) < score:
				best = {"kind": "load"}
		return best if not best.is_empty() else {"kind":"carry","hands_full_control":blocked_control}
	for a: Actor in game.actors:
		if a.state in [Actor.HIDDEN, Actor.RIDE, Actor.BOARD, Actor.SIDE] or game.holders(a.code()).size() > 1 or game.cart_for_cargo(a.code()):
			continue
		var q := _aim(a.centre(), 0.55, 2.9)
		if q < score:
			score = q
			best = {"kind": "guest", "code": a.code(), "ko": a.ko}
	for pid in game.players:
		var p = game.players[pid]
		if pid!=id and p.state==WALK and game.cart_for(pid)==null:
			var q:=_aim(p.global_position+Vector3.UP*1.0,.62,2.7)
			if q<score:
				score=q
				best={"kind":"friend","code":pid}
		if pid!=id and game.hang_of(pid)>=0:
			var q:=_aim(game.hang_xf(game.hang_of(pid)).origin-Vector3.UP*1.05,.60,2.7)
			if q<score:score=q;best={"kind":"repair_help","arg":pid}
		if pid != id and p.state == RAG and game.holders(pid).size() < 2:
			var q := _aim(p.body_pos(), 0.6, 2.9)
			if q < score:
				score = q
				best = {"kind": "mate", "code": pid}
	for p in game.props:
		if p.active and game.holders(p.code()).is_empty() and not game.cart_for_cargo(p.code()):
			var q := _aim(p.global_position, 0.5, 2.8)
			if q < score:
				score = q
				best = {"kind": "prop", "code": p.code()}
	return best


func _finish_repair()->void:
	if _repair_key>=0:
		game.ask("req_repair",["end",_repair_key])
		_repair_key=-1;_repair_turn=0.;_repair_angle_set=false;progress=0.

func _physical_repair(k:int,delta:float)->void:
	if not game.repair._near(id,k) or not game.repair._fault(k):_finish_repair();return
	if not Input.is_action_pressed("use"):
		_finish_repair();return
	working=true
	if _repair_key!=k:
		_finish_repair();_repair_key=k;_repair_send=0.;_repair_turn=0.;_repair_angle_set=false
		game.ask("req_repair",["begin",k])
	progress=clampf(game.repair.turn_value(k),0.,1.)
	_repair_send-=delta
	if _repair_send<=0.:
		_repair_send=.105
		game.ask("req_repair",["turn",k,clampf(_repair_turn,-3.,3.),Input.is_action_pressed("forward")])
		_repair_turn=0.

func _interact(delta: float) -> void:
	if _repair_key>=0 and (not controls or not Input.is_action_pressed("use") or not game.repair._fault(_repair_key) or not game.repair._near(id,_repair_key)):_finish_repair()
	var t := target if _repair_key>=0 and Input.is_action_pressed("use") else find_target()
	if t.hash() != target.hash():
		if working and Input.is_action_pressed("use") and target.get("kind","") in ["fix","side_repair","mate"] and _work_lost<.20:
			_work_lost+=delta
		else:
			target=t
			progress=0.
			_work_lost=0.
	else:_work_lost=0.
	working=false
	if not controls:
		return
	var use := Input.is_action_just_pressed("use")
	var alt := Input.is_action_just_pressed("alt")
	var click := Input.is_action_just_pressed("throw")
	if game.friend_tape.has(id) and Input.is_action_just_pressed("friend_tape"):
		game.ask("req_friend_action",[id,"free"])
		return
	var code: int = game.held(id)
	var carried=game.prop(code)
	if carried and carried.kind=="cigpack" and alt:
		game.ask("req_smoke",["take",0])
		return
	if carried and carried.kind=="kippe":
		if alt:
			game.ask("req_smoke",["use",0]);return
		if Input.is_action_just_pressed("smoke_flick"):
			game.ask("req_smoke",["flick",0]);return
		if Input.is_action_just_pressed("smoke_pass"):
			var other:=0
			var best:=INF
			for pid in game.players:
				if pid==id:continue
				var q:float=_aim(game.players[pid].global_position+Vector3.UP,.76,2.7)
				if q<best:best=q;other=pid
			if other:game.ask("req_smoke",["pass",other])
			else:game.hud.toast("Zum Zustecken einen Mitspieler ansehen.")
			return
	if code != 0 and click:
		var fwd := -cam.global_basis.z
		if code == game.props[0].code() and game.bucket_full:
			game.ask("req_splash", [cam.global_position, fwd])
		else:
			game.ask("req_drop", [fwd * 9.0 + Vector3(0, 2.5, 0) + velocity])
		return
	var arg: int = target.get("arg", 0)
	var kind: String = target.get("kind", "")
	var strike:=click or Input.is_action_just_pressed("shove")
	if game.held(id)==0 and strike:
		var machine:int=-1
		if kind in ["fix","sit","pull","hanging","hang"]:machine=arg
		elif kind in ["side_control","side_repair"]:machine=100+arg
		elif kind=="repair_motor" or (kind=="lever" and not game.tape>0):machine=103
		if kind=="lever" and Input.is_action_just_pressed("shove"):machine=103
		if machine>=0 and (kind!="lever" or Input.is_action_just_pressed("shove")):
			game.ask("req_repair",["hit",machine]);return
	match kind:
		"cart_push":
			if Input.is_action_pressed("use") and code==0:
				working=true
				_cart_push_send-=delta
				if _cart_push_send<=0.:
					_cart_push_send=.12
					game.ask("req_cart_push",[arg])
				progress=game.carts[arg].push_progress
			else:_cart_push_send=0.
			return
		"fix":
			if alt:game.ask("req_tape",[arg])
			elif Input.is_action_pressed("friend_tape"):
				working=true;_help_send-=delta
				if _help_send<=0.:_help_send=.14;game.ask("req_repair",["brace",arg])
			else:_physical_repair(arg,delta)
			return
		"repair_help":
			if Input.is_action_pressed("use"):
				working=true;_help_send-=delta
				if _help_send<=0.:_help_send=.14;game.ask("req_repair",["help",arg])
			return
		"repair_patch":
			if use:game.ask("req_repair",["patch",arg])
			return
		"repair_cable":
			if use:game.ask("req_repair",["wire",arg])
			return
		"gamble_shell_shove":
			if Input.is_action_just_pressed("shove"):game.ask("req_gamble",["shell_shove",0])
			return
		"friend":
			var pid:int=target["code"]
			if alt:game.ask("req_friend_action",[pid,"carry"])
			elif Input.is_action_just_pressed("shove"):game.ask("req_friend_action",[pid,"shove"])
			elif Input.is_action_just_pressed("friend_tape"):game.ask("req_friend_action",[pid,"tape"])
			elif use:game.ask("req_friend_action",[pid,"highfive"])
			return
		"mate":
			if alt:
				game.ask("req_grab", [target["code"]])
			elif _work(delta, 1.0):
				game.ask("req_wake", [target["code"]])
			return
		"side_repair":
			if alt and game.tape>0:game.ask("req_repair",["tape",100+arg])
			elif Input.is_action_pressed("friend_tape"):
				working=true;_help_send-=delta
				if _help_send<=0.:_help_send=.14;game.ask("req_repair",["brace",100+arg])
			elif arg!=2 and game.side.states[arg]["fault"]:_physical_repair(100+arg,delta)
			elif use and not game.side.states[arg]["fault"] and game.side.states[arg]["check_ready"]:
				game.ask("req_side_repair",[arg])
			return
		"side_control":
			if alt:game.ask("req_side_control",[arg,-1])
		"lever":
			if alt:
				game.ask("req_lever", [-1])
			elif click:
				game.ask("req_tape", [-1])
		"seated":
			if Input.is_action_just_pressed("jump"):
				game.ask("req_leave", [])
	if not use:
		return
	match kind:
		"cart_enter":
			game.ask("req_cart_enter",[arg])
		"cart_load":
			game.ask("req_cart_load",[arg])
		"cart_unload":
			game.ask("req_cart_unload",[arg])
		"deliver":
			game.ask("req_service",[arg])
		"event_action":
			game.ask("req_event_action",[arg])
		"gamble_slot":
			game.ask("req_gamble",["slot",arg])
		"gamble_hit":
			game.ask("req_gamble",["hit",0])
		"gamble_shell_start":
			game.ask("req_gamble",["shell_start",0])
		"gamble_shell_pick":
			game.ask("req_gamble",["shell_pick",arg])
		"side_control":
			game.ask("req_side_control",[arg,1])
		"lever":
			game.ask("req_lever", [1])
		"estop":
			game.ask("req_estop", [])
		"bars":
			game.ask("req_bars", [])
		"hang":
			game.ask("req_hang", [arg])
		"sit":
			game.ask("req_sit", [arg])
		"pull", "guest", "prop":
			game.ask("req_grab", [target["code"]])
		"mount", "stuff":
			game.ask("req_put", ["swing", arg])
		"dixi":
			game.ask("req_put", ["dixi", arg])
		"load":
			game.ask("req_put", ["barrow", 0])
		"barrel":
			game.ask("req_fill", [])
		"carry":
			game.ask("req_drop", [Vector3.ZERO])
		_:
			if kind.begins_with("buy_"):
				game.ask("req_buy", [kind.trim_prefix("buy_")])


## E halten; true, wenn fertig
func _work(delta: float, seconds: float) -> bool:
	if not Input.is_action_pressed("use"):
		progress = 0.0
		return false
	working = true
	progress += delta / seconds * (1.25 if target.get("kind","") in ["fix","side_repair"] and game.smoke.is_calm(id) else 1.)
	_ratchet -= delta
	if _ratchet <= 0.0:
		_ratchet = 0.5
		game.sfx.at("ratchet", global_position + Vector3.UP, -5.0, 1.0, 25.0)
	if progress < 1.0:
		return false
	progress = 0.0
	target = {}
	return true


# ------------------------------------------------------------------ Darstellung
func _process(delta: float) -> void:
	if game == null:
		return
	var crew: Array = game.names.keys()
	crew.sort()
	_fig.set_worker_slot(maxi(crew.find(id),0))
	var on_ride:bool=game.seat_of(id)>=0 or game.hang_of(id)>=0
	_fig.face=Figure.Face.KO if ko_t>0. else (Figure.Face.FEAR if state==RAG or (on_ride and game.car.omega>1.2) else Figure.Face.NORMAL)
	if is_me:
		_camera(delta)
		_fig.voice_amount=clampf(game.voice.level*2.4,0.,1.) if game.voice.talking else 0.
	else:
		_remote(delta)
		_fig.voice_amount=_talk_peak*clampf(_talk_t/.12,0.,1.)
	var held_prop=game.prop(game.held(id))
	_fig.smoke_holding=state==WALK and held_prop!=null and held_prop.kind in ["kippe","cigpack"]
	var drawing:bool=_fig.smoke_holding and held_prop.kind=="kippe" and game.smoke.puff.has(id)
	_fig.smoke_draw=lerpf(_fig.smoke_draw,1. if drawing else 0.,1.-exp(-delta*15.))
	_fig.scream=on_ride and game.car.omega>1.2 and ko_t<=0.
	if _friend_bands:_friend_bands.visible=game.friend_tape.has(id) and state==WALK
	highfive_t=maxf(0.,highfive_t-delta)
	if highfive_t>0. and state==WALK:_fig.pose=Figure.Pose.HANDS_UP
	if game.repair.helpers.has(id) and state!=RAG:_fig.pose=Figure.Pose.HANDS_UP


func _camera(delta: float) -> void:
	var want: Basis
	var pos: Vector3
	var follow := 20.0
	match state:
		SEAT, HANG:
			var k := maxi(_place, 0)
			var xf: Transform3D = game.seat_xf(k) if state == SEAT else game.hang_xf(k)
			var sb := xf.basis.orthonormalized()
			want = sb * Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
			pos = xf.origin
			follow = 28.0
			_fig.global_transform = Transform3D(sb, xf.origin - sb.y * 1.32)
			_fig.pose = Figure.Pose.SIT if state == SEAT else Figure.Pose.HANDS_UP
		CART:
			var cart = game.cart_for(id)
			if not cart:
				return
			var body := Basis(Vector3.UP,cart.heading)
			want = body * Basis(Vector3.UP,yaw) * Basis(Vector3.RIGHT,pitch)
			pos = cart.seat_pos(id)+Vector3.UP*1.04
			_fig.global_transform=Transform3D(body,cart.seat_pos(id)-Vector3.UP*.57)
			_fig.pose=Figure.Pose.SIT
			follow=24.0
		RAG:
			var h := doll.head.get_global_transform_interpolated()
			want = h.basis.orthonormalized()
			pos = h.origin + Vector3(0, 0.08, 0)
			follow = 14.0
		_:
			want = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
			var amp := clampf(pace_now / 5.0, 0.0, 1.0)*float(game.hud.motion_strength)
			pos = global_position + Vector3(0, EYE, 0)
			pos += want * Vector3(sin(_phase * 0.5) * 0.035, absf(cos(_phase * 0.5)) * 0.055 - 0.03, 0) * amp
			want = want * Basis(Vector3.FORWARD, sin(_phase * 0.5) * 0.017 * amp)
			_fig.global_transform = Transform3D(Basis(Vector3.UP, yaw), global_position)
			_fig.pose = Figure.Pose.WORK if working else (Figure.Pose.CARRY if game.held(id) != 0 else Figure.Pose.WALK)
			_fig.speed = pace_now
	_fig.pitch = pitch
	if state==WALK:
		_cam_basis=want.orthonormalized()
	else:
		_cam_basis=Basis(Quaternion(_cam_basis.orthonormalized()).slerp(Quaternion(want.orthonormalized()),1.-exp(-follow*delta)))
	# Rendered recoil is cosmetic. Targeting follows the smoothed view,
	# not a random point on the edge of a nearby switch.
	pos.y=maxf(pos.y,game.world.ground_height(pos.x,pos.z)+.12)
	_aim_origin=pos
	var sh: float = game.shake*game.hud.motion_strength
	var b := _cam_basis
	if sh > 0.001:
		b = b * Basis(Vector3.FORWARD, randf_range(-0.07, 0.07) * sh) * Basis(Vector3.RIGHT, randf_range(-0.05, 0.05) * sh)
		pos += Vector3(randf_range(-0.06, 0.06), randf_range(-0.06, 0.06), randf_range(-0.06, 0.06)) * sh
	pos.y = maxf(pos.y, game.world.ground_height(pos.x,pos.z)+.12)
	cam.global_transform = Transform3D(b, pos)
	_lamp.visible = lamp_on
	_wrench.visible = (state == WALK and game.held(id) == 0) or state == HANG
	var w := sin(Time.get_ticks_msec() * 0.013) * 0.5 if working else 0.0
	_wrench.rotation = Vector3(0.35, PI / 2 + 0.35, 0.2 + w * 0.6)
	_wrench.position = Vector3(.27 - absf(w)*.1,-.23+sin(_phase*.5)*.008,-.63)
	if _repair_key>=0 and working:
		var torque:float=game.repair.turn_value(_repair_key)
		var a:float=torque*TAU*4.5
		var shake_amp:float=maxf(0.,torque-.73)*.055
		_wrench.rotation.z=a+sin(Time.get_ticks_msec()*.039)*shake_amp*5.
		_wrench.position+=Vector3(cos(a)*.075,sin(a)*.075+sin(Time.get_ticks_msec()*.037)*shake_amp,0.)
		if state==HANG:_wrench.position+=Vector3(sin(Time.get_ticks_msec()*.018)*.045,cos(Time.get_ticks_msec()*.021)*.035,0.)
	# Die getragenen Gegenstände sind echte Weltobjekte; die Hände dazu sind nur
	# im lokalen Kameralayer sichtbar und erscheinen nie doppelt im Spiegel.
	var carrying: bool = state == WALK and game.held(id) != 0
	_preview_carried(game.held(id) if carrying else 0)
	_grip_l.visible = carrying
	_grip_r.visible = carrying
	if carrying:
		var down := -.30 if game.is_ko(game.held(id)) else -.19
		_grip_r.position = Vector3(.32,down,-.58)
		_grip_l.position = Vector3(-.32,down,-.58)
		_grip_r.rotation = Vector3(.43,PI/2,.27)
		_grip_l.rotation = Vector3(.43,-PI/2,-.27)
		var prop=game.prop(game.held(id))
		if prop and prop.kind in ["kippe","cigpack"]:
			_grip_l.visible=false
			_grip_r.visible=false # the dedicated hand is part of the one preview
			var drawing:bool=prop.kind=="kippe" and game.smoke.puff.has(id)
			var at:=Vector3(.065,-.085,-.23) if drawing else Vector3(.21,-.175,-.49)
			if _carried_preview:
				var blend:=1.-exp(-delta*13.)
				_carried_preview.position=_carried_preview.position.lerp(at,blend)
				_carried_preview.rotation=_carried_preview.rotation.lerp(Vector3(-.06,-.12,0.) if drawing else Vector3(.10,-.12,-.08),blend)

	if state==WALK and working and target.get("kind","")=="cart_push":
		# Beide freien Hände drücken gegen den Wagen, kein Schraubenschlüssel.
		_wrench.visible=false
		_grip_l.visible=true
		_grip_r.visible=true
		var pump:=sin(progress*TAU*3.)*.085
		_grip_l.position=Vector3(-.25,-.13,-.62+pump)
		_grip_r.position=Vector3(.25,-.13,-.62+pump)
		_grip_l.rotation=Vector3(-.65,-PI/2,-.18)
		_grip_r.rotation=Vector3(-.65,PI/2,.18)

	if state==HANG:
		# One hand keeps the grip during work, both hands hold otherwise.
		_grip_l.visible=true
		_grip_r.visible=not working
		_wrench.visible=working
		var bob:float=sin(Time.get_ticks_msec()*.018)*.035*game.car.omega
		_grip_l.position=Vector3(-.26,.12+bob,-.55)
		_grip_r.position=Vector3(.26,.12-bob,-.55)
		_grip_l.rotation=Vector3(-.65,-PI/2,-.18)
		_grip_r.rotation=Vector3(-.65,PI/2,.18)


func net_state(pos: Vector3, qt: Quaternion, p: float, speed: float, flags: int) -> void:
	_net_pos = pos
	_net_quat = qt
	pitch = p
	pace_now = speed
	lamp_on = flags & 1
	working = flags & 4
	var down := flags & 2 != 0
	if down and state != RAG:
		state = RAG
		doll = Ragdoll.new()
		add_child(doll)
		doll.setup(_fig, global_transform, Vector3.ZERO, 1.0)
	elif not down and state == RAG:
		_drop_doll()
		state = WALK
		global_transform = Transform3D(Basis(qt), pos)


# Stop the voice generator explicitly before removing a disconnected player.
# The mixer can otherwise still hold a playback when the Node3D is freed.
func stop_voice()->void:
	if is_instance_valid(_speaker):
		_speaker.stop()
		_speaker.stream=null

func _exit_tree() -> void:
	stop_voice()
	for mi in _masked_meshes:
		if is_instance_valid(mi):
			mi.layers = _masked_meshes[mi]
	_masked_meshes.clear()


# Eine lokale Ego-Darstellung desselben Prop-Modells. Das Physikobjekt selbst
# verschwindet nur aus dieser Hauptkamera, nicht aus Welt oder Spiegel.
func _preview_carried(code: int) -> void:
	if code != _carried_code:
		for mi in _masked_meshes:
			if is_instance_valid(mi):
				mi.layers = _masked_meshes[mi]
		_masked_meshes.clear()
		if is_instance_valid(_carried_preview):
			_carried_preview.hide()
			_carried_preview.queue_free()
		_carried_preview = null
		_carried_water = null
		_carried_tip = null
		_carried_code = code
		if code <= -101:
			var p = game.prop(code)
			if p:
				# Eigene Kollision, Lage und Übertragung bleiben völlig unverändert.
				_carried_preview = Node3D.new()
				cam.add_child(_carried_preview)
				var visual_source:Node=p.smoke_model if p.smoke_model else p
				for child in p.get_children():
					if p.smoke_model and child!=p.smoke_model:continue
					if child is Node3D and not child is CollisionShape3D:
						var copy := child.duplicate() as Node3D
						_carried_preview.add_child(copy)
						if child == p.water:
							_carried_water = copy as MeshInstance3D
						if child==p.smoke_model:
							copy.transform=Transform3D.IDENTITY
							_carried_tip=copy.get_node_or_null("Glut") as MeshInstance3D
				if p.smoke_model:
					var hand:Node3D=game.world.style_model(CIG_HAND if p.kind=="kippe" else PACK_HAND)
					hand.name="Raucherhand"
					_carried_preview.add_child(hand)
				for mi: GeometryInstance3D in visual_source.find_children("*","GeometryInstance3D",true,false):
					_masked_meshes[mi] = mi.layers
					mi.layers = LAYER_MIRROR
				for mi: GeometryInstance3D in _carried_preview.find_children("*","GeometryInstance3D",true,false):
					mi.layers = LAYER_HAND
					mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				if p.kind == "bucket":
					_carried_preview.position = Vector3(0,-.39,-.75)
				elif p.kind == "barrow":
					_carried_preview.position = Vector3(0,-.65,-1.03)
					_carried_preview.scale = Vector3.ONE*.78
				elif p.kind in ["kippe","cigpack"]:
					_carried_preview.position=Vector3(.21,-.175,-.49)
					_carried_preview.scale=Vector3.ONE
				else:
					_carried_preview.position = Vector3(0,-.38,-.88)
					_carried_preview.scale = Vector3.ONE*.80
	if _carried_water:
		_carried_water.visible = game.bucket_full
	if _carried_tip:
		_carried_tip.visible=game.smoke.lit.has(code)


func _remote(delta: float) -> void:
	_talk_t -= delta
	talking = _talk_t > 0.0
	_name_tag.modulate = Color(1.0, 0.85, 0.2) if talking else Color(0.9, 0.95, 0.9)
	_lamp.visible = lamp_on and state != RAG
	_lamp.rotation.x = pitch
	if state == RAG:
		global_transform = Transform3D(Basis.IDENTITY, doll.torso.global_position - Vector3(0, 0.9, 0))
		return
	var seat: int = game.seat_of(id)
	var hang: int = game.hang_of(id)
	_fig.position = Vector3.ZERO
	var cart = game.cart_for(id)
	if cart:
		global_transform = Transform3D(Basis(Vector3.UP,cart.heading),cart.seat_pos(id)-Vector3.UP*.57)
		_fig.pose=Figure.Pose.SIT
		_fig.speed=0
		return
	if seat >= 0 or hang >= 0:
		var xf: Transform3D = game.seat_xf(seat) if seat >= 0 else game.hang_xf(hang)
		var b := xf.basis.orthonormalized()
		global_transform = Transform3D(b, xf.origin - b.y * 1.32)
		_fig.pose = Figure.Pose.SIT if seat >= 0 else (Figure.Pose.WORK if working else Figure.Pose.HANDS_UP)
		_fig.scream = game.car.omega > 1.2
	else:
		var k := minf(1.0, delta * 13.0)
		var q := Quaternion(global_basis.orthonormalized()).slerp(_net_quat, k)
		global_transform = Transform3D(Basis(q), _net_pos if global_position.distance_to(_net_pos) > 6.0 else global_position.lerp(_net_pos, k))
		_fig.pose = Figure.Pose.WORK if working else (Figure.Pose.CARRY if game.held(id) != 0 else Figure.Pose.WALK)
	_fig.speed = pace_now
	_fig.pitch = pitch


func _winch() -> void:
	if not Input.is_action_just_pressed("winch") or not controls:
		return
	var source=game.cart_for(id)
	var best:=3.8
	for cart in game.carts:
		if cart.owner_id==id:
			game.ask("req_winch",[cart.idx,0])
			return
		var d:=global_position.distance_to(cart.global_position)
		if state==WALK and d<best and not cart.driver:
			source=cart
			best=d
	if not source or (state==CART and source.driver!=id):
		game.hud.toast("Für die Winde neben einen freien Cart stellen oder einsteigen.")
		return
	var hook:=0
	var score:=.90
	for i in range(-game.carts.size(),game.world.ufer.anchors.size()+1):
		if i==0 or i==-source.idx-1:
			continue
		var point: Vector3=source.anchor(i)
		if point.distance_squared_to(source.global_position)>19*19:
			continue
		var aim: float=-cam.global_basis.z.dot((point-cam.global_position).normalized())
		if aim>score and source.can_attach(i,point):
			score=aim
			hook=i
	if hook==0:
		game.hud.toast("Baum, Fels oder anderen Cart anvisieren. Maximal 19 m.")
		return
	game.ask("req_winch",[source.idx,hook])
