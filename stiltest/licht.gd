extends Node3D
## Licht und Reflexionen nur für das Fotomotiv. Die Hauptszene bleibt auf Mobile.
const BODEN := 1 << 15

var sparsam := false
var umwelt := Environment.new()
var boden := ShaderMaterial.new()
var portraet: CameraAttributesPractical
var spiegel: SubViewport
var spiegelkamera: Camera3D


func aufbauen(mitte: Vector3) -> void:
	sparsam = OS.get_cmdline_user_args().has("sparsam") or RenderingServer.get_current_rendering_method() != "forward_plus"
	print("Stiltest · ", RenderingServer.get_current_rendering_method(), " · ", "sparsam" if sparsam else "voll")
	_himmel()
	_grund(mitte)
	_wald()
	_licht(mitte)


func _himmel() -> void:
	var himmel := Sky.new()
	var farbe := ShaderMaterial.new()
	farbe.shader = preload("res://shaders/kirmes/himmel.gdshader")
	himmel.sky_material = farbe
	himmel.radiance_size = Sky.RADIANCE_SIZE_64
	himmel.process_mode = Sky.PROCESS_MODE_QUALITY
	umwelt.background_mode = Environment.BG_SKY
	umwelt.sky = himmel
	umwelt.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	umwelt.ambient_light_color = Color("98a5ce")
	umwelt.ambient_light_energy = .295
	umwelt.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	umwelt.tonemap_mode = Environment.TONE_MAPPER_ACES
	umwelt.tonemap_exposure = .91
	umwelt.fog_enabled = true
	umwelt.fog_light_color = Color("323e66")
	umwelt.fog_light_energy = .45
	umwelt.fog_density = .018
	umwelt.fog_sky_affect = .18
	umwelt.glow_enabled = true
	umwelt.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	umwelt.glow_intensity = .38
	umwelt.glow_hdr_threshold = 1.4
	umwelt.glow_bloom = .014
	if not sparsam:
		portraet = CameraAttributesPractical.new()
		portraet.dof_blur_far_enabled = true
		portraet.dof_blur_far_distance = 4.5
		portraet.dof_blur_far_transition = 6.
		portraet.dof_blur_amount = .083
		umwelt.volumetric_fog_enabled = true
		umwelt.volumetric_fog_density = .017
		umwelt.volumetric_fog_length = 36.
		umwelt.volumetric_fog_albedo = Color("a3b6d6")
		umwelt.volumetric_fog_anisotropy = .36
		umwelt.volumetric_fog_ambient_inject = .10
		umwelt.volumetric_fog_temporal_reprojection_enabled = false
		umwelt.volumetric_fog_sky_affect = .27
		umwelt.ssao_enabled = true
		umwelt.ssao_radius = .38
		umwelt.ssao_intensity = 2.45
		umwelt.ssao_power = 1.42
		umwelt.ssao_detail = .7
		umwelt.ssao_light_affect = .38
		umwelt.ssil_enabled = true
		umwelt.ssil_radius = 1.65
		umwelt.ssil_intensity = 1.25
		get_viewport().positional_shadow_atlas_size = 4096
		get_viewport().msaa_3d = Viewport.MSAA_4X
		get_viewport().use_debanding = true
		RenderingServer.positional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM)
	var welt := WorldEnvironment.new()
	welt.environment = umwelt
	add_child(welt)


func _grund(mitte: Vector3) -> void:
	var flaeche := MeshInstance3D.new()
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(150,150)
	flaeche.mesh = mesh
	flaeche.layers = BODEN
	flaeche.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	boden.shader = preload("res://shaders/kirmes/asphalt.gdshader")
	boden.set_shader_parameter("mitte", Vector2(mitte.x, mitte.z))
	flaeche.material_override = boden
	add_child(flaeche)
	if sparsam:
		return
	# Nur bei Kameraschnitt oder Fensteränderung eine weitere Ansicht rendern.
	spiegel = SubViewport.new()
	spiegel.positional_shadow_atlas_size = 0
	spiegel.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(spiegel)
	spiegelkamera = Camera3D.new()
	spiegelkamera.cull_mask &= ~BODEN
	var licht: Environment = umwelt.duplicate()
	licht.ssil_enabled = false
	licht.ssao_enabled = false
	licht.volumetric_fog_enabled = false
	licht.glow_enabled = false
	spiegelkamera.environment = licht
	spiegel.add_child(spiegelkamera)
	spiegelkamera.current = true
	boden.set_shader_parameter("spiegelbild", spiegel.get_texture())
	boden.set_shader_parameter("spiegeln", true)


func spiegeln(kamera: Camera3D) -> void:
	if not spiegel:
		return
	var groesse := get_viewport().get_visible_rect().size
	spiegel.size = Vector2i((groesse * .58).round()).max(Vector2i(2, 2))
	var b := kamera.global_basis
	var v := Vector3(1,-1,1)
	var achsen := Basis(b.x*v, -b.y*v, b.z*v)
	spiegelkamera.global_transform = Transform3D(achsen, kamera.global_position*v)
	spiegelkamera.fov = kamera.fov
	spiegelkamera.far = kamera.far
	spiegel.render_target_update_mode = SubViewport.UPDATE_ONCE


func _wald() -> void:
	# Ein gezackter Umriss in drei Tiefen, immer dieselbe Geometrie instanziert.
	var zufall := RandomNumberGenerator.new()
	zufall.seed = 102
	var form := SurfaceTool.new()
	form.begin(Mesh.PRIMITIVE_TRIANGLES)
	for stock in 7:
		var y := stock*.126
		var kranz := PackedVector3Array()
		for j in 18:
			var r := (1.-.127*stock) * zufall.randf_range(.68,1.09)
			if j % 2:
				r *= .67
			var a := j*TAU/18. + stock*.55
			var zweig := .062 if j % 2 else -.034
			kranz.append(Vector3(r*sin(a), y+zweig+zufall.randf_range(-.04,.04), r*cos(a)))
		for j in 18:
			form.add_vertex(kranz[j])
			form.add_vertex(Vector3(.08,y+.27,0))
			form.add_vertex(kranz[(j+1)%18])
	form.generate_normals()
	var mesh := form.commit()
	var farbe := StandardMaterial3D.new()
	farbe.albedo_color = Color("142337")
	farbe.cull_mode = BaseMaterial3D.CULL_DISABLED
	farbe.roughness = 1.
	mesh.surface_set_material(0, farbe)
	var baum := MultiMesh.new()
	baum.transform_format = MultiMesh.TRANSFORM_3D
	baum.mesh = mesh
	baum.instance_count = 228
	for i in baum.instance_count:
		var winkel := i * TAU / 76. + zufall.randf_range(-.04, .04)
		var ursprung := Vector3(sin(winkel), 0, cos(winkel)) * zufall.randf_range(22,28)
		var h := zufall.randf_range(3.1, 8.1)
		var tiefe := floorf(i / 76.)
		ursprung *= 1. + tiefe*.52
		h *= 1. + tiefe*.71
		var r := h * zufall.randf_range(.18,.32)
		var b := Basis(Vector3.UP, zufall.randf()*TAU).scaled(Vector3(r,h,r))
		baum.set_instance_transform(i, Transform3D(b, ursprung))
	var instanz := MultiMeshInstance3D.new()
	instanz.multimesh = baum
	instanz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instanz)


func spot(von: Vector3, nach: Vector3, farbe: Color, energie: float, winkel: float,
		reichweite: float, schatten := false, nebel := .45) -> SpotLight3D:
	var l := SpotLight3D.new()
	l.light_color = farbe
	l.light_energy = energie
	l.light_specular = .56
	l.spot_range = reichweite
	l.spot_angle = winkel
	l.spot_angle_attenuation = .85
	l.shadow_enabled = schatten and not sparsam
	l.light_size = .22 if l.shadow_enabled else .04
	l.light_volumetric_fog_energy = nebel
	l.shadow_bias = .049
	l.shadow_normal_bias = .36
	l.shadow_blur = 1.65
	add_child(l)
	l.position = von
	l.look_at(nach, Vector3.RIGHT if is_equal_approx(von.x,nach.x) and is_equal_approx(von.z,nach.z) else Vector3.UP)
	return l


func lampe(ort: Vector3, farbe: Color, energie: float, radius: float, nebel := .34) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = farbe
	l.light_energy = energie
	l.light_specular = .56
	l.omni_range = radius
	l.light_volumetric_fog_energy = nebel
	l.light_size = .14
	l.position = ort
	add_child(l)
	return l


func _licht(rad: Vector3) -> void:
	# Mondkante, warmes Licht von der Platzlampe und kühle Gegenlichter.
	var mond := DirectionalLight3D.new()
	mond.light_color = Color("9bb9ff")
	mond.light_energy = .28
	mond.light_volumetric_fog_energy = .15
	mond.rotation_degrees = Vector3(-42, 153, 0)
	add_child(mond)
	spot(Vector3(-3.2,4.7,3.8), Vector3(-.25,1.1,0), Color("ffdaac"), 7.1, 39, 10, true).light_specular = .40
	spot(Vector3(2.6,3.8,-1.7), Vector3(-.15,1.3,0), Color("5bfff4"), 7.3, 53, 7, false, .18)
	spot(Vector3(-3.3,2.7,-2.5), Vector3(-.9,1.3,.3), Color("ff3861"), 5.6, 50, 7)
	# Die Lichtfarbe des Kranzes fällt tatsächlich auf Sitz, Kette und Boden.
	for i in 6:
		var a := i*TAU/6.
		var v := Vector3(sin(a),0,cos(a))
		var farbe := Color("ffad47") if i%2 == 0 else Color("35ece7")
		spot(rad + v*3.6 + Vector3.UP*5.57, rad + v*4.76, farbe, 8.5, 35, 9.5, i==0, 1.4)
	lampe(rad + Vector3(.35,4.,2.15), Color("ff9f3f"), 2.6, 6.)
	lampe(rad + Vector3(-2.2,2.1,-.8), Color("2ed8ff"), 5., 5.)
	spot(rad + Vector3(2.2,5.0,8.5), rad + Vector3(0,7.2,0), Color("ffe0ba"), 3.8, 53, 16., false, .1).light_specular = .08
	lampe(rad + Vector3(0,3,-5), Color("ff2158"), 8., 7., 2.0)
	# Die zwei Enden der Absperrung erhalten nur einen schmalen Lichtsaum.
	lampe(rad + Vector3(-6.8,1.65,-1.7), Color("ee2a62"), 2.9, 6.8, 1.5)
	lampe(rad + Vector3(5.5,2.4,-3.6), Color("39dbc8"), 3.2, 7.9, 1.0)
