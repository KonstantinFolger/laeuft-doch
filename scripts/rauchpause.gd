extends Node3D
## Fiktive Kirmes-Kippen und Cartoonbrände. Nur der Host entscheidet
## über Besitz, Zug, Geldbußen, Spielbrand und Ragdoll-Effekt.
const Car:=preload("res://scripts/carousel.gd")
const PACK_IDX:=18
const CIG_START:=19
const CIG_COUNT:=4
const ZONES:=[Vector3(-61.3,0,18.55),Vector3(13.7,0,-39.55),Vector3(-65,0,21.42)]
const ZONE_NAMES:=["Müll","Ölfass","Zuckerwatte"]
const GAME_TANK:=Vector3(1.4,0,-39.55)
var game:Node
var world:Node
var packs_left:=12
var lit:Dictionary={}
var spent_cigs:Dictionary={}
var puff:Dictionary={}
var calm:Dictionary={}
var cough_due:Dictionary={}
var idle_cigs:Dictionary={}
var fires:Dictionary={}
var caught:Dictionary={}
var roots:Array[Node3D]=[]
var flames:Array[CPUParticles3D]=[]
var wisps:Array[CPUParticles3D]=[]
var lights:Array[OmniLight3D]=[]
var sounds:Array[AudioStreamPlayer3D]=[]
var _time:=0.
var _visual_mat:StandardMaterial3D

func setup(g:Node)->void:
	game=g
	world=g.world
	_build_trash()
	var tank_sign:Label3D=world.label("SPIEL-TANK · AUA",.10,Color("d8b27d"),self)
	tank_sign.position=world.safe_ground(GAME_TANK,1.05)
	for i in ZONES.size():
		var root:=Node3D.new()
		root.name="Spielbrand_"+str(i)
		add_child(root)
		root.position=world.safe_ground(ZONES[i],[.45,.52,1.08][i])
		roots.append(root)
		var fire:=_particles(true)
		root.add_child(fire)
		flames.append(fire)
		var smoke:=_particles(false)
		root.add_child(smoke)
		smoke.position.y=.35
		wisps.append(smoke)
		var light:=OmniLight3D.new()
		light.light_color=Color("ff7e39")
		light.omni_range=5.8
		light.light_energy=3.0
		light.light_volumetric_fog_energy=.3
		light.visible=false
		root.add_child(light)
		lights.append(light)
		var a:AudioStreamPlayer3D=game.sfx.looped("brand_knistern",root,-80.)
		a.unit_size=2.4
		a.max_distance=24.
		sounds.append(a)
	reset()

func _build_trash()->void:
	var at:Vector3=world.safe_ground(ZONES[0],.02)
	var root:=Node3D.new()
	add_child(root)
	root.position=at
	var bin:=CylinderMesh.new()
	bin.top_radius=.29
	bin.bottom_radius=.245
	bin.height=.60
	bin.radial_segments=24
	var body:MeshInstance3D=world.prim(bin,"metal",root,Vector3.UP*.30)
	var m:=StandardMaterial3D.new()
	m.albedo_color=Color("5e6658")
	m.metallic=.48
	m.roughness=.69
	body.material_override=m
	for y in [.10,.51]:
		var ring:=CylinderMesh.new()
		ring.top_radius=.302
		ring.bottom_radius=.302
		ring.height=.055
		ring.radial_segments=24
		var part:MeshInstance3D=world.prim(ring,"metal",root,Vector3.UP*y)
		part.material_override=m
	var bag:=SphereMesh.new()
	bag.radius=.22
	bag.height=.26
	bag.radial_segments=12
	bag.rings=6
	var b:MeshInstance3D=world.prim(bag,"black",root,Vector3(.04,.62,.03))
	m=StandardMaterial3D.new()
	m.albedo_color=Color("292c28")
	m.roughness=.86
	b.material_override=m
	var plaque:Label3D=world.label("MÜLL",.11,Color("d9cbaa"),root)
	plaque.position=Vector3(0,.35,.29)
	var collider:=CylinderShape3D.new()
	collider.radius=.29
	collider.height=.63
	world._shape(world._solid,collider,Transform3D(Basis.IDENTITY,at+Vector3.UP*.31))

func _particles(fire:bool)->CPUParticles3D:
	var p:=CPUParticles3D.new()
	p.amount=28 if fire else 20
	p.lifetime=.76 if fire else 1.65
	p.emission_shape=CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius=.20
	p.direction=Vector3.UP
	p.spread=24. if fire else 32.
	p.initial_velocity_min=.68 if fire else .44
	p.initial_velocity_max=1.6 if fire else .91
	p.gravity=Vector3(0,.22 if fire else .05,0)
	p.scale_amount_min=.5
	p.scale_amount_max=1.6 if fire else 2.8
	var mesh:=SphereMesh.new()
	mesh.radius=.10 if fire else .14
	mesh.height=2.*mesh.radius
	mesh.radial_segments=7
	mesh.rings=4
	var mat:=StandardMaterial3D.new()
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo=true
	mat.albedo_color=Color.WHITE
	if fire:
		mat.emission_enabled=true
		mat.emission=Color("ff6f20")
		mat.emission_energy_multiplier=.45
	mesh.material=mat
	p.mesh=mesh
	var ramp:=Gradient.new()
	ramp.offsets=PackedFloat32Array([0.,.42,1.])
	ramp.colors=PackedColorArray([Color(1.,.86,.24,.92),Color(1.,.29,.04,.68),Color(.48,.07,.02,0.)] if fire else [Color(.24,.23,.22,.52),Color(.36,.34,.31,.32),Color(.52,.49,.43,0.)])
	p.color_ramp=ramp
	var growth:=Curve.new()
	growth.add_point(Vector2(0.,.62))
	growth.add_point(Vector2(.5,1.0))
	growth.add_point(Vector2(1.,1.62))
	p.scale_amount_curve=growth
	p.emitting=false
	return p

func pack_prop()->Node:
	return game.props[PACK_IDX]

func held_prop(id:int)->Node:
	return game.prop(game.held(id))

func reset()->void:
	packs_left=12
	lit.clear();spent_cigs.clear();puff.clear();calm.clear();cough_due.clear();idle_cigs.clear();fires.clear();caught.clear()
	_show()

func start_day()->void:
	var at:Vector3=world.safe_ground(Vector3(-49.4,0,1.8),.16)
	pack_prop().appear(Transform3D(Basis.IDENTITY,at))

func _can_act(id:int)->bool:
	return game.players.has(id) and game.players[id].state==game.players[id].WALK and game.cart_for(id)==null

func take(id:int)->void:
	if not _can_act(id) or game.held(id)!=pack_prop().code():return
	if packs_left<=0:
		game.say_to(id,"Schachtel leer. War klar.");return
	var cig:Node
	for i in range(CIG_START,CIG_START+CIG_COUNT):
		if not game.props[i].active:
			cig=game.props[i]
			break
	if cig==null:
		game.say_to(id,"Erst mal die rumliegenden Kippen loswerden.");return
	var p:Node=game.players[id]
	game.holds.erase(id)
	pack_prop().release(Vector3(0,.25,0))
	packs_left-=1
	spent_cigs.erase(cig.code())
	cig.appear(Transform3D(Basis.IDENTITY,p.global_position+Vector3.UP*.85))
	game.holds[id]=cig.code()
	game.say_to(id,"Fiktive Kirmesluft. [R] Anzünden · [C] wegschnippen.")
	game.effect("clack",p.global_position+Vector3.UP)
	game.push()

func use_cig(id:int)->void:
	if not _can_act(id):return
	var cig:=held_prop(id)
	if cig==null or cig.kind!="kippe":return
	var code:int=cig.code()
	if spent_cigs.has(code):
		game.say_to(id,"Ausgeraucht. [C] Wegschnippen.");return
	var pos:Vector3=game.players[id].global_position+Vector3.UP*1.35
	if not lit.has(code):
		lit[code]=30.
		idle_cigs.erase(code)
		game.effect("kippenklick",pos)
		game.say_to(id,"Kirmesluft: brennt. [R] Ziehen.")
		game.push()
		return
	if puff.has(id) or cough_due.has(id):
		game.say_to(id,"Erst mal wieder Luft holen.");return
	puff[id]=1.05
	calm[id]=5.8
	cough_due[id]=6.3
	lit[code]=maxf(.1,float(lit[code])-4.)
	game.push()

func flick(id:int)->void:
	if not _can_act(id):return
	var cig:=held_prop(id)
	if cig==null or cig.kind!="kippe":return
	var p:Node=game.players[id]
	var dir:=Basis(Vector3.UP,p.facing())*Vector3.FORWARD
	game.holds.erase(id)
	cig.release(dir*4.2+Vector3.UP*1.1)
	idle_cigs[cig.code()]=0.
	game.effect("clack",p.global_position+Vector3.UP)
	game.push()

func pass_cig(id:int,other:int)->void:
	if not _can_act(id) or not _can_act(other) or id==other or game.held(other)!=0:return
	var cig:=held_prop(id)
	if cig==null or cig.kind!="kippe":return
	var p:Node=game.players[id]
	var q:Node=game.players[other]
	if p.global_position.distance_to(q.global_position)>2.6:return
	game.holds.erase(id)
	game.holds[other]=cig.code()
	game.effect("slap",q.global_position+Vector3.UP)
	game.shout("%s steckt %s eine Kippe zu."%[game.names.get(id,"Aushilfe"),game.names.get(other,"Aushilfe")])
	game.push()

func action(id:int,kind:String,arg:int)->void:
	if not game.is_server() or game.phase!=game.Phase.WORK:return
	match kind:
		"take":take(id)
		"use":use_cig(id)
		"flick":flick(id)
		"pass":pass_cig(id,arg)

func is_calm(id:int)->bool:
	return float(calm.get(id,0.))>0.

func _expire_cig(code:int)->void:
	lit.erase(code)
	spent_cigs.erase(code)
	idle_cigs.erase(code)
	game._let_go_of(code)
	var p:Node=game.prop(code)
	if p:p.put_away()

func start_fire(i:int)->void:
	if not game.is_server() or i<0 or i>=roots.size() or fires.has(i):return
	fires[i]=26.
	game.shout("%s brennt! Wassereimer. Nicht wegschauen."%ZONE_NAMES[i])
	game.effect("spark",roots[i].global_position)
	game.push()

func extinguish(id:int,origin:Vector3,direction:Vector3)->void:
	if not game.is_server() or not game.players.has(id):return
	if origin.distance_to(game.players[id].global_position+Vector3.UP*1.4)>2.15:return
	var dir:=direction.normalized()
	for i in fires.keys():
		var d:=roots[i].global_position-origin
		if d.length()<4.25 and d.normalized().dot(dir)>.48:
			fires.erase(i)
			game.shout("%s gelöscht. Chef hat's nicht gesehen."%ZONE_NAMES[i])
			game.effect("splash",roots[i].global_position)
			game.push()

func _cartoon_blast(code:int,at:Vector3)->void:
	# A deliberately abstract Kirmes mishap; no real-world ignition procedure.
	_expire_cig(code)
	game.effect("snap",at+Vector3.UP*.6)
	game.effect("thud",at+Vector3.UP*.5)
	game.shout("BUMM! Kirmesluft. Das steht nicht auf der Schachtel.")
	for id in game.players:
		var p:Node=game.players[id]
		var d:Vector3=p.global_position-at
		if d.length()>5.:continue
		var dir:=Vector3(d.x,0,d.z).normalized()
		if dir.length_squared()<.1:dir=Vector3.RIGHT
		game.tell(id,"fling",[dir*5.2+Vector3.UP*3.4,false])
	game.push()

func _burn_check(code:int,cig:Node)->bool:
	# Pure game-space checks against three fixed cartoon scenery markers.
	var at:Vector3=cig.global_position
	for site in [Car.MOTOR,GAME_TANK]:
		var s:Vector3=world.safe_ground(site,.4)
		if Vector2(at.x-s.x,at.z-s.z).length()<1.25 and absf(at.y-s.y)<1.5:
			_cartoon_blast(code,s)
			return true
	for i in roots.size():
		var p:Vector3=roots[i].global_position
		if Vector2(at.x-p.x,at.z-p.z).length()<.83 and absf(at.y-p.y)<1.35:
			start_fire(i)
			_expire_cig(code)
			game.push()
			return true
	return false

func tick(delta:float)->void:
	var changed:=false
	for code in lit.keys():
		var p:Node=game.prop(code)
		if p==null or not p.active:
			lit.erase(code);changed=true;continue
		lit[code]=float(lit[code])-delta
		if lit[code]<=0.:
			lit.erase(code);spent_cigs[code]=true;changed=true
			continue
		if game.holders(code).is_empty() and _burn_check(code,p):changed=true
	for i in range(CIG_START,CIG_START+CIG_COUNT):
		var c:Node=game.props[i]
		var code:int=c.code()
		if not c.active or not game.holders(code).is_empty() or lit.has(code):
			idle_cigs.erase(code)
			continue
		idle_cigs[code]=float(idle_cigs.get(code,0.))+delta
		if idle_cigs[code]>=10.:
			_expire_cig(code);changed=true
	for id in puff.keys():
		puff[id]=float(puff[id])-delta
		if puff[id]<=0.:
			puff.erase(id)
			if game.players.has(id):game.effect("rauchwolk",game.players[id].global_position+Vector3.UP*1.5)
			changed=true
	for id in calm.keys():
		calm[id]=float(calm[id])-delta
		if calm[id]<=0.:calm.erase(id);changed=true
	for id in cough_due.keys():
		cough_due[id]=float(cough_due[id])-delta
		if cough_due[id]<=0.:
			cough_due.erase(id)
			if game.players.has(id):game.effect("husten",game.players[id].global_position+Vector3.UP*1.35)
			changed=true
	for i in fires.keys():
		fires[i]=float(fires[i])-delta
		if fires[i]<=0.:
			fires.erase(i)
			changed=true
	if game.events.current==1:
		for id in game.players:
			if caught.has(id):continue
			var code:int=game.held(id)
			if not lit.has(code):continue
			var p:Node=game.players[id]
			if p.global_position.distance_to(game.events.ACTIONS[1])>10.:continue
			caught[id]=true
			game.money-=20
			game.event_fines_today+=20
			game.shout("TÜV: %s raucht im Dienst. 20 € Strafe."%game.names.get(id,"Aushilfe"))
			changed=true
	else:caught.clear()
	if changed:game.push()

func state_pack()->Dictionary:
	return {"left":packs_left,"lit":lit,"spent":spent_cigs,"puff":puff,"calm":calm,"cough":cough_due,"fires":fires}

func state_unpack(d:Dictionary)->void:
	if d.is_empty():return
	packs_left=int(d["left"])
	lit=d["lit"];spent_cigs=d["spent"];puff=d["puff"];calm=d["calm"];cough_due=d["cough"];fires=d["fires"]
	_show()

func _show()->void:
	for i in roots.size():
		var on:bool=fires.has(i)
		flames[i].emitting=on
		wisps[i].emitting=on
		lights[i].visible=on
		sounds[i].volume_db=-12. if on else -80.

func puff_visual(at:Vector3)->void:
	var p:=_particles(false)
	p.one_shot=true
	p.explosiveness=.98
	p.amount=18 if world.graphics_quality>=2 else 8
	p.lifetime=1.2
	p.emission_sphere_radius=.07
	p.initial_velocity_min=.35
	p.initial_velocity_max=.65
	add_child(p)
	p.global_position=at
	p.emitting=true
	get_tree().create_timer(1.6).timeout.connect(p.queue_free)

func _process(delta:float)->void:
	if game==null:return
	_time+=delta
	if not game.is_server():
		for d in [puff,calm,cough_due]:
			for id in d.keys():
				d[id]=maxf(0.,float(d[id])-delta)
				if d[id]<=0.:d.erase(id)
	for i in roots.size():
		if lights[i].visible:
			lights[i].light_energy=2.5+.55*sin(_time*7.+i)+.35*sin(_time*13.4+2.*i)
		var amount:int=[10,18,28,40][world.graphics_quality]
		if flames[i].amount!=amount:flames[i].amount=amount
	# Visibility follows authoritative state immediately on the Host and snapshot on clients.
	_show()
