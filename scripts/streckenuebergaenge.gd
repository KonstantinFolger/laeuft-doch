extends Node3D
## Nur die sichtbare Oberfläche der Übergänge. Fahrwerk, Bodenabfrage und
## Kollisionsnetz greifen auf Land.height_at zu; keine zweite unsichtbare Rampe.
const Land := preload("res://scripts/gelande.gd")

func build(world: Node) -> void:
	name="Streckenuebergaenge"
	# Astartige Wurzelrippen auf den fünf versetzten Bodenschwellen. Ihre
	# Oberkante bleibt im Bereich der geometrisch ausgeformten Bodenwelle.
	var bark:=StandardMaterial3D.new()
	bark.albedo_color=Color("493927")
	bark.albedo_texture=preload("res://assets/grafik/pbr/holz_farbe.jpg")
	bark.normal_enabled=true
	bark.normal_texture=preload("res://assets/grafik/pbr/holz_nr.jpg")
	bark.normal_scale=.55
	bark.roughness=.91
	var rng:=RandomNumberGenerator.new()
	rng.seed=21073
	for k in 5:
		var rz:float=-44.8-k*1.35
		var rx:float=-5.35-k*.10+(1.02 if k%2==0 else -1.02)
		var root_curve:=PackedVector3Array()
		for i in 12:
			var x:float=rx+lerpf(-1.5,1.5,i/11.)
			var z:float=rz-.18*(x-rx)+sin(i*1.07+k)*.07
			root_curve.append(Vector3(x,Land.height_at(x,z)-.014,z))
		_root(root_curve,.078+.006*k,bark)
		# Verzweigung neben der Fahrspur, kleiner als der Hauptast.
		var arm:=PackedVector3Array()
		for i in 7:
			var t:=i/6.
			var x:float=rx+(.3+t*1.14)*(1. if k%2==0 else -1.)
			var z:float=rz-.18*(x-rx)+t*.65
			arm.append(Vector3(x,Land.height_at(x,z)-.027,z))
		_root(arm,.054,bark)
	# Flacher, unregelmäßiger Wasserspiegel, nur über tatsächlich vertieften
	# Zellen. Keine Wasserplane schwebt über der trockenen Fahrspur.
	var wet:=StandardMaterial3D.new()
	wet.albedo_color=Color(.09,.145,.12,.58)
	wet.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	wet.roughness=.23
	wet.metallic=.18
	wet.normal_enabled=true
	wet.normal_texture=preload("res://assets/grafik/pbr/matsch_nr.jpg")
	wet.normal_scale=.19
	wet.cull_mode=BaseMaterial3D.CULL_DISABLED
	_wet_patch(Vector2(30,-20),Vector2(7.0,2.4),-.49,wet)
	# Selbst die Schlammspuren haben nur lokale Feuchtstellen, damit die
	# Oberfläche Tiefe zeigt, statt aus einem einzigen braunen See zu bestehen.
	for c in [Vector2(63,-13),Vector2(67,-12),Vector2(66,-16),Vector2(69,-9)]:
		var y:=Land.height_at(c.x,c.y)+.018
		_wet_patch(c,Vector2(.44,1.25),y,wet)


func _root(points: PackedVector3Array,radius: float,mat: Material) -> void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings:Array[PackedVector3Array]=[]
	for i in points.size():
		var axis:=(points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)]).normalized()
		var side:=axis.cross(Vector3.UP).normalized()
		var up:=side.cross(axis).normalized()
		var t:=float(i)/float(points.size()-1)
		var r:=radius*pow(maxf(0.,sin(t*PI)),.45)*(.92+sin(i*2.7)*.09)
		var ring:=PackedVector3Array()
		for j in 9:
			var a:=TAU*float(j)/9.
			ring.append(points[i]+side*cos(a)*r+up*sin(a)*r*.62)
		rings.append(ring)
	for i in rings.size()-1:
		for j in 9:
			for q in [Vector2i(i,j),Vector2i(i,(j+1)%9),Vector2i(i+1,j),Vector2i(i+1,j),Vector2i(i,(j+1)%9),Vector2i(i+1,(j+1)%9)]:
				st.set_uv(Vector2(q.x*.34,q.y/9.))
				st.add_vertex(rings[q.x][q.y])
	st.generate_normals()
	var mi:=MeshInstance3D.new()
	mi.mesh=st.commit()
	mi.material_override=mat
	add_child(mi)


func _wet_patch(c: Vector2,extent: Vector2,level: float,mat: Material) -> void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Sutherland-Hodgman: Clip jedes Halbmeter-Bodendreieck an die Höhe
	# des Wasserspiegels. Wasser und Kollision bleiben exakt in der Senke.
	var start:=(c-extent).floor()
	var end:=(c+extent).ceil()
	var verts:=0
	for zi in range(floori(start.y*2),ceili(end.y*2)):
		for xi in range(floori(start.x*2),ceili(end.x*2)):
			var p:=Vector2(xi,zi)*.5
			var corners:=[p,p+Vector2(.5,0),p+Vector2(0,.5),p+Vector2(.5,.5)]
			for face in [[0,1,2],[2,1,3]]:
				var tri:Array[Vector3]=[]
				for j in face:
					var xz:Vector2=corners[j]
					var ell:Vector2=(xz-c)/extent
					# Elliptische Falloff-Kante zusätzlich auf Sinkhöhe begrenzen.
					var h:=maxf(Land.height_at(xz.x,xz.y),level+(ell.length()-1.)*.22)
					tri.append(Vector3(xz.x,h,xz.y))
				var clipped:Array[Vector3]=[]
				for i in 3:
					var a:=tri[i]
					var b:=tri[(i+1)%3]
					if a.y<=level: clipped.append(Vector3(a.x,level+.007,a.z))
					if (a.y<=level)!=(b.y<=level):
						var edge:=a.lerp(b,(level-a.y)/(b.y-a.y))
						clipped.append(Vector3(edge.x,level+.007,edge.z))
				for i in range(1,clipped.size()-1):
					for at in [clipped[0],clipped[i],clipped[i+1]]:
						st.set_normal(Vector3.UP)
						st.set_uv(Vector2(at.x,at.z)*1.5)
						st.add_vertex(at)
						verts+=1
	if verts==0:return
	var mi:=MeshInstance3D.new()
	mi.mesh=st.commit()
	mi.material_override=mat
	mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.layers=16
	add_child(mi)
