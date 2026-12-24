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


# Nadelbüschel sind echte räumliche Triebe mit schmaler Spitze und mehreren
# Seiten; die Nahform ist keine Folge von großen Papierdreiecken.
func _spray(a: Vector3,b: Vector3,r: float,c: Color,n: int=5) -> void:
	var axis := (b-a).normalized()
	var side := axis.cross(Vector3.UP).normalized()
	if side.length_squared()<.1: side=Vector3.RIGHT
	var up := side.cross(axis).normalized()
	var first:=PackedVector3Array()
	var middle:=PackedVector3Array()
	var tip:=PackedVector3Array()
	for k in n:
		var f:=TAU*k/n
		var dir:=side*cos(f)+up*sin(f)*.61
		first.append(a+dir*r*.31)
		middle.append(a.lerp(b,.40)+dir*r*rng.randf_range(.85,1.15))
		tip.append(b)
	_strip(first,middle,c.darkened(.16))
	_strip(middle,tip,c)


func _near_tree(variant: int) -> void:
	var bark:=Color("6c4933")
	var previous:=_ring(12,.032,-.10)
	# Stamm ist leicht gebogen; der Fuß bleibt innerhalb der bisherigen Kollision.
	for i in range(1,14):
		var t:=float(i)/13.
		var center:=Vector3(.013*sin(t*4.5+variant)*t,0,.013*sin(t*5.7+variant*1.6)*t)
		var following:=_ring(12,lerpf(.032,.003,t),lerpf(-.10,1.04,t),center,.12)
		_strip(previous,following,bark)
		previous=following
	for j in 13:
		var t:=float(j)/12.
		var y:=lerpf(.24,.975,t)
		var width:=.22*pow(1.-t*.94,.86)
		var base:=Vector3(.013*sin(t*4.5+variant)*t,y,.013*sin(t*5.7+variant*1.6)*t)
		var count:=7 if t<.62 else 5
		var phase:=j*1.64+variant*.82
		for k in count:
			var angle:=phase+TAU*k/count+rng.randf_range(-.24,.24)
			var dir:=Vector3(cos(angle),0,sin(angle))
			var side:=dir.cross(Vector3.UP)
			var r:=width*rng.randf_range(.78,1.16)
			var end:=base+dir*r+Vector3.UP*rng.randf_range(-.066,-.013)*(1.-t*.7)
			var bend:=base.lerp(end,.48)+Vector3.UP*.021
			var col:=Color("294a28").lerp(Color("658751"),t*.70).lightened(rng.randf_range(-.02,.08))
			_spray(base,end,r*.06,bark,4)
			# Zweiseitige, sich verjüngende Zweige; zwischen den Ästen bleiben Lücken.
			for p in 2:
				var at:=base.lerp(end,.27+p*.21)+Vector3.UP*(.017*(1.-t))
				for sign_side in [-1,1]:
					var q: Vector3=at+dir*r*(.30-p*.052)+side*r*(.36-p*.083)*sign_side+Vector3.UP*rng.randf_range(-.025,.018)
					_spray(at,q,r*(.105-p*.017),col.lightened(.025*p),4)
			_spray(bend,end+dir*r*.11+Vector3.UP*.012,r*.11,col.lightened(.10),6)
	# Schmale, natürliche Terminalknospe statt auffällig breitem Kegel.
	for k in 5:
		var a:=TAU*k/5.
		_spray(Vector3(0,.914,0),Vector3(cos(a)*.026,1.02,sin(a)*.026),.019,Color("53794a"),5)
	_spray(Vector3(0,.95,0),Vector3(.004,1.065,0),.014,Color("628853"),6)


func _near_rock(k: int) -> void:
	var n:=15+k%3
	var tint:=Color("555951").lerp(Color("8e8b81"),k*.13)
	var profiles:=[[-.60,.69],[-.37,.86],[-.04,.99],[.23,.94],[.43,.78],[.66,.52],[.79,.24]]
	var last:=PackedVector3Array()
	for j in profiles.size():
		var pts:=PackedVector3Array()
		var h:float=profiles[j][0]
		var r:float=profiles[j][1]
		for q in n:
			var a:=TAU*q/n
			var ridge:=.11*sin(a*3.+k*1.4)+.065*cos(a*5.-k*.9)
			var rad:=r*(1.+ridge+rng.randf_range(-.078,.078))
			pts.append(Vector3(cos(a)*rad+.12*h,h+.069*cos(a*2.7+j*.19+k),sin(a)*rad-.12*h))
		if j>0:
			_strip(last,pts,tint.darkened(.21-.024*j))
		last=pts
	_strip(last,_ring(n,0,.86,Vector3(.10,0,-.08)),tint.lightened(.08))


# Blätter als kleine gewölbte, längliche Flächen, einzeln am Zweig
# statt einer Pyramide pro Busch. Shader ist doppelseitig.
func _leaf(base: Vector3, dir: Vector3, length_m: float, width_m: float, c: Color) -> void:
	var tangent:=dir.normalized()
	var side:=tangent.cross(Vector3.UP).normalized()
	if side.length_squared()<.1: side=Vector3.RIGHT
	var middle:=base+tangent*length_m*.48
	var spine:=middle+Vector3.UP*width_m*.21
	var tip:=base+tangent*length_m+Vector3.UP*width_m*.10
	var left:=middle+side*width_m
	var right:=middle-side*width_m
	_tri(base,left,spine,c.darkened(.13))
	_tri(base,spine,right,c)
	_tri(left,tip,spine,c.darkened(.07))
	_tri(spine,tip,right,c.lightened(.05))


func _shrub(rich: bool) -> void:
	var stems:=10 if rich else 6
	for j in stems:
		var angle:=TAU*j/stems+rng.randf_range(-.24,.24)
		var dir:=Vector3(cos(angle),0,sin(angle))
		var start:=dir*.09
		var end:=dir*rng.randf_range(.43,.69)+Vector3.UP*rng.randf_range(.72,1.22)
		_spray(start,end,.018,Color("684e32"),4)
		for k in (6 if rich else 4):
			var at:=start.lerp(end,.18+.12*k)
			for side in [-1,1]:
				var branch:=dir.rotated(Vector3.UP,float(side)*rng.randf_range(.49,1.23))
				var tipdir:Vector3=branch+Vector3.UP*rng.randf_range(.08,.58)
				var color:=Color("344a24").lerp(Color("82984b"),rng.randf_range(.16,.88))
				_leaf(at,tipdir,rng.randf_range(.23,.36),rng.randf_range(.085,.14),color)


func _grass(rich: bool) -> void:
	var blades:=16 if rich else 8
	for j in blades:
		var dir:=Vector3.RIGHT.rotated(Vector3.UP,TAU*j/blades+rng.randf_range(-.2,.2))
		var side:=dir.cross(Vector3.UP)*rng.randf_range(.027,.048)
		var base:=dir*rng.randf_range(.025,.25)
		var h:=rng.randf_range(.40,1.05)
		var curve:=base+dir*.09+Vector3.UP*h*.55
		var tip:=base+dir*rng.randf_range(.18,.48)+Vector3.UP*h
		var tint:=Color("435b28").lerp(Color("9aa956"),rng.randf_range(.17,.95))
		if rich:
			_tri(base-side,base+side,curve-side*.52,tint.darkened(.22))
			_tri(base+side,curve+side*.52,curve-side*.52,tint.darkened(.16))
			_tri(curve-side*.52,curve+side*.52,tip,tint)
		else:
			_tri(base-side,base+side,tip,tint)


func _model(kind: String) -> ArrayMesh:
	if meshes.has(kind):
		return meshes[kind]
	st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var bark:=Color("67412d")
	if kind.begins_with("fichte_nah"):
		_near_tree(int(kind.right(1)))
	elif kind.begins_with("fels_nah"):
		_near_rock(int(kind.right(1)))
	elif kind.begins_with("fels"):
		var k:=int(kind.right(1))
		var n:=7+k%3
		var tint:=Color("585a52").lerp(Color("8b8980"),k*.13)
		var lower:=_ring(n,.79,-.56)
		var belt:=_ring(n,1,.04,Vector3.ZERO,.21)
		var shoulder:=_ring(n,.86,.36,Vector3(.06,0,-.08),.19)
		var cap:=_ring(n,.43+k*.044,.68,Vector3(.19,0,-.17),.25)
		_strip(lower,belt,tint.darkened(.24))
		_strip(belt,shoulder,tint.darkened(.08))
		_strip(shoulder,cap,tint)
		_strip(cap,_ring(n,0,.82,Vector3(.14,0,-.04)),tint.lightened(.10))
	elif kind in ["fichte","fichte_fern"]:
		# Irreguläre, nach außen hängende Nadeläste statt gestapelter Kegel.
		_strip(_ring(9,.030,-.10),_ring(9,.010,.91),bark)
		var stufen:=10 if kind=="fichte" else 6
		for j in stufen:
			var progress:=float(j)/float(stufen-1)
			var h:=.22+.64*progress
			var r:=.218*(1.-progress*.85)
			var col:=Color("29492b").lerp(Color("537747"),progress*.67)
			var phase:=j*1.25+rng.randf_range(-.24,.24)
			var branches:=7 if progress<.7 else 5
			if kind=="fichte_fern":
				branches=5
			for k in branches:
				var angle:=phase+TAU*k/branches+rng.randf_range(-.12,.12)
				var ray:=Vector3(cos(angle),0,sin(angle))
				var cross:=ray.cross(Vector3.UP)
				var len:=r*rng.randf_range(.83,1.19)
				var root:=Vector3(0,h+.062,0)
				var middle:=ray*len*.49+Vector3.UP*(h+.018)
				var tip:=ray*len+Vector3.UP*(h+rng.randf_range(-.048,-.006))
				var left:=middle-cross*len*.39-Vector3.UP*.016
				var right:=middle+cross*len*.39-Vector3.UP*.014
				var ridge:=middle+Vector3.UP*(.053-progress*.021)
				var under:=middle-Vector3.UP*.024
				var shade:=col.lightened(rng.randf_range(-.035,.10))
				_tri(root,left,ridge,shade.darkened(.11))
				_tri(root,ridge,right,shade)
				_tri(left,tip,ridge,shade.darkened(.08))
				_tri(ridge,tip,right,shade.lightened(.06))
				_tri(root,under,left,shade.darkened(.34))
				_tri(left,under,tip,shade.darkened(.30))
				_tri(root,right,under,shade.darkened(.37))
				_tri(right,tip,under,shade.darkened(.28))
				# Seitliche Nadelbüschel geben den Rändern eine unregelmäßige Silhouette.
				if kind=="fichte_fern":
					continue
				for side in [-1,1]:
					var brush: Vector3 =middle+ray*len*.19+cross*len*.48*side+Vector3.UP*rng.randf_range(-.035,.012)
					_tri(ridge,middle+cross*len*.16*side,brush,shade)
					_tri(ridge,brush,tip,shade.darkened(.09))
		_cone(Vector3(0,.82,0),.067,Vector3(0,1.04,0),Color("56794b"),9)
	elif kind in ["stumpf","stamm"]:
		var top:=_ring(8,.32,1,Vector3.ZERO,.06)
		_strip(_ring(8,.42,-.22),top,bark)
		_strip(top,_ring(8,0,1.02),Color("c5a36d"))
		for k in 5:
			var ray:=Vector3.RIGHT.rotated(Vector3.UP,TAU*k/5)
			_cone(ray*.18,.18,ray*.84+Vector3.UP*.13,bark,4)
	elif kind in ["busch","busch_nah"]:
		_shrub(kind=="busch_nah")
	elif kind in ["gras","gras_nah"]:
		_grass(kind=="gras_nah")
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
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://shaders/kirmes/waldmaterial.gdshader")
	var art:=1 if kind.begins_with("fels") else (2 if kind in ["stumpf","stamm"] else 0)
	mat.set_shader_parameter("art",art)
	mat.set_shader_parameter("muster",preload("res://assets/schiefer.png") if art==1 else preload("res://assets/lehm.png"))
	mat.set_shader_parameter("rinde_farbe",preload("res://assets/grafik/pbr/rinde_farbe.jpg"))
	mat.set_shader_parameter("rinde_nr",preload("res://assets/grafik/pbr/rinde_nr.jpg"))
	mat.set_shader_parameter("fels_farbe",preload("res://assets/grafik/pbr/fels_farbe.jpg"))
	mat.set_shader_parameter("fels_nr",preload("res://assets/grafik/pbr/fels_nr.jpg"))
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
	# Rein visuelle Zusatzbüschel entlang der Ränder, eigener Seed, keine Veränderung
	# der Kollisions- und Windenzugpunkte aus dem bisherigen Aufbau.
	rng.seed=123041
	for i in 3200:
		var p:=Vector2(rng.randf_range(-79,93),rng.randf_range(-92,25))
		var d:=terrain.margins(p)
		if _protected(p) or d.x<2.2 or d.y<1.10: continue
		if absf(p.x-Land.creek_x(p.y))<4.2 and Land.height_at(p.x,p.y)<Land.WATER+.17:continue
		if Rect2(55,-22,14,12).has_point(p):continue
		var cover:=.5+.5*sin(p.x*.21+sin(p.y*.35))
		if rng.randf()>cover:continue
		for j in 3:
			var q:=p+Vector2(rng.randf_range(-.32,.32),rng.randf_range(-.32,.32))
			if terrain.margins(q).x<1.93:continue
			_place("gras",q,Vector3.ONE*rng.randf_range(.19,.50))
	# Ganze Grasinseln statt einzelner Halme: entlang der Wegränder und
	# auf den freien Wiesen, nicht auf Fahrspuren, Brücken oder Attraktionen.
	rng.seed=123067
	for p in terrain.road_points:
		for side in [-1,1]:
			var angle:=rng.randf()*TAU
			var centre:=p+Vector2(cos(angle),sin(angle))*rng.randf_range(2.6,4.8)
			var margins:=terrain.margins(centre)
			if _protected(centre) or margins.x<2.1 or margins.x>5.2 or margins.y<1.10:continue
			if Land.height_at(centre.x,centre.y)<Land.WATER+.16:continue
			for i in 12:
				var spread:=Vector2(rng.randf_range(-.72,.72),rng.randf_range(-.72,.72))
				var q:=centre+spread
				var d:=terrain.margins(q)
				if _protected(q) or d.x<1.96 or d.y<1.03:continue
				_place("gras",q,Vector3.ONE*rng.randf_range(.27,.58))
	for k in 1700:
		var p:=Vector2(rng.randf_range(-79,93),rng.randf_range(-92,25))
		var d:=terrain.margins(p)
		if _protected(p) or d.x<2.4 or d.y<1.25 or Land.height_at(p.x,p.y)<Land.WATER+.12:continue
		if sin(p.x*.22+p.y*.07)*cos(p.y*.17)<-.12:continue
		for i in 4:
			var q:=p+Vector2(rng.randf_range(-.46,.46),rng.randf_range(-.46,.46))
			if terrain.margins(q).x>2.05 and not _protected(q):_place("gras",q,Vector3.ONE*rng.randf_range(.26,.55))
	_ride_edges()
	for key in buckets:
		var group:=MultiMeshInstance3D.new()
		var multi:=MultiMesh.new()
		multi.transform_format=MultiMesh.TRANSFORM_3D
		multi.mesh=_model(key[0])
		multi.instance_count=buckets[key].size()
		for k in multi.instance_count:
			multi.set_instance_transform(k,buckets[key][k])
		# Explicit source bounds survive headless RenderingServer (MultiMesh.get_aabb()
		# returns an empty box there). Also keep near/mid bounds identical.
		var source_bounds:=AABB()
		for k in multi.instance_count:
			var bound:AABB=buckets[key][k]*multi.mesh.get_aabb()
			source_bounds=bound if k==0 else source_bounds.merge(bound)
		group.set_meta("cpu_bounds",source_bounds)
		group.multimesh=multi
		group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		group.set_meta("detail",key[2])
		group.set_meta("tree",key[0]=="fichte")
		group.set_meta("shadows",not key[2] and (key[0]=="fichte" or key[0].begins_with("fels")))
		group.set_meta("near",false)
		group.set_meta("kind",key[0])
		var use_near: bool = key[0]=="fichte" or (not key[2] and key[0].begins_with("fels"))
		group.set_meta("has_near",use_near)
		group.layers=16
		add_child(group)
		batches.append(group)
		if use_near:
			var near_group:=MultiMeshInstance3D.new()
			var near_multi:=MultiMesh.new()
			near_multi.transform_format=MultiMesh.TRANSFORM_3D
			var cell: Vector2i = key[1]
			var variant := posmod(cell.x*17+cell.y*31,3)
			var near_key: String = "fichte_nah%d"%variant if key[0]=="fichte" else "fels_nah"+key[0].right(1)
			near_multi.mesh=_model(near_key)
			near_multi.instance_count=multi.instance_count
			for k in near_multi.instance_count:
				near_multi.set_instance_transform(k,buckets[key][k])
			var shared_box:=AABB()
			var base_bounds:=multi.mesh.get_aabb().merge(near_multi.mesh.get_aabb())
			for k in multi.instance_count:
				var instance_bounds: AABB=buckets[key][k]*base_bounds
				shared_box=instance_bounds if k==0 else shared_box.merge(instance_bounds)
			group.set_meta("cpu_bounds",shared_box)
			near_group.set_meta("cpu_bounds",shared_box)
			multi.custom_aabb=shared_box
			near_multi.custom_aabb=shared_box
			near_group.multimesh=near_multi
			near_group.layers=16
			near_group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			near_group.set_meta("near",true)
			near_group.set_meta("tree",key[0]=="fichte")
			near_group.set_meta("detail",false)
			near_group.set_meta("shadows",true)
			near_group.set_meta("has_near",false)
			add_child(near_group)
			batches.append(near_group)
	_model("fichte_fern")
	_model("busch_nah")
	_model("gras_nah")
	buckets.clear()

func _ride_edges() -> void:
	# Bepflanzte Ränder der für große Fahrgeschäfte reservierten ebenen Flächen.
	# Keine neuen Zugpunkte oder Kollisionen: nur kniehohes Gras, Farn und Kies.
	# Die Wege-Margen enthalten auch neu gestempelte Abkürzungen.
	var prior_seed:=rng.state
	rng.seed=123073
	for zone:Rect2 in [Rect2(25,-87,59,40),Rect2(44,-10,38,25)]:
		for i in 780:
			var p:=zone.position+Vector2(rng.randf()*zone.size.x,rng.randf()*zone.size.y)
			var edge:=minf(minf(p.x-zone.position.x,zone.end.x-p.x),minf(p.y-zone.position.y,zone.end.y-p.y))
			if edge>4.5:continue
			if terrain.margins(p).x<3.7 or terrain.margins(p).y<2.1:continue
			var occupied:=false
			# Abstand zu Gebäuden, Stützen, Wartebereichen und Bedienelementen.
			for c:Dictionary in world.data["colliders"]:
				var cp:=Vector2(c["c"][0],c["c"][2]) if c.has("c") else Vector2(c["a"][0],c["a"][2])
				if c["t"]=="box":
					var v:Vector2=(p-cp).rotated(float(c["yaw"]))
					var extent:=Vector2(c["s"][0],c["s"][2])*.5+Vector2.ONE*1.1
					if absf(v.x)<extent.x and absf(v.y)<extent.y:
						occupied=true
						break
				elif c["t"]=="cyl" and p.distance_to(cp)<float(c["r"])+1.2:
					occupied=true
					break
				elif c["t"]=="ramp" and p.distance_to(cp)<4.:
					occupied=true
					break
			if occupied:continue
			# Ruheinseln am Rand statt durchgängiger Grasmatte.
			if sin(p.x*.62+sin(p.y*.31))*cos(p.y*.51)<-.29:continue
			var pick:=rng.randf()
			if pick<.07:
				_place("busch",p,Vector3.ONE*rng.randf_range(.27,.46))
			elif pick<.22:
				_place("fels%d"%(i%6),p,Vector3.ONE*rng.randf_range(.07,.22))
			elif pick<.35:
				_place("farn",p,Vector3.ONE*rng.randf_range(.29,.55))
			else:
				for k in 6:
					var q:=p+Vector2(rng.randf_range(-.40,.40),rng.randf_range(-.40,.40))
					if terrain.margins(q).x>=3.3 and terrain.margins(q).y>=1.8:
						_place("gras",q,Vector3.ONE*rng.randf_range(.20,.42))
	rng.state=prior_seed



func quality(level: int) -> void:
	for group in batches:
		var high:=level>=2
		var near_end:=32.0 if level==2 else 44.0
		if group.get_meta("near"):
			group.visible=high
			group.visibility_range_begin=0.0
			group.visibility_range_end=near_end
			group.visibility_range_end_margin=0.0
			group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if high else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			continue
		group.visible=true
		group.visibility_range_begin=near_end if high and group.get_meta("has_near") else 0.0
		group.visibility_range_begin_margin=0.0
		if group.get_meta("tree"):
			group.multimesh.mesh=meshes["fichte_fern"] if level<2 else meshes["fichte"]
		elif group.get_meta("kind") in ["gras","busch"]:
			var kind: String = group.get_meta("kind")
			group.multimesh.mesh=meshes[kind+"_nah"] if high else meshes[kind]
			if kind=="gras":group.multimesh.visible_instance_count=-1 if high else ceili(group.multimesh.instance_count*(.45 if level==0 else .7))
		# Nahgruppen werfen Schatten, die mittlere Geometrie nicht zusätzlich.
		group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		group.visibility_range_end=([13,23,36,51] if group.get_meta("detail") else ([50,65,86,115] if group.get_meta("tree") else [47,67,86,115]))[level]
		group.visibility_range_end_margin=3.0
