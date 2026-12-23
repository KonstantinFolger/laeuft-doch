extends Node3D
## Bewegliche Figur (Pruefer, Betreiber, Besucher, Testpuppe). Blickt nach -z, Ursprung an den Fuessen.

enum Pose { WALK, SIT, FLY, WORK, STIFF, LIMP, CHEER, HANDS_UP, SLUMP, CARRY }

var pose := Pose.WALK
var speed := 0.0
var pitch := 0.0
var scream := false
var doll: Node3D
var _parts := {}
var _rest := {}
var _model: Node3D
var _phase := randf() * TAU


func setup(world: Node, tint: Dictionary = {}) -> void:
	_model = world.load_model("inspector", true)
	add_child(_model)
	_model.rotation.y = PI / 2
	for n in ["torso", "head", "arm_l", "arm_r", "leg_l", "leg_r"]:
		_parts[n] = _model.find_child(n, true, false)
		_rest[n] = _parts[n].transform
	if tint.is_empty():
		return
	for mi: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i)
			if src and tint.has(src.resource_name):
				var m := StandardMaterial3D.new()
				m.albedo_color = tint[src.resource_name]
				m.roughness = 0.8
				mi.set_surface_override_material(i, m)


func set_layers(mask: int, shadow := true) -> void:
	for mi: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		mi.layers = mask
		if not shadow:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Ragdoll vorbei: Teile zurueck an ihre Gelenke
func rest() -> void:
	for n in _parts:
		_parts[n].transform = _rest[n]


## Lage eines Teils vom Ragdoll; xf ist die Figur, als stuende sie mit diesem Teil richtig
func pose_part(n: String, xf: Transform3D) -> void:
	_parts[n].global_transform = xf * Transform3D(Basis(Vector3.UP, PI / 2), Vector3.ZERO) * _rel(n)


func _rel(n: String) -> Transform3D:
	var x: Transform3D = _rest[n]
	var q: Node = _parts[n].get_parent()
	while q != _model:
		x = q.transform * x
		q = q.get_parent()
	return x


func _process(delta: float) -> void:
	if doll or not is_visible_in_tree():
		return
	var tm := Time.get_ticks_msec() * 0.001 + _phase * 0.01
	if speed > 0.3:
		_phase += delta * (3.6 + speed * 1.35)
	var sw := sin(_phase * 0.5) * clampf(speed / 4.0, 0.0, 1.0) * 0.8
	# Gelenke drehen um z, weil das Modell nach +x schaut
	var ll := sw
	var lr := -sw
	var al := -sw * 0.8
	var ar := sw * 0.8
	var hd := clampf(pitch, -0.7, 0.7)
	match pose:
		Pose.SIT:
			ll = 1.45
			lr = 1.45
			al = (2.7 if scream else 0.9) + sin(tm * 9.0) * 0.12
			ar = (2.7 if scream else 0.9) - sin(tm * 8.0) * 0.12
		Pose.FLY:
			var f := sin(tm * 17.0) * 1.3
			ll = f
			lr = -f
			al = 2.0 - f * 1.5
			ar = 2.0 + f * 1.5
		Pose.WORK:
			ar = 1.2 + sin(tm * 13.0) * 0.3
			al = 1.0 - sin(tm * 13.0) * 0.2
			ll = 0.9
			lr = -0.5
			hd = -0.4
		Pose.STIFF:
			ll = 0.0
			lr = 0.0
			al = 0.12
			ar = 0.12
			hd = 0.0
		Pose.LIMP:
			ll = 0.5
			lr = 0.35
			al = 1.5 + sin(tm * 2.0) * 0.1
			ar = 1.3 - sin(tm * 2.3) * 0.1
			hd = -0.6
		Pose.CHEER:
			al = 2.6 + sin(tm * 8.0 + _phase) * 0.35
			ar = 2.6 - sin(tm * 7.0 + _phase) * 0.35
		Pose.SLUMP:
			ll = 1.4
			lr = 1.5
			al = 0.15 + sin(tm * 1.7) * 0.08
			ar = 0.2 - sin(tm * 1.9) * 0.08
			hd = -0.75
		Pose.CARRY:
			al = 1.35
			ar = 1.35
		Pose.HANDS_UP:
			al = 2.9
			ar = 2.9
	_model.position.y = -0.28 if pose == Pose.WORK else 0.0
	var k := minf(1.0, delta * 18.0)
	_turn("leg_l", ll, k)
	_turn("leg_r", lr, k)
	_turn("arm_l", al, k)
	_turn("arm_r", ar, k)
	_turn("head", hd, k)


func _turn(n: String, a: float, k: float) -> void:
	_parts[n].rotation.z = lerp_angle(_parts[n].rotation.z, a, k)
