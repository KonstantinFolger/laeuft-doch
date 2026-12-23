extends Node3D
## Schlenker-Koerper aus sechs Teilen. Laeuft auf jedem Rechner fuer sich;
## wer nicht zustaendig ist, zieht nur den Rumpf an die gemeldete Stelle.

# Mitte, Gelenk, Radius, Hoehe, Masse, Schwenkwinkel (Figur blickt nach -z, Ursprung an den Fuessen)
const PARTS := {
	"torso": [Vector3(0, 1.17, 0), Vector3.ZERO, 0.17, 0.60, 32.0, 0.0],
	"head": [Vector3(0, 1.63, 0), Vector3(0, 1.48, 0), 0.13, 0.30, 5.0, 0.7],
	"arm_l": [Vector3(-0.225, 1.02, 0), Vector3(-0.225, 1.35, 0), 0.055, 0.68, 4.0, 1.5],
	"arm_r": [Vector3(0.225, 1.02, 0), Vector3(0.225, 1.35, 0), 0.055, 0.68, 4.0, 1.5],
	"leg_l": [Vector3(-0.1, 0.46, 0), Vector3(-0.1, 0.88, 0), 0.08, 0.86, 9.0, 1.1],
	"leg_r": [Vector3(0.1, 0.46, 0), Vector3(0.1, 0.88, 0), 0.08, 0.86, 9.0, 1.1],
}

var bodies := {}
var torso: RigidBody3D
var head: RigidBody3D
var _fig: Node3D
var _s := 1.0
var _parts: Dictionary


func setup(fig: Node3D, xf: Transform3D, vel: Vector3, spin := 5.0) -> void:
	_fig = fig
	_s = fig.scale.x
	_parts = fig.ragdoll_profile()
	if _parts.is_empty():
		_parts = PARTS
	else:
		fig.prepare_ragdoll()
	top_level = true
	global_transform = Transform3D.IDENTITY
	var root := Transform3D(xf.basis.orthonormalized(), xf.origin)
	var pm := PhysicsMaterial.new()
	pm.bounce = 0.25
	pm.friction = 0.8
	for n in _parts:
		var d: Array = _parts[n]
		var b := RigidBody3D.new()
		b.mass = d[4]
		b.collision_layer = 8
		b.collision_mask = 1 | 8 if n == "torso" else 1
		b.angular_damp = 1.2
		b.linear_damp = 0.05
		b.physics_material_override = pm
		b.continuous_cd = n == "torso"
		var c := CollisionShape3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = d[2] * _s
		cap.height = d[3] * _s
		c.shape = cap
		b.add_child(c)
		add_child(b)
		b.global_transform = root * Transform3D(Basis.IDENTITY, d[0] * _s)
		b.linear_velocity = vel
		bodies[n] = b
	torso = bodies["torso"]
	head = bodies["head"]
	torso.angular_velocity = Vector3(randf_range(-1, 1), randf_range(-0.6, 0.6), randf_range(-1, 1)) * spin
	for n in _parts:
		for m in _parts:
			if n < m:
				bodies[n].add_collision_exception_with(bodies[m])
		if n == "torso":
			continue
		var d: Array = _parts[n]
		var j := ConeTwistJoint3D.new()
		add_child(j)
		# x-Achse des Gelenks zeigt am Glied entlang
		var down := Basis(Vector3.BACK, PI / 2 if n == "head" else -PI / 2)
		j.global_transform = root * Transform3D(down, d[1] * _s)
		j.node_a = j.get_path_to(bodies[d[6]] if d.size() > 6 else torso)
		j.node_b = j.get_path_to(bodies[n])
		j.set_param(ConeTwistJoint3D.PARAM_SWING_SPAN, d[5])
		j.set_param(ConeTwistJoint3D.PARAM_TWIST_SPAN, 0.22 if d.size() > 6 and (n.begins_with("forearm_") or n.begins_with("shin_")) else 0.5)
	fig.doll = self


func pull(target: Vector3, k := 9.0, top := 13.0) -> void:
	torso.sleeping = false
	torso.linear_velocity = ((target - torso.global_position) * k).limit_length(top)


func kick(vel: Vector3) -> void:
	for b in bodies.values():
		b.linear_velocity += vel


func struggle() -> void:
	for n in ["arm_l", "arm_r", "leg_l", "leg_r"]:
		bodies[n].apply_torque_impulse(Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 1.1)


func root_xf() -> Transform3D:
	return torso.global_transform


## Blickrichtung zum Aufstehen
func yaw() -> float:
	var f := -torso.global_basis.z
	if Vector2(f.x, f.z).length() < 0.3:
		f = torso.global_basis.y
	return atan2(-f.x, -f.z)


func end() -> void:
	if is_instance_valid(_fig):
		_fig.doll = null
		_fig.rest()
	queue_free()


func _process(_delta: float) -> void:
	if not is_instance_valid(_fig) or _fig.doll != self:
		return
	for n in _parts:
		var b: RigidBody3D = bodies[n]
		_fig.pose_part(n, b.get_global_transform_interpolated() * Transform3D(Basis.IDENTITY, -_parts[n][0] * _s) * Transform3D(Basis.from_scale(Vector3.ONE * _s), Vector3.ZERO))
