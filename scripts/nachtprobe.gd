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
var _nav_ground_ramp:=false
var _blocked:Dictionary={}
var _run_seed:=0
var _heartbeat:=0.
var completed_day:=false
var mode:="solo"
var role:=0
var wanted_crew:=1
var plan:=0
var _chaos_start_done:=false
var _chaos_gamble_done:=false
var _cart_trip_done:=false
var _last_followup_job:=-1
var _power_reported:=-1
var _last_vote_day:=-1
var _was_loading:=false

func _process(delta:float)->void:
	if running:
		elapsed+=delta
		if game.me() and game.gamble.vote_active and _last_vote_day!=game.day and not game.gamble.votes.has(game.me().id):
			# Real Host request, just like pressing N in the game. Keep the
			# balance run independent of the optional coin flip.
			_last_vote_day=game.day
			var yes:bool=plan==2 and role==1 and game.money>game.quota+100
			game.ask("req_gamble",["vote",1 if yes else 0])
			count(actions,"Münzwurf: Ja gestimmt" if yes else "Münzwurf abgelehnt")
		if elapsed>=_heartbeat+30.:
			_heartbeat=elapsed
			var visitors:Dictionary={}
			for a in game.actors:
				visitors[a.state]=int(visitors.get(a.state,0))+1
			print("  T=",roundi(elapsed)," Tag=",game.day," Stufe=",game.car.level," Kasse=",game.money," Einnahmen=",game.earned," gestohlen=",(game.stolen_today if mode!="join" else "Host")," TÜV=",(game.event_fines_today if mode!="join" else "Host")," K.O.=",game.lying," Event=",game.events.current," Hitze=",snappedf(game.car.heat,.01)," Nebenfahrt=",game.side.states.map(func(x):return x["level"])," Guide=",game.hud.tutorial_stage," Gästezustände=",visitors," Position=",game.me().global_position if game.me() else Vector3.ZERO," Aktionen=",actions)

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
	# A 2D grid cannot connect a ground cell sideways to a raised ramp
	# cell just because their X/Z centres touch. On the way TO its
	# entrance, stay on the ground layer unless already on its deck.
	var ramp_y:=lerpf(12.,13.15,clampf((start.x-41.8)/4.2,0.,1.))
	var on_ramp:=start.x>=41.8 and start.x<=46.1 and absf(start.z+50.8)<.94 and start.y>=ramp_y-.18
	var ground_ramp:=end.x>=39.5 and end.x<=42.0 and absf(end.z+50.8)<2.1 and start.y<13.0 and not on_ramp
	if _nav!=null and _nav_region.encloses(box) and _nav_ground_ramp==ground_ramp:return _nav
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
			var terrain_y:float=game.world.ground_height(x,z)
			var y:=terrain_y
			# Only the real station deck and its ramp are raised walkable
			# supports. A horizontal ray hit on some other low object is
			# not a floor: it used to mark panels and benches as walkable.
			var station:Array=game.world.data["station_bounds"]
			var deck:float=game.world.data["platform_h"]
			var raised:=false
			if x>=station[0] and x<=station[1] and z>=-52.9 and z<=-49.4:
				y=deck;raised=true
			elif x>=42 and x<station[0] and absf(z+50.8)<=1.:
				y=lerpf(12.,deck,(float(x)-41.8)/4.2);raised=true
			q.transform=Transform3D(Basis.IDENTITY,Vector3(x,y+.91,z))
			var p:=Vector2i(x,z)
			if ground_ramp and x>=42 and x<=46 and absf(z+50.8)<=1.:
				grid.set_point_solid(p,true)
				continue
			if not space.intersect_shape(q,1).is_empty():
				grid.set_point_solid(p,true)
				continue
			# Favor graded roads over the steep off-trail shortcuts found in
			# the four-day test. The actual terrain isn't flattened. Deck/ramp
			# already have known safe support above the sampled terrain.
			var gx:float=game.world.ground_height(x+.5,z)-game.world.ground_height(x-.5,z)
			var gz:float=game.world.ground_height(x,z+.5)-game.world.ground_height(x,z-.5)
			var grade:=0. if raised else Vector2(gx,gz).length()
			grid.set_point_weight_scale(p,1.+grade*2.+maxf(0.,grade-.45)*22.)
	for cell in _blocked.keys():
		if elapsed>_blocked[cell]:_blocked.erase(cell)
		elif grid.is_in_boundsv(cell):grid.set_point_solid(cell,true)
	_nav=grid
	_nav_region=box
	_nav_ground_ramp=ground_ramp
	return grid

func _choose_path(grid:AStarGrid2D,from:Vector2i,to:Vector2i,target:Vector3,reach:float)->PackedVector2Array:
	var path:=PackedVector2Array()
	if not grid.is_in_boundsv(from) or grid.is_point_solid(from):return path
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
	return path

func _live_segment_clear(start:Vector3,end:Vector3)->bool:
	var capsule:=CapsuleShape3D.new()
	capsule.radius=.31
	capsule.height=1.58
	var q:=PhysicsShapeQueryParameters3D.new()
	q.shape=capsule
	q.collision_mask=1
	q.exclude=[game.me().get_rid()]
	var space:PhysicsDirectSpaceState3D=game.me().get_world_3d().direct_space_state
	var extra:=maxf(0.,start.y-game.world.ground_height(start.x,start.z))
	for step in range(1,7):
		var p:=start.lerp(end,float(step)/6.)
		p.y=game.world.ground_height(p.x,p.z)+extra+.89
		q.transform=Transform3D(Basis.IDENTITY,p)
		if not space.intersect_shape(q,1).is_empty():return false
	return true

func approach(target:Vector3,reach:=1.6,retries:=3)->bool:
	if target==Vector3.INF or not active():return false
	var p=game.me()
	var start:Vector3=p.global_position
	if Vector2(start.x-target.x,start.z-target.z).length()<=reach:return true
	await get_tree().physics_frame
	if not active():return false
	var grid:=grid_for(start,target)
	var from:=Vector2i(roundi(start.x),roundi(start.z))
	var to:=Vector2i(roundi(target.x),roundi(target.z))
	var path:=_choose_path(grid,from,to,target,reach)
	var first_step:=1
	if path.is_empty():
		# A free continuous exit may round to a grid cell surrounded by
		# cart or crate collision. Find a genuinely reachable adjacent cell.
		var alternate_score:=INF
		for x in range(from.x-2,from.x+3):
			for z in range(from.y-2,from.y+3):
				var anchor:=Vector2i(x,z)
				if anchor==from or not grid.is_in_boundsv(anchor) or grid.is_point_solid(anchor):continue
				var distance:=Vector2(x-start.x,z-start.z).length()
				if distance>2.65 or not _live_segment_clear(start,Vector3(x,start.y,z)):continue
				var other:=_choose_path(grid,anchor,to,target,reach)
				var score:=other.size()+distance
				if not other.is_empty() and score<alternate_score:
					path=other
					first_step=0
					alternate_score=score
	if path.is_empty():
		count(trouble,"Kein Fußweg zum Ziel")
		return false
	var start_t:=elapsed
	var original:Vector3=p.global_position
	Input.action_press("forward")
	if game.held(p.id)==0:Input.action_press("run")
	for i in range(first_step,path.size()):
		var end:=Vector3(path[i].x,game.world.ground_height(path[i].x,path[i].y),path[i].y)
		var stalled:=0.
		var best_gap:=INF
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
			var gap:=Vector2(end.x-p.position.x,end.z-p.position.z).length()
			stalled+=1./60.
			if gap<best_gap-.075:
				best_gap=gap
				stalled=0.
			if stalled>2.6 or elapsed-start_t>70.:
				release()
				count(trouble,"Weg Hindernis/Timeout")
				_blocked[Vector2i(roundi(end.x),roundi(end.z))]=elapsed+28.
				_nav=null
				if int(trouble["Weg Hindernis/Timeout"])<=5:print("  WEG BLOCKIERT ",p.global_position," → ",end," Ziel ",target)
				if retries>0 and active() and elapsed-start_t<70.:
					count(actions,"Fußweg neu geplant")
					await wait(.15)
					return await approach(target,reach,retries-1)
				return false
	release()
	var moved:float=p.global_position.distance_to(original)
	if moved>.5:count(actions,"Fußweg Meter",roundi(moved))
	await wait(.14)
	return active()

func target(kind:String,arg:=-1,reach:=1.65)->bool:
	var spot:=point_of(kind,arg)
	# Take the normal stance in front of the labelled panel, rather than
	# trying to operate the buttons from underneath/behind the cabinet.
	if kind in ["bars","lever","estop"]:
		var stance:=Car.PANEL+Vector3(0,.05,1.7)
		if not await approach(stance,.72):return false
	elif not await approach(spot,reach):return false
	aim(spot)
	await wait(.28)
	var p=game.me()
	var got:Dictionary=p.find_target()
	var ok:bool=got.get("kind","")==kind and (arg<0 or got.get("arg",-1)==arg)
	if not ok and active() and p.state==p.WALK:
		# A player reads the prompt and re-aims after being bumped away. Log
		# the first missed crosshair separately instead of blindly clicking.
		count(actions,"Nachgezielt: "+kind)
		if kind in ["bars","lever","estop"] and p.cam.global_position.distance_to(spot)>2.8:
			await approach(Car.PANEL+Vector3(0,.05,1.5),.45)
		if active() and p.state==p.WALK:
			aim(spot)
			await wait(.25)
			got=p.find_target()
			ok=got.get("kind","")==kind and (arg<0 or got.get("arg",-1)==arg)
	if not ok:
		if kind=="event_action" and not game.events.active_action(arg):
			return false
		var key:="Ziel "+kind+" verfehlt: "+str(got.get("kind","leer"))
		count(trouble,key)
		if int(trouble[key])<=3:print("  ZIEL VERFEHLT ",kind," P ",p.position," Kamera ",p.cam.global_position," Spot ",spot," erkannt ",got)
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
	return await _wait_for(func()->bool:return active() and game.held(game.me().id)==a.code(),2.)

# Drive the very same held key and physical mouse motion players use.
func repair_turn(key:int)->bool:
	var p=game.me()
	var start:=elapsed
	var angle:=0.
	Input.action_press("use")
	await wait(.18)
	while active() and elapsed-start<12. and p.state in [p.WALK,p.HANG] and game.repair.turn_value(key)<.96 and game.repair._fault(key):
		angle+=4.65/60.
		p.look(Vector2.from_angle(angle)*12.)
		await get_tree().physics_frame
	Input.action_release("use")
	await wait(.38)
	return not game.repair._fault(key)

func repair_brake()->bool:
	Input.action_press("use")
	var started:=elapsed
	while active() and elapsed-started<5. and game.repair.brake_lock<3. and game.repair._fault(100):await get_tree().physics_frame
	Input.action_press("forward")
	started=elapsed
	while active() and elapsed-started<8. and game.repair._fault(100):await get_tree().physics_frame
	Input.action_release("forward");Input.action_release("use")
	await wait(.42)
	return not game.repair._fault(100)

func repair_wires()->bool:
	for wire in 3:
		if game.repair.wires[wire]>0:continue
		for pin in [wire,3+game.repair.PLUGS.find(wire)]:
			if not active():return false
			aim(point_of("repair_cable",pin))
			await wait(.32)
			var got:Dictionary=game.me().find_target()
			if got.get("kind","")!="repair_cable" or int(got.get("arg",-1))!=pin:
				aim(point_of("repair_cable",pin));await wait(.18);got=game.me().find_target()
			if got.get("kind","")!="repair_cable" or int(got.get("arg",-1))!=pin:
				count(trouble,"Kabelanschluss nicht anvisierbar");return false
			await tap("use",.12)
			await wait(.30)
	return not game.repair._fault(102)

func repair_loose()->bool:
	if not game.car.still():return false
	for i in 12:
		if game.car.seat[i]!=Car.LOOSE:continue
		var seat:Vector3=point_of("swing",i)
		if not await approach(seat,1.35):return false
		aim(seat)
		await wait(.22)
		if game.me().find_target().get("kind","")!="fix" or game.me().find_target().get("arg",-1)!=i:
			count(trouble,"Lockerer Sitz schlecht erreichbar")
			return false
		await repair_turn(i)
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
	var near:Node
	var closest:=18.
	for a in game.actors:
		if a.state!=Actor.RAG or not a.ko or not game.holders(a.code()).is_empty():continue
		var distance:float=game.me().global_position.distance_to(a.centre())
		if distance<closest:closest=distance;near=a
	if near==null:return false
	var index:=-1
	var best:=INF
	for i in Car.DIXI.size():
		if game.dixi[i]>=Car.DIXI_ROOM:continue
		var distance:float=near.centre().distance_to(point_of("dixi",i))
		if distance<best:index=i;best=distance
	if index<0:return false
	if not await touch_guest(near):return false
	var previous:int=game.dixi[index]
	if await target("dixi",index,1.42):
		await tap("use")
		if await _wait_for(func()->bool:return near.state==Actor.HIDDEN and game.dixi[index]>previous and game.held(game.me().id)==0,2.5):
			count(actions,"Gast versteckt")
			return true
	count(trouble,"Dixi beim Schleppen verfehlt")
	if game.held(game.me().id)!=0:await put_down()
	return false

func handle_event()->bool:
	var original:int=game.events.current
	if original not in [0,1,6]:return false
	if game.events.current==1 and game.lying==0:return false
	if game.events.current==6 and game.me().global_position.distance_to(game.events.ACTIONS[2])>28.:return false
	var e:int=[0,1,6].find(game.events.current)
	if game.events.current==0:
		# A human waits for the nearby emergency box instead of leaving the
		# Drehwurm for the depot when no one could reach it in time.
		var choice:Dictionary=game.events.suggested_fuse()
		if choice.is_empty() or int(choice["id"])!=game.me().id:return false
		e=int(choice["index"])
		if e==3 and not game.events.emergency_ready():
			if _power_reported!=game.events.triggered:
				_power_reported=game.events.triggered
				count(actions,"Auf nahen Notstrom gewartet")
			return false
	var spot:=point_of("event_action",e)
	var estimate:float=game.me().global_position.distance_to(spot)/4.3+3.
	if estimate>game.events.remaining:
		if game.events.current==0 and _power_reported!=game.events.triggered:
			_power_reported=game.events.triggered
			count(trouble,"Sicherung zu weit für Restzeit")
		return false
	if await target("event_action",e,1.6):
		await tap("use")
		if await _wait_for(func()->bool:return game.events.current!=original,1.5):
			count(actions,"Zwischenfall gelöst")
			return true
	if game.events.current!=original:
		count(actions,"Zwischenfall bereits vorbei")
		return true
	count(trouble,"Ereignis nicht rechtzeitig gelöst")
	return false

func _wait_for(c:Callable,seconds:float)->bool:
	var deadline:=Time.get_ticks_msec()+roundi(seconds*1000.)
	while not c.call():
		if Time.get_ticks_msec()>deadline:return false
		await wait(.2)
	return true

func recover_cart(cart:Node)->bool:
	if not active() or cart==null or game.held(game.me().id)!=0:return false
	if not (cart.tipped or cart.stuck):return true
	if not await _wait_for(func()->bool:return active() and game.me().state==game.me().WALK and game.cart_for(game.me().id)==null,6.):return false
	if not await approach(cart.global_position,2.1):return false
	aim(cart.global_position+Vector3.UP*.85)
	await wait(.23)
	var got:Dictionary=game.me().find_target()
	if got.get("kind","")!="cart_push" or got.get("arg",-1)!=cart.idx:return false
	Input.action_press("use")
	var done:=await _wait_for(func()->bool:return not active() or not (cart.stuck or cart.tipped),4.4)
	Input.action_release("use")
	if done and active():
		count(actions,"Cart freigeschoben")
		return true
	return false

func take_cart(cart:Node)->bool:
	if cart==null or cart.driver!=0:return false
	if (cart.tipped or cart.stuck) and not await recover_cart(cart):return false
	if not await approach(cart.global_position,2.15):return false
	aim(cart.global_position+Vector3.UP*.85)
	await wait(.23)
	var got:Dictionary=game.me().find_target()
	if got.get("kind","")!="cart_enter" or got.get("arg",-1)!=cart.idx:
		var basis:=Basis(Vector3.UP,cart.heading)
		for side in [-1,1]:
			var stance:Vector3=game.world.safe_ground(cart.global_position+basis*Vector3(1.7*side,0,0))
			if not await approach(stance,.7):continue
			aim(cart.global_position+Vector3.UP*.85)
			await wait(.23)
			got=game.me().find_target()
			if got.get("kind","")=="cart_enter" and got.get("arg",-1)==cart.idx:break
		if got.get("kind","")!="cart_enter" or got.get("arg",-1)!=cart.idx:
			count(trouble,"Cart-Einstieg nicht anvisierbar")
			print("  CART-ZIEL ",got," Position ",game.me().position," Cart ",cart.position)
			return false
	await tap("use")
	return await _wait_for(func()->bool:return active() and game.cart_for(game.me().id)==cart and cart.driver==game.me().id,2.5)

func drive_path(cart:Node,path:PackedVector2Array,end_index:=-1)->bool:
	if path.size()<2 or not active():return false
	var p:Vector2=Vector2(cart.position.x,cart.position.z)
	var first:=0
	var best:=INF
	for i in path.size():
		var d:=p.distance_squared_to(path[i])
		if d<best:best=d;first=i
	var last:=path.size()-1 if end_index<0 else clampi(end_index,0,path.size()-1)
	if path[0].distance_to(path[-1])<2. and p.distance_to(path[0])<4. and end_index>=0:
		first=0 if last<path.size()/2 else path.size()-1
	var step:=1 if last>=first else -1
	var k:=last if first==last else clampi(first+step,0,path.size()-1)
	var started:=elapsed
	var previous_position:Vector3=cart.global_position
	var distance_traveled:=0.
	var progress_at:=elapsed
	var prev_k:=k
	var best_gap:=INF
	var reverse_mode:=false
	var reverse_until:=0.
	var recoveries:=0
	var ok:=false
	while active() and game.cart_for(game.me().id)==cart:
		p=Vector2(cart.position.x,cart.position.z)
		while k!=last and p.distance_to(path[k])<(2.45 if cart.cargo!=0 else 3.1):k+=step
		var gap:=p.distance_to(path[k])
		if k==last and gap<1.6:
			ok=true;break
		if cart.tipped or cart.stuck:count(trouble,"Cart-Panne auf Lieferweg");break
		if k!=prev_k:
			progress_at=elapsed;prev_k=k;best_gap=gap;recoveries=0
		elif gap<best_gap-.35:
			best_gap=gap;progress_at=elapsed
		if elapsed-started>95.:
			count(trouble,"Cart steckt am Weg fest");break
		var d:=path[k]-p
		var yaw:=atan2(-d.x,-d.y)
		var forward_error:=wrapf(cart.heading-yaw,-PI,PI)
		# Back away from the loading area instead of drawing a broad U-turn
		# through the depot's crates. Shift direction when the road opens up.
		if elapsed-started<2. and absf(forward_error)>2.05:
			reverse_mode=true
			reverse_until=elapsed+1.5
		elif reverse_mode and elapsed>=reverse_until and absf(forward_error)<1.15:reverse_mode=false
		if elapsed-progress_at>6.:
			if recoveries>=2:count(trouble,"Cart steckt am Weg fest");break
			recoveries+=1
			reverse_mode=not reverse_mode
			reverse_until=elapsed+2.
			progress_at=elapsed
			count(actions,"Rangiert")
		var turn:=wrapf(cart.heading+(PI if reverse_mode else 0.)-yaw,-PI,PI)
		var steering:=(-turn if reverse_mode else turn)
		var strength:=clampf(absf(steering)*2.7,0.,1.)
		var throttle:=.34 if absf(turn)>1.15 else (.54 if absf(turn)>.55 else .82)
		if k==last:throttle=minf(throttle,clampf(gap*.14,.25,.82))
		Input.action_release("forward");Input.action_release("back")
		if reverse_mode:Input.action_press("back",minf(.86,maxf(.48,throttle)))
		else:Input.action_press("forward",throttle)
		Input.action_release("left");Input.action_release("right")
		if steering>.045:Input.action_press("right",strength)
		elif steering<-.045:Input.action_press("left",strength)
		await get_tree().physics_frame
		var step_distance:float=cart.global_position.distance_to(previous_position)
		if step_distance<5.:distance_traveled+=step_distance
		previous_position=cart.global_position
	release()
	if game.cart_for(game.me().id)==cart:
		Input.action_press("run")
		await wait(.7)
		Input.action_release("run")
		await tap("use")
		await _wait_for(func()->bool:return not active() or game.cart_for(game.me().id)==null,2.5)
	if active() and (cart.stuck or cart.tipped):await recover_cart(cart)
	count(actions,"Cart-Weg Meter",roundi(distance_traveled))
	if ok:count(actions,"Cart-Strecke geschafft")
	return ok

func _walk_lane(path:PackedVector2Array,goal:Vector3)->bool:
	if path.is_empty() or not active():return false
	var pos:Vector3=game.me().global_position
	var first:=0
	var last:=0
	var near_start:=INF
	var near_end:=INF
	for i in path.size():
		var a:=path[i].distance_to(Vector2(pos.x,pos.z))
		var b:=path[i].distance_to(Vector2(goal.x,goal.z))
		if a<near_start:near_start=a;first=i
		if b<near_end:near_end=b;last=i
	if path[0].distance_to(path[path.size()-1])<2. and Vector2(pos.x,pos.z).distance_to(path[0])<4.:
		first=0 if last<path.size()/2 else path.size()-1
	var initial:=Vector3(path[first].x,0,path[first].y)
	if not await approach(game.world.safe_ground(initial),1.25):return false
	var step:=1 if last>=first else -1
	var index:=first
	while active() and index!=last:
		var next:=clampi(index+step*4,mini(first,last),maxi(first,last))
		var q:=path[next]
		if not await _walk_segment(game.world.safe_ground(Vector3(q.x,0,q.y)),1.2):
			if not await approach(game.world.safe_ground(Vector3(q.x,0,q.y)),1.2):return false
		index=next
	count(actions,"Beschildertem Weg gefolgt")
	return active()

func _cart_to_depot()->Node:
	var nearest:Node
	var distance:=22.
	for c in game.carts:
		var d:float=c.global_position.distance_to(game.me().global_position)
		if d<distance and c.driver==0 and not c.tipped and not c.stuck:distance=d;nearest=c
	if nearest==null:return null
	if not await take_cart(nearest):
		# Retry from the open main walkway instead of the same blocked cell.
		await approach(game.world.safe_ground(Vector3(-46.5,0,6.6)),1.2)
		if not await take_cart(nearest):return null
	var route:PackedVector2Array=game.world.gelaende.routes[0]
	if not await drive_path(nearest,route):
		count(trouble,"Dienstcart erreicht Hof nicht")
		return null
	return nearest

func put_down()->bool:
	if not active() or game.held(game.me().id)==0:return true
	# With a crate in front of a panel, the same E key could otherwise
	# keep reattempting a delivery or loading operation. Look away to an
	# empty spot and use the same ordinary drop input a player would use.
	var p=game.me()
	for direction in [Vector3.UP,Vector3.DOWN,Vector3.FORWARD,Vector3.BACK]:
		aim(p.cam.global_position+direction*4.)
		await wait(.25)
		if not active():return false
		if p.find_target().get("kind","")=="carry":
			await tap("use")
			await wait(.25)
			if game.held(p.id)==0:count(actions,"Last abgestellt");return true
	count(trouble,"Gegenstand nicht abstellbar")
	return false

func _service_delivery(cart:Node)->bool:
	if game.job<0:return false
	var crate:Node=game.service_crate()
	if not crate.active:return false
	if not await approach(crate.global_position,1.4):
		if not active() or not await approach(crate.global_position,1.4):return false
	aim(crate.global_position)
	await wait(.23)
	if game.me().find_target().get("code",0)!=crate.code():
		count(trouble,"Servicekiste schlecht greifbar")
		return false
	await tap("use")
	if not await _wait_for(func()->bool:return active() and game.held(game.me().id)==crate.code(),2.5):return false
	var job:int=game.job
	if cart and await approach(cart.load_pos(),1.42):
		aim(cart.load_pos())
		await wait(.23)
		if game.me().find_target().get("kind","")=="cart_load":
			await tap("use")
			await _wait_for(func()->bool:return active() and cart.cargo==crate.code(),2.5)
			if cart.cargo==crate.code() and await take_cart(cart):
				var route:PackedVector2Array=game.world.gelaende.routes[2 if job==0 else 1]
				var goal:Vector3=game.SERVICE_POS[job]
				var best:=INF
				var endpoint:=0
				for i in route.size():
					var d:=route[i].distance_to(Vector2(goal.x,goal.z))
					if d<best:best=d;endpoint=i
				await drive_path(cart,route,endpoint)
				if cart.cargo==crate.code() and await approach(cart.load_pos(),1.5):
					aim(cart.load_pos())
					await wait(.22)
					if game.me().find_target().get("kind","")=="cart_unload":
						await tap("use")
						# E08: client saw the old load state for longer than the fixed
						# sleep, then kept the crate in front of every switch all day.
						await _wait_for(func()->bool:return active() and game.held(game.me().id)==crate.code(),2.5)
	if game.held(game.me().id)!=crate.code():
		count(trouble,"Service-Ladung verloren oder nicht erreichbar")
		return false
	if await target("deliver",job,1.5):
		await tap("use")
		await _wait_for(func()->bool:return game.job!=job,2.5)
		if game.job!=job:
			count(actions,"Service geliefert")
			return true
	count(trouble,"Servicekiste kam nicht an")
	if game.held(game.me().id)==crate.code():await put_down()
	return false

func _walk_segment(at:Vector3,reach:=.7)->bool:
	var p=game.me()
	var started:=elapsed
	var original:Vector3=p.position
	var progress_at:=elapsed
	var best_gap:=Vector2(at.x-p.position.x,at.z-p.position.z).length()
	Input.action_press("forward")
	while active() and p.state==p.WALK and Vector2(at.x-p.position.x,at.z-p.position.z).length()>reach:
		aim(Vector3(at.x,p.cam.global_position.y,at.z))
		await get_tree().physics_frame
		var gap:=Vector2(at.x-p.position.x,at.z-p.position.z).length()
		if gap<best_gap-.075:best_gap=gap;progress_at=elapsed
		if elapsed-progress_at>2.8 or elapsed-started>12.:
			release()
			count(trouble,"Rampenabschnitt blockiert")
			print("  RAMPE BLOCKIERT ",p.global_position," → ",at)
			_nav=null
			return false
	release()
	if p.position.distance_to(original)>.5:count(actions,"Fußweg Meter",roundi(p.position.distance_to(original)))
	return active() and p.state==p.WALK

func _side_target(kind:String,i:int)->bool:
	if i==1:
		# Enter the elevated platform through its real ramp, not across the railing.
		if game.me().global_position.y<13.0:
			var here:Vector3=game.me().global_position
			# A player standing BELOW the middle of the ramp cannot step
			# sideways onto its raised deck. Follow the actual open end;
			# the 1m terrain grid otherwise rounds onto the upper ramp.
			if here.x>42.0 and here.x<46.1 and absf(here.z+50.8)>1.02 and absf(here.z+50.8)<2.4 and here.y<12.50:
				var west:=Vector3(40.65,12.,here.z)
				if not await _walk_segment(west,.4) and not await approach(west,.55):return false
				count(actions,"Um Rampenkante gelaufen")
			if not await approach(Vector3(41.3,12,-50.8),.75):return false
			# Cross the crest before walking along the platform; the first
			# close horizontal position can still be lower down the sloped ramp.
			if not await _walk_segment(Vector3(47.2,13.15,-50.8),.42):return false
			if game.me().global_position.y<12.9:return false
		var point:=point_of(kind,i)
		var walk_x:=48.1 if kind=="side_repair" else 58.15
		if not await _walk_segment(Vector3(walk_x,13.15,-50.65),.75):return false
		aim(point)
		await wait(.30)
		var got:Dictionary=game.me().find_target()
		if got.get("kind","")==kind and got.get("arg",-1)==i:return true
		count(trouble,"Hilde-Pult nicht anvisierbar")
		return false
	if kind=="side_repair" and i==0:
		if await approach(game.side.REPAIRS[0]+Vector3(0,.05,1.15),.40):
			aim(point_of(kind,i));await wait(.25)
			var got:Dictionary=game.me().find_target()
			if got.get("kind","")==kind and got.get("arg",-1)==i:return true
	if await target(kind,i):return true
	await wait(.55)
	return false

func planned_ride()->int:
	if plan==2:return [0,2,1][role-1]
	if plan==0:return [2,0,1][role-1]
	# Service destination rotates by actual shift. Let the delivery driver
	# operate the ride he has just reached; other employees cover the rest.
	var first:int=[2,1,0][(maxi(game.day,1)-1)%3]
	var assignments:Array[int]=[first]
	for i in [0,1,2]:
		if i!=first:assignments.append(i)
	return assignments[role-1]

func buy_existing_upgrade(item:String)->bool:
	if game.up.get(item,false) or game.money<int(game.SHOP[item]["cost"])+60:return false
	if not await target("buy_"+item,-1,1.65):return false
	await tap("use")
	await wait(.35)
	if game.up.get(item,false):count(actions,"Gekauft: "+item);return true
	count(trouble,"Kauf nicht übernommen: "+item)
	return false

func travel_to_side(i:int)->bool:
	match i:
		0:
			var trail:PackedVector2Array=game.world.gelaende._smooth(game.world.gelaende.PATHS[2])
			return await _walk_lane(trail,Vector3(62,-2,-5))
		1:return await _walk_lane(game.world.gelaende.routes[1],Vector3(41.8,12,-50.8))
		_:return await _walk_lane(game.world.gelaende.routes[2],game.SERVICE_POS[0])

func nearest_available_to_fuse()->bool:
	var choice:Dictionary=game.events.suggested_fuse()
	return game.me()!=null and int(choice.get("id",0))==game.me().id

func _try_friend_input()->void:
	var host=game.players.get(1)
	if host==null:return
	if not await approach(host.global_position,1.35):return
	aim(host.global_position+Vector3.UP)
	await wait(.25)
	if game.me().find_target().get("kind","")=="friend":
		await tap("use")
		if await _wait_for(func()->bool:return active() and game.me().highfive_t>0.,2.):count(actions,"Abgeklatscht")
	await wait(1.15)
	if not active() or host.state!=host.WALK or game.tape<1:return
	if not await approach(host.global_position,1.35):return
	aim(host.global_position+Vector3.UP)
	await wait(.25)
	if game.me().find_target().get("kind","")=="friend":
		await tap("friend_tape")
		if await _wait_for(func()->bool:return game.friend_tape.has(1),2.):count(actions,"Mitspieler getapet")
		else:count(trouble,"Quatschprobe: Tape nicht bestätigt")
	await wait(2.15)
	if not active() or host.state!=host.WALK or game.friend_tape.has(1) or game.held(game.me().id)!=0:return
	if not await approach(host.global_position,1.35):return
	aim(host.global_position+Vector3.UP)
	await wait(.25)
	if game.me().find_target().get("kind","")=="friend":
		await tap("alt")
		if await _wait_for(func()->bool:return game.held(game.me().id)==1,2.):
			count(actions,"Mitspieler getragen")
			await _wait_for(func()->bool:return game.held(game.me().id)==0,3.)
			if game.held(game.me().id)!=0:await put_down()
		else:count(trouble,"Quatschprobe: Mittragen nicht bestätigt")

func _try_fictional_smoke()->void:
	if not active():return
	var id:int=game.me().id
	var pack=game.smoke.pack_prop()
	if not pack.active or not await approach(pack.global_position,1.25):return
	aim(pack.global_position)
	await wait(.25)
	if game.me().find_target().get("code",0)!=pack.code():return
	await tap("use")
	if not await _wait_for(func()->bool:return game.held(id)==pack.code(),2.):return
	await tap("alt")
	if not await _wait_for(func()->bool:return game.prop(game.held(id))!=null and game.prop(game.held(id)).kind=="kippe",2.):
		await put_down();return
	var code:int=game.held(id)
	await tap("alt")
	if await _wait_for(func()->bool:return game.smoke.lit.has(code),2.):
		await tap("alt")
		if await _wait_for(func()->bool:return game.smoke.calm.has(id),2.):count(actions,"Fiktive Rauchpause")
	# Ordinary game input in the open plaza, away from fuel or stall props.
	aim(game.me().cam.global_position+Vector3(0,0,4))
	await wait(.25)
	await tap("smoke_flick")
	if await _wait_for(func()->bool:return game.held(id)==0,2.):count(actions,"Kippe weggeschnippt")
	if game.held(id)!=0:await put_down()

func _chaos_casino()->void:
	# This is the game's fictional shared money. Only one 10-euro test
	# stake per machine, when there's real earned cash in the game.
	var id:int=game.me().id
	if game.money<game.quota*.8 or game.gamble.loss_remaining()<10:return
	# Ordinary stance in front of the visible cabinet, not its back wall.
	var slot_at:Vector3=game.world.safe_ground(game.gamble.slot.to_global(Vector3(0,0,1.35)),.03)
	if await approach(slot_at,.65) and await target("gamble_slot",0,1.4):
		await tap("use")
		if await _wait_for(func()->bool:return game.gamble.slot_owner==id,1.5):
			count(actions,"Fiktiver Automaten-Einsatz10")
			if game.gamble.slot_jammed and await target("gamble_hit",0,1.4):
				await tap("use")
			await _wait_for(func()->bool:return game.gamble.slot_owner==0,6.)
			print("  FIKTIVER AUTOMAT ",game.gamble.slot_last," Nettoverlust ",game.gamble.net_loss)
	var shell_at:Vector3=game.world.safe_ground(game.gamble.table.to_global(Vector3(0,0,1.4)),.03)
	if active() and game.gamble.loss_remaining()>=10 and await approach(shell_at,.65) and await target("gamble_shell_start",0,1.5):
		await tap("use")
		if await _wait_for(func()->bool:return game.gamble.shell_owner==id and game.gamble.shell_phase==2,7.):
			# Choose a cup as an ordinary player, not from hidden host state.
			if await target("gamble_shell_pick",1,1.5):
				await tap("use")
				if await _wait_for(func()->bool:return game.gamble.shell_phase==3,3.):
					count(actions,"Fiktives Hütchenspiel10")
					if game.gamble.shell_refund>0. and await target("gamble_shell_shove",0,1.5):await tap("shove")
					print("  FIKTIVE HÜTCHEN ",game.gamble.shell_last," Nettoverlust ",game.gamble.net_loss)
	await wait(.4)

func _side_shift(i:int)->void:
	var s:Dictionary=game.side.states[i]
	if plan==2 and role==1 and not _chaos_start_done:
		_chaos_start_done=true
		await _try_friend_input()
		await _try_fictional_smoke()
		return
	if plan==2 and role==1 and not _cart_trip_done:
		_cart_trip_done=true
		var c=await _cart_to_depot()
		if c and await take_cart(c):
			var route:PackedVector2Array=game.world.gelaende.routes[1]
			var goal:Vector3=game.side.CONTROLS[0]
			var best:=INF;var endpoint:=0
			for j in route.size():
				var d:=route[j].distance_to(Vector2(goal.x,goal.z))
				if d<best:best=d;endpoint=j
			await drive_path(c,route,endpoint)
		else:
			if c==null:await _walk_lane(game.world.gelaende.routes[0],Vector3(7,0,-32))
			await travel_to_side(0)
		return
	if plan==2 and role==1 and not _chaos_gamble_done and game.money>=game.quota*.8 and game.time_left>25. and not s["fault"]:
		_chaos_gamble_done=true
		await _chaos_casino()
		return
	if game.held(game.me().id)==game.service_crate().code() and _cart_trip_done:
		# Don't stay blocked at the controls indefinitely after a failed job.
		# This is a genuine ordinary-player recovery, not a free delivery.
		if game.job>=0 and game.me().global_position.distance_to(game.SERVICE_POS[game.job])<8.:
			if await target("deliver",game.job,1.5):await tap("use")
		if game.held(game.me().id)!=0:await put_down()
	if game.world.power<.2:
		if (plan==0 and role==1) or (plan>0 and nearest_available_to_fuse()):await handle_event()
		await wait(.8)
		return
	if role==1 and not _cart_trip_done:
		_cart_trip_done=true
		var cart=await _cart_to_depot()
		if cart==null and active():
			await _walk_lane(game.world.gelaende.routes[0],Vector3(7,0,-32))
		if active():
			if plan>0 and game.day>=2:
				if not game.up.get("fett",false):await buy_existing_upgrade("fett")
				elif game.day>=3 and not game.up.get("gurte",false):await buy_existing_upgrade("gurte")
			var delivered:bool=await _service_delivery(cart)
			if not delivered and active():
				if plan>0:await travel_to_side(i)
				elif game.me().global_position.distance_to(game.SERVICE_POS[0])>20.:await _walk_lane(game.world.gelaende.routes[2],game.SERVICE_POS[0])
		return
	# A courier returning near the Hof during another task can pick up the
	# next real crate. Keep one attempt per contract, don't sacrifice an
	# entire ride to blindly chase a cross-map delivery.
	if role==1 and _cart_trip_done and game.job>=0 and game.jobs_done>0 and game.jobs_done!=_last_followup_job and game.time_left>95.:
		var crate:Node=game.service_crate()
		if crate.active and game.holders(crate.code()).is_empty() and not game.cart_for_cargo(crate.code()) and game.me().position.distance_to(crate.global_position)<16.:
			_last_followup_job=game.jobs_done
			var depot_cart:Node=null
			for c in game.carts:
				if not c.driver and not c.tipped and c.cargo==0 and c.position.distance_to(crate.global_position)<14.:
					depot_cart=c
					break
			if await _service_delivery(depot_cart):count(actions,"Hof-Folgeauftrag geliefert")
			return
	if plan>0 and role>1 and not _cart_trip_done:
		_cart_trip_done=true
		if await _walk_lane(game.world.gelaende.routes[0],Vector3(7,0,-32)):
			await travel_to_side(i)
		return
	if role==2 and not _cart_trip_done:
		_cart_trip_done=true
		if await _walk_lane(game.world.gelaende.routes[0],Vector3(7,0,-32)):
			var trail:PackedVector2Array=game.world.gelaende._smooth(game.world.gelaende.PATHS[2])
			await _walk_lane(trail,Vector3(62,-2,-5))
		return
	if role==3 and not _cart_trip_done:
		_cart_trip_done=true
		if await _walk_lane(game.world.gelaende.routes[0],Vector3(7,0,-32)):
			await _walk_lane(game.world.gelaende.routes[1],Vector3(41.8,12,-50.8))
		return
	if s["fault"]:
		if i==2 and s["repair"]==0:
			if await _side_target("side_control",i):await tap("alt")
			return
		if s["repair"]==2:
			if await _side_target("side_control",i):
				await tap("use")
				await wait(.30)
				if not game.side.states[i]["fault"]:count(actions,"Nebenfahrt repariert")
			return
		if i==1 and s["repair"]==0 and game.held(game.me().id)!=game.side.part(i).code():
			var part:Node=game.side.part(i)
			# Fault metadata travels reliably; the actual falling prop follows
			# in the normal world frame. A brief gap isn't a lost chain.
			if not part.active:
				if not await _wait_for(func()->bool:return part.active or not game.side.states[i]["fault"] or int(game.side.states[i]["repair"])!=0,2.0):
					count(trouble,"Kettenteil fehlt länger als 2s")
					return
				if not part.active:return
				count(actions,"Kette im nächsten Weltzustand angekommen")
			if not await approach(part.global_position,1.35):return
			aim(part.global_position);await wait(.22)
			if game.me().find_target().get("code",0)==part.code():await tap("use")
			else:count(trouble,"Kettenteil nicht greifbar")
			return
		if i==2:
			# Station approach first; then actual coloured sockets, not RPC shortcuts.
			if await approach(game.side.REPAIRS[2]+Vector3(0,.05,1.38),.48):
				if await repair_wires():count(actions,"Kabel gesteckt")
			return
		if await _side_target("side_repair",i):
			if i==1:
				if await repair_turn(101):count(actions,"Kette gespannt")
			elif await repair_brake():count(actions,"Bremse gelöst")
			await wait(.3)
		return
	if s["check_ready"] and game.time_left>12.:
		if await _side_target("side_repair",i):
			await tap("use")
			if await _wait_for(func()->bool:return not game.side.states[i]["check_ready"],2.):
				count(actions,"Kontrollgang erledigt")
		return
	if int(s["level"])==0:
		if await _side_target("side_control",i):
			await tap("use");await wait(.35)
			if int(game.side.states[i]["level"])>0:count(actions,"Nebenfahrt gestartet")
		return
	if plan>0 and int(s["level"])==1 and game.up.get("fett",false) and float(s["wear"])<.20:
		if await _side_target("side_control",i):await tap("use")
		return
	if int(s["level"])==1 and game.time_left<100. and game.money<game.quota*.8:
		if await _side_target("side_control",i):await tap("use")
		return
	await wait(1.1)

static func ready_to_start(n:int,waiting:int,loading:float,left:float)->bool:
	return n>=8 or (n>=5 and loading>24.) or (n>=3 and waiting==0 and loading>18.) or (n>0 and left<42.)

func run(g:Node,d:=600.,run_seed:=20261224,speed:=1.,run_mode:="solo",run_role:=0,crew:=1,stop_after_day:=false,max_days:=0,run_plan:=0)->void:
	game=g
	plan=run_plan
	duration=d
	mode=run_mode
	role=run_role
	wanted_crew=crew
	game.quiet=false
	_run_seed=run_seed
	_speed=speed
	seed(run_seed)
	# Default physics step retained. This is game-time, not sped-up physics.
	Engine.time_scale=speed
	Engine.physics_ticks_per_second=roundi(60*speed)
	Engine.max_physics_steps_per_frame=maxi(8,roundi(speed*8.))
	if mode=="host":
		if not game.start_host("Nacht-Koop-Host"):
			count(trouble,"Hoststart fehlgeschlagen");return
	elif mode=="join":game.start_join("Nacht-Koop-%d"%role,"127.0.0.1")
	else:game.start_solo("Nachtschicht-Probe")
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	if mode!="solo":
		if not await _wait_for(func()->bool:return game.me()!=null and game.names.size()>=wanted_crew,65.):
			count(trouble,"Koop-Verbindung nicht vollständig")
			print("NACHTPROBE KOOP BLOCKIERT ",game.names)
			return
	await wait(.4)
	running=true
	last_day=game.day
	load_start=elapsed
	print("NACHTPROBE BEGINN: %ds, Seed %d, x%.1f, %s Rolle %d, Crew %d"%[duration,_run_seed,_speed,mode,role,game.names.size()])
	if plan==2 and role==0:
		var until_t:=elapsed+12.
		while active() and elapsed<until_t:
			if game.friend_tape.has(game.me().id):
				await wait(.65)
				await tap("friend_tape")
				if not game.friend_tape.has(game.me().id):count(actions,"Tape selbst gelöst")
			if game.me().friend_carry_t>0. and not game.holders(game.me().id).is_empty():
				await wait(.8)
				await tap("jump")
				if game.holders(game.me().id).is_empty():count(actions,"Mittragen selbst beendet")
			await wait(.2)
	while elapsed<duration:
		if game.phase==game.Phase.RESULT:
			completed_day=true
			# _state can arrive just before the reliable result RPC. Wait for
			# the actual receipt instead of logging host-only counters as 0.
			if not await _wait_for(func()->bool:return int(game.last_result.get("day",-1))==game.day,3.):
				count(trouble,"Autoritative Abrechnung fehlt")
				break
			var receipt:Dictionary=game.last_result
			var sum:=0
			var lost:=0
			var fines:=0
			var spent:=0
			for row in receipt["lines"]:
				if row[1]==null:continue
				var amount:=int(row[1])
				sum+=amount
				var label:=str(row[0])
				if label.begins_with("Geklautes Geld"):lost=-amount
				elif label.begins_with("TÜV ("):fines=-amount
				elif label.begins_with("Einkäufe"):spent=-amount
			var balanced:bool=sum==int(receipt["money"]) and game.money==int(receipt["money"]) and game.fired==(not bool(receipt["good"]))
			if not balanced:count(trouble,"Abrechnung rechnerisch falsch")
			history.append({"day":game.day,"earn":game.earned,"money":int(receipt["money"]),"quota":game.quota,"fired":not bool(receipt["good"]),"events":game.events.triggered,"stolen":lost,"fines":fines,"ko":game.lying,
				"service":game.service_paid,"side":game.side.states.map(func(x):return x["total"]),"crew":game.crew_peak if mode=="host" else game.names.size(),"crew_at_result":game.names.size(),"gamble_loss":game.gamble.net_loss,"coin":game.gamble.coin_net,"upgrades":game.up.duplicate(),"spent":spent,"receipt_hash":JSON.stringify(receipt).sha256_text(),"receipt_balance_ok":balanced})
			print("  ABRECHNUNG ",history[-1])
			await wait(4. if mode=="host" else 2.5)
			if stop_after_day or (max_days>0 and (history.size()>=max_days or game.fired)):break
			var previous_day:int=game.day
			if mode=="join":
				if not await _wait_for(func()->bool:return game.phase==game.Phase.WORK and game.day!=previous_day,35.):
					count(trouble,"Nächste Schicht nicht angekommen")
					break
			else:
				await wait(2.)
				game.ask("req_next",[])
				await wait(.5)
			_nav=null
			_blocked.clear()
			_cart_trip_done=false
			_last_followup_job=-1
			_chaos_start_done=false
			_chaos_gamble_done=false
			_was_loading=false
			load_start=elapsed
			ride_start=-1.
			continue
		if not active():await wait(.3);continue
		if game.me().state!=game.me().WALK:
			count(trouble,"Nicht auf den Beinen")
			await wait(2.)
			continue
		if role>0:
			await _side_shift(planned_ride())
			continue
		if game.events.current==0:
			if (mode=="solo" or game.events.emergency_ready() or (plan>0 and nearest_available_to_fuse())) and await handle_event():continue
			await wait(1.)
			continue
		if game.car.jam or game.car.heat>.86:
			if await cool():continue
			await wait(1.)
			continue
		if game.car.level==0 and game.car.still():
			if game.car.bars:
				if not await bars(false):await wait(.35);continue
				_was_loading=false
			if not _was_loading:
				_was_loading=true
				load_start=elapsed
			var n:=0
			var waiting:=0
			for i in game.seats:
				if i<0 and game.guest(i)!=null and not game.guest(i).paid and not game.guest(i).ko:n+=1
			for guest in game.actors:
				if guest.state in [Actor.QUEUE,Actor.BOARD]:waiting+=1
			# Don't close the bars on one guest while a whole queue is boarding.
			# A human waits for a reasonable load; taking one is only a last-minute choice.
			if ready_to_start(n,waiting,elapsed-load_start,game.time_left):
				if await bars(true):
					if await turn_level(3):
						rides+=1
						_was_loading=false
						ride_start=elapsed
						print("  FAHRT %d, Tag %d, %.0fs, %d Gäste, Kasse %d"%[rides,game.day,elapsed,n,game.money])
				continue
			if await repair_loose():continue
			if await hide_ko():continue
			if game.events.current in [1,6] and await handle_event():continue
			await wait(1.0)
		elif game.car.level>0:
			_was_loading=false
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
	print("NACHTPROBE ENDE ",roundi(elapsed),"s, Modus ",mode," Rolle ",role," vollständig=",completed_day," Tag ",game.day," Einnahmen ",game.earned," Kasse ",game.money," Quote ",game.quota," Fahrten ",rides," Ereignisse ",game.events.triggered)
	print("NACHTPROBE Aktionen ",actions)
	print("NACHTPROBE Schwächen ",trouble)
	print("NACHTPROBE Tage ",history)
	Engine.time_scale=1.
	Engine.physics_ticks_per_second=60
	Engine.max_physics_steps_per_frame=8
