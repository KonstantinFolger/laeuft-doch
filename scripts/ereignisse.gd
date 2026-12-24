extends Node3D
## Acht unterschiedliche, vom Host gewählte Zwischenfälle pro vollständigem Tag.
const NAMES=["STROMAUSFALL","TÜV-KONTROLLE","JUNGGESELLENABSCHIED","WILDSCHWEIN","STURM","WARTUNGSBONUS","TAPE-KISTE","MATERIALERMÜDUNG"]
const TIMES=[20.,62.,104.,146.,188.,230.,272.,314.]
const ACTIONS: Array[Vector3]=[Vector3(8.7,0,-38.5),Vector3(-47,0,20),Vector3(5.5,0,-39.2),Vector3(-56.8,0,1.8)]
var game:Node
var world:Node
var current:=-1
var remaining:=0.
var duration:=0.
var triggered:=0
var deck:Array[int]=[]
var paid:=false
var base_earned:=0
var gust_time:=0.
var hits:Dictionary={}
var boar:Node3D
var inspector:Node3D
var tape_box:Node3D
var fuse:Node3D
var local_fuse:Node3D
var local_time:=0.

func setup(g:Node)->void:
	game=g
	world=g.world
	fuse=_marker(ACTIONS[0],"HAUPTSICHERUNG")
	var fuse_mesh:=BoxMesh.new()
	fuse_mesh.size=Vector3(.58,.85,.27)
	var fuse_body:MeshInstance3D=world.prim(fuse_mesh,"metal",fuse,Vector3(0,.55,0))
	var fuse_mat:=StandardMaterial3D.new()
	fuse_mat.albedo_color=Color("827748")
	fuse_mat.roughness=.72
	fuse_body.material_override=fuse_mat
	world.add_spot("event_action",0,fuse,Vector3(0,1.05,.12),.75,3.)
	local_fuse=_marker(ACTIONS[3],"NOTSICHERUNG")
	var emergency_body:MeshInstance3D=world.prim(fuse_mesh,"metal",local_fuse,Vector3(0,.55,0))
	emergency_body.material_override=fuse_mat
	world.add_spot("event_action",3,local_fuse,Vector3(0,1.05,.12),.75,3.)
	local_fuse.hide()
	inspector=_marker(ACTIONS[1],"TÜV · KONTROLLE")
	var fig:=preload("res://scripts/figure.gd").new()
	inspector.add_child(fig)
	fig.setup(world,{},"aushilfe")
	fig.set_worker_slot(2)
	world.add_spot("event_action",1,inspector,Vector3(0,1.0,0),.7,3.)
	tape_box=_marker(ACTIONS[2],"KOSTENLOSES TAPE")
	var box:=BoxMesh.new()
	box.size=Vector3(.66,.44,.49)
	var m:MeshInstance3D=world.prim(box,"metal",tape_box,Vector3(0,.22,0))
	var cardboard:=StandardMaterial3D.new()
	cardboard.albedo_color=Color("ab8751")
	cardboard.roughness=.9
	m.material_override=cardboard
	world.add_spot("event_action",2,tape_box,Vector3(0,.48,0),.75,3.)
	_build_boar()
	reset()

func _marker(p:Vector3,text:String)->Node3D:
	var root:=Node3D.new()
	root.position=p
	add_child(root)
	var l:Label3D=world.label(text,.14,Color("ffd49a"),root)
	l.position=Vector3(0,1.9,0)
	l.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	l.outline_size=5
	return root

func _body(at:Vector3,scale_v:Vector3,color:Color)->void:
	var mesh:=SphereMesh.new()
	mesh.radius=.5
	mesh.height=1.
	mesh.radial_segments=12
	mesh.rings=6
	var part:MeshInstance3D=world.prim(mesh,"metal",boar,at)
	part.scale=scale_v
	var m:=StandardMaterial3D.new()
	m.albedo_color=color
	m.roughness=.92
	part.material_override=m

func _build_boar()->void:
	boar=Node3D.new()
	add_child(boar)
	_body(Vector3(0,.53,.0),Vector3(.67,.66,1.18),Color("5b4434"))
	_body(Vector3(0,.54,-.54),Vector3(.48,.44,.56),Color("6c5038"))
	_body(Vector3(0,.39,-.83),Vector3(.36,.25,.35),Color("96745b"))
	for x in [-.22,.22]:
		for z in [-.36,.40]:_body(Vector3(x,.23,z),Vector3(.12,.45,.16),Color("41352c"))
		_body(Vector3(x,.79,-.54),Vector3(.14,.28,.13),Color("70533b"))
		_body(Vector3(x*.96,.61,-.77),Vector3(.055,.055,.055),Color("211915"))
		_body(Vector3(x*.77,.30,-.85),Vector3(.07,.22,.07),Color("d4c29b"))

func reset()->void:
	current=-1
	remaining=0.
	duration=0.
	triggered=0
	base_earned=0
	deck=[]
	for i in 8:deck.append(i)
	deck.shuffle()
	# The first playable minute is an introduction, not a walk to a fuse
	# across the map. All eight events still occur once in the day.
	if game.day==0:
		var first:int=[2,6].pick_random()
		deck.erase(first)
		deck.push_front(first)
	hits.clear()
	world.power=1.
	world.raining=false
	_show()

# Main fuse remains the fastest team solution; after half the outage the
# existing emergency box becomes a fallback for crews spread over the map.
func emergency_wait()->float:
	if current!=0 or game.names.size()==1:return 0.
	return maxf(0.,12.-(duration-remaining))

# UI and ordinary Dev input guidance only; the host's actual
# acceptance radius and 12-second emergency unlock remain unchanged.
static func fuse_time(distance:float,unlock:float=0.)->float:
	return maxf(distance/4.3,unlock)+1.5

func suggested_fuse()->Dictionary:
	var result:Dictionary={}
	var best:=INF
	for pid in game.players:
		var p:Node=game.players[pid]
		if p.state!=p.WALK or game.held(pid)!=0 or game.cart_for(pid)!=null or game.seat_of(pid)>=0 or game.hang_of(pid)>=0:continue
		for index in [0,3]:
			var distance:float=p.global_position.distance_to(ACTIONS[index])
			var eta:=fuse_time(distance,emergency_wait() if index==3 else 0.)
			if eta<best:
				best=eta
				result={"id":pid,"index":index,"distance":distance,"eta":eta}
	return result

func emergency_ready()->bool:
	return current==0 and emergency_wait()<=0.

func _show()->void:
	if not fuse:return
	fuse.visible=current==0
	local_fuse.visible=emergency_ready()
	inspector.visible=current==1
	tape_box.visible=current==6
	boar.visible=current==3
	world.power=.09 if current==0 else 1.
	world.raining=current==4

func active_action(index:int)->bool:
	return (index==0 and current==0) or (index==1 and current==1) or (index==2 and current==6) or (index==3 and emergency_ready())

func hint(index:int)->String:
	if index==1 and game.lying==0:return "Keine offen liegenden Gäste. [E] Trotzdem bestechen · 25 €"
	return ["[E] Hauptsicherung wieder einschalten","[E] Prüfer bestechen · 25 €","[E] Zwei Streifen Tape retten","[E] Notsicherung am Drehwurm einschalten"][index]

func state_pack()->Array:
	return [current,remaining,duration,triggered,base_earned]

func state_unpack(a:Array)->void:
	if a.size()!=5:return
	current=int(a[0]);remaining=float(a[1]);duration=float(a[2]);triggered=int(a[3]);base_earned=int(a[4])
	_show()

func _party_guests()->int:
	var spawned:=0
	for preferred in [true,false]:
		for a in game.actors:
			if spawned>=4:return spawned
			if a.state!=a.HIDDEN or (preferred and a.fig.kind!="junggeselle"):continue
			a.arrive(game.DOOR+Vector3((spawned%2)*.6,0,-spawned*.45))
			game._line.append(a.idx)
			game.rpc("guest_line",a.idx,"WIR FEIERN HEUTE!")
			spawned+=1
	if spawned==0:
		var extra:=0
		for a in game.actors:
			if a.state!=a.QUEUE:continue
			a.wait+=8.
			game.rpc("guest_line",a.idx,"JGA-STIMMUNG! WIR WARTEN HIER!")
			extra+=1
			if extra==4:break
	return spawned

func begin(index:int)->void:
	if not game.is_server() or index<0 or index>=NAMES.size():return
	if current!=-1:finish(false)
	current=index
	triggered+=1
	duration=[23.,28.,10.,15.,25.,30.,24.,16.][index]
	remaining=duration
	paid=false
	base_earned=game.earned
	gust_time=1.
	hits.clear()
	game.effect("pa",Vector3.ZERO,10 if index==0 and game.names.size()==1 else index+1)
	match index:
		0:
			game.effect("sicherung",ACTIONS[0]+Vector3.UP)
			game.car.level=0
			game.car.stop_t=maxf(game.car.stop_t,4.)
			for s in game.side.states:s["level"]=0
			game.shout("STROM WEG. Notsicherung am Drehwurm!" if game.names.size()==1 else "STROM WEG. Hauptsicherung am Hof! Notstrom am Drehwurm in 12 s.")
		1:game.shout("TÜV AUF DEM PLATZ! Entfernt offen liegende Gäste oder überzeugt den Prüfer.")
		2:
			var added:=_party_guests()
			game.shout("JUNGGESELLENABSCHIED! %d neue Gäste, null Verantwortung."%added if added>0 else "JUNGGESELLENABSCHIED! Die Schlange randaliert schon.")
		3:
			game.effect("wildschwein",_boar_at()+Vector3.UP)
			game.shout("WILDSCHWEIN AUF DEM PLATZ! Weg da!")
		4:
			game.effect("windboee",game.car.PANEL+Vector3.UP)
			game.shout("STURM! Erst mal tief durchatmen. Nicht im Cart umkippen.")
		5:game.shout("CHEF: Verdient in 30 Sekunden 30 € für 35 € Bonus!")
		6:game.shout("Vom Laster gefallen: Tape am Betriebshof. Wer zuerst kommt ...")
		7:
			for i in range(2):
				for k in game.car.SEATS:
					if game.car.seat[k]==game.car.OK:
						game.car.seat[k]=game.car.LOOSE
						game.car.tear[k]=.22
						break
			game.shout("KORROSION! Zwei Sitze locker, die Wartung war letztes Jahr.")
	_show()
	game.push()

func action(id:int,index:int)->void:
	if not game.is_server() or not active_action(index) or not game.players.has(id) or game.held(id)!=0:return
	var p=game.players[id]
	if p.state!=p.WALK or p.global_position.distance_to(ACTIONS[index])>3.1:return
	if index in [0,3]:
		game.shout("Sicherung gewechselt. Es funkt nur ein bisschen.")
		finish(true)
	elif index==1 and game.money>=25:
		game.money-=25
		game.spent+=25
		game.shout("TÜV sagt: ich hab nichts gesehen. 25 € weniger.")
		finish(true)
	elif index==2:
		game.tape+=2
		game.shout("Zwei Gratisstreifen Panzertape gesichert.")
		finish(true)

func finish(resolved:bool)->void:
	if not game.is_server() or current<0:return
	if current==1 and not resolved:
		var beginner:bool=game.day==1 and game.crew_peak==1
		var fine:=mini(45 if beginner else 120,game.lying*(15 if beginner else 30))
		game.money-=fine
		game.event_fines_today+=fine
		if fine>0:game.shout("TÜV: %d € Strafe für die herumliegenden Gäste."%fine)
		else:game.shout("TÜV bestanden. Sagen wir niemandem weiter.")
	if current==5:
		if game.earned-base_earned>=30:
			game.money+=35
			game.earned+=35
			game.bonus_today+=35
			game.shout("CHEF: 35 € Bonus. Aber gewöhnt euch nicht dran.")
		else:game.shout("CHEF: Kein Bonus. Weiterarbeiten.")
	current=-1
	remaining=0.
	_show()
	game.push()

func _boar_at()->Vector3:
	var f:=1.-clampf(remaining/maxf(duration,.1),0.,1.)
	return world.safe_ground(Vector3(lerpf(-68.,-34.,f),0,10.5+sin(f*TAU)*1.3),.015)

func tick(delta:float)->void:
	if not game.is_server():return
	if current<0 and not game.quiet and triggered<8 and game.DAY_TIME-game.time_left>=TIMES[triggered]:
		begin(deck[triggered])
	if current<0:return
	remaining-=delta
	if current==3:
		var p:=_boar_at()
		for id in game.players:
			var target=game.players[id]
			if not hits.has(id) and target.state==target.WALK and target.global_position.distance_to(p)<1.2:
				hits[id]=true
				game.tell(id,"fling",[Vector3(4.,2.7,-2.5),false])
				game.effect("thud",p)
		for a in game.actors:
			if a.state==a.QUEUE and not hits.has(a.code()) and a.global_position.distance_to(p)<1.15:
				hits[a.code()]=true
				game._line.erase(a.idx)
				a.limp(Vector3(4.0,2.4,-2.2),false)
	elif current==4:
		gust_time-=delta
		if gust_time<=0.:
			gust_time=4.
			for cart in game.carts:
				if absf(cart.speed)>2.:cart.wobble+=.45
			if game.car.omega>1.3:
				for k in game.car.SEATS:
					if game.car.seat[k]==game.car.OK:game.car.seat[k]=game.car.LOOSE; game.push(); break
	if remaining<=0.:finish(false)

func _process(delta:float)->void:
	if local_fuse:local_fuse.visible=emergency_ready()
	if not game:return
	if not game.is_server() and current>=0:remaining=maxf(0.,remaining-delta)
	if current==3:
		boar.position=_boar_at()
		boar.rotation.y=-PI/2.
