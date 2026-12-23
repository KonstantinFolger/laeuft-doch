extends Node3D
## Eigene Facettenmodelle. Instanzen werden räumlich gebündelt.
const Land := preload("res://scripts/gelande.gd")
var world: Node
var terrain: Land
var rng := RandomNumberGenerator.new()
var anchors: Array[Vector3] = []
var anchor_types: Array[String] = []
var buckets := {}
var solids := {}
var meshes := {}
var batches: Array[MultiMeshInstance3D] = []
var st: SurfaceTool


func _tri(a: Vector3,b: Vector3,c: Vector3,col: Color) -> void:
	st.set_color(col)
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)


func _ring(n: int,r: float,y: float,offset := Vector3.ZERO,jitter := .12) -> PackedVector3Array:
	var pts := PackedVector3Array()
	for i in n:
		var angle := TAU*i/n
		var d := r*(1+rng.randf_range(-jitter,jitter))
		pts.append(offset+Vector3(cos(angle)*d,y+rng.randf_range(-jitter,jitter)*r,sin(angle)*d))
	return pts


func _strip(lo: PackedVector3Array,hi: PackedVector3Array,col: Color) -> void:
	for i in lo.size():
		var j := (i+1)%lo.size()
		var tone := col.darkened(rng.randf_range(0,.19))
		_tri(lo[i],lo[j],hi[i],tone)
		if hi[i]!=hi[j]:
			_tri(hi[i],lo[j],hi[j],tone)


func _cone(base: Vector3,r: float,tip: Vector3,col: Color,n := 6) -> void:
	_strip(_ring(n,r,0,base),_ring(n,0,0,tip),col)


func _model(kind: String) -> ArrayMesh:
	if meshes.has(kind):
		return meshes[kind]
	st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var bark:=Color("67412d")
	if kind.begins_with("fels"):
		var k:=int(kind.right(1))
		var n:=5+k%3
		var tint:=Color("625c58").lerp(Color("909083"),k*.14)
		var lower:=_ring(n,.79,-.56)
		var belt:=_ring(n,1,.21)
		var cap:=_ring(n,.52+k*.033,.71,Vector3(.19,0,-.17),.25)
		_strip(lower,belt,tint.darkened(.22))
		_strip(belt,cap,tint)
		_strip(cap,_ring(n,0,.91),tint.lerp(Color("79844e"),k*.09))
	elif kind=="fichte":
		_strip(_ring(6,.031,-.10),_ring(6,.012,.82),bark)
		for j in 5:
			var h:=.22+.13*j
			var col:=Color("204231").lerp(Color("65845a"),j*.16)
			var skirt:=_ring(16,.226-j*.031,h,Vector3.ZERO,.16)
			for k in range(1,16,2):
				skirt[k]=skirt[k]*Vector3(.59,1,.59)+Vector3.UP*.067
			_strip(skirt,_ring(16,0,h+.33-j*.014),col)
			_strip(_ring(16,0,h+.055),skirt,col.darkened(.22))
	elif kind in ["stumpf","stamm"]:
		var top:=_ring(8,.32,1,Vector3.ZERO,.06)
		_strip(_ring(8,.42,-.22),top,bark)
		_strip(top,_ring(8,0,1.02),Color("c5a36d"))
		for k in 5:
			var ray:=Vector3.RIGHT.rotated(Vector3.UP,TAU*k/5)
			_cone(ray*.18,.18,ray*.84+Vector3.UP*.13,bark,4)
	elif kind=="busch":
		for k in 9:
			var ray:=Vector3.RIGHT.rotated(Vector3.UP,TAU*k/9)
			_cone(ray*.43,.49,ray*.61+Vector3.UP*rng.randf_range(.55,1.24),Color("61733b").darkened(.035*k))
	elif kind=="farn":
		for j in 7:
			var out:=Vector3.RIGHT.rotated(Vector3.UP,TAU*j/7)
			var side:=out.cross(Vector3.UP)
			for k in 5:
				var p:=out*(.08+k*.115)+Vector3.UP*(.09+.13*k-.019*k*k)
				for s in [-1,1]:
					_tri(p,p+out*.133,p+out*.15+side*(.14-.019*k)*s+Vector3.UP*.10,Color("748a48"))
	else:
		var reed:=kind=="schilf"
		for j in 10:
			var out:=Vector3.RIGHT.rotated(Vector3.UP,TAU*j/10)
			var base:=out*rng.randf_range(.02,.32)
			var side:=out.cross(Vector3.UP)*.055
			var tip:=base+out*(.1 if reed else .29)+Vector3.UP*rng.randf_range(.42,1.0)
			_tri(base-side,base+side,tip,Color("a7a04d" if reed else "79944e").darkened(.039*j))
			if reed and j%4==0:
				_cone(tip-Vector3.UP*.09,.046,tip+Vector3.UP*.16,Color("894627"),4)
	st.generate_normals()
	var model:=st.commit()
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.roughness=.94
	model.surface_set_material(0,mat)
	meshes[kind]=model
	return model


func _place(kind: String, p: Vector2, size: Vector3, radius:=0.0, lean:=0.0, fixed:=false) -> void:
	var pos:=Vector3(p.x,Land.height_at(p.x,p.y)-.025,p.y)
	var basis:=Basis(Vector3.UP,rng.randf()*TAU)*Basis(Vector3.FORWARD,lean)*Basis.from_scale(size)
	# Erst nach der Drehung filtern, damit die übrigen Positionen aus map-04 gleich bleiben.
	if not fixed and radius>0 and Rect2(55,-22,14,12).has_point(p):
		return
	if kind=="stamm":
		var q:=pos+basis.y
		var dy:=Land.height_at(q.x,q.z)-Land.height_at(p.x,p.y)
		if absf(dy)>.52:
			return
		var up:=Vector3(basis.y.x,dy,basis.y.z).normalized()
		var right:=up.cross(Vector3.UP).normalized()
		basis=Basis(right,up,right.cross(up))*Basis.from_scale(size)
		pos.y+=size.x*.21
	var cell:=Vector2i((p/19).floor())
	var detail:=radius==0
	var key:=[kind,cell,detail]
	if not buckets.has(key):
		buckets[key]=[]
	buckets[key].append(Transform3D(basis,pos))
	if radius>0:
		var height:=minf(4.0,size.y*.86)
		var shape:=CylinderShape3D.new()
		shape.radius=radius
		shape.height=height+.62
		if not solids.has(cell):
			solids[cell]=StaticBody3D.new()
			add_child(solids[cell])
		world._shape(solids[cell],shape,Transform3D(Basis.IDENTITY,pos+Vector3.UP*(height-.62)*.5))
		if height>.68:
			anchors.append(pos+Vector3.UP*minf(height*.72,1.05))
			anchor_types.append("Baum" if kind=="fichte" else "Fels")


func _protected(p: Vector2) -> bool:
	for zone in [Rect2(-80,-25,55,52),Rect2(-71,-86,34,29),Rect2(-5,-44,23,24),
			Rect2(23,-89,64,43),Rect2(43,-11,42,29),Rect2(-46,-72,9,16)]:
		if zone.has_point(p):
			return true
	return false


func build(w: Node) -> void:
	world=w
	terrain=w.gelaende
	rng.seed=73921
	# Freier Zugkorridor zum Rand der Schlammwiese.
	_place("fichte",Vector2(57,-16),Vector3.ONE*7.8,.24,0,true)
	_place("fels3",Vector2(60,-20),Vector3(1.13,1.48,1.04),1.02,0,true)
	rng.seed=73921
	for i in 11500:
		var p:=Vector2(rng.randf_range(-79,93),rng.randf_range(-92,25))
		var d:=terrain.margins(p)
		var river:=absf(p.x-Land.creek_x(p.y))
		var woods:=p.x < -32 and p.y < -26
		if _protected(p) or d.x<1.88 or d.y<.86:
			continue
		var h:=Land.height_at(p.x,p.y)
		var pick:=rng.randf()
		var big:=d.x>3.32 and d.y>2.42 and river>7.5
		if river<6 and Land.bank(p.y)<.48:
			continue
		if river<4.2 and h<-.44:
			if h > -1.32 and pick<.56:
				_place("schilf",p,Vector3.ONE*rng.randf_range(.59,1.38))
			elif h> -1.45:
				_place("fels%d"%(i%6),p,Vector3.ONE*rng.randf_range(.085,.29))
		elif big and pick<(.24 if woods else .037):
			var ht:=rng.randf_range(5.1,10.5)
			_place("fichte",p,Vector3.ONE*ht,ht*.031)
		elif big and pick<(.29 if woods else .071):
			var r:=rng.randf_range(.58,1.26)
			var cliff:=(p.x>17 and p.y< -26 and d.x>4.5)
			if cliff:
				r*=1.68
			_place("fels%d"%(i%6),p,Vector3(r,r*rng.randf_range(1.05,2.1),r),r*.91)
			for j in 4:
				var q:=p+Vector2.RIGHT.rotated(j*1.6)*r
				_place("fels%d"%((i+j)%6),q,Vector3.ONE*rng.randf_range(.18,.48))
		elif big and pick<.095:
			_place("stumpf",p,Vector3.ONE*rng.randf_range(.66,1.08),.29)
		elif big and pick<.11:
			_place("stamm",p,Vector3(.56,1.63,.56),0,1.51)
		elif pick<.28 and d.x>2.6 and d.y>1.3:
			_place("busch" if i%3==0 else "farn",p,Vector3.ONE*rng.randf_range(.44,1.12))
		elif pick<.42:
			_place("fels%d"%(i%6),p,Vector3.ONE*rng.randf_range(.057,.215))
		else:
			_place("gras",p,Vector3.ONE*rng.randf_range(.18,.61))
	# Kleine Wurzeln und geröllige Spurränder, keine unsichtbaren Hindernisse.
	for i in 18:
		var p := Vector2(-6.0+(i%2)*2.12-.98,-48+i*.46-4)
		_place("stamm",p,Vector3(.22,.74,.22),0,1.54)
	for p in terrain.road_points:
		if _protected(p): continue
		var offset:=Vector2.RIGHT.rotated(rng.randf()*TAU)
		var q:=p+offset*rng.randf_range(1.7,3.8)
		if terrain.margins(q).x<1.65: continue
		for i in 4:
			_place("gras" if i%2 else "fels2",q+offset*i*.18,Vector3.ONE*rng.randf_range(.07,.26))
	for key in buckets:
		var group:=MultiMeshInstance3D.new()
		var multi:=MultiMesh.new()
		multi.transform_format=MultiMesh.TRANSFORM_3D
		multi.mesh=_model(key[0])
		multi.instance_count=buckets[key].size()
		for k in multi.instance_count:
			multi.set_instance_transform(k,buckets[key][k])
		group.multimesh=multi
		group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		group.set_meta("detail",key[2])
		group.layers=16
		add_child(group)
		batches.append(group)
	buckets.clear()


func quality(level: int) -> void:
	for group in batches:
		group.visibility_range_end=([15,24,36,51] if group.get_meta("detail") else [47,67,86,115])[level]
		group.visibility_range_end_margin=3.0
