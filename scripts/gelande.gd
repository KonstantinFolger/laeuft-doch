extends Node3D
## Map 2: reproduzierbare Geländehöhen, Fahrwege und kleine Übergänge.
## Die Bodenkollision wird exakt aus derselben Geometrie wie der sichtbare Boden erstellt.
const BOUNDS := Rect2(-81,-94,176,121)
const GRID := Rect2(-85,-98,184,129)
const ROUTES := [
	[Vector2(-49,25),Vector2(-45,16),Vector2(-38,11),Vector2(-37,-16),Vector2(-30,-32),Vector2(-12,-32),Vector2(7,-32)],
	[Vector2(7,-32),Vector2(16,-38),Vector2(21,-48),Vector2(30,-51),Vector2(37,-45),Vector2(52,-44),Vector2(67,-45),Vector2(75,-39),Vector2(73,-24),Vector2(65,-13),Vector2(40,-5),Vector2(19,-9),Vector2(2,-23),Vector2(1,-32),Vector2(7,-32)],
	[Vector2(7,-32),Vector2(-3,-32),Vector2(-6,-49),Vector2(-14,-63),Vector2(-32,-63),Vector2(-42,-60),Vector2(-55,-59),Vector2(-60,-43),Vector2(-45,-26),Vector2(-37,-16)],
	[Vector2(65,-13),Vector2(64,-3),Vector2(63,-1)],
	[Vector2(-37,-16),Vector2(-36,4),Vector2(-41,12)]
]
const PATHS := [
	[Vector2(-46,-4),Vector2(-29,-10),Vector2(-9,-10),Vector2(-4,-21),Vector2(-2,-32),Vector2(7,-32)],
	[Vector2(15,-38),Vector2(15,-50),Vector2(24,-66),Vector2(32,-69),Vector2(42,-67)],
	[Vector2(7,-24),Vector2(30,-20),Vector2(47,-13),Vector2(62,-5)],
	[Vector2(-55,-28),Vector2(-54,-44),Vector2(-53,-60)]
]
const CROSSINGS := [-10.0,-32.0,-63.0]
const WATER := -1.02


static func bank(z: float) -> float:
	var dist := minf(absf(z+10),minf(absf(z+32),absf(z+63)))
	return smoothstep(2.6,7.8,dist)


const HAZARDS := [
	[Vector2(-24,-63),"WACKELBRÜCKE","bridge"],
	[Vector2(-5,-48),"WURZELWEG","roots"],
	[Vector2(27,-52),"STEILE AUFFAHRT","slope"],
	[Vector2(66,-12),"SCHLAMMWIESE","mud"],
	[Vector2(33,-7),"ÜBERFLUTETE SENKE","water"],
	[Vector2(-35,-16),"ACHTUNG GÄSTE","crossing"]
]
var ground_mesh: ArrayMesh
var routes: Array[PackedVector2Array] = []
var road_points := PackedVector2Array()


static func _terrace(p: Vector2, box: Rect2, fade: float) -> float:
	var d := Vector2(maxf(maxf(box.position.x-p.x,p.x-box.end.x),0.0),maxf(maxf(box.position.y-p.y,p.y-box.end.y),0.0))
	return 1.0 - smoothstep(0.0,fade,d.length())


static func creek_x(z: float) -> float:
	return -21.0 + 3.8*sin((z+31.0)*.112)


static func raw_height(x: float, z: float) -> float:
	var p := Vector2(x,z)
	var hill := 12.0*_terrace(p,Rect2(25,-87,59,40),25.0)
	var ghost := 2.0*_terrace(p,Rect2(-68,-84,29,25),12.0)
	var low := -2.0*_terrace(p,Rect2(44,-10,38,25),13.0)
	var h := hill+ghost+low
	# Der Hauptplatz und Betriebshof bleiben eben, damit das aktuelle Spiel funktioniert.
	var flat := maxf(_terrace(p,Rect2(-78,-24,53,50),6.0),_terrace(p,Rect2(-3,-42,20,20),9.0))
	h = lerpf(h,0.0,flat)
	var crossing := bank(z)
	var creek := (1.0-smoothstep(1.45,6.0,absf(x-creek_x(z))))*crossing
	h -= creek*1.82
	# Kleine echte Unebenheiten außerhalb der ebenen Attraktionsflächen.
	var irregular := (1.0-flat)*(1.0-_terrace(p,Rect2(24,-87,60,40),6.0))*(1.0-_terrace(p,Rect2(-68,-84,29,25),3.0))*(1.0-_terrace(p,Rect2(44,-10,38,25),4.0))
	h += sin(x*.24)*cos(z*.18)*.23*irregular*crossing
	# Der Zaun steht vollständig auf Bodenhöhe 0.
	var edge := minf(minf(x-BOUNDS.position.x,BOUNDS.end.x-x), minf(z-BOUNDS.position.y,BOUNDS.end.y-z))
	return h*smoothstep(0.0,5.0,edge)


static func height_at(x: float,z: float) -> float:
	# Baryzentrische Interpolation der 1-m-Dreiecke: stimmt mit physischer Fläche überein.
	var ix := floorf(x)
	var iz := floorf(z)
	var u := x-ix
	var v := z-iz
	var a := raw_height(ix,iz)
	var b := raw_height(ix+1,iz)
	var c := raw_height(ix,iz+1)
	var d := raw_height(ix+1,iz+1)
	if u+v <= 1.0:
		return a+(b-a)*u+(c-a)*v
	return d+(c-d)*(1.0-u)+(b-d)*(1.0-v)


static func surface_at(pos: Vector3) -> String:
	var p := Vector2(pos.x,pos.z)
	if p.distance_to(HAZARDS[3][0])<12.5:
		return "mud"
	if p.distance_to(HAZARDS[4][0])<10.0:
		return "water"
	if p.distance_to(HAZARDS[1][0])<9.0:
		return "roots"
	if p.distance_to(HAZARDS[0][0])<5.5:
		return "bridge"
	if p.distance_to(HAZARDS[2][0])<13.0:
		return "slope"
	return "normal"


func build() -> void:
	name = "Gelände 2"
	for route in ROUTES:
		var path := _smooth(route)
		routes.append(path)
		road_points.append_array(path)
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in range(int(GRID.position.y),int(GRID.end.y)):
		for x in range(int(GRID.position.x),int(GRID.end.x)):
			var a := Vector2(x,z)
			var b := a+Vector2.RIGHT
			var c := a+Vector2.DOWN
			var d := a+Vector2.ONE
			for p: Vector2 in [a,b,c,b,d,c]:
				var y := raw_height(p.x,p.y)
				var shade := .88+.12*sin(p.x*1.1)*cos(p.y*.78)
				var color := Color("394b3e").lerp(Color("555b3e"),clampf(y/12.0,0.0,1.0))*shade
				color.a = 1.0
				if y < -.8:
					color = Color("414e4a")*shade
				mesh.set_color(color)
				mesh.set_normal(Vector3(raw_height(p.x-.3,p.y)-raw_height(p.x+.3,p.y),.6,raw_height(p.x,p.y-.3)-raw_height(p.x,p.y+.3)).normalized())
				mesh.add_vertex(Vector3(p.x,y,p.y))
	mesh.index()
	ground_mesh = mesh.commit()
	var mi := MeshInstance3D.new()
	mi.name = "Terrain"
	mi.mesh = ground_mesh
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = .97
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	mi.layers = 16
	add_child(mi)
	for route in routes:
		_road_mesh(route,2.1,Color("766950"))
	for path in PATHS:
		_road_mesh(_smooth(path),.75,Color("625e4f"))
	_water()
	_depot()


func _smooth(raw: Array) -> PackedVector2Array:
	var pts := PackedVector2Array(raw)
	for j in 3:
		var next := PackedVector2Array([pts[0]])
		for i in pts.size()-1:
			next.append(pts[i].lerp(pts[i+1],.25))
			next.append(pts[i].lerp(pts[i+1],.75))
		next.append(pts[-1])
		pts = next
	var result := PackedVector2Array()
	for i in pts.size()-1:
		var n := maxi(1,ceili(pts[i].distance_to(pts[i+1])/.7))
		for k in n:
			result.append(pts[i].lerp(pts[i+1],float(k)/n))
	result.append(pts[-1])
	return result


func _road_mesh(path: PackedVector2Array, half: float, col: Color) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in path.size():
		var p := path[i]
		var along := (path[mini(i+1,path.size()-1)]-path[maxi(i-1,0)]).normalized()
		var lateral := Vector2(-along.y,along.x)
		for side in [-1,1]:
			var q: Vector2 = p+lateral*half*side
			var surface := surface_at(Vector3(q.x,0,q.y))
			var c := col
			if surface == "mud": c=Color("4e4934")
			elif surface == "water": c=Color("586c64")
			elif surface == "bridge": c=Color("96714d")
			c *= .92+.08*sin(i*.88)
			c.a = 1.0
			st.set_color(c)
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(q.x,height_at(q.x,q.y)+.035,q.y))
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = .87
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.material_override = mat
	m.layers = 16
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


func _water() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for z in range(-93,27):
		var x := creek_x(z)
		var flat := bank(z)
		for i in [-1,1]:
			var q: float = x+5.0*i
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(q,WATER,z))
	var water := MeshInstance3D.new()
	water.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("28525b")
	m.roughness = .21
	m.metallic = .34
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	water.material_override = m
	water.layers = 16
	add_child(water)


func _depot() -> void:
	# Ein sichtbarer Cart-Pool; fahrbare Fahrzeuge werden im nächsten Teilschritt ergänzt.
	_box(Vector3(7,.05,-32),Vector3(17,.08,15),Color("404c48"))
	for i in 3:
		var at := Vector3(1.0+i*4.5,.10,-27.5)
		_box(at,Vector3(3.6,.03,.11),Color("d4b452"))
		_box(at+Vector3(0,0,-4),Vector3(3.6,.03,.11),Color("d4b452"))


func _box(p: Vector3,s: Vector3,c: Color) -> void:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = s
	mi.mesh = b
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c
	mat.roughness = .9
	mi.material_override = mat
	mi.position = p
	add_child(mi)
