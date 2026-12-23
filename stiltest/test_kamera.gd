extends SceneTree

var erfolg := true


func _initialize() -> void:
	pruefen.call_deferred()


func belege(wahr: bool, was: String) -> void:
	if not wahr:
		printerr("FEHLER ", was)
		erfolg = false
	else:
		print("OK ", was)


func pruefen() -> void:
	var probe := load("res://stiltest/stiltest.tscn").instantiate() as Node3D
	root.add_child(probe)
	await process_frame
	belege(probe.gruppe.size() == 3, "drei Gäste")
	belege(probe.licht.sparsam, "Sparmodus aktiv")
	belege(probe.licht.spiegel == null, "Kein zweiter Spiegel-Viewport im Sparmodus")
	belege(not probe.licht.umwelt.ssao_enabled and not probe.licht.umwelt.ssil_enabled and not probe.licht.umwelt.volumetric_fog_enabled, "Teure Effekte im Sparmodus aus")
	belege(probe.kamera==root.get_camera_3d(), "aktive Kamera")
	belege(probe.kamera.position==probe.MOTIVE[0][1], "Startmotiv Platz")
	for i in [3,0,2,1]:
		var taste := InputEventKey.new()
		taste.pressed = true
		taste.keycode = KEY_1 + i
		root.push_input(taste)
		await process_frame
		var m: Array = probe.MOTIVE[i]
		var aktiv: bool = probe.kamera.position==m[1] and is_equal_approx(probe.kamera.fov,m[3])
		for gast in probe.gruppe:
			aktiv = aktiv and gast.visible == (i<2)
		belege(aktiv, "Taste %s / %s / Sichtbarkeit" % [i+1,m[0]])
		taste.pressed = false
		root.push_input(taste)
	belege(probe.get_child_count() >= 19,"vollständige Modelle und Beleuchtung")
	if not erfolg:
		quit(1)
		return
	var ende := InputEventKey.new()
	ende.pressed = true
	ende.keycode = KEY_ESCAPE
	print("Esc senden")
	root.push_input(ende)
	await process_frame
	await process_frame
	printerr("Fehler beim Schließen")
	quit(2)
