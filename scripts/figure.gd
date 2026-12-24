extends Node3D
## Bewegliche Figur (Pruefer, Betreiber, Besucher, Testpuppe). Blickt nach -z, Ursprung an den Fuessen.

enum Pose { WALK, SIT, FLY, WORK, STIFF, LIMP, CHEER, HANDS_UP, SLUMP, CARRY }

enum Face { NORMAL, FEAR, SICK, ANGRY, KO }
const GUEST_TYPES := ["oma", "kraft", "tourist", "anzug", "metaller", "junggeselle", "riesin", "maskottchen"]
const MODELS := {
	"oma": preload("res://assets/models/figuren/oma_rig.glb"),
	"kraft": preload("res://assets/models/figuren/kraft_rig.glb"),
	"tourist": preload("res://assets/models/figuren/tourist_rig.glb"),
	"anzug": preload("res://assets/models/figuren/anzug_rig.glb"),
	"metaller": preload("res://assets/models/figuren/metaller_rig.glb"),
	"junggeselle": preload("res://assets/models/figuren/junggeselle_rig.glb"),
	"riesin": preload("res://assets/models/figuren/riesin_rig.glb"),
	"maskottchen": preload("res://assets/models/figuren/maskottchen_rig.glb"),
	"aushilfe": preload("res://assets/models/figuren/aushilfe_rig.glb"),
}
static var _profiles: Dictionary = {}
var face := Face.NORMAL
var _worker_slot := -1
var _hip := .74
var _physical: Dictionary = {}
var figure_height := 1.7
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
var voice_amount:=0.
var smoke_holding:=false
var smoke_draw:=0.
var doll: Node3D
var _parts := {}
var _rest := {}
var _model: Node3D
var _phase := randf() * TAU


func setup(_world: Node, _tint: Dictionary = {}, art := "aushilfe") -> void:
	kind = art if MODELS.has(art) else "aushilfe"
	if _profiles.is_empty():
		_profiles = JSON.parse_string(FileAccess.get_file_as_string("res://assets/models/figuren/rig_profile.json"))
	var profile: Dictionary = _profiles[kind]
	_hip = float(profile["hip"])
	figure_height = float(profile["height"])
	for n in profile["parts"]:
		var d: Array = profile["parts"][n].duplicate()
		d[0] = Vector3(d[0][0],d[0][1],d[0][2])
		d[1] = Vector3(d[1][0],d[1][1],d[1][2])
		_physical[n] = d
	_model = MODELS[kind].instantiate()
	add_child(_model)
	_model.rotation.y = PI
	_rig = _model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	for mi: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		mi.layers = 2
		mi.custom_aabb = AABB(Vector3(-1.6,-.6,-1.5),Vector3(3.2,3.8,3.0))
	for i in _rig.get_bone_count():
		var n := _rig.get_bone_name(i)
		var local_rest := global_transform.affine_inverse() * _rig.global_transform * _rig.get_bone_global_rest(i)
		_rig_parts[n] = i
		_rig_rest[n] = local_rest
		_rig_rest_rot[n] = _rig.get_bone_rest(i).basis.get_rotation_quaternion()
		_rig_axis[n] = local_rest.basis.inverse() * Vector3.RIGHT


func ragdoll_profile() -> Dictionary:
	return _physical


func guest_variant(index: int) -> void:
	# Je Typ bleiben Körper und Accessoire klar erkennbar, kleine Farbakzente
	# werden auf jedem PC identisch aus dem Index gewählt.
	var palette := [Color.WHITE, Color(1.0,.83,.88), Color(.82,1.,1.), Color(1.,.92,.76)]
	var tint: Color = palette[int(index / GUEST_TYPES.size()) % palette.size()]
	for mi: MeshInstance3D in _model.find_children("*","MeshInstance3D",true,false):
		for i in mi.mesh.get_surface_count():
			var base := mi.mesh.surface_get_material(i) as StandardMaterial3D
			if base and (base.resource_name.ends_with("_Textil") or base.resource_name.ends_with("_Satin")):
				var mat := base.duplicate() as StandardMaterial3D
				mat.albedo_color = tint
				mi.set_surface_override_material(i,mat)


func set_worker_slot(slot: int) -> void:
	if kind != "aushilfe" or slot == _worker_slot:
		return
	_worker_slot = slot
	var palette := [Color("e3ee31"),Color("ff7b32"),Color("40d4ef"),Color("ff679d")]
	for mi: MeshInstance3D in _model.find_children("*","MeshInstance3D",true,false):
		for i in mi.mesh.get_surface_count():
			var base := mi.mesh.surface_get_material(i) as StandardMaterial3D
			if base and (base.resource_name.ends_with("_Weste") or base.resource_name.ends_with("_Helm")):
				var mat := base.duplicate() as StandardMaterial3D
				mat.albedo_color = palette[posmod(slot,4)]
				mi.set_surface_override_material(i,mat)


func _animate_face(delta: float) -> void:
	var t := Time.get_ticks_msec()*.001 + _phase
	var blink := fposmod(t,4.7) > 4.55
	var eyes := 1.0
	var mouth := .43
	var tilt := 0.0
	match face:
		Face.FEAR:
			eyes = 1.20
			mouth = 1.65
		Face.SICK:
			eyes = .42
			mouth = 1.10
			tilt = .13
		Face.ANGRY:
			eyes = .56
			mouth = .62
			tilt = .22
		Face.KO:
			eyes = .055
			mouth = .31
	if face!=Face.KO:
		if scream:mouth=maxf(mouth,1.58)
		if voice_amount>.01:
			mouth=maxf(mouth,.43+clampf(voice_amount,0.,1.)*(.92+.19*sin(t*23.)))
			eyes=lerpf(eyes,.82,clampf(voice_amount,0.,1.)*.18)
	var k := minf(1.,delta*15.)
	for n in ["eye_l","eye_r","mouth"]:
		if not _rig_parts.has(n): continue
		var i: int = _rig_parts[n]
		var sy: float = mouth if n == "mouth" else (.06 if blink and face == Face.NORMAL else eyes)
		var target := Vector3(1.,sy,1.)
		_rig.set_bone_pose_scale(i, _rig.get_bone_pose_scale(i).lerp(target,k))
		var base: Quaternion = _rig_rest_rot[n]
		var rest_xf: Transform3D = _rig_rest[n]
		var axis := rest_xf.basis.inverse()*Vector3.FORWARD
		var a := tilt if n == "eye_l" else -tilt if n == "eye_r" else 0.
		_rig.set_bone_pose_rotation(i,_rig.get_bone_pose_rotation(i).slerp(base*Quaternion(axis.normalized(),a),k))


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
			seat_offset = 1.0 / maxf(scale.y, .01) - _hip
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
	# Die beiden Fotomodelle bringen ihre ursprüngliche Handhaltung mit.
	# Beim Laufen werden die vorgebeugten Unterarme zurückgenommen.
	if kind == "kraft":
		el -= 1.15
	elif kind == "tourist":
		el -= .65
		er -= .65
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
	prepare_ragdoll()


func pose_part(n: String, xf: Transform3D) -> void:
	var i: int = _rig_parts[n]
	var rest_xf: Transform3D = _rig_rest[n]
	_rig.set_bone_global_pose(i, _rig.global_transform.affine_inverse() * xf * rest_xf)
	_rig.force_update_all_bone_transforms()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	if _rig:
		_animate_face(delta)
	if doll:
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
	if smoke_holding:
		al=-sw*.6
		ar=.5
	_animate_rig(ll, lr, al, ar, hd, tm, k)
	if smoke_holding and kind=="aushilfe":_pose_smoking_arm()


# Cosmetic two-bone IK for workers only. Both arm lengths come from the
# same rest profile as the rig; no hand position or pose is sent over LAN.
func smoke_mouth()->Vector3:
	return _rig.global_transform * _rig.get_bone_global_pose(_rig_parts["mouth"]).origin

func _pose_smoking_arm()->void:
	var upper:int=_rig_parts["arm_r"]
	var lower:int=_rig_parts["forearm_r"]
	var arm:=_rig.get_bone_global_pose(upper)
	var fore:=_rig.get_bone_global_pose(lower)
	var shoulder:=arm.origin
	var rest_upper:Transform3D=_rig_rest["arm_r"]
	var rest_lower:Transform3D=_rig_rest["forearm_r"]
	var wrist_rest:Vector3=2.*_physical["forearm_r"][0]-_physical["forearm_r"][1]
	var wrist_offset:=rest_lower.affine_inverse()*wrist_rest
	var l1:=rest_upper.origin.distance_to(rest_lower.origin)
	var l2:=rest_lower.origin.distance_to(wrist_rest)
	var target_world:=to_global(Vector3(.29,1.12,-.22)).lerp(smoke_mouth()+global_basis*Vector3(.075,-.028,-.043),smoke_draw)
	var target:=_rig.global_transform.affine_inverse()*target_world
	var to:=target-shoulder
	var d:=clampf(to.length(),absf(l1-l2)+.005,l1+l2-.004)
	var axis:=to.normalized()
	var pole:=_rig.global_basis.inverse()*global_basis*Vector3(.8,-.9,.15)
	var bend:Vector3=(pole-axis*axis.dot(pole)).normalized()
	var along:float=(l1*l1-l2*l2+d*d)/(2.*d)
	var elbow:Vector3=shoulder+axis*along+bend*sqrt(maxf(0.,l1*l1-along*along))
	var wrist:=shoulder+axis*d
	arm.basis=Basis(Quaternion((fore.origin-shoulder).normalized(),(elbow-shoulder).normalized()))*arm.basis
	_rig.set_bone_global_pose(upper,arm)
	_rig.force_update_all_bone_transforms()
	fore=_rig.get_bone_global_pose(lower)
	var old_dir:Vector3=fore.basis*wrist_offset
	fore.basis=Basis(Quaternion(old_dir.normalized(),(wrist-elbow).normalized()))*fore.basis
	fore.origin=elbow
	_rig.set_bone_global_pose(lower,fore)
	_rig.force_update_all_bone_transforms()

func smoke_palm()->Vector3:
	var rest_lower:Transform3D=_rig_rest["forearm_r"]
	var wrist_rest:Vector3=2.*_physical["forearm_r"][0]-_physical["forearm_r"][1]
	var palm_offset:=rest_lower.affine_inverse()*(wrist_rest+Vector3(0,-.05,-.02))
	return _rig.global_transform * (_rig.get_bone_global_pose(_rig_parts["forearm_r"])*palm_offset)

func smoke_grip_transform(item:String)->Transform3D:
	var palm:=smoke_palm()
	var forward:Vector3=-global_basis.z.normalized()
	if item=="cigpack":
		return Transform3D(global_basis.orthonormalized()*Basis(Vector3.UP,PI),palm+forward*.064)
	# Filter stays next to the fingers; as the hand rises the cigarette points
	# away from the mouth, not through the face or through the belly.
	var away:=palm-smoke_mouth()
	var direction:Vector3=forward.lerp(away.normalized() if away.length()>.02 else forward,smoke_draw).normalized()
	if absf(direction.dot(Vector3.UP))>.96:direction=forward
	return Transform3D(Basis.looking_at(direction,Vector3.UP),palm+direction*.070)
