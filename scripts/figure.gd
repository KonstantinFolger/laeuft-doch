extends Node3D
## Bewegliche Figur (Pruefer, Betreiber, Besucher, Testpuppe). Blickt nach -z, Ursprung an den Fuessen.

enum Pose { WALK, SIT, FLY, WORK, STIFF, LIMP, CHEER, HANDS_UP, SLUMP, CARRY }

const OMA_RIG := preload("res://assets/models/figuren/oma_rig.glb")
# Pro Figurtyp: Körpermitte, Gelenk, Kapselradius/-höhe, Masse, Schwenkbereich, Elternkörper.
# Werte im Figurenraum (-Z nach vorne). Die Gesamtmasse bleibt wie beim bisherigen Gast.
const OMA_BODY := {
	"torso": [Vector3(0, .93, -.025), Vector3.ZERO, .215, .53, 32.0, 0.0, ""],
	"head": [Vector3(0, 1.37, -.08), Vector3(0, 1.106, -.061), .19, .45, 5.0, .65, "torso"],
	"arm_l": [Vector3(-.267, .883, -.012), Vector3(-.198, .98, -.012), .087, .29, 2.4, 1.35, "torso"],
	"forearm_l": [Vector3(-.35, .675, -.025), Vector3(-.337, .786, -.012), .076, .29, 1.6, .95, "arm_l"],
	"leg_l": [Vector3(-.115, .585, .007), Vector3(-.115, .74, 0), .079, .35, 5.0, 1.0, "torso"],
	"shin_l": [Vector3(-.115, .28, .008), Vector3(-.115, .43, .015), .076, .37, 4.0, .85, "leg_l"],
	"arm_r": [Vector3(.267, .883, -.012), Vector3(.198, .98, -.012), .087, .29, 2.4, 1.35, "torso"],
	"forearm_r": [Vector3(.35, .675, -.025), Vector3(.337, .786, -.012), .076, .29, 1.6, .95, "arm_r"],
	"leg_r": [Vector3(.115, .585, .007), Vector3(.115, .74, 0), .079, .35, 5.0, 1.0, "torso"],
	"shin_r": [Vector3(.115, .28, .008), Vector3(.115, .43, .015), .076, .37, 4.0, .85, "leg_r"],
}

var kind := "aushilfe"
var _rig: Skeleton3D
var _rig_parts := {}
var _rig_rest := {}
var _rig_rest_rot := {}
var _rig_axis := {}

var pose := Pose.WALK
var speed := 0.0
var pitch := 0.0
var scream := false
var doll: Node3D
var _parts := {}
var _rest := {}
var _model: Node3D
var _phase := randf() * TAU


func setup(world: Node, tint: Dictionary = {}, art := "aushilfe") -> void:
	kind = art
	if kind == "oma":
		_setup_oma()
		return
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


func _setup_oma() -> void:
	_model = OMA_RIG.instantiate()
	add_child(_model)
	_model.rotation.y = PI
	_rig = _model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	# Bis Etappe 2 weiterhin die vorhandenen dynamischen Lichtquellen benutzen.
	# Großzügige Bounds für erhobene Arme und die Fallpose verhindern falsches Culling.
	for mi: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		mi.layers = 2
		mi.custom_aabb = AABB(Vector3(-1.3, -.4, -1.2), Vector3(2.6, 2.9, 2.4))
	for i in _rig.get_bone_count():
		var n := _rig.get_bone_name(i)
		var world_rest: Transform3D = _rig.global_transform * _rig.get_bone_global_rest(i)
		var local_rest := global_transform.affine_inverse() * world_rest
		_rig_parts[n] = i
		_rig_rest[n] = local_rest
		_rig_rest_rot[n] = _rig.get_bone_rest(i).basis.get_rotation_quaternion()
		_rig_axis[n] = local_rest.basis.inverse() * Vector3.RIGHT
	# Die Abmessungen sind für jede Instanz gleich, Farben stecken in den Vertexfarben.
	# Keine zusätzlichen Daten über das Netz.


func ragdoll_profile() -> Dictionary:
	return OMA_BODY if kind == "oma" else {}


func prepare_ragdoll() -> void:
	_model.position.y = 0.0
	if _rig:
		_rig.reset_bone_poses()
		_rig.force_update_all_bone_transforms()


func _bone_turn(n: String, angle: float, k: float) -> void:
	var i: int = _rig_parts[n]
	var base: Quaternion = _rig_rest_rot[n]
	var axis: Vector3 = _rig_axis[n]
	var goal := base * Quaternion(axis.normalized(), angle)
	_rig.set_bone_pose_rotation(i, _rig.get_bone_pose_rotation(i).slerp(goal, k))


func _animate_rig(ll: float, lr: float, al: float, ar: float, hd: float, tm: float, k: float) -> void:
	# Oberschenkel und Knie sowie Ober-/Unterarm weich und getrennt bewegen.
	var kl := -.16 - maxf(0.0, -ll) * .55
	var kr := -.16 - maxf(0.0, -lr) * .55
	var el := .18 + maxf(0.0, al) * .22
	var er := .18 + maxf(0.0, ar) * .22
	var lean := .03 * sin(tm * 2.6)
	var seat_offset := 0.0
	match pose:
		Pose.SIT, Pose.SLUMP:
			kl = -1.42
			kr = -1.42
			el = .55 if scream else .24
			er = .55 if scream else .22
			lean = -.03 if pose == Pose.SIT else .23
			seat_offset = 1.0 / maxf(scale.y, .01) - .74
		Pose.FLY:
			kl = -.55
			kr = -.28
			el = .6
			er = .75
		Pose.WORK:
			kl = -.7
			kr = -.35
			el = .7
			er = .85
			lean = .2
			seat_offset = -.18
		Pose.LIMP:
			kl = -.38
			kr = -.48
			el = .28
			er = .35
			lean = .18
		Pose.CHEER:
			el = .6
			er = .55
		Pose.CARRY:
			el = .56
			er = .56
		Pose.HANDS_UP:
			el = .18
			er = .18
		Pose.STIFF:
			kl = 0.0
			kr = 0.0
			el = 0.0
			er = 0.0
	_model.position.y = lerpf(_model.position.y, seat_offset, k)
	_bone_turn("torso", lean, k)
	_bone_turn("leg_l", ll, k)
	_bone_turn("leg_r", lr, k)
	_bone_turn("shin_l", kl, k)
	_bone_turn("shin_r", kr, k)
	_bone_turn("arm_l", al, k)
	_bone_turn("arm_r", ar, k)
	_bone_turn("forearm_l", el, k)
	_bone_turn("forearm_r", er, k)
	_bone_turn("head", hd, k)


func set_layers(mask: int, shadow := true) -> void:
	for mi: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		mi.layers = mask
		if not shadow:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Ragdoll vorbei: Teile zurueck an ihre Gelenke
func rest() -> void:
	if _rig:
		prepare_ragdoll()
		return
	for n in _parts:
		_parts[n].transform = _rest[n]


## Lage eines Teils vom Ragdoll; xf ist die Figur, als stuende sie mit diesem Teil richtig
func pose_part(n: String, xf: Transform3D) -> void:
	if _rig:
		var i: int = _rig_parts[n]
		var rest_xf: Transform3D = _rig_rest[n]
		_rig.set_bone_global_pose(i, _rig.global_transform.affine_inverse() * xf * rest_xf)
		_rig.force_update_all_bone_transforms()
		return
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
	var k := minf(1.0, delta * 18.0)
	if _rig:
		_animate_rig(ll, lr, al, ar, hd, tm, k)
		return
	_model.position.y = -0.28 if pose == Pose.WORK else 0.0
	_turn("leg_l", ll, k)
	_turn("leg_r", lr, k)
	_turn("arm_l", al, k)
	_turn("arm_r", ar, k)
	_turn("head", hd, k)


func _turn(n: String, a: float, k: float) -> void:
	_parts[n].rotation.z = lerp_angle(_parts[n].rotation.z, a, k)
