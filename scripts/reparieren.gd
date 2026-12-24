extends Node3D
## Reparaturen: Host entscheidet. Clients liefern begrenzte Eingabeimpulse;
## räumliche Animationen werden aus demselben Zustand dargestellt.
const Car:=preload("res://scripts/carousel.gd")
const Side:=preload("res://scripts/nebenfahrten.gd")
const Player:=preload("res://scripts/player.gd")
const Actor:=preload("res://scripts/actor.gd")
const SIDE_BASE:=100
const MOTOR:=103
const STOCK_KINDS:=["wurst","kaugummi","dixituer"]
const STOCK_POS:=[Vector3(-27.9,.35,4.),Vector3(-44.9,.35,1.9),Vector3(-62.25,.4,-8.25)]
const PATCH_NAMES:=["","TAPE","WURST","KAUGUMMI","DIXI-TÜR","LOCKER"]
const PATCH_TIME:=[0.,60.,18.,30.,48.,16.]
const COLORS:=[Color("e35b4e"),Color("f1d452"),Color("52aaf0")]
const PLUGS:=[2,0,1]
var game:Node
var world:Node
var progress:Dictionary={}
var sessions:Dictionary={}
var patch:=PackedInt32Array()
var side_patch:Dictionary={}
var grips:Dictionary={}
var grip_pressed:Dictionary={}
var braces:Dictionary={}
var helpers:Dictionary={}
var brake_lock:=0.
var wires:=PackedInt32Array([0,0,0])
var selected_wire:Dictionary={}
var _wire_since:Dictionary={}
var clock_s:=0.
var _sync_t:=0.
var _dirty:=false
var _hit:Dictionary={}
var _stock_t:Dictionary={}
var screw_code:=0
var screw_live:=0.
var screw_old:=Vector3.ZERO
var lever:Node3D
var wheel:Node3D
var tension:Node3D
var cable_root:Node3D
var cable_visuals:Array[Node3D]=[]
var cable_plugs:Array[Node3D]=[]
var side_patch_models:Array[Array]=[]
var cable_label:Label3D
var brake_label:Label3D
var chain_label:Label3D

func setup(g:Node)->void:
	game=g
	world=g.world
	patch.resize(Car.SEATS)
	_build_side()

func reset()->void:
	progress.clear();sessions.clear();patch.fill(0);side_patch.clear();grips.clear();grip_pressed.clear();braces.clear();helpers.clear();selected_wire.clear();_wire_since.clear();wires.fill(0);brake_lock=0.;clock_s=0.;_sync_t=0.;_dirty=false;_hit.clear();_stock_t.clear();screw_live=0.

func start_day()->void:
	for k in STOCK_KINDS.size():_spawn_stock(k)

func _stock(k:int)->Node:return game.props[23+k]
func _spawn_stock(k:int)->void:
	_stock(k).appear(Transform3D(Basis.IDENTITY,world.safe_ground(STOCK_POS[k],.38)))

func state_pack()->Dictionary:
	return {"progress":progress,"patch":patch,"side_patch":side_patch,"grips":grips,"braces":braces,"helpers":helpers,"brake":brake_lock,"wires":wires,"selected":selected_wire,"sessions":sessions}
func state_unpack(d:Dictionary)->void:
	if d.is_empty():return
	progress=d.get("progress",{});patch=d.get("patch",patch);side_patch=d.get("side_patch",{});grips=d.get("grips",{});braces=d.get("braces",{});helpers=d.get("helpers",{});brake_lock=float(d.get("brake",0.));wires=d.get("wires",wires);selected_wire=d.get("selected",{});sessions=d.get("sessions",{})

func _pos(k:int)->Vector3:
	if k==MOTOR:return Car.MOTOR+Vector3.UP*.7
	if k>=SIDE_BASE and k<SIDE_BASE+3:return Side.REPAIRS[k-SIDE_BASE]+Vector3.UP*.8
	if k>=0 and k<Car.SEATS:return game.car.seat_pos(k)
	return Vector3.INF
func _near(id:int,k:int,allow_control:=false)->bool:
	if not game.players.has(id) or game.cart_for(id)!=null:return false
	var p:Node=game.players[id]
	if p.state==Player.RAG:return false
	if k>=0 and k<Car.SEATS and game.hang_of(id)==k:return true
	if p.state!=Player.WALK or game.hang_of(id)>=0 or game.seat_of(id)>=0:return false
	var d:float=p.global_position.distance_to(_pos(k))
	if allow_control and k>=SIDE_BASE and k<SIDE_BASE+3:d=minf(d,p.global_position.distance_to(Side.CONTROLS[k-SIDE_BASE]+Vector3.UP*.8))
	if k==MOTOR and allow_control:d=minf(d,p.global_position.distance_to(Car.PANEL+Vector3.UP*.8))
	return d<3.35
func _fault(k:int)->bool:
	if k>=0 and k<Car.SEATS:return game.car.seat[k]==Car.LOOSE
	if k>=SIDE_BASE and k<SIDE_BASE+3:return game.side.states[k-SIDE_BASE]["fault"] and game.side.states[k-SIDE_BASE]["repair"]!=2
	return false
func _crew(k:int)->int:
	var count:=0
	for s in sessions.values():
		if s["key"]==k:count+=1
	return count
func has_session(id:int,k:int)->bool:return sessions.has(id) and sessions[id]["key"]==k
func turn_value(k:int)->float:return float(progress.get(k,0.))
func adjective(k:int)->String:
	var p:=turn_value(k)
	return "ZU FEST!" if p>1.10 else ("KNARZT · LOSLASSEN!" if p>=.92 else "FESTDREHEN")

func begin(id:int,k:int)->void:
	if not _near(id,k) or not _fault(k) or k==102:return
	if game.held(id)!=0:
		if k==101 and game.held(id)==game.side.part(1).code() and game.side.states[1]["repair"]==0:
			game.holds.erase(id);game.side.part(1).put_away();game.side.states[1]["repair"]=1
			game.effect("kettenklang",_pos(k));game.push()
		else:return
	if k==101 and game.side.states[1]["repair"]==0:return
	if sessions.has(id):return
	if not progress.has(k):progress[k]=0.
	sessions[id]={"key":k,"last":clock_s,"pulse":clock_s-.15,"push":false,"sound":0.}
	_dirty=true

func pulse(id:int,k:int,turn:float,pushing:bool)->void:
	if not _near(id,k) or not _fault(k) or game.held(id)!=0 or not is_finite(turn) or absf(turn)>4.:return
	if not has_session(id,k):return
	var s:Dictionary=sessions[id]
	var dt:float=clock_s-float(s["pulse"])
	if dt<.065:return
	var first_push:bool=pushing and not s["push"]
	s["pulse"]=clock_s;s["last"]=clock_s;s["push"]=pushing
	var step:=clampf(dt,0.,.24)
	if k==100:
		# Solo wedges lever after a pull; with a second worker the wheel moves faster.
		if not pushing:
			if brake_lock<3.:brake_lock=minf(3.,brake_lock+step*1.35)
			if brake_lock>=3.:brake_lock=10.
		else:
			var assisted:=false
			for other in sessions:
				if other!=id and sessions[other]["key"]==k and not sessions[other]["push"] and clock_s-sessions[other]["last"]<.38:assisted=true
			if assisted or brake_lock>=3.:
				var boost:float=.15 if first_push and game.players[id].pace_now>1.8 else 0.
				progress[k]=minf(1.,turn_value(k)+step*(.29 if assisted else .20)+boost)
			if turn_value(k)>=1.:_finish(k,id);return
	else:
		var amount:float=clampf(turn,-step*4.9,step*4.9)
		var calm:float=(1.25 if game.smoke.is_calm(id) else 1.)*(1.15 if braced(k) else 1.)
		progress[k]=clampf(turn_value(k)+amount/(TAU*4.5)*calm,0.,1.4)
		if progress[k]>=1.24:_break(k,id);return
	if clock_s-float(s["sound"])>.42:
		s["sound"]=clock_s
		if k==100 or absf(turn)>.035:game.effect("creak" if turn_value(k)>=.88 else "ratchet",_pos(k))
	_dirty=true

func end(id:int,k:int)->void:
	if not has_session(id,k):return
	sessions.erase(id)
	if not _near(id,k) or not _fault(k) or game.held(id)!=0 or k==100 or _crew(k)>0:_dirty=true;return
	var p:=turn_value(k)
	if p>=.92 and p<=1.12:_finish(k,id)
	elif p>1.12:_break(k,id)
	elif p>=.24:
		if k<Car.SEATS:apply_patch(k,5,id)
		else:game.say_to(id,"Kette noch lose. Weiter spannen!");_dirty=true
	else:_dirty=true
func _clear_sessions(k:int)->void:
	for id in sessions.keys():
		if sessions[id]["key"]==k:sessions.erase(id)
	progress.erase(k)
func _finish(k:int,id:int)->void:
	_clear_sessions(k)
	if k<Car.SEATS:
		game.car.seat[k]=Car.OK;game.car.tear[k]=0.;patch[k]=0
	else:
		game.side.states[k-SIDE_BASE]["repair"]=2
		if k==100:brake_lock=0.
		if k==102:game.side.states[2]["reverse"]=false;game.side.states[2]["reverse_t"]=0.
	game.stat(id,"repariert");game.effect("tight",_pos(k));game.push()
func _break(k:int,id:int)->void:
	_clear_sessions(k);game.effect("snap",_pos(k))
	if k<Car.SEATS:
		game.car.tear[k]=maxf(game.car.tear[k],.55);game.car.seat[k]=Car.LOOSE;patch[k]=0
		var bolt:Node=game.props[26]
		game._let_go_of(bolt.code())
		var at:Vector3=_pos(k)+Vector3.UP*.15
		var direction:Vector3=game.car.swings[k].global_basis.x
		bolt.appear(Transform3D(Basis.IDENTITY,at),direction*6.0+Vector3.UP*2.7)
		screw_live=1.8;screw_old=at;screw_code=bolt.code();game.say_to(id,"KNACK. Schraube weg!")
	else:
		var part:Node=game.side.part(1)
		part.appear(Transform3D(Basis.IDENTITY,_pos(k)+Vector3(.7,.15,.25)),Vector3(1.6,2.,1.6))
		game.side.states[1]["repair"]=0;game.say_to(id,"Kette schnalzt zurück!")
	game.push()
func apply_patch(k:int,kind:int,id:int)->void:
	if not _fault(k) or kind<1 or kind>5:return
	_clear_sessions(k)
	if k<Car.SEATS:
		game.car.seat[k]=Car.TAPED;game.car.tape_t[k]=PATCH_TIME[kind];patch[k]=kind;game.car.tear[k]=0.
	else:
		var i:=k-SIDE_BASE
		if i==1 and game.side.part(i).active:game._let_go_of(game.side.part(i).code());game.side.part(i).put_away()
		game.side.states[i]["repair"]=2;side_patch[k]=[kind,PATCH_TIME[kind]]
	game.stat(id,"repariert");game.effect("tape" if kind==1 else "slap",_pos(k));game.say_to(id,PATCH_NAMES[kind]+" hält. Vielleicht.");game.push()
func has_stock(code:int)->bool:
	for i in STOCK_KINDS.size():
		if _stock(i).code()==code:return true
	return false
func patch_with_item(id:int,k:int)->void:
	if not _near(id,k) or not _fault(k):return
	for i in STOCK_KINDS.size():
		if game.held(id)==_stock(i).code():
			game.holds.erase(id);_stock(i).put_away();_stock_t[i]=35.+float(i)*12.;apply_patch(k,i+2,id);return
func _drop_patch_item(k:int,kind:int)->void:
	if kind<2 or kind>4:return
	var item:Node=_stock(kind-2)
	if item.active:return
	var velocity:=Vector3(.65,1.3,1.2)
	if k<Car.SEATS:velocity+=game.car.seat_velocity(k)*.68
	item.appear(Transform3D(Basis.IDENTITY,_pos(k)+Vector3.UP*.15),velocity)
	_stock_t.erase(kind-2)
	if kind==4:
		# Heavy improvised plate falls off as a real prop, can clip someone.
		screw_live=1.6;screw_old=item.global_position;screw_code=item.code()
func patch_failed(k:int,kind:int)->void:
	patch[k]=0
	_drop_patch_item(k,kind)
	if kind==2:game.car.tear[k]=.15
	elif kind==3:game.car.tear[k]=.52
	elif kind==4:game.car.tear[k]=.40
	game.effect(["clack","tape_riss","splash","snap","thud","clack"][clampi(kind,0,5)],_pos(k));game.push()
func braced(k:int)->bool:
	for a in braces.values():
		if a[0]==k:return true
	return false
func brace(id:int,k:int)->void:
	if _near(id,k) and _fault(k) and game.held(id)==0:braces[id]=[k,clock_s+.42];_dirty=true
func grip(id:int,held:bool)->void:
	if game.hang_of(id)>=0:grip_pressed[id]=clock_s+.35 if held else 0.
func hang_start(id:int,previous:int)->void:
	if previous<0:grips[id]=1.;grip_pressed[id]=clock_s+.85
	else:grips[id]=maxf(.0,float(grips.get(id,1.))-.06)
func help(id:int,other:int)->void:
	if id==other or not game.players.has(other) or game.hang_of(other)<0 or not game.players.has(id) or game.held(id)!=0:return
	var p:Node=game.players[id]
	if game.cart_for(id)!=null or (p.state!=Player.WALK and game.hang_of(id)<0):return
	var legs:Vector3=game.hang_xf(game.hang_of(other)).origin-Vector3.UP*1.05
	if (p.global_position+Vector3.UP).distance_to(legs)>2.35:return
	helpers[id]=[other,clock_s+.42];_dirty=true
func supported(id:int)->bool:
	for h in helpers.values():
		if h[0]==id:return true
	return false
func select_wire(id:int,k:int)->void:
	var s:Dictionary=game.side.states[2]
	if not _near(id,102) or not s["fault"] or s["repair"]!=1 or game.held(id)!=0 or k<0 or k>5:return
	if k<3:
		if wires[k]==0:selected_wire[id]=k;_wire_since[id]=clock_s;_dirty=true;game.effect("clack",_pos(102))
		return
	if not selected_wire.has(id) or clock_s-float(_wire_since.get(id,0.))<.32:return
	var wire:int=selected_wire[id];selected_wire.erase(id);_wire_since.erase(id)
	if wires[wire]>0:return
	if PLUGS[k-3]!=wire:
		s["reverse"]=true;s["reverse_t"]=4.0;game.effect("snap",_pos(102));game.tell(id,"fling",[Vector3(0,2.1,3.8),false]);game.say_to(id,"FALSCH! Spuk im Rückwärtsgang.")
	else:
		wires[wire]=1;game.effect("clack",_pos(102))
		if wires.count(1)==3:_finish(102,id);return
	game.push()
func reset_side(i:int)->void:
	_clear_sessions(SIDE_BASE+i);side_patch.erase(SIDE_BASE+i)
	if i==0:brake_lock=0.
	if i==2:wires.fill(0);selected_wire.clear()
func hit_machine(id:int,k:int)->void:
	if not _near(id,k,true) or game.held(id)!=0 or float(_hit.get(id,0.))>clock_s:return
	_hit[id]=clock_s+1.25;game.effect("thud",_pos(k))
	var roll:=randf()
	if k==MOTOR:
		if game.car.jam and roll<.48:game.car.jam=false;game.car.heat=maxf(.0,game.car.heat-.22)
		elif roll>.68:game.car.heat=minf(1.3,game.car.heat+.27);game.car.jam=game.car.level>0
	elif k>=SIDE_BASE and k<SIDE_BASE+3:
		var i:=k-SIDE_BASE
		if game.side.states[i]["fault"] and roll<.26:apply_patch(k,5,id);return
		elif not game.side.states[i]["fault"] and roll>.72:game.side.fail(i,false)
		else:game.side.states[i]["wear"]=minf(.99,float(game.side.states[i]["wear"])+.12)
	elif k<Car.SEATS:
		if _fault(k) and roll<.30:apply_patch(k,5,id);return
		elif roll>.72 and game.car.seat[k]==Car.OK:game.car.seat[k]=Car.LOOSE
	game.push()
func action(id:int,what:String,k:int,value:float,flag:bool)->void:
	if not game.is_server() or not game.players.has(id):return
	match what:
		"begin":begin(id,k)
		"turn":pulse(id,k,value,flag)
		"end":end(id,k)
		"patch":patch_with_item(id,k)
		"tape":
			if _near(id,k) and _fault(k) and game.tape>0:game.tape-=1;apply_patch(k,1,id)
		"brace":brace(id,k)
		"grip":grip(id,flag)
		"help":help(id,k)
		"wire":select_wire(id,k)
		"hit":hit_machine(id,k)
func _segment_distance(p:Vector3,a:Vector3,b:Vector3)->float:
	var d:=b-a
	return p.distance_to(a+d*clampf((p-a).dot(d)/maxf(.0001,d.length_squared()),0.,1.))
func tick(delta:float)->void:
	clock_s+=delta
	for id in sessions.keys():
		var k:int=sessions[id]["key"]
		if clock_s-float(sessions[id]["last"])>.65 or not _near(id,k) or not _fault(k):sessions.erase(id);_dirty=true
	for id in braces.keys():
		if float(braces[id][1])<clock_s or not _near(id,braces[id][0]):braces.erase(id);_dirty=true
	for id in helpers.keys():
		var h:Array=helpers[id]
		if h[1]<clock_s or game.hang_of(h[0])<0 or not game.players.has(id):helpers.erase(id);_dirty=true
	for id in game.hangs.keys():
		var w:float=game.car.omega
		var held:bool=float(grip_pressed.get(id,0.))>clock_s
		var rate:float=(.018+.016*w*w) if held else (.15+.075*w*w)
		if supported(id):rate*=.25
		grips[id]=maxf(0.,float(grips.get(id,1.))-rate*delta);_dirty=true
		if grips[id]<=0.:
			var k:int=game.hang_of(id);game.hangs.erase(id);game.tell(id,"fling",[game.car.seat_velocity(k)+Vector3.UP*2.5,false]);game.say_to(id,"Finger waren alle.");game.push()
	for id in grips.keys():
		if not game.hangs.has(id):grips.erase(id);grip_pressed.erase(id);_dirty=true
	if brake_lock>=3.:brake_lock=maxf(0.,brake_lock-delta);_dirty=true
	for k in side_patch.keys():
		var i:int=k-SIDE_BASE
		if not game.side.states[i]["fault"]:
			side_patch[k][1]-=delta
			if side_patch[k][1]<=0.:
				var kind:int=side_patch[k][0];side_patch.erase(k);_drop_patch_item(k,kind);game.effect("snap" if kind==3 else "thud",_pos(k));game.side.fail(i,false)
	for k in _stock_t.keys():
		_stock_t[k]-=delta
		if _stock_t[k]<=0.:
			_stock_t.erase(k)
			if not _stock(k).active:_spawn_stock(k)
	if screw_live>0.:
		screw_live-=delta
		var bolt:Node=game.prop(screw_code)
		if bolt and bolt.active and game.holders(screw_code).is_empty() and not game.cart_for_cargo(screw_code):
			var pos:Vector3=bolt.global_position
			for id in game.players:
				var p:Node=game.players[id]
				if p.state==Player.WALK and _segment_distance(p.global_position+Vector3.UP*.92,screw_old,pos)<.42:
					game.tell(id,"fling",[bolt.linear_velocity*.42+Vector3.UP*1.0,false]);game.effect("thud",pos);screw_live=0.;break
			if screw_live>0.:
				for a in game.actors:
					if a.state not in [Actor.HIDDEN,Actor.RAG,Actor.RIDE,Actor.SIDE] and _segment_distance(a.centre(),screw_old,pos)<.43:
						game._line.erase(a.idx);a.limp(bolt.linear_velocity*.42+Vector3.UP,false);game.effect("thud",pos);screw_live=0.;break
			screw_old=pos
		else:screw_live=0.
	_sync_t+=delta
	if _dirty and _sync_t>=.18:_dirty=false;_sync_t=0.;game.push()

# Physical maintenance hardware, not HUD overlays.
func _mesh(parent:Node3D,mesh:Mesh,at:Vector3,col:Color,metal:=0.)->MeshInstance3D:
	var node:MeshInstance3D=world.prim(mesh,"metal",parent,at)
	var m:=StandardMaterial3D.new();m.albedo_color=col;m.metallic=metal;m.roughness=.62;node.material_override=m
	return node
func _box(parent:Node3D,at:Vector3,size:Vector3,col:Color)->MeshInstance3D:return _mesh(parent,world._beveled_box(size),at,col,.12)
func _cyl(parent:Node3D,at:Vector3,r:float,h:float,col:Color)->MeshInstance3D:
	var c:=CylinderMesh.new();c.top_radius=r;c.bottom_radius=r;c.height=h;c.radial_segments=18
	return _mesh(parent,c,at,col,.58)
func _tag(parent:Node3D,at:Vector3,txt:String)->Label3D:
	var l:Label3D=world.label(txt,.075,Color("f3e5c1"),parent);l.position=at;l.outline_size=3;return l
func _ring(parent:Node3D,at:Vector3,r:float,col:Color)->MeshInstance3D:
	var t:=TorusMesh.new();t.inner_radius=r*.78;t.outer_radius=r;t.rings=24;t.ring_segments=10
	var n:=_mesh(parent,t,at,col,.72);n.rotation.x=PI*.5;return n
func _build_side()->void:
	var a:=Node3D.new();add_child(a);a.position=Side.REPAIRS[0]+Vector3(0,.70,.32)
	lever=Node3D.new();a.add_child(lever);lever.position.x=-.26
	_box(lever,Vector3(0,.15,0),Vector3(.075,.35,.075),Color("a5aaab"));_box(lever,Vector3(0,.32,0),Vector3(.23,.095,.105),Color("a34937"))
	wheel=Node3D.new();a.add_child(wheel);wheel.position=Vector3(.32,.08,.08)
	_ring(wheel,Vector3.ZERO,.25,Color("59605a"));_box(wheel,Vector3.ZERO,Vector3(.10,.43,.075),Color("8c8f86"));_box(wheel,Vector3.ZERO,Vector3(.43,.10,.075),Color("8c8f86"));brake_label=_tag(a,Vector3(0,.57,.13),"BREMSE")
	var b:=Node3D.new();add_child(b);b.position=Side.REPAIRS[1]+Vector3(0,.77,.32)
	tension=Node3D.new();b.add_child(tension);_ring(tension,Vector3.ZERO,.24,Color("8f8e83"));_cyl(tension,Vector3(.18,0,.06),.06,.12,Color("c2a15a"));_box(tension,Vector3(0,0,.01),Vector3(.40,.07,.07),Color("777e80"));chain_label=_tag(b,Vector3(0,.53,.12),"KETTE")
	cable_root=Node3D.new();add_child(cable_root);cable_root.position=Side.REPAIRS[2]+Vector3(0,1.05,.40)
	_box(cable_root,Vector3.ZERO,Vector3(1.22,.63,.1),Color("333a3f"))
	for i in 3:
		var x:float=float(i-1)*.36
		var plug:=Node3D.new();cable_root.add_child(plug);plug.position=Vector3(x,-.15,.095)
		_box(plug,Vector3.ZERO,Vector3(.16,.11,.08),COLORS[i]);_cyl(plug,Vector3(0,-.075,0),.035,.10,Color("73766e"));cable_plugs.append(plug)
		var socket:=_cyl(cable_root,Vector3(x,.13,.075),.077,.06,COLORS[PLUGS[i]]);socket.rotation.x=PI*.5
		_tag(cable_root,Vector3(x,-.01,.10),["R","G","B"][i]);_tag(cable_root,Vector3(x,.245,.09),["R","G","B"][PLUGS[i]])
		world.add_spot("repair_cable",i,plug,Vector3.ZERO,.12,2.8);world.add_spot("repair_cable",i+3,cable_root,Vector3(x,.13,.09),.12,2.8)
		var line:=Node3D.new();cable_root.add_child(line);cable_visuals.append(line)
		var start:=Vector3(x,-.15,.11);var stop:=Vector3(float(PLUGS.find(i)-1)*.36,.13,.11);var direction:=stop-start
		var wire:=_cyl(line,(stop+start)/2.,.023,direction.length(),COLORS[i]);wire.basis=Basis.looking_at(direction.normalized(),Vector3.BACK)*Basis(Vector3.RIGHT,PI*.5)
	cable_label=_tag(cable_root,Vector3(0,.43,.12),"KABEL")
	for i in 3:
		var n:=Node3D.new();add_child(n);n.position=Side.REPAIRS[i]+Vector3(.48,.55,.25)
		var arr:Array=[]
		for j in range(1,6):
			var m:=_box(n,Vector3.ZERO,Vector3(.12,.22,.11) if j==3 else Vector3(.20,.12,.32),[Color("acaf86"),Color("a26037"),Color("b0c6a9"),Color("3a9e97"),Color("969c94")][j-1]);m.rotation.z=.25*j;arr.append(m)
		side_patch_models.append(arr)
func _process(_delta:float)->void:
	if not game:return
	if lever:lever.rotation.z=lerpf(.22,-.55,clampf(brake_lock/3.,0.,1.))
	if wheel:wheel.rotation.z=turn_value(100)*TAU*1.4
	if tension:tension.rotation.z=turn_value(101)*TAU*4.5
	if brake_label:brake_label.text=("HEBEL FEST · RAD" if brake_lock>=3. else "HEBEL · HALTEN") if game.side.states[0]["fault"] else "BREMSE OK"
	if chain_label:chain_label.text=adjective(101) if game.side.states[1]["fault"] and game.side.states[1]["repair"]==1 else "KETTE"
	if cable_root:cable_root.visible=game.side.states[2]["fault"]
	for i in 3:
		cable_visuals[i].visible=wires[i]>0
		cable_plugs[i].scale=Vector3.ONE*(1.15 if selected_wire.values().has(i) else 1.)
		var kind:int=int(side_patch.get(100+i,[0,0.])[0])
		for j in side_patch_models[i].size():side_patch_models[i][j].visible=j+1==kind
