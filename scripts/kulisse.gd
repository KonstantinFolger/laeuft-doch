extends Node3D
## Eigenes, prozedurales Modellierskript für die ergänzende Kulisse.
## Nur sichtbare Geometrie, keine Kollisionsänderungen.
var world:Node
var _materials:Dictionary={}
var _sphere:SphereMesh

func build(w:Node)->void:
	world=w
	name="KirmesKulisse"
	_sphere=SphereMesh.new()
	_sphere.radius=.5
	_sphere.height=1.
	_sphere.radial_segments=24
	_sphere.rings=14
	_haunted()
	_fence()

func _material(color:Color,metal:=0.,rough:=.68)->Material:
	var key:="%s:%s:%s"%[color,metal,rough]
	if not _materials.has(key):
		var m:=StandardMaterial3D.new()
		m.albedo_color=color
		m.metallic=metal
		m.roughness=rough
		m.cull_mode=BaseMaterial3D.CULL_DISABLED
		_materials[key]=m
	return _materials[key]

func _piece(mesh:Mesh,pos:Vector3,material:Material)->MeshInstance3D:
	var m:=MeshInstance3D.new()
	m.mesh=mesh
	m.material_override=material
	m.position=pos
	m.layers=1
	add_child(m)
	return m

func _oval(pos:Vector3,size:Vector3,color:Color,angle:=0.,metal:=0.)->MeshInstance3D:
	var m:=_piece(_sphere,pos,_material(color,metal))
	m.scale=size
	m.rotation.z=angle
	return m

func _bar(a:Vector3,b:Vector3,width:float,depth:float,color:Color)->void:
	var v:=b-a
	var m:=_piece(world._beveled_box(Vector3(width,v.length()+.045,depth)),(a+b)*.5,_material(color,.12))
	m.quaternion=Quaternion(Vector3.UP,v.normalized())

func _polygon(poly:PackedVector2Array,z:float,depth:float,material:Material)->MeshInstance3D:
	# Extruded hand-shaped panel (not a billboard). Both faces and edge walls.
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ix:=Geometry2D.triangulate_polygon(poly)
	for i in range(0,ix.size(),3):
		for k in [ix[i],ix[i+1],ix[i+2]]:
			st.add_vertex(Vector3(poly[k].x,poly[k].y,z+depth))
		for k in [ix[i+2],ix[i+1],ix[i]]:
			st.add_vertex(Vector3(poly[k].x,poly[k].y,z))
	for i in poly.size():
		var a:=poly[i]
		var b:=poly[(i+1)%poly.size()]
		for p in [Vector3(a.x,a.y,z),Vector3(b.x,b.y,z),Vector3(a.x,a.y,z+depth),Vector3(a.x,a.y,z+depth),Vector3(b.x,b.y,z),Vector3(b.x,b.y,z+depth)]:
			st.add_vertex(p)
	st.generate_normals()
	return _piece(st.commit(),Vector3.ZERO,material)

func _haunted()->void:
	# Altdeutsche Schaubuden-Kulisse: gezacktes Dachprofil mit Messingrand
	# und zwei wirklich modellierten, bemalten Fratzen über dem alten Wandbild.
	var roof:=PackedVector2Array()
	for i in 41:
		var x:=-65.+i*.5
		var t:=(x+55.)/10.
		var y:=6.35+1.00*exp(-pow(t*3.,2.))+.55*cos(t*PI*2.)*cos(t*PI*2.)
		roof.append(Vector2(x,y))
	roof.append(Vector2(-45,6.12))
	roof.append(Vector2(-65,6.12))
	_polygon(roof,-62.91,.37,_material(Color("43313b"),.13))
	for i in 40:
		var a:=roof[i]
		var b:=roof[i+1]
		_bar(Vector3(a.x,a.y,-62.49),Vector3(b.x,b.y,-62.49),.105,.125,Color("c39152"))
		if i%2==0:
			world._round_globe(Vector3(a.x,a.y-.16,-62.42),Color("eac27a"),.069)
	for side in [-1,1]:
		var x:float=-55.+float(side)*7.35
		var front:=Vector3(x,4.35,-62.24)
		# Rounded cheek masses, arched hollow-looking eyes and protruding mouth.
		_oval(front,Vector3(2.85,3.10,.64),Color("7daba0"))
		_oval(front+Vector3(0,.20,.17),Vector3(2.42,2.50,.50),Color("9fbca7"))
		for eye in [-1,1]:
			var p:=front+Vector3(.51*eye,.44,.42)
			_oval(p,Vector3(.76,.78,.22),Color("182a2e"),eye*.30)
			_oval(p+Vector3(.055*eye,-.04,.10),Vector3(.25,.33,.10),Color("ce7542"),eye*.22)
			_oval(front+Vector3(eye*.86,-.29,.34),Vector3(.64,.55,.27),Color("698982"),eye*.16)
		_oval(front+Vector3(0,-.52,.40),Vector3(.95,1.18,.25),Color("20232b"))
		for j in 4:
			_oval(front+Vector3(-.25+j*.17,-.22,.52),Vector3(.145,.26,.12),Color("d4c7a6"))
		for j in 3:
			_oval(front+Vector3(-.20+j*.20,-.94,.52),Vector3(.17,.18,.12),Color("c6bea4"))
		# Hand painted crack, slightly raised with narrow dark edging.
		for j in 3:
			var a:=front+Vector3(side*(.21+.08*j),1.23-j*.21,.34+j*.025)
			var b:=front+Vector3(side*(.32-.12*(j%2)),1.02-j*.21,.37+j*.025)
			_bar(a,b,.037,.025,Color("4b716c"))
	# Actual side door: no mesh across the opening below its lintel.
	for z in [-78.47,-75.53]:
		_bar(Vector3(-44.77,2.05,z),Vector3(-44.77,4.63,z),.14,.24,Color("b08047"))
		for i in 6:
			world._round_globe(Vector3(-44.60,2.27+i*.42,z),Color("9ce4ae"),.067)
	_bar(Vector3(-44.72,4.68,-78.47),Vector3(-44.72,4.68,-75.53),.14,.22,Color("b08047"))
	# Framed sign points directly at the real opening; visible from the path.
	var board:=_piece(world._beveled_box(Vector3(2.72,.47,.12)),Vector3(-44.68,5.02,-77),_material(Color("2a4437"),.16))
	board.rotation.y=PI*.5
	var title:Label3D=world.label("EINGANG",.27,Color("dfd5ae"),board)
	title.position.z=.077
	world._dyn_omni(Vector3(-44.12,3.9,-77),Color("b0dfb0"),2.4,6.2)

func _fence()->void:
	# Windschutz-Gewebe in wenigen unregelmäßig verteilten Abschnitten.
	# Bleibt innerhalb der vorhandenen 0,30m starken Zaunbox (auch bei Sturm).
	var rng:=RandomNumberGenerator.new()
	rng.seed=41712
	for ix in [48,50,51,52,53]:
		var c:Dictionary=world.data["colliders"][ix]
		var p:Vector3=world.v3(c["c"])
		var size:Vector3=world.v3(c["s"])
		var length:=maxf(size.x,size.z)
		var horizontal:=size.x>size.z
		var axis:=Vector3.RIGHT if horizontal else Vector3.BACK
		var across:=Vector3.BACK if horizontal else Vector3.RIGHT
		var start:=-length*.5+4.
		while start+5.<length*.5:
			var span:=rng.randf_range(3.2,6.5)
			if start+span>length*.5-2.:break
			var base:=p+axis*start
			base.y=.72+rng.randf_range(.0,.32)
			var cloth:=Color("525e4c") if ix%2==0 else Color("534638")
			var st:=SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for i in 12:
				var a:=i/12.
				var b:=(i+1)/12.
				for pair in [Vector2(a,0),Vector2(b,0),Vector2(a,1),Vector2(a,1),Vector2(b,0),Vector2(b,1)]:
					var f:float=pair.x
					var h:float=pair.y
					var drape:=sin(f*PI)*.18
					var corrugation:=.044*sin(f*PI*16.)*sin(h*PI)
					var v:=base+axis*(f*span)+Vector3.UP*(h*(1.65-drape)) + across*corrugation
					st.set_color(cloth.lightened(rng.randf_range(-.025,.035)))
					st.add_vertex(v)
			st.generate_normals()
			var mat:=StandardMaterial3D.new()
			mat.vertex_color_use_as_albedo=true
			mat.vertex_color_is_srgb=true
			mat.roughness=.94
			mat.cull_mode=BaseMaterial3D.CULL_DISABLED
			var tarp:=_piece(st.commit(),Vector3.ZERO,mat)
			tarp.name="Windschutz"
			# Straps only; not a new barrier or extra rail.
			for k in 5:
				var at:=base+axis*(k*span/4.)
				_bar(at,at+Vector3.UP*1.7,.045,.047,Color("252f28"))
			start+=span+rng.randf_range(13.,31.)
