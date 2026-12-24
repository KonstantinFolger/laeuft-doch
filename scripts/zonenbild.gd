extends Node3D
## Rein sichtbare Kulisse an den bestehenden Attraktionsstandorten.
## Große Dekostücke nur außerhalb der Fahr- und Fußwege; keine neuen Benutzen-Punkte.
var world: Node
var zones: Dictionary={}
var materials: Dictionary={}
var meshes: Dictionary={}

func build(w: Node) -> void:
	world=w
	_wheel()
	_coaster()
	_haunt()
	_booths()
	_depot()
	_entry()
	_service_detail()

func _zone(name: String) -> Node3D:
	var node:=Node3D.new()
	node.name=name
	add_child(node)
	zones[name]=node
	return node

func _mat(c: Color, rough:=.65, metal:=0.) -> StandardMaterial3D:
	var key: String="%s:%s:%s"%[c,rough,metal]
	if not materials.has(key):
		var m:=StandardMaterial3D.new()
		m.albedo_color=c
		m.roughness=rough
		m.metallic=metal
		materials[key]=m
	return materials[key]

func _visual(parent:Node3D, mesh:Mesh, pos:Vector3, mat:Material) -> MeshInstance3D:
	var mi:=MeshInstance3D.new()
	mi.mesh=mesh
	mi.material_override=mat
	mi.position=pos
	mi.layers=1
	parent.add_child(mi)
	return mi

func _box(parent:Node3D,pos:Vector3,size:Vector3,color:Color,yaw:=0.,rounded:=false) -> MeshInstance3D:
	var key: String="%s:%s"%[size,rounded]
	if not meshes.has(key):
		if rounded:
			meshes[key]=world._beveled_box(size)
		else:
			var mesh:=BoxMesh.new()
			mesh.size=size
			meshes[key]=mesh
	var mi:=_visual(parent,meshes[key],pos,_mat(color))
	mi.rotation.y=yaw
	return mi

func _cyl(parent:Node3D,pos:Vector3,r:float,h:float,col:Color,metal:=0.) -> MeshInstance3D:
	var key: String="cyl:%s:%s"%[r,h]
	if not meshes.has(key):
		var mesh:=CylinderMesh.new()
		mesh.top_radius=r
		mesh.bottom_radius=r
		mesh.height=h
		mesh.radial_segments=16
		meshes[key]=mesh
	return _visual(parent,meshes[key],pos,_mat(col,.48,metal))

func _board(parent:Node3D,pos:Vector3,yaw:float,title:String,sub:String,w:float,col:Color) -> void:
	var plate:=Node3D.new()
	plate.position=pos
	plate.rotation.y=yaw
	parent.add_child(plate)
	_box(plate,Vector3.ZERO,Vector3(w,.64,.09),col,0,true)
	_box(plate,Vector3(0,0,.052),Vector3(w-.09,.55,.018),Color("292b2d"))
	var text:Label3D=world.label(title,minf(.19,w/(title.length()*.67+1)),Color("ffe6b4"),plate)
	text.position=Vector3(0,.12,.071)
	text.outline_size=3
	var small:Label3D=world.label(sub,minf(.105,w/(sub.length()*.67+1)),Color("ded4b6"),plate)
	small.position=Vector3(0,-.135,.071)

func _stand_board(parent: Node3D,pos:Vector3,yaw:float,title:String,sub:String,w:float,col:Color) -> void:
	_board(parent,pos,yaw,title,sub,w,col)
	var ground_y:float=world.ground_height(pos.x,pos.z)
	var h:=maxf(.10,pos.y-ground_y-.26)
	var base:=Basis(Vector3.UP,yaw)
	for side in [-1,1]:
		var p:=Vector3(pos.x,ground_y+h*.5,pos.z)+base*Vector3(w*.32*side,0,0)
		_box(parent,p,Vector3(.095,h,.095),Color("5b5140"),yaw,true)


func _clutter_safe(p: Vector3)->bool:
	var margin: Vector2=world.gelaende.margins(Vector2(p.x,p.z))
	return margin.x>3.1 and margin.y>1.65


func _crate(parent:Node3D,p:Vector3,s:float,yaw:=0.) -> void:
	if not _clutter_safe(p): return
	p.y=world.ground_height(p.x,p.z)+.015
	var root:=Node3D.new()
	root.position=p
	root.rotation.y=yaw
	parent.add_child(root)
	_box(root,Vector3(0,s*.38,0),Vector3(s,s*.76,s*.82),Color("72523b"),0,true)
	for k in [-1,1]:
		_box(root,Vector3(k*s*.32,s*.38,s*.43),Vector3(s*.10,s*.76,.035),Color("473c33"))
		_box(root,Vector3(k*s*.32,s*.38,-s*.43),Vector3(s*.10,s*.76,.035),Color("473c33"))
	_box(root,Vector3(0,.64*s,.43*s),Vector3(s*.87,.045,.02),Color("ae8854"))
	var shape:=BoxShape3D.new()
	shape.size=Vector3(s,s*.76,s*.82)
	world._shape(world._solid,shape,Transform3D(Basis(Vector3.UP,yaw),p+Vector3.UP*s*.38))

func _drum(parent:Node3D,p:Vector3,col:Color) -> void:
	if not _clutter_safe(p):return
	p.y=world.ground_height(p.x,p.z)+.015
	_cyl(parent,p+Vector3.UP*.43,.29,.86,col,.32)
	for h in [.16,.72]: _cyl(parent,p+Vector3.UP*h,.303,.065,Color("343e3b"),.55)
	_cyl(parent,p+Vector3.UP*.865,.28,.02,Color("6c716a"),.5)
	_cyl(parent,p+Vector3(.10,.886,0),.06,.023,Color("b29b65"),.7)
	var shape:=CylinderShape3D.new()
	shape.radius=.30
	shape.height=.86
	world._shape(world._solid,shape,Transform3D(Basis.IDENTITY,p+Vector3.UP*.43))

func _wash(parent:Node3D,pos:Vector3,target:Vector3,col:Color,range_m:float,energy:float) -> void:
	# Sichtbare Fluter; Licht läuft über dasselbe Stromnetz.
	var bulb:=_box(parent,pos,Vector3(.31,.22,.21),Color("26312f"),0.,true)
	var aim:=target-pos
	if aim.length_squared()>.01: bulb.look_at(target)
	var lens:=_box(bulb,Vector3(0,0,-.119),Vector3(.24,.15,.035),col)
	var m:=ShaderMaterial.new()
	m.shader=preload("res://shaders/kirmes/fahrlicht.gdshader")
	m.set_shader_parameter("farbe",col)
	m.set_shader_parameter("strahlkraft",1.7)
	m.set_shader_parameter("lauf",false)
	lens.material_override=m
	var light:=SpotLight3D.new()
	light.light_color=col
	light.light_energy=energy
	light.spot_range=range_m
	light.spot_angle=42.0
	light.spot_angle_attenuation=.72
	light.light_volumetric_fog_energy=.22
	parent.add_child(light)
	light.position=pos
	light.look_at(target)
	world.grid_lights.append([light,energy])

func _wheel() -> void:
	var z:=_zone("RiesenradDekor")
	# Dekoration innerhalb der Stützen-/Sockelfläche, außerhalb der Laufwege.
	var hub:Vector3=world.v3(world.data["wheel"])
	var g: float=world.ground_height(hub.x,hub.z)
	for side in [-1,1]:
		var pos:=Vector3(hub.x+float(side)*5.3,g+.35,hub.z+2.6)
		_wash(z,pos,hub+Vector3(0,3.8,0),Color("ffc36d") if side<0 else Color("63d5ce"),24.,4.7)
	var p:=Vector3(71,-1.92,12.3)
	_crate(z,p,.58,.23)
	_crate(z,p+Vector3(.68,0,0),.45,-.18)
	_drum(z,Vector3(72,-1.92,11.8),Color("585c53"))
	_stand_board(z,Vector3(64.5,-.33,9.85),PI,"HÖHENANGST?","Bitte erst oben melden.",2.5,Color("79372e"))

func _coaster() -> void:
	var z:=_zone("AchterbahnDekor")
	var roof:Vector3=world.v3(world.data["roof_sign"])
	_wash(z,roof+Vector3(-5,-1.4,1.1),roof+Vector3(0,.2,0),Color("ff9865"),13.,3.8)
	_wash(z,roof+Vector3(5,-1.4,1.1),roof+Vector3(0,.2,0),Color("72d8d0"),13.,3.2)
	_board(z,Vector3(58.5,13.85,-49.39),0.,"WILDE HILDE","Festhalten. Beschwerden unten.",2.8,Color("a24732"))
	_stand_board(z,Vector3(41.1,13.15,-49.65),0.,"ZUM PULT →","Rampe zur Plattform.",1.8,Color("704c35"))
	world._dyn_omni(Vector3(43.2,14.4,-50.8),Color("ffd19d"),2.6,6.8)
	for k in 3:
		_drum(z,Vector3(60.2+k*.63,12.05,-53.7),[Color("385c62"),Color("754f39"),Color("313d40")][k])
	_crate(z,Vector3(61.5,12.05,-54.4),.75,.12)
	# Warnstreifen am stationären Wartungsblock.
	for k in 6:
		_box(z,Vector3(60.0+k*.22,12.64,-53.3),Vector3(.10,.21,.03),Color("b89747"),-.23)

func _haunt() -> void:
	var z:=_zone("GeisterbahnDekor")
	for side in [-1,1]:
		var x:float=-55+side*7.9
		_wash(z,Vector3(x,2.38,-62.2),Vector3(x,5.5,-62.55),Color("8cceaa"),8.,2.8)
	_board(z,Vector3(-44.1,3.8,-67.3),PI*.5,"GARANTIERT GRUSELIG","Rückerstattung: HA HA.",1.9,Color("5b3956"))
	_stand_board(z,Vector3(-42.95,3.35,-62.25),0.,"SPUKPULT ↑","Seitlich nach hinten.",1.7,Color("4b3b58"))
	world._dyn_omni(Vector3(-43.0,4.0,-73.3),Color("b1e3ba"),1.8,5.4)
	for k in 3:
		_crate(z,Vector3(-64.5+k*.58,2.05,-62.2),.48,.15*k)
	_drum(z,Vector3(-64.1,2.05,-61.8),Color("676152"))
	# Dekorative Grabtafel an der Wand, kein neues Hindernis im Eingang.
	var plaque:=_box(z,Vector3(-63.8,3.30,-62.45),Vector3(.63,1.05,.10),Color("625d60"),0,true)
	var t:Label3D=world.label("R.I.P.\nTÜV",.19,Color("b3b0a7"),plaque)
	t.position.z=.06

func _booths() -> void:
	var z:=_zone("BudenDekor")
	var menu:Dictionary={"KASSE":["TAGESKASSE","Schwarzgeld? Nur Kartenzahlung."],"BRATWURST":["WURST 4,50 €","Fast durchgegart."],"LOSBUDE":["HAUPTGEWINN","Wurde gestern gewonnen."],"GLÜHWEIN":["GLÜHWEIN 5 €","Mit oder ohne Schuss."],"ZUCKERWATTE":["ZUCKERWATTE","Zähne sind Privatsache."],"MANDELN":["MANDELN 3,50 €","Kann Spuren von Nüssen enthalten."],"CREPES":["CRÊPES 5 €","Heute einmal nicht verbrannt."],"SCHIESSBUDE":["TREFFEN ERLAUBT","Waffe schießt daneben."]}
	var colors:Dictionary={"KASSE":Color("eec687"),"BRATWURST":Color("f9a564"),"LOSBUDE":Color("f1a4b8"),"GLÜHWEIN":Color("f5b689"),"ZUCKERWATTE":Color("f4afd7"),"MANDELN":Color("eeb582"),"CREPES":Color("fff2ad"),"SCHIESSBUDE":Color("8cd9e5")}
	for sign in world.data["signs"]:
		var n:String=sign["name"]
		if not menu.has(n):continue
		var yaw:float=sign["yaw"]
		var basis:=Basis(Vector3.UP,yaw)
		var p: Vector3=world.v3(sign["counter"])
		var title:Array=menu[n]
		# Kleines Angebotsbrett direkt an der vorhandenen Thekenfront.
		_board(z,p+basis*Vector3(0,-.59,.23),yaw,title[0],title[1],minf(2.40,float(sign["w"])*.66),Color("654a36"))
		world._dyn_omni(p+basis*Vector3(.55,1.15,.42),colors[n],1.2,3.25)
		# Warm light on the pavement, not just inside the booth.
		var walkway:=p+basis*Vector3(0,1.48,1.32)
		world._dyn_omni(walkway,Color("ffd19d"),3.2,5.6)
		_counter_details(z,p,basis,float(sign["w"]),n)

func _counter_details(z:Node3D,p:Vector3,b:Basis,w:float,kind:String)->void:
	# All pieces sit on the counter; no added collider in the player's path.
	var left:=p+b*Vector3(-w*.26,.08,-.06)
	var right:=p+b*Vector3(w*.24,.09,-.09)
	_box(z,left,Vector3(.42,.055,.28),Color("473b2d"),b.get_euler().y,true)
	for j in 3:
		var cup:=left+b*Vector3((j-1)*.12,.105,-.018)
		_cyl(z,cup,.046,.16,Color("eadaa7") if j%2==0 else Color("ad8051"))
		_cyl(z,cup+Vector3.UP*.075,.052,.025,Color("e4c28a"))
	if kind in ["BRATWURST","CREPES","MANDELN"]:
		_box(z,right,Vector3(.45,.065,.30),Color("8f9690"),b.get_euler().y,true)
		for j in 4:_cyl(z,right+b*Vector3((j-1.5)*.084,.055,0),.040,.095,Color("a96d37"))
	elif kind in ["LOSBUDE","SCHIESSBUDE","ZUCKERWATTE"]:
		for j in 3:
			var at:=right+b*Vector3((j-1)*.14,.095,0)
			_box(z,at,Vector3(.10,.18,.10),[Color("c54e45"),Color("eac263"),Color("4e938f")][j],b.get_euler().y,true)
	else:
		_box(z,right,Vector3(.37,.14,.23),Color("654c41"),b.get_euler().y,true)
		_box(z,right+Vector3.UP*.085,Vector3(.33,.025,.18),Color("a9a18b"),b.get_euler().y)
	# Paper signs and little packaging make counters look lived-in.
	for j in 3:_box(z,p+b*Vector3((j-1)*.17,.029,-.12),Vector3(.13,.009,.08),Color("cab98d"),b.get_euler().y+.12*j)

func _depot() -> void:
	var z:=_zone("BetriebshofDekor")
	for k in 3: _drum(z,Vector3(13.55+k*.71,.04,-39.55),[Color("715e39"),Color("385c62"),Color("754f39")][k])
	for k in 2: _crate(z,Vector3(-.2+k*.81,.05,-38.9),.67,k*.2)
	for k in 4:
		var mesh:=TorusMesh.new()
		mesh.inner_radius=.22
		mesh.outer_radius=.37
		mesh.rings=20
		mesh.ring_segments=10
		_visual(z,mesh,Vector3(14.55,1.22+k*.15,-38.9),_mat(Color("30332f"),.84))
	_board(z,Vector3(9.4,1.62,-37.72),PI,"ERSATZTEILE","Wenn es passt, ist es richtig.",2.1,Color("704b2e"))
	_wash(z,Vector3(13.75,.25,-38.15),Vector3(7,1.6,-32),Color("ffc77c"),13.5,3.4)
	# Light across the walking lanes, deliberately no new pole in the cart route.
	for at in [Vector3(2.2,2.9,-36.8),Vector3(11.9,3.05,-31.0),Vector3(6.6,3.2,-26.0)]:
		world._dyn_omni(at,Color("ffca88"),3.3,9.)
	for p in [Vector3(14.5,0,-36.9),Vector3(-.6,0,-36.9),Vector3(14.7,0,-23.9),Vector3(-.7,0,-24.3)]:
		_crate(z,p,.61,.12)
	# Spare wheels and tool cases against the fence, no invisible barriers.
	for k in 4:
		var at:=Vector3(13.95+.56*k,.24,-39.4)
		var m:=TorusMesh.new()
		m.inner_radius=.13
		m.outer_radius=.26
		m.rings=24
		m.ring_segments=12
		var wheel:=_visual(z,m,at,_mat(Color("303331"),.83))
		wheel.rotation.x=PI*.5
	for k in 3:
		_box(z,Vector3(9.7+.31*k,.36,-39.4),Vector3(.29,.27,.25),Color("68483b"),.18*k,true)

func _entry() -> void:
	var z:=_zone("EingangDekor")
	for i in [-1,1]:
		var x:float=-49+i*3.4
		_wash(z,Vector3(x,.23,26.8),Vector3(x,3.9,27.1),Color("ffbb72") if i<0 else Color("8fe1cd"),7.,3.)
	_stand_board(z,Vector3(-52.75,1.35,27.18),0.,"KIRMESREGELN","Betreten auf eigene Gefahr.",1.6,Color("80543b"))
	_stand_board(z,Vector3(-45.15,1.35,27.18),0.,"KEIN UMTAUSCH","Auch nicht für gute Laune.",1.6,Color("80543b"))

# Flache Bodenstücke und Kabel bleiben außerhalb der Transport- und
# Interaktionskorridore. Die Höhen kommen an jeder Ecke aus dem echten Boden.
func _ground_patch(parent:Node3D,p:Vector2,size:Vector2,yaw:float,c:Color)->void:
	var verts:=PackedVector3Array()
	for corner in [Vector2(-1,-1),Vector2(1,-1),Vector2(-1,1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
		var q:Vector2=p+(corner*size*.5).rotated(yaw)
		verts.append(Vector3(q.x,world.ground_height(q.x,q.y)+.018,q.y))
	var mesh:=ArrayMesh.new()
	var a:=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=verts
	a[Mesh.ARRAY_NORMAL]=PackedVector3Array([Vector3.UP,Vector3.UP,Vector3.UP,Vector3.UP,Vector3.UP,Vector3.UP])
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	var mi:=_visual(parent,mesh,Vector3.ZERO,_mat(c,.96))
	mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _service_detail()->void:
	var z:=_zone("Wartungsspuren")
	var rng:=RandomNumberGenerator.new()
	rng.seed=40122
	# Verblasste Markierungen für Teileablage, ohne neue Fahrspuren vorzutäuschen.
	for pos:Vector2 in [Vector2(70,-78),Vector2(33,-80),Vector2(78,-82),Vector2(70,13),Vector2(77,12)]:
		if not _clutter_safe(Vector3(pos.x,0,pos.y)):continue
		for side in [-1,1]:
			for i in 6:
				_ground_patch(z,pos+Vector2(side*.88,(i-2.5)*.24),Vector2(.065,.19),rng.randf_range(-.07,.07),Color("ae945c").darkened(rng.randf_range(0,.23)))
			for i in 5:
				_ground_patch(z,pos+Vector2((i-2)*.34,side*.77),Vector2(.27,.064),rng.randf_range(-.06,.06),Color("a58b59"))
		var y:float=world.ground_height(pos.x,pos.y)
		# Aufgerollte Ersatzleitung, wenige Zentimeter dick und rein optisch.
		var coil:=TorusMesh.new()
		coil.inner_radius=.31
		coil.outer_radius=.37
		coil.rings=29
		coil.ring_segments=12
		for k in 3:
			_visual(z,coil,Vector3(pos.x,y+.035+k*.048,pos.y),_mat(Color("303938"),.82))
	# Kleine Kassenbons/alte Eintrittszettel in den ruhigen Rändern.
	for region:Rect2 in [Rect2(45,-85,35,36),Rect2(48,-6,32,20),Rect2(-75,-20,45,43)]:
		for i in 90:
			var p:=region.position+Vector2(rng.randf()*region.size.x,rng.randf()*region.size.y)
			if not _clutter_safe(Vector3(p.x,0,p.y)):continue
			# Der Hauptplatz hat eine erhöhte Spiegel-Ebene. Abstand nur 1 cm
			# darüber statt die Spiegelung zu überschreiben.
			var size:=Vector2(rng.randf_range(.07,.17),rng.randf_range(.10,.24))
			_ground_patch(z,p,size,rng.randf()*TAU,[Color("bfb490"),Color("c4a4a0"),Color("b39b62")][i%3])
