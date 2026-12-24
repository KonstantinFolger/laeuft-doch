extends RefCounted
## Rein lokale Darstellung. Die Texturen sind eigene weiche RGBA-Formen.
const CLOUD := preload("res://assets/textures/rauch/wolke.png")
const FLAME := preload("res://assets/textures/rauch/flamme.png")
static var _smoke_materials: Dictionary = {}

static func material(fire:bool, near_fade:bool, filament:bool)->StandardMaterial3D:
	var key:="%s:%s:%s"%[fire,near_fade,filament]
	if _smoke_materials.has(key):return _smoke_materials[key]
	var m:=StandardMaterial3D.new()
	m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode=BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo=true
	m.albedo_texture=FLAME if fire else CLOUD
	m.albedo_color=Color(1.7,1.32,1.10,1.) if fire else Color.WHITE
	m.proximity_fade_enabled=true
	m.proximity_fade_distance=.035 if filament else (.19 if fire else .27)
	if near_fade:
		m.distance_fade_mode=BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
		m.distance_fade_min_distance=.17
		m.distance_fade_max_distance=.48
	m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_smoke_materials[key]=m
	return m

# Fire is vertical rather than a round ball. Smoke and fire share soft depth fading.
static func particles(fire:bool, near_fade:=false, filament:=false)->CPUParticles3D:
	var p:=CPUParticles3D.new()
	p.amount=28 if fire else (12 if filament else 20)
	p.lifetime=.83 if fire else (.95 if filament else 2.15)
	p.emission_shape=CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius=.15 if fire else (.008 if filament else .16)
	p.direction=Vector3.UP
	# Particles remain in world space when a hand or the camera moves.
	p.local_coords=false
	p.draw_order=CPUParticles3D.DRAW_ORDER_VIEW_DEPTH
	p.spread=14. if fire else (10. if filament else 24.)
	p.initial_velocity_min=.50 if fire else (.10 if filament else .35)
	p.initial_velocity_max=1.30 if fire else (.23 if filament else .75)
	p.gravity=Vector3(.025,.20 if fire else .095,0)
	p.scale_amount_min=.65 if fire else (.55 if filament else .75)
	p.scale_amount_max=1.28 if fire else (1.1 if filament else 1.6)
	p.angle_min=-12. if fire else -180.
	p.angle_max=12. if fire else 180.
	p.angular_velocity_min=-15. if fire else -22.
	p.angular_velocity_max=15. if fire else 22.
	var mesh:=QuadMesh.new()
	mesh.size=Vector2(.58,.98) if fire else (Vector2(.050,.084) if filament else Vector2(.48,.48))
	mesh.material=material(fire,near_fade,filament)
	p.mesh=mesh
	p.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ramp:=Gradient.new()
	ramp.offsets=PackedFloat32Array([0.,.11,.48,1.])
	if fire:
		ramp.colors=PackedColorArray([Color(1.,.98,.88,0.),Color(1.,1.,.88,.94),Color(1.,.74,.49,.73),Color(.65,.23,.09,0.)])
	elif filament:
		ramp.colors=PackedColorArray([Color(.70,.71,.72,0.),Color(.70,.71,.72,.43),Color(.66,.68,.69,.22),Color(.60,.62,.65,0.)])
	else:
		ramp.colors=PackedColorArray([Color(.33,.32,.30,0.),Color(.39,.38,.35,.47),Color(.46,.45,.43,.28),Color(.54,.54,.52,0.)])
	p.color_ramp=ramp
	var growth:=Curve.new()
	growth.max_value=2.2
	growth.add_point(Vector2(0.,.66 if fire else .34))
	growth.add_point(Vector2(.35,1.0))
	growth.add_point(Vector2(1.,.54 if fire else (1.8 if filament else 2.15)))
	p.scale_amount_curve=growth
	p.emitting=false
	return p
