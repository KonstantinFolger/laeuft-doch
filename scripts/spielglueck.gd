extends Node3D
## Fiktives Kirmes-Spielgeld, keine Echtgeldfunktion. Sämtliche Zahlungen,
## Ergebnisse, Abstimmungen und Sperren werden ausschließlich am Host entschieden.
const Figure:=preload("res://scripts/figure.gd")
const AutomatenBild:=preload("res://scripts/automatenbild.gd")
const BETS:=[10,25,50]
const SLOT_XZ:=Vector3(75.85,0,8.0)
const SHELL_XZ:=Vector3(77.6,0,11.8)
const SHELL_BET:=10
const SHUFFLE_TIME:=3.9
const SYMBOLS:=["7","X","€","K","!"]
var game:Node
var world:Node
var rng:=RandomNumberGenerator.new()
var slot:Node3D
var table:Node3D
var hustler:Node3D
var hustler_figure:Node3D
var cups:Array[Node3D]=[]
var ball:MeshInstance3D
var slot_visual:Node
var slot_reels:Array[Node3D]=[]
var slot_label:Label3D
var slot_handle:Node3D
var shell_label:Label3D
var slot_owner:=0
var slot_bet:=0
var slot_timer:=0.
var slot_jammed:=false
var slot_lock:=0.
var slot_hits:=0
var slot_hit_window:=0.
var slot_hit_cooldown:=0.
var slot_result:Array=["7","K","€"]
var slot_last:="DER KASSE GEHT'S GUT."
# Host decides planned outcome at bet, never pays before _slot_finish.
# Visual timing is independent of the authoritative payout and stake.
var slot_plan:Array=[]
var slot_plan_multiplier:=-1
var slot_spin_span:=2.2
var slot_revealed:=0
var slot_dents:=0
var slot_hit_time:=0.
var slot_fx_time:=0.
var slot_fx_seq:=0
var slot_fx_multiplier:=-1
var shell_owner:=0
var shell_phase:=0 # idle, shuffle, choose, reveal
var shell_timer:=0.
var shell_ball_cup:=0
var shell_swaps:Array=[]
var shell_pick:=-1
var shell_reveal:=-1
var shell_refund:=0.
var shell_last:="DREI HÜTCHEN. EIN PROBLEM."
var hustle_stun:=0.
var net_loss:=0
var coin_offered:=false
var vote_active:=false
var vote_timer:=0.
var votes:Dictionary={}
var coin_accepted:=false
var coin_win:=false
var coin_net:=0
var coin_note:=""
var _anim:=0.
var _mat:Dictionary={}

func setup(g:Node)->void:
	game=g
	world=g.world
	rng.randomize()
	_build_slot()
	_build_shell()
	reset()

func mat(color:Color,metal:=0.,rough:=.64)->StandardMaterial3D:
	var key:="%s:%s:%s"%[color,metal,rough]
	if not _mat.has(key):
		var m:=StandardMaterial3D.new()
		m.albedo_color=color
		m.metallic=metal
		m.roughness=rough
		_mat[key]=m
	return _mat[key]

func box(parent:Node3D,p:Vector3,size:Vector3,color:Color,rounded:=true,metal:=0.)->MeshInstance3D:
	var mesh:Mesh=world._beveled_box(size) if rounded else BoxMesh.new()
	if mesh is BoxMesh:mesh.size=size
	var mi:MeshInstance3D=world.prim(mesh,"metal",parent,p)
	mi.material_override=mat(color,metal)
	return mi

func cyl(parent:Node3D,p:Vector3,r:float,h:float,col:Color,top:=-1.)->MeshInstance3D:
	var mesh:=CylinderMesh.new()
	mesh.top_radius=r if top<0. else top
	mesh.bottom_radius=r
	mesh.height=h
	mesh.radial_segments=24
	var mi:MeshInstance3D=world.prim(mesh,"metal",parent,p)
	mi.material_override=mat(col,.2)
	return mi

func label(parent:Node3D,p:Vector3,text:String,size:float,col:Color)->Label3D:
	var l:Label3D=world.label(text,size,col,parent)
	l.position=p
	l.outline_size=3
	return l

func _build_slot()->void:
	slot=Node3D.new()
	slot.name="EinarmigerBandit"
	add_child(slot)
	slot.position=world.safe_ground(SLOT_XZ,.01)
	slot.rotation.y=PI*.5 # hinter Losbude, Bedienelemente nach Osten
	slot_visual=AutomatenBild.new()
	slot_visual.name="AutomatenBild"
	slot.add_child(slot_visual)
	slot_visual.setup(game,slot)
	slot_reels=slot_visual.reels
	slot_label=slot_visual.display
	slot_handle=slot_visual.handle
	for i in 3:
		world.add_spot("gamble_slot",i,slot,Vector3((i-1)*.24,.902,.41),.112,2.8)
	world.add_spot("gamble_hit",0,slot,Vector3(0,1.67,.43),.25,2.8)
	world.solid_box(slot.global_position+Vector3.UP*.99+slot.global_basis.z*.08,Vector3(.90,1.98,1.02))
	world._dyn_omni(slot.global_position+Vector3(.9,1.5,0),Color("ffc576"),.65,3.8)

func _build_shell()->void:
	table=Node3D.new()
	table.name="Hütchenspiel"
	add_child(table)
	table.position=world.safe_ground(SHELL_XZ,.01)
	table.rotation.y=PI # Besucher stehen südlich am Tisch
	box(table,Vector3(0,.90,0),Vector3(1.45,.12,.76),Color("63452e"))
	box(table,Vector3(0,.966,0),Vector3(1.34,.025,.66),Color("254c3b"))
	for x in [-.60,.60]:
		for z in [-.29,.29]:
			box(table,Vector3(x,.44,z),Vector3(.11,.88,.11),Color("493329"))
	for i in 3:
		var root:=Node3D.new()
		table.add_child(root)
		root.position=Vector3((i-1)*.36,.98,0)
		var cup:=cyl(root,Vector3(0,.12,0),.145,.24,Color("a83f37"),.085)
		cyl(root,Vector3(0,.018,0),.153,.036,Color("cf9b61"),.153)
		cups.append(root)
		world.add_spot("gamble_shell_pick",i,table,Vector3((i-1)*.36,1.13,0),.15,2.9)
	var sphere:=SphereMesh.new()
	sphere.radius=.052
	sphere.height=.104
	sphere.radial_segments=12
	ball=world.prim(sphere,"metal",table,Vector3(0,1.02,0))
	ball.material_override=mat(Color("e6c46e"),.04,.38)
	shell_label=label(table,Vector3(0,1.18,.43),"HÜTCHEN · 10 €",.095,Color("f6dc9d"))
	world.add_spot("gamble_shell_start",0,table,Vector3(0,.92,.44),.33,2.9)
	hustler=Node3D.new()
	table.add_child(hustler)
	hustler.position=Vector3(0,0,-.98)
	hustler.rotation.y=PI
	hustler_figure=Figure.new()
	hustler.add_child(hustler_figure)
	hustler_figure.setup(world,{},"anzug")
	world.add_spot("gamble_shell_shove",0,hustler,Vector3.UP*1.05,.68,2.9)
	world.solid_box(table.global_position+Vector3.UP*.45,Vector3(1.45,.95,.76))
	world._dyn_omni(table.global_position+Vector3(0,2.2,-.8),Color("ffe1a3"),2.2,4.5)

func reset()->void:
	slot_owner=0;slot_bet=0;slot_timer=0.;slot_jammed=false
	slot_lock=0.;slot_hits=0;slot_hit_window=0.;slot_hit_cooldown=0.
	slot_result=["7","K","€"];slot_last="DER KASSE GEHT'S GUT."
	slot_plan=[];slot_plan_multiplier=-1;slot_spin_span=2.2;slot_revealed=0
	slot_dents=0;slot_hit_time=0.;slot_fx_time=0.;slot_fx_multiplier=-1
	shell_owner=0;shell_phase=0;shell_timer=0.;shell_ball_cup=0;shell_swaps=[]
	shell_pick=-1;shell_reveal=-1;shell_refund=0.;hustle_stun=0.
	shell_last="DREI HÜTCHEN. EIN PROBLEM."
	net_loss=0;coin_offered=false;vote_active=false;vote_timer=0.
	votes.clear();coin_accepted=false;coin_win=false;coin_net=0;coin_note=""

func loss_remaining()->int:
	# Counterfactual cash without these bets. Winnings do not increase the
	# amount of the crew's non-gambling money that can be lost today.
	var without:=maxi(0,game.money+net_loss)
	return maxi(0,mini(game.money,without/2-net_loss))

func can_bet(stake:int)->bool:
	return stake>0 and game.money>=stake and stake<=loss_remaining()

func debit(id:int,stake:int)->bool:
	if not can_bet(stake):
		game.say_to(id,"Kasse gesichert. Heute höchstens die Hälfte verspielen. Noch %d € möglich."%loss_remaining())
		return false
	game.money-=stake
	net_loss+=stake
	game.stat(id,"gamble",stake)
	return true

func credit(amount:int)->void:
	if amount<=0:return
	game.money+=amount
	net_loss-=amount

func name_of(id:int)->String:
	return str(game.names.get(id,"Aushilfe")).left(16)

func _near(id:int,at:Vector3)->bool:
	if not game.players.has(id):return false
	var p:Node=game.players[id]
	return p.state==p.WALK and game.held(id)==0 and p.global_position.distance_to(at+Vector3.UP*.6)<3.15

func slot_start(id:int,choice:int)->void:
	if not _near(id,slot.global_position) or choice<0 or choice>=BETS.size():return
	if slot_owner!=0 or slot_lock>0. or game.world.power<.2:
		game.say_to(id,"Besetzt, gesperrt oder stromlos. Typisch.");return
	var stake:int=BETS[choice]
	if not debit(id,stake):return
	slot_owner=id
	slot_bet=stake
	slot_timer=2.2
	slot_spin_span=2.2;slot_revealed=0;slot_fx_time=0.
	slot_jammed=rng.randf()<.12
	_choose_slot_plan()
	slot_last="%s · %d € EINSATZ"%[name_of(id),stake]
	game.shout("%s steckt %d € aus der Kasse in den Automaten."%[name_of(id),stake])
	game.effect("clack",slot.global_position+Vector3.UP)
	game.push()

func slot_hit(id:int)->void:
	if not _near(id,slot.global_position) or slot_hit_cooldown>0.:return
	slot_hit_cooldown=.35
	slot_hits+=1
	slot_hit_window=8.
	slot_hit_time=.42;slot_dents=mini(6,slot_dents+1)
	game.effect("thud",slot.global_position+Vector3.UP)
	if slot_jammed:
		slot_jammed=false
		slot_timer=.8
		slot_spin_span=.8;slot_revealed=0
		slot_last="SCHLAG HAT GEHOLFEN."
	if slot_hits>=3:
		slot_hits=0
		slot_lock=4.0
		game.effect("alarm",slot.global_position+Vector3.UP)
		game.shout("AUTOMATENALARM! %s hat's übertrieben."%name_of(id))
	game.push()

static func multiplier(roll:int)->int:
	if roll<120:return 4
	if roll<240:return 2
	if roll<420:return 1
	return 0

# Original multiplier thresholds and symbol mapping are unchanged.
func _choose_slot_plan()->void:
	slot_plan_multiplier=multiplier(rng.randi_range(0,999))
	match slot_plan_multiplier:
		4:slot_plan=["7","7","7"]
		2:slot_plan=["€","€","K"]
		1:slot_plan=["K","K","X"]
		_:slot_plan=["X",SYMBOLS[rng.randi_range(1,4)],"7"]

func reel_stop(index:int)->float:
	var jackpot:bool=slot_plan.size()==3 and slot_plan[0]=="7" and slot_plan[1]=="7"
	var fraction:float=([.26,.41,1.] if jackpot else [.55,.78,1.])[clampi(index,0,2)]
	return slot_spin_span*fraction

func slot_fx_duration()->float:
	return 4.8 if slot_fx_multiplier==4 else 3.2 if slot_fx_multiplier>0 else .9

func _slot_finish()->void:
	if slot_owner==0:return
	if slot_plan_multiplier<0 or slot_plan.size()!=3:_choose_slot_plan()
	var m:=slot_plan_multiplier
	var payout:=slot_bet*m
	slot_result=slot_plan.duplicate()
	credit(payout)
	slot_last="%s · %d € → %d €"%[name_of(slot_owner),slot_bet,payout]
	game.shout("AUTOMAT: "+slot_last)
	if slot_revealed<3:game.effect("clack",slot.global_position+Vector3.UP)
	if payout>0:
		game.effect("coin",slot.global_position+Vector3.UP)
		game.effect("automat_gewinn",slot.global_position+Vector3.UP)
	else:game.effect("automat_niete",slot.global_position+Vector3.UP)
	if m==4:game.shout("CHEF: Wer hat den Automaten gewinnen lassen?!")
	slot_fx_multiplier=m;slot_fx_seq+=1;slot_fx_time=slot_fx_duration()
	slot_owner=0;slot_bet=0;slot_timer=0.;slot_jammed=false
	slot_plan=[];slot_plan_multiplier=-1;slot_revealed=3
	game.push()

func shell_start(id:int)->void:
	if not _near(id,table.global_position) or shell_phase!=0:return
	if not debit(id,SHELL_BET):return
	shell_owner=id
	shell_phase=1
	shell_timer=SHUFFLE_TIME
	shell_ball_cup=rng.randi_range(0,2)
	shell_swaps=[]
	for i in 3:
		var a:=rng.randi_range(0,2)
		var b:=(a+rng.randi_range(1,2))%3
		shell_swaps.append([a,b])
	shell_pick=-1;shell_reveal=-1;shell_refund=0.
	shell_last="%s · PASS AUF!"%name_of(id)
	game.shout("%s spielt Hütchen für 10 €."%name_of(id))
	game.effect("coin",table.global_position+Vector3.UP)
	game.push()

func permutation(steps:int)->Array:
	var pos:=[0,1,2]
	for i in mini(steps,shell_swaps.size()):
		var pair:Array=shell_swaps[i]
		var a:int=pos.find(pair[0])
		var b:int=pos.find(pair[1])
		pos[a]=pair[1];pos[b]=pair[0]
	return pos

func shell_choose(id:int,choice:int)->void:
	if shell_phase!=2 or id!=shell_owner or not _near(id,table.global_position) or choice<0 or choice>2:return
	var final:=permutation(shell_swaps.size())
	var right:int=final[shell_ball_cup]
	shell_phase=3
	shell_timer=5.5
	shell_pick=choice
	shell_reveal=right
	if choice==right:
		# The player can follow the ball. Half of those correct guesses get
		# cheated; the obviously caught con can be shoved for a refund.
		if rng.randf()<.5:
			shell_reveal=(right+1)%3
			shell_refund=5.5
			shell_last="DER HAT BETROGEN! [G] SCHUBSEN"
			game.shout("Der Hütchentyp hat die Kugel weggeschummelt!")
			hustler_figure.face=Figure.Face.ANGRY
		else:
			credit(18)
			shell_last="%s · 10 € → 18 €"%name_of(id)
			game.effect("coin",table.global_position+Vector3.UP)
	else:
		shell_last="%s · FALSCH. 10 € WEG."%name_of(id)
		game.effect("clack",table.global_position+Vector3.UP)
	game.push()

func shell_shove(id:int)->void:
	if shell_refund<=0. or not _near(id,hustler.global_position):return
	shell_refund=0.
	credit(SHELL_BET)
	hustle_stun=2.0
	shell_last="%s HAT 10 € GERETTET!"%name_of(id)
	game.effect("slap",hustler.global_position+Vector3.UP)
	game.shout(shell_last)
	game.push()

func offer_coin()->void:
	if coin_offered:return
	coin_offered=true
	vote_active=true
	vote_timer=12.
	votes.clear()
	coin_note="DOPPELT ODER HALB · [J] JA  [N] NEIN"
	game.shout("CHEF: Münzwurf? Doppelte Tageseinnahmen oder die Hälfte weg.")
	game.push()

func vote(id:int,yes:bool)->void:
	if not vote_active or not game.names.has(id):return
	votes[id]=yes
	game.push()
	var valid:=0
	for pid in votes:
		if game.names.has(pid):valid+=1
	if valid>=game.names.size():_resolve_vote()

func _resolve_vote()->void:
	if not vote_active:return
	var yes:=0
	var no:=0
	for id in votes:
		if not game.names.has(id):continue
		if votes[id]:yes+=1
		else:no+=1
	vote_active=false
	vote_timer=0.
	var tie:=yes==no
	coin_accepted=yes>no or (tie and rng.randf()<.5)
	if coin_accepted:
		coin_win=rng.randf()<.5
		coin_note=("CHEF ENTSCHEIDET: " if tie else "")+("GEWONNEN. DOPPELTER TAG!" if coin_win else "VERLOREN. HALBER TAG.")
	else:coin_note=("CHEF ENTSCHEIDET: " if tie else "")+"KEIN MÜNZWURF."
	game.shout(coin_note)
	game.push()

func finish_day()->void:
	if slot_owner!=0:_slot_finish()
	if shell_phase==1 or shell_phase==2:
		# No payout on unanswered choices, but a round never stays pending.
		shell_phase=0;shell_owner=0;shell_timer=0.;shell_refund=0.
	if vote_active:_resolve_vote()
	if coin_accepted:
		var income:int=game.earned+game.service_paid
		coin_net=income if coin_win else -mini(maxi(0,game.money),int(income/2))
		game.money+=coin_net
		game.shout("MÜNZWURF: %s%d €"%["+" if coin_net>=0 else "",coin_net])

func action(id:int,kind:String,arg:int)->void:
	if not game.is_server() or game.phase!=game.Phase.WORK:return
	match kind:
		"slot":slot_start(id,arg)
		"hit":slot_hit(id)
		"shell_start":shell_start(id)
		"shell_pick":shell_choose(id,arg)
		"shell_shove":shell_shove(id)
		"vote":vote(id,arg==1)

func tick(delta:float)->void:
	slot_fx_time=maxf(0.,slot_fx_time-delta)
	slot_hit_time=maxf(0.,slot_hit_time-delta)
	slot_hit_cooldown=maxf(0.,slot_hit_cooldown-delta)
	slot_lock=maxf(0.,slot_lock-delta)
	slot_hit_window=maxf(0.,slot_hit_window-delta)
	if slot_hit_window<=0.:slot_hits=0
	if slot_owner!=0:
		slot_timer-=delta
		if slot_jammed and slot_timer< -6.:
			slot_jammed=false
			slot_timer=.8;slot_spin_span=.8;slot_revealed=0
			game.push()
		elif not slot_jammed:
			var previous:=slot_revealed
			var elapsed:=slot_spin_span-slot_timer
			while slot_revealed<3 and elapsed>=reel_stop(slot_revealed):
				slot_revealed+=1
				game.effect("clack",slot.global_position+Vector3.UP*1.34)
			if slot_timer<=0.:_slot_finish()
			elif previous!=slot_revealed:game.push()
	if shell_phase!=0:
		shell_timer-=delta
		shell_refund=maxf(0.,shell_refund-delta)
		hustle_stun=maxf(0.,hustle_stun-delta)
		if shell_timer<=0.:
			if shell_phase==1:
				shell_phase=2;shell_timer=9.;shell_last="WELCHES HÜTCHEN? [E]"
			elif shell_phase==2:
				shell_phase=3;shell_timer=3.;shell_last="ZU LANGSAM. 10 € WEG.";shell_reveal=permutation(shell_swaps.size())[shell_ball_cup]
			else:shell_phase=0;shell_owner=0;shell_refund=0.;shell_last="DREI HÜTCHEN. EIN PROBLEM."
			game.push()
	if not game.quiet and not coin_offered and game.time_left<=25.:offer_coin()
	if vote_active:
		vote_timer-=delta
		if vote_timer<=0.:_resolve_vote()

func state_pack()->Dictionary:
	return {"so":slot_owner,"sb":slot_bet,"st":slot_timer,"sj":slot_jammed,"sl":slot_lock,"sr":slot_result,"sm":slot_last,"sp":slot_plan,"ss":slot_spin_span,"sv":slot_revealed,"sd":slot_dents,"sht":slot_hit_time,"sf":slot_fx_time,"sq":slot_fx_seq,"sfm":slot_fx_multiplier,
		"ho":shell_owner,"hp":shell_phase,"ht":shell_timer,"hb":shell_ball_cup,"hs":shell_swaps,"hc":shell_pick,"hr":shell_reveal,"hf":shell_refund,"hm":shell_last,"hu":hustle_stun,
		"loss":net_loss,"off":coin_offered,"va":vote_active,"vt":vote_timer,"v":votes,"ca":coin_accepted,"cw":coin_win,"cn":coin_net,"cm":coin_note}

func state_unpack(d:Dictionary)->void:
	if d.is_empty():return
	slot_owner=d["so"];slot_bet=d["sb"];slot_timer=d["st"];slot_jammed=d["sj"];slot_lock=d["sl"];slot_result=d["sr"];slot_last=d["sm"]
	slot_plan=d.get("sp",[]);slot_spin_span=float(d.get("ss",2.2));slot_revealed=int(d.get("sv",0));slot_dents=int(d.get("sd",0))
	slot_hit_time=float(d.get("sht",0.));slot_fx_time=float(d.get("sf",0.));slot_fx_seq=int(d.get("sq",0));slot_fx_multiplier=int(d.get("sfm",-1))
	shell_owner=d["ho"];shell_phase=d["hp"];shell_timer=d["ht"];shell_ball_cup=d["hb"];shell_swaps=d["hs"];shell_pick=d["hc"];shell_reveal=d["hr"];shell_refund=d["hf"];shell_last=d["hm"];hustle_stun=d["hu"]
	net_loss=d["loss"];coin_offered=d["off"];vote_active=d["va"];vote_timer=d["vt"];votes=d["v"];coin_accepted=d["ca"];coin_win=d["cw"];coin_net=d["cn"];coin_note=d["cm"]

func _process(delta:float)->void:
	if game==null or slot==null:return
	_anim+=delta
	if not game.is_server() or game.phase!=game.Phase.WORK:
		slot_fx_time=maxf(0.,slot_fx_time-delta)
		slot_hit_time=maxf(0.,slot_hit_time-delta)
	if not game.is_server():
		slot_timer-=delta
		slot_lock=maxf(0.,slot_lock-delta)
		shell_timer=maxf(0.,shell_timer-delta)
		shell_refund=maxf(0.,shell_refund-delta)
		hustle_stun=maxf(0.,hustle_stun-delta)
		vote_timer=maxf(0.,vote_timer-delta)
	slot_visual.present(self,delta)
	shell_label.text=shell_last
	var progress:=clampf((SHUFFLE_TIME-shell_timer-.7)/.98,0.,3.) if shell_phase==1 else 3. if shell_phase in [2,3] else 0.
	var completed:=floori(progress)
	var pos:=permutation(completed)
	var fraction:=progress-float(completed)
	for i in cups.size():
		var x:float=(pos[i]-1)*.36
		var z:=0.
		var y:=.98
		if shell_phase==1 and completed<shell_swaps.size() and completed<3:
			var pair:Array=shell_swaps[completed]
			if pos[i] in pair:
				var to:int=pair[1] if pos[i]==pair[0] else pair[0]
				x=lerpf(x,(to-1)*.36,smoothstep(0.,1.,fraction))
				z=sin(fraction*PI)*(.18 if pos[i]==pair[0] else -.18)
		if shell_phase==1 and shell_timer>SHUFFLE_TIME-.70 and i==shell_ball_cup:y+=.18
		if shell_phase==3 and pos[i] in [shell_reveal,shell_pick]:y+=.19
		cups[i].position=Vector3(x,y,z)
	ball.visible=(shell_phase==1 and shell_timer>SHUFFLE_TIME-.7) or shell_phase==3
	ball.position=Vector3(((shell_ball_cup if shell_phase==1 else shell_reveal)-1)*.36,1.04,0)
	hustler_figure.pose=Figure.Pose.HANDS_UP if hustle_stun>0. else Figure.Pose.STIFF
	hustler_figure.face=Figure.Face.ANGRY if shell_refund>0. else Figure.Face.NORMAL
	hustler.rotation.z=lerpf(hustler.rotation.z,.24 if hustle_stun>0. else 0.,minf(1.,delta*9.))
