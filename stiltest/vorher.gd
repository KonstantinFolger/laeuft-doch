extends "res://stiltest/kamera.gd"
## Nachstellung mit den Originalmodellen und -materialien aus dem Spiel.
## Für den direkten Vergleich steht die Werkzeugbude neben dem Karussell.

class Bestand extends "res://scripts/game.gd":
	# Nur die vorhandene Darstellung laden, ohne Menü, Tagesablauf und Netzwerk.
	func _ready() -> void:
		set_process(false)
		set_physics_process(false)
		set_process_unhandled_input(false)
		sfx = Sfx.new()
		add_child(sfx)
		world = World.new()
		add_child(world)
		world.dawn = 0.57
		car = Carousel.new()
		add_child(car)
		car.setup(self)
		car._pose()
		for ton in car.find_children("*", "AudioStreamPlayer3D", true, false):
			ton.stop()
			ton.stream = null
		# Das versetzte Dach würde das Wasserfass schneiden.
		for teil in car.get_children():
			if teil is Node3D and teil.position.is_equal_approx(Carousel.BARREL):
				teil.hide()
		for i in 3:
			var gast := Actor.new()
			add_child(gast)
			gast.setup(self, i)
			gast.set_process(false)
			gast.visible = true
			actors.append(gast)


func _ready() -> void:
	var alt := Bestand.new()
	position = Vector3(-48.3, 0, 0)
	alt.position = -position
	add_child(alt)
	for i in PLAETZE.size():
		alt.actors[i].home(to_global(PLAETZE[i]), PI + DREHUNG[i])
	_bude(alt)
	super()


func _bude(alt: Bestand) -> void:
	# Die alte Bude steckt fest im kombinierten Park-Mesh. Nur ihre Dreiecke
	# einschließlich UVs, Normale und gebackener Farben erneut zeichnen.
	var quelle: MeshInstance3D = alt.world.find_child("props", true, false)
	var ausschnitt := AABB(Vector3(-44.1, -0.1, 19.5), Vector3(6.2, 3.8, 4))
	var neu := ArrayMesh.new()
	for i in quelle.mesh.get_surface_count():
		var a := quelle.mesh.surface_get_arrays(i)
		var indizes: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var punkte: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var behalten := PackedInt32Array()
		for j in range(0, indizes.size(), 3):
			if (ausschnitt.has_point(punkte[indizes[j]])
					and ausschnitt.has_point(punkte[indizes[j + 1]])
					and ausschnitt.has_point(punkte[indizes[j + 2]])):
				behalten.append_array(indizes.slice(j, j + 3))
		if behalten.is_empty():
			continue
		a[Mesh.ARRAY_INDEX] = behalten
		neu.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		neu.surface_set_material(neu.get_surface_count() - 1, quelle.get_active_material(i))
	var h := MeshInstance3D.new()
	h.mesh = neu
	add_child(h)
	var ursprung := Vector3(-41, 0, 20.58)
	h.transform = Transform3D(Basis(Vector3.UP, BUDENWINKEL - PI), BUDE).translated_local(-ursprung)
	for n in alt.world.get_children():
		if n is Label3D and n.text == "WERKZEUG":
			n.reparent(h, false)
	for n in alt.car.get_children():
		if n is Node3D and n.position.distance_to(ursprung + Vector3.UP * 1.12) < 0.05:
			n.reparent(h, false)
