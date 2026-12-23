extends "res://stiltest/kamera.gd"
## Statische Fotoprobe. Kein Spielzustand und keine Verbindung zum Server.

const LICHT := preload("res://stiltest/licht.gd")
# Ausreichend Fußfreiheit bei niedrigerer Einstiegshöhe als im Spiel.
const ABSENKUNG := .45
const MAST := preload("res://stiltest/modelle/mast.glb")
const KRANZ := preload("res://stiltest/modelle/kranz.glb")
const BUDE_MODELL := preload("res://stiltest/modelle/werkzeug.glb")
const SPIEL := preload("res://scripts/game.gd")
const SITZ := preload("res://stiltest/modelle/sitz.glb")

var licht := LICHT.new()


func _ready() -> void:
	add_child(licht)
	licht.aufbauen(RAD)
	_karussell()
	_bude()
	super()
	get_viewport().size_changed.connect(licht.spiegeln.bind(kamera))


func _blick(i: int) -> void:
	super(i)
	licht.spiegeln(kamera)


func _modell(vorlage: PackedScene, ort: Vector3, winkel := 0.) -> Node3D:
	var teil: Node3D = vorlage.instantiate()
	add_child(teil)
	teil.position = ort
	teil.rotation.y = winkel
	return teil


func _karussell() -> void:
	_modell(MAST, RAD).scale.y = (6.5-ABSENKUNG)/6.5
	_modell(KRANZ, RAD - Vector3.UP*ABSENKUNG)
	for i in 12:
		var a := i * TAU / 12.
		var kreis := Basis(Vector3.UP, a)
		var sitz := _modell(SITZ, RAD + kreis * Vector3(0,6.18-ABSENKUNG,4.2))
		sitz.basis = kreis * Basis(Vector3.RIGHT, -.125) * Basis(Vector3.UP, PI/2)
		var nummer := Label3D.new()
		nummer.text = str(i+1)
		nummer.position = Vector3(0,-4.33,-.339)
		nummer.rotation = Vector3(.09, PI, 0)
		nummer.font_size = 100
		nummer.pixel_size = .00235
		nummer.outline_size = 0
		nummer.modulate = Color("231828")
		nummer.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		sitz.add_child(nummer)


func _bude() -> void:
	var laden := _modell(BUDE_MODELL, BUDE, BUDENWINKEL)
	for teil: MeshInstance3D in laden.find_children("*", "MeshInstance3D", true, false):
		for i in teil.mesh.get_surface_count():
			var alt := teil.mesh.surface_get_material(i) as StandardMaterial3D
			if alt and (alt.resource_name.begins_with("Latte_") or alt.resource_name == "Brett"):
				var holz := ShaderMaterial.new()
				holz.shader = preload("res://stiltest/holz.gdshader")
				holz.set_shader_parameter("grund", alt.albedo_color)
				holz.set_shader_parameter("rauheit", alt.roughness)
				teil.set_surface_override_material(i, holz)
	var waren := ["tape", "turbo", "barrow"]
	for i in waren.size():
		var artikel: Dictionary = SPIEL.SHOP[waren[i]]
		var x := (i - 1) * 1.56
		_schild(laden, artikel["name"], Vector3(x,1.055,.525), .09)
		_schild(laden, "%d €" % artikel["cost"], Vector3(x,.937,.525), .14, Color("822034"))
		var quelle := laden.to_global(Vector3(x,2.50,.24))
		var ziel := laden.to_global(Vector3(x,1.29,-.04))
		licht.spot(quelle, ziel, Color("ffdda5"), 1.70, 51., 3., false, .09)
	_schild(laden, "GARANTIE\nBIS ZUM KAUF", Vector3(0,.554,.277), .115, Color("5e2335"), .094)
	licht.lampe(laden.to_global(Vector3(0,2.29,-1.02)), Color("ffbf72"), 1.42, 4.4, .18)
	licht.lampe(laden.to_global(Vector3(.8,2.2,1.15)), Color("ff743b"), 1.70, 4.9, .18)
	licht.spot(laden.to_global(Vector3(-2,3.8,2.8)), laden.to_global(Vector3(0,1.4,0)),
		Color("ffcda1"), 4., 47., 6., true, .32)


func _schild(parent: Node3D, text: String, ort: Vector3, groesse: float,
		farbe := Color("10252b"), drehung := 0.) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = 100
	l.pixel_size = groesse * .01
	l.outline_size = 4
	l.outline_modulate = farbe
	l.modulate = farbe
	l.double_sided = false
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	l.position = ort
	l.rotation.z = drehung
	parent.add_child(l)
