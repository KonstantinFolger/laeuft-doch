extends Node3D
## Map 2: reproduzierbare Geländehöhen, Fahrwege und kleine Übergänge.
## Die Bodenkollision wird exakt aus derselben Geometrie wie der sichtbare Boden erstellt.
const BOUNDS := Rect2(-81,-94,176,121)
const GRID := Rect2(-85,-98,184,129)
const ROUTES := [
	[Vector2(-49,25),Vector2(-45,16),Vector2(-38,11),Vector2(-37,-16),Vector2(-30,-32),Vector2(-12,-32),Vector2(7,-32)],
	[Vector2(7,-32),Vector2(19,-32),Vector2(33,-26),Vector2(38,-35),Vector2(24,-40),Vector2(21,-50),Vector2(30,-52),Vector2(39,-45),Vector2(52,-44),Vector2(67,-45),Vector2(75,-39),Vector2(73,-24),Vector2(65,-13),Vector2(40,-5),Vector2(19,-9),Vector2(2,-23),Vector2(1,-32),Vector2(7,-32)],
	[Vector2(7,-32),Vector2(-3,-32),Vector2(-6,-49),Vector2(-9,-63),Vector2(-14,-63),Vector2(-32,-63),Vector2(-42,-60),Vector2(-55,-59),Vector2(-60,-43),Vector2(-45,-26),Vector2(-37,-16)],
	[Vector2(65,-13),Vector2(64,-3),Vector2(63,-1)],
	[Vector2(-37,-16),Vector2(-36,4),Vector2(-41,12)]
]
const PATHS := [
	[Vector2(-46,-4),Vector2(-29,-10),Vector2(-9,-10),Vector2(-4,-21),Vector2(-2,-32),Vector2(7,-32)],
	[Vector2(12,-40),Vector2(13,-54),Vector2(24,-66),Vector2(32,-69),Vector2(42,-67)],
	[Vector2(7,-24),Vector2(30,-20),Vector2(47,-13),Vector2(62,-5)],
	[Vector2(-55,-28),Vector2(-54,-44),Vector2(-53,-60)]
]
# Abkürzungen sind schmalere Wartungsspuren; die fünf Hauptverbindungen
# behalten ihre alte Breite, Höhe und Priorität. Endpunkte münden in Straßen.
const CART_SHORTCUTS := [
	[Vector2(12,-32),Vector2(16.5,-32),Vector2(18.5,-34),Vector2(19.5,-38),Vector2(20.1,-42),Vector2(22,-46)],
	[Vector2(7,-32),Vector2(7,-24),Vector2(30,-20),Vector2(42,-15),Vector2(50,-10),Vector2(58,-5),Vector2(63,-1)]
]
const SHORTCUT_LEVELS := [[0,0,.7,3.8,7.3,10.2],[0,0,-.82,-.95,-1.7,-2,-2]]
const FORD := Vector2(30,-20)
const LEVELS := [
	[0,0,0,0,0,0,0],
	[0,0,2.4,5.6,8.0,11.5,12,12,12,12,9.3,1.8,-2,-2,0,0,0,0],
	[0,0,.2,0,0,0,2,2,.8,0,0],
	[-2,-2,-2],
	[0,0,0]
]
const TRAILS := [[0,0,0,0,0,0],[0,6,12,12,12],[0,0,-1.7,-2],[0,.7,2]]
const CROSSINGS := [-10.0,-32.0,-63.0]
const WATER := -1.02


static func bank(z: float) -> float:
	var dist := minf(absf(z+10),minf(absf(z+32),absf(z+63)))
	return smoothstep(2.6,7.8,dist)


const HAZARDS := [
	[Vector2(-24,-63),"WACKELBRÜCKE","bridge"],
	[Vector2(-5,-48),"WURZELWEG","roots"],
	[Vector2(30,-39),"STEILE AUFFAHRT","slope"],
	[Vector2(66,-12),"SCHLAMMWIESE","mud"],
	[Vector2(33,-7),"ÜBERFLUTETE SENKE","water"],
	[Vector2(-35,-16),"ACHTUNG GÄSTE","crossing"]
]
var ground_mesh: ArrayMesh
var routes: Array[PackedVector2Array] = []
var road_points := PackedVector2Array()
var shortcuts: Array[PackedVector2Array] = []


static func _terrace(p: Vector2, box: Rect2, fade: float) -> float:
	var d := Vector2(maxf(maxf(box.position.x-p.x,p.x-box.end.x),0.0),maxf(maxf(box.position.y-p.y,p.y-box.end.y),0.0))
	return 1.0 - smoothstep(0.0,fade,d.length())


static func creek_x(z: float) -> float:
	return lerpf(-21.0 + 3.8*sin((z+31.0)*.112),-17.5+1.1*sin(z*.24),smoothstep(-12,1,z))


# Halbmeterraster. Dieselben gepackten Werte bilden Kollisionsdreiecke, Mesh und Höhenabfrage.
const WIDTH := 369
const DEPTH := 259
static var _samples := PackedFloat32Array()
var _road := PackedFloat32Array()
var _foot := PackedFloat32Array()
var _grade := PackedFloat32Array()
var _trail := PackedFloat32Array()
var _short := PackedFloat32Array()
var _short_grade := PackedFloat32Array()
static var _shortcut_samples := PackedFloat32Array()
static var _main_road_samples := PackedFloat32Array()
var _noise := FastNoiseLite.new()


static func _index(x: int,z: int) -> int:
	return clampi(z,0,DEPTH-1)*WIDTH+clampi(x,0,WIDTH-1)


static func height_at(x: float,z: float) -> float:
	var p := (Vector2(x,z)-GRID.position)*2.0
	var ix := floori(p.x)
	var iz := floori(p.y)
	var u := p.x-ix
	var v := p.y-iz
	var b := _samples[_index(ix+1,iz)]
	var c := _samples[_index(ix,iz+1)]
	if u+v <= 1.0:
		var a := _samples[_index(ix,iz)]
		return a+(b-a)*u+(c-a)*v
	var d := _samples[_index(ix+1,iz+1)]
	return d+(c-d)*(1.0-u)+(b-d)*(1.0-v)


func margins(p: Vector2) -> Vector2:
	var grid := (p-GRID.position)*2
	var i := _index(roundi(grid.x),roundi(grid.y))
	return Vector2(minf(_road[i],_short[i]),_foot[i])


# Chaikin-Rundung in Lage und Höhe, dann Projektion auf die jeweils nächste Teilstrecke.
func _stamp(points: Array, heights: Array, distance: PackedFloat32Array, levels: PackedFloat32Array) -> void:
	assert(points.size()==heights.size())
	var pts := _rounded(points)
	var vertical := []
	for h in heights:
		vertical.append(Vector2(h,0))
	var ys := _rounded(vertical)
	for k in pts.size()-1:
		var a := pts[k]
		var b := pts[k+1]
		var lo := ((a.min(b)-GRID.position-Vector2(7,7))*2).floor()
		var hi := ((a.max(b)-GRID.position+Vector2(7,7))*2).ceil()
		for iz in range(maxi(0,int(lo.y)),mini(DEPTH,int(hi.y))):
			for ix in range(maxi(0,int(lo.x)),mini(WIDTH,int(hi.x))):
				var i := iz*WIDTH+ix
				var p := GRID.position+Vector2(ix,iz)*.5
				var t := clampf((p-a).dot(b-a)/a.distance_squared_to(b),0,1)
				var d := p.distance_to(a.lerp(b,t))
				if d<distance[i]:
					distance[i]=d
					levels[i]=lerpf(ys[k].x,ys[k+1].x,t)


func raw_height(x: float,z: float,i: int) -> float:
	var p := Vector2(x,z)
	var road := _road[i]
	var path := _foot[i]
	var shortcut := _short[i]
	var meadow := _noise.get_noise_2d(x,z)
	var bump := _noise.get_noise_2d(x*4.2,z*4.2)
	var detail := _noise.get_noise_2d(x*15,z*15)
	var slope := _terrace(p,Rect2(25,-87,59,40),24)
	var woods := _terrace(p,Rect2(-68,-84,29,25),12)
	var wheel := _terrace(p,Rect2(44,-10,38,25),14)
	var plaza := _terrace(p,Rect2(-78,-24,53,50),5)
	var yard := _terrace(p,Rect2(-3,-42,20,20),6)
	var valley := absf(x-creek_x(z))
	var crossing := bank(z)
	var h := slope*12+woods*2-wheel*2
	var open := smoothstep(0,1,minf(road*.26,path*.43))
	# Felsbänder, Wasserrinnen und ausgespülte Böschungen abseits der Zufahrten.
	var ridge := slope*(1.0-slope)*4
	h += open*(meadow*2.35+bump*.64+detail*.115)
	h += ridge*open*(.83*sin(h*1.72+meadow*2.0)+1.55*bump-1.42*exp(-absf(meadow)*11))
	h = lerpf(h,_trail[i],1.0-smoothstep(1.25,4.2,path))
	# Zwei deutliche Spuren statt einer planierten zweiten Hauptstraße.
	h = lerpf(h,_short_grade[i],1.0-smoothstep(1.45,3.8,shortcut))
	var track_rut := (1.-smoothstep(.10,.34,absf(shortcut-.68)))*(1.-smoothstep(1.3,1.9,shortcut))
	var track_cut := (1.-smoothstep(1.1,2.1,shortcut))*(.045+track_rut*.13+maxf(0,bump)*.12)
	h -= track_cut
	h = lerpf(h,_grade[i],1.0-smoothstep(2.4,6.6,road))
	var rut := 1.0-smoothstep(.04,.40,absf(road-.79))
	var pothole := smoothstep(.34,.74,bump+detail*.22)
	var muddy := 1.0-smoothstep(7,13,p.distance_to(HAZARDS[3][0]))
	var cut := (1.0-smoothstep(1.85,2.85,road))*(.10+rut*(.088+muddy*.11)+pothole*.19)
	h += (detail*.056+bump*.14-cut)*smoothstep(6,11,valley)
	# Die Fahrgeschäfte und Versorgungsflächen brauchen plane Fundamente.
	h = lerpf(h,12,_terrace(p,Rect2(25,-87,59,40),2.6))
	h = lerpf(h,2,_terrace(p,Rect2(-69,-84,30,25),3.0))
	h = lerpf(h,-2,_terrace(p,Rect2(44,-10,38,25),3.0))
	h = lerpf(h,0,maxf(maxf(plaza,yard),_terrace(p,Rect2(-12.6,-28.6,1.2,1.2),1.6)))
	# Hier liegt die steile Wartungsspur direkt außerhalb des Hofs.
	# Der Hof-Fade würde sie sonst bis zur Mitte flachdrücken und eine
	# unpassierbare Kante erzeugen. Kernprofil separat weich durchziehen,
	# nur außerhalb der Hauptstraßen und der tatsächlichen Hofplatte.
	if x>15.5 and z<-31. and z>-49.:
		var ramp_blend:float=(1.-smoothstep(2.05,4.7,shortcut))*smoothstep(1.25,2.55,road)
		h=lerpf(h,_short_grade[i]-.055-track_rut*.045,ramp_blend)
	# Fahrbarer, weich aufgeweichter Boden statt einer Halbmeter-Kante
	# unter der Stoßstange. Physischer Schlupf entsteht im Dienstcart;
	# ein Solofahrer kann den Matsch durch dosiertes Gas verlassen.
	var mud_core:=_terrace(p,Rect2(57,-16,17,9),4.)
	h=lerpf(h,-2.+meadow*.11+bump*.025-rut*.035,mud_core*.92*(1.-smoothstep(-10.,-7.,z)))
	# Sanfte Kiesbänke, auch vor und hinter den Brücken.
	var width := 5.85+meadow*.65+bump*.19
	var bed := (1.0-smoothstep(1.28,width,valley))*crossing
	h = lerpf(-1.82*bed,h,smoothstep(5.8,11.0,valley))
	# Unebene Holzauflage auf der alten Wackelbrücke. Dieselbe Höhe wird
	# von Kollision, Cart-Achsen und den sichtbaren Brettern abgefragt.
	if absf(z+63.)<2.34 and valley<6.45:
		var bridge_weight := (1.-smoothstep(5.3,6.45,valley))*(1.-smoothstep(1.7,2.34,absf(z+63.)))
		h += bridge_weight*(.074*sin((x-creek_x(-63.))*2.2)+.035*sin((x-creek_x(-63.))*1.12+z*2.7))
	# Abwechselnd auf einer Spur freiliegende, niedrige Wurzeln. Die
	# Gegenhälfte bleibt auf jeder Schwelle glatt (mit einem Cart passierbar).
	for k in 5:
		var rz := -44.8-k*1.35
		var rx := -5.35-(k*.10)+(1.02 if k%2==0 else -1.02)
		var across := absf(x-rx+.2*(z-rz))
		var along := absf(z-rz+.18*(x-rx))
		if across<1.6 and along<.56:
			h += (.11+.016*k)*(1.-smoothstep(.7,1.6,across))*(1.-smoothstep(.11,.56,along))
	var edge := minf(minf(x-BOUNDS.position.x,BOUNDS.end.x-x),minf(z-BOUNDS.position.y,BOUNDS.end.y-z))
	return h*smoothstep(0,6.5,edge)


static func surface_at(pos: Vector3) -> String:
	var p := Vector2(pos.x,pos.z)
	# Die feuchte Furt ist ein eigener Untergrund, keine Strömungsfalle.
	if _shortcut_samples.size()==WIDTH*DEPTH:
		var grid := (p-GRID.position)*2.
		if _shortcut_samples[_index(roundi(grid.x),roundi(grid.y))]<1.95 and _main_road_samples[_index(roundi(grid.x),roundi(grid.y))]>1.85:
			if p.distance_to(FORD)<14.5 and p.x>15 and p.y>-25: return "ford"
			if p.y<-34 and p.y>-53 and p.x>17 and p.x<30: return "hill_shortcut"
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
	name = "Bachtal"
	_noise.seed=43472
	_noise.frequency=.048
	_noise.fractal_type=FastNoiseLite.FRACTAL_NONE
	_samples.resize(WIDTH*DEPTH)
	_road.resize(WIDTH*DEPTH)
	_foot.resize(WIDTH*DEPTH)
	_grade.resize(WIDTH*DEPTH)
	_trail.resize(WIDTH*DEPTH)
	_short.resize(WIDTH*DEPTH)
	_short_grade.resize(WIDTH*DEPTH)
	_short.fill(7.0)
	shortcuts.clear()
	_road.fill(7.0)
	_foot.fill(7.0)
	for k in ROUTES.size():
		var path := _smooth(ROUTES[k])
		routes.append(path)
		road_points.append_array(path)
		_stamp(ROUTES[k],LEVELS[k],_road,_grade)
	for k in PATHS.size():
		_stamp(PATHS[k],TRAILS[k],_foot,_trail)
	for k in CART_SHORTCUTS.size():
		var path := _smooth(CART_SHORTCUTS[k])
		shortcuts.append(path)
		road_points.append_array(path)
		_stamp(CART_SHORTCUTS[k],SHORTCUT_LEVELS[k],_short,_short_grade)
	_shortcut_samples=_short
	_main_road_samples=_road
	var pos := PackedVector3Array()
	var normal := PackedVector3Array()
	var uv := PackedVector2Array()
	var indices := PackedInt32Array()
	for z in DEPTH:
		for x in WIDTH:
			var p := GRID.position+Vector2(x,z)*.5
			var i := z*WIDTH+x
			_samples[i]=raw_height(p.x,p.y,i)
			pos.append(Vector3(p.x,_samples[i],p.y))
			uv.append(Vector2(minf(_road[i],_short[i]*1.18+.16),_foot[i]))
	for z in DEPTH:
		for x in WIDTH:
			var i := z*WIDTH+x
			normal.append(Vector3(_samples[_index(x-1,z)]-_samples[_index(x+1,z)],1,
				_samples[_index(x,z-1)]-_samples[_index(x,z+1)]).normalized())
			if x<WIDTH-1 and z<DEPTH-1:
				indices.append_array(PackedInt32Array([i,i+1,i+WIDTH,i+1,i+1+WIDTH,i+WIDTH]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=pos
	arrays[Mesh.ARRAY_NORMAL]=normal
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_INDEX]=indices
	ground_mesh=ArrayMesh.new()
	ground_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var mat := ShaderMaterial.new()
	mat.shader=preload("res://shaders/kirmes/bachtal.gdshader")
	mat.set_shader_parameter("erde",preload("res://assets/lehm.png"))
	mat.set_shader_parameter("stein",preload("res://assets/schiefer.png"))
	mat.set_shader_parameter("schotter",preload("res://assets/grafik/kies_stein.png"))
	mat.set_shader_parameter("gras_farbe",preload("res://assets/grafik/pbr/gras_farbe.jpg"))
	mat.set_shader_parameter("gras_nr",preload("res://assets/grafik/pbr/gras_nr.jpg"))
	mat.set_shader_parameter("weg_farbe",preload("res://assets/grafik/pbr/weg_farbe.jpg"))
	mat.set_shader_parameter("weg_nr",preload("res://assets/grafik/pbr/weg_nr.jpg"))
	mat.set_shader_parameter("matsch_farbe",preload("res://assets/grafik/pbr/matsch_farbe.jpg"))
	mat.set_shader_parameter("matsch_nr",preload("res://assets/grafik/pbr/matsch_nr.jpg"))
	mat.set_shader_parameter("fels_farbe",preload("res://assets/grafik/pbr/fels_farbe.jpg"))
	mat.set_shader_parameter("fels_nr",preload("res://assets/grafik/pbr/fels_nr.jpg"))
	# Die Kollisionsfläche bleibt durchgehend. Sichtbare Teilnetze teilen dieselben Kanten.
	for z in range(0,DEPTH-1,36):
		for x in range(0,WIDTH-1,36):
			_tile(x,z,arrays,mat)
	_water()
	_depot()


func _tile(x: int,z: int,arrays: Array,mat: Material) -> void:
	var local := []
	local.resize(Mesh.ARRAY_MAX)
	var w:=mini(37,WIDTH-x)
	var h:=mini(37,DEPTH-z)
	for attribute in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TEX_UV]:
		var data=arrays[attribute].slice(0,0)
		for j in h:
			var start:=(z+j)*WIDTH+x
			data.append_array(arrays[attribute].slice(start,start+w))
		local[attribute]=data
	var indices:=PackedInt32Array()
	for j in h-1:
		for k in w-1:
			var i:=j*w+k
			indices.append_array(PackedInt32Array([i,i+1,i+w,i+1,i+1+w,i+w]))
	local[Mesh.ARRAY_INDEX]=indices
	var tile:=ArrayMesh.new()
	tile.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,local)
	var mi:=MeshInstance3D.new()
	mi.name="Tal_%d_%d"%[x,z]
	mi.mesh=tile
	mi.material_override=mat
	mi.layers=16
	add_child(mi)


func _rounded(raw: Array) -> PackedVector2Array:
	var pts := PackedVector2Array(raw)
	for j in 3:
		var next := PackedVector2Array([pts[0]])
		for i in pts.size()-1:
			next.append(pts[i].lerp(pts[i+1],.25))
			next.append(pts[i].lerp(pts[i+1],.75))
		next.append(pts[-1])
		pts = next
	return pts


func _smooth(raw: Array) -> PackedVector2Array:
	var pts := _rounded(raw)
	var result := PackedVector2Array()
	for i in pts.size()-1:
		var n := maxi(1,ceili(pts[i].distance_to(pts[i+1])/.7))
		for k in n:
			result.append(pts[i].lerp(pts[i+1],float(k)/n))
	result.append(pts[-1])
	return result


# Nur sichtbare Wasserfläche: Ufermarge aus derselben unveränderten Höhenfunktion.
# Die Strömung und Kollision bleiben wie im freigegebenen Stand.
func _shore_width(z: float, direction: float) -> float:
	var x:=creek_x(z)
	var limit:=4.9*bank(z)
	if height_at(x,z)>=WATER: return 0.0
	var previous:=0.0
	for i in range(1,21):
		var at:=limit*i/20.0
		if height_at(x+direction*at,z)>WATER+.015:
			return minf(limit,previous+.18)
		previous=at
	return limit


func _water() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 238:
		var z:float=-93.0+j*.5
		var line: Array[Vector3]=[]
		for k in [0,1]:
			var zz: float=z+k*.5
			var x:=creek_x(zz)
			var left:=_shore_width(zz,-1.)
			var right:=_shore_width(zz,1.)
			line.append(Vector3(x-left,WATER,zz))
			line.append(Vector3(x+right,WATER,zz))
		for k in [0,1,2,2,1,3]:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(float(k%2),line[k].z))
			st.add_vertex(line[k])
	var water := MeshInstance3D.new()
	water.name="BachOberflaeche"
	water.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader=preload("res://shaders/kirmes/bach.gdshader")
	m.set_shader_parameter("wellen",preload("res://assets/lehm.png"))
	water.material_override = m
	water.layers = 16
	add_child(water)


func _depot() -> void:
	_box(Vector3(7,-.034,-32),Vector3(17,.08,15),Color("404c48"))
	for i in 3:
		var at := Vector3([1.0,5.5,12.0][i],.009,-25.1)
		_box(at,Vector3(3.6,.005,.11),Color("d4b452"))
		_box(at+Vector3(0,0,-4),Vector3(3.6,.005,.11),Color("d4b452"))


func _box(p: Vector3,s: Vector3,c: Color) -> void:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = s
	mi.mesh = b
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c
	mat.roughness = .9
	if s.y > .025:
		var surface := ShaderMaterial.new()
		surface.shader = preload("res://shaders/kirmes/oberflaeche.gdshader")
		surface.set_shader_parameter("grund",c)
		surface.set_shader_parameter("rauheit",.85)
		surface.set_shader_parameter("art",4)
		surface.set_shader_parameter("koernung",preload("res://assets/grafik/kies_stein.png"))
		surface.set_shader_parameter("holz_farbe",preload("res://assets/grafik/pbr/holz_farbe.jpg"))
		surface.set_shader_parameter("holz_nr",preload("res://assets/grafik/pbr/holz_nr.jpg"))
		mi.material_override = surface
	else:
		mi.material_override = mat
	mi.position = p
	add_child(mi)
