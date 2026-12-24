extends CharacterBody3D
## Host fährt und entscheidet über Ladung/Pannen. Clients übernehmen die Lage.
const MODEL := preload("res://assets/models/kirmes/dienstcart.glb")
var game: Node
var idx := 0
var driver := 0
var passenger := 0
var cargo := 0
var heading := 0.0
var speed := 0.0
var stuck := false
var tipped := false
var steer := 0.0
var throttle := 0.0
var brake := false
var command_t := 0.0
var wobble := 0.0
var bog := 0.0
var recovery_grace := 0.0
var push_progress := 0.0
var _spray_color: StandardMaterial3D
var _wheelspin := 0.0
var _net_spin := 0.0
var _treads: Array[MultiMeshInstance3D]=[]
var roll := 0.0
var _box: CollisionShape3D
var _model: Node3D
var _net_pos := Vector3.ZERO
var _net_yaw := 0.0
var _net_roll := 0.0
var _spawn := Vector3.ZERO
var _lamp: OmniLight3D
var owner_id:=0
var hook_id:=0
var reel_left:=0.0
var no_progress:=0.0
var last_gap:=0.0
var tow_velocity:=Vector3.ZERO
var cable:=MeshInstance3D.new()
var _wheel_spray:CPUParticles3D


func setup(g: Node, i: int, p: Vector3) -> void:
	game = g
	idx = i
	_spawn = p
	collision_layer = 1
	collision_mask = 1
	floor_snap_length = .65
	floor_max_angle = deg_to_rad(48)
	var c := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.48,.90,2.77)
	_box=c
	c.shape = shape
	c.position.y = .45
	add_child(c)
	_model = game.world.style_model(MODEL)
	add_child(_model)
	# Das Originalrad hat einen runden Reifen im gemeinsamen GLB-Mesh; die
	# profilierten, instanzierten Laufflächen zeigen die tatsächliche Drehung.
	var tread_mesh:=BoxMesh.new()
	tread_mesh.size=Vector3(.228,.027,.059)
	var rubber:=StandardMaterial3D.new()
	rubber.albedo_color=Color("292b28")
	rubber.roughness=.95
	tread_mesh.material=rubber
	for side in [-1,1]:
		for axle in [-1,1]:
			var wheel:=MultiMeshInstance3D.new()
			wheel.name="Reifenprofil"
			var tread:=MultiMesh.new()
			tread.transform_format=MultiMesh.TRANSFORM_3D
			tread.mesh=tread_mesh
			tread.instance_count=20
			for segment in tread.instance_count:
				var a:=TAU*segment/tread.instance_count
				var ring:=Basis(Vector3.RIGHT,a)
				tread.set_instance_transform(segment,Transform3D(ring.rotated(Vector3.UP,.13 if segment%2==0 else -.13),ring*Vector3(0,.334,0)))
			wheel.multimesh=tread
			wheel.position=Vector3(side*.78,.35,axle*1.02)
			_model.add_child(wheel)
			_treads.append(wheel)
	var label: Label3D = game.world.label("DIENSTWAGEN %d" % (i+1),.09,Color("f7daa9"),_model)
	label.position = Vector3(0,.84,1.56)
	_lamp = OmniLight3D.new()
	_lamp.light_color = Color("ffe4ad")
	_lamp.omni_range = 5.0
	_lamp.light_energy = .75
	_lamp.position = Vector3(0,.65,-1.45)
	add_child(_lamp)
	var line:=BoxMesh.new()
	line.size=Vector3(.048,.048,1)
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color("f7ad36")
	mat.emission_enabled=true
	mat.emission=Color("ef6509")
	mat.emission_energy_multiplier=.45
	cable.mesh=line
	cable.material_override=mat
	cable.visible=false
	cable.top_level=true
	add_child(cable)
	for side in [-1,1]:
		var drum:=CylinderMesh.new()
		drum.top_radius=.12
		drum.bottom_radius=.12
		drum.height=.49
		drum.radial_segments=12
		var part:=MeshInstance3D.new()
		part.mesh=drum
		part.material_override=mat
		part.rotation.z=PI*.5
		part.position=Vector3(0,.46,side*1.54)
		_model.add_child(part)
	_wheel_spray=CPUParticles3D.new()
	_wheel_spray.amount=24
	_wheel_spray.lifetime=.55
	_wheel_spray.local_coords=false
	_wheel_spray.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	_wheel_spray.emission_box_extents=Vector3(.66,.04,.12)
	_wheel_spray.direction=Vector3(0,.4,1)
	_wheel_spray.spread=32.
	_wheel_spray.initial_velocity_min=.6
	_wheel_spray.initial_velocity_max=2.2
	_wheel_spray.gravity=Vector3(0,-3.3,0)
	_wheel_spray.scale_amount_min=.5
	_wheel_spray.scale_amount_max=1.6
	var m:=SphereMesh.new()
	m.radius=.048
	m.height=.096
	m.radial_segments=5
	m.rings=2
	var soil:=StandardMaterial3D.new()
	soil.albedo_color=Color("645344")
	soil.roughness=.92
	m.material=soil
	_spray_color=soil
	_wheel_spray.mesh=m
	_wheel_spray.position=Vector3(0,.12,1.05)
	_wheel_spray.emitting=false
	add_child(_wheel_spray)
	reset()


func reset() -> void:
	owner_id=0
	hook_id=0
	tow_velocity=Vector3.ZERO
	cable.visible=false
	driver = 0
	passenger = 0
	cargo = 0
	stuck = false
	tipped = false
	heading = 0. if idx==0 else PI  # Main cart faces the outbound road.
	speed = 0.0
	wobble = 0.0
	bog = 0.0
	recovery_grace=0.0
	push_progress=0.0
	_wheelspin=0.0
	_net_spin=0.0
	for wheel in _treads: wheel.rotation.x=0.0
	roll = 0.0
	steer = 0
	throttle = 0
	command_t = 0
	velocity = Vector3.ZERO
	position = game.world.safe_ground(_spawn,.04)
	rotation.y = heading
	_net_pos = position
	_net_yaw = heading
	_net_roll = 0
	_align_axles(0)


func seat_pos(id: int) -> Vector3:
	return _model.to_global(Vector3(-.43 if id==driver else .43,.64,-.16))


func load_pos() -> Vector3:
	return _model.to_global(Vector3(0,.87,1.04))


func exit_pos(id: int) -> Vector3:
	var side := -1.0 if id == driver else 1.0
	var basis:=Basis(Vector3.UP,heading)
	var first:Vector3=game.world.safe_ground(global_position+basis*Vector3(side*1.35,0,.2),.08)
	# Parking against a fence, a crate, or a panel must not place the player
	# inside the obstacle. Check the real player capsule at either side.
	var shape:=CapsuleShape3D.new()
	shape.radius=.32
	shape.height=1.75
	var q:=PhysicsShapeQueryParameters3D.new()
	q.shape=shape
	q.collision_mask=1
	var space:=get_world_3d().direct_space_state
	var offsets:Array[Vector3]=[Vector3(side*1.35,0,.2),Vector3(-side*1.35,0,.2),Vector3(side*1.85,0,.7),Vector3(-side*1.85,0,.7),Vector3(side*1.5,0,-1.4),Vector3(-side*1.5,0,-1.4),Vector3(0,0,2.1),Vector3(0,0,-2.1)]
	for r in [2.4,3.2,3.8]:
		for i in 12:
			var a:=float(i)*TAU/12.
			offsets.append(Vector3(cos(a)*r,0,sin(a)*r))
	for offset in offsets:
		var candidate:Vector3=game.world.safe_ground(global_position+basis*offset,.08)
		if absf(candidate.y-global_position.y)>1.65:continue
		q.transform=Transform3D(Basis.IDENTITY,candidate+Vector3.UP*.9)
		if space.intersect_shape(q,1).is_empty():return candidate
	return first


func status() -> String:
	if tipped: return "UMGEKIPPT"
	if stuck: return "FESTGEFAHREN"
	var surface: String=game.world.terrain_surface(global_position)
	if surface=="mud": return "%d km/h · MATSCH: W in kurzen Stößen!" % roundi(absf(speed)*3.6)
	if surface=="ford": return "%d km/h · FURT: ruhig fahren" % roundi(absf(speed)*3.6)
	if surface=="hill_shortcut": return "%d km/h · HANG: langsam um die Kurve" % roundi(absf(speed)*3.6)
	return "%d km/h" % roundi(absf(speed)*3.6)


func drive(input: Vector2, stop: bool) -> void:
	steer = clampf(input.x,-1,1)
	throttle = clampf(-input.y,-1,1)
	brake = stop
	command_t = .38


# Das Fahrwerk folgt der Steigung zwischen den Achsen und der Querneigung der Spur.
# Lenkwackeln wirkt nur auf den Aufbau. Auch Clients werten exakt dieselben Höhen aus.
func _align_axles(lean: float) -> void:
	var f := -global_basis.z*1.04
	var r := global_basis.x*.77
	var p := global_position
	var slope: float = (game.world.ground_height(p.x+f.x,p.z+f.z)-game.world.ground_height(p.x-f.x,p.z-f.z))/2.08
	var tilt: float = (game.world.ground_height(p.x+r.x,p.z+r.z)-game.world.ground_height(p.x-r.x,p.z-r.z))/1.54
	var pitch_limit:=.78 if game.world.terrain_surface(p)=="hill_shortcut" else .63
	var chassis := Basis(Vector3.RIGHT,clampf(atan(slope),-pitch_limit,pitch_limit))*Basis(Vector3.BACK,clampf(atan(tilt),-.52,.52))
	_box.transform=Transform3D(chassis,chassis.y*.45)
	_model.basis=chassis*Basis(Vector3.BACK,lean)
	# Reifen sinken sichtbar ein; die tragende Kollision bleibt auf dem Boden.
	var surface: String=game.world.terrain_surface(p)
	var sink:=.13 if stuck else (.05 if surface=="mud" else 0.)
	_model.position.y=-sink


func tick(delta: float) -> void:
	if not game.is_server():
		return
	command_t = maxf(command_t-delta,0)
	if driver==0 or command_t<=0:
		steer = 0
		throttle = 0
		brake = false
	var surface: String = game.world.terrain_surface(global_position)
	floor_max_angle=deg_to_rad(52 if surface=="hill_shortcut" else 48)
	var forward := -Basis(Vector3.UP,heading).z
	var h: float = game.world.ground_height(global_position.x,global_position.z)
	var next := global_position+forward*1.8
	var grade: float = (game.world.ground_height(next.x,next.z)-h)/1.8
	var top := 8.8 if cargo==0 else 7.7
	recovery_grace=maxf(0.,recovery_grace-delta)
	if surface=="mud": top *= lerpf(.76,.42,smoothstep(.35,2.1,bog))
	elif surface=="ford": top *= .72
	elif surface=="hill_shortcut": top *= .86
	elif surface=="water": top *= .73
	elif surface=="roots": top *= .85
	top *= clampf(1.0-grade*.43,.55,1.25)
	# Tastatur-Vollgas verliert erst nach sichtbarem Schlupf Traktion.
	# Gasstöße, kurzes Loslassen und Rückwärtsgang bauen ihn ab.
	var target := throttle*top if throttle>=0 else throttle*3.1
	if brake or stuck or tipped:
		target=0
	speed = move_toward(speed,target,(11.5 if brake else (4.5 if absf(throttle)>.05 else 2.8))*delta)
	if tipped or stuck:
		speed = 0
	if absf(speed)>.12:
		var turn := steer * (1.4 if brake else .92) * clampf(absf(speed)/2.0,.22,1.0) * signf(speed)
		heading = wrapf(heading-turn*delta,-PI,PI)
	rotation.y = heading
	forward = -Basis(Vector3.UP,heading).z
	var old_speed := speed
	velocity.x = forward.x*speed+tow_velocity.x
	velocity.z = forward.z*speed+tow_velocity.z
	velocity.y = maxf(velocity.y-15.5*delta,-15)
	move_and_slide()
	if not game.world.within_park(global_position):
		position = game.world.safe_ground(global_position,.1)
		speed=0
		velocity=Vector3.ZERO
	var impact := false
	for i in get_slide_collision_count():
		var n := get_slide_collision(i).get_normal()
		if absf(n.y)<.45:
			impact = true
	if impact and absf(old_speed)>2.0:
		speed *= .23
		game.effect("thud",global_position+Vector3.UP)
		if absf(old_speed)>5.5 and cargo!=0:
			game.cart_spill(self,forward*old_speed+Vector3.UP*2.7)
		if absf(old_speed)>7.8:
			game.cart_tip(self,forward*old_speed*.8+Vector3.UP*2.0)
	# Fahrweise und Untergrund erzeugen die Pannen, nicht ein reiner Zufallsgenerator.
	if surface=="mud" and throttle>.82 and not brake and recovery_grace<=0 and not stuck:
		bog += delta*(.85 if absf(speed)>1.2 else 1.15)
	else:
		bog = maxf(0,bog-delta*(3.4 if throttle<.05 else 1.8))
	if bog>2.05 and not stuck:
		bog=0
		stuck=true
		speed=0
		game.shout("Dienstcart steckt fest. Schieben!")
		game.push()
	var risk := maxf(0,absf(steer)*absf(speed)-5.0)*.75
	if surface=="roots": risk+=maxf(0,absf(speed)-4.5)*.8
	if surface=="bridge": risk+=maxf(0,absf(speed)-3.4)*.95
	if surface=="ford": risk+=maxf(0,absf(speed)-4.5)*.8
	if surface=="hill_shortcut": risk+=maxf(0,absf(speed)-4.4)*maxf(.22,absf(grade)*2.1)
	wobble = clampf(wobble+(risk-.58)*delta,0.0,2.4)
	if wobble>.95 and cargo!=0:
		game.cart_spill(self,forward*speed*.66+Vector3.UP*2.8)
		wobble*=.35
	if wobble>1.8 and not tipped:
		game.cart_tip(self,forward*speed*.72+Vector3.UP*2.0)
		wobble=0
	var rocking:=0.
	if surface=="roots" or surface=="bridge": rocking=.05*sin(global_position.x*2.6+global_position.z*3.5)*minf(1.6,absf(speed)*.25)
	if surface=="mud": rocking+=.045*sin(global_position.z*7.0)*smoothstep(.15,1.9,bog)
	var push_rock:=sin(push_progress*TAU*3.)*.085 if push_progress>0. else 0.
	roll = lerpf(roll,signf(steer)*minf(.30,absf(steer)*absf(speed)*.043)+rocking+push_rock if not tipped else 1.18-push_progress*.32+push_rock, minf(delta*6.0,1.0))
	_align_axles(roll)
	_lamp.visible = driver !=0


# Autoritative Schlupfstärke wird mit der bestehenden Cart-Bewegung gesendet.
# Keine Änderung der Kollision oder der Zuverlässigkeitsnachrichten.
func spin_level() -> float:
	if driver==0 or brake or throttle<=.05 or tipped: return 0.
	if stuck: return 1.
	if game.world.terrain_surface(global_position)=="mud": return smoothstep(.1,2.0,bog)
	return 0.


func pack() -> Array:
	return [driver,passenger,cargo,stuck,tipped,global_position,heading,owner_id,hook_id]


func unpack(a: Array) -> void:
	# Reliable occupancy/cargo. Motion is interpolated separately.
	var changed := driver!=int(a[0]) or passenger!=int(a[1]) or tipped!=bool(a[4])
	driver = int(a[0])
	passenger = int(a[1])
	cargo = int(a[2])
	stuck = bool(a[3])
	tipped = bool(a[4])
	owner_id=int(a[7])
	hook_id=int(a[8])
	if changed or global_position.distance_to(a[5])>12:
		_net_pos = a[5]
		_net_yaw = float(a[6])
		global_position = _net_pos
		heading = _net_yaw
		rotation.y = heading


func motion(data: Array) -> void:
	_net_pos = data[0]
	_net_yaw = float(data[1])
	_net_roll = float(data[2])
	speed = float(data[3])
	_net_spin=clampf(float(data[4]),0.,1.) if data.size()>4 else 0.
	push_progress=clampf(float(data[5]),0.,1.) if data.size()>5 else 0.


func _process(delta: float) -> void:
	if _wheel_spray:
		var ground: String=game.world.terrain_surface(global_position)
		var wet:=ground in ["mud","ford","water"]
		# Replicated stuck/driver/speed determine the remote visual too.
		var spin:=spin_level() if game.is_server() else _net_spin
		_wheelspin=move_toward(_wheelspin,spin,delta*5.)
		for wheel in _treads:
			wheel.rotation.x=wrapf(wheel.rotation.x+(-speed/.34-22.*_wheelspin)*delta,-PI,PI)
		_wheel_spray.emitting=driver!=0 and (absf(speed)>3. or spin>.08 or (wet and absf(speed)>.8)) and game.world.graphics_quality>0
		_spray_color.albedo_color=Color("514439") if ground=="mud" else (Color("738e89") if wet else Color("645344"))
		_wheel_spray.initial_velocity_max=lerpf(2.2,4.1,_wheelspin)
		_wheel_spray.initial_velocity_min=lerpf(.6,1.5,_wheelspin)
		var amount:int=[4,12,20,24][game.world.graphics_quality]
		if _wheel_spray.amount!=amount:_wheel_spray.amount=amount
	cable.visible=hook_id!=0
	if hook_id:
		var b:=anchor(hook_id)
		var a:=global_position+Vector3.UP*.61
		var direction:=(b-a).normalized()
		a+=direction*minf(1.48,.78+.7*absf(global_basis.z.dot(direction)))
		if a.distance_to(b)>.1:
			cable.global_transform=Transform3D(Basis.looking_at(b-a,Vector3.UP).scaled_local(Vector3(1,1,a.distance_to(b))),(a+b)*.5)
	if game==null or game.is_server():
		return
	var f := minf(1,delta*16)
	global_position = _net_pos if global_position.distance_to(_net_pos)>9 else global_position.lerp(_net_pos,f)
	heading = lerp_angle(heading,_net_yaw,f)
	rotation.y = heading
	roll=lerpf(roll,_net_roll,f)
	_align_axles(roll)
	_lamp.visible = driver!=0

func anchor(hook: int) -> Vector3:
	if hook>0:
		return game.world.ufer.anchors[hook-1]
	return game.carts[-hook-1].global_position+Vector3.UP*.61


func can_attach(hook: int,p: Vector3) -> bool:
	var a:=global_position+Vector3.UP*.61
	if a.distance_to(p)>19 or a.distance_to(p)<(3.55 if hook<0 else 2.45):
		return false
	var ray:=PhysicsRayQueryParameters3D.create(a,p,1,[get_rid()])
	var hit:=get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty():
		return true
	if hook<0:
		return hit.collider==game.carts[-hook-1]
	return hit.position.distance_to(p)<2.3 and hit.collider in game.world.ufer.solids.values()


func detach() -> void:
	owner_id=0
	hook_id=0
	game.effect("clack",global_position)
	game.push()


func reel(dt: float) -> void:
	reel_left-=dt
	var target:=anchor(hook_id)
	var dist:=global_position.distance_to(target)
	if dist<last_gap-.12:
		no_progress=0
		last_gap=dist
	else:
		no_progress+=dt
	if not game.players.has(owner_id) or reel_left<=0 or dist>21 or no_progress>1.3 or dist<(3.55 if hook_id<0 else 2.5):
		detach()
		return
	var pulled=self if hook_id>0 else game.carts[-hook_id-1]
	var toward:=target-global_position if hook_id>0 else global_position-target
	toward.y=0
	if pulled.stuck or pulled.tipped:
		pulled.stuck=false
		pulled.tipped=false
		pulled.bog=0.0
		pulled.recovery_grace=2.2
		pulled.wobble=0.0
		game.push()
	pulled.tow_velocity=toward.normalized()*2.75
