extends Node3D
## Lesbare Wegweiser aus der Welt, keine Kartenmarker und keine neue Spielmechanik.
## Bernstein: Hauptweg. Türkis: Riesenrad. Violett: Wald. Orange: Abkürzungen/Gefahr.
const Gelaende := preload("res://scripts/gelande.gd")
const MAIN := Color("efbf76")
const EAST := Color("75d7c6")
const WOOD := Color("ceafe9")
const RISK := Color("ef9852")
const HILL := [Vector2(16,-32),Vector2(16,-39),Vector2(13,-54),Vector2(24,-66),Vector2(32,-69),Vector2(42,-67),Vector2(39.5,-56),Vector2(39,-45)]
const FORD := [Vector2(7,-32),Vector2(7,-24),Vector2(30,-20),Vector2(42,-15),Vector2(50,-10),Vector2(58,-5),Vector2(63,-1)]
const WIDTH := 2.45
const ROW := .40
var world: Node3D
var sign_sites: Array[Vector2] = []
var reflector_sites: Array[Vector2] = []
var material_cache := {}
var lamp_count := 0
var _reflectors := {}
var _shell_mesh: ArrayMesh
var _face_mesh: ArrayMesh
var _arrow_mesh: ArrayMesh
var _post_mesh: CylinderMesh
var _rivet_mesh: SphereMesh


func build(w: Node3D) -> void:
	if world != null: return
	world = w
	name = "Wegweisung"
	# Beim Zusammenführen die exakten, vom Gelände verwendeten Wegpunkte lesen.
	var cuts: Array = world.gelaende.get_script().get_script_constant_map().get("CART_SHORTCUTS",[HILL,FORD])
	var hill: Array = cuts[0]
	var ford: Array = cuts[1]
	var road_a: Array = Gelaende.ROUTES[0]
	var loop: Array = Gelaende.ROUTES[1]
	var woods: Array = Gelaende.ROUTES[2]
	var spur: Array = Gelaende.ROUTES[3]
	var bridge: Array = Gelaende.PATHS[0]
	var wurm := Vector2(-46,-4)
	var hof := Vector2(7,-32)
	var rad := Vector2(62,0)
	var hilde := Vector2(64,-49)
	var spuk := Vector2(-42,-63)
	# Endpunkte sind die wirklichen Bedien-/Serviceorte; Meter gerundet auf 5 m.
	var hof_hilde := _concat(loop.slice(0,10),[hilde])
	var hof_rad := _concat(_reverse(loop.slice(12)),spur.slice(1),[rad])
	var hof_wald := _concat(woods.slice(0,7),[spuk])
	var hof_hill := _concat([hof],hill,loop.slice(5,10))
	hof_hill.append(hilde)
	var hill_entry := _entry("HILDE KURZWEG",RISK,"Steile Spur",hof_hill)
	if hill_entry.distance >= _entry("",MAIN,"",hof_hilde).distance:
		hill_entry.title = "HILDE HANGSPUR"
	var hof_ford := _concat(ford,[rad])
	_sign("Kreuzung_West",road_a[3],Vector2(-40,-20),Vector2(0,1),[
		_entry("DREHWURM",MAIN,"Hauptplatz",[road_a[3],wurm]),
		_entry("BETRIEBSHOF",MAIN,"Fahrweg",road_a.slice(3)),
		_entry("GEISTERBAHN",WOOD,"Waldweg",_concat(_reverse(woods.slice(6)),[spuk]))])
	_sign("Verteiler_Hof",hof,Vector2(6,-26),Vector2(-1,0),[
		_entry("WILDE HILDE",MAIN,"Fahrweg",hof_hilde),
		hill_entry,
		_entry("RIESENRAD",EAST,"Fahrweg",hof_rad),
		_entry("RAD KURZWEG",RISK,"Nasse Furt",hof_ford),
		_entry("GEISTERBAHN",WOOD,"Waldweg",hof_wald)])
	_sign("Kreuzung_Ost",loop[1],Vector2(19,-27),Vector2(-1,0),[
		_entry("WILDE HILDE",MAIN,"Fahrweg",_concat(loop.slice(1,10),[hilde])),
		_entry("BETRIEBSHOF",MAIN,"Fahrweg",[loop[1],hof]),
		_entry("HILDE HANGSPUR",RISK,"Steile Spur",_concat([loop[1]],hof_hill.slice(1))),
		_entry("RIESENRAD",EAST,"Fahrweg",_concat([loop[1]],hof_rad))])
	_sign("Kreuzung_Riesenrad",spur[0],Vector2(60,-17),Vector2(-1,0),[
		_entry("RIESENRAD",EAST,"Zufahrt",_concat(spur,[rad])),
		_entry("BETRIEBSHOF",MAIN,"Fahrweg",loop.slice(12)),
		_entry("WILDE HILDE",MAIN,"Hangstraße",_concat(_reverse(loop.slice(9,13)),[hilde]))])
	# Fußgängerbrücke: auf beiden Ufern vor der Fahrbahn, nicht auf den Brückenplanken.
	_sign("Fussbruecke_West",bridge[1],Vector2(-28,-14),Vector2(-1,0),[
		_entry("BETRIEBSHOF",MAIN,"Zu Fuß",bridge.slice(1)),
		_entry("DREHWURM",MAIN,"Zu Fuß",_reverse(bridge.slice(0,2)))])
	_sign("Fussbruecke_Ost",bridge[2],Vector2(-8,-14),Vector2(1,0),[
		_entry("DREHWURM",MAIN,"Fußbrücke",_reverse(bridge.slice(0,3))),
		_entry("BETRIEBSHOF",MAIN,"Zu Fuß",bridge.slice(2))])
	_sign("Wackelbruecke_Ost",woods[4],Vector2(-13,-67),Vector2(1,0),[
		_entry("GEISTERBAHN",WOOD,"Wackelbrücke",_concat(woods.slice(4,7),[spuk])),
		_entry("BETRIEBSHOF",MAIN,"Wurzelweg",_reverse(woods.slice(0,5)))])
	_sign("Wackelbruecke_West",woods[5],Vector2(-33,-68),Vector2(-1,0),[
		_entry("BETRIEBSHOF",WOOD,"Wackelbrücke",_reverse(woods.slice(0,6))),
		_entry("GEISTERBAHN",WOOD,"Waldweg",[woods[5],woods[6],spuk])])
	_sign("Hilde_Zufahrt",Vector2(41.3,-50.8),Vector2(43.2,-46.5),Vector2(-1,1),[
		_entry("WILDE HILDE",MAIN,"Station",[Vector2(41.3,-50.8),Vector2(46,-51),hilde]),
		_entry("BETRIEBSHOF",MAIN,"Fahrweg",_concat([Vector2(41.3,-50.8)],_reverse(loop.slice(0,8)))),
		_entry("HOF ÜBER HANG",RISK,"Steile Spur",_concat([Vector2(41.3,-50.8)],_reverse(loop.slice(5,8)),_concat(_reverse(hill),[hof])))])
	_sign("Kurzweg_Hilde",hill[1],hill[1]+Vector2(-4,-2),Vector2(-1,1),[
		_entry("WILDE HILDE",RISK,"Steile Spur",_concat(hill.slice(1),loop.slice(5,10),[hilde])),
		_entry("BETRIEBSHOF",MAIN,"Zurück",_concat(_reverse(hill.slice(0,2)),[hof]))])
	_sign("Kurzweg_Furt",ford[1],Vector2(10,-22),Vector2(0,-1),[
		_entry("RIESENRAD",RISK,"Nasse Furt",_concat(ford.slice(1),[rad])),
		_entry("BETRIEBSHOF",MAIN,"Zurück",_reverse(ford.slice(0,2)))])
	_sign("Sattel",loop[2],Vector2(31,-21),Vector2(-1,-.3),[
		_entry("WILDE HILDE",MAIN,"Hangstraße",_concat(loop.slice(2,10),[hilde])),
		_entry("BETRIEBSHOF",MAIN,"Fahrweg",_reverse(loop.slice(0,3)))],true)
	# Emaillierte, niedrig stehende Wegmarken in der tatsächlichen Routenfarbe.
	_mark_path(road_a.slice(3),MAIN,3.8,11.0)
	_mark_path(loop.slice(0,9),MAIN,4.0,12.0)
	_mark_path(_concat(loop.slice(12),spur.slice(1)),EAST,4.0,10.5)
	_mark_path(woods.slice(1),WOOD,3.8,10.0)
	_mark_path(hill,RISK,3.6,8.0)
	_mark_path(ford,RISK,3.5,8.0)
	_mark_path(bridge,MAIN,2.4,8.0)
	_batch_markers()
	# Schwache lokale Pools, nur an den bislang schlechten Übergängen.
	for pair in [[Vector2(18,-35),RISK],[Vector2(20,-42),RISK],[Vector2(22,-46),RISK],[Vector2(46,-60),RISK],[Vector2(41,-17),EAST],[Vector2(-47,-39),WOOD]]:
		var p: Vector2 = _roadside(pair[0],pair[0]+Vector2(3.2,-2.5),2.85,1.8)
		if p != Vector2.INF: _lamp(p,pair[1])


func _concat(a: Array,b: Array,c: Array=[]) -> Array:
	var out := a.duplicate()
	out.append_array(b)
	out.append_array(c)
	return out


func _reverse(a: Array) -> Array:
	var out := a.duplicate()
	out.reverse()
	return out


func _entry(title: String,tint: Color,note: String,points: Array) -> Dictionary:
	var distance := 0.0
	for i in range(1,points.size()):
		var here: Vector2 = points[i-1]
		var there: Vector2 = points[i]
		var dy: float = world.ground_height(there.x,there.y)-world.ground_height(here.x,here.y)
		distance += Vector2(here.distance_to(there),dy).length()
	var arrow: Vector2 = points[1]-points[0]
	# No fantasy straight-line mileage; the signs use the planned route length.
	return {"title":title,"tint":tint,"note":note,"distance":maxi(5,int(round(distance/5.0))*5),"direction":arrow.normalized()}


func _ground(p: Vector2) -> Vector3:
	return world.safe_ground(Vector3(p.x,0,p.y),-.08)


func _clearance(p: Vector2) -> float:
	var minimum := minf(absf(p.x-Gelaende.creek_x(p.y))-3.2,9.)
	for shape in world.data["colliders"]:
		if not shape.has("c"): continue
		var q: Array = shape["c"]
		var delta := p-Vector2(q[0],q[2])
		if delta.length()>14.: continue
		if shape["t"]=="box":
			var dim: Array = shape["s"]
			var local := delta.rotated(float(shape.get("yaw",0)))
			var sep := (local.abs()-Vector2(dim[0],dim[2])*.5).max(Vector2.ZERO)
			minimum = minf(minimum,sep.length())
		elif shape["t"]=="cyl":
			minimum = minf(minimum,delta.length()-float(shape["r"]))
	# Existing lamps, temporary service sites and logistics-agent emergency Dixis.
	for old in [Vector2(43,-47.5),Vector2(68.5,12.5),Vector2(5.2,-40),Vector2(-14,-66),Vector2(-2,-47),Vector2(31,-41),Vector2(68,-9),Vector2(32,-10),Vector2(-34,-20),Vector2(16,-41),Vector2(33,-30),Vector2(26,-36),Vector2(30,-48),Vector2(44,-41),Vector2(63,-41)]:
		minimum=minf(minimum,p.distance_to(old)-.9)
	for item in world.data["lamps"]:
		var q: Array=item["pos"]
		minimum=minf(minimum,p.distance_to(Vector2(q[0],q[2]))-.45)
	for old in sign_sites:
		minimum=minf(minimum,p.distance_to(old)-1.5)
	return minimum


func _roadside(anchor: Vector2,preferred: Vector2,road_margin: float,path_margin: float) -> Vector2:
	var best := Vector2.INF
	var score := INF
	# Deterministisch, nie mitten auf Fahr- oder Fußwegen, nie im Bachbett.
	for radius in [0.,1.0,2.0,3.3,4.7,6.0]:
		for i in (1 if radius==0. else 16):
			var p: Vector2 = preferred+Vector2.from_angle(i*TAU/16.)*radius
			if not Gelaende.BOUNDS.grow(-3.).has_point(p): continue
			if anchor.distance_to(p)>11.: continue
			var margins: Vector2 = world.gelaende.margins(p)
			if margins.x<road_margin or margins.y<path_margin: continue
			if _clearance(p)<.7: continue
			var y := _ground(p).y
			var slope := 0.
			for d in [Vector2(.6,0),Vector2(-.6,0),Vector2(0,.6),Vector2(0,-.6)]:
				slope = maxf(slope,absf(_ground(p+d).y-y))
			if slope>.55: continue
			var s: float = p.distance_to(preferred)+.6*absf(y-_ground(anchor).y)+slope
			if s<score:
				score=s
				best=p
		if score<.35: break
	return best


func _mat(c: Color,glow: float=0.,metal: float=0.) -> StandardMaterial3D:
	var key := str(c)+str(glow)+str(metal)
	if material_cache.has(key): return material_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color=c
	m.roughness=.64
	m.metallic=metal
	if glow>0.:
		m.emission_enabled=true
		m.emission=c
		m.emission_energy_multiplier=glow
	material_cache[key]=m
	return m


func _mesh(parent: Node3D,geom: Mesh,material: Material,at: Vector3,scale_: Vector3=Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh=geom
	mi.material_override=material
	mi.position=at
	mi.scale=scale_
	mi.layers=1
	mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end=65.0
	mi.visibility_range_end_margin=3.0
	parent.add_child(mi)
	return mi


func _rounded_box(w: float,h: float,r: float,d: float) -> ArrayMesh:
	# Small chamfered/rounded auto-fabricated sheet, not a featureless cube.
	var pts := PackedVector2Array()
	for j in 4:
		var s := Vector2.from_angle(PI*.25+j*PI*.5).sign()
		var center := s*Vector2(w*.5-r,h*.5-r)
		for i in 5:
			pts.append(center+Vector2.from_angle(j*PI*.5+i*PI*.125)*r)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i+1)%pts.size()]
		for v in [Vector3(0,0,d*.5),Vector3(b.x,b.y,d*.5),Vector3(a.x,a.y,d*.5),Vector3(0,0,-d*.5),Vector3(a.x,a.y,-d*.5),Vector3(b.x,b.y,-d*.5),Vector3(a.x,a.y,d*.5),Vector3(b.x,b.y,d*.5),Vector3(a.x,a.y,-d*.5),Vector3(b.x,b.y,d*.5),Vector3(b.x,b.y,-d*.5),Vector3(a.x,a.y,-d*.5)]:
			surface.add_vertex(v)
	surface.generate_normals()
	return surface.commit()


func _arrow() -> ArrayMesh:
	if _arrow_mesh: return _arrow_mesh
	var p := [Vector2(-.043,-.114),Vector2(.043,-.114),Vector2(.043,.008),Vector2(.103,.008),Vector2(0,.122),Vector2(-.103,.008),Vector2(-.043,.008)]
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in [0,2,1,0,6,2,3,5,4,2,6,5,2,5,3]:
		s.add_vertex(Vector3(p[i].x,p[i].y,0))
	s.generate_normals()
	_arrow_mesh=s.commit()
	return _arrow_mesh


func _sign(id: String,anchor: Vector2,preferred: Vector2,facing: Vector2,rows: Array,meet:=false) -> void:
	var p := _roadside(anchor,preferred,3.5,1.9)
	if p==Vector2.INF:
		push_warning("Wegweiser ohne freien Rand: "+id)
		return
	sign_sites.append(p)
	var n := Node3D.new()
	n.name=id
	n.position=_ground(p)
	n.rotation.y=atan2(facing.x,facing.y)
	n.set_meta("anchor",anchor)
	n.set_meta("rows",rows)
	add_child(n)
	if not _shell_mesh:
		_shell_mesh=_rounded_box(WIDTH,ROW-.026,.055,.085)
		_face_mesh=_rounded_box(WIDTH-.085,ROW-.092,.038,.010)
		_post_mesh=CylinderMesh.new()
		_post_mesh.top_radius=.058
		_post_mesh.bottom_radius=.078
		_post_mesh.height=1.0
		_post_mesh.radial_segments=12
		_rivet_mesh=SphereMesh.new()
		_rivet_mesh.radius=.016
		_rivet_mesh.height=.032
		_rivet_mesh.radial_segments=8
		_rivet_mesh.rings=4
	var top := 1.14+rows.size()*ROW
	for x in [-.94,.94]:
		_mesh(n,_post_mesh,_mat(Color("4b514c"),0,.62),Vector3(x,top*.5,0),Vector3(1,top+.18,1))
		_mesh(n,_post_mesh,_mat(Color("a7a08a"),0,.58),Vector3(x,.13,0),Vector3(1.7,.35,1.7))
	for i in rows.size():
		var row: Dictionary=rows[i]
		var tint: Color=row.tint
		var center:=Vector3(0,top-.24-i*ROW,0)
		_mesh(n,_shell_mesh,_mat(tint.darkened(.13),.04,.23),center)
		for side in [-1,1]:
			var face := Node3D.new()
			face.position=center+Vector3(0,0,side*.048)
			face.rotation.y=PI if side==-1 else 0.
			n.add_child(face)
			_mesh(face,_face_mesh,_mat(tint.darkened(.82),.12,.08),Vector3.ZERO)
			var direction: Vector2 = row.direction
			var right: Vector2 = Vector2(cos(n.rotation.y),-sin(n.rotation.y))*side
			var ahead: Vector2 = -facing.normalized()*side
			var arr := _mesh(face,_arrow(),_mat(tint,.24),Vector3(-1.01,0,.017))
			arr.rotation.z=atan2(-direction.dot(right),direction.dot(ahead))
			var title: Label3D=world.label(row.title,.138,Color("fff2d6"),face)
			title.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
			title.visibility_range_end=34.0
			title.visibility_range_end_margin=2.0
			title.position=Vector3(-.84,.077,.022)
			var info: Label3D=world.label("%s  ·  ca. %d m"%[row.note,row.distance],.086,tint,face)
			info.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
			info.visibility_range_end=26.0
			info.visibility_range_end_margin=2.0
			info.position=Vector3(-.84,-.083,.022)
			for x in [-1.17,1.17]:
				_mesh(face,_rivet_mesh,_mat(Color("b1a995"),0,.63),Vector3(x,.116,.012))
			# Diagonal arrows are real meshes; unlike text arrows no font dependency.
	if meet:
		var plaque := _rounded_box(2.45,.49,.075,.09)
		_mesh(n,plaque,_mat(Color("4f625c"),.08,.22),Vector3(0,top+.26,0))
		for side in [-1,1]:
			var title: Label3D=world.label("TREFFPUNKT · SATTEL",.19,Color("ffe0aa"),n)
			title.position=Vector3(0,top+.26,side*.053)
			title.rotation.y=PI if side==-1 else 0.
		_lamp_head(n,Vector3(0,top+.70,0),MAIN,.28)
		_add_light(n,Vector3(0,top+.68,0),Color("ffcb88"),1.6,7.)


func _mark_path(path: Array,tint: Color,margin: float,spacing: float) -> void:
	var pts: PackedVector2Array=world.gelaende._smooth(path)
	var elapsed := 0.
	var next := spacing*.55
	var side := 1.
	for i in range(1,pts.size()):
		var a := pts[i-1]
		var b := pts[i]
		var length:= a.distance_to(b)
		if length<.001: continue
		while next<elapsed+length:
			var at:=a.lerp(b,(next-elapsed)/length)
			var tangent: Vector2=(b-a).normalized()
			var offset:=tangent.orthogonal()*side*margin
			var p := _roadside(at,at+offset,maxf(3.0,margin-.6),1.85)
			var unique := p!=Vector2.INF and p.distance_to(at)<margin+2.2
			if unique:
				for old in reflector_sites:
					if old.distance_to(p)<3.2:
						unique=false
						break
			if unique:
				reflector_sites.append(p)
				var group: Array=_reflectors.get(tint,[])
				group.append(Transform3D(Basis(Vector3.UP,atan2(tangent.x,tangent.y)),_ground(p)))
				_reflectors[tint]=group
			side *= -1.
			next+=spacing
		elapsed+=length


func _multimesh(title: String,mesh: Mesh,mat: Material,transforms: Array,height: float) -> void:
	var mm := MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=mesh
	mm.instance_count=transforms.size()
	var bounds:=AABB()
	for i in transforms.size():
		var xf: Transform3D=transforms[i]
		xf.origin.y+=height
		mm.set_instance_transform(i,xf)
		var a:=AABB(xf.origin-Vector3(.19,.62,.19),Vector3(.38,1.24,.38))
		bounds=a if i==0 else bounds.merge(a)
	mm.custom_aabb=bounds
	var mi:=MultiMeshInstance3D.new()
	mi.name=title
	mi.multimesh=mm
	mi.material_override=mat
	mi.layers=1
	mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("cpu_bounds",bounds)
	mi.set_meta("kind","Wegreflektoren")
	add_child(mi)


func _batch_markers() -> void:
	var all: Array=[]
	var stem:=CylinderMesh.new()
	stem.height=.77
	stem.top_radius=.054
	stem.bottom_radius=.074
	stem.radial_segments=10
	var lens:=CylinderMesh.new()
	lens.height=.12
	lens.bottom_radius=.073
	lens.top_radius=.085
	lens.radial_segments=10
	var cap:=SphereMesh.new()
	cap.radius=.085
	cap.height=.17
	cap.radial_segments=10
	cap.rings=5
	var i:=0
	for color in _reflectors:
		var group: Array=_reflectors[color]
		all.append_array(group)
		_multimesh("Reflektoren_%d"%i,lens,_mat(color,.48,.08),group,.72)
		_multimesh("Kappen_%d"%i,cap,_mat(color.darkened(.35),.06,.40),group,.79)
		i+=1
	_multimesh("Pfosten",stem,_mat(Color("323d39"),0,.54),all,.39)


func _lamp_head(parent: Node3D,at: Vector3,tint: Color,size: float) -> void:
	var glass := SphereMesh.new()
	glass.radius=size
	glass.height=size*2.
	glass.radial_segments=12
	glass.rings=8
	_mesh(parent,glass,_mat(tint,.75),at)
	var hood := CylinderMesh.new()
	hood.height=size*.53
	hood.top_radius=size*.36
	hood.bottom_radius=size*1.35
	hood.radial_segments=12
	_mesh(parent,hood,_mat(Color("3e4945"),0,.48),at+Vector3.UP*size*.90)
	var ring := CylinderMesh.new()
	ring.height=size*.25
	ring.top_radius=size*.85
	ring.bottom_radius=size*.73
	ring.radial_segments=12
	_mesh(parent,ring,_mat(Color("424c44"),0,.48),at-Vector3.UP*size*.82)


func _add_light(parent: Node3D,at: Vector3,tint: Color,energy: float,reach: float) -> void:
	var l:=OmniLight3D.new()
	l.light_color=tint
	l.light_energy=energy
	l.omni_range=reach
	l.light_volumetric_fog_energy=.12
	l.shadow_enabled=false
	l.position=at
	parent.add_child(l)
	world.grid_lights.append([l,energy])
	lamp_count+=1


func _lamp(p: Vector2,tint: Color) -> void:
	var n:=Node3D.new()
	n.name="Weglicht_%d"%lamp_count
	n.position=_ground(p)
	add_child(n)
	var stem:=CylinderMesh.new()
	stem.height=2.1
	stem.radial_segments=12
	stem.top_radius=.043
	stem.bottom_radius=.089
	_mesh(n,stem,_mat(Color("46534b"),0,.54),Vector3.UP*1.05)
	_lamp_head(n,Vector3.UP*2.15,tint,.145)
	# Sichtbare Wegfarbe, aber warmes Bodenlicht statt globaler Helligkeit.
	_add_light(n,Vector3.UP*2.09,Color("ffe0b0").lerp(tint,.24),1.15,7.0)
