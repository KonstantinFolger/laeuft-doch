extends Node3D
## Nebenfahrgeschäfte. Nur der Host fährt, verdient, lädt aus und entscheidet Pannen.
const Actor := preload("res://scripts/actor.gd")
const Player := preload("res://scripts/player.gd")
const NAMES := ["Riesenrad", "Wilde Hilde", "Geisterbahn"]
const FAULTS := ["BREMSE KLEMMT", "LIFTKETTE GERISSEN", "KABEL LOS"]
const CONTROLS: Array[Vector3] = [Vector3(65.3,-2.0,8.9),Vector3(59.6,13.15,-50.8),Vector3(-43.8,2.0,-76.9)]
const REPAIRS: Array[Vector3] = [Vector3(58.8,-2.0,6.8),Vector3(48.1,13.15,-51.95),Vector3(-43.6,2.0,-70.0)]
const GHOST_PATH: Array[Vector3]=[Vector3(-48,2.05,-78),Vector3(-62.8,2.05,-78),Vector3(-62.8,2.05,-72.2),Vector3(-47.5,2.05,-72.2),Vector3(-47.5,2.05,-66.2),Vector3(-62.2,2.05,-66.2)]
const CHECK_TIME := 62.0
const CHECK_PAY := 12
const PART_START := 15 # Eimer, Karre, zwölf Sitze, Servicekiste; neue Teile danach.
var game: Node
var world: Node
var wagon: Node3D
var ghost_cart: Node3D
var panels: Array[Label3D]=[]
var repairs: Array[Label3D]=[]
var grease_visuals:Array[Node3D]=[]
var states: Array[Dictionary]=[]
var ghost_length:=0.0
var local_motion:=PackedFloat32Array([0.,0.,0.])
var _visual_started:=false

func setup(g:Node, coaster_wagon:Node3D) -> void:
	# Update render interpolation before the wheel geometry and guest rigs.
	process_priority=-1
	game=g
	world=g.world
	wagon=coaster_wagon
	for i in range(GHOST_PATH.size()-1): ghost_length+=GHOST_PATH[i].distance_to(GHOST_PATH[i+1])
	for i in 3:
		states.append({})
		_build_station(i,false)
		_build_station(i,true)
	_build_ghost()
	reset()

func _build_station(i:int,repair:bool)->void:
	var p:Vector3=REPAIRS[i] if repair else CONTROLS[i]
	var marker:=Node3D.new()
	marker.position=p
	add_child(marker)
	var sign: String="WARTUNG" if repair else NAMES[i].to_upper()
	var base:=BoxMesh.new()
	base.size=Vector3(.66,.87,.35)
	var housing:MeshInstance3D=world.prim(base,"metal",marker,Vector3(0,.45,0))
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=[Color("306164"),Color("8c4540"),Color("58436b")][i]
	mat.roughness=.52
	mat.metallic=.23
	housing.material_override=mat
	world.solid_box(p+Vector3.UP*.435,base.size)
	var panel:=BoxMesh.new()
	panel.size=Vector3(.70,.40,.09)
	var front:MeshInstance3D=world.prim(panel,"metal",marker,Vector3(0,.82,.22))
	var dark:=StandardMaterial3D.new()
	dark.albedo_color=Color("202b2b")
	front.material_override=dark
	for k in [-1,1]:
		var button:=CylinderMesh.new()
		button.top_radius=.058
		button.bottom_radius=.058
		button.height=.035
		button.radial_segments=12
		var b:MeshInstance3D=world.prim(button,"metal",marker,Vector3(.20*k,.59,.22))
		b.rotation.x=PI*.5
		var c:=StandardMaterial3D.new()
		c.albedo_color=Color("d14c3a") if k<0 else Color("c4ce64")
		b.material_override=c
	var title:Label3D=world.label(sign,.13,Color("ffd3a0"),marker)
	title.position=Vector3(0,1.21,.20)
	var l:Label3D=world.label("",.10,Color("c8efbf"),marker)
	l.position=Vector3(0,.89,.28)
	l.outline_size=3
	if repair:repairs.append(l)
	else:
		panels.append(l)
		var can_mesh:=CylinderMesh.new()
		can_mesh.top_radius=.085
		can_mesh.bottom_radius=.085
		can_mesh.height=.24
		can_mesh.radial_segments=12
		var can:MeshInstance3D=world.prim(can_mesh,"metal",marker,Vector3(.31,1.11,0))
		var green:=StandardMaterial3D.new()
		green.albedo_color=Color("739a44")
		green.roughness=.56
		can.material_override=green
		can.visible=false
		grease_visuals.append(can)
	world.add_spot("side_repair" if repair else "side_control",i,marker,Vector3(0,.79,.25),.57,2.85)

func _build_ghost()->void:
	ghost_cart=Node3D.new()
	add_child(ghost_cart)
	var box:=BoxMesh.new()
	box.size=Vector3(1.05,.48,1.35)
	var body:MeshInstance3D=world.prim(box,"metal",ghost_cart,Vector3(0,.21,0))
	var m:=StandardMaterial3D.new()
	m.albedo_color=Color("3a5b56")
	m.roughness=.45
	body.material_override=m
	var seat:=BoxMesh.new()
	seat.size=Vector3(.95,.31,.16)
	var back:MeshInstance3D=world.prim(seat,"metal",ghost_cart,Vector3(0,.59,.38))
	back.material_override=m
	for x in [-.47,.47]:
		for z in [-.45,.45]:
			var wheel:=CylinderMesh.new()
			wheel.top_radius=.14
			wheel.bottom_radius=.14
			wheel.height=.11
			var w:MeshInstance3D=world.prim(wheel,"metal",ghost_cart,Vector3(x,.14,z))
			w.rotation.z=PI*.5
	var front: Label3D=world.label("SPUK",.12,Color("e9a1d1"),ghost_cart)
	front.position=Vector3(0,.37,-.69)
	front.rotation.y=PI

func reset() -> void:
	for i in 3:
		states[i]={"level":0,"fault":false,"repair":0,"wear":0.,"motion":0.,"cycle":0.,"riders":[],"paid":0,"time":0.,"total":0,"part_timer":0.,"reverse":false,"reverse_t":0.,"check_clock":0.,"check_ready":false}
	local_motion=PackedFloat32Array([0.,0.,0.])
	visual_update(0.)

func state_pack()->Array:
	var packed:Array=[]
	for s in states:
		packed.append([s["level"],s["fault"],s["repair"],s["wear"],s["motion"],s["total"],s["reverse"],s["reverse_t"],s["check_ready"]])
	return packed

func state_unpack(a:Array)->void:
	for i in mini(3,a.size()):
		if a[i].size()<6:continue
		var s:=states[i]
		s["level"]=int(a[i][0])
		s["fault"]=bool(a[i][1])
		s["repair"]=int(a[i][2])
		s["wear"]=float(a[i][3])
		s["motion"]=float(a[i][4])
		s["total"]=int(a[i][5])
		s["reverse"]=bool(a[i][6]) if a[i].size()>6 else false
		s["reverse_t"]=float(a[i][7]) if a[i].size()>7 else 0.
		s["check_ready"]=bool(a[i][8]) if a[i].size()>8 else false
		local_motion[i]=s["motion"]

func motion_pack()->PackedFloat32Array:
	return PackedFloat32Array([states[0]["motion"],states[1]["motion"],states[2]["motion"]])

func motion_unpack(a:PackedFloat32Array)->void:
	if a.size()!=3:return
	for i in 3: states[i]["motion"]=a[i]

func _near(id:int,i:int,repair:bool)->bool:
	if i<0 or i>=3 or not game.players.has(id):return false
	var p:Player=game.players[id]
	var location:Vector3=REPAIRS[i] if repair else CONTROLS[i]
	return p.state==Player.WALK and p.global_position.distance_to(location+Vector3.UP*.5)<3.15 and game.cart_for(id)==null and game.seat_of(id)<0 and game.hang_of(id)<0

func control(id:int,i:int,d:int)->void:
	if not game.is_server() or not _near(id,i,false):return
	if world.power<.2:
		game.say_to(id,"Kein Strom. Sicherung am Hof!")
		return
	if game.held(id)!=0:return
	var s:=states[i]
	if s["fault"]:
		if i==2 and d<0 and s["repair"]==0:
			s["repair"]=1
			game.say_to(id,"Sicherung aus. Kabel farbig stecken.")
			game.push()
		elif d>0 and s["repair"]==2:
			s["fault"]=false
			s["repair"]=0
			s["wear"]=0.
			game.effect("clack",CONTROLS[i]+Vector3.UP)
			game.shout(NAMES[i]+": läuft wieder. Irgendwie.")
			game.push()
		else:game.say_to(id,repair_hint(i,id,false))
		return
	var was:int=s["level"]
	s["level"]=clampi(was+signi(d),0,3)
	if was!=s["level"]:
		game.effect("clack",CONTROLS[i]+Vector3.UP)
		game.push()

func part(i:int)->Node:
	return game.props[PART_START+i]

func repair(id:int,i:int)->void:
	if game.is_server() and _near(id,i,true):game.repair.begin(id,100+i)

# Optional Kontrollgang means the operator occasionally walks the few meters
# to the maintenance console. It never interrupts or penalises an unattended
# ride, so a solo player still earns the original fares.
func patrol(id:int,i:int)->void:
	if not game.is_server() or not _near(id,i,true) or game.held(id)!=0:return
	var s:=states[i]
	if s["fault"] or not s["check_ready"] or world.power<.2:return
	s["check_ready"]=false
	s["check_clock"]=0.
	s["wear"]=maxf(0.,float(s["wear"])-.08)
	s["total"]+=CHECK_PAY
	game.money+=CHECK_PAY
	game.earned+=CHECK_PAY
	game.effect("clack",REPAIRS[i]+Vector3.UP)
	game.say_to(id,"Kontrollgang erledigt. "+str(CHECK_PAY)+" € Trinkgeld.")
	game.stat(id,"service")
	game.push()


# Tell the player which physical station to use, not a key that has
# a different meaning at the current station. Distances use real part state.
func repair_hint(i:int,viewer:=0,at_repair:=true)->String:
	var s:=states[i]
	if not s["fault"]:return "[E] Kontrollgang · %d € · weniger Verschleiß"%CHECK_PAY if s["check_ready"] and world.power>=.2 else "Keine Panne. Noch nicht."
	if s["repair"]==2:return "Zum Pult · Neustart" if at_repair else "[E] Neu starten"
	if i==0:return ("[E] Hebel · [W+E] Rad schieben" if game.repair.brake_lock<3. else "Hebel fest · [W+E] Rad schieben") if at_repair else "Bremse am Wartungsbock lösen"
	if i==1:
		if s["repair"]==1:return ("[E] Kreis drehen · "+game.repair.adjective(101)) if at_repair else "Kette am Wartungsbock spannen"
		var code:int=part(i).code()
		if viewer!=0 and game.held(viewer)==code:
			return "[E] Kettenteil einsetzen" if at_repair else "Kette an Wartung einsetzen"
		var carriers:Array=game.holders(code)
		if not carriers.is_empty():return "Kette bei "+str(game.names.get(carriers[0],"Crew")).left(16)
		if game.cart_for_cargo(code):return "Kettenteil auf Cart"
		if not part(i).active:return "Kettenteil fehlt · Gleich wieder suchen"
		var p:Node=game.players.get(viewer)
		return "Kettenteil holen · %d m"%roundi(p.global_position.distance_to(part(i).global_position)) if p else "Kettenteil holen"
	if s["repair"]==0:return "Am Pult [R] Sicherung aus" if at_repair else "[R] Sicherung aus"
	return "[E] Kabel wählen, passende Farbe stecken" if at_repair else "Kabel an Spukwerkstatt stecken"

func control_hint(i:int,viewer:=0)->String:
	var s:=states[i]
	if world.power<.2:return NAMES[i]+" · KEIN STROM"+(" · "+FAULTS[i] if s["fault"] else "")
	if s["fault"]:return FAULTS[i]+" · "+repair_hint(i,viewer,false)
	return "%s · STUFE %d · [E] schneller [R] langsamer"%[NAMES[i],s["level"]]+("\nKontrollgang am Wartungsbock · %d €"%CHECK_PAY if s["check_ready"] else "")


func _ghost_frame(distance:float)->Transform3D:
	var s:=fposmod(distance,ghost_length*2.)
	var reverse:=s>ghost_length
	if reverse:s=ghost_length*2.-s
	for i in range(GHOST_PATH.size()-1):
		var a:=GHOST_PATH[i]
		var b:=GHOST_PATH[i+1]
		var d:=a.distance_to(b)
		if s<=d or i==GHOST_PATH.size()-2:
			var direction:Vector3=(b-a).normalized() * (-1. if reverse else 1.)
			var basis:=Basis(Vector3.UP,atan2(-direction.x,-direction.z))
			return Transform3D(basis,a.lerp(b,clampf(s/d,0.,1.)))
		s-=d
	return Transform3D(Basis.IDENTITY,GHOST_PATH[0])

func seat_xf(i:int,slot:int,visual:=false)->Transform3D:
	var m:float=local_motion[i] if visual else states[i]["motion"]
	match i:
		0:
			var a:=m
			var hub:Vector3=world.v3(world.data["wheel"])
			return Transform3D(Basis.IDENTITY,hub+Vector3(cos(a)*9.+(.24 if slot==0 else -.24),sin(a)*9.-.80,.10))
		1:
			var xf:Transform3D=world.track.frame(m)
			var b:=Basis(xf.basis.z,xf.basis.y,-xf.basis.x).orthonormalized()
			return Transform3D(b,xf.origin+xf.basis.x*(.38 if slot==0 else -.61)+xf.basis.y*.22)
		_:
			var xf:=_ghost_frame(m)
			if states[i]["reverse"]:xf.basis=xf.basis*Basis(Vector3.UP,PI)
			return Transform3D(xf.basis,xf.origin+xf.basis.x*(.27 if slot==0 else -.27))

func _board_guest(i:int)->void:
	var s:=states[i]
	for a:Actor in game.actors:
		if a.state!=Actor.HIDDEN:continue
		var slot:int=s["riders"].size()
		a.arrive(seat_xf(i,slot).origin)
		a.state=Actor.SIDE
		a.link=i*10+slot
		s["riders"].append(a.idx)
		return

func _unboard(i:int,throw_out:bool)->void:
	var s:=states[i]
	for idx in s["riders"]:
		var a:Actor=game.actors[idx]
		if a.state!=Actor.SIDE:continue
		if throw_out:
			var xf:=seat_xf(i,a.link%10)
			var direction:=Vector3.RIGHT.rotated(Vector3.UP,float(a.idx)*1.8)
			a.limp(direction*5.5+Vector3.UP*2.7,true,xf)
		else:
			var p:Vector3=Vector3(57.8,13.20,-50.6) if i==1 else world.safe_ground(CONTROLS[i]+Vector3(1.1,0,1.15),.05)
			a.home(p,0.,Actor.LEAVE)
			# Side attractions have their own exit; guest vanishes after walking a short exit leg.
			a.t=0.0
			a.side_leaving=true
			a.side_exit=Vector3(46.7,13.20,-50.8) if i==1 else world.safe_ground(p+Vector3(2.,0,1.3),.05)
	s["riders"]=[]
	s["time"]=0.

func _pay(i:int)->void:
	var s:=states[i]
	var n:=int(round(s["cycle"]))
	s["cycle"]=0.
	if n<=0:return
	s["total"]+=n
	game.money+=n
	game.earned+=n
	game.effect("coin",CONTROLS[i]+Vector3.UP)
	game.push()

func fail(i:int,severe:bool)->void:
	var s:=states[i]
	if s["fault"]:return
	if game.repair:game.repair.reset_side(i)
	s["fault"]=true
	s["level"]=0
	s["repair"]=0
	s["cycle"]=0.
	if severe:_unboard(i,true)
	# Metal part actually falls and can be retrieved. Coaster requires its chain segment.
	if i==1 or severe:
		var pos: Vector3=REPAIRS[i]+Vector3(1.15,.55,.6) if i==1 else world.safe_ground(REPAIRS[i]+Vector3(1.2,0,.7),1.)
		part(i).appear(Transform3D(Basis.IDENTITY,pos),Vector3(.8,2.8,-.9))
		s["part_timer"]=0.
	game.effect("thud",REPAIRS[i]+Vector3.UP)
	game.effect("snap",REPAIRS[i]+Vector3.UP)
	game.effect(["kettenklang","kettenklang","sicherung"][i],REPAIRS[i]+Vector3.UP)
	game.shout(NAMES[i]+": "+FAULTS[i]+"!")
	game.push()

func finish_day()->void:
	for i in 3:
		if not states[i]["fault"]:
			_pay(i)
		states[i]["level"]=0


func _at_station(i:int)->bool:
	var m:float=states[i]["motion"]
	if i==0:return absf(wrapf(m-TAU*.75,-PI,PI))<.14
	if i==1:return m<2.8 or m>world.track.total-2.8
	return m<1.6 or m>ghost_length*2.-1.6


func _pose_riders(i:int)->void:
	for idx in states[i]["riders"]:
		var a:Actor=game.actors[idx]
		if a.state==Actor.SIDE:a.global_transform=seat_xf(i,a.link%10)


func _return_to_station(i:int,delta:float)->void:
	var s:=states[i]
	if i==0:
		var step:=wrapf(TAU*.75-float(s["motion"]),-PI,PI)
		s["motion"]=fposmod(float(s["motion"])+clampf(step,-delta*.42,delta*.42),TAU)
	elif i==1:
		s["motion"]=fposmod(float(s["motion"])+delta*8.,world.track.total)
	else:
		s["motion"]=fposmod(float(s["motion"])+delta*4.0*(-1. if s["reverse"] else 1.),ghost_length*2.)
	_pose_riders(i)


func tick(delta:float)->void:
	if world.power<.2:return
	for i in 3:
		var s:=states[i]
		if s["fault"]:
			if i==2 and float(s["reverse_t"])>0.:
				s["reverse_t"]=maxf(0.,float(s["reverse_t"])-delta)
				s["motion"]=fposmod(float(s["motion"])-delta*3.1,ghost_length*2.)
				_pose_riders(i)
			# Spare chain cannot remain lost or inaccessible forever.
			if i==1 and part(i).active and game.holders(part(i).code()).is_empty() and not game.cart_for_cargo(part(i).code()):
				s["part_timer"]+=delta
				if s["part_timer"]>=18.:
					var p:Vector3=part(i).global_position
					if p.distance_to(REPAIRS[i])>19. or p.y<REPAIRS[i].y-.12 or p.y>REPAIRS[i].y+2.:
						part(i).appear(Transform3D(Basis.IDENTITY,REPAIRS[i]+Vector3(.9,.45,.6)))
					s["part_timer"]=0.
			continue
		var level:int=s["level"]
		if level<=0:
			s["wear"]=maxf(0.,s["wear"]-delta*.055)
			if not s["riders"].is_empty():
				_return_to_station(i,delta)
				if _at_station(i):
					_pay(i)
					_unboard(i,false)
			continue
		var rate:float=[.17,4.0,1.65][i]  # Spuk-Rückfahrt: 69 s statt 81 s für eine sichere Runde.
		s["motion"]+=delta*rate*level*(-1. if i==2 and s["reverse"] else 1.)
		if i==0:s["motion"]=fposmod(s["motion"],TAU)
		elif i==1:s["motion"]=fposmod(s["motion"],world.track.total)
		else:s["motion"]=fposmod(s["motion"],ghost_length*2.)
		if s["riders"].size()<2:_board_guest(i)
		if not s["riders"].is_empty():
			s["time"]+=delta
			s["cycle"]+=delta*float(s["riders"].size())*.42*level*game.side_fare_factor(game.day,game.crew_peak)
			_pose_riders(i)
			if not game.quiet:
				for idx in s["riders"]:
					var a:Actor=game.actors[idx]
					if a.state!=Actor.SIDE or a.ko:continue
					a.nausea+=delta*.014*level*float(a.persona()["nausea"])
					if a.nausea>=1.:
						a.nausea=0.
						game.effect("puke",world.safe_ground(a.centre(),0.))
			if s["time"]>=[18.,12.,16.][i] and _at_station(i):
				_pay(i)
				_unboard(i,false)
		# Level 1 remains safer, level 3 earns more but rapidly wears the ride.
		# Eine normale Spukrunde muss vor der ersten Sicherungspanne bezahlen können.
		s["wear"]+=delta*[.003,.012,.030,.055][level]*[1.,1.12,.60][i]*(.65 if game.up.get("fett",false) else 1.)
		if s["wear"]>=1.0:fail(i,level==3)
		if not game.quiet and not s["fault"] and not s["check_ready"] and not s["riders"].is_empty():
			s["check_clock"]+=delta
			if s["check_clock"]>=CHECK_TIME:
				s["check_ready"]=true
				game.push()

func visual_update(delta:float)->void:
	if not game or not wagon or not ghost_cart:return
	for i in 3:
		var s:=states[i]
		var now:float=s["motion"]
		if delta<=0. or game.is_server():local_motion[i]=now
		else:
			var period:float=TAU if i==0 else (world.track.total if i==1 else ghost_length*2.)
			var gap:=wrapf(now-local_motion[i],-period*.5,period*.5)
			local_motion[i]=fposmod(local_motion[i]+gap*minf(1.,delta*12.),period)
		panels[i].text=(FAULTS[i] if s["fault"] else "STUFE %d · %d €"%[s["level"],s["total"]])
		panels[i].modulate=Color("ff7160") if s["fault"] else Color("c8efbf")
		repairs[i].text="WARTUNG NÖTIG" if s["fault"] else ("KONTROLLGANG · %d €"%CHECK_PAY if s["check_ready"] else "BETRIEBSBEREIT")
		if i<grease_visuals.size():grease_visuals[i].visible=game.up.get("fett",false)
	wagon.global_transform=world.track.frame(local_motion[1])
	var gx:=_ghost_frame(local_motion[2])
	if states[2]["reverse"]:gx.basis=gx.basis*Basis(Vector3.UP,PI)
	ghost_cart.global_transform=gx

func _process(delta:float)->void:
	visual_update(delta)
