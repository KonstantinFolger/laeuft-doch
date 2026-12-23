extends Node
## Zehn Minuten echte Spielzeit als Aushilfe. Keine Teleports, kein erzwungenes
## Geld, keine übergangenen Pannen, keine manipulierten Gäste; Eingaben wie F5.
const Car:=preload("res://scripts/carousel.gd")
const Actor:=preload("res://scripts/actor.gd")
var game:Node
var elapsed:=0.
var duration:=600.
var running:=false
var trouble:Dictionary={}
var actions:Dictionary={}
var history:Array=[]
var rides:=0
var ride_start:=-1.
var load_start:=0.
var last_day:=0
var last_earn:=0
var _speed:=1.
var _nav: AStarGrid2D
var _nav_region:Rect2i
var _run_seed:=0
var _heartbeat:=0.

func _process(delta:float)->void:
	if running:
		elapsed+=delta
		if elapsed>=_heartbeat+30.:
			_heartbeat=elapsed
			print("  T=",roundi(elapsed)," Tag=",game.day," Stufe=",game.car.level," Kasse=",game.money," Einnahmen=",game.earned," gestohlen=",game.stolen_today," TÜV=",game.event_fines_today," K.O.=",game.lying," Event=",game.events.current," Hitze=",snappedf(game.car.heat,.01))

func count(d:Dictionary,key:String,by:=1)->void:
	d[key]=int(d.get(key,0))+by

func wait(s:float)->void:
	await get_tree().create_timer(s).timeout

func active()->bool:
	return elapsed<duration and game.phase==game.Phase.WORK and is_instance_valid(game.me())

func point_of(kind:String,arg:=-1)->Vector3:
	for sp in game.world.spots:
		if sp["kind"]==kind and (arg<0 or sp["arg"]==arg):
			return sp["node"].global_transform*sp["off"]
	return Vector3.INF

func aim(at:Vector3)->void:
	var p=game.me()
	var eye:Vector3=p.cam.global_position
	var d:=at-eye
	if d.length()<.05:return
	var yaw:=atan2(-d.x,-d.z)
	var pitch:=atan2(d.y,Vector2(d.x,d.z).length())
	var diff:=wrapf(p.yaw-yaw,-PI,PI)
	p.look(Vector2(diff,p.pitch-pitch)/(.0024*maxf(.35,game.hud.sensitivity)))

func release()->void:
	for key in ["forward","back","left","right","run","use","alt","throw"]:Input.action_release(key)

func grid_for(start:Vector3,end:Vector3)->AStarGrid2D:
	var a:=Vector2i(floori(minf(start.x,end.x))-10,floori(minf(start.z,end.z))-10)
	var b:=Vector2i(ceili(maxf(start.x,end.x))+10,ceili(maxf(start.z,end.z))+10)
	var box:=Rect2i(a,b-a+Vector2i.ONE)
	if _nav!=null and _nav_region.encloses(box):return _nav
	var grid:=AStarGrid2D.new()
	grid.region=box
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	var shape:=CapsuleShape3D.new()
	shape.radius=.40
	shape.height=1.42
	var q:=PhysicsShapeQueryParameters3D.new()
	q.shape=shape
	q.collision_mask=1
	q.exclude=[game.me().get_rid()]
	var space:PhysicsDirectSpaceState3D=game.me().get_world_3d().direct_space_state
	for z in range(box.position.y,box.end.y):
		for x in range(box.position.x,box.end.x):
			var y:float=game.world.ground_height(x,z)
			q.transform=Transform3D(Basis.IDENTITY,Vector3(x,y+.91,z))
			var p:=Vector2i(x,z)
			if not space.intersect_shape(q,1).is_empty():
				grid.set_point_solid(p,true)
				continue
			# Surface grade weight, so paved routes win over the riverbank.
			var dy:float=absf(game.world.ground_height(x+.5,z)-game.world.ground_height(x-.5,z))
			dy=maxf(dy,absf(game.world.ground_height(x,z+.5)-game.world.ground_height(x,z-.5)))
			grid.set_point_weight_scale(p,1.+dy*1.6)
	_nav=grid
	_nav_region=box
	return grid

func approach(target:Vector3,reach:=1.6)->bool:
	if target==Vector3.INF or not active():return false
	var p=game.me()
	var start:Vector3=p.global_position
	if Vector2(start.x-target.x,start.z-target.z).length()<=reach:return true
	await get_tree().physics_frame
	if not active():return false
	var grid:=grid_for(start,target)
	var from:=Vector2i(roundi(start.x),roundi(start.z))
	var to:=Vector2i(roundi(target.x),roundi(target.z))
	grid.set_point_solid(from,false)
	var path:=PackedVector2Array()
	var best:=INF
	for x in range(to.x-2,to.x+3):
		for z in range(to.y-2,to.y+3):
			var id:=Vector2i(x,z)
			if not grid.is_in_boundsv(id) or grid.is_point_solid(id):continue
			var d:=Vector2(x-target.x,z-target.z).length()
			if d>reach+.42:continue
			var candidate:=grid.get_point_path(from,id)
			var score:=candidate.size()+d*.6
			if not candidate.is_empty() and score<best:
				best=score
				path=candidate
	if path.is_empty():
		count(trouble,"Kein Fußweg zum Ziel")
		return false
	var start_t:=elapsed
	var original:Vector3=p.global_position
	Input.action_press("forward")
	if game.held(p.id)==0:Input.action_press("run")
	for i in range(1,path.size()):
		var end:=Vector3(path[i].x,game.world.ground_height(path[i].x,path[i].y),path[i].y)
		var prev:Vector3=p.global_position
		var stalled:=0.
		while active() and Vector2(end.x-p.position.x,end.z-p.position.z).length()>.48:
			if p.state!=p.WALK:
				release()
				count(trouble,"Unterwegs umgefallen")
				return false
			aim(Vector3(end.x,p.cam.global_position.y,end.z))
			var next_step:Vector3=p.position+(end-p.position).normalized()
			if game.held(p.id)!=0 or game.in_puddle(p.position) or game.in_puddle(next_step):
				Input.action_release("run")
			else:Input.action_press("run")
			await get_tree().physics_frame
			stalled+=1./60. if prev.distance_to(p.global_position)<.001 else 0.
			if prev.distance_to(p.global_position)>.08:prev=p.global_position;stalled=0.
			if stalled>1.3 or elapsed-start_t>70.:
				release()
				count(trouble,"Weg Hindernis/Timeout")
				return false
	release()
	var moved:float=p.global_position.distance_to(original)
	if moved>.5:count(actions,"Fußweg Meter",roundi(moved))
	await wait(.14)
	return active()

func target(kind:String,arg:=-1,reach:=1.65)->bool:
	var spot:=point_of(kind,arg)
	if not await approach(spot,reach):return false
	aim(spot)
	await wait(.28)
	var p=game.me()
	var got:Dictionary=p.find_target()
	var ok:bool=got.get("kind","")==kind and (arg<0 or got.get("arg",-1)==arg)
	if not ok:count(trouble,"Ziel "+kind+" verfehlt: "+str(got.get("kind","leer")))
	return ok

func tap(key:String,hold:=.10)->void:
	Input.action_press(key)
	await wait(hold)
	Input.action_release(key)
	await wait(.16)

func turn_level(level:int)->bool:
	if not await target("lever"):return false
	var initial:int=game.car.level
	for i in absi(initial-level):
		if not active():return false
		await tap("use" if initial<level else "alt")
	if game.car.level!=level:
		count(trouble,"Hebel konnte Zielstufe nicht erreichen")
		return false
	count(actions,"Hebel")
	return true

func bars(close:bool)->bool:
	if game.car.bars==close:return true
	if not await target("bars"):return false
	await tap("use")
	if game.car.bars==close:count(actions,"Bügel");return true
	count(trouble,"Bügel reagiert nicht")
	return false

func touch_guest(a:Node)->bool:
	if not await approach(a.centre(),1.35):return false
	aim(a.centre())
	await wait(.25)
	if game.me().find_target().get("code",0)!=a.code():
		count(trouble,"Gast nicht greifbar")
		return false
	await tap("use")
	return game.held(game.me().id)==a.code()

func repair_loose()->bool:
	if not game.car.still():return false
	for i in 12:
		if game.car.seat[i]!=Car.LOOSE:continue
		var seat:Vector3=point_of("swing",i)
		if not await approach(seat,1.35):return false
		aim(seat)
		await wait(.22)
		if game.me().find_target().get("kind","")!="fix":
			count(trouble,"Lockerer Sitz schlecht erreichbar")
			return false
		await tap("use",2.3)
		if game.car.seat[i]==Car.OK:
			count(actions,"Sitz repariert")
			return true
		count(trouble,"Sitzreparatur abgebrochen")
		return false
	return false

func cool()->bool:
	var p=game.me()
	var bucket=game.props[0]
	if not game.held(p.id):
		if not await approach(bucket.global_position,1.3):return false
		aim(bucket.global_position)
		await wait(.25)
		await tap("use")
	if game.held(p.id)!=bucket.code():
		count(trouble,"Eimer nicht greifbar")
		return false
	if not game.bucket_full:
		if not await target("barrel"):return false
		await tap("use")
	if not game.bucket_full:
		count(trouble,"Eimer bleibt leer")
		return false
	var motor:=Car.MOTOR+Vector3.UP*.65
	if not await approach(motor,2.1):return false
	aim(motor)
	await wait(.25)
	var heat:float=game.car.heat
	await tap("throw")
	if game.car.heat<heat-.1:count(actions,"Gekühlt")
	else:count(trouble,"Motor nicht getroffen")
	await tap("use")
	return true

func hide_ko()->bool:
	if game.lying<1 or game.held(game.me().id)!=0:return false
	var index:=-1
	for i in Car.DIXI.size():
		if game.dixi[i]<Car.DIXI_ROOM:index=i;break
	if index<0:return false
	var near:Node
	var closest:=18.
	for a in game.actors:
		if a.state!=Actor.RAG or not a.ko or not game.holders(a.code()).is_empty():continue
		var distance:float=game.me().global_position.distance_to(a.centre())
		if distance<closest:closest=distance;near=a
	if near==null:return false
	if not await touch_guest(near):return false
	var spot:=point_of("dixi",index)
	if await target("dixi",index,1.42):
		await tap("use")
		if game.held(game.me().id)==0:
			count(actions,"Gast versteckt")
			return true
	count(trouble,"Dixi beim Schleppen verfehlt")
	if game.held(game.me().id)!=0:await tap("use")
	return false

func handle_event()->bool:
	if game.events.current not in [0,1,6]:return false
	var e:int=3 if game.events.current==0 and game.names.size()==1 else [0,1,6].find(game.events.current)
	var spot:=point_of("event_action",e)
	var estimate:float=game.me().global_position.distance_to(spot)/4.3+3.
	if estimate>game.events.remaining:
		if game.events.current==0:count(trouble,"Sicherung zu weit für Restzeit")
		return false
	if await target("event_action",e,1.6):
		await tap("use")
		if game.events.current==-1:
			count(actions,"Zwischenfall gelöst")
			return true
	count(trouble,"Ereignis nicht rechtzeitig gelöst")
	return false

func run(g:Node,d:=600.,run_seed:=20261224,speed:=1.)->void:
	game=g
	duration=d
	_run_seed=run_seed
	_speed=speed
	seed(run_seed)
	# Default physics step retained. This is game-time, not sped-up physics.
	Engine.time_scale=speed
	Engine.physics_ticks_per_second=roundi(60*speed)
	Engine.max_physics_steps_per_frame=maxi(8,roundi(speed*8.))
	game.start_solo("Nachtschicht-Probe")
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	await wait(.4)
	running=true
	last_day=game.day
	load_start=elapsed
	print("NACHTPROBE BEGINN: %ds, Seed %d, x%.1f"%[duration,_run_seed,_speed])
	while elapsed<duration:
		if game.phase==game.Phase.RESULT:
			history.append({"day":game.day,"earn":game.earned,"money":game.money,"quota":game.quota,"fired":game.fired,"events":game.events.triggered,"stolen":game.stolen_today,"fines":game.event_fines_today,"ko":game.lying})
			print("  ABRECHNUNG ",history[-1])
			await wait(2.)
			game.ask("req_next",[])
			await wait(.5)
			_nav=null
			load_start=elapsed
			ride_start=-1.
			continue
		if not active():await wait(.3);continue
		if game.me().state!=game.me().WALK:
			count(trouble,"Nicht auf den Beinen")
			await wait(2.)
			continue
		if game.events.current==0:
			if await handle_event():continue
			await wait(1.)
			continue
		if game.car.jam or game.car.heat>.86:
			if await cool():continue
			await wait(1.)
			continue
		if game.car.level==0 and game.car.still():
			if game.car.bars:await bars(false)
			var n:=0
			for i in game.seats:
				if i<0 and game.guest(i)!=null and not game.guest(i).paid and not game.guest(i).ko:n+=1
			if n>=6 or (n>0 and elapsed-load_start>28.):
				if await bars(true):
					if await turn_level(3):
						rides+=1
						ride_start=elapsed
						print("  FAHRT %d, Tag %d, %.0fs, %d Gäste, Kasse %d"%[rides,game.day,elapsed,n,game.money])
				continue
			if await repair_loose():continue
			if await hide_ko():continue
			if game.events.current in [1,6] and await handle_event():continue
			await wait(1.0)
		elif game.car.level>0:
			if ride_start<0:ride_start=elapsed
			if elapsed-ride_start>=34. or game.car.heat>.78:
				if await turn_level(0):
					load_start=elapsed
					ride_start=-1.
				continue
			# Stay by the dead-man lever, rather than defeating its rule.
			await wait(.65)
		else:await wait(.35)
		if game.earned!=last_earn and game.earned%50<8:
			print("  KASSE ",game.earned," Tag ",game.day," t=",roundi(elapsed))
		last_earn=game.earned
	release()
	running=false
	print("NACHTPROBE ENDE ",roundi(elapsed),"s, Tag ",game.day," Einnahmen ",game.earned," Kasse ",game.money," Quote ",game.quota," Fahrten ",rides," Ereignisse ",game.events.triggered)
	print("NACHTPROBE Aktionen ",actions)
	print("NACHTPROBE Schwächen ",trouble)
	print("NACHTPROBE Tage ",history)
	Engine.time_scale=1.
	Engine.physics_ticks_per_second=60
	Engine.max_physics_steps_per_frame=8
