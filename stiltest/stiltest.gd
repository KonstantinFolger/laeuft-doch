extends "res://stiltest/kamera.gd"
## Statische Fotoprobe. Kein Spielzustand und keine Verbindung zum Server.

const LICHT := preload("res://stiltest/licht.gd")
# Ausreichend Fußfreiheit bei niedrigerer Einstiegshöhe als im Spiel.
const ABSENKUNG := .45
const MAST := preload("res://stiltest/modelle/mast.glb")
const KRANZ := preload("res://stiltest/modelle/kranz.glb")
const SITZ := preload("res://stiltest/modelle/sitz.glb")

var licht := LICHT.new()


func _ready() -> void:
	add_child(licht)
	licht.aufbauen(RAD)
	_karussell()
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
