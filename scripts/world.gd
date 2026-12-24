extends Node3D
## Rummelplatz: laedt die Blender-Modelle, Materialien, Lampen, Kollision und Schrauben.

const Fernland := preload("res://scripts/fernland.gd")
const Gelaende := preload("res://scripts/gelande.gd")
const Track := preload("res://scripts/track.gd")
const LAYER_STATIC := 1
const LAYER_DYNAMIC := 2
const PARK_NEU := preload("res://assets/models/kirmes/park_neu.glb")
const BOLT_NEU := preload("res://assets/models/kirmes/bolt_neu.glb")
const TORFLUEGEL := preload("res://assets/models/kirmes/torfluegel.glb")

var ufer := preload("res://scripts/ufer.gd").new()
var fernland: Fernland
var gelaende: Node3D
var data: Dictionary
var track: Track
var env: Environment
var buttons: Array[Dictionary] = []
var bolts: Array = []
var broken_lamp: SpotLight3D
var broken_halo: MeshInstance3D
var tube_lights: Array[OmniLight3D] = []
var grid_lights: Array = []
var spots: Array[Dictionary] = []
var power := 1.0
var dawn := 0.0
var raining := false
var _solid: StaticBody3D
var ground_mat: ShaderMaterial
var gate_shape: CollisionShape3D
var gate_bars: Array[Node3D] = []
var rain: GPUParticles3D
var refl_vp: SubViewport
var refl_cam: Camera3D
var refl_wanted := true
var graphics_quality := 2
var _moon: DirectionalLight3D
var _shadow_lights: Array[Light3D] = []
var _refl_scale := .42
var haunt_rect: Rect2
var _rain_check := 0.0
var _neon_labels: Array = []
var _mats := {}
var _t := 0.0
var _mist: Array[FogVolume] = []
var _fireflies: MultiMeshInstance3D
var _festoon_lamps := 0
var zone_decor: Node3D
var _bevel_parts: Array = []
var _bevel_meshes := {}
var wackel_planks:Array=[]


static func v3(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])


func _init() -> void:
	data = JSON.parse_string(FileAccess.get_file_as_string("res://assets/park.json"))
	track = Track.new(data)


func _ready() -> void:
	# Nach den Spielern laufen, sonst haengt die Spiegelkamera ein Bild hinterher.
	process_priority = 100
	_environment()
	_static_models()
	_lights()
	_collision()
	add_child(ufer)
	ufer.build(self)
	_map_details()
	var transitions:=preload("res://scripts/streckenuebergaenge.gd").new()
	add_child(transitions)
	transitions.build(self)
	_approaches()
	_local_mist()
	_night_insects()
	zone_decor=preload("res://scripts/zonenbild.gd").new()
	add_child(zone_decor)
	zone_decor.build(self)
	var wegweisung:=preload("res://scripts/wegweisung.gd").new()
	add_child(wegweisung)
	wegweisung.build(self)
	_signs()
	_bolts()
	_gate()
	_rain()
	_reflection()
	var h: Array = data["haunt"]
	haunt_rect = Rect2(h[0], h[2], h[1] - h[0], h[3] - h[2])


func _environment() -> void:
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://shaders/kirmes/himmel.gdshader")
	sm.set_shader_parameter("spielzeit", true)
	var sky := Sky.new()
	sky.sky_material = sm
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a0b0ce")
	env.ambient_light_energy = .34
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.03
	env.fog_enabled = true
	env.fog_light_color = Color("374a63")
	env.fog_light_energy = .68
	env.fog_density = .013
	env.fog_sky_affect = .25
	env.glow_enabled = true
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.glow_intensity = .54
	env.glow_hdr_threshold = 1.22
	env.glow_bloom = .018
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	_moon = DirectionalLight3D.new()
	_moon.light_color = Color("b5cced")
	_moon.light_energy = .53
	_moon.light_volumetric_fog_energy = .31
	_moon.rotation_degrees = Vector3(-42,153,0)
	_moon.directional_shadow_max_distance = 36.0
	_moon.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	add_child(_moon)


func set_graphics_quality(i: int) -> void:
	graphics_quality = clampi(i, 0, 3)
	if _fireflies:
		_fireflies.visible=graphics_quality>=1
		_fireflies.multimesh.visible_instance_count=0 if graphics_quality==0 else (48 if graphics_quality==1 else _fireflies.multimesh.instance_count)
	for entry in _bevel_parts:
		entry[0].mesh=entry[2] if graphics_quality>=2 else entry[1]
	RenderingServer.global_shader_parameter_set("grafik_detail",float(graphics_quality))
	ufer.quality(graphics_quality)
	var forward := RenderingServer.get_current_rendering_method() == "forward_plus"
	var high := graphics_quality >= 2 and forward
	var ultra := graphics_quality == 3 and forward
	env.volumetric_fog_enabled = high
	for volume in _mist:
		volume.visible = high
	env.volumetric_fog_density = .022
	env.volumetric_fog_length = 44.0 if not ultra else 62.0
	env.volumetric_fog_albedo = Color("a3b6d6")
	env.volumetric_fog_anisotropy = .36
	env.volumetric_fog_ambient_inject = .15
	env.ssao_enabled = high
	env.ssao_radius = .55
	env.ssao_intensity = 2.10
	env.ssao_power = 1.42
	env.ssao_detail = .7
	env.ssil_enabled = high
	env.ssil_radius = 1.65
	env.ssil_intensity = 1.1
	env.glow_enabled = graphics_quality > 0
	get_viewport().msaa_3d = Viewport.MSAA_4X if high else (Viewport.MSAA_2X if graphics_quality == 1 else Viewport.MSAA_DISABLED)
	get_viewport().positional_shadow_atlas_size = [0, 1024, 2048, 4096][graphics_quality]
	get_viewport().use_debanding = high
	if rain:
		rain.amount_ratio = [0.26,0.55,0.85,1.0][graphics_quality]
	get_viewport().mesh_lod_threshold = [3.0, 1.8, 1.0, .65][graphics_quality]
	_moon.shadow_enabled = graphics_quality >= 2
	for lamp in _shadow_lights:
		lamp.shadow_enabled = high or (graphics_quality == 1 and lamp.has_meta("wichtig"))
	refl_wanted = graphics_quality > 0
	# Lieber weniger Aufloesung als seltener aktualisieren: Ruckeln in der Spiegelung faellt sofort auf.
	_refl_scale = [0.0, .5, .75, 1.0][graphics_quality]
	refl_vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X, Viewport.MSAA_4X][graphics_quality]


# ------------------------------------------------------------------ Material
func dyn_mat(mat_name: String) -> Material:
	var key := "d_" + mat_name
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		if mat_name == "glass":
			m.albedo_color = Color(.22,.48,.56)
			m.metallic = .25
			m.roughness = .12
		else:
			m.albedo_color = Color("184b53")
			m.roughness = .45
			m.metallic = .38
		_mats[key] = m
	return _mats[key]


func style_model(vorlage: PackedScene, dynamic := true) -> Node3D:
	var root := vorlage.instantiate() as Node3D
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		mi.layers = LAYER_DYNAMIC if dynamic else LAYER_STATIC
		for i in mi.mesh.get_surface_count():
			var original := mi.mesh.surface_get_material(i) as StandardMaterial3D
			if original and original.resource_name.begins_with("Licht_"):
				var key := "kirmeslicht_" + original.resource_name
				if not _mats.has(key):
					var m := ShaderMaterial.new()
					m.shader = preload("res://shaders/kirmes/fahrlicht.gdshader")
					m.set_shader_parameter("farbe",original.albedo_color)
					m.set_shader_parameter("strahlkraft",original.emission_energy_multiplier)
					m.set_shader_parameter("lauf",false)
					_mats[key] = m
				mi.set_surface_override_material(i,_mats[key])
			elif original and not original.emission_enabled and original.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and not original.albedo_texture and not original.resource_name.begins_with("Glas"):
				mi.set_surface_override_material(i,_surface_finish(original))
	return root


func _surface_finish(original: StandardMaterial3D) -> Material:
	var name_key := original.resource_name
	var key := "finish_%s_%s_%s_%s" % [name_key,str(original.albedo_color),str(original.roughness),str(original.metallic)]
	if not _mats.has(key):
		var art := 0
		if name_key.begins_with("Latte_") or name_key in ["Brett", "Fichtenholz", "Holz"]:
			art = 2
		elif name_key in ["Chrom", "Stahl", "Guss", "Messing", "Oxid"]:
			art = 1
		elif name_key in ["Gummi", "Leder", "Karton"]:
			art = 3
		elif name_key == "AsphaltGrau":
			art = 4
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/kirmes/oberflaeche.gdshader")
		mat.set_shader_parameter("grund", original.albedo_color)
		mat.set_shader_parameter("rauheit", original.roughness)
		mat.set_shader_parameter("metall", original.metallic)
		mat.set_shader_parameter("art", art)
		var muster: Texture2D = preload("res://assets/grafik/lack_metall.png")
		if art == 2:
			muster = preload("res://assets/grafik/holz_faser.png")
		elif art == 3:
			muster = preload("res://assets/grafik/gummi_narben.png")
		elif art == 4:
			muster = preload("res://assets/grafik/kies_stein.png")
		mat.set_shader_parameter("koernung",muster)
		mat.set_shader_parameter("holz_farbe",preload("res://assets/grafik/pbr/holz_farbe.jpg"))
		mat.set_shader_parameter("holz_nr",preload("res://assets/grafik/pbr/holz_nr.jpg"))
		_mats[key] = mat
	return _mats[key]


func _static_models() -> void:
	# Sämtliche statischen sichtbaren Parkteile stammen jetzt direkt aus den
	# Spielmaßen von park.json. Kein altes zusammengefasstes Parkmesh darunter.
	var park := style_model(PARK_NEU,false)
	park.name="park_neu"
	add_child(park)
	var r: Array = data["ground"]
	gelaende = Gelaende.new()
	add_child(gelaende)
	gelaende.build()
	# Den originalen Spiegel-Fix unverändert am ebenen Hauptplatz verwenden.
	var plane := PlaneMesh.new()
	plane.size = Vector2(53,50)
	var floor := MeshInstance3D.new()
	floor.mesh = plane
	floor.position = Vector3(-51.5,.009,1.0)
	floor.layers = 16
	floor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ground_mat = ShaderMaterial.new()
	ground_mat.shader = preload("res://shaders/kirmes/asphalt.gdshader")
	var mitte := v3(data["carousel"])
	ground_mat.set_shader_parameter("mitte",Vector2(mitte.x,mitte.z))
	floor.material_override = ground_mat
	add_child(floor)
	var far_plane := PlaneMesh.new()
	far_plane.size = Vector2(640,640)
	var fern := MeshInstance3D.new()
	fern.mesh = far_plane
	fern.position = Vector3(7,-4.25,-34)
	fern.layers = 16
	var dunkel := StandardMaterial3D.new()
	dunkel.albedo_color = Color("17282b")
	dunkel.roughness = 1.0
	fern.material_override = dunkel
	fern.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(fern)
	fernland=Fernland.new()
	add_child(fernland)
	fernland.build(gelaende.get_node("Tal_0_0").material_override)
	_build_forest(r)


func _local_mist() -> void:
	if RenderingServer.get_current_rendering_method() != "forward_plus":
		return
	# Flache, weiche Nebelbänke über Wasser und Senke, nie als undurchsichtige Wand.
	var mat := FogMaterial.new()
	mat.density = .038
	mat.albedo = Color("9fb7c3")
	mat.edge_fade = .45
	mat.height_falloff = 1.35
	for z in [-76.0,-52.0,-20.0,6.0]:
		var vol := FogVolume.new()
		vol.shape = RenderingServer.FOG_VOLUME_SHAPE_ELLIPSOID
		vol.size = Vector3(12.0,3.2,15.0)
		vol.material = mat
		vol.position = Vector3(Gelaende.creek_x(z),-.07,z)
		add_child(vol)
		_mist.append(vol)
	var mud := FogVolume.new()
	mud.shape = RenderingServer.FOG_VOLUME_SHAPE_ELLIPSOID
	mud.size = Vector3(15,2.4,12)
	mud.material = mat
	mud.position = Vector3(33,-1.2,-7)
	add_child(mud)
	_mist.append(mud)
	for p in [Vector2(-55,-43),Vector2(-51,-33),Vector2(-33,-56)]:
		var mist := FogVolume.new()
		mist.shape=RenderingServer.FOG_VOLUME_SHAPE_ELLIPSOID
		mist.size=Vector3(10,1.65,7)
		mist.material=mat
		mist.position=safe_ground(Vector3(p.x,0,p.y),.24)
		add_child(mist)
		_mist.append(mist)


func _night_insects() -> void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=95733
	var points: Array[Vector3]=[]
	for z in [-79.,-70.,-55.,-42.,-20.,1.,14.]:
		for k in 15:
			var pz:float=z+rng.randf_range(-4.4,4.4)
			var x:float=Gelaende.creek_x(pz)+rng.randf_range(3.9,6.3)*(1. if k%2==0 else -1.)
			var y:=ground_height(x,pz)
			if y<Gelaende.WATER:continue
			points.append(Vector3(x,y+rng.randf_range(.35,1.5),pz))
	for k in 36:
		var x:=rng.randf_range(-63,-46)
		var z:=rng.randf_range(-56,-31)
		var y:=ground_height(x,z)
		points.append(Vector3(x,y+rng.randf_range(.38,1.7),z))
	var mesh:=QuadMesh.new()
	mesh.size=Vector2.ONE
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://shaders/kirmes/gluehwuermchen.gdshader")
	mesh.material=mat
	var multi:=MultiMesh.new()
	multi.transform_format=MultiMesh.TRANSFORM_3D
	multi.mesh=mesh
	multi.instance_count=points.size()
	var cpu_bounds:=AABB(points[0],Vector3.ZERO)
	for k in points.size():
		multi.set_instance_transform(k,Transform3D(Basis.IDENTITY,points[k]))
		cpu_bounds=cpu_bounds.expand(points[k])
	_fireflies=MultiMeshInstance3D.new()
	_fireflies.name="Gluehwuermchen"
	_fireflies.multimesh=multi
	_fireflies.set_meta("cpu_bounds",cpu_bounds.grow(1.))
	_fireflies.layers=16
	_fireflies.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_fireflies)



func _build_forest(r: Array) -> void:
	var shape_builder := preload("res://scripts/ufer.gd").new()
	shape_builder.rng.seed = 1119
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = shape_builder._model("fichte_fern")
	multi.instance_count = 208
	shape_builder.free()
	var rng := RandomNumberGenerator.new()
	rng.seed = 102
	var cpu_bounds:=AABB()
	for i in multi.instance_count:
		var side := i % 4
		var layer := floorf(i / 76.0)
		var d := rng.randf_range(3.0,12.0) + layer*14.0
		var x := rng.randf_range(r[0]-10.0,r[1]+10.0)
		var z := rng.randf_range(r[2]-10.0,r[3]+10.0)
		if side == 0: x = r[0]-d
		elif side == 1: x = r[1]+d
		elif side == 2: z = r[2]-d
		else: z = r[3]+d
		var h := rng.randf_range(4.0,9.5) + layer
		var width := h*rng.randf_range(.83,1.10)
		var b := Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(width,h,width))
		var xf:=Transform3D(b,Vector3(x,fernland.height_at(x,z)-.025,z))
		multi.set_instance_transform(i,xf)
		var bound:AABB=xf*multi.mesh.get_aabb()
		cpu_bounds=bound if i==0 else cpu_bounds.merge(bound)
	var wald := MultiMeshInstance3D.new()
	wald.name="Aussenwald"
	wald.multimesh = multi
	wald.set_meta("cpu_bounds",cpu_bounds)
	wald.layers = LAYER_STATIC
	wald.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(wald)


# ------------------------------------------------------------------ Lampen
func _halo(pos: Vector3, size: float, color: Color, energy: float) -> MeshInstance3D:
	var q := MeshInstance3D.new()
	var mesh := QuadMesh.new()
	mesh.size = Vector2.ONE
	q.mesh = mesh
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/halo.gdshader")
	m.set_shader_parameter("color", color)
	m.set_shader_parameter("energy", energy)
	q.material_override = m
	q.scale = Vector3.ONE * size
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	q.custom_aabb = AABB(Vector3.ONE * -0.8, Vector3.ONE * 1.6)
	add_child(q)
	q.position = pos
	return q


func _dyn_omni(pos: Vector3, color: Color, energy: float, reach: float) -> OmniLight3D:
	# Ein einziges Beleuchtungssystem für Welt, Figuren und Gegenstände.
	var o := OmniLight3D.new()
	o.light_color = color
	o.light_energy = energy
	o.omni_range = reach
	o.light_volumetric_fog_energy = .34
	o.light_cull_mask = LAYER_STATIC | LAYER_DYNAMIC | 4 | 8 | 16
	add_child(o)
	o.position = pos
	grid_lights.append([o, energy])
	return o


func _lights() -> void:
	var warm := Color("ffd3a0")
	var mitte := v3(data["carousel"])
	for item in data["lamps"]:
		var p := v3(item["pos"])
		var l := SpotLight3D.new()
		l.light_color = Color("d5e7ff") if item["dead"] else warm
		l.light_energy = 5.0 if item["dead"] else 6.5
		l.spot_range = 12.0
		l.spot_angle = 52.0
		l.spot_angle_attenuation = .75
		l.light_volumetric_fog_energy = .56
		l.rotation.x = -PI / 2
		add_child(l)
		l.position = p
		if item["dead"]:
			broken_lamp = l
			broken_halo = _halo(p, 1.9, l.light_color, .42)
		else:
			grid_lights.append([l, l.light_energy])
			_halo(p, 1.9, warm, .15)
			if Vector2(p.x-mitte.x,p.z-mitte.z).length() < 18.0:
				_shadow_lights.append(l)
				l.set_meta("wichtig",true)
	for t in data["tubes"]:
		var p := v3(t)
		tube_lights.append(_dyn_omni(p, Color("a1f5e1"), 2.0, 7.0))
		_halo(p, 1.6, Color("a1f5e1"), .18)
	for t in data["neons"]:
		var p := v3(t)
		_halo(p, 2.2, Color("ff4268"), .12)
		_dyn_omni(p, Color("ff4268"), 1.0, 5.0)
	# Kleine warme Lampen in den Verkaufsfenstern, mit dem Rest des Netzes geschaltet.
	for sign in data["signs"]:
		if not sign.has("counter") or sign["name"] == "WERKZEUG":
			continue
		var forward := Basis(Vector3.UP, sign["yaw"]) * Vector3.FORWARD * -1.0
		var pos := v3(sign["counter"]) + forward * .35 + Vector3(0,1.05,0)
		_dyn_omni(pos, Color("ffe2aa"), 2.8, 4.7)
	for t in data["haunt_lights"]:
		var c := Color(t["col"][0], t["col"][1], t["col"][2])
		_dyn_omni(v3(t["pos"]), c, 1.5, 6.0)
		_halo(v3(t["pos"]) + Vector3(0,.4,0), 1.1,c,.18)
	_dyn_omni(mitte + Vector3(0,-1.7,0), Color("ffad62"), 4.0, 12.0)
	_dyn_omni(mitte + Vector3(-3.2,-4.6,3), Color("e52a62"), 4.0, 7.6)
	_dyn_omni(mitte + Vector3(4.0,-3.9,1.8), Color("39dbc8"), 4.0, 8.0)
	_dyn_omni(v3(data["wheel"]) + Vector3(0,-4,4), Color("ffc98c"), 2.4, 15.0)
	_halo(v3(data["roof_sign"]) + Vector3(0,0,.5), 6.0, Color("ff9a51"), .10)


func _process(delta: float) -> void:
	_t += delta
	_flex_wackel(delta)
	var on := fposmod(sin(floorf(_t * 11.0) * 12.9898) * 43758.5453, 1.0)
	var burst := sin(_t * 0.7) + sin(_t * 1.9) * 0.6
	var e := (1.0 if on > 0.45 else 0.08) if burst > 0.2 else (0.06 if burst > -0.7 else 1.0)
	e *= power
	broken_lamp.light_energy = 5.0 * e
	for g in grid_lights:
		g[0].light_energy = g[1] * power
	for n in _neon_labels:
		var c: Color = n[1] * lerpf(0.05, 1.0, power)
		c.a = 1.0
		n[0].modulate = c
	RenderingServer.global_shader_parameter_set("power", power)
	RenderingServer.global_shader_parameter_set("dawn", dawn)
	var dd := dawn * dawn
	env.ambient_light_energy = .34 + .42 * dd
	env.ambient_light_color = Color("a0b0ce").lerp(Color("bac2e0"), dd)
	env.fog_light_color = Color("374a63").lerp(Color("936e79"), dd)
	_follow_camera(_delta_rain(delta))
	broken_halo.material_override.set_shader_parameter("energy", 0.6 * e)


# ------------------------------------------------------------------ Kollision
func _shape(parent: Node, shape: Shape3D, xf: Transform3D) -> void:
	var c := CollisionShape3D.new()
	c.shape = shape
	c.transform = xf
	parent.add_child(c)


func _collision() -> void:
	var body := StaticBody3D.new()
	add_child(body)
	_solid = body
	var shape: ConcavePolygonShape3D = gelaende.ground_mesh.create_trimesh_shape()
	shape.backface_collision = true
	var floor_body := StaticBody3D.new()
	add_child(floor_body)
	_shape(floor_body, shape, Transform3D.IDENTITY)
	var safety := WorldBoundaryShape3D.new()
	safety.plane = Plane(Vector3.UP,-8.0)
	_shape(body, safety, Transform3D.IDENTITY)
	for c in data["colliders"]:
		match c["t"]:
			"box":
				var b := BoxShape3D.new()
				b.size = v3(c["s"])
				_shape(body, b, Transform3D(Basis(Vector3.UP, c["yaw"]), v3(c["c"])))
				if c.get("gate", false):
					gate_shape = body.get_child(-1)
			"cyl":
				var y := CylinderShape3D.new()
				y.radius = c["r"]
				y.height = c["h"]
				_shape(body, y, Transform3D(Basis.IDENTITY, v3(c["c"])))
			"ramp":
				var a := v3(c["a"])
				var e := v3(c["b"])
				var fwd := (e - a).normalized()
				var side := fwd.cross(Vector3.UP).normalized()
				var up := side.cross(fwd)
				var b := BoxShape3D.new()
				b.size = Vector3(a.distance_to(e) + 0.1, 0.3, c["w"])
				_shape(body, b, Transform3D(Basis(fwd, up, side), (a + e) / 2 - up * 0.15))
	# nur dort, wo die Schiene zu niedrig zum Durchlaufen ist
	for i in range(0, track.n, 2):
		var q := track.p[i]
		if q.y - ground_height(q.x,q.z) < 2.45:
			var f := track.frame(i * track.step)
			var b := BoxShape3D.new()
			b.size = Vector3(track.step * 2.0 + 0.05, 0.55, 1.1)
			_shape(body, b, f * Transform3D(Basis.IDENTITY, Vector3(0, -0.28, 0)))


# ------------------------------------------------------------------ Schilder, Pult, Schrauben
func _map_details() -> void:
	var posts := [Vector2(-14,-66),Vector2(-2,-47),Vector2(31,-41),Vector2(68,-9),Vector2(32,-10),Vector2(-34,-20)]
	for i in posts.size():
		var h: Array = Gelaende.HAZARDS[i]
		var p: Vector2 = posts[i]
		var at := safe_ground(Vector3(p.x,0,p.y),0)
		var post := style_model(preload("res://assets/models/kirmes/rad_schild.glb"),false)
		add_child(post)
		post.position = at
		post.rotation.y = .45
		var text := label(h[1],.15,Color("ffe0a6"),post)
		text.position = Vector3(0,1.51,.165)
		var rear := label(h[1],.126,Color("221c1d"),post)
		rear.position=Vector3(0,1.51,-.115)
		rear.rotation.y=PI
	for z in Gelaende.CROSSINGS:
		_bridge(z, 2.12 if z == -63.0 else 2.52)
	_haunt_front()
	var kulisse:=preload("res://scripts/kulisse.gd").new()
	add_child(kulisse)
	kulisse.build(self)


func _timber(p: Vector3, size: Vector3, tint: Color, solid := false, glow := false) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = p
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	if glow:
		mat.emission_enabled = true
		mat.emission = tint
		mat.emission_energy_multiplier = 1.15
	mi.material_override = mat
	add_child(mi)
	if solid:
		solid_box(p,size)
	return mi


func _round_globe(at:Vector3,color:Color,radius:float)->MeshInstance3D:
	var mesh:=SphereMesh.new()
	mesh.radius=radius
	mesh.height=radius*2.15
	mesh.radial_segments=18
	mesh.rings=9
	var globe:=MeshInstance3D.new()
	globe.name="RundeKirmeslampe"
	globe.set_meta("runde_lampe",true)
	globe.mesh=mesh
	var glow:=ShaderMaterial.new()
	glow.shader=preload("res://shaders/kirmes/fahrlicht.gdshader")
	glow.set_shader_parameter("farbe",color)
	glow.set_shader_parameter("strahlkraft",1.65)
	glow.set_shader_parameter("lauf",false)
	globe.material_override=glow
	globe.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(globe)
	globe.position=at
	return globe


func _bridge(z: float, half: float) -> void:
	var x := Gelaende.creek_x(z)
	var wood := Color("946a49")
	for i in 26:
		var plank := _timber(Vector3(x-6.25+i*.5,-.05,z),Vector3(.485,.15,half*2),wood.lightened(.035*(i%3)))
		if z==-63.0:
			plank.position.y=ground_height(plank.position.x,z)-.06
			plank.rotation.z=atan2(ground_height(plank.position.x+.24,z)-ground_height(plank.position.x-.24,z),.48)
			wackel_planks.append([plank,plank.position.y,plank.rotation.z])
			plank.set_meta("wackel_plank",true)
		_bridge_finish(plank,wood.lightened(.042*(i%5)),true)
	for side in [-1,1]:
		var edge: float = z+half*side
		_timber(Vector3(x,.57,edge),Vector3(13,1.14,.11),Color("452b20"),true).visible = false
		for h in [.18,.64,1.1]:
			_bridge_finish(_timber(Vector3(x,h,edge),Vector3(13,.11,.14),wood),wood,false)
		for j in 7:
			var at := Vector3(x-6.36+j*2.12,0,edge)
			_bridge_finish(_timber(at+Vector3.UP*.47,Vector3(.19,1.59,.19),wood),wood.darkened(.12),false)
			if j%3 == 0:
				_round_globe(at+Vector3.UP*1.32,Color("ffb561"),.11)
				_dyn_omni(at+Vector3.UP*1.65,Color("ffc382"),1.35,5.6)


# Cosmetic timber flex from replicated cart/worker positions. The terrain
# grid remains the single authoritative collision surface and actual
# uneven deck; flex only lowers the cap by a few centimetres.
func _flex_wackel(delta:float)->void:
	if wackel_planks.is_empty():return
	var parent:=get_parent()
	if parent==null:return
	var carts=parent.get("carts")
	var players=parent.get("players")
	var loads:Array=[]
	if carts is Array:
		for cart in carts:
			if is_instance_valid(cart) and absf(cart.global_position.z+63.)<2.8:
				loads.append([cart.global_position.x,.68+(.27 if cart.cargo!=0 else 0.),minf(absf(cart.speed)/5.,1.)])
	if players is Dictionary:
		for p in players.values():
			if is_instance_valid(p) and absf(p.global_position.z+63.)<2.6:
				loads.append([p.global_position.x,.20,.25])
	var blend:=1.-exp(-delta*12.)
	for i in wackel_planks.size():
		var entry:Array=wackel_planks[i]
		var plank:MeshInstance3D=entry[0]
		var pressure:=0.
		var rolling:=0.
		for load_info in loads:
			var weight:float=1.-smoothstep(.15,1.55,absf(plank.position.x-float(load_info[0])))
			pressure+=float(load_info[1])*weight
			rolling=maxf(rolling,float(load_info[2])*weight)
		pressure=minf(pressure,1.2)
		plank.position.y=lerpf(plank.position.y,float(entry[1])-.052*pressure,blend)
		plank.rotation.z=lerpf(plank.rotation.z,float(entry[2])+.047*pressure*sin(_t*(8.+rolling*6.)+i*.9),blend)


# Analytisch gerundeter Kasten: nur sichtbares Mesh, kein Collider wird ersetzt.
func _beveled_box(size: Vector3) -> ArrayMesh:
	var key := str(size)
	if _bevel_meshes.has(key): return _bevel_meshes[key]
	var half:=size*.5
	var radius:=minf(.022,minf(half.x,minf(half.y,half.z))*.36)
	var inner:=half-Vector3.ONE*radius
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var axes: Array[Vector3]=[Vector3.RIGHT,Vector3.UP,Vector3.BACK]
	for a in 3:
		var u: int=(a+1)%3
		var v: int=(a+2)%3
		for sign_side in [-1,1]:
			var grid_u: Array[float]=[-half[u],-inner[u]-.45*radius,-inner[u],inner[u],inner[u]+.45*radius,half[u]]
			var grid_v: Array[float]=[-half[v],-inner[v]-.45*radius,-inner[v],inner[v],inner[v]+.45*radius,half[v]]
			for j in 5:
				for k in 5:
					for pair in [[k,j],[k,j+1],[k+1,j],[k+1,j],[k,j+1],[k+1,j+1]]:
						var cube:Vector3=axes[a]*half[a]*sign_side+axes[u]*grid_u[pair[0]]+axes[v]*grid_v[pair[1]]*sign_side
						var core:=cube.clamp(-inner,inner)
						var norm:Vector3=(cube-core).normalized()
						st.set_normal(norm)
						st.add_vertex(core+norm*radius)
	var result:=st.commit()
	_bevel_meshes[key]=result
	return result


func _bridge_finish(mi: MeshInstance3D, tint: Color, plank: bool) -> void:
	var key := "bridge_%s_%s" % [str(tint),str(plank)]
	if not _mats.has(key):
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/kirmes/brucke.gdshader")
		mat.set_shader_parameter("grund",tint)
		mat.set_shader_parameter("planke",plank)
		mat.set_shader_parameter("muster",preload("res://assets/grafik/holz_faser.png"))
		mat.set_shader_parameter("holz_farbe",preload("res://assets/grafik/pbr/holz_farbe.jpg"))
		mat.set_shader_parameter("holz_nr",preload("res://assets/grafik/pbr/holz_nr.jpg"))
		_mats[key] = mat
	mi.material_override = _mats[key]
	if mi.mesh is BoxMesh:
		var base: BoxMesh=mi.mesh
		var smooth_mesh:=_beveled_box(base.size)
		_bevel_parts.append([mi,base,smooth_mesh])
		mi.mesh=smooth_mesh if graphics_quality>=2 else base


func _haunt_front() -> void:
	# Bemalte, gealterte Schausteller-Fassade; die tatsächlichen Seiteneingänge bleiben frei.
	_timber(Vector3(-55,4.27,-62.76),Vector3(19.95,3.98,.16),Color("321e42"))
	var mural := MeshInstance3D.new()
	var panel := QuadMesh.new()
	panel.size = Vector2(19.86,3.87)
	mural.mesh = panel
	var image := StandardMaterial3D.new()
	image.albedo_texture = preload("res://assets/grafik/geisterfassade.svg")
	image.roughness = .83
	image.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mural.material_override = image
	mural.position = Vector3(-55,4.27,-62.665)
	add_child(mural)
	for side in [-1,1]:
		var x: float = -55+side*7.35
		_dyn_omni(Vector3(x,4,-60.9),Color("a6ecd1"),1.2,5.4)
	for h in [2.4,6.12]:
		_timber(Vector3(-55,h,-62.61),Vector3(20,.16,.17),Color("b33042"))
		for i in 32:
			_round_globe(Vector3(-64.6+.62*i,h,-62.44),Color("ffac51"),.065)
	var sign := label("GEISTERBAHN",1.16,Color("ffdfaf"))
	sign.position=Vector3(-55,4.70,-62.47)
	sign.outline_size=5
	sign.outline_modulate=Color("462722")
	var arrow := label("EINGANG    →",.55,Color("9affe1"))
	arrow.position=Vector3(-55,3.70,-62.47)
	arrow.outline_size=3
	arrow.outline_modulate=Color("102227")
	_dyn_omni(Vector3(-55,5,-60),Color("ff7858"),2.4,7.0)


func label(text: String, size: float, color: Color, parent: Node3D = self) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = 96
	l.pixel_size = size / 96.0
	l.modulate = color
	l.outline_size = 0
	l.double_sided = false
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Impact", "Arial Black", "Arial"])
	l.font = f
	parent.add_child(l)
	return l


func _signs() -> void:
	for s in data["signs"]:
		if s["name"] == "WERKZEUG":
			continue # Schild ist jetzt Teil des neuen Budenmodells.
		var title: String = {"TÜFF":"TÜV","CREPES":"CRÊPES","SCHIESSBUDE":"SCHIEẞBUDE","WILLKOMMEN":"KIRMES · EINTRITT FREI"}.get(s["name"],s["name"])
		var l := label(title, .43 if s["name"] == "WILLKOMMEN" else s.get("s", 0.56), Color("f5e1b5") if s.get("paint", false) else Color(1.42,1.15,.72))
		l.position = v3(s["pos"]) + Basis(Vector3.UP, s["yaw"]) * Vector3(0, 0, .16 if s["name"] == "WILLKOMMEN" else .06)
		if not s.get("paint", false):
			_neon_labels.append([l, l.modulate])
		l.rotation.y = s["yaw"]
	var h := label("WILDE HILDE", 1.45, Color(1.6, 1.15, 0.55))
	h.position = v3(data["roof_sign"]) + Vector3(0, 0, .21)
	_neon_labels.append([h, h.modulate])
	var plate := BoxMesh.new()
	plate.size = Vector3(0.5, 0.42, 0.03)
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color(0.62, 0.44, 0.03)
	pm.emission_enabled = true
	pm.emission = Color(0.62, 0.44, 0.03)
	pm.emission_energy_multiplier = 0.16
	for i in data["supports"].size():
		var s: Dictionary = data["supports"][i]
		var dir := v3(s["dir"])
		var yaw := atan2(-dir.x, -dir.z)
		var top := v3(s["top"])
		var spots: Array = [v3(s["pos"]) + Vector3(0, minf(1.55, top.y - 0.45), 0)]
		var side := v3(s["side"])
		side.y = 0.0
		if top.y > 2.0:
			spots.append(top + side.normalized() * 1.15 + Vector3(0, 1.0, 0))
		for k in spots.size():
			var holder := Node3D.new()
			add_child(holder)
			holder.position = spots[k]
			holder.rotation.y = yaw
			for f in 2:
				var off: float = (s["r"] + 0.05) if k == 0 else 0.02
				var mi := MeshInstance3D.new()
				mi.mesh = plate
				mi.material_override = pm
				holder.add_child(mi)
				mi.position.z = off if f == 0 else -off
				var l := label(str(i + 1), 0.36, Color(0.02, 0.02, 0.02), holder)
				l.position.z = (off + 0.02) if f == 0 else -(off + 0.02)
				l.rotation.y = 0.0 if f == 0 else PI
			if k == 1:
				var pole := MeshInstance3D.new()
				var cy := CylinderMesh.new()
				cy.top_radius = 0.025
				cy.bottom_radius = 0.025
				cy.height = 1.2
				cy.radial_segments = 6
				pole.mesh = cy
				pole.material_override = dyn_mat("frame")
				holder.add_child(pole)
				pole.position.y = -0.75


func _bolts() -> void:
	for s in data["supports"]:
		var row: Array[Node3D] = []
		for q in s["bolts"]:
			var b := style_model(BOLT_NEU)
			add_child(b)
			b.position = v3(q)
			b.rotation.y = randf() * TAU
			row.append(b)
		bolts.append(row)


## shake: 0..1, wie stark der Wagen gerade an der Stuetze ruettelt
func pose_bolt(i: int, k: int, loose: bool, shake: float) -> void:
	var b: Node3D = bolts[i][k]
	var base: float = data["supports"][i]["bolts"][k][1]
	if loose:
		var j := shake * 0.05
		b.position.y = base + 0.055 + absf(sin(_t * 37.0 + k)) * j
		b.rotation.x = 0.30 + sin(_t * 29.0 + i) * shake * 0.35
		b.rotation.z = 0.16 + sin(_t * 31.0 + k) * shake * 0.35
	else:
		b.position.y = base
		b.rotation.x = 0.0
		b.rotation.z = 0.0


func spark(pos: Vector3, amount := 70, power := 6.0) -> void:
	var p := CPUParticles3D.new()
	var m := BoxMesh.new()
	m.size = Vector3(0.012, 0.24, 0.012)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color(2.0, 1.5, 0.9)
	m.material = mat
	p.mesh = m
	p.amount = amount
	p.lifetime = 1.0
	p.one_shot = true
	p.explosiveness = 0.75
	p.direction = Vector3.UP
	p.spread = 85.0
	p.initial_velocity_min = power * 0.3
	p.initial_velocity_max = power
	p.gravity = Vector3(0, -9.8, 0)
	p.particle_flag_align_y = true
	p.scale_amount_min = 0.4
	p.scale_amount_max = 1.1
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1.7, 1.35, 0.65), Color(1.15, 0.42, 0.06), Color(0.10, 0.025, 0.0)])
	g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	p.color_ramp = g
	add_child(p)
	p.global_position = pos
	p.emitting = true
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.62, 0.25)
	l.light_energy = 7.0
	l.omni_range = 11.0
	add_child(l)
	l.global_position = pos
	var tw := create_tween()
	tw.tween_property(l, "light_energy", 0.0, 0.7)
	tw.tween_callback(l.queue_free)
	get_tree().create_timer(2.2).timeout.connect(p.queue_free)


## Glimmt nach, damit man vom Boden sieht, wo es gerumst hat
func smolder(pos: Vector3, seconds: float) -> void:
	var p := CPUParticles3D.new()
	var m := QuadMesh.new()
	m.size = Vector2(0.7, 0.7)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	var gt := GradientTexture2D.new()
	gt.width = 64
	gt.height = 64
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.0)
	var gg := Gradient.new()
	gg.colors = PackedColorArray([Color(1, 1, 1, 0.5), Color(1, 1, 1, 0)])
	gt.gradient = gg
	mat.albedo_texture = gt
	m.material = mat
	p.mesh = m
	p.amount = 14
	p.lifetime = 2.6
	p.direction = Vector3.UP
	p.spread = 14.0
	p.initial_velocity_min = 0.5
	p.initial_velocity_max = 1.1
	p.gravity = Vector3(0.25, 0.25, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.6
	p.color = Color(0.20, 0.18, 0.17, 0.5)
	add_child(p)
	p.global_position = pos
	var h := _halo(pos, 1.5, Color(1.0, 0.35, 0.08), 0.9)
	var tw := create_tween()
	tw.tween_method(func(e: float) -> void: h.material_override.set_shader_parameter("energy", e), 0.9, 0.0, seconds)
	tw.tween_callback(func() -> void: p.emitting = false)
	tw.tween_interval(3.0)
	tw.tween_callback(p.queue_free)
	tw.tween_callback(h.queue_free)


# ------------------------------------------------------------------ Tor, Regen, Spiegelung
func _gate() -> void:
	var a := v3(data["gate"][0])
	var b := v3(data["gate"][1])
	for i in 2:
		var hinge := Node3D.new()
		add_child(hinge)
		hinge.position = (a if i == 0 else b) + Vector3(0,1,0)
		var fluegel := style_model(TORFLUEGEL)
		hinge.add_child(fluegel)
		if i == 1:
			fluegel.scale.x = -1.0
		gate_bars.append(hinge)


func open_gate(open: bool) -> void:
	gate_shape.set_deferred("disabled",open)
	for i in 2:
		var tw := create_tween()
		tw.tween_property(gate_bars[i],"rotation:y",(1.48 if i == 0 else -1.48) if open else 0.0,.9).set_trans(Tween.TRANS_SINE)


func _rain() -> void:
	rain = GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(9, 0.5, 9)
	pm.direction = Vector3(0.10, -1, 0.04)
	pm.spread = 1.5
	pm.initial_velocity_min = 11.0
	pm.initial_velocity_max = 13.5
	pm.gravity = Vector3.ZERO
	rain.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.012, 0.47)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	m.billboard_keep_scale = true
	m.albedo_color = Color(0.64, 0.76, 0.87, 0.22)
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	m.distance_fade_min_distance = 1.6
	m.distance_fade_max_distance = 4.5
	q.material = m
	rain.draw_pass_1 = q
	rain.amount = 650
	rain.lifetime = 0.75
	rain.preprocess = 0.7
	rain.local_coords = false
	rain.visibility_aabb = AABB(Vector3(-14, -14, -14), Vector3(28, 28, 28))
	rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rain)


func under_roof(p: Vector3) -> bool:
	if haunt_rect.has_point(Vector2(p.x, p.z)):
		return true
	return p.y < 16.6 and absf(p.x-54.0) < 8.6 and p.z > -56.0 and p.z < -48.8


func _delta_rain(delta: float) -> float:
	_rain_check -= delta
	return delta


func _follow_camera(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	rain.global_position = cam.global_position + Vector3(0, 5.5, 0) - cam.global_basis.z * Vector3(3.5, 0, 3.5)
	if _rain_check <= 0.0:
		_rain_check = 0.2
		rain.visible = raining and not under_roof(cam.global_position)
	ground_mat.set_shader_parameter("regen", 1.0 if raining else 0.0)
	var on := refl_wanted and cam.global_position.y > 0.05
	ground_mat.set_shader_parameter("spiegeln", on)
	if not on:
		refl_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if on:
		var sz := Vector2i(Vector2(get_viewport().get_visible_rect().size) * _refl_scale).max(Vector2i(2,2))
		if refl_vp.size != sz:
			refl_vp.size = sz
		var b := cam.global_basis.orthonormalized()
		var mirror := func(v: Vector3) -> Vector3: return Vector3(v.x, -v.y, v.z)
		var c := cam.global_position
		refl_cam.global_transform = Transform3D(Basis(mirror.call(b.x), -mirror.call(b.y), mirror.call(b.z)), Vector3(c.x, -c.y, c.z))
		refl_cam.fov = cam.fov
		refl_vp.render_target_update_mode = SubViewport.UPDATE_ONCE


func _reflection() -> void:
	refl_vp = SubViewport.new()
	refl_vp.size = Vector2i(640, 360)
	refl_vp.positional_shadow_atlas_size = 0
	refl_vp.msaa_3d = Viewport.MSAA_DISABLED
	add_child(refl_vp)
	refl_cam = Camera3D.new()
	refl_cam.near = 0.08
	refl_cam.far = 130.0
	refl_cam.cull_mask = 0xFFFFF & ~(4 | 16)
	var e: Environment = env.duplicate()
	e.glow_enabled = false
	e.volumetric_fog_enabled = false
	e.ssao_enabled = false
	e.ssil_enabled = false
	refl_cam.environment = e
	refl_vp.add_child(refl_cam)
	refl_cam.current = true
	ground_mat.set_shader_parameter("spiegelbild", refl_vp.get_texture())
	set_graphics_quality(graphics_quality)


## Anvisierbare Stelle: fester Ort oder Node plus Versatz
func add_spot(kind: String, arg: int, node: Node3D, off: Vector3, radius: float, reach := 2.6) -> void:
	spots.append({"kind": kind, "arg": arg, "node": node, "off": off, "radius": radius, "reach": reach})


func prim(mesh: Mesh, mat_name: String, parent: Node3D, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = dyn_mat(mat_name)
	mi.layers = LAYER_DYNAMIC
	parent.add_child(mi)
	mi.position = pos
	return mi


func solid_box(centre: Vector3, size: Vector3) -> void:
	var b := BoxShape3D.new()
	b.size = size
	_shape(_solid, b, Transform3D(Basis.IDENTITY, centre))


## Gemeinsame Höhen/Bereichsprüfung für Gäste, Spieler, Gegenstände und Fahrzeuge.
func ground_height(x: float,z: float) -> float:
	return Gelaende.height_at(x,z)


func within_park(p: Vector3) -> bool:
	return Gelaende.BOUNDS.grow(2.0).has_point(Vector2(p.x,p.z)) and p.y > ground_height(p.x,p.z)-4.5


func safe_ground(p: Vector3,lift := .05) -> Vector3:
	var x := clampf(p.x,Gelaende.BOUNDS.position.x+1.5,Gelaende.BOUNDS.end.x-1.5)
	var z := clampf(p.z,Gelaende.BOUNDS.position.y+1.5,Gelaende.BOUNDS.end.y-1.5)
	return Vector3(x,ground_height(x,z)+lift,z)


func terrain_surface(p: Vector3) -> String:
	return Gelaende.surface_at(p)


func _festoon(a: Vector3,b: Vector3) -> void:
	var last := a
	var bulb_groups: Array=[[],[],[]]
	for i in range(1,17):
		var t:=i/16.0
		var p:=a.lerp(b,t)-Vector3.UP*(.83*4*t*(1-t))
		var wire:=_timber((p+last)*.5,Vector3(.028,.028,last.distance_to(p)+.02),Color("2d2726"))
		wire.look_at(p)
		bulb_groups[i%3].append(p-Vector3.UP*.096)
		last=p
	for c in 3:
		var mesh:=SphereMesh.new()
		mesh.radius=.052
		mesh.height=.127
		mesh.radial_segments=10
		mesh.rings=5
		var mat:=ShaderMaterial.new()
		mat.shader=preload("res://shaders/kirmes/fahrlicht.gdshader")
		mat.set_shader_parameter("farbe",[Color("ffae42"),Color("ef4330"),Color("70dfb5")][c])
		mat.set_shader_parameter("strahlkraft",1.85)
		mat.set_shader_parameter("lauf",false)
		mesh.material=mat
		var multi:=MultiMesh.new()
		multi.transform_format=MultiMesh.TRANSFORM_3D
		multi.mesh=mesh
		multi.instance_count=bulb_groups[c].size()
		var cpu_bounds:=AABB()
		for k in multi.instance_count:
			var xf:=Transform3D(Basis.IDENTITY,bulb_groups[c][k])
			multi.set_instance_transform(k,xf)
			var bound:=xf*mesh.get_aabb()
			cpu_bounds=bound if k==0 else cpu_bounds.merge(bound)
		var group:=MultiMeshInstance3D.new()
		group.name="Rundbirnen"
		group.set_meta("cpu_bounds",cpu_bounds)
		group.multimesh=multi
		group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(group)
		_festoon_lamps+=multi.instance_count


func _lantern_part(mesh: Mesh, pos: Vector3, material: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.position = pos
	add_child(mi)
	return mi


func _path_lantern(at: Vector3) -> void:
	var post := _timber(at+Vector3.UP*2.15,Vector3(.15,4.3,.15),Color("583e31"))
	_bridge_finish(post,Color("72523b"),false)
	var metal := dyn_mat("lantern")
	var base := CylinderMesh.new()
	base.top_radius=.20
	base.bottom_radius=.23
	base.height=.11
	base.radial_segments=12
	_lantern_part(base,at+Vector3.UP*3.67,metal)
	var glass := CylinderMesh.new()
	glass.top_radius=.115
	glass.bottom_radius=.15
	glass.height=.39
	glass.radial_segments=12
	var glow := ShaderMaterial.new()
	glow.shader=preload("res://shaders/kirmes/fahrlicht.gdshader")
	glow.set_shader_parameter("farbe",Color("ffdc90"))
	glow.set_shader_parameter("strahlkraft",1.6)
	glow.set_shader_parameter("lauf",false)
	_lantern_part(glass,at+Vector3.UP*3.91,glow)
	for k in 4:
		var a := TAU*k/4.0+PI*.25
		var rail := at+Vector3(cos(a)*.151,3.91,sin(a)*.151)
		_timber(rail,Vector3(.032,.44,.032),Color("253c39"))
	var roof := CylinderMesh.new()
	roof.top_radius=.045
	roof.bottom_radius=.27
	roof.height=.18
	roof.radial_segments=12
	_lantern_part(roof,at+Vector3.UP*4.22,metal)
	_halo(at+Vector3.UP*3.92,1.15,Color("ffd594"),.17)


func _approaches() -> void:
	var poles: Array[Vector3]=[]
	for p: Vector2 in [Vector2(-12,-38),Vector2(-7,-23),Vector2(-1,-23),Vector2(16,-23),
			Vector2(16,-41),Vector2(33,-30),Vector2(26,-36),Vector2(30,-48),
			Vector2(44,-41),Vector2(63,-41),Vector2(71,-34),Vector2(77,-25),
			Vector2(70,-10),Vector2(55,-7),Vector2(41,-9),Vector2(28,-3),Vector2(15,-9),
			Vector2(-10,-49),Vector2(-6,-60),Vector2(-36,-59),Vector2(-51,-55),Vector2(-62,-45),Vector2(-51,-28),Vector2(32,-41)]:
		var at:=safe_ground(Vector3(p.x,0,p.y),-.16)
		_path_lantern(at)
		var lamp := _dyn_omni(at+Vector3.UP*3.82,Color("ffc581"),4.0,12.0)
		if poles.size() in [4,10,19]:
			_shadow_lights.append(lamp)
		poles.append(at+Vector3.UP*4.25)
	# Reflektierende Markierung am Abbruch über dem Betriebshof.
	for i in 6:
		var at:=safe_ground(Vector3(27+i*1.14,0,-36.3+i*.43),-.16)
		_timber(at+Vector3.UP*.54,Vector3(.14,1.3,.14),Color("4b3127"))
		_timber(at+Vector3.UP*1.1,Vector3(.15,.16,.15),Color("ff8211"),false,true)
	for pair in [[1,2],[2,3],[3,4],[12,13],[19,20]]:
		_festoon(poles[pair[0]],poles[pair[1]])
	for z in [-83,-71,-53,-40,-20,1,14]:
		var at:=safe_ground(Vector3(Gelaende.creek_x(z)+3.9,0,z),0)
		_timber(at+Vector3.UP*.46,Vector3(.13,1.05,.13),Color("623d2b"))
		_timber(at+Vector3.UP,Vector3(.18,.21,.18),Color("ffce91"),false,true)
		_dyn_omni(at+Vector3.UP*1.52,Color("ffd39d"),2.5,8.2)
	for p in [Vector3(-25,0,-12.49),Vector3(-12,0,-12.49),Vector3(-25,0,-7.51),Vector3(-12,0,-7.51)]:
		_timber(p+Vector3.UP*1.98,Vector3(.17,4.0,.17),Color("78452e"))
	for z in [-12.49,-7.51]:
		_festoon(Vector3(-25,4,z),Vector3(-12,4,z))
	for x in [-25,-12]:
		_festoon(Vector3(x,4,-12.49),Vector3(x,4,-7.51))
	for i in 5:
		var pos:=Vector3(14.55,.56,-38.9+i*.84)
		var hay:=i<3
		_timber(pos,Vector3(1.43,1.04,.79),Color("b89140" if hay else "77543d"),true)
		for s in [-1,1]:
			_timber(pos+Vector3(s*.43,0,0),Vector3(.07,1.06,.81),Color("43352e"))
	for i in 19:
		_timber(Vector3(-.94+i*.26,1,-37.9),Vector3(.042,2,.05),Color("777b75"))
	for i in 6:
		_timber(Vector3(1.4,.15+i*.36,-37.9),Vector3(4.85,.04,.05),Color("8b8b75"))
	solid_box(Vector3(1.4,1,-37.9),Vector3(4.85,2,.05))
	for i in 8:
		_timber(Vector3(-.45+.42*i,.19+i*.04,-38.7),Vector3(1.6,.18,.48),Color("704638")).rotation.y=i*.72
	var sign := label("BETRIEBSHOF",.54,Color("ffcf74"))
	sign.position=Vector3(7,3.54,-34.2)
