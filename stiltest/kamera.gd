extends Node3D
## Gemeinsame, unbewegte Kamera für beide Aufstellungen. Keine Spielereingaben.
## Die Plätze sind relativ zum Foto-Ursprung, die Gäste schauen lokal nach +Z.

const RAD := Vector3(-3.7, 0, -10)
const BUDE := Vector3(3.65, 0, -4.95)
const BUDENWINKEL := -0.32
const PLAETZE := [
	Vector3(-1.57, 0, 0.30), Vector3(-0.4, 0, -0.03), Vector3(0.82, 0, 0.23)
]
const DREHUNG := [0.35, -0.08, -0.34]
const MOTIVE := [
	["platz", Vector3(0, 1.20, 4.18), Vector3(0, 3.55, -9.6), 59.5],
	["gaeste", Vector3(-0.28, 1.42, 3.40), Vector3(-0.38, 1.35, 0.0), 35.5],
	["karussell", Vector3(-0.09, 2.90, 0.6), Vector3(-3.70, 4.75, -10), 61.0],
	["bude", Vector3(1.05, 1.53, 0.54), Vector3(3.63, 1.97, -4.95), 45.0],
]

var kamera := Camera3D.new()
var aufnahme := false


func _ready() -> void:
	var ausgabe := ""
	var motiv := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("bilder="):
			ausgabe = arg.trim_prefix("bilder=")
		if arg.begins_with("motiv="):
			motiv = arg.trim_prefix("motiv=")
	aufnahme = not ausgabe.is_empty()
	kamera.near = 0.07
	kamera.far = 190.0
	add_child(kamera)
	kamera.current = true
	var auswahl: Array[int] = []
	for i in MOTIVE.size():
		if motiv.is_empty() or MOTIVE[i][0] == motiv:
			auswahl.append(i)
	if auswahl.is_empty():
		push_error("Unbekanntes Motiv: " + motiv)
		get_tree().quit(1)
		return
	_blick(auswahl[0])
	if not aufnahme:
		return
	if DisplayServer.get_name() == "headless":
		push_error("Aufnahmen brauchen einen Grafiktreiber. Ohne --headless starten.")
		get_tree().quit(1)
		return
	if ausgabe.is_relative_path():
		ausgabe = ProjectSettings.globalize_path("res://").path_join(ausgabe).simplify_path()
	if DirAccess.make_dir_recursive_absolute(ausgabe) != OK:
		push_error("Bildordner nicht verfügbar: " + ausgabe)
		get_tree().quit(1)
		return
	for i in auswahl:
		_blick(i)
		# Einlaufen lassen, damit Spiegelbild, Schatten und Nebel zur Kamera passen.
		for frame in 6:
			await RenderingServer.frame_post_draw
		var bild := get_viewport().get_texture().get_image()
		var pfad := ausgabe.path_join("%s-%s.png" % [name.to_lower(), MOTIVE[i][0]])
		if bild == null or bild.is_empty() or bild.save_png(pfad) != OK:
			push_error("Aufnahme fehlgeschlagen: " + pfad)
			get_tree().quit(1)
			return
		print("Bild ", pfad, " ", bild.get_size())
	get_tree().quit()


func _blick(i: int) -> void:
	var blick: Array = MOTIVE[i]
	kamera.position = blick[1]
	kamera.look_at(to_global(blick[2]))
	kamera.fov = blick[3]


func _unhandled_key_input(event: InputEvent) -> void:
	if aufnahme or not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode == KEY_ESCAPE:
		get_tree().quit()
	elif event.keycode >= KEY_1 and event.keycode < KEY_1 + MOTIVE.size():
		_blick(event.keycode - KEY_1)
