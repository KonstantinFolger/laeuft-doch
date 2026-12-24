extends SceneTree
## godot --headless --path . --script tools/kirmes/wegweisung_test.gd
const World := preload("res://scripts/world.gd")
const Wegweisung := preload("res://scripts/wegweisung.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var world := World.new()
	root.add_child(world)
	var signs := Wegweisung.new()
	var existing: Node=world.get_node_or_null("Wegweisung")
	if existing:
		signs.free()
		signs=existing
	else:
		world.add_child(signs)
		signs.build(world)
	var failures: Array[String]=[]
	for id in ["Kreuzung_West","Verteiler_Hof","Kreuzung_Ost","Kreuzung_Riesenrad","Fussbruecke_West","Fussbruecke_Ost","Wackelbruecke_Ost","Wackelbruecke_West","Hilde_Zufahrt","Kurzweg_Hilde","Kurzweg_Furt","Sattel"]:
		var p: Node3D=signs.get_node_or_null(id)
		if not p:
			failures.append("Fehlt: "+id)
			continue
		var at:=Vector2(p.position.x,p.position.z)
		var margin: Vector2=world.gelaende.margins(at)
		if margin.x<3.49 or margin.y<1.89:
			failures.append("Im Weg: "+id)
		if absf(p.position.y-world.ground_height(at.x,at.y)+.08)>.015:
			failures.append("Schwebt: "+id)
		var rows: Array=p.get_meta("rows")
		var labels:=p.find_children("*","Label3D",true,false)
		if labels.size()<rows.size()*4:
			failures.append("Vorder-/Rückseite fehlt: "+id)
		for row in rows:
			if row.distance<5 or row.distance>360 or absf(row.direction.length()-1.)>.001:
				failures.append("Entfernung/Pfeil: "+id)
		print(id," ",at," Abstand ",margin," · ",rows.map(func(r):return "%s %d m"%[r.title,r.distance]))
	var hof: Array=signs.get_node("Verteiler_Hof").get_meta("rows")
	if (hof[0].distance<=hof[1].distance and hof[1].title.begins_with("HILDE KURZWEG")) or hof[2].distance<=hof[3].distance:
		failures.append("Kurze und lange Fahrt sind vertauscht")
	if signs.find_children("*","CollisionObject3D",true,false).size()!=0:
		failures.append("Neue Kollision")
	if signs.lamp_count<4 or signs.lamp_count>7:
		failures.append("Unerwartete Lampenzahl: %d"%signs.lamp_count)
	if signs.reflector_sites.size()<22:
		failures.append("Zu wenige Wegmarken")
	for p in signs.reflector_sites:
		var margin: Vector2=world.gelaende.margins(p)
		if margin.x<2.99 or margin.y<1.84:
			failures.append("Reflektor im Weg: %s"%p)
	print("WEGWEISUNG: ",signs.sign_sites.size()," Wegweiser; ",signs.reflector_sites.size()," Reflektoren; ",signs.lamp_count," lokale Lampen; ",failures)
	world.free()
	quit(0 if failures.is_empty() else 1)
