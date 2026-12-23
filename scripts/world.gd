extends Node3D
## Rummelplatz: laedt die Blender-Modelle, Materialien, Lampen, Kollision und Schrauben.

const Track := preload("res://scripts/track.gd")
const LAYER_STATIC := 1
const LAYER_DYNAMIC := 2
const PARK_NEU := preload("res://assets/models/kirmes/park_neu.glb")
const FICHTE := preload("res://assets/models/kirmes/fichte.glb")
const BOLT_NEU := preload("res://assets/models/kirmes/bolt_neu.glb")
const TORFLUEGEL := preload("res://assets/models/kirmes/torfluegel.glb")

const BAKED := {
	"steel": {"tint": Color(0.52, 0.13, 0.09), "rust": 0.44, "rough": 0.5},
	"rail": {"tint": Color(0.46, 0.45, 0.44), "rust": 0.30, "rough": 0.32, "metal": 0.6},
	"frame": {"tint": Color(0.52, 0.53, 0.52), "rust": 0.34, "rough": 0.5, "metal": 0.3},
	"wood": {"tint": Color(0.60, 0.57, 0.54), "rust": 0.0, "rough": 0.62, "detail": "wood", "uv": 0.5},
	"panel_a": {"tint": Color(0.60, 0.09, 0.08), "rust": 0.28, "rough": 0.42},
	"panel_b": {"tint": Color(0.80, 0.76, 0.66), "rust": 0.28, "rough": 0.45},
	"concrete": {"tint": Color(0.55, 0.54, 0.51), "rust": 0.0, "rough": 0.9},
	"yellow": {"tint": Color(0.86, 0.62, 0.08), "rust": 0.34, "rough": 0.45},
	"dark": {"tint": Color(0.18, 0.18, 0.19), "rust": 0.12, "rough": 0.6},
	"haunt": {"tint": Color(0.34, 0.17, 0.42), "rust": 0.2, "rough": 0.7, "detail": "wood", "uv": 0.42},
	"white": {"tint": Color(0.80, 0.80, 0.77), "rust": 0.14, "rough": 0.35},
	"glass": {"tint": Color(0.05, 0.06, 0.08), "rust": 0.0, "rough": 0.14},
	"paper": {"tint": Color(0.72, 0.69, 0.60), "rust": 0.0, "rough": 0.9},
}
const GLOW := {
	"bulb": [Color(1.0, 0.62, 0.27), 1.9, 0.35],
	"lamp": [Color(1.0, 0.74, 0.46), 2.0, 0.0],
	"tube": [Color(0.78, 1.0, 0.89), 2.0, 0.12],
	"neon": [Color(1.0, 0.17, 0.12), 2.0, 0.2],
}
const DYN := {
	"car_paint": [Color(0.05, 0.19, 0.45), 0.28, 0.0],
	"chrome": [Color(0.40, 0.40, 0.42), 0.34, 0.6],
	"seat": [Color(0.06, 0.05, 0.05), 0.6, 0.0],
	"vest": [Color(0.72, 0.84, 0.05), 0.75, 0.0],
	"reflex": [Color(0.95, 0.95, 0.95), 0.3, 0.0],
	"cloth": [Color(0.06, 0.08, 0.14), 0.9, 0.0],
	"skin": [Color(0.72, 0.50, 0.40), 0.6, 0.0],
	"helmet": [Color(0.90, 0.88, 0.82), 0.35, 0.0],
	"dark": [Color(0.04, 0.04, 0.045), 0.5, 0.0],
	"frame": [Color(0.40, 0.40, 0.40), 0.45, 0.5],
	"yellow": [Color(0.80, 0.55, 0.06), 0.6, 0.0],
	"bulb": [Color(1.0, 0.72, 0.40), 0.3, 0.0],
	"neon": [Color(1.0, 0.15, 0.10), 0.3, 0.0],
	"eye": [Color(0.85, 1.0, 0.35), 0.3, 0.0],
	"panel_a": [Color(0.55, 0.05, 0.045), 0.4, 0.0],
	"panel_b": [Color(0.80, 0.75, 0.62), 0.45, 0.0],
	"fur": [Color(0.17, 0.15, 0.13), 0.95, 0.0],
	"fur_d": [Color(0.035, 0.032, 0.03), 0.8, 0.0],
	"sheet": [Color(0.30, 0.32, 0.30), 0.9, 0.0],
	"glass": [Color(0.05, 0.06, 0.08), 0.1, 0.0],
}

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
var _reflection_elapsed := 0.0
var _moon: DirectionalLight3D
var _shadow_lights: Array[Light3D] = []
var _refl_scale := .42
var _refl_interval := 1.0 / 15.0
var haunt_rect: Rect2
var _rain_check := 0.0
var _neon_labels: Array = []
var _mats := {}
var _tex := {}
var _t := 0.0


static func v3(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])


func _init() -> void:
	data = JSON.parse_string(FileAccess.get_file_as_string("res://assets/park.json"))
	track = Track.new(data)


func _ready() -> void:
	for n in ["asphalt", "asphalt_n", "grunge", "grunge_n", "wood", "wood_n", "ground_light"]:
		_tex[n] = load("res://assets/textures/%s.png" % n)
	_environment()
	_static_models()
	_lights()
	_collision()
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
	env.ambient_light_color = Color("98a5ce")
	env.ambient_light_energy = .295
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = .91
	env.fog_enabled = true
	env.fog_light_color = Color("323e66")
	env.fog_light_energy = .45
	env.fog_density = .018
	env.fog_sky_affect = .18
	env.glow_enabled = true
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.glow_intensity = .38
	env.glow_hdr_threshold = 1.4
	env.glow_bloom = .014
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	_moon = DirectionalLight3D.new()
	_moon.light_color = Color("a9bfe6")
	_moon.light_energy = .38
	_moon.light_volumetric_fog_energy = .15
	_moon.rotation_degrees = Vector3(-42,153,0)
	_moon.directional_shadow_max_distance = 48.0
	add_child(_moon)


func set_graphics_quality(i: int) -> void:
	graphics_quality = clampi(i, 0, 3)
	var forward := RenderingServer.get_current_rendering_method() == "forward_plus"
	var high := graphics_quality >= 2 and forward
	var ultra := graphics_quality == 3 and forward
	env.volumetric_fog_enabled = high
	env.volumetric_fog_density = .017
	env.volumetric_fog_length = 36.0 if not ultra else 52.0
	env.volumetric_fog_albedo = Color("a3b6d6")
	env.volumetric_fog_anisotropy = .36
	env.volumetric_fog_ambient_inject = .10
	env.ssao_enabled = high
	env.ssao_radius = .38
	env.ssao_intensity = 2.45
	env.ssao_power = 1.42
	env.ssao_detail = .7
	env.ssil_enabled = high
	env.ssil_radius = 1.65
	env.ssil_intensity = 1.25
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
	_refl_scale = [0.0, .28, .42, .58][graphics_quality]
	_refl_interval = [1.0, .12, .066, .033][graphics_quality]
	_reflection_elapsed = _refl_interval


# ------------------------------------------------------------------ Material
func baked_mat(mat_name: String) -> Material:
	var key := "b_" + mat_name
	if _mats.has(key):
		return _mats[key]
	var m: Material
	if GLOW.has(mat_name):
		m = ShaderMaterial.new()
		m.shader = load("res://shaders/bulb.gdshader")
		m.set_shader_parameter("color", GLOW[mat_name][0])
		m.set_shader_parameter("energy", GLOW[mat_name][1])
		m.set_shader_parameter("flicker", GLOW[mat_name][2])
	elif BAKED.has(mat_name):
		var c: Dictionary = BAKED[mat_name]
		m = ShaderMaterial.new()
		m.shader = preload("res://shaders/kirmes/park_lack.gdshader")
		var palette := {"steel": Color("6f343f"), "rail": Color("bbd0d5"), "frame": Color("184b53"), "wood": Color("73513b"), "panel_a": Color("ac2d51"), "panel_b": Color("e8d2a0"), "yellow": Color("e8a43d"), "concrete": Color("5d676c"), "haunt": Color("51445f"), "dark": Color("182837"), "white": Color("e5d6b7")}
		m.set_shader_parameter("farbe", palette.get(mat_name, c["tint"]))
		m.set_shader_parameter("rauheit", c["rough"])
		m.set_shader_parameter("metall", c.get("metal", 0.0))
		m.set_shader_parameter("verschleiss", minf(.14, c["rust"] * .30))
		m.set_shader_parameter("holz", 1.0 if c.has("detail") else 0.0)
	else:
		m = StandardMaterial3D.new()
		m.albedo_color = Color("142337") if mat_name == "tree" else Color(0.10, 0.09, 0.08)
		m.roughness = 1.0
		m.metallic_specular = 0.0
	_mats[key] = m
	return m


func dyn_mat(mat_name: String) -> Material:
	var key := "d_" + mat_name
	if not _mats.has(key):
		var c: Array = DYN.get(mat_name, [Color(0.5, 0.5, 0.5), 0.6, 0.0])
		var m := StandardMaterial3D.new()
		m.albedo_color = c[0]
		m.roughness = c[1]
		m.metallic = c[2]
		if mat_name == "car_paint":
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.roughness_texture = _tex["grunge"]
			m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
			m.roughness = 0.75
		if mat_name in ["vest", "reflex"]:
			m.emission_enabled = true
			m.emission = c[0]
			m.emission_energy_multiplier = 0.05 if mat_name == "vest" else 0.12
		if mat_name in ["panel_a", "panel_b"]:
			m.albedo_texture = null
			m.roughness_texture = _tex["grunge"]
			m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
			m.roughness = 0.9
		if mat_name in ["bulb", "neon", "eye"]:
			m.emission_enabled = true
			m.emission = c[0]
			m.emission_energy_multiplier = 2.0
		_mats[key] = m
	return _mats[key]


func load_model(model: String, dynamic: bool) -> Node3D:
	var root: Node3D = load("res://assets/models/%s.glb" % model).instantiate()
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		mi.layers = LAYER_DYNAMIC if dynamic else LAYER_STATIC
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i)
			var nm := src.resource_name if src else ""
			mi.set_surface_override_material(i, dyn_mat(nm) if dynamic else baked_mat(nm))
	return root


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
	return root


func _static_models() -> void:
	# Sämtliche statischen sichtbaren Parkteile stammen jetzt direkt aus den
	# Spielmaßen von park.json. Kein altes zusammengefasstes Parkmesh darunter.
	add_child(style_model(PARK_NEU,false))
	var r: Array = data["ground"]
	var plane := PlaneMesh.new()
	plane.size = Vector2(r[1]-r[0],r[3]-r[2])
	var floor := MeshInstance3D.new()
	floor.mesh = plane
	floor.position = Vector3((r[0]+r[1])*.5,0,(r[2]+r[3])*.5)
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
	fern.position = Vector3(-23,-.035,0)
	fern.layers = 16
	var dunkel := StandardMaterial3D.new()
	dunkel.albedo_color = Color("17282b")
	dunkel.roughness = 1.0
	fern.material_override = dunkel
	fern.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(fern)
	_build_forest(r)


func _build_forest(r: Array) -> void:
	var sample := FICHTE.instantiate()
	var src := sample.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = src.mesh
	for i in multi.mesh.get_surface_count():
		var mat := multi.mesh.surface_get_material(i) as StandardMaterial3D
		if mat: mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	multi.instance_count = 208
	sample.free()
	var rng := RandomNumberGenerator.new()
	rng.seed = 102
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
		var width := h*rng.randf_range(.27,.40)
		var b := Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(width,h,width))
		multi.set_instance_transform(i,Transform3D(b,Vector3(x,-.025,z)))
	var wald := MultiMeshInstance3D.new()
	wald.multimesh = multi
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
	o.light_cull_mask = LAYER_STATIC | LAYER_DYNAMIC | 4 | 8 | 16
	add_child(o)
	o.position = pos
	grid_lights.append([o, energy])
	return o


func _lights() -> void:
	var warm := Color("ffdaac")
	var mitte := v3(data["carousel"])
	for item in data["lamps"]:
		var p := v3(item["pos"])
		var l := SpotLight3D.new()
		l.light_color = Color("d5e7ff") if item["dead"] else warm
		l.light_energy = 5.0 if item["dead"] else 6.5
		l.spot_range = 12.0
		l.spot_angle = 52.0
		l.spot_angle_attenuation = .75
		l.light_volumetric_fog_energy = .32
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
	env.ambient_light_energy = .295 + .42 * dd
	env.ambient_light_color = Color("98a5ce").lerp(Color("bac2e0"), dd)
	env.fog_light_color = Color("323e66").lerp(Color("936e79"), dd)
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
	_shape(body, WorldBoundaryShape3D.new(), Transform3D.IDENTITY)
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
		if q.y < 2.45:
			var f := track.frame(i * track.step)
			var b := BoxShape3D.new()
			b.size = Vector3(track.step * 2.0 + 0.05, 0.55, 1.1)
			_shape(body, b, f * Transform3D(Basis.IDENTITY, Vector3(0, -0.28, 0)))


# ------------------------------------------------------------------ Schilder, Pult, Schrauben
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
		var l := label("TÜV" if s["name"] == "TÜFF" else s["name"], s.get("s", 0.56), Color("f5e1b5") if s.get("paint", false) else Color(1.42,1.15,.72))
		l.position = v3(s["pos"]) + Basis(Vector3.UP, s["yaw"]) * Vector3(0, 0, 0.06)
		if not s.get("paint", false):
			_neon_labels.append([l, l.modulate])
		l.rotation.y = s["yaw"]
	var gate_mid := (v3(data["gate"][0]) + v3(data["gate"][1])) * .5
	var entry := label("KIRMES · EINTRITT FREI", .43, Color(1.34,1.10,.65))
	entry.position = gate_mid + Vector3(0,3.78,-.22)
	entry.rotation.y = PI
	_neon_labels.append([entry,entry.modulate])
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
	return p.y < 4.6 and absf(p.x) < 8.6 and p.z > 9.0 and p.z < 16.2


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
	_reflection_elapsed += delta
	if not on:
		refl_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if on and _reflection_elapsed >= _refl_interval:
		_reflection_elapsed = 0.0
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


## Lauflicht auf alle Gluehbirnen eines Modells legen
func chase(root: Node3D, flat_ring: bool) -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/chase.gdshader")
	m.set_shader_parameter("flat_ring", 1.0 if flat_ring else 0.0)
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			if mi.mesh.surface_get_material(i).resource_name in ["bulb", "neon"]:
				mi.set_surface_override_material(i, m)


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
