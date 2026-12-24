extends RigidBody3D
## Eimer, Schubkarre oder abgerissener Sitz. Physik rechnet der Server.

const KISTE_STIL := preload("res://assets/models/kirmes/servicekiste.glb")
const BUCKET_STIL := preload("res://assets/models/kirmes/eimer.glb")
const BARROW_STIL := preload("res://assets/models/kirmes/schubkarre.glb")
const SEAT_STIL := preload("res://assets/models/kirmes/lose_sitz.glb")

const HOLD := {"bucket": Vector3(0.32, 0.75, -0.55), "barrow": Vector3(0, 0.0, -1.15), "seat": Vector3(0, 0.95, -0.75), "service": Vector3(0, .85, -.75), "side_part":Vector3(.2,.82,-.67),"cigpack":Vector3(.24,.88,-.43),"kippe":Vector3(.30,1.08,-.42),"wurst":Vector3(.28,.92,-.55),"kaugummi":Vector3(.28,.90,-.5),"dixituer":Vector3(0,.92,-.75),"schraube":Vector3(.25,.9,-.45)}

var game: Node
var idx := 0
var kind := ""
var active := false
var water: MeshInstance3D
var tip:MeshInstance3D
var smoke_model:Node3D
var smoke_wisp:CPUParticles3D
const SMOKE_ART:=preload("res://scripts/rauchbild.gd")
var _net_pos := Vector3.ZERO
var _net_quat := Quaternion.IDENTITY


func setup(g: Node, i: int, k: String) -> void:
	game = g
	idx = i
	kind = k
	collision_layer = 8
	collision_mask = 1
	mass = 12.0
	angular_damp = 0.8
	freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	var w: Node = g.world
	var size := Vector3(0.36, 0.36, 0.36)
	match k:
		"bucket":
			add_child(w.style_model(BUCKET_STIL))
			water = w.prim(_cyl(.155,.155,.01),"glass",self,Vector3(0,.162,0))
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color("367b97")
			mat.metallic = .22
			mat.roughness = .12
			water.material_override = mat
		"barrow":
			size = Vector3(.66,.6,1.2)
			add_child(w.style_model(BARROW_STIL))
		"service":
			size = Vector3(.70,.56,.47)
			add_child(w.style_model(KISTE_STIL))
		"side_part":
			size=Vector3(.43,.29,.42)
			mass=5.0
			if idx==16:
				for j in 4:
					var chain:=TorusMesh.new();chain.inner_radius=.061;chain.outer_radius=.109;chain.rings=18;chain.ring_segments=8
					var link:MeshInstance3D=w.prim(chain,"metal",self,Vector3(0,0,(j-1.5)*.11));link.rotation.z=PI*.5 if j%2==1 else 0.
					var steel:=StandardMaterial3D.new();steel.albedo_color=Color("777e7a");steel.metallic=.7;steel.roughness=.53;link.material_override=steel
			else:
				var hub:MeshInstance3D=w.prim(_cyl(.20,.20,.14),"metal",self,Vector3.ZERO)
				hub.rotation.x=PI*.5
				var mat:=StandardMaterial3D.new()
				mat.albedo_color=Color("a37b45")
				mat.metallic=.67
				mat.roughness=.54
				hub.material_override=mat
				for tooth in 6:
					var a:=TAU*tooth/6.0
					var cog:MeshInstance3D=w.prim(_box(Vector3(.11,.12,.15)),"metal",self,Vector3(cos(a)*.19,0,sin(a)*.19))
					cog.rotation.y=a
					cog.material_override=mat
		"cigpack":
			size=Vector3(.13,.185,.075)
			mass=.28
			continuous_cd=true
			smoke_model=Node3D.new()
			smoke_model.name="Rauchmodell"
			add_child(smoke_model)
			var paper:=StandardMaterial3D.new()
			paper.albedo_color=Color("dfd0a6")
			paper.roughness=.82
			var shell:MeshInstance3D=w.prim(w._beveled_box(size*.5),"wood",smoke_model,Vector3.ZERO)
			shell.material_override=paper
			var stripe:MeshInstance3D=w.prim(_box(Vector3(.0625,.0295,.003)),"metal",smoke_model,Vector3(0,.017,.0195))
			var red:=StandardMaterial3D.new()
			red.albedo_color=Color("9d4137")
			red.roughness=.75
			stripe.material_override=red
			var name_tag:Label3D=w.label("KIRMESLUFT",.009,Color("f7e0b0"),smoke_model)
			name_tag.position=Vector3(0,.0175,.0215)
			var small:Label3D=w.label("SCHMECKT NACH\nAUTOSCOOTER",.0048,Color("4b463d"),smoke_model)
			small.position=Vector3(0,-.023,.020)
		"kippe":
			size=Vector3(.036,.036,.154)
			mass=.12
			continuous_cd=true
			smoke_model=Node3D.new()
			smoke_model.name="Rauchmodell"
			add_child(smoke_model)
			var white:=StandardMaterial3D.new()
			white.albedo_color=Color("ece1c7")
			white.roughness=.87
			var body:MeshInstance3D=w.prim(_cyl(.014,.014,.105),"wood",smoke_model,Vector3(0,0,-.018))
			body.rotation.x=PI*.5
			body.material_override=white
			var filter:=StandardMaterial3D.new()
			filter.albedo_color=Color("a97d46")
			filter.roughness=.92
			var end:MeshInstance3D=w.prim(_cyl(.014,.014,.044),"wood",smoke_model,Vector3(0,0,.056))
			end.rotation.x=PI*.5
			end.material_override=filter
			tip=w.prim(_cyl(.014,.014,.012),"metal",smoke_model,Vector3(0,0,-.075))
			tip.rotation.x=PI*.5
			var ember:=StandardMaterial3D.new()
			ember.albedo_color=Color("ff682e")
			ember.emission_enabled=true
			ember.emission=Color("ef481c")
			ember.emission_energy_multiplier=1.5
			tip.material_override=ember
			tip.name="Glut"
			tip.visible=false
			smoke_wisp=SMOKE_ART.particles(false,true,true)
			smoke_wisp.name="Spitzenrauch"
			add_child(smoke_wisp)
			smoke_wisp.top_level=true
		"wurst","kaugummi","dixituer","schraube":
			var mesh:Mesh
			var mat:=StandardMaterial3D.new()
			match k:
				"wurst":
					var sausage:=CapsuleMesh.new();sausage.radius=.059;sausage.height=.31;sausage.radial_segments=24;sausage.rings=8;mesh=sausage
					size=Vector3(.14,.31,.14);mass=.3;mat.albedo_color=Color("b77949");mat.roughness=.69
				"kaugummi":
					mesh=w._beveled_box(Vector3(.23,.095,.15));size=Vector3(.23,.095,.15);mass=.22;mat.albedo_color=Color("a7d6a4");mat.roughness=.77
				"dixituer":
					mesh=w._beveled_box(Vector3(.56,1.12,.071));size=Vector3(.56,1.12,.10);mass=3.;mat.albedo_color=Color("348cac");mat.roughness=.63
				"schraube":
					mesh=_cyl(.048,.048,.22);size=Vector3(.12,.22,.12);mass=.3;continuous_cd=true;mat.albedo_color=Color("999f98");mat.metallic=.78;mat.roughness=.48
			var part:MeshInstance3D=w.prim(mesh,"metal",self,Vector3.ZERO);part.material_override=mat
			if k=="schraube":
				var hex:=_cyl(.081,.081,.06);hex.radial_segments=6;var cap:MeshInstance3D=w.prim(hex,"metal",self,Vector3(0,.10,0));cap.material_override=mat
			elif k=="dixituer":
				var grey:=StandardMaterial3D.new();grey.albedo_color=Color("a6b0af");grey.metallic=.6;grey.roughness=.58
				for y in [-.39,.39]:
					var hinge:MeshInstance3D=w.prim(_cyl(.027,.027,.15),"metal",self,Vector3(-.27,y,.055));hinge.material_override=grey
				var handle:MeshInstance3D=w.prim(w._beveled_box(Vector3(.11,.055,.05)),"metal",self,Vector3(.19,.04,.067));handle.material_override=grey
				for y in [-.24,0.,.24]:
					var rib:MeshInstance3D=w.prim(w._beveled_box(Vector3(.47,.032,.018)),"metal",self,Vector3(0,y,-.041));rib.material_override=mat
			elif k=="wurst":
				var sear:=StandardMaterial3D.new();sear.albedo_color=Color("654329");sear.roughness=.85
				for y in [-.078,-.027,.023,.072]:
					var mark:MeshInstance3D=w.prim(_cyl(.060,.060,.005),"metal",self,Vector3(0,y,0));mark.rotation.z=.20;mark.material_override=sear
			elif k=="kaugummi":
				var gum:Label3D=w.label("KLEBT",.034,Color("294d43"),self);gum.position=Vector3(0,.05,.077)
		"seat":
			size = Vector3(.5,.5,.5)
			var seat: Node3D = w.style_model(SEAT_STIL)
			seat.rotation.y = PI/2
			seat.scale = Vector3.ONE*.86
			add_child(seat)
	var c := CollisionShape3D.new()
	c.shape = _box_shape(size)
	add_child(c)
	# Render attachment is evaluated after players and their Skeleton3D poses.
	if smoke_model:process_priority=20
	put_away()


static func _cyl(a: float, b: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = a
	c.bottom_radius = b
	c.height = h
	c.radial_segments = 20
	return c


static func _box(v: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = v
	return b


static func _box_shape(v: Vector3) -> BoxShape3D:
	var b := BoxShape3D.new()
	b.size = v
	return b


func code() -> int:
	return -(101 + idx)


func put_away() -> void:
	active = false
	visible = false
	freeze = true
	if smoke_wisp:smoke_wisp.emitting=false
	if smoke_model:smoke_model.transform=Transform3D.IDENTITY


func appear(xf: Transform3D, vel := Vector3.ZERO) -> void:
	active = true
	visible = true
	global_transform = xf
	release(vel)


func release(vel: Vector3) -> void:
	freeze = not game.is_server()
	if not freeze:
		linear_velocity = vel
		angular_velocity = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * vel.length() * 0.6


func pack(out: PackedFloat32Array) -> void:
	var q := Quaternion(global_basis.orthonormalized())
	out.append_array(PackedFloat32Array([200 + idx, 1, 0, global_position.x, global_position.y, global_position.z, q.x, q.y, q.z, q.w]))


func unpack(a: PackedFloat32Array, o: int) -> void:
	_net_pos = Vector3(a[o + 3], a[o + 4], a[o + 5])
	_net_quat = Quaternion(a[o + 6], a[o + 7], a[o + 8], a[o + 9]).normalized()
	# A service crate can be respawned at the depot while remaining active
	# in the next network frame. Don't interpolate an 80 m teleport through
	# the whole park. Ordinary thrown/carried props still interpolate.
	if not active or global_position.distance_squared_to(_net_pos)>49.:
		active=true
		visible=true
		global_transform=Transform3D(Basis(_net_quat),_net_pos)


func _physics_process(delta: float) -> void:
	if game == null or not active:
		return
	var cart = game.cart_for_cargo(code())
	var h: Array = game.holders(code())
	if cart:
		freeze=true
		global_transform=Transform3D(Basis(Vector3.UP,cart.heading),cart.load_pos())
	elif h.size() > 0:
		freeze = true
		var p = game.players.get(h[0])
		if p:
			var b := Basis(Vector3.UP, p.facing())
			var at: Vector3 = p.global_position + b * HOLD[kind]
			if kind == "barrow":
				at.y = p.global_position.y + 0.42
			elif kind=="kippe" and game.smoke.puff.has(h[0]):
				at=p.global_position+b*Vector3(.12,1.48,-.28)
			global_transform = Transform3D(b, at)
	elif game.is_server():
		if freeze:
			release(Vector3.ZERO)
		if not game.world.within_park(global_position):
			global_position = game.world.safe_ground(global_position,1.0)
			linear_velocity = Vector3.ZERO
	else:
		# A world update can arrive while a reliable release is still in
		# flight; the old hand transform may be reapplied before this tick.
		# Snap the first free tick after a long respawn as well.
		if global_position.distance_squared_to(_net_pos)>49.:
			global_transform=Transform3D(Basis(_net_quat),_net_pos)
		else:
			var k:=minf(1.0,delta*12.0)
			global_transform=Transform3D(Basis(Quaternion(global_basis.orthonormalized()).slerp(_net_quat,k)),global_position.lerp(_net_pos,k))
	if water:
		water.visible = game.bucket_full
	if tip:
		tip.visible=game.smoke.lit.has(code())


# Only the render root follows an animated hand. The rigid body, collider,
# host position and packet format still use the original HOLD transforms.
func _process(_delta:float)->void:
	if smoke_model==null or game==null or not active:return
	var holders:Array=game.holders(code())
	var holder:Node=game.players.get(holders[0]) if not holders.is_empty() else null
	if holder and holder.state==holder.WALK:
		smoke_model.global_transform=holder._fig.smoke_grip_transform(kind)
	else:
		smoke_model.transform=Transform3D.IDENTITY
		# Keep the smaller box seated on the same bottom face of the original
		# collider, even on its side; no change to physical reach or targeting.
		if kind=="cigpack" and holder==null:
			var b:=global_basis.orthonormalized()
			var support:=absf(b.x.y)*.065+absf(b.y.y)*.0925+absf(b.z.y)*.0375
			smoke_model.global_position-=Vector3.UP*support*.5
	if tip:
		var on:bool=game.smoke.lit.has(code())
		var drawing:bool=holder!=null and game.smoke.puff.has(holder.id)
		tip.visible=on
		var ember:=tip.material_override as StandardMaterial3D
		ember.emission_energy_multiplier=4.2 if drawing else 1.15
		ember.emission=Color("ff9442") if drawing else Color("e44b1a")
		var visual_tip:Node3D=tip
		var local_hand:bool=holder!=null and holder.is_me and holder._carried_code==code() and is_instance_valid(holder._carried_tip)
		if local_hand:visual_tip=holder._carried_tip
		smoke_wisp.layers=holder.LAYER_HAND if local_hand else 2
		smoke_wisp.global_transform=Transform3D(Basis.IDENTITY,visual_tip.global_position)
		smoke_wisp.emitting=on
