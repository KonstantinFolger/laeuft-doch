extends RigidBody3D
## Eimer, Schubkarre oder abgerissener Sitz. Physik rechnet der Server.

const HOLD := {"bucket": Vector3(0.32, 0.75, -0.55), "barrow": Vector3(0, 0.0, -1.15), "seat": Vector3(0, 0.95, -0.75)}

var game: Node
var idx := 0
var kind := ""
var active := false
var water: MeshInstance3D
var _net_pos := Vector3.ZERO
var _net_quat := Quaternion.IDENTITY


func setup(g: Node, i: int, k: String) -> void:
	game = g
	idx = i
	kind = k
	collision_layer = 8
	collision_mask = 1
	mass = 12.0
	angular_damp = 0.8
	freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	var w: Node = g.world
	var size := Vector3(0.36, 0.36, 0.36)
	match k:
		"bucket":
			w.prim(_cyl(0.17, 0.13, 0.32), "car_paint", self, Vector3.ZERO)
			w.prim(_cyl(0.18, 0.18, 0.02), "chrome", self, Vector3(0, 0.16, 0))
			water = w.prim(_cyl(0.155, 0.155, 0.01), "glass", self, Vector3(0, 0.168, 0))
		"barrow":
			size = Vector3(0.66, 0.6, 1.2)
			w.prim(_box(Vector3(0.62, 0.05, 0.95)), "panel_a", self, Vector3(0, 0.02, -0.05))
			for s in [-1.0, 1.0]:
				w.prim(_box(Vector3(0.04, 0.26, 0.95)), "panel_a", self, Vector3(s * 0.31, 0.14, -0.05)).rotation.z = -s * 0.25
				w.prim(_box(Vector3(0.045, 0.045, 1.5)), "frame", self, Vector3(s * 0.22, -0.05, 0.28))
				w.prim(_box(Vector3(0.045, 0.3, 0.045)), "frame", self, Vector3(s * 0.22, -0.17, 0.42))
			w.prim(_box(Vector3(0.62, 0.26, 0.04)), "panel_a", self, Vector3(0, 0.14, -0.54)).rotation.x = 0.3
			w.prim(_cyl(0.17, 0.17, 0.09), "dark", self, Vector3(0, -0.14, -0.62)).rotation.z = PI / 2
		"seat":
			size = Vector3(0.5, 0.5, 0.5)
			w.prim(_box(Vector3(0.46, 0.06, 0.46)), "yellow", self, Vector3(0, -0.15, 0))
			w.prim(_box(Vector3(0.06, 0.5, 0.46)), "yellow", self, Vector3(-0.22, 0.08, 0))
			for s in [-1.0, 1.0]:
				w.prim(_cyl(0.012, 0.012, 0.7), "chrome", self, Vector3(0.05, 0.1, s * 0.24)).rotation.x = s * 0.5
	var c := CollisionShape3D.new()
	c.shape = _box_shape(size)
	add_child(c)
	put_away()


static func _cyl(a: float, b: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = a
	c.bottom_radius = b
	c.height = h
	c.radial_segments = 20
	return c


static func _box(v: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = v
	return b


static func _box_shape(v: Vector3) -> BoxShape3D:
	var b := BoxShape3D.new()
	b.size = v
	return b


func code() -> int:
	return -(101 + idx)


func put_away() -> void:
	active = false
	visible = false
	freeze = true


func appear(xf: Transform3D, vel := Vector3.ZERO) -> void:
	active = true
	visible = true
	global_transform = xf
	release(vel)


func release(vel: Vector3) -> void:
	freeze = not game.is_server()
	if not freeze:
		linear_velocity = vel
		angular_velocity = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * vel.length() * 0.6


func pack(out: PackedFloat32Array) -> void:
	var q := Quaternion(global_basis.orthonormalized())
	out.append_array(PackedFloat32Array([200 + idx, 1, 0, global_position.x, global_position.y, global_position.z, q.x, q.y, q.z, q.w]))


func unpack(a: PackedFloat32Array, o: int) -> void:
	_net_pos = Vector3(a[o + 3], a[o + 4], a[o + 5])
	_net_quat = Quaternion(a[o + 6], a[o + 7], a[o + 8], a[o + 9]).normalized()
	if not active:
		active = true
		visible = true
		global_transform = Transform3D(Basis(_net_quat), _net_pos)


func _physics_process(delta: float) -> void:
	if game == null or not active:
		return
	var h: Array = game.holders(code())
	if h.size() > 0:
		freeze = true
		var p = game.players.get(h[0])
		if p:
			var b := Basis(Vector3.UP, p.facing())
			var at: Vector3 = p.global_position + b * HOLD[kind]
			if kind == "barrow":
				at.y = p.global_position.y + 0.42
			global_transform = Transform3D(b, at)
	elif game.is_server():
		if freeze:
			release(Vector3.ZERO)
		if global_position.y < -1.0 or absf(global_position.x + 23.0) > 62.0 or absf(global_position.z) > 30.0:
			global_position = Vector3(clampf(global_position.x, -80.0, 34.0), 1.0, clampf(global_position.z, -25.0, 25.5))
			linear_velocity = Vector3.ZERO
	else:
		var k := minf(1.0, delta * 12.0)
		global_transform = Transform3D(Basis(Quaternion(global_basis.orthonormalized()).slerp(_net_quat, k)), global_position.lerp(_net_pos, k))
	if water:
		water.visible = game.bucket_full
