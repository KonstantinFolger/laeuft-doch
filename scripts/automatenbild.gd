extends Node3D
## Rein sichtbarer Automat: echte UV-Walzen, verbeulte Wartungsklappe, Licht, Münzen.
const SYMBOLS:=["7","X","€","K","!"]
const BODY:=preload("res://assets/models/kirmes/automat_kasse_kaputt.glb")
const BAND:=preload("res://assets/textures/automat/walzenband.png")
const SMOKE:=preload("res://scripts/rauchbild.gd")
var game:Node
var world:Node
var anchor:Node3D
var reels:Array[Node3D]=[]
var tilters:Array[Node3D]=[]
var buttons:Array[Node3D]=[]
var lamps:Array[StandardMaterial3D]=[]
var lamp_colors:Array[Color]=[]
var park_lights:Array[OmniLight3D]=[]
var coins:Array[MeshInstance3D]=[]
var confetti:Array[MeshInstance3D]=[]
var handle:Node3D
var display:Label3D
var notice:Label3D
var dent:MeshInstance3D
var dent_seen:=-1
var smoke:CPUParticles3D
var reel_light:OmniLight3D
var last_fx:=-1
var pa_done:=false
var _anim:=0.0

func material(c:Color,metal:=0.,rough:=.64)->StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=c;m.metallic=metal;m.roughness=rough
	return m

func mesh_at(parent:Node3D,mesh:Mesh,at:Vector3,m:Material)->MeshInstance3D:
	var mi:MeshInstance3D=world.prim(mesh,"metal",parent,at)
	mi.material_override=m
	return mi

func cyl(parent:Node3D,at:Vector3,r:float,h:float,m:Material)->MeshInstance3D:
	var q:=CylinderMesh.new()
	q.top_radius=r;q.bottom_radius=r;q.height=h;q.radial_segments=24
	return mesh_at(parent,q,at,m)

func box(parent:Node3D,at:Vector3,size:Vector3,m:Material)->MeshInstance3D:
	var q:=BoxMesh.new();q.size=size
	return mesh_at(parent,q,at,m)

func label_at(parent:Node3D,at:Vector3,s:String,size:float,c:Color)->Label3D:
	var l:Label3D=world.label(s,size,c,parent)
	l.position=at;l.outline_size=2;l.outline_modulate=Color("29241a")
	return l

# Radius .235, centre y 1.344 z .188. +Z tangent behind the glass;
# angle +(2*pi/5)*symbol selects that picture at the front.
func _reel_mesh()->ArrayMesh:
	var verts:=PackedVector3Array();var normals:=PackedVector3Array();var uvs:=PackedVector2Array();var indices:=PackedInt32Array()
	const N:=100
	for j in range(N+1):
		var f:=float(j)/float(N)
		var a:=TAU*f-TAU/10.
		var norm:=Vector3(0,sin(a),cos(a))
		for k in 2:
			verts.append(Vector3(-.106+float(k)*.212,norm.y*.235,norm.z*.235))
			normals.append(norm);uvs.append(Vector2(float(k),1.-f))
	for j in N:
		var a:=j*2
		indices.append_array(PackedInt32Array([a,a+2,a+1,a+1,a+2,a+3]))
	var arr:Array=[];arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX]=verts;arr[Mesh.ARRAY_NORMAL]=normals;arr[Mesh.ARRAY_TEX_UV]=uvs;arr[Mesh.ARRAY_INDEX]=indices
	var mesh:=ArrayMesh.new();mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
	return mesh

func _glass()->void:
	var v:=PackedVector3Array();var n:=PackedVector3Array();var uv:=PackedVector2Array();var idx:=PackedInt32Array()
	for i in 25:
		var f:=float(i)/24.;var x:float=lerpf(-.364,.364,f);var z:float=.452+.013*sin(PI*f)
		var normal:=Vector3(-.013*PI/.728*cos(PI*f),0,1).normalized()
		for k in 2:
			v.append(Vector3(x,1.344+lerpf(-.141,.141,float(k)),z));n.append(normal);uv.append(Vector2(f,float(k)))
	for i in 24:
		var a:=i*2;idx.append_array(PackedInt32Array([a,a+1,a+2,a+2,a+1,a+3]))
	var arr:Array=[];arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX]=v;arr[Mesh.ARRAY_NORMAL]=n;arr[Mesh.ARRAY_TEX_UV]=uv;arr[Mesh.ARRAY_INDEX]=idx
	var m:=ArrayMesh.new();m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
	var mat:=material(Color(.76,.87,.82,.055),.12,.24)
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;mat.cull_mode=BaseMaterial3D.CULL_DISABLED;mat.render_priority=2
	var glass:MeshInstance3D=mesh_at(self,m,Vector3.ZERO,mat)
	glass.name="GewölbtesWalzenglas";glass.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _depth(x:float,y:float,count:int)->float:
	var z:=.366
	var points:=[Vector2(-.12,.628),Vector2(.115,.574),Vector2(.022,.647),Vector2(-.054,.565),Vector2(.163,.645),Vector2(.009,.599)]
	for i in mini(count,points.size()):
		var p:Vector2=points[i]
		var d:=pow((x-p.x)/.052,2.)+pow((y-p.y)/.040,2.)
		z-=.022*exp(-d)
		z+=.004*exp(-pow(sqrt(d)-1.0,2.)*12.)
	return z

func _dent_mesh(count:int)->ArrayMesh:
	var v:=PackedVector3Array();var n:=PackedVector3Array();var uv:=PackedVector2Array();var idx:=PackedInt32Array()
	const NX:=26;const NY:=15
	for y in range(NY+1):
		for x in range(NX+1):
			var xx:=lerpf(-.238,.238,float(x)/NX);var yy:=lerpf(.519,.691,float(y)/NY)
			var dx:=(_depth(xx+.001,yy,count)-_depth(xx-.001,yy,count))/.002
			var dy:=(_depth(xx,yy+.001,count)-_depth(xx,yy-.001,count))/.002
			v.append(Vector3(xx,yy,_depth(xx,yy,count)));n.append(Vector3(-dx,-dy,1.).normalized());uv.append(Vector2(float(x)/NX,float(y)/NY))
	for y in NY:
		for x in NX:
			var a:=y*(NX+1)+x;idx.append_array(PackedInt32Array([a,a+NX+1,a+1,a+1,a+NX+1,a+NX+2]))
	var arr:Array=[];arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX]=v;arr[Mesh.ARRAY_NORMAL]=n;arr[Mesh.ARRAY_TEX_UV]=uv;arr[Mesh.ARRAY_INDEX]=idx
	var m:=ArrayMesh.new();m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
	return m

func _bulb(at:Vector3,i:int)->void:
	var c:Color=[Color("ffc36e"),Color("cc624f"),Color("75cec2"),Color("e6c27b")][i%4]
	var m:=material(c,.05,.35);m.emission_enabled=true;m.emission=c;m.emission_energy_multiplier=.26
	var q:=SphereMesh.new();q.radius=.0175;q.height=.035;q.radial_segments=12;q.rings=6
	var bulb:=mesh_at(self,q,at,m);bulb.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lamps.append(m);lamp_colors.append(c)

func setup(g:Node,slot:Node3D)->void:
	game=g;world=g.world;anchor=slot
	add_child(world.style_model(BODY))
	var chrome:=material(Color("b8b2a1"),.84,.32)
	var paper:=material(Color(.90,.88,.81),.02,.76)
	paper.albedo_texture=BAND;paper.cull_mode=BaseMaterial3D.CULL_DISABLED
	paper.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	paper.emission_enabled=true;paper.emission=Color(.20,.17,.12);paper.emission_energy_multiplier=.08
	var drum:=_reel_mesh()
	for i in 3:
		var tilt:=Node3D.new();add_child(tilt);tilt.position=Vector3((i-1)*.23,1.344,.188);tilters.append(tilt)
		var reel:=Node3D.new();tilt.add_child(reel);reel.name="Walze%d"%(i+1);reels.append(reel)
		mesh_at(reel,drum,Vector3.ZERO,paper)
		for s in [-1,1]:
			var rim:=cyl(reel,Vector3(s*.105,0,0),.237,.010,chrome);rim.rotation.z=PI*.5
	_glass()
	reel_light=OmniLight3D.new();reel_light.position=Vector3(0,1.344,.61);reel_light.omni_range=1.1;reel_light.light_color=Color("ffdeb2");reel_light.light_energy=.34;add_child(reel_light)
	for i in 3:
		var x:float=(i-1)*.24
		var b:=cyl(self,Vector3(x,.862,.36),.071,.048,material([Color("9eb86c"),Color("dcb34e"),Color("bd5547")][i],.10,.48))
		buttons.append(b)
		label_at(self,Vector3(x,.727,.449),"%d €"%([10,25,50][i]),.047,Color("e3c88a"))
	handle=Node3D.new();add_child(handle);handle.position=Vector3(.51,.91,-.05);handle.rotation.z=-.33
	cyl(handle,Vector3(0,.22,0),.030,.48,chrome)
	var knob:=SphereMesh.new();knob.radius=.091;knob.height=.182;knob.radial_segments=20;knob.rings=12
	mesh_at(handle,knob,Vector3(0,.474,0),material(Color("9f3c35"),.12,.36))
	var sign:=Node3D.new();add_child(sign);sign.position=Vector3(0,1.817,.412);sign.rotation.z=deg_to_rad(5.)
	label_at(sign,Vector3.ZERO,"KASSE KAPUTT",.084,Color("572f25"))
	label_at(sign,Vector3(0,-.044,.002),"KIRMES · SPIELGELD",.024,Color("67452a"))
	display=label_at(self,Vector3(0,1.055,.430),"EINSATZ",.045,Color("ffe0a2"));display.line_spacing=-10
	notice=label_at(self,Vector3(0,1.667,.438),"NICHT SCHLAGEN",.047,Color("ead2a0"))
	label_at(self,Vector3(-.316,.264,.337),"TÜFF",.021,Color("4f3227"))
	label_at(self,Vector3(.324,.454,.337),"PFAND?",.018,Color("4f3227"))
	label_at(self,Vector3(-.323,.697,.338),"NUR BAR",.018,Color("4f3227"))
	dent=mesh_at(self,_dent_mesh(0),Vector3.ZERO,material(Color("365457"),.52,.46));dent.name="Wartungsklappe"
	# Lights form a single running marquee around the side/hood.
	for j in 9:_bulb(Vector3(-.405,1.13+j*.072,.446),lamps.size())
	for j in 11:
		var f:=float(j)/10.;_bulb(Vector3(lerpf(-.374,.374,f),1.843+.086*sin(PI*f),.368),lamps.size())
	for j in 9:_bulb(Vector3(.405,1.706-j*.072,.446),lamps.size())
	for j in 9:_bulb(Vector3(lerpf(.35,-.35,float(j)/8.),.952,.409),lamps.size())
	smoke=SMOKE.particles(false);smoke.position=Vector3(.27,1.78,-.13);smoke.amount=15;add_child(smoke)
	# Stable parent means decorative coins/park lights do not shake with the cabinet.
	var coin_mesh:=CylinderMesh.new();coin_mesh.top_radius=.027;coin_mesh.bottom_radius=.027;coin_mesh.height=.007;coin_mesh.radial_segments=14
	var coin_mat:=material(Color("d4ad52"),.80,.34)
	for i in 22:
		var coin:=mesh_at(anchor,coin_mesh,Vector3.ZERO,coin_mat);coin.hide();coins.append(coin)
	var q:=BoxMesh.new();q.size=Vector3(.036,.003,.022)
	var colors:=[material(Color("d94b67")),material(Color("e2b94d")),material(Color("78cfc0")),material(Color("f4d5a5"))]
	for i in 48:
		var c:=mesh_at(anchor,q,Vector3.ZERO,colors[i%4]);c.hide();c.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;confetti.append(c)
	for p in [Vector3(-52,0,-1),Vector3(-57,0,20),Vector3(65,0,7),Vector3(57,0,-52),Vector3(-44.5,0,-70),Vector3(7,0,-37),Vector3(-49,0,27),Vector3(79,0,-49),Vector3(-66,0,-59),Vector3(75,0,8)]:
		var light:=OmniLight3D.new();light.light_color=Color("ffba5d");light.omni_range=16.;light.light_energy=0.;light.visible=false;light.shadow_enabled=false;anchor.add_child(light);light.global_position=world.safe_ground(p,3.8);park_lights.append(light)

static func angle(symbol:String)->float:
	return float(maxi(0,SYMBOLS.find(symbol)))*TAU/5.

# Same analytic spin path from host span and timer, no client RNG.
static func reel_angle(old_symbol:String,new_symbol:String,elapsed:float,stop:float,i:int)->float:
	var t:=clampf(elapsed/maxf(.05,stop),0.,1.)
	var q:=clampf((t-.72)/.28,0.,1.)
	var progress:float=(minf(t,.72)+.28*(q-.5*q*q))/.86
	var base:=angle(old_symbol);var end:=angle(new_symbol)
	return base+(TAU*(3.+i)+fposmod(end-base,TAU))*progress

func _floor_y(p:Vector3)->float:
	var global_at:Vector3=anchor.to_global(p)
	return world.ground_height(global_at.x,global_at.z)-anchor.global_position.y+.018

func _fx(data:Node,age:float)->void:
	var active:bool=data.slot_fx_time>0.
	var jackpot:bool=active and data.slot_fx_multiplier==4
	var win:bool=active and data.slot_fx_multiplier>0
	if data.slot_fx_seq!=last_fx:
		last_fx=data.slot_fx_seq;pa_done=false
		if jackpot and age<.60:game.sfx.ui("alarm",-12.)
	if jackpot and age>=.82 and age<1.6 and not pa_done:
		game.sfx.ui("automat_chef",-7.);pa_done=true
	for i in coins.size():
		var n:int=22 if jackpot else 10 if win else 0
		var t:=age-float(i)*.055
		coins[i].visible=i<n and t>=0.
		if not coins[i].visible:continue
		var side:=sin(float(i)*2.399)*.16
		var p:Vector3
		if i%3==0:
			p=Vector3(side,maxf(.365,.455-3.8*t*t),.413+sin(i*.7)*.036)
		else:
			var travel:=minf(t,.72)
			p=Vector3(side+cos(i*2.7)*travel*.33,.415+(1.05+sin(i)*.15)*t-4.9*t*t,.51+(.85+sin(i*1.3)*.36)*travel)
			p.y=maxf(_floor_y(p),p.y)
		coins[i].position=p;coins[i].rotation=Vector3(minf(t,.74)*8.+i, i*1.4,minf(t,.74)*5.)
		if i%3!=0 and t>=.74:coins[i].rotation=Vector3(.08*sin(i),i*1.4,0.)
	for i in confetti.size():
		var t:=age-float(i%9)*.055;var a:=float(i)*2.399
		var p:=Vector3(.08*sin(a)+cos(a)*t*1.05,1.96+(1.8+sin(a*2.)*.55)*t-2.7*t*t,.30+sin(a)*t*.95+t*.35)
		confetti[i].visible=jackpot and t>=0. and t<1.8 and i<int([16,28,40,48][clampi(int(world.graphics_quality),0,3)])
		if confetti[i].visible:
			confetti[i].position=p;confetti[i].rotation=Vector3(t*7.+a,t*3.+a,t*9.)
	for i in park_lights.size():
		var flash:float=float((int(age*5.)+i)%3==0) if jackpot and world.power>.2 else 0.
		park_lights[i].light_energy=flash*2.8
		park_lights[i].visible=flash>0.
		park_lights[i].light_color=Color("ffad62") if (i%2)==0 else Color("f48e9a")

func present(data:Node,delta:float)->void:
	_anim+=delta
	var playing:bool=data.slot_owner!=0
	var jam:bool=playing and data.slot_jammed
	var elapsed:float=maxf(0.,data.slot_spin_span-data.slot_timer)
	var age:float=data.slot_fx_duration()-data.slot_fx_time
	for i in 3:
		var phase:=angle(str(data.slot_result[i]))
		if playing and not jam and data.slot_plan.size()==3:
			phase=reel_angle(str(data.slot_result[i]),str(data.slot_plan[i]),elapsed,data.reel_stop(i),i)
		elif jam and i==1:phase+=.12+.05*sin(_anim*24.)
		reels[i].rotation.x=phase
		tilters[i].rotation.z=lerpf(tilters[i].rotation.z,.13 if jam and i==1 else 0.,minf(1.,delta*10.))
		buttons[i].position.y=lerpf(buttons[i].position.y,.842 if playing and int(data.slot_bet)==[10,25,50][i] else .862,minf(1.,delta*12.))
	handle.rotation.z=lerpf(handle.rotation.z,-1.21 if playing else -.33,minf(1.,delta*8.))
	var hit:float=data.slot_hit_time
	var shake:=sin(_anim*27.)*.014*float(jam)+sin(hit*47.)*.075*clampf(hit/.42,0.,1.)
	rotation.z=shake;position.x=shake*.13
	if dent_seen!=data.slot_dents:
		dent_seen=data.slot_dents;dent.mesh=_dent_mesh(dent_seen)
	smoke.emitting=jam
	var active:bool=data.slot_fx_time>0.
	var win:bool=active and data.slot_fx_multiplier>0
	var loss:bool=active and data.slot_fx_multiplier==0
	var jackpot:bool=win and data.slot_fx_multiplier==4
	display.text="KLEMMT\n[E] DRAUFHAUEN" if jam else "ALARM · WARTEN" if data.slot_lock>0. else str(data.slot_last).replace(" · ","\n")
	notice.text="777 · KASSE KAPUTT!" if jackpot else "[E] SCHLAG HILFT" if jam else "NICHT SCHLAGEN"
	var powered:bool=world.power>.2
	display.modulate=Color("ffe0a2") if powered else Color("7e745a")
	reel_light.light_energy=.34 if powered else 0.
	for i in lamps.size():
		var step:=int(age*12.) if win else int(elapsed*12.)
		var chase:bool=(i+step)%5<2 if win else (i+step)%7==0 if playing else false
		var strength:=1.40 if jackpot and chase else .80 if chase else .19
		if jam:strength=.07 if (int(_anim*8.)+i)%3==0 else .30
		if loss or not powered:strength=0.
		lamps[i].emission_energy_multiplier=strength
		lamps[i].albedo_color=lamp_colors[i].lerp(Color("28211c"),.78 if strength<=.09 else 0.)
	_fx(data,age)
