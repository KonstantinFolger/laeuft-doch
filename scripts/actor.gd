extends CharacterBody3D
## Besucher. Der Server entscheidet, alle anderen bekommen Lage und Zustand.

const Figure := preload("res://scripts/figure.gd")
const Ragdoll := preload("res://scripts/ragdoll.gd")

enum { HIDDEN, QUEUE, BOARD, RIDE, LEAVE, RAG, ANGRY, SIDE, THIEF, LOST }

const PERSONA := {
	"oma":{"name":"Oma","patience":.68,"nausea":1.35,"walk":.75,"carry":.93,"shove":.95,"line":"FRÜHER WAR DAS HIER BILLIGER!"},
	"kraft":{"name":"Kraftsportler","patience":.86,"nausea":.90,"walk":1.02,"carry":.78,"shove":1.4,"line":"ICH HAB HEUTE BEINTAG."},
	"tourist":{"name":"Tourist","patience":1.22,"nausea":1.02,"walk":.93,"carry":1.,"shove":.85,"line":"WO IST DAS RIESENRAD?"},
	"anzug":{"name":"Anzugtyp","patience":.79,"nausea":.86,"walk":1.06,"carry":1.,"shove":.9,"line":"DAS GEHT AUCH OHNE RECHNUNG."},
	"metaller":{"name":"Metaller","patience":1.30,"nausea":.57,"walk":1.,"carry":.92,"shove":1.2,"line":"LAUTER! SCHNELLER!"},
	"junggeselle":{"name":"JGA","patience":.76,"nausea":2.05,"walk":.87,"carry":.96,"shove":.92,"line":"MIR IST GAR NICHT SCHLECHT."},
	"riesin":{"name":"Riesin","patience":.98,"nausea":1.05,"walk":1.06,"carry":.83,"shove":1.28,"line":"DER SITZ IST ZU KLEIN."},
	"maskottchen":{"name":"Maskottchen","patience":1.45,"nausea":1.23,"walk":.81,"carry":.9,"shove":1.1,"line":"ICH BIN HIER NUR PRIVAT."},
}

var game: Node
var idx := 0
var state := HIDDEN
var link := 0  # Sitz
var ko := false
var fig: Figure
var doll: Ragdoll
# nur Server
var hard := false     # wird beim Aufprall bewusstlos
var grumpy := false   # steht wuetend auf
var paid := false
var wait := 0.0
var ridden := 0.0
var pot := 0.0
var nausea := 0.0
var t := 0.0
var _net_pos := Vector3.ZERO
var _net_quat := Quaternion.IDENTITY
var _detour := Vector3.ZERO
var _detour_t := 0.0
var _stuck := 0.0
var _last := Vector3.ZERO
var _speed := 0.0
var _cheer := 0.0
var sick_t := 0.0
var stolen_cash:=0
var stole_this_day:=false
var behavior_clock:=0.0
var misbehaved:=false
var lost_target:=Vector3.ZERO
var speech_t:=0.0
var speech:Label3D
var side_leaving:=false
var side_exit:=Vector3.ZERO


func setup(g: Node, i: int) -> void:
	game = g
	idx = i
	collision_layer = 0
	collision_mask = 1
	var c := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.28
	cap.height = 1.7
	c.shape = cap
	c.position.y = 0.86
	add_child(c)
	fig = Figure.new()
	add_child(fig)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77 + i * 31  # gleiche Klamotten bei allen Mitspielern
	var pick := func(a: Array) -> Color: return a[rng.randi() % a.size()]
	var shirt := Color.from_hsv(rng.randf(), rng.randf_range(0.45, 0.85), rng.randf_range(0.35, 0.8))
	var hair: Color = pick.call([Color(0.06, 0.04, 0.03), Color(0.22, 0.12, 0.05), Color(0.55, 0.38, 0.14), Color(0.4, 0.4, 0.4), Color(0.45, 0.1, 0.04)])
	fig.setup(g.world, {"vest": shirt, "reflex": shirt * 0.8, "cloth": Color.from_hsv(rng.randf(), 0.35, rng.randf_range(0.10, 0.32)), "helmet": hair,
		"skin": pick.call([Color(0.75, 0.53, 0.42), Color(0.45, 0.28, 0.19), Color(0.62, 0.42, 0.30), Color(0.26, 0.16, 0.11)]), "yellow": Color(0.62, 0.42, 0.32)}, Figure.GUEST_TYPES[i % Figure.GUEST_TYPES.size()])
	fig.guest_variant(i)
	fig.scale = Vector3.ONE * rng.randf_range(0.86, 1.08)
	speech=game.world.label("",.14,Color("fff0c4"),self)
	speech.name="Sprechblase"
	speech.position=Vector3(0,fig.figure_height+.38,0)
	speech.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	speech.outline_size=8
	speech.outline_modulate=Color("292629")
	speech.visibility_range_end=12.0
	speech.visible=false
	visible = false


func persona()->Dictionary:
	return PERSONA.get(fig.kind,PERSONA["tourist"])


func say_line(line:String)->void:
	if not speech:return
	speech.text=line
	speech_t=3.0
	speech.visible=true


func code() -> int:
	return -(idx + 1)


func centre() -> Vector3:
	return doll.torso.global_position if doll else global_position + Vector3(0, 0.95, 0)


func _drop_doll() -> void:
	if doll:
		doll.end()
		doll = null


func home(pos: Vector3, yaw := 0.0, st := QUEUE) -> void:
	_drop_doll()
	global_transform = Transform3D(Basis(Vector3.UP, yaw), pos)
	velocity = Vector3.ZERO
	state = st
	t=0.
	_stuck=0.
	_detour_t = 0.0
	_last = pos


## frisch eingetroffen
func arrive(pos: Vector3) -> void:
	stolen_cash=0
	misbehaved=false
	behavior_clock=9.+float(idx%6)*1.6
	speech_t=0.
	side_leaving=false
	ko = false
	sick_t = 0.0
	hard = false
	grumpy = false
	paid = false
	wait = 0.0
	ridden = 0.0
	pot = 0.0
	nausea = 0.0
	home(pos)


# ------------------------------------------------------------------ nur Server
func limp(vel: Vector3, knock := false, from := Transform3D()) -> void:
	if from != Transform3D():
		global_transform = from
	_drop_doll()
	doll = Ragdoll.new()
	add_child(doll)
	doll.setup(fig, global_transform, vel)
	state = RAG
	t = 0.0
	hard = knock and not ko


func board(seat: int) -> void:
	_drop_doll()
	state = RIDE
	link = seat
	hard = false


func walk_to(goal: Vector3, spd: float, delta: float, near := 0.45) -> bool:
	var to := goal - global_position
	to.y = 0.0
	if to.length() < near:
		velocity = Vector3(0, velocity.y, 0)
		return true
	var dir := to.normalized()
	if _detour_t > 0.0:
		_detour_t -= delta
		dir = _detour
	velocity.x = dir.x * spd
	velocity.z = dir.z * spd
	velocity.y = velocity.y - 14.0 * delta if not is_on_floor() else -0.5
	move_and_slide()
	var moved := Vector2(global_position.x - _last.x, global_position.z - _last.z).length() / maxf(delta, 0.0001)
	_last = global_position
	_stuck = _stuck + delta if moved < spd * 0.35 else 0.0
	if _stuck > 0.3:
		_stuck = 0.0
		_detour = to.normalized().rotated(Vector3.UP, randf_range(1.0, 2.1) * (1.0 if randf() < 0.5 else -1.0))
		_detour_t = randf_range(0.6, 1.5)
	global_basis = Basis(Vector3.UP, lerp_angle(global_rotation.y, atan2(-dir.x, -dir.z), minf(1.0, delta * 9.0)))
	return false


func face(p: Vector3, delta: float) -> void:
	var d := p - global_position
	if Vector2(d.x, d.z).length() > 0.05:
		global_basis = Basis(Vector3.UP, lerp_angle(global_rotation.y, atan2(-d.x, -d.z), minf(1.0, delta * 6.0)))


func rag_tick(delta: float) -> void:
	t += delta
	var p := doll.torso.global_position
	if not game.world.within_park(p):
		var q: Vector3 = game.world.safe_ground(p,1.0)
		for b in doll.bodies.values():
			b.global_position += q - p
			b.linear_velocity = Vector3.ZERO
	var goal: Vector3 = game.hold_point(code())
	if goal != Vector3.INF:
		doll.pull(goal)
		t = 0.0
		hard = false
		if not ko and randf() < 0.35:
			doll.struggle()
		return
	var v := doll.torso.linear_velocity.length()
	if hard and t > 0.35 and (v < 3.0 or p.y < game.world.ground_height(p.x,p.z)+.55):
		hard = false
		ko = true
		game.on_knocked(self)
	elif not ko and t > 1.3 and (v < 0.8 or t > 6.0):
		stand_up(ANGRY if grumpy else QUEUE)


func stand_up(st: int) -> void:
	var p := doll.torso.global_position
	var y := doll.yaw()
	ko = false
	grumpy = false
	home(game.world.safe_ground(p), y, st)
	t = 0.0


func pack(out: PackedFloat32Array) -> void:
	var xf := doll.root_xf() if doll else global_transform
	var q := Quaternion(xf.basis.orthonormalized())
	out.append_array(PackedFloat32Array([idx, state + (100 if ko else 0) + (200 if paid else 0), link, xf.origin.x, xf.origin.y, xf.origin.z, q.x, q.y, q.z, q.w]))


# ------------------------------------------------------------------ nur Clients
func unpack(a: PackedFloat32Array, o: int) -> void:
	var s := int(a[o + 1])
	paid=s>=200
	s=s%200
	ko = s >= 100
	s = s % 100
	link = int(a[o + 2])
	_net_pos = Vector3(a[o + 3], a[o + 4], a[o + 5])
	_net_quat = Quaternion(a[o + 6], a[o + 7], a[o + 8], a[o + 9]).normalized()
	if s == state:
		return
	if state == HIDDEN and s != RAG:
		global_transform = Transform3D(Basis(_net_quat), _net_pos)
	if s == RAG:
		if state == HIDDEN:
			global_transform = Transform3D(Basis(_net_quat), _net_pos - Vector3(0, 1.0, 0))
		doll = Ragdoll.new()
		add_child(doll)
		doll.setup(fig, global_transform, Vector3.ZERO, 1.0)
	else:
		_drop_doll()
		if state == RAG:
			global_transform = Transform3D(Basis(_net_quat), _net_pos)
	state = s


func gone() -> void:
	stolen_cash=0
	speech_t=0.
	side_leaving=false
	_drop_doll()
	state = HIDDEN


func _physics_process(_delta: float) -> void:
	if doll and game and not game.is_server():
		doll.pull(_net_pos, 14.0, 30.0)


# ------------------------------------------------------------------ Darstellung (alle)
func _process(delta: float) -> void:
	if game == null:
		return
	visible = state != HIDDEN
	speech_t=maxf(0.,speech_t-delta)
	if speech:speech.visible=visible and state!=RAG and speech_t>0.
	sick_t = maxf(0.0,sick_t-delta)
	fig.face = Figure.Face.KO if ko else (Figure.Face.SICK if sick_t > 0 else (Figure.Face.ANGRY if state in [ANGRY,THIEF] else (Figure.Face.FEAR if state == RAG or (state == RIDE and game.car.omega > 1.2 and fig.kind!="metaller") else Figure.Face.NORMAL)))
	if not visible or state == RAG:
		return
	var before := global_position
	if state == RIDE:
		var xf: Transform3D = game.seat_xf(link)
		var b := xf.basis.orthonormalized()
		global_transform = Transform3D(b, xf.origin - b.y * 1.32)
		fig.scream = game.car.omega > 1.2 and not ko
		fig.pose = Figure.Pose.SLUMP if ko else Figure.Pose.SIT
		return
	if state==SIDE:
		var ride:=int(link/10.0)
		if not game.is_server() and link>=0 and ride<game.side.states.size():
			# Glue the *visual* rig to the same interpolated motion as the local
			# gondola/wagon. Host physics/positions still come from seat_xf.
			global_transform=game.side.seat_xf(ride,link%10,true)
		fig.pose=Figure.Pose.SIT
		fig.scream=game.side.states[ride]["level"]>=3 if link>=0 and ride<game.side.states.size() else false
		return
	if not game.is_server():
		var k:=minf(1.0,delta*11.0)
		var far:=global_position.distance_to(_net_pos)>6.0
		global_transform=Transform3D(Basis(Quaternion(global_basis.orthonormalized()).slerp(_net_quat,k)),_net_pos if far else global_position.lerp(_net_pos,k))
	# Auf dem Host wurde die Physik bereits vor _process ausgeführt. Nur Clients
	# interpolieren hier ihre Position. Die Laufpose darf hostseitig nicht stillstehen.
	var walked := Vector2(velocity.x, velocity.z).length() if game.is_server() else Vector2(global_position.x - before.x, global_position.z - before.z).length() / maxf(delta, 0.001)
	_speed = lerpf(_speed, walked, 0.15)
	fig.speed = _speed if _speed > 0.4 else 0.0
	_cheer += delta
	if state in [ANGRY,THIEF]:
		fig.pose = Figure.Pose.CHEER
	elif state == QUEUE and _speed < 0.4 and fmod(_cheer + idx * 1.7, 11.0) < 1.8:
		fig.pose = Figure.Pose.CHEER
	else:
		fig.pose = Figure.Pose.WALK
