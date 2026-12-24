extends Node3D
## Das Kettenkarussell mit Pult, Motor, Wasserfass, Dixis und Werkzeugbude.
## Drehung laeuft ueberall mit, entscheiden darf nur der Server.

enum { OK, LOOSE, TORN, TAPED }

const SEATS := 12
const HANG_R := 4.2
const SPEEDS: Array[float] = [0.0, 0.45, 0.75, 1.05, 1.35, 1.7, 2.1, 2.5]
const PANEL := Vector3(-52.0, 0.0, -0.9)
const MOTOR := Vector3(-58.6, 0.0, -2.2)
const BARREL := Vector3(-42.4, 0.0, -4.2)
const DIXI: Array[Vector3] = [Vector3(-63.0, 0, -7.6), Vector3(-63.0, 0, -6.0), Vector3(-63.0, 0, -4.4), Vector3(43.0, 12.0, -47.5), Vector3(68.5, -2.0, 12.5)]
const DIXI_ROOM := 2
const MAST_STIL := preload("res://assets/models/kirmes/mast.glb")
const KRANZ_STIL := preload("res://assets/models/kirmes/kranz.glb")
const SITZ_STIL := preload("res://assets/models/kirmes/spiel_sitz.glb")
const BUEGEL_STIL := preload("res://assets/models/kirmes/spiel_buegel.glb")
const KETTE_REST := preload("res://assets/models/kirmes/ketten_rest.glb")
const TAPE_STIL := preload("res://assets/models/kirmes/sitz_tape.glb")
const PULT_STIL := preload("res://assets/models/kirmes/pult.glb")
const HEBEL_STIL := preload("res://assets/models/kirmes/hebel.glb")
const NOTAUS_STIL := preload("res://assets/models/kirmes/notaus.glb")
const SCHALTER_STIL := preload("res://assets/models/kirmes/schalter.glb")
const MOTOR_STIL := preload("res://assets/models/kirmes/motor.glb")
const FASS_STIL := preload("res://assets/models/kirmes/wasserfass.glb")
const DIXI_STIL := preload("res://assets/models/kirmes/dixi.glb")
const DIXI_TUER := preload("res://assets/models/kirmes/dixituer.glb")
const BUDE_STIL := preload("res://assets/models/kirmes/werkzeug.glb")
const RAD_STIL := preload("res://assets/models/kirmes/rad_neu.glb")
const GONDEL_STIL := preload("res://assets/models/kirmes/gondel_neu.glb")
const RAD_SCHILD := preload("res://assets/models/kirmes/rad_schild.glb")

var game: Node
var world: Node
var level := 0
var omega := 0.0
var ang := 0.0
var tilt := 0.0
var heat := 0.0
var jam := false
var bars := false        # Buegel zu
var lever_tape := false
var seat := PackedInt32Array()
# nur Server
var tape_t := PackedFloat32Array()
var tear := PackedFloat32Array()
var stop_t := 0.0
var alone := 0.0
var _load_t := 0.0
var _spun := false

var swings: Array[Node3D] = []
var hub: Vector3
var _crown: Node3D
var _wheel: Node3D
var _gonds: Array[Node3D] = []
var _tapes: Array[Node3D] = []
var _bolts:Array[Node3D]=[]
var _bolt_tags:Array[Label3D]=[]
var _pfusch:Array[Array]=[]
var _fault_wait:=0.
var _gerissen: Array[Node3D] = []
var _fahrlichter: Array[ShaderMaterial] = []
var _warn: Array[MeshInstance3D] = []
var _bars: Array[Node3D] = []
var _lever: Node3D
var _switch: Node3D
var _screen: Label3D
var _dixi_lbl: Array[Label3D] = []
var _dixi_tueren: Array[Node3D] = []
var _dixi_vorher := PackedInt32Array([0,0,0,0,0])
var _dixi_timer := PackedFloat32Array([0,0,0,0,0])
var _smoke: CPUParticles3D
var _strap_visuals: Array[MeshInstance3D]=[]
var _turbo_tag:Label3D
var _hot: StandardMaterial3D
var _organ: AudioStreamPlayer3D
var _motor: AudioStreamPlayer3D
var _alarm: AudioStreamPlayer3D
var _glow: Array = []
var _tm := 0.0


func setup(g: Node) -> void:
	game = g
	world = g.world
	seat.resize(SEATS)
	tape_t.resize(SEATS)
	tear.resize(SEATS)
	_build_ride()
	_build_wheel()
	_build_panel()
	_build_motor()
	var motor_spot:=Node3D.new();add_child(motor_spot);motor_spot.position=MOTOR+Vector3.UP*.65
	world.add_spot("repair_motor",0,motor_spot,Vector3.ZERO,.58,2.8)
	_build_yard()
	_build_shop()


func _box(v: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = v
	return b


func _cyl(a: float, b: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = a
	c.bottom_radius = b
	c.height = h
	return c


func _glowing(col: Color, e := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = e
	return m


# ------------------------------------------------------------------ Aufbau
func _fahrt_lampen(root: Node3D, bewegt: bool, vertikal := false) -> void:
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var alt := mi.mesh.surface_get_material(i) as StandardMaterial3D
			if not alt or not alt.resource_name.begins_with("Licht_"):
				continue
			var m := ShaderMaterial.new()
			m.shader = preload("res://shaders/kirmes/fahrlicht.gdshader")
			m.set_shader_parameter("farbe", alt.albedo_color)
			m.set_shader_parameter("strahlkraft", alt.emission_energy_multiplier)
			m.set_shader_parameter("lauf", bewegt and alt.resource_name != "Licht_Schrift")
			m.set_shader_parameter("vertikal",vertikal)
			mi.set_surface_override_material(i,m)
			if bewegt:
				_fahrlichter.append(m)


func _build_ride() -> void:
	hub = world.v3(world.data["carousel"])
	var mast: Node3D = world.style_model(MAST_STIL, false)
	add_child(mast)
	mast.position = Vector3(hub.x, 0, hub.z)
	_fahrt_lampen(mast,false)
	_crown = Node3D.new()
	add_child(_crown)
	_crown.position = hub
	var kranz: Node3D = world.style_model(KRANZ_STIL)
	_crown.add_child(kranz)
	# Der Anlenkpunkt des neuen Modells (6.185 m) muss mit der alten Sitzachse
	# (hub.y - .05) zusammenfallen. Kein Foto-ABSENKUNG und keine Physikänderung.
	kranz.position.y = -6.185 - .05
	_fahrt_lampen(kranz,true)
	var red := _glowing(Color("ff283c"),2.2)
	for i in SEATS:
		# Der unveränderte Sitz-Anker wird weiterhin von _pose bewegt und ist
		# Bezugsraum für Sitzplatz, Hängen, Kollision und Benutzen-Punkt.
		var s := Node3D.new()
		add_child(s)
		swings.append(s)
		var haut: Node3D = world.style_model(SITZ_STIL)
		s.add_child(haut)
		haut.rotation.y = PI / 2
		var l: Label3D = world.label(str(i + 1), .25, Color("231828"), haut)
		l.position = Vector3(0,-4.684,-.339)
		l.rotation = Vector3(.09, PI, 0)
		l.outline_size = 0
		var b: Node3D = world.style_model(BUEGEL_STIL)
		haut.add_child(b)
		b.position = Vector3(0,-5.044,.24)
		_bars.append(b)
		var strap:MeshInstance3D=world.prim(_box(Vector3(.57,.085,.045)),"metal",b,Vector3(0,.12,.08))
		var strap_mat:=StandardMaterial3D.new()
		strap_mat.albedo_color=Color("debd47")
		strap_mat.roughness=.83
		strap.material_override=strap_mat
		strap.visible=false
		_strap_visuals.append(strap)
		var tp: Node3D = world.style_model(TAPE_STIL)
		haut.add_child(tp)
		_tapes.append(tp)
		var bolt:=Node3D.new();s.add_child(bolt);bolt.position=Vector3(0,-4.92,.30)
		var hex:=_cyl(.075,.075,.09);hex.radial_segments=6
		var head:MeshInstance3D=world.prim(hex,"metal",bolt,Vector3.ZERO);head.rotation.x=PI*.5
		_bolts.append(bolt)
		var tag:Label3D=world.label("LOCKER",.09,Color("ffc873"),s);tag.position=Vector3(0,-4.61,.39);tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED;_bolt_tags.append(tag)
		var junk:Array=[]
		for k in range(2,5):
			var mesh:Mesh
			if k==2:
				var sausage:=CapsuleMesh.new();sausage.radius=.06;sausage.height=.35;mesh=sausage
			elif k==3:mesh=world._beveled_box(Vector3(.23,.095,.15))
			else:mesh=world._beveled_box(Vector3(.46,.51,.08))
			var j:MeshInstance3D=world.prim(mesh,"metal",s,Vector3(.13,-5.,.39));var m:=StandardMaterial3D.new();m.albedo_color=[Color("b67b50"),Color("a7d6a4"),Color("2582a0")][k-2];j.material_override=m;j.rotation.z=.25*k;junk.append(j)
		_pfusch.append(junk)
		var w := MeshInstance3D.new()
		var warnkugel := SphereMesh.new()
		warnkugel.radius = .052
		warnkugel.height = .104
		w.mesh = warnkugel
		w.material_override = red
		w.layers = 2
		haut.add_child(w)
		w.position = Vector3(.31,-4.92,-.31)
		_warn.append(w)
		var rest: Node3D = world.style_model(KETTE_REST)
		# Die gerissenen Ketten bleiben auch sichtbar, wenn der Anker des Sitzes
		# (wie bisher) unsichtbar und damit nicht benutzbar ist.
		var h := Node3D.new()
		add_child(h)
		h.add_child(rest)
		rest.rotation.y = PI/2
		_gerissen.append(h)
		h.visible = false
		world.add_spot("swing", i, s, Vector3(0, -5.1, 0), 0.6, 3.0)
	_organ = game.sfx.looped("musik_wurm", _crown, -80.0, true, "Musik")
	_organ.unit_size = 8.0
	_organ.max_distance = 70.0


func _build_wheel() -> void:
	_wheel = world.style_model(RAD_STIL)
	add_child(_wheel)
	_wheel.position = world.v3(world.data["wheel"])
	_fahrt_lampen(_wheel,true,true)
	for d in [[_wheel.position, 24.0, 0.16, 26.0], [hub + Vector3(0, 0.4, 0), 15.0, 0.10, 14.0]]:
		var h: MeshInstance3D = world._halo(d[0], d[1], Color.WHITE, d[2])
		var l: OmniLight3D = world._dyn_omni(d[0] + Vector3(0, 0, 3.0), Color.WHITE, 2.2, d[3])
		_glow.append([h.material_override, l])
	for i in 8:
		var g: Node3D = world.style_model(GONDEL_STIL)
		add_child(g)
		_gonds.append(g)
	var s := _sign(Vector3(66.4, -2, 8.4), 0.0, "RIESENRAD\nBETRIEB", 0.2)
	s.rotation.y = 0.5


func _sign(pos: Vector3, yaw: float, text: String, size: float) -> Node3D:
	var h: Node3D = world.style_model(RAD_SCHILD,false)
	add_child(h)
	h.position = pos
	h.rotation.y = yaw
	var l: Label3D = world.label(text,size,Color("ffdfaa"),h)
	l.position = Vector3(0,1.5,.165)
	return h


func _build_panel() -> void:
	var pult: Node3D = world.style_model(PULT_STIL)
	add_child(pult)
	pult.position = PANEL
	_fahrt_lampen(pult, false)
	# Sämtliche Bedienstellen behalten den bisherigen lokalen Ursprung.
	var h := Node3D.new()
	add_child(h)
	h.position = PANEL + Vector3(0, 1.0, 0)
	_lever = world.style_model(HEBEL_STIL)
	h.add_child(_lever)
	_lever.position = Vector3(0,.05,0)
	world.add_spot("lever",0,h,Vector3(0,.25,0),.27,3.0)
	var notstop: Node3D = world.style_model(NOTAUS_STIL)
	h.add_child(notstop)
	notstop.position = Vector3(.42,.06,0)
	world.add_spot("estop",0,h,Vector3(.42,.13,0),.27,3.0)
	_switch = world.style_model(SCHALTER_STIL)
	h.add_child(_switch)
	_switch.position = Vector3(-.42,.06,0)
	world.add_spot("bars",0,h,Vector3(-.42,.14,0),.27,3.0)
	for d in [["TEMPO",0.0],["NOTAUS",.42],["BÜGEL",-.42]]:
		var l: Label3D = world.label(d[0],.075,Color("ffdfaa"),h)
		l.position = Vector3(d[1],.095,.21)
		l.rotation.x = -PI/2
	_screen = world.label("",.082,Color(1.4,.75,.12),h)
	_screen.position = Vector3(0,.68,-.122)
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Consolas","Courier New"])
	_screen.font = font


func _build_motor() -> void:
	var h := Node3D.new()
	add_child(h)
	h.position = MOTOR
	_turbo_tag=world.label("TURBO",.13,Color("ffd17e"),h)
	_turbo_tag.position=Vector3(.32,.68,.44)
	_turbo_tag.visible=false
	_hot = StandardMaterial3D.new()
	_hot.albedo_color = Color("4d5150")
	_hot.metallic = .44
	_hot.roughness = .46
	_hot.emission_enabled = true
	_hot.emission = Color(1.0,.18,.03)
	var motorbild: Node3D = world.style_model(MOTOR_STIL)
	h.add_child(motorbild)
	for mi: MeshInstance3D in motorbild.find_children("*","MeshInstance3D",true,false):
		for i in mi.mesh.get_surface_count():
			if mi.mesh.surface_get_material(i).resource_name == "MotorGlut":
				mi.set_surface_override_material(i, _hot)
	var l: Label3D = world.label("MOTOR",.10,Color("10252b"),h)
	l.position = Vector3(-.05,.63,.435)
	_smoke = CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.68, 0.68)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	var gt := GradientTexture2D.new()
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.0)
	var gg := Gradient.new()
	gg.colors = PackedColorArray([Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])
	gt.gradient = gg
	mat.albedo_texture = gt
	q.material = mat
	_smoke.mesh = q
	_smoke.amount = 34
	_smoke.lifetime = 3.2
	_smoke.direction = Vector3.UP
	_smoke.spread = 16.0
	_smoke.initial_velocity_min = 0.8
	_smoke.initial_velocity_max = 1.8
	_smoke.gravity = Vector3(0.3, 0.3, 0)
	_smoke.scale_amount_min = 0.6
	_smoke.scale_amount_max = 2.4
	_smoke.color = Color(0.47, 0.46, 0.43, 0.72)
	var smoke_fade := Gradient.new()
	smoke_fade.offsets = PackedFloat32Array([0.0,.16,.55,1.0])
	smoke_fade.colors = PackedColorArray([Color(1,1,1,0),Color(.78,.76,.72,.95),Color(.63,.65,.66,.48),Color(.7,.74,.77,0)])
	_smoke.color_ramp = smoke_fade
	_smoke.emitting = false
	h.add_child(_smoke)
	_smoke.position = Vector3(-0.4, 1.6, 0)
	world.add_spot("motor", 0, h, Vector3(0, 0.6, 0), 0.9, 3.0)
	world.solid_box(MOTOR + Vector3(0.2, 0.5, 0), Vector3(1.8, 1.0, 0.85))
	_motor = game.sfx.looped("motor", h, -80.0)
	_motor.unit_size = 4.0
	_motor.max_distance = 40.0
	_alarm = game.sfx.looped("alarm", h, -80.0)
	_alarm.unit_size = 6.0


func _build_yard() -> void:
	var h: Node3D = world.style_model(FASS_STIL)
	add_child(h)
	h.position = BARREL
	var l: Label3D = world.label("WASSER",.10,Color("10252b"),h)
	l.position = Vector3(0,.63,.433)
	world.add_spot("barrel",0,h,Vector3(0,.8,0),.7,2.8)
	world.solid_box(BARREL+Vector3(0,.5,0),Vector3(.75,1.0,.75))
	for i in DIXI.size():
		var d := Node3D.new()
		add_child(d)
		d.position = DIXI[i]
		d.rotation.y = PI/2 if i<3 else -PI/2
		var body: Node3D = world.style_model(DIXI_STIL)
		d.add_child(body)
		var door: Node3D = world.style_model(DIXI_TUER)
		d.add_child(door)
		door.position = Vector3(-.41,1.05,.59)
		_dixi_tueren.append(door)
		var t: Label3D = world.label("DIXI" if i<3 else "NOT-DIXI",.10,Color("10252b"),d)
		t.position = Vector3(0,2.09,.615)
		var n: Label3D = world.label("",.11,Color("10252b"),door)
		n.position = Vector3(.41,.5,.095)
		_dixi_lbl.append(n)
		world.add_spot("dixi",i,d,Vector3(0,1.1,.5),.85,3.0)
		world.solid_box(DIXI[i] + Vector3(0,1.1,0),Vector3(1.15,2.3,1.15))
		if i>=3:
			var lamp:=OmniLight3D.new()
			lamp.light_color=Color("ffcc83")
			lamp.light_energy=.75
			lamp.omni_range=5.0
			d.add_child(lamp)
			lamp.position=Vector3(0,2.35,.72)
			var sign:Label3D=world.label("NOT-DIXI · 2 PLÄTZE",.13,Color("ffe0a6"),d)
			sign.position=Vector3(0,2.52,.40)
			sign.billboard=BaseMaterial3D.BILLBOARD_ENABLED


func _build_shop() -> void:
	for s in world.data["signs"]:
		if s["name"] != "WERKZEUG" or not s.has("counter"):
			continue
		var base := Node3D.new()
		add_child(base)
		base.position = world.v3(s["counter"])
		base.rotation.y = s["yaw"]
		var laden: Node3D = world.style_model(BUDE_STIL, false)
		base.add_child(laden)
		laden.position.y = -1.12
		laden.scale.x = 1.3 / 1.56
		_fahrt_lampen(laden,false)
		for mi: MeshInstance3D in laden.find_children("*","MeshInstance3D",true,false):
			for i in mi.mesh.get_surface_count():
				var alt := mi.mesh.surface_get_material(i) as StandardMaterial3D
				if alt and (alt.resource_name.begins_with("Latte_") or alt.resource_name == "Brett"):
					var wood := ShaderMaterial.new()
					wood.shader = preload("res://shaders/kirmes/holz.gdshader")
					wood.set_shader_parameter("grund",alt.albedo_color)
					wood.set_shader_parameter("rauheit",alt.roughness)
					mi.set_surface_override_material(i,wood)
		var list: Array = game.SHOP.keys()
		for i in list.size():
			var h := Node3D.new()
			base.add_child(h)
			h.position = Vector3((i-1)*1.3,0,0) if i<3 else Vector3(-2.16 if i==3 else 2.16,.19,0)
			if i>=3:
				var package:MeshInstance3D=world.prim(_box(Vector3(.38,.34,.30)),"metal",h,Vector3(0,.10,.08))
				var package_mat:=StandardMaterial3D.new()
				package_mat.albedo_color=Color("d4ad45") if i==3 else Color("548d53")
				package_mat.roughness=.75
				package.material_override=package_mat
			var it: Dictionary = game.SHOP[list[i]]
			var l: Label3D = world.label(it["name"],.09,Color("10252b"),h)
			l.position = Vector3(0,-.065,.532)
			var price: Label3D = world.label("%d €" % it["cost"],.13,Color("822034"),h)
			price.position = Vector3(0,-.183,.532)
			world.add_spot("buy_"+list[i],0,h,Vector3(0,.2,0),.35 if i>=3 else .5,2.8)
			world._dyn_omni(h.global_position+Vector3(0,1.4,0),Color("ffdda5"),2.1,3.4)
		var humor: Label3D = world.label("GARANTIE\nBIS ZUM KAUF",.11,Color("5e2335"),laden)
		humor.position = Vector3(0,.554,.277)
		humor.rotation.z = .094


# ------------------------------------------------------------------ Lage
func top_level_now() -> int:
	return 7 if game.up.get("turbo", false) else 5


func still() -> bool:
	return omega < 0.06


func radius() -> float:
	return HANG_R + 5.0 * sin(tilt)


func seat_pos(i: int) -> Vector3:
	return swings[i].global_transform * Vector3(0, -5.1, 0)


func seat_velocity(i: int) -> Vector3:
	return swings[i].global_basis.x * omega * radius()


## Stelle am Boden, von der aus man an einen stehenden Sitz kommt
func seat_foot(i: int) -> Vector3:
	var p := seat_pos(i)
	var out := Vector3(p.x - hub.x, 0, p.z - hub.z).normalized()
	return Vector3(p.x, 0.05, p.z) + out * 0.75


## Aktuelles Tempo als Stufe, auch zwischen zwei Stufen
func pace() -> float:
	for i in SPEEDS.size() - 1:
		if omega < SPEEDS[i + 1]:
			return i + (omega - SPEEDS[i]) / (SPEEDS[i + 1] - SPEEDS[i])
	return SPEEDS.size() - 1.0


# ------------------------------------------------------------------ Technik, nur Server
func reset() -> void:
	level = 0
	omega = 0.0
	tilt = 0.0
	heat = 0.0
	jam = false
	bars = false
	lever_tape = false
	stop_t = 0.0
	alone = 0.0
	_spun = false
	seat.fill(OK)
	tape_t.fill(0.0)
	tear.fill(0.0)
	_fault_wait=0.0


func tick(delta: float) -> void:
	# Totmann-Hebel: ohne jemanden am Pult rutscht er langsam zurueck
	if level > 0 and not jam and not lever_tape and stop_t <= 0.0:
		alone = 0.0 if game.someone_near(PANEL, 3.0) else alone + delta
		if alone > 5.0:
			alone = 0.0
			level -= 1
			game.effect("clack", PANEL + Vector3.UP)
			game.push()
	stop_t = maxf(0.0, stop_t - delta)
	# Motorwaerme
	var turbo: bool = game.up.get("turbo", false)
	heat += (0.52 * pow(omega, 3.0) * (0.5 if turbo else 1.0) - heat) * 0.022 * delta * (2.2 if still() else 1.0)
	heat = clampf(heat, 0.0, 1.3)
	if heat >= 1.0 and level > 0 and not jam and not still():
		jam = true
		lever_tape = false
		game.shout("DER REGLER KLEMMT! Wasser auf den Motor oder Notaus!")
		game.push()
	# Eine größere Panne mit Pause statt vieler winziger.
	_fault_wait=maxf(0.,_fault_wait-delta)
	var day: float = 1.0 + 0.15 * (game.day - 1)
	for i in SEATS:
		match seat[i]:
			TAPED:
				tape_t[i] -= delta
				if tape_t[i] <= 0.0:
					seat[i] = LOOSE
					tear[i] = 0.3
					if game.repair:game.repair.patch_failed(i,game.repair.patch[i])
					else:game.push()
			OK:
				if not game.quiet and _fault_wait<=0. and not seat.has(LOOSE) and randf() < 0.0026 * omega * omega * day * delta * (1.15 if game.up.get("gurte",false) else 1.):
					seat[i] = LOOSE
					tear[i] = .12
					_fault_wait=18.
					game.effect("clack", seat_pos(i))
					game.push()
			LOOSE:
				if not game.repair or not game.repair.braced(i):tear[i] += maxf(0.0, omega - 0.7) * 0.065 * delta
				if tear[i] >= 1.0:
					tear[i] = 0.0
					seat[i] = TORN
					game.seat_torn(i)
	# Fahrgaeste
	var risk := maxf(0.0, omega - 1.5) * 0.02 if bars else maxf(0.0, omega - 0.6) * 0.25
	if bars and game.up.get("gurte",false):risk*=.70
	for i in SEATS:
		var a = game.guest_on(i)
		if a == null:
			continue
		if omega > 0.3:
			a.ridden += delta
			if not a.paid and a.ridden < game.RIDE_TIME:
				a.pot += game.FARE * game.fare_factor(game.day,game.crew_peak) * pace() * (0.33 if a.ko else 1.0) * delta * (1.12 if game.up.get("gurte",false) else 1.)
			if not a.ko:
				a.nausea += omega * .02 * float(a.persona()["nausea"]) * delta
				if a.nausea > 1.0 and not game.quiet:
					a.nausea = 0.0
					game.puke(i)
		if randf() < risk * delta and not game.quiet:
			game.throw_seat(i, seat_velocity(i) + Vector3.UP * 2.0)
	if omega > 0.4:
		_spun = true
	elif _spun and still():
		_spun = false
		game.ride_over()
	# Einsteigen: der Naechste aus der Schlange, solange nichts dreht
	_load_t -= delta
	if still() and level == 0 and not bars and _load_t <= 0.0:
		_load_t = 1.65 if game.crew_peak==1 else 2.15
		game.board_next()


func _physics_process(delta: float) -> void:
	if game == null:
		return
	var goal := SPEEDS[level]
	if jam:
		goal = SPEEDS[top_level_now()] + 0.35
	if stop_t > 0.0 or world.power<.2:
		goal = 0.0
	var rate := 0.17 if goal > omega else (3.2 if stop_t > 0.0 else 0.26)
	omega = move_toward(omega, goal, rate * delta)
	ang = fposmod(ang + omega * delta, TAU)
	tilt = lerpf(tilt, atan(omega * omega * (HANG_R + 5.2 * sin(tilt)) / 9.81), minf(1.0, delta * 1.6))
	_pose()


## Zustand vom Server
func correct(a: PackedFloat32Array) -> void:
	omega = a[1]
	var d := wrapf(a[2] - ang, -PI, PI)
	ang = a[2] if absf(d) > 0.4 else ang + d * 0.2
	heat = a[3]
	stop_t = a[4]


func _pose() -> void:
	_crown.rotation.y = ang
	for i in SEATS:
		var a := ang + i * TAU / SEATS
		var out := Vector3(cos(a), 0, -sin(a))
		var tang := Vector3(-sin(a), 0, -cos(a))
		var bad := seat[i] == LOOSE
		var wob := sin(_tm * 13.0 + i) * 0.17 * clampf(omega, 0.15, 1.0) if bad else sin(_tm * 1.1 + i) * 0.012
		var b := Basis(tang, Vector3.UP, out) * Basis(Vector3.RIGHT, -tilt + wob * 0.6) * Basis(Vector3.BACK, wob + (0.10 if bad else 0.0))
		swings[i].transform = Transform3D(b, hub + out * HANG_R + Vector3(0, -0.05, 0))
		_gerissen[i].transform = swings[i].transform


# ------------------------------------------------------------------ Darstellung
func _process(delta: float) -> void:
	if game == null:
		return
	_tm += delta
	var blink := fmod(_tm, 0.5) < 0.25
	for i in SEATS:
		swings[i].visible = seat[i] != TORN
		var kind:int=game.repair.patch[i] if game.repair else 0
		_tapes[i].visible = seat[i] == TAPED and kind in [0,1]
		_bolts[i].visible=seat[i]==LOOSE
		_bolt_tags[i].visible=seat[i]==LOOSE
		if game.repair:
			_bolts[i].rotation.z=game.repair.turn_value(i)*TAU*4.5
			_bolt_tags[i].text=("FESTHALTEN" if game.repair.braced(i) else game.repair.adjective(i))
			_bolt_tags[i].modulate=Color("ff7160") if game.repair.turn_value(i)>1.10 else (Color("d1e580") if game.repair.turn_value(i)>=.92 else Color("ffc873"))
		for j in _pfusch[i].size():_pfusch[i][j].visible=seat[i]==TAPED and kind==j+2
		_warn[i].visible = seat[i] == LOOSE and blink
		_gerissen[i].visible = seat[i] == TORN
		_strap_visuals[i].visible=game.up.get("gurte",false)
		_bars[i].rotation.x = lerpf(_bars[i].rotation.x, 0.0 if bars else -1.60, minf(1.0,delta*9.0))
	for licht in _fahrlichter:
		licht.set_shader_parameter("tempo",omega)
	if _turbo_tag:_turbo_tag.visible=game.up.get("turbo",false)
	_wheel.rotation.z = game.side.local_motion[0] if game.side else 0.0
	for i in 8:
		var a := _wheel.rotation.z + i * TAU / 8.0
		_gonds[i].position = _wheel.position + Vector3(cos(a), sin(a), 0) * 9.0
		_gonds[i].rotation.z = sin(_tm * 0.8 + i) * 0.04
	_lever.rotation.x = lerpf(_lever.rotation.x, lerpf(0.75, -0.75, level / float(top_level_now())) + (sin(_tm * 50.0) * 0.08 if jam else 0.0), minf(1.0, delta * 12.0))
	_switch.rotation.x = lerpf(_switch.rotation.x, -0.5 if bars else 0.5, minf(1.0, delta * 12.0))
	var bar := "█".repeat(clampi(int(heat * 10.0), 0, 10)).rpad(10, "·")
	_screen.text = "STUFE %s  %s\nMOTOR %s\nFAHRGELD %d €" % ["!!" if jam else str(level), "BÜGEL ZU" if bars else "BÜGEL AUF", bar, int(game.pot_show)]
	_screen.modulate = Color(2.0, 0.15, 0.08) if (jam or heat > 0.8) and blink else Color(1.4, 0.75, 0.12)
	for i in DIXI.size():
		var belegung: int = mini(game.dixi[i], 2)
		if belegung != _dixi_vorher[i]:
			_dixi_timer[i] = .82
			_dixi_vorher[i] = belegung
		_dixi_timer[i] = maxf(0.0, _dixi_timer[i] - delta)
		_dixi_tueren[i].rotation.y = lerpf(_dixi_tueren[i].rotation.y, -1.27 if _dixi_timer[i] > .32 else 0.0, minf(1.0,delta*11.0))
		_dixi_lbl[i].text = "%s %d/2" % [["FREI","BESETZT","VOLL"][belegung],belegung]
	_hot.emission_energy_multiplier = pow(maxf(0.0, heat - 0.35), 1.6) * 2.2
	_smoke.emitting = heat > 0.6
	_smoke.speed_scale = 0.6 + heat
	var v := clampf(omega / 0.8, 0.0, 1.0)
	_organ.volume_db = linear_to_db(maxf(v, 0.0001)) - 9.0
	_organ.pitch_scale = 0.94 + 0.07 * minf(omega, 3.0)
	_motor.volume_db = linear_to_db(maxf(minf(1.0, omega), 0.0001)) - 4.0
	_motor.pitch_scale = 0.6 + omega * 0.5
	_alarm.volume_db = -2.0 if jam else -80.0
	for i in _glow.size():
		var col := Color.from_hsv(fmod(_tm * 0.07 + i * 0.4, 1.0), 0.75, 1.0)
		_glow[i][0].set_shader_parameter("color", col)
		_glow[i][1].light_color = col
