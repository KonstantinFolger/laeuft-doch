extends Node
## Nur fuer Tests, aktiv ueber Argumente nach "--":
##   shots=<Ordner>   Kontrollbilder
##   selftest         Spielmechanik durchspielen und pruefen
##   oma-test         Skelett, Posen und kleinste/breiteste Figur prüfen (Figurentest)
##   oma-bilder=<Ordner>  echte Spielkamera: Schlange, Sitz und Schleppen
##   grafiktest         Grafikstufen, originaler Sitz-Anker, Warnung, Tape und gerissene Ketten
##   grafik-bilder=<Ordner>  echte Spielkamera und Rendering-Metriken
##   werkstatttest       Tür, Bedienpunkte, Gegenstände und Ego-Handlayer
##   werkstatt-bilder=<Ordner>  neuer Arbeitsplatz in echten Spielszenen
##   fig-bilder=<Ordner>  acht Gäste und vier Aushilfen in der echten Welt
##   uitest             HUD-Geometrie, Bodycam-Schalter und Abrechnung
##   servicetest        Auftrag annehmen, transportieren, liefern und Auszahlung
##   logistiktest, logistikhost / logistikjoin   Hof-Staffel, Rundgang, Not-Dixi
##   carttest           Cart-Einsteigen, Fahren, Last, Pannen und Wiederherstellen
##   cartnethost / cartnetjoin    Server-Autorität und Mitfahren
##   maptest            Gelände, Wege, Höhen, Kollisionen und Neuplatzierung
##   parktest           neue Welt, Schienenpfad, Tor und Riesenrad
##   park-bilder=<Ordner>  neue Budengasse und Fahrgeschäfte
##   autoplay         ein Bot spielt Tag 1 bis 3, zur Einschaetzung der Quoten
##   nethost / netjoin   Koop-Test mit zwei Instanzen, dazu relay=<Adresse>,<Datei>

const Carousel := preload("res://scripts/carousel.gd")
const Actor := preload("res://scripts/actor.gd")
const Figure := preload("res://scripts/figure.gd")
const Player := preload("res://scripts/player.gd")
const Voice := preload("res://scripts/voice.gd")

var game: Node
var fails := 0
var finished := 0


static func args() -> PackedStringArray:
	return OS.get_cmdline_user_args()


static func wanted() -> bool:
	return args().size() > 0


func _ready() -> void:
	await wait(.01 if args()[0].begins_with("talbilder=") else .6)
	for a in args():
		if a.begins_with("shots="):
			await _shots(a.trim_prefix("shots="))
		elif a == "selftest":
			await _selftest()
		elif a == "oma-test":
			await _oma_test()
		elif a.begins_with("oma-bilder="):
			await _oma_shots(a.trim_prefix("oma-bilder="))
		elif a.begins_with("zonen-bilder="):
			await _zone_shots(a.trim_prefix("zonen-bilder="))
		elif a.begins_with("nachtcrew="):
			var params:=a.get_slice("=",1).split(",")
			var crew:=clampi(int(params[2]),2,4)
			var role:=clampi(int(params[3]),0,crew-1)
			var times:int=clampi(int(params[4]),1,5) if params.size()>4 else 1
			var probe=preload("res://scripts/nachtprobe.gd").new()
			add_child(probe)
			var plan:int=clampi(int(params[5]),0,2) if params.size()>5 else 0
			if plan==2 and crew!=2:plan=1
			# At accelerated time on a loaded cloud CPU, clients can accrue
			# local simulation seconds faster than the authoritative host.
			# Stop on a real RESULT receipt, not premature client timeout.
			await probe.run(game,660.*times,int(params[0]),float(params[1]),"host" if role==0 else "join",role,crew,times==1,times,plan)
			check("Echter kompletter Tag in %d-Spieler-Crew"%crew,probe.completed_day and not probe.history.is_empty() and probe.history.all(func(x):return int(x.get("crew",0))==crew and int(x.get("crew_at_result",0))==crew))
			check("Crew-Serie endet regulär oder bei Kündigung",probe.history.size()==times or (not probe.history.is_empty() and bool(probe.history[-1]["fired"])))
			check("Alle Abrechnungen sind hostautoritativ und rechnerisch korrekt",not probe.history.is_empty() and probe.history.all(func(x):return x.get("receipt_balance_ok",false)))
			if plan==2:
				# Don't claim the optional mechanic was covered merely because a
				# day ended. The action counters only advance on actual receipt
				# of the existing authoritative state/confirmed local input.
				var acted:Dictionary=probe.actions
				if role==0:
					check("Quatschprobe: echtes Tape selbst gelöst",int(acted.get("Tape selbst gelöst",0))>0)
					check("Quatschprobe: echtes Mittragen mit Leertaste beendet",int(acted.get("Mittragen selbst beendet",0))>0)
				else:
					check("Quatschprobe: Abklatschen, Tape und Mittragen bestätigt",int(acted.get("Abgeklatscht",0))>0 and int(acted.get("Mitspieler getapet",0))>0 and int(acted.get("Mitspieler getragen",0))>0)
					check("Quatschprobe: fiktive Rauchpause und Schnippen bestätigt",int(acted.get("Fiktive Rauchpause",0))>0 and int(acted.get("Kippe weggeschnippt",0))>0)
					check("Quatschprobe: echte Cartfahrt und Nebenfahrt bestätigt",int(acted.get("Cart-Strecke geschafft",0))>0 and int(acted.get("Nebenfahrt gestartet",0))>0)
					check("Quatschprobe: beide fiktiven Spiele tatsächlich mit verdientem Spielgeld gespielt",int(acted.get("Fiktiver Automaten-Einsatz10",0))>0 and int(acted.get("Fiktives Hütchenspiel10",0))>0)
			probe.queue_free()
			finished+=1
		elif a.begins_with("nachtserie=") or a.begins_with("nachtserieh=") or a.begins_with("nachtseriej="):
			var params:=a.get_slice("=",1).split(",")
			var mode:String="host" if a.begins_with("nachtserieh=") else "join" if a.begins_with("nachtseriej=") else "solo"
			# Exercise the already-existing later quota progression in solo;
			# keep long multi-process runs inside their usual time window.
			var times:int=clampi(int(params[2]),1,7 if mode=="solo" else 5)
			var probe=preload("res://scripts/nachtprobe.gd").new()
			add_child(probe)
			await probe.run(game,420.*times,int(params[0]),float(params[1]),mode,int(params[3]) if mode=="join" else 0,1 if mode=="solo" else 4,false,times)
			check("Mehrtagesserie: mindestens eine vollständige Schicht",probe.completed_day)
			check("Mehrtagesserie endet nur bei Sollzahl oder echter Kündigung",probe.history.size()==times or (not probe.history.is_empty() and bool(probe.history[-1]["fired"])))
			check("Alle Abrechnungen sind hostautoritativ und rechnerisch korrekt",not probe.history.is_empty() and probe.history.all(func(x):return x.get("receipt_balance_ok",false)))
			print("SERIE: ",probe.history.size(),"/",times," vollständige Schichten; Tage ",probe.history.map(func(x):return x["day"]))
			probe.queue_free()
			finished+=1
		elif a.begins_with("nachttag="):
			var params:=a.trim_prefix("nachttag=").split(",")
			var probe=preload("res://scripts/nachtprobe.gd").new()
			add_child(probe)
			await probe.run(game,430.,int(params[0]),float(params[1]) if params.size()>1 else 1.,"solo",0,1,true)
			check("Ganze Solo-Tagesschicht tatsächlich abgeschlossen",probe.completed_day)
			probe.queue_free()
			finished+=1
		elif a.begins_with("nachtkooph=") or a.begins_with("nachtkoopj="):
			var hosting:=a.begins_with("nachtkooph=")
			var params:=a.get_slice("=",1).split(",")
			var probe=preload("res://scripts/nachtprobe.gd").new()
			add_child(probe)
			await probe.run(game,430.,int(params[0]),float(params[1]),"host" if hosting else "join",0 if hosting else int(params[2]),4,true)
			check("Ganze Vierer-Tagesschicht tatsächlich abgeschlossen",probe.completed_day)
			probe.queue_free()
			finished+=1
		elif a.begins_with("nachtprobe="):
			var params:=a.trim_prefix("nachtprobe=").split(",")
			var probe=preload("res://scripts/nachtprobe.gd").new()
			add_child(probe)
			await probe.run(game,float(params[0]),int(params[1]) if params.size()>1 else 20261224,float(params[2]) if params.size()>2 else 1.)
			probe.queue_free()
			finished+=1
		elif a == "meshbudget":
			var budget=preload("res://scripts/meshbudget.gd").new()
			add_child(budget)
			await budget.run(game)
			budget.queue_free()
			finished+=1
		elif a == "spaetquotentest":
			await _late_fare_test()
		elif a == "strategieprobe":
			await _day_strategy_test()
		elif a == "kassentest":
			await _cash_balance_test()
		elif a == "spukrundentest":
			await _ghost_round_test()
		elif a == "stimmtest":
			await _voice_gate_test()
		elif a == "rundgangtest":
			await _ride_access_test()
		elif a == "dienstwegtest":
			await _service_route_test()
		elif a.begins_with("dienstwegtest="):
			await _service_route_test(clampi(int(a.get_slice("=",1)),0,2))
		elif a.begins_with("dienstweglan="):
			await _service_route_lan(int(a.get_slice("=",1)))
		elif a == "chaostest":
			await _chaos_test()
		elif a == "gaestefluss2":
			await _guest_flow_test()
		elif a == "hangwegtest":
			await _hill_recovery_test()
		elif a == "nebenzugang":
			await _side_access_test()
		elif a == "pultfluss":
			await _panel_flow_test()
		elif a == "resultlayout":
			await _result_layout_test()
		elif a.begins_with("wertprobe="):
			await _value_probe(int(a.get_slice("=",1)))
		elif a.begins_with("sitzsync="):
			await _side_seat_sync(int(a.get_slice("=",1)))
		elif a.begins_with("ragflugnetz="):
			await _rag_flight_net(int(a.get_slice("=",1)))
		elif a.begins_with("relayprobe="):
			await _relay_probe(int(a.get_slice("=",1)))
		elif a == "reconnecthost":
			await _reconnect_host()
		elif a.begins_with("reconnectjoin="):
			await _reconnect_join(int(a.get_slice("=",1)))
		elif a == "rejoinhost":
			await _rejoin_host()
		elif a == "rejoinjoin":
			await _rejoin_join()
		elif a == "ansagertest":
			await _announcer_test()
		elif a == "ansagerhost":
			await _announcer_host()
		elif a == "ansagerjoin":
			await _announcer_join()
		elif a == "rauchtest":
			await _smoke_test()
		elif a == "rauchhost":
			await _smoke_host()
		elif a == "rauchjoin":
			await _smoke_join()
		elif a == "glueckstest":
			await _gamble_test()
		elif a == "glueckhost":
			await _gamble_host()
		elif a == "glueckjoin":
			await _gamble_join()
		elif a == "nacht-a-test":
			await _night_a_test()
		elif a == "fluss-test":
			await _flow_test()
		elif a == "politurtest":
			await _polish_test()
		elif a == "tontest":
			await _sound_test()
		elif a == "fortschrittstest":
			await _progression_test()
		elif a == "freundhost":
			await _friend_host()
		elif a == "freundjoin":
			await _friend_join()
		elif a == "eventtest":
			await _event_test()
		elif a.begins_with("notstromnetz="):
			await _emergency_net(int(a.get_slice("=",1)))
		elif a == "eventhost":
			await _event_host()
		elif a == "eventjoin":
			await _event_join()
		elif a == "gasttest":
			await _guest_test()
		elif a == "gastnethost":
			await _guest_net_host()
		elif a == "gastnetjoin":
			await _guest_net_join()
		elif a == "fahrtest":
			await _side_test()
		elif a == "reparaturtest":
			await _physical_repair_test()
		elif a == "reparaturhost":
			await _physical_repair_host()
		elif a == "reparaturjoin":
			await _physical_repair_join()
		elif a == "fahrhost":
			await _side_host_test()
		elif a == "fahrjoin":
			await _side_join_test()
		elif a == "zonentest":
			await _zone_test()
		elif a == "waldtest":
			await _forest_test()
		elif a == "looktest":
			await _looktest()
		elif a.begins_with("look-bilder="):
			await _look_shots(a.trim_prefix("look-bilder="))
		elif a == "grafiktest":
			await _grafiktest()
		elif a.begins_with("grafik-bilder="):
			await _grafik_shots(a.trim_prefix("grafik-bilder="))
		elif a == "werkstatttest":
			await _werkstatttest()
		elif a.begins_with("werkstatt-bilder="):
			await _werkstatt_shots(a.trim_prefix("werkstatt-bilder="))
		elif a.begins_with("fig-bilder="):
			await _fig_shots(a.trim_prefix("fig-bilder="))
		elif a == "parktest":
			await _parktest()
		elif a.begins_with("talbilder="):
			await _valley_shots(a.trim_prefix("talbilder="))
		elif a == "windentest":
			await _winch_test()
		elif a == "talnethost":
			await _valley_host()
		elif a == "talnetjoin":
			await _valley_join()
		elif a == "bachtest":
			await _river_test()
		elif a == "routentest":
			await _routes()
		elif a == "kurzwegtest":
			await _shortcuts_test()
		elif a == "maptest":
			await _maptest()
		elif a == "carttest":
			await _carttest()
		elif a == "servicetest":
			await _servicetest()
		elif a == "logistiktest":
			await _logistiktest()
		elif a == "logistikhost":
			await _logistikhost()
		elif a == "logistikjoin":
			await _logistikjoin()
		elif a == "cartnethost":
			await _cartnethost()
		elif a == "cartnetjoin":
			await _cartnetjoin()
		elif a == "uitest":
			await _uitest()
		elif a.begins_with("park-bilder="):
			await _park_shots(a.trim_prefix("park-bilder="))
		elif a == "autoplay":
			await _autoplay()
		elif a == "partyhost":
			await _party_host()
		elif a.begins_with("partyjoin="):
			await _party_join(int(a.trim_prefix("partyjoin=")))
		elif a == "nethost":
			await _nethost()
		elif a == "netjoin":
			await _netjoin()
		elif a.begins_with("relay="):
			finished += 1
	if finished != args().size():
		fails += 1
		print("  FEHLER Test wurde vorzeitig abgebrochen")
	print("ERGEBNIS: ", "ALLES OK" if fails == 0 else "%d FEHLER" % fails)
	await game.shutdown(0 if fails == 0 else 1)


func _relay(part: int) -> String:
	for a in args():
		if a.begins_with("relay="):
			return a.trim_prefix("relay=").get_slice(",", part)
	return ""


func check(what: String, ok: bool) -> void:
	print("  ", "ok    " if ok else "FEHLER", " ", what)
	if not ok:
		fails += 1


func wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func until(c: Callable, sec: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while not c.call():
		if Time.get_ticks_msec() - t0 > sec * 1000.0 / Engine.time_scale:
			return false
		await get_tree().physics_frame
	return true


func _view(pos: Vector3, at: Vector3) -> void:
	var p = game.me()
	var d := (at - (pos + Vector3(0, 1.62, 0))).normalized()
	p.place(pos, atan2(-d.x, -d.z))
	p.pitch = asin(d.y)
	p._cam_basis = Basis(Vector3.UP, p.yaw) * Basis(Vector3.RIGHT, p.pitch)
	p._aim_origin=pos+Vector3.UP*Player.EYE
	p.cam.global_transform=Transform3D(p._cam_basis,p._aim_origin)


## Mit Last hingehen statt springen, sonst reisst der Griff ab
func _haul(pos: Vector3, at: Vector3) -> void:
	var step: Vector3 = game.me().global_position
	while step.distance_to(pos) > 0.01:
		step = step.move_toward(pos, 0.07)
		_view(step, step + (at - pos))
		await get_tree().physics_frame
	_view(pos, at)
	await wait(0.4)


## Der Dixi-Test muss den echten Schleifweg nehmen. Ein gerader Teleportpfad
## quer durch den Drehwurm-Mast ließ früher den Griff an der Kollision abreißen.
func _haul_to_dixi(pos: Vector3, at: Vector3) -> void:
	var start: Vector3 = game.me().global_position
	var grid := AStarGrid2D.new()
	var a := Vector2i(floori(minf(start.x,pos.x))-8,floori(minf(start.z,pos.z))-8)
	var b := Vector2i(ceili(maxf(start.x,pos.x))+8,ceili(maxf(start.z,pos.z))+8)
	grid.region = Rect2i(a,b-a+Vector2i.ONE)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.7,1.3,1.7)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = 1
	var space: PhysicsDirectSpaceState3D = game.me().get_world_3d().direct_space_state
	for z in range(a.y,b.y+1):
		for x in range(a.x,b.x+1):
			query.transform = Transform3D(Basis.IDENTITY,Vector3(x,.79,z))
			if not space.intersect_shape(query,1).is_empty():
				grid.set_point_solid(Vector2i(x,z),true)
	var first := Vector2i(roundi(start.x),roundi(start.z))
	var last := Vector2i(roundi(pos.x),roundi(pos.z))
	grid.set_point_solid(first,false)
	grid.set_point_solid(last,false)
	var path := grid.get_id_path(first,last)
	check("Freier Schleifweg zum Dixi: %d Wegpunkte" % path.size(),not path.is_empty())
	for i in range(1,path.size()):
		var waypoint := Vector3(path[i].x,.05,path[i].y)
		var step: Vector3 = game.me().global_position
		var forward := (waypoint-step).normalized()
		while step.distance_to(waypoint) > .01:
			step = step.move_toward(waypoint,.026)
			_view(step,step+forward*3.0+Vector3.UP)
			await get_tree().physics_frame
	await _haul(pos,at)


## Taste kurz druecken, wie ein echter Spieler
func tap(action: String) -> void:
	Input.action_press(action)
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release(action)
	await get_tree().physics_frame


func _snap(dir: String, shot: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, shot])
	print("  Bild ", shot)


func _spin(level: int, omega: float) -> void:
	game.car.level = level
	game.car.omega = omega
	game.car.lever_tape = true


# Zusatzprüfung der Grafik-Etappe, getrennt vom unveränderten Spiel-Selbsttest.
func _oma_test() -> void:
	game.quiet = true
	game.start_solo("Figurentest")
	await wait(.5)
	var all_rigs := true
	var types := {}
	var small: Actor = game.actors[0]
	var big: Actor = small
	for a: Actor in game.actors:
		all_rigs = all_rigs and a.fig._rig != null and a.fig.ragdoll_profile().size() == 10 and a.fig._rig.get_bone_count() == 13
		types[a.fig.kind] = a
		if a.fig.figure_height*a.fig.scale.x < small.fig.figure_height*small.fig.scale.x:
			small = a
		if a.fig.ragdoll_profile()["torso"][2]*a.fig.scale.x > big.fig.ragdoll_profile()["torso"][2]*big.fig.scale.x:
			big = a
	check("26 Gäste, acht Typen, je 10 Körperknochen und drei Gesichtsknochen", all_rigs and game.actors.size()==26 and types.size()==8)
	var visual := true
	for a: Actor in types.values():
		for mi: MeshInstance3D in a.fig._model.find_children("*", "MeshInstance3D", true, false):
			visual = visual and mi.mesh.get_surface_count() <= 5 and mi.skin != null and mi.layers == 2
	check("Alle Gastmodelle: Skinning, dynamisches Licht, maximal fünf Materialflächen", visual)
	check("Aushilfe: neues Rig und eigener Spiegel-Layer", game.me()._fig.kind=="aushilfe" and game.me()._fig._rig.get_bone_count()==13 and game.me()._fig._model.find_children("*","MeshInstance3D",true,false)[0].layers==Player.LAYER_MIRROR)
	for a: Actor in types.values():
		a.home(Vector3(-46,.05,12))
		a.set_process(false)
		a.visible = true
		var f := a.fig
		for pose_id in Figure.Pose.values():
			f.pose = pose_id
			f.speed = 3.0
			await wait(.12)
			var finite := true
			for i in f._rig.get_bone_count():
				finite = finite and f._rig.get_bone_global_pose(i).is_finite()
			check("%s Pose %d" % [f.kind,pose_id],finite)
		for expr in Figure.Face.values():
			f.face = expr
			await wait(.12)
			check("%s Gesicht %d" % [f.kind,expr], f._rig.get_bone_pose_scale(f._rig_parts["mouth"]).is_finite())
		a.limp(Vector3.ZERO,false)
		a.ko = true
		await wait(.6)
		var stable := a.doll.bodies.size()==10
		for body in a.doll.bodies.values():
			stable = stable and body.global_position.is_finite() and body.global_position.distance_to(a.doll.torso.global_position) < 1.5
		check("%s Ragdoll: zehn Körper zusammenhängend" % f.kind,stable)
		a.home(Vector3(-49,.05,8))
		a.ko=false
		a.set_process(true)
		check("%s Ragdoll zurückgesetzt" % f.kind,a.doll==null and a.fig.doll==null)
	# Kleinste und breiteste Variante gezielt erneut durch K. o. / Halten / Rückkehr.
	for a: Actor in [small,big]:
		a.home(Vector3(-52,.05,3))
		a.limp(Vector3(0,0,-1),false)
		a.ko=true
		var target := Vector3(-52,.95,2)
		for j in 35:
			a.doll.pull(target)
			await get_tree().physics_frame
		check("Grenzmaß %s lässt sich ziehen" % a.fig.kind,a.centre().distance_to(target)<.6)
		a.home(Vector3(-49,.05,8))
		a.ko=false
	finished += 1


func _oma_shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir) if dir.begins_with("res://") else dir)
	game.quiet = true
	game.start_solo("Kalle")
	game.hud.set_quality(2)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	game.world.dawn = .6
	var a: Actor = game.actors[0]
	# Dieselbe Figur im echten Spiel; keine zusätzlichen Fotomodelle oder Lichtquellen.
	a.home(Vector3(-52, .05, 3), 0.0)
	game.me().lamp_on = true
	_view(Vector3(-52, .05, .7), a.global_position + Vector3(0, .92, 0))
	await wait(.7)
	await _snap(dir, "g01_oma_schlange")
	var seat := 0
	for i in 12:
		if game.car.seat_pos(i).z > game.car.seat_pos(seat).z:
			seat = i
	a.board(seat)
	game.seats[seat] = a.code()
	var pos: Vector3 = game.car.seat_pos(seat)
	_view(Vector3(pos.x, .05, pos.z + 2.7), pos + Vector3(0, .17, 0))
	await wait(.7)
	await _snap(dir, "g02_oma_sitz")
	game.seats[seat] = 0
	a.home(Vector3(-52, .05, 3), 0.0)
	a.limp(Vector3(0, .4, 0))
	a.ko = true
	await wait(.8)
	var q := a.centre()
	_view(Vector3(q.x, .05, q.z + 1.8), q)
	await wait(.5)
	await _snap(dir, "g03_oma_ragdoll")
	game.ask("req_grab", [a.code()])
	await wait(.8)
	await _snap(dir, "g04_oma_schleppen")
	finished += 1


func _grafiktest() -> void:
	game.quiet = true
	game.start_solo("Grafiktest")
	await wait(.4)
	for i in 4:
		game.hud.set_quality(i)
		await wait(.1)
		check("Grafikstufe %d unmittelbar und gespeichert" % i, game.world.graphics_quality == i and int(game.hud._cfg.get_value("grafik","stufe",-1)) == i)
		if i == 0:
			check("Niedrig ohne Volumen, AO, SSIL oder Spiegel-Viewport", not game.world.env.volumetric_fog_enabled and not game.world.env.ssao_enabled and not game.world.env.ssil_enabled and not game.world.refl_wanted)
	game.hud.set_quality(2)
	var c: Carousel = game.car
	check("12 originale Spielanker und Original-Hub", c.swings.size() == 12 and c.hub.is_equal_approx(game.world.v3(game.world.data["carousel"])))
	c._pose()
	var anchor_ok := true
	for i in 12:
		var a := c.ang + i * TAU / 12
		var expect: Vector3 = c.hub + Vector3(cos(a),0,-sin(a))*4.2 + Vector3(0,-.05,0)
		anchor_ok = anchor_ok and c.swings[i].global_position.is_equal_approx(expect)
	check("Alle Hängepunkte bei Radius 4,2 m", anchor_ok)
	c.bars = false
	await wait(.4)
	check("Bügel sichtbar offen", c._bars[0].visible and c._bars[0].rotation.x < -1.0)
	c.bars = true
	await wait(.4)
	check("Bügel mechanisch geschlossen", absf(c._bars[0].rotation.x) < .15)
	c.seat[0] = Carousel.TAPED
	c.tape_t[0] = 60.0
	c.seat[1] = Carousel.LOOSE
	c.seat[2] = Carousel.TORN
	await wait(.2)
	check("Tape sichtbar", c._tapes[0].visible)
	check("Fehlender Sitz hat gerissene Ketten", not c.swings[2].visible and c._gerissen[2].visible)
	check("Spiel-Spiegel: eigene Figur enthalten, Hand und Boden nicht", game.world.refl_cam.cull_mask & 8 != 0 and game.world.refl_cam.cull_mask & 4 == 0 and (game.world.refl_cam.cull_mask & 16) == 0)
	for j in 3:
		c.seat[j] = Carousel.OK
	finished += 1


func _zone_shots(dir:String)->void:
	DirAccess.make_dir_recursive_absolute(dir)
	game.quiet=true
	game.start_solo("Zonenkamera")
	game.hud._ui.hide()
	game.me().lamp_on=false
	game.hud.set_quality(2)
	game.time_left=game.DAY_TIME*.28
	game.world.dawn=.17
	var views:Array=[
		["01-riesenrad",Vector3(53,2.1,10),Vector3(63,5.4,4)],
		["02-wilde-hilde",Vector3(50,2.1,-43),Vector3(54,16.3,-50)],
		["03-geisterbahn",Vector3(-55,2.0,-52),Vector3(-55,4.,-63)],
		["04-buden",Vector3(-60.5,2.3,14.4),Vector3(-60.8,1.8,20.9)],
		["05-betriebshof",Vector3(-2,2.4,-24),Vector3(8,1.2,-32)],
		["06-eingang",Vector3(-49,1.9,20),Vector3(-49,2.5,27)]]
	for entry in views:
		var cam:=Camera3D.new()
		cam.fov=64
		cam.near=.07
		game.add_child(cam)
		cam.position=game.world.safe_ground(entry[1],entry[1].y)
		cam.look_at(entry[2])
		cam.current=true
		await RenderingServer.frame_post_draw
		await _snap(dir,entry[0])
		_render_metrics()
		cam.queue_free()
	finished+=1


func _buy_view(item:String)->void:
	for sp in game.world.spots:
		if sp["kind"]=="buy_"+item:
			var pos:Vector3=sp["node"].global_transform*sp["off"]
			var side:Vector3=sp["node"].global_basis.z
			_view(game.world.safe_ground(pos+side*1.25,.04),pos)
			return


func _late_fare_test()->void:
	game.quiet=true
	game.start_solo("Spätschicht")
	await wait(.25)
	check("Frühes Fahrgeld und bewiesene Teamtage unverändert",game.fare_factor(1,1)==1.25 and game.fare_factor(2,1)==1.25 and game.fare_factor(4,4)==1.)
	check("Vorher berechenbarer Solozuschlag ab drittem Tag",game.fare_factor(3,1)==1.75 and game.fare_factor(4,1)==2.2 and game.fare_factor(5,1)>game.fare_factor(4,1))
	check("Erster gemessener Solo-Tag6: neuer Tarif lässt knapp 63 Euro statt -105",roundi((1351.-30.)*2.75/2.44)+30+89-45-game.crew_quota(6,1)==63 and game.fare_factor(6,1)==2.75 and game.fare_factor(7,1)==3.)
	check("Viererteam erhält erst an Tag5 festen Fahrgeldzuschlag",game.fare_factor(5,4)==1.45 and game.side_fare_factor(5,4)==1.45 and game.side_fare_factor(4,4)==1. and game.side_fare_factor(5,1)==1.)
	check("Gemessenes Solo-Tag3-Geld wäre mit neuem Faktor knapp über Ziel",roundi(640.*1.75/1.25)+264-36-game.crew_quota(3,1)==24)
	check("Gemessene Tag5-Kasse würde bei gleichem Fahrgeldtempo Ziel übersteigen",roundi((1888.-30.)*1.45/1.40)+30+75+75-42-game.crew_quota(5,4)==62)
	check("Zwei-/Dreiercrew vor Tag3 weiterhin regulärer Tarif",game.fare_factor(2,2)==1. and game.fare_factor(2,3)==1.)
	check("Gemessene Zweier-Tag3-Kasse liegt mit kleinem Crewzuschlag 66 Euro über Ziel",roundi((725.-30.)*1.55)+30+145+75-36-game.crew_quota(3,2)==66)
	check("Gemessene Dreier-Tag3-Kasse liegt mit kleinem Crewzuschlag 79 Euro über Ziel",roundi((945.-30.)*1.25)+30+116+75-36-game.crew_quota(3,3)==79)
	var earned:Array[float]=[]
	var a:Actor=game.actors[0]
	for pair in [[2,1],[3,1],[4,1],[4,4],[5,4],[3,2],[3,3],[6,1]]:
		game.day=int(pair[0]);game.crew_peak=int(pair[1])
		game.car.reset()
		game.car.level=2
		game.car.omega=game.car.SPEEDS[2]
		game.car.bars=true
		a.arrive(game.car.seat_pos(4))
		game.seats[4]=a.code()
		a.board(4)
		a.pot=0.;a.ridden=0.;a.ko=false
		game.car.tick(.5)
		earned.append(a.pot)
	check("Tatsächliche Fahrt zahlt Solozuschlag ab Tag3/Tag4",earned[0]>0. and absf(earned[1]/earned[0]-1.75/1.25)<.01 and absf(earned[2]/earned[0]-2.2/1.25)<.01)
	check("Gleiche Fahrt im Team an Tag4 unverändert, Tag5 höher",earned[3]>0. and absf(earned[2]/earned[3]-2.2)<.01 and absf(earned[4]/earned[3]-1.45)<.01)
	check("Tatsächliche Fahrt: Zweier/Dreier ab Tag3 angepasster Tarif",earned[3]>0. and absf(earned[5]/earned[3]-1.55)<.01 and absf(earned[6]/earned[3]-1.25)<.01)
	check("Solo-Tag6: echte besetzte Fahrt mit 2.75, frühere Faktoren erhalten",earned[3]>0. and absf(earned[7]/earned[3]-2.75)<.01)
	var side_earned:Array[float]=[]
	for pair in [[4,4],[5,4],[3,2],[3,3]]:
		game.day=pair[0];game.crew_peak=pair[1]
		game.side.reset()
		game.side._board_guest(0);game.side._board_guest(0)
		game.side.states[0]["level"]=1
		game.side.tick(.5)
		side_earned.append(float(game.side.states[0]["cycle"]))
	check("Tatsächliche Nebenfahrt sammelt später gleichen Teamzuschlag",side_earned[0]>0. and absf(side_earned[1]/side_earned[0]-1.45)<.01)
	check("Tatsächliche Nebenfahrt: gleicher Zweier-/Dreier-Tarif",side_earned[0]>0. and absf(side_earned[2]/side_earned[0]-1.55)<.01 and absf(side_earned[3]/side_earned[0]-1.25)<.01)
	finished+=1


func _day_strategy_test()->void:
	game.quiet=true
	game.start_solo("Strategieprobe")
	await wait(.25)
	var probe=preload("res://scripts/nachtprobe.gd").new()
	add_child(probe)
	probe.game=game
	probe.plan=1
	probe.duration=30.
	probe.running=true
	for day in [1,2,3,4]:
		game.day=day
		var roles:=[]
		for role in [1,2,3]:
			probe.role=role
			roles.append(probe.planned_ride())
		check("Plan Tag %d verteilt alle drei Fahrgeschäfte und Lieferziel"%day,roles[0]==[2,1,0][(day-1)%3] and roles.has(0) and roles.has(1) and roles.has(2))
	# Separate unit fixture: prove the automatic player actually approaches
	# and uses the existing shop. Real multi-day runs never seed this money.
	game.day=2
	game.money=200
	_buy_view("fett")
	await wait(.25)
	var bought:bool=await probe.buy_existing_upgrade("fett")
	check("Strategieprobe nutzt echten Schmierfett-Kauf und bezahlt exakt 140",bought and game.up.get("fett",false) and game.money==60)
	check("Strategieprobe kauft keine nicht bezahlbare Erweiterung",not await probe.buy_existing_upgrade("gurte") and not game.up.get("gurte",false) and game.money==60)
	probe.running=false
	probe.queue_free()
	finished+=1


func _cash_balance_test()->void:
	game.quiet=true
	game.start_solo("Kassenprobe")
	await wait(.2)
	check("Tag-1-Quoten aller vier Teamgrößen unverändert",[game.crew_quota(1,1),game.crew_quota(1,2),game.crew_quota(1,3),game.crew_quota(1,4)]==[300,400,550,650])
	check("Solo Tag 2 unverändert, Teamziel additiv erhöht",game.crew_quota(2,1)==700 and game.crew_quota(2,4)==1100)
	check("Tag 3: knapp machbares Soloziel, bisherige Teamziele erhalten",[game.crew_quota(3,1),game.crew_quota(3,2),game.crew_quota(3,3),game.crew_quota(3,4)]==[1100,1225,1250,1275])
	check("Gemessenes Solo-Tag-3-Geld liegt knapp 10 Euro über neuem Ziel",1110-game.crew_quota(3,1)==10)
	check("Tag 4: moderat steigende Werte je Teamgröße",[game.crew_quota(4,1),game.crew_quota(4,2),game.crew_quota(4,3),game.crew_quota(4,4)]==[1200,1450,1650,1850])
	check("Gemessene echte Vierer-Tag-4-Kasse läge 96 Euro über neuer Quote",1946-game.crew_quota(4,4)==96)
	check("Gemessenes Tag-3-Teamgeld liegt nur 18 Euro über neuer Quote",1293-game.crew_quota(3,4)==18)
	game.earned=500
	game.money=500
	game._end_day()
	check("Echter Tagesabschluss bildet Rücklage",game.money==200 and not game.fired)
	game.new_day()
	check("Tag 2 übernimmt Kasse getrennt von Einnahmen",game.opening_cash==200 and game.earned==0 and game.money==200)
	game.earned=800
	game.money+=800
	game._end_day()
	var sum:=0
	for row in game.last_result["lines"]:
		if row[1]!=null:sum+=int(row[1])
	check("Rücklage vom Vortag auf Tageskasse ausgewiesen",game.last_result["lines"][0]==["Rücklage vom Vortag",200])
	check("Alle Geldzeilen ergeben exakt gemeinsame Restkasse",sum==game.money and game.money==300)
	game.new_day()
	game.side.states[0]["total"]=167
	game.side.states[1]["total"]=115
	game.side.states[2]["total"]=153
	game.earned=931
	game.money+=931
	game._end_day()
	var lines:Array=game.last_result["lines"]
	var separate:=0
	var whole:=0
	for row in lines:
		if row[1]==null:continue
		whole+=int(row[1])
		if row[0] in ["Fahrgeld Riesenrad","Fahrgeld Wilde Hilde","Fahrgeld Geisterbahn"]:separate+=int(row[1])
	check("Drei Fahrgeschäfte getrennt und exakt in Abrechnung",separate==435 and lines.has(["Fahrgeld Drehwurm",496]))
	check("Mehr Abrechnungszeilen ändern gemeinsame Kasse nicht",whole==game.money)
	finished+=1

func _ghost_round_test()->void:
	# Use the actual ride simulation, actual guest boarding and payment at
	# the station, rather than injecting a nearly completed cycle.
	Engine.time_scale=4.
	Engine.physics_ticks_per_second=240
	Engine.max_physics_steps_per_frame=32
	for level in [1,2,3]:
		game.quiet=true
		game.start_solo("Spukrundentest")
		await wait(.25)
		_side_view(2)
		await wait(.15)
		for j in level:game.ask("req_side_control",[2,1])
		var state:Dictionary=game.side.states[2]
		await until(func()->bool:return int(state["total"])>0 or bool(state["fault"]),100.)
		if level<=2:
			check("Spuk Stufe %d verdient echten Fahrpreis vor erster Sicherungspanne (%d €)"%[level,state["total"]],state["total"]>=35 and not state["fault"])
		else:
			check("Spuk Stufe 3 bleibt riskant und wirft reale Gäste hinaus",state["fault"] and game.actors.any(func(a):return a.state==Actor.RAG))
	# Grease is an existing upgrade; with it even level 3 can complete
	# one real lap before the next maintenance stop.
	game.quiet=true
	game.start_solo("Spuk mit Schmierfett")
	await wait(.2)
	game.up["fett"]=true
	_side_view(2)
	await wait(.15)
	for j in 3:game.ask("req_side_control",[2,1])
	var upgraded:Dictionary=game.side.states[2]
	await until(func()->bool:return int(upgraded["total"])>0 or bool(upgraded["fault"]),60.)
	check("Schmierfett ermöglicht eine volle schnelle Spukrunde",upgraded["total"]>=35 and not upgraded["fault"])
	Engine.time_scale=1.
	Engine.physics_ticks_per_second=60
	Engine.max_physics_steps_per_frame=8
	finished+=1

func _voice_gate_test()->void:
	game.quiet=true
	game.start_solo("Sprachprobe")
	await wait(.2)
	var voice=game.voice
	voice.mode=voice.Mode.PUSH
	check("Solo aktiviert Mikrofon nie",not voice._want_mic())
	# Simulate the lobby-size predicate without letting the audio process
	# run or touching real microphone hardware.
	var prior:Dictionary=game.names.duplicate()
	game.names[99]="Sprachtest"
	check("Push-to-talk bleibt ohne V aus",not voice._want_mic())
	Input.action_press("talk")
	check("Push-to-talk mit V aktiviert",voice._want_mic())
	Input.action_release("talk")
	check("V loslassen schaltet Mikrofon aus",not voice._want_mic())
	voice.mode=voice.Mode.OPEN
	check("Offener Sprachmodus ausdrücklich aktiviert",voice._want_mic())
	voice.mode=voice.Mode.OFF
	check("Mikrofon aus bleibt aus",not voice._want_mic())
	game.names=prior
	voice.mode=voice.Mode.PUSH
	var fig=game.me()._fig
	var mouth:int=fig._rig_parts["mouth"]
	fig.face=Figure.Face.NORMAL
	fig.scream=false
	fig.voice_amount=1.
	fig._animate_face(.1)
	check("Stimmpegel öffnet Mund am echten Rig",fig._rig.get_bone_pose_scale(mouth).y>.9)
	fig.voice_amount=0.
	fig._animate_face(.1)
	check("Mund schließt sich wieder",fig._rig.get_bone_pose_scale(mouth).y<.5)
	fig.face=Figure.Face.KO
	fig.voice_amount=1.
	fig._animate_face(.1)
	check("K.o.-Gesicht bleibt unabhängig vom Sprachpegel",fig._rig.get_bone_pose_scale(mouth).y<.4)
	finished+=1

func _ride_access_test()->void:
	game.quiet=true
	game.start_solo("Rundgang")
	await wait(.2)
	var pivot:Vector3=game.car.hub
	pivot.y=.05
	var blocked:Array=[]
	for i in 24:
		var factor:=float(i)*TAU/24.
		var dir:=Vector3(cos(factor),0,sin(factor))
		var hits:=_path_hits(pivot+dir*7.0,pivot+dir*4.85)
		if hits>0:blocked.append([i,hits])
	check("Alle 24 Radialzugänge zu den Schaukeln frei: "+str(blocked),blocked.is_empty())
	var old_pos:Vector3=Vector3(-51.5,.05,-14.)
	var new_pos:Vector3=Vector3(-58.,.05,-17.)
	check("Alte Bankstelle ist frei",_path_hits(old_pos,old_pos+Vector3(.1,0,0))==0)
	check("Bank am neuen Ruheplatz hat weiterhin Kollision",_path_hits(new_pos,new_pos+Vector3(.1,0,0))>0)
	var probe=preload("res://scripts/nachtprobe.gd").new()
	add_child(probe)
	probe.game=game
	probe.duration=40.
	probe.running=true
	await get_tree().physics_frame
	var nav:AStarGrid2D=probe.grid_for(Vector3(-52,0,1.5),Vector3(-52,0,-15.5))
	check("Probe erkennt Pult als Hindernis statt begehbares Dach",nav.is_point_solid(Vector2i(-52,-1)))
	check("Probe verwendet freigewordenen Sitzrundgang",not nav.is_point_solid(Vector2i(-52,-14)))
	var reached:bool=await probe.approach(Vector3(-52,0,-15.5),1.2)
	check("Spieler erreicht die Rückseite über echten Fußweg",reached and game.me().position.distance_to(Vector3(-52,0,-15.5))<1.8)
	probe.running=false
	probe.queue_free()
	# Park next to the fixed main panel. The former left exit point is
	# demonstrably inside its collision body; the host picks a free exit.
	var parked=game.carts[2]
	parked.position=Vector3(-50.5,.05,-1.1)
	parked.heading=0.
	parked.rotation.y=0.
	await wait(.2)
	var raw:=Vector3(-51.85,.08,-.9)
	check("Alter Ausstieg neben Pult kollidiert tatsächlich",_path_hits(raw,raw+Vector3(.1,0,0))>0)
	parked.driver=1
	game.push()
	await wait(.3)
	game.ask("req_cart_leave",[])
	await wait(.3)
	var exit_here:Vector3=game.me().position
	check("Host setzt beim Ausstieg auf freie Fahrzeugseite",parked.driver==0 and game.me().state==Player.WALK and _path_hits(exit_here,exit_here+Vector3(.1,0,0))==0)
	finished+=1

func _service_route_test(job:=0)->void:
	game.quiet=true
	game.start_solo("Dienstweg")
	# Select one of the normal daily job destinations. Actual delivery
	# still has to be played from the main square, with zero injected cash.
	game.day=job+1
	game._start_service()
	check("Dienstweg startet mit echtem Auftrag: "+game.SERVICE_NAMES[job],game.job==job and game.money==0)
	await wait(.2)
	Engine.time_scale=2.
	Engine.physics_ticks_per_second=120
	Engine.max_physics_steps_per_frame=16
	var probe=preload("res://scripts/nachtprobe.gd").new()
	add_child(probe)
	probe.game=game
	probe.duration=190.
	probe.running=true
	var cart=await probe._cart_to_depot()
	check("Dienstcart tatsächlich vom Hauptplatz zum Hof gefahren",cart!=null)
	if cart:
		var crate=game.service_crate()
		var reached:bool=await probe.approach(crate.global_position,1.4)
		check("Nach Aussteigen Servicekiste zu Fuß erreichbar",reached and game.me().position.distance_to(crate.global_position)<2.)
		if reached:
			var delivered:bool=await probe._service_delivery(cart)
			check("Echte Fahr-/Tragstrecke liefert Servicekiste für 75 € an "+game.SERVICE_NAMES[job],delivered and game.service_paid==75 and game.job==(job+1)%3)
			check("Beladener Cart bewältigt auch die zweite Lieferstrecke",int(probe.actions.get("Cart-Strecke geschafft",0))>=2)
	print("  DIENSTWEG Aktionen ",probe.actions," Schwächen ",probe.trouble)
	probe.running=false
	probe.queue_free()
	Engine.time_scale=1.
	Engine.physics_ticks_per_second=60
	Engine.max_physics_steps_per_frame=8
	finished+=1

func _service_route_lan(slot:int)->void:
	game.quiet=true
	if slot==0:
		game.start_host("Lieferweg Host")
		game.day=2
		game._start_service()
		game.push()
		await until(func()->bool:return game.names.size()==2,45)
		check("Lieferweg LAN: Gast verbunden und Hilde-Auftrag aktiv",game.names.size()==2 and game.job==1)
		await until(func()->bool:return game.service_paid==75,180.)
		check("Host bezahlt tatsächliche Hilde-Lieferung",game.service_paid==75 and game.job==2)
		await until(func()->bool:return game.names.size()==1,12.)
		check("Gast beendet vollständigen Lieferweg",game.names.size()==1 and game.service_paid==75)
	else:
		game.start_join("Lieferweg Gast","127.0.0.1")
		await until(func()->bool:return game.me()!=null and game.job==1,45)
		var probe=preload("res://scripts/nachtprobe.gd").new()
		add_child(probe)
		probe.game=game
		probe.duration=180.
		probe.running=true
		var cart=await probe._cart_to_depot()
		check("Client fährt tatsächlich zum Betriebshof",cart!=null)
		if cart:
			var delivered:bool=await probe._service_delivery(cart)
			check("Client fährt mit Ladung und reicht am echten Hilde-Ziel ein",delivered and game.service_paid==75 and game.job==2)
			check("Beide Cart-Abschnitte und freie Hände nach Lieferung",probe.actions.get("Cart-Strecke geschafft",0)>=2 and game.held(game.me().id)==0)
		print("  HILDE LAN Lieferweg ",probe.actions," Schwächen ",probe.trouble)
		probe.running=false
		probe.queue_free()
		await wait(.7)
	finished+=1


func _chaos_test()->void:
	game.quiet=true
	game.start_solo("Kirmeschaos")
	await wait(.2)
	var p:Player=game.me()
	var at:=Vector3(-50,.05,12.)
	_view(at,at+Vector3.UP)
	var a:Actor=game.actors[0]
	a.arrive(at+Vector3(.3,0,0))
	a.state=Actor.ANGRY
	game._angry(a,.02)
	check("Wütender Gast darf weiterhin umschubsen",p.state==Player.RAG and game.guest_shove_cd.has(1))
	_view(at,at+Vector3.UP)
	var b:Actor=game.actors[1]
	b.arrive(at+Vector3(.25,0,0))
	b.state=Actor.ANGRY
	game._angry(b,.02)
	check("Unmittelbarer zweiter Gast verursacht keinen Knockdown-Stau",p.state==Player.WALK and b.state==Actor.LEAVE)
	game._guests_tick(11.)
	var c:Actor=game.actors[2]
	c.arrive(at+Vector3(.25,0,0))
	c.state=Actor.ANGRY
	game._angry(c,.02)
	check("Nach kurzer Erholung sind Gastschubser wieder möglich",p.state==Player.RAG)
	check("TÜV ohne offene Gäste wird als optional erklärt",game.events.hint(1).contains("Keine") and game.events.hint(1).contains("25"))
	var probe=preload("res://scripts/nachtprobe.gd")
	check("Spielprobe wartet bei voller Schlange auf mehrere Gäste",not probe.ready_to_start(1,14,30.,180.) and probe.ready_to_start(8,12,22.,180.))
	check("Spielprobe kann in letzter Minute auch kleine Fahrt machen",probe.ready_to_start(1,14,5.,30.))
	game.quiet=false
	game.day=1
	game.crew_peak=1
	var waiting:Actor=game.actors[3]
	waiting.arrive(Vector3(-45.6,.05,1.))
	waiting.wait=game.PATIENCE*float(waiting.persona()["patience"])*1.1
	game._line.append(waiting.idx)
	game._spawn_t=100.
	game._guests_tick(.02)
	check("Erster Solotag gibt Wartenden etwas mehr Geduld",waiting.state==Actor.QUEUE)
	game.day=2
	game._guests_tick(.02)
	check("Spätere Tage behalten normale Gast-Pannen",waiting.state==Actor.ANGRY)
	game.quiet=true
	var cart=game.carts[0]
	check("Dienstcart steht in Fahrtrichtung zur ersten Ausfahrt",(-Basis(Vector3.UP,cart.heading).z).dot(Vector3.FORWARD)>.8)
	_view(game.world.safe_ground(cart.global_position+Vector3(0,0,-1.69),.05),cart.global_position+Vector3.UP*.85)
	await wait(.2)
	var pilot=preload("res://scripts/nachtprobe.gd").new()
	add_child(pilot)
	pilot.game=game;pilot.running=true;pilot.duration=20.
	check("Cart vom tatsächlich erreichbaren Fahrzeugrand besteigbar",await pilot.take_cart(cart))
	pilot.running=false
	pilot.queue_free()
	finished+=1


func _path_hits(start:Vector3,finish:Vector3)->int:
	var shape:=CapsuleShape3D.new()
	shape.radius=.30
	shape.height=1.48
	var q:=PhysicsShapeQueryParameters3D.new()
	q.shape=shape
	q.collision_mask=1
	var space:PhysicsDirectSpaceState3D=game.me().get_world_3d().direct_space_state
	var hits:=0
	var steps:=ceili(start.distance_to(finish)*2.)
	for i in range(steps+1):
		var pos:=start.lerp(finish,float(i)/steps)
		pos=game.world.safe_ground(pos,.88)
		q.transform=Transform3D(Basis.IDENTITY,pos)
		if not space.intersect_shape(q,1).is_empty():hits+=1
	return hits

func _guest_flow_test()->void:
	game.quiet=false
	game.start_solo("Gastfluss")
	game.events.triggered=8 # Isolate normal guest flow from random interruptions.
	await wait(.2)
	var old_hits:=_path_hits(Vector3(-45.3,.05,24.),game._slot(0))
	var new_hits:=_path_hits(game.DOOR,game._slot(0))
	check("Alte Eingangs-Spur tatsächlich durch Bank blockiert (%d)"%old_hits,old_hits>0)
	check("Neue Eingangs-Spur frei (%d)"%new_hits,new_hits==0)
	Engine.time_scale=3.
	Engine.physics_ticks_per_second=180
	Engine.max_physics_steps_per_frame=32
	await wait(42.)
	var first:=_riders()
	check("Normale Schlange besetzt mindestens acht Sitze (%d)"%first,first>=8)
	for a in game.actors:
		if a.state==Actor.RIDE:a.paid=true
	game.board_next()
	await wait(42.)
	var second:=_riders()
	check("Nach Ausstieg kommen wieder mindestens sechs Gäste (%d)"%second,second>=6)
	var counts:Dictionary={}
	for a in game.actors:counts[a.state]=int(counts.get(a.state,0))+1
	print("  GASTFLUSS Zustände ",counts)
	Engine.time_scale=1.
	Engine.physics_ticks_per_second=60
	Engine.max_physics_steps_per_frame=8
	game.quiet=true
	var a:Actor=game.actors[0]
	game._line.erase(a.idx)
	a.arrive(Vector3(-40,.05,-2.))
	a.state=Actor.BOARD
	a.link=0
	a.t=13.1
	game.seats[0]=0
	game.car.level=0
	game.car.omega=0.
	game.car.bars=false
	game._guests_tick(.03)
	check("Festhängender Boarding-Gast wird neu eingeordnet",a.state==Actor.QUEUE and game._line.has(a.idx))
	game._line.erase(a.idx)
	a.home(Vector3(-40,.05,-2.),0.,Actor.LEAVE)
	a.t=29.
	_view(Vector3(-65,.05,11.),Vector3(-65,1.2,0))
	game._guests_tick(.03)
	check("Abseits der Aushilfe verklemmte Abreisende blockieren Pool nicht dauerhaft",a.state==Actor.HIDDEN)
	var source:Actor=game.actors[1]
	var mirror:Actor=game.actors[2]
	source.arrive(Vector3(-52,.05,-4.))
	source.board(1)
	source.paid=true
	var packet:=PackedFloat32Array()
	source.pack(packet)
	mirror.unpack(packet,0)
	check("Bezahlter Sitzstatus im echten Netzwerkpaket enthalten",mirror.paid and not mirror.ko and mirror.state==Actor.RIDE)
	finished+=1

func _hill_recovery_test()->void:
	game.quiet=true
	game.start_solo("Hangwegprobe")
	await wait(.25)
	var probe=preload("res://scripts/nachtprobe.gd").new()
	add_child(probe)
	probe.game=game;probe.duration=140.;probe.running=true
	Engine.time_scale=2.;Engine.physics_ticks_per_second=120;Engine.max_physics_steps_per_frame=16
	var start=game.world.safe_ground(Vector3(22.29939,0,-56.00542),.05)
	_view(start,Vector3(41.3,13.2,-50.8))
	await wait(.2)
	var reached:bool=await probe.approach(Vector3(41.3,12,-50.8),.75)
	print("  Hangweg Ende ",game.me().position," Fehler ",probe.trouble)
	check("Echter Fußweg um E10 Steilabbruch erreicht Rampenansatz",reached and Vector2(game.me().position.x-41.3,game.me().position.z+50.8).length()<1.5)
	if reached:
		var station:bool=await probe._side_target("side_control",1)
		check("Vom Hang tatsächlich bis ans Hochbahn-Pult gelaufen",station and game.me().position.y>12.9)
	# Parked cart on the depot lane: the walker may choose the sidewalk,
	# but must not stop permanently waiting behind the vehicle.
	var cart=game.carts[1]
	cart.reset();cart.global_position=game.world.safe_ground(Vector3(7,0,-32),.05)
	_view(game.world.safe_ground(Vector3(9.338,0,-32.024),.05),Vector3(4.1875,1.5,-32))
	await wait(.25)
	probe._nav=null
	var goal:=Vector3(4.1875,.05,-32)
	var direct:bool=await probe._walk_segment(goal,.8)
	var bypassed:bool=direct or await probe.approach(goal,.8)
	check("Abgestellter Cart am Hof kann zu Fuß umgangen werden",bypassed and Vector2(game.me().position.x-goal.x,game.me().position.z-goal.z).length()<1.3)
	probe.running=false;probe.release();probe.queue_free()
	Engine.time_scale=1.;Engine.physics_ticks_per_second=60;Engine.max_physics_steps_per_frame=8
	finished+=1


func _side_access_test()->void:
	game.quiet=true
	game.start_solo("Nebenwege")
	var probe=preload("res://scripts/nachtprobe.gd").new()
	add_child(probe)
	probe.game=game
	probe.duration=120.
	probe.running=true
	Engine.time_scale=2.
	Engine.physics_ticks_per_second=120
	Engine.max_physics_steps_per_frame=16
	_view(Vector3(41.8,12.05,-50.8),Vector3(46,13.2,-50.8))
	await wait(.2)
	var coaster:bool=await probe._side_target("side_control",1)
	print("  HILDE ZUGANG ",coaster," Position ",game.me().global_position," Ziel ",game.me().find_target()," Fehler ",probe.trouble)
	check("Echter Aufstieg über Hilde-Rampe bis zum Pult",coaster and game.me().global_position.y>12.9)
	if coaster:
		await probe.tap("use")
		check("Achterbahn vom gelaufenen Rampenzugang steuerbar",game.side.states[1]["level"]==1)
		game.side.fail(1,false)
		check("Kettenteil erscheint auf statt unter der Plattform",game.side.part(1).global_position.y>13.3)
		check("Pult nennt echtes fehlendes Kettenteil statt falschem E",game.side.control_hint(1,1).contains("Kettenteil holen") and not game.side.control_hint(1,1).contains("[E]"))
		check("Wartung ohne Kette zeigt tatsächliche Entfernung",game.side.repair_hint(1,1,true).contains(" m"))
	for edge in [-.65,.65]:
		var base:=Vector3(41.3,12.05,-50.8+edge)
		_view(base,Vector3(46.8,13.2,-50.8))
		await wait(.25)
		var reached:bool=await probe._side_target("side_repair",1)
		print("  HILDE RAMPE Seite ",edge," erreicht ",reached," Pos ",game.me().position," Fehler ",probe.trouble)
		check("Hilde-Rampe vom seitlichen Ansatz %.2f bis Wartungsstation begehbar"%edge,reached and game.me().global_position.y>12.9)
	# Actual repeated E12–E15 blocking position under the north side.
	_view(Vector3(43.90,12.05,-49.50),Vector3(41.3,13.2,-50.8))
	await wait(.25)
	probe._nav=null
	var before:int=int(probe.trouble.get("Weg Hindernis/Timeout",0))+int(probe.trouble.get("Rampenabschnitt blockiert",0))
	var recovered:bool=await probe._side_target("side_repair",1)
	var after:int=int(probe.trouble.get("Weg Hindernis/Timeout",0))+int(probe.trouble.get("Rampenabschnitt blockiert",0))
	check("Von echter Hilde-Blockade seitlich um Rampenkante statt dagegen gelaufen",recovered and after==before and int(probe.actions.get("Um Rampenkante gelaufen",0))>0)
	_view(Vector3(48.5,12.05,-48.35),Vector3(41.3,13.2,-50.8))
	await wait(.25)
	probe._nav=null
	var ground:Vector3=game.me().global_position
	var entrance:=Vector3(41.3,12.,-50.8)
	var search:AStarGrid2D=probe.grid_for(ground,entrance)
	check("Grundweg berücksichtigt Rampenhöhe schon vor dem ersten Seitenkontakt",search.is_point_solid(Vector2i(44,-50)))
	var initial:int=int(probe.trouble.get("Weg Hindernis/Timeout",0))+int(probe.trouble.get("Rampenabschnitt blockiert",0))
	var actual:bool=await probe._side_target("side_repair",1)
	var finish_count:int=int(probe.trouble.get("Weg Hindernis/Timeout",0))+int(probe.trouble.get("Rampenabschnitt blockiert",0))
	check("Vom östlichen Anlauf tatsächlich ohne seitliches Hängen zur Wartung",actual and initial==finish_count)
	_view(game.world.safe_ground(Vector3(-43.,0,-62.25),.05),Vector3(-43.,3.,-70.))
	await wait(.2)
	var ghost:bool=await probe._side_target("side_control",2)
	check("Geisterbahn-Pult seitlich zu Fuß erreichbar",ghost)
	if ghost:
		await probe.tap("use")
		check("Geisterbahn nach tatsächlichem Zugang steuerbar",game.side.states[2]["level"]==1)
	probe.running=false
	probe.release()
	probe.queue_free()
	Engine.time_scale=1.
	Engine.physics_ticks_per_second=60
	Engine.max_physics_steps_per_frame=8
	finished+=1

func _panel_flow_test()->void:
	game.quiet=true
	game.start_solo("Pult")
	await wait(.2)
	var bar:Dictionary={}
	for sp in game.world.spots:
		if sp["kind"]=="bars":bar=sp;break
	var at:Vector3=bar["node"].global_transform*bar["off"]
	_view(Vector3(-52,.05,.12),at+Vector3(.09,0,0))
	await wait(.25)
	check("Bügelschalter mit leichter Zielabweichung zuverlässig",game.me().find_target().get("kind","")=="bars")
	var old_omega:float=game.car.omega
	game.car.omega=.5
	game.world.add_spot("swing",0,bar["node"],bar["off"]+Vector3(.09,0,0),1.1,4.6)
	check("Exakt anvisiertes Pult schlägt überlappende bewegte Schaukel",game.me().find_target().get("kind","")=="bars")
	game.world.spots.pop_back()
	game.car.omega=old_omega
	# The stance that failed an actual E06 day, at the edge of the
	# platform. Look directly at the same switch, then shake the render.
	var p:Player=game.me()
	_view(Vector3(-53.25671,.381682,1.092991),at)
	await wait(.25)
	check("Bügel auch vom linken Rand der Pultplattform erreichbar",p.find_target().get("kind","")=="bars")
	var stored:=p.cam.global_transform
	p.cam.global_transform=Transform3D(stored.basis*Basis(Vector3.RIGHT,.16),stored.origin+Vector3(.1,.05,0))
	check("Kamerawackler verliert den fest anvisierten Schalter nicht",p.find_target().get("kind","")=="bars")
	p.cam.global_transform=stored
	# Real stable-floor viewpoint from a missed E09 switch. Turn from the
	# opposite direction with the same mouse-input path the player uses.
	var stance:=Vector3(-51.93025,.000888,1.111158)
	_view(stance,stance+Vector3(0,Player.EYE,3.))
	await wait(.12)
	var look_dir:Vector3=at-p.cam.global_position
	var wanted_yaw:=atan2(-look_dir.x,-look_dir.z)
	var wanted_pitch:=atan2(look_dir.y,Vector2(look_dir.x,look_dir.z).length())
	p.look(Vector2(wrapf(p.yaw-wanted_yaw,-PI,PI),p.pitch-wanted_pitch)/(.0024*maxf(game.hud.sensitivity,.01)))
	await get_tree().process_frame
	await get_tree().process_frame
	var deviation:float=rad_to_deg(acos(clampf((-p._cam_basis.z).dot((at-p._aim_origin).normalized()),-1.,1.)))
	print("  WALK Blickabweichung nach Mausbewegung ",deviation," Grad")
	check("Pult folgt Mausblick im Gehen ohne verzögerten Zielfehler",deviation<5. and p.find_target().get("kind","")=="bars")
	var lever_at:=Vector3.ZERO
	for sp in game.world.spots:
		if sp["kind"]=="lever":lever_at=sp["node"].global_transform*sp["off"];break
	_view(Vector3(-51.76034,.582308,1.640525),lever_at)
	check("Tempohebel auch vom erhöhten Rand des Pultplatzes erreichbar",p.find_target().get("kind","")=="lever")
	game.car.seat[0]=Carousel.LOOSE
	_view(game.car.seat_foot(0),game.car.seat_pos(0))
	await wait(.18)
	Input.action_press("use")
	await wait(.18)
	var before:float=p.yaw
	p.look(Vector2(15.,10.))
	p.look(Vector2(10.,15.))
	await wait(.2)
	check("Kreisbewegung hält Reparaturblick am echten Sitz",p._repair_key==0 and absf(p.yaw-before)<.001 and p.target.get("kind")=="fix")
	_view(Vector3(-45,.05,9.),Vector3(-45,1.5,12.))
	await wait(.35)
	Input.action_release("use")
	await wait(.12)
	check("Distanz beendet Reparatur, keine Fernreparatur",p._repair_key<0 and not game.repair.has_session(p.id,0) and game.car.seat[0]==Carousel.LOOSE)
	finished+=1

func _result_layout_test()->void:
	game.quiet=true
	game.start_solo("Abrechnung")
	var lines:Array=[]
	for i in 12:lines.append(["Eine ziemlich lange Abrechnungszeile Nr. %d"%i,123])
	for i in 3:lines.append(["SPIELSÜCHTIGER DES TAGES: Aushilfe-mit-langem-Namen (%d)"%i,null])
	game.hud.show_result("LÄUFT DOCH!",lines,200,true,1)
	await wait(.25)
	var r:Control=game.hud._result
	var panel:Control=r.get_child(1)
	var viewport_size:=get_viewport().get_visible_rect().size
	var area:Rect2=panel.get_global_rect()
	check("Abrechnung mit 15 Zeilen bleibt vollständig im 720p-Rahmen",area.position.x>=0 and area.position.y>=0 and area.end.x<=viewport_size.x+1 and area.end.y<=viewport_size.y+1)
	var scroll:ScrollContainer=r.find_child("AbrechnungZeilen",true,false)
	check("Lange Abrechnung passt oder scrollt getrennt von den Aktionsknöpfen",scroll!=null and (scroll.get_child(0).get_combined_minimum_size().y<=scroll.size.y+1. or scroll.get_v_scroll_bar().visible))
	check("Keine alten HUD- oder Menütexte hinter Abrechnung",not game.hud._menu.visible and not game.hud._cam_ui.visible)
	var buttons:=r.find_children("*","Button",true,false)
	var visible:=true
	for b in buttons:
		var rect:Rect2=b.get_global_rect()
		visible=visible and rect.end.y<=viewport_size.y and rect.position.y>=0
	check("Nächster Tag und Menü bleiben direkt erreichbar",buttons.size()==2 and visible)
	finished+=1

func _value_probe(slot:int)->void:
	game.quiet=true
	if slot==0:
		game.start_host("Wertprobe Host")
		await until(func()->bool:return game.names.size()==2,40)
		check("Wertprobe: Client verbunden",game.names.size()==2)
		if game.names.size()!=2:finished+=1;return
		var id:int=game.names.keys()[-1]
		await until(func()->bool:return game.held(id)==game.props[0].code() and game.bucket_full,20)
		check("Wertprobe: echte Clientanfrage hat vollen Eimer",game.held(id)==game.props[0].code() and game.bucket_full)
		await wait(2.)
		var remote:Player=game.players.get(id)
		print("  Abgewiesene Bewegungswerte je Art ",game.rejected_motion_kinds)
		check("Host hat jede der drei tatsächlich empfangenen ungültigen Bewegungsarten abgewiesen",game.rejected_motion_samples>=3 and game.rejected_motion_kinds[0]>0 and game.rejected_motion_kinds[1]>0 and game.rejected_motion_kinds[2]>0)
		check("Host-Transform trotz ungültiger Bewegung endlich und begrenzt",remote!=null and remote.global_position.is_finite() and remote.global_position.length()<150. and remote._net_quat.is_finite())
		check("Ungültiger Eimerwurf leert Eimer nicht oder löst Griff",game.bucket_full and game.held(id)==game.props[0].code())
		await until(func()->bool:return not game.bucket_full,10)
		check("Gültiger Eimerwurf wird weiter vom Host ausgeführt",not game.bucket_full and game.held(id)==game.props[0].code())
		await wait(1.)
	else:
		game.start_join("Wertprobe Gast","127.0.0.1")
		await until(func()->bool:return game.me()!=null,35)
		if game.me()==null:check("Wertprobe: verbunden",false);finished+=1;return
		var b=game.props[0]
		_view(b.global_position+Vector3(0,0,1.2),b.global_position)
		await wait(.5)
		game.ask("req_grab",[b.code()])
		await wait(.5)
		_view(Carousel.BARREL+Vector3(0,0,1.3),Carousel.BARREL+Vector3.UP*.8)
		await wait(.5)
		game.ask("req_fill",[])
		await until(func()->bool:return game.bucket_full,5)
		check("Client besitzt gefüllten Eimer",game.bucket_full and game.held(game.me().id)==b.code())
		# Network movement is deliberately unreliable-ordered. Stop sending
		# ordinary movement samples for this fixture only, and send each bad
		# category three times, proving arrival/rejection of each distinct kind.
		var local:Player=game.me()
		local.set_physics_process(false)
		for round in 3:
			game.rpc_id(1,"_player",Vector3(NAN,0,0),Quaternion.IDENTITY,0.,0.,0)
			await wait(.1)
			game.rpc_id(1,"_player",Vector3(999999,0,0),Quaternion.IDENTITY,0.,0.,0)
			await wait(.1)
			game.rpc_id(1,"_player",local.position,Quaternion(0,0,0,0),0.,0.,0)
			await wait(.1)
		local.set_physics_process(true)
		game.ask("req_drop",[Vector3(NAN,0,0)])
		game.ask("req_drop",[Vector3(1e30,0,0)])
		game.ask("req_splash",[game.me().cam.global_position,Vector3(1e30,0,0)])
		game.ask("req_splash",[Vector3(INF,0,0),Vector3.FORWARD])
		game.ask("req_splash",[game.me().cam.global_position,Vector3.ZERO])
		await wait(3.)
		check("Client sieht Eimer nach ungültigen Werten immer noch voll",game.bucket_full and game.held(game.me().id)==b.code())
		game.ask("req_splash",[game.me().cam.global_position,Vector3.FORWARD])
		await until(func()->bool:return not game.bucket_full,5)
		check("Normaler Eimerwurf funktioniert weiterhin",not game.bucket_full)
		await wait(1.)
	finished+=1


func _side_seat_sync(slot:int)->void:
	game.quiet=true
	if slot==0:
		game.start_host("Sitz-Sync Host")
		await until(func()->bool:return game.names.size()==2,40)
		check("Sitz-Sync Host verbunden",game.names.size()==2)
		for i in 3:
			_side_view(i)
			await wait(.25)
			game.ask("req_side_control",[i,1])
			game.ask("req_side_control",[i,1])
			await wait(.25)
		check("Host hat echte Gäste auf allen drei fahrenden Nebenfahrten",game.side.states.all(func(s):return s["level"]==2 and s["riders"].size()==2))
		await until(func()->bool:return game.names.size()==1,18.)
		check("Sitz-Sync Gast beendet Probe nach echten Bewegungen",game.names.size()==1)
	else:
		game.start_join("Sitz-Sync Gast","127.0.0.1")
		await until(func()->bool:return game.me()!=null and game.side.states.all(func(s):return s["level"]==2),40)
		check("Client sieht drei echte laufende Nebenfahrten",game.me()!=null and game.side.states.all(func(s):return s["level"]==2))
		await wait(.5)
		var samples:=[0,0,0]
		var errors:=[0.,0.,0.]
		var compass:=[0.,0.,0.]
		for k in 50:
			await wait(.05)
			for guest in game.actors:
				if guest.state!=Actor.SIDE or guest.link<0:continue
				var i:=int(guest.link/10.)
				var expected:Transform3D=game.side.seat_xf(i,guest.link%10,true)
				samples[i]+=1
				errors[i]=maxf(errors[i],guest.global_position.distance_to(expected.origin))
				compass[i]=maxf(compass[i],guest.global_basis.get_rotation_quaternion().angle_to(expected.basis.get_rotation_quaternion()))
		for i in 3:
			print("  Sitzsync ",game.side.NAMES[i]," Samples ",samples[i]," max Abstand ",errors[i]," Winkel ",compass[i])
			check("%s: echte Gäste sitzen auf lokal bewegtem Modell"%game.side.NAMES[i],samples[i]>20 and errors[i]<.12 and compass[i]<.12)
		await wait(.5)
	finished+=1


func _rag_flight_net(slot:int)->void:
	game.quiet=true
	if slot==0:
		game.start_host("Rag-Flug Host")
		await until(func()->bool:return game.names.size()==2,40)
		check("Ragflug Host verbunden",game.names.size()==2)
		var a:Actor=game.actors[0]
		a.arrive(game.car.seat_pos(4))
		game.seats[4]=a.code()
		a.board(4)
		_view(Vector3(-52,.05,.1),Carousel.PANEL+Vector3.UP)
		game.ask("req_bars",[])
		for n in 4:game.ask("req_lever",[1])
		game.push()
		await until(func()->bool:return game.car.omega>1.3,20)
		await wait(2.)
		check("Ragflug echte laufende Fahrt mit Gast",a.state==Actor.RIDE and game.car.omega>1.3)
		game.throw_seat(4,game.car.seat_velocity(4)+Vector3.UP*2.7)
		check("Host wirft echten Gast als Ragdoll",a.state==Actor.RAG and a.doll!=null)
		await until(func()->bool:return game.names.size()==1,18.)
		check("Ragflug-Gast beendet Prüfung",game.names.size()==1)
	else:
		game.start_join("Rag-Flug Gast","127.0.0.1")
		await until(func()->bool:return game.me()!=null,35)
		var a:Actor=game.actors[0]
		await until(func()->bool:return a.state==Actor.RIDE and game.seats[4]==a.code(),20)
		check("Client sieht echten besetzten Sitz vor Auswurf",a.state==Actor.RIDE and game.seats[4]==a.code())
		await until(func()->bool:return a.state==Actor.RAG and a.doll!=null,25)
		check("Client sieht echten Ragdoll nach Auswurf",a.state==Actor.RAG and a.doll!=null)
		var peak:=0.
		var tail:=0.
		var count_tail:=0
		var count_samples:=0
		for i in 120:
			await wait(.05)
			if not is_instance_valid(a.doll):break
			var err:=a.doll.torso.global_position.distance_to(a._net_pos)
			peak=maxf(peak,err)
			count_samples+=1
			if i>=100:tail=maxf(tail,err);count_tail+=1
		print("  RAGFLUG Fehler zum Host-Snapshot: ",count_samples," Samples peak ",peak," Ende ",tail," (",count_tail," Samples)")
		check("Geworfener Remote-Ragdoll bleibt nach Flug in Host-Nähe",count_samples>90 and count_tail>=10 and peak<2.8 and tail<.48)
		await wait(.5)
	finished+=1


func _voice_packet_fixture(count:int)->void:
	for n in count:
		var pkt:=PackedByteArray()
		pkt.resize(Voice.CHUNK)
		pkt.fill(200)
		game.send_voice(pkt)
		await wait(.06)


func _relay_probe(slot:int)->void:
	game.quiet=true
	var label:="Paketprobe %d"%slot
	if slot==0:game.start_host(label)
	else:game.start_join(label,"127.0.0.1")
	await until(func()->bool:return game.names.size()==3 and game.me()!=null,45)
	check("Verbundene Paketprobe %d"%slot,game.names.size()==3 and game.me()!=null)
	if game.me()==null:
		finished+=1
		return
	# Three different positions. Both clients must see host and each other.
	var positions:=[Vector3(-52,.05,1),Vector3(-52,.05,3),Vector3(-52,.05,5)]
	var here:Vector3=positions[slot]
	_view(here,here+Vector3.FORWARD)
	await wait(2.)
	for n in 3:
		if n==slot:continue
		var name="Paketprobe %d"%n
		var other_id:int=game.names.find_key(name) if game.names.values().has(name) else 0
		var other:Player=game.players.get(other_id)
		check("%d sieht Bewegung von %d über Host"%[slot,n],other!=null and other.global_position.distance_to(positions[n])<1.2)
	# Everyone sends the existing test fixture through the ordinary voice path
	# while observing both remote rigs. No microphone or Internet required.
	_voice_packet_fixture(70)
	var heard:={}
	var deadline:=Time.get_ticks_msec()+3600
	while Time.get_ticks_msec()<deadline:
		for id in game.players:
			var other:Player=game.players[id]
			if not other.is_me and other._fig.voice_amount>.04:heard[id]=true
		await wait(.08)
	check("%d empfängt beide anderen Sprachquellen"%slot,heard.size()==2)
	await wait(1.)
	finished+=1


func _reconnect_host()->void:
	game.quiet=true
	game.start_host("Weiterbetrieb")
	await until(func()->bool:return game.names.size()==3,45)
	check("Drei Spieler vor Verbindungswechsel",game.names.size()==3)
	game.money=123
	game.earned=123
	game.ask("req_lever",[1])
	game.push()
	var old_ids:Array=game.names.keys()
	await until(func()->bool:return game.names.size()==2,20)
	check("Abgang während Fahrt ohne Stopp",game.names.size()==2 and game.car.level==1 and game.money==123)
	print("  Host nach Abgang: ",game.names.keys()," aktive Transportpeers ",game._live_host_peers())
	await until(func()->bool:return game.names.size()==3,35)
	check("Wiederbeitritt zur laufenden Schicht mit neuem Peer",game.names.size()==3 and game.day==1 and game.money==123 and game.car.level==1 and game.names.keys()!=old_ids)
	await wait(7.)
	finished+=1

func _reconnect_join(slot:int)->void:
	game.quiet=true
	var label:="Rückkehrer" if slot==1 else "Bleibt am Platz"
	game.start_join(label,"127.0.0.1")
	await until(func()->bool:return game.names.size()==3 and game.me()!=null and game.car.level==1 and game.money==123,45)
	check("Client %d sieht laufende Dreierschicht"%slot,game.names.size()==3 and game.car.level==1 and game.money==123)
	if slot==1:
		await wait(2.)
		var previous:=multiplayer.get_unique_id()
		game.to_menu()
		await wait(6.)
		game.start_join(label,"127.0.0.1")
		await until(func()->bool:return game.me()!=null and game.names.size()==3 and game.car.level==1,35)
		check("Rückkehrer im selben Tag mit früheren Einnahmen",game.day==1 and game.money==123 and game.earned==123 and game.car.level==1 and multiplayer.get_unique_id()!=previous)
	else:
		await until(func()->bool:return game.names.size()==2 and game.car.level==1 and game.phase==game.Phase.WORK,25)
		check("Verbleibender Client spielt während Abgang weiter",game.names.size()==2 and game.car.level==1 and game.phase==game.Phase.WORK)
		print("  Bleibender Client nach Abgang: ",game.names.keys()," Stufe ",game.car.level," Phase ",game.phase)
		await until(func()->bool:return game.names.size()==3 and game.day==1 and game.money==123 and game.car.level==1,35)
		check("Verbleibender Client sieht Rückkehrer ohne Neustart",game.names.size()==3 and game.day==1 and game.money==123 and game.car.level==1)
		print("  Bleibender Client nach Rückkehr: ",game.names.keys()," Stufe ",game.car.level," Phase ",game.phase)
	await wait(3.)
	finished+=1

func _rejoin_host()->void:
	game.quiet=true
	game.start_host("Abrechnungshost")
	game.earned=500
	game.money=500
	game._end_day()
	await until(func()->bool:return game.names.size()==2,40)
	check("Beitritt während echter Abrechnung möglich",game.names.size()==2 and game.phase==game.Phase.RESULT)
	await until(func()->bool:return game.phase==game.Phase.WORK and game.day==2,20)
	check("Host startet nächste Schicht nach Client-Schaltfläche",game.day==2 and game.phase==game.Phase.WORK)
	await until(func()->bool:return game.names.size()==1,15)
	check("Abgemeldeter Client korrekt entfernt",game.names.size()==1 and game.players.size()==1)
	finished+=1

func _rejoin_join()->void:
	game.quiet=true
	game.start_join("Abrechnungsclient","127.0.0.1")
	await until(func()->bool:return game.me()!=null and game.hud._result!=null,35)
	check("Später Client sieht vollständige Abrechnung und keinen Menütext",game.phase==game.Phase.RESULT and game.hud._result!=null and not game.hud._menu.visible)
	check("Gemeinsame Kasse im Ergebnis korrekt",game.money==200 and not game.fired)
	check("Tageseinnahmen auch bei spät beigetretenem Client korrekt",game.earned==500)
	check("Client speichert originale Host-Abrechnung inkl. Quote",game.last_result.get("day",0)==1 and game.last_result.get("money",0)==200 and game.last_result.get("lines",[]).has(["Quote für den Chef",-300]))
	game.ask("req_next",[])
	await until(func()->bool:return game.day==2 and game.phase==game.Phase.WORK,15)
	check("Client folgt in den nächsten Tag mit echter Kamera",game.day==2 and game.me()!=null and game.me().cam.current and game.hud._cam_ui.visible)
	check("Vorige Abrechnung wird am Client beim Tageswechsel verworfen",game.last_result.is_empty())
	await wait(.5)
	game.to_menu()
	finished+=1


func _announcer_test()->void:
	game.quiet=true
	game.start_solo("Ansager")
	await wait(.2)
	check("Ansager wartet nach Begrüßung",game.pa_intro_t>0. and not game.pa_intro_done and game.parkton.last_announcement==0)
	game._pa_tick(8.)
	check("Exakter Ansager-Spruch wird einmal ausgelöst",game.pa_intro_done and game.parkton.last_announcement==11 and game.sfx.stream("chef_pa11").get_length()>2.)
	game.effect("pa",Vector3.ZERO,0)
	game._pa_tick(9.)
	check("Ansager wiederholt seinen Spruch nicht",game.parkton.last_announcement==0)
	game._fresh_game()
	check("Auch nach Kündigung kein zweiter Ansager-Spruch",game.pa_intro_done and game.pa_intro_t==0.)
	check("Späte Verhaspler sind selten und enthalten die ursprüngliche Info",game.pa_variant(2,.01,true)==12 and game.pa_variant(5,.01,true)==13 and game.pa_variant(9,.01,true)==14 and game.pa_variant(5,.20,true)==5 and game.pa_variant(5,.01,false)==5)
	check("Unbeteiligte wichtige Durchsagen bleiben unverändert",game.pa_variant(1,0.,true)==1 and game.pa_variant(10,0.,true)==10)
	finished+=1

func _announcer_host()->void:
	game.quiet=true
	game.start_host("Ansagerhost")
	game.pa_intro_t=50.
	await until(func()->bool:return game.names.size()==2,40)
	check("Ansagerhost mit Client",game.names.size()==2)
	game._pa_tick(60.)
	check("Host löst exakt einmal Ansager aus",game.pa_intro_done and game.parkton.last_announcement==11)
	await wait(2.)
	finished+=1

func _announcer_join()->void:
	game.quiet=true
	game.start_join("Ansagerclient","127.0.0.1")
	await until(func()->bool:return game.me()!=null,35)
	await until(func()->bool:return game.parkton.last_announcement==11,15)
	check("Client erhält identischen Ansager-Spruch",game.parkton.last_announcement==11)
	finished+=1


func _smoke_test()->void:
	game.quiet=true
	game.start_solo("Kirmesluft")
	await wait(.25)
	var sm=game.smoke
	var pack:Node=sm.pack_prop()
	check("Kirmesluft und vier physische Kippen angelegt",pack.active and sm.packs_left==12 and game.props.size()==27 and game.props[23].kind=="wurst" and game.props[24].kind=="kaugummi" and game.props[25].kind=="dixituer" and game.props[26].kind=="schraube")
	_view(pack.global_position+Vector3(0,0,1.0),pack.global_position)
	await wait(.18)
	check("Packung ist im Fadenkreuz greifbar",game.me().find_target().get("code",0)==pack.code())
	game.ask("req_grab",[pack.code()])
	await wait(.18)
	var ego:Player=game.me()
	var packing:Node3D=ego._carried_preview
	var shell:MeshInstance3D=pack.smoke_model.get_child(0)
	check("Halbierte Schachtel als eigenes Modell, Kollision unverändert",shell.mesh.get_aabb().size.is_equal_approx(Vector3(.065,.0925,.0375)) and pack.find_children("*","CollisionShape3D",true,false)[0].shape.size.is_equal_approx(Vector3(.13,.185,.075)))
	check("Eine separate Hand umfasst die Schachtel",packing!=null and packing.get_node_or_null("Raucherhand")!=null and not ego._grip_l.visible and not ego._grip_r.visible)
	game.ask("req_smoke",["take",0])
	var code:int=game.held(1)
	var cig:Node=game.prop(code)
	check("Kippe aus Packung in echte Hand genommen",cig!=null and cig.kind=="kippe" and cig.active and pack.active and sm.packs_left==11)
	if cig==null:return
	game.ask("req_smoke",["use",0])
	await wait(.18)
	check("Host-Glut auch an der Ego-Kippe sichtbar",sm.lit.has(code) and cig.tip.visible and game.me()._carried_tip!=null and game.me()._carried_tip.visible)
	var idle:Vector3=ego._carried_preview.position
	var dim:float=cig.tip.material_override.emission_energy_multiplier
	check("Eine Kippe im Ego-Layer, die Welt-Originale nur im Spiegel",_smoke_layers(cig,ego))
	check("Schmaler Spitzenrauch folgt der echten Ego-Glut",cig.smoke_wisp.emitting and cig.smoke_wisp.global_position.distance_to(ego._carried_tip.global_position)<.01 and cig.smoke_wisp.mesh is QuadMesh)
	game.ask("req_smoke",["use",0])
	check("Zug und kurze ruhige Hände",sm.puff.has(1) and sm.is_calm(1))
	await wait(.38)
	check("Eine Hand geht beim Zug nach oben und zum Mund",ego._carried_preview.position.y>idle.y+.055 and ego._carried_preview.position.z>idle.z+.20 and not ego._grip_r.visible)
	check("Glut leuchtet in beiden Ansichten beim Zug heller",cig.tip.material_override.emission_energy_multiplier>dim*2. and ego._carried_tip.material_override.emission_energy_multiplier>dim*2.)
	check("Spiegelfigur führt die Kippe ebenfalls zum Mund",_smoke_grip(cig,ego,true))
	await wait(.90)
	var cloud:CPUParticles3D=sm.get_node_or_null("Atemwolke")
	check("Ausatmen beginnt vier Zehntel Meter vor dem Mund und zieht vorwärts",cloud!=null and absf(ego.cam.to_local(cloud.global_position).z+.445)<.10 and cloud.direction.dot(-ego.cam.global_basis.z)>.94 and not cloud.local_coords)
	check("Atemwolke hat weiches Kamera- und Hindernis-Fading",cloud!=null and cloud.mesh is QuadMesh and cloud.mesh.material.get_shader_parameter("hindernis_abstand")>.0 and cloud.mesh.material.get_shader_parameter("kamera_min")>.1 and cloud.mesh.material.get_shader_parameter("kamera_max")>.4)
	check("Rauch und Feuer verwenden echte weiche transparente Texturen",_smoke_textures(sm))
	check("Ausatmen endet, ruhige Hände halten kurz",not sm.puff.has(1) and sm.is_calm(1))
	game.ask("req_drop",[Vector3(1,1,0)])
	check("Kippe wirklich werfbar",game.held(1)==0 and cig.active and cig.linear_velocity.length()>.5)
	await wait(.1)
	check("Nach dem Wurf nur ein Weltmodell, Ego-Kopie weg",ego._carried_preview==null and cig.tip.layers==2 and cig.smoke_model.transform.is_equal_approx(Transform3D.IDENTITY))
	var p:Player=game.me()
	p.target={"kind":"fix"}
	p.progress=0.
	Input.action_press("use")
	p._work(.2,1.6)
	Input.action_release("use")
	check("Ruhige Hände verkürzen Reparatur, keine Regeländerung für andere",p.progress>.15 and p.progress<.17)
	p.progress=0.
	sm.tick(6.5)
	check("Beruhigung endet und Husten wird ausgelöst",not sm.is_calm(1) and not sm.cough_due.has(1) and game.sfx.stream("husten").get_length()>.5)
	for i in 3:
		var root:Node3D=sm.roots[i]
		cig.appear(Transform3D(Basis.IDENTITY,root.global_position))
		sm.lit[code]=30.
		sm.tick(.02)
		await wait(.08)
		check("%s hat echten Spielbrand"%sm.ZONE_NAMES[i],sm.fires.has(i) and sm.flames[i].emitting and not cig.active)
	# Actual bucket, fill, splash from the player-facing camera.
	if game.held(1)!=0:game.ask("req_drop",[Vector3.ZERO])
	check("Hand vor Eimeraufnahme frei",game.held(1)==0)
	_view(Carousel.BARREL+Vector3(0,.05,1.0),Carousel.BARREL+Vector3.UP)
	game.props[0].appear(Transform3D(Basis.IDENTITY,Carousel.BARREL+Vector3(.4,.25,.7)))
	game.ask("req_grab",[game.props[0].code()])
	check("Eimer nach Brandprobe gepackt",game.held(1)==game.props[0].code())
	for i in 3:
		_view(Carousel.BARREL+Vector3(0,.05,1.0),Carousel.BARREL+Vector3.UP)
		game.ask("req_fill",[])
		var at:Vector3=sm.roots[i].global_position
		var place:Vector3=game.world.safe_ground(at+Vector3(0,0,1.4),.05)
		_view(place,at)
		await wait(.15)
		var origin:Vector3=p.cam.global_position
		game.ask("req_splash",[origin,(at-origin).normalized()])
		check("%s mit echtem Eimer gelöscht"%sm.ZONE_NAMES[i],not sm.fires.has(i) and not game.bucket_full)
	game.ask("req_drop",[Vector3.ZERO])
	var blast:Vector3=game.world.safe_ground(Carousel.MOTOR,.4)
	_view(game.world.safe_ground(blast+Vector3(0,0,2.1),.05),blast)
	cig.appear(Transform3D(Basis.IDENTITY,blast))
	sm.lit[code]=30.
	sm.tick(.02)
	check("Kirmes-Knall wirft Spieler als Ragdoll",game.me().state==Player.RAG and not cig.active)
	var tank:Vector3=game.world.safe_ground(sm.GAME_TANK,.4)
	_view(game.world.safe_ground(tank+Vector3(0,0,1.9),.05),tank)
	cig.appear(Transform3D(Basis.IDENTITY,tank))
	sm.lit[code]=30.
	sm.tick(.02)
	check("Spiel-Tank löst denselben Cartoon-Knall aus",game.me().state==Player.RAG and not cig.active)
	var inspector:Vector3=game.events.ACTIONS[1]
	_view(inspector+Vector3(0,.05,1.1),inspector+Vector3.UP)
	cig.appear(Transform3D(Basis.IDENTITY,game.me().global_position+Vector3.UP*.8))
	game.ask("req_grab",[code])
	game.ask("req_smoke",["use",0])
	game.money=100
	game.events.begin(1)
	sm.tick(.02)
	check("TÜV zieht 20 € Rauchstrafe vom gemeinsamen Geld ab",game.money==80 and game.event_fines_today==20)
	sm.tick(.02)
	check("TÜV zählt dieselbe Aushilfe nicht doppelt",game.money==80)
	game.ask("req_smoke",["flick",0])
	check("Wegschnippen ist echte losgelassene Physik",game.held(1)==0 and cig.active)
	sm.lit[code]=.001
	sm.tick(.02)
	game.ask("req_grab",[code])
	game.ask("req_smoke",["use",0])
	check("Ausgerauchte Kippe kann nicht endlos neu angezündet werden",sm.spent_cigs.has(code) and not sm.lit.has(code))
	game.ask("req_drop",[Vector3.ZERO])
	sm.tick(11.)
	check("Alte Kippen räumen sich abseits der Hand auf",not cig.active)
	finished+=1

func _smoke_host()->void:
	game.quiet=true
	game.start_host("Rauchhost")
	await until(func()->bool:return game.names.size()==2,40)
	check("Rauchhost mit Client",game.names.size()==2)
	var other:int=game.names.keys()[-1]
	await until(func()->bool:return game.held(other)<=-101 and game.smoke.lit.has(game.held(other)),30)
	var code:int=game.held(other)
	check("Client hat hostgesteuerte Kippe angezündet",code<=-101 and game.smoke.lit.has(code))
	await wait(.15)
	var remote:Player=game.players[other]
	var cig:Node=game.prop(code)
	check("Host sieht eine Kippe direkt an der Client-Hand",_smoke_grip(cig,remote,false) and cig.tip.layers==2 and remote._carried_preview==null)
	await until(func()->bool:return game.smoke.puff.has(other),8)
	await wait(.32)
	check("Host sieht Client-Hand beim Zug am Mund, keine Bauchkopie",_smoke_grip(cig,remote,true) and cig.tip.layers==2 and remote._carried_preview==null and cig.tip.material_override.emission_energy_multiplier>3.)
	await until(func()->bool:return game.held(1)==code,20)
	check("Echte Übergabe der Kippe an Host",game.held(1)==code and game.held(other)==0 and game.smoke.lit.has(code))
	game.ask("req_smoke",["use",0])
	check("Host zieht an übergebener Kippe",game.smoke.puff.has(1) and game.smoke.is_calm(1))
	await wait(2.)
	finished+=1

func _smoke_join()->void:
	game.quiet=true
	game.start_join("Rauchclient","127.0.0.1")
	await until(func()->bool:return game.me()!=null and game.smoke.pack_prop().active,40)
	var pack:Node=game.smoke.pack_prop()
	_view(pack.global_position+Vector3(0,0,.92),pack.global_position)
	await wait(.55)
	game.ask("req_grab",[pack.code()])
	await until(func()->bool:return game.held(game.me().id)==pack.code(),7)
	game.ask("req_smoke",["take",0])
	await until(func()->bool:return game.held(game.me().id)!=0 and game.held(game.me().id)!=pack.code(),7)
	var code:int=game.held(game.me().id)
	game.ask("req_smoke",["use",0])
	await until(func()->bool:return game.smoke.lit.has(code),7)
	check("Client sieht vom Host gesetzte Glut",game.smoke.lit.has(code) and game.smoke.packs_left==11)
	await wait(.25)
	game.ask("req_smoke",["use",0])
	await until(func()->bool:return game.smoke.puff.has(game.me().id),7)
	await wait(.35)
	check("Client hat nur eine eigene Kippe zwischen den Ego-Fingern",_smoke_layers(game.prop(code),game.me()) and game.me()._carried_preview.position.z>-.25)
	await until(func()->bool:return not game.smoke.puff.has(game.me().id),5)
	var other:Player=game.players[1]
	var at:=other.global_position
	_view(at+Vector3(0,.05,1.05),at+Vector3.UP)
	await wait(.65)
	game.ask("req_smoke",["pass",1])
	await until(func()->bool:return game.held(1)==code,7)
	check("Client sieht dieselbe Übergabe",game.held(1)==code and game.held(game.me().id)==0)
	await until(func()->bool:return game.smoke.is_calm(1),5)
	check("Client sieht ruhige Hände des Hosts",game.smoke.is_calm(1))
	await wait(.32)
	var cig:Node=game.prop(code)
	check("Client sieht genau ein Weltmodell an der Host-Hand beim Ziehen",_smoke_grip(cig,other,true) and other._carried_preview==null and cig.tip.layers==2 and cig.tip.material_override.emission_energy_multiplier>3.)
	finished+=1


func _smoke_layers(cig:Node,p:Player)->bool:
	return p._carried_preview!=null and p._carried_preview.get_node_or_null("Raucherhand")!=null and p._carried_tip!=null and p._carried_tip.layers==Player.LAYER_HAND and cig.tip.layers==Player.LAYER_MIRROR and not p._grip_r.visible and not p._grip_l.visible

func _smoke_grip(cig:Node,p:Player,drawing:bool)->bool:
	var filter:Vector3=cig.smoke_model.to_global(Vector3(0,0,.078))
	return filter.distance_to(p._fig.smoke_palm())<.06 and (not drawing or filter.distance_to(p._fig.smoke_mouth())<.13)

func _smoke_textures(sm:Node)->bool:
	for particle in [sm.flames[0],sm.wisps[0]]:
		if not particle.mesh is QuadMesh:return false
		var mat:ShaderMaterial=particle.mesh.material
		if mat==null or mat.get_shader_parameter("bild")==null or mat.get_shader_parameter("hindernis_abstand")<=0.:return false
		if particle.angular_velocity_max<=0. or particle.color_ramp!=null or mat.get_shader_parameter("verlauf").gradient.sample(1.).a>.01:return false
	for path in ["wolke","flamme"]:
		var tex:=load("res://assets/textures/rauch/"+path+".png") as Texture2D
		var img:=tex.get_image() if tex else null
		if img==null:return false
		var maximum:=0.
		for y in range(0,img.get_height(),8):
			for x in range(0,img.get_width(),8):maximum=maxf(maximum,img.get_pixel(x,y).a)
		if maximum<.3 or img.get_pixel(0,0).a>.001 or img.get_pixel(img.get_width()-1,0).a>.001:return false
	return true


func _slot_view()->void:
	var g=game.gamble
	var pos:Vector3=game.world.safe_ground(g.slot.to_global(Vector3(0,0,1.25)),.05)
	_view(pos,g.slot.to_global(Vector3(-.24,.90,.41)))

func _shell_view()->void:
	var g=game.gamble
	var pos:Vector3=game.world.safe_ground(g.table.to_global(Vector3(0,0,1.18)),.05)
	_view(pos,g.table.to_global(Vector3(0,.92,.44)))

func _gamble_test()->void:
	game.quiet=true
	game.start_solo("Spielgeld")
	await wait(.2)
	var g=game.gamble
	game.money=100
	game.ask("req_gamble",["slot",0])
	check("Host lehnt entfernte Automatenbuchung ab",game.money==100 and g.slot_owner==0)
	_slot_view()
	await wait(.2)
	check("Automat hinter der Losbude erreichbar",game.me().find_target().get("kind","")=="gamble_slot")
	game.ask("req_gamble",["slot",0])
	check("10 € echtes gemeinsames Spielgeld bezahlt",game.money==90 and g.net_loss==10 and g.slot_owner==1)
	check("Name und Einsatz für alle sichtbar",g.slot_last.contains("Spielgeld") and g.slot_last.contains("10"))
	var house:=0
	for k in 1000:house+=g.multiplier(k)
	check("Hausvorteil des Automaten 10 Prozent Erwartungswert",house==900)
	# Exercise the jam branch without waiting for a random jam in the test.
	g.slot_jammed=true
	game.ask("req_gamble",["hit",0])
	check("Draufhauen löst Klemmer",not g.slot_jammed)
	g.slot_hit_cooldown=0.
	game.ask("req_gamble",["hit",0])
	g.slot_hit_cooldown=0.
	game.ask("req_gamble",["hit",0])
	check("Zu viele Schläge lösen Sperre/Alarm aus",g.slot_lock>0.)
	g._slot_finish()
	check("Auszahlung erfolgt einmal und beendet Drehung",g.slot_owner==0 and g.slot_timer==0.)
	game.money=100
	g.net_loss=0
	check("Halbe Kasse darf höchstens riskiert werden",g.debit(1,50) and not g.can_bet(10))
	g.credit(20)
	check("Gewinne öffnen nur tatsächlichen Verlustspielraum",g.net_loss==30 and g.can_bet(20) and not g.can_bet(25))
	game.money=100;g.net_loss=0
	_shell_view()
	await wait(.2)
	check("Hütchentisch tatsächlich anvisierbar",game.me().find_target().get("kind","")=="gamble_shell_start")
	game.ask("req_gamble",["shell_start",0])
	check("Hütchen verlangt zehn Euro und startet Mischfolge",game.money==90 and g.shell_phase==1 and g.shell_swaps.size()==3)
	g.shell_timer=.001
	g.tick(.01)
	var correct:int=g.permutation(3)[g.shell_ball_cup]
	check("Host hält echte Cup-Permutation fest",g.shell_phase==2 and correct in [0,1,2])
	var sd:=1
	while true:
		g.rng.seed=sd
		if g.rng.randf()<.5:break
		sd+=1
	g.rng.seed=sd
	game.ask("req_gamble",["shell_pick",correct])
	check("Zwielichtiger Gast kann korrekten Tipp betrügen",g.shell_refund>0. and game.money==90)
	game.ask("req_gamble",["shell_shove",0])
	check("Schubs holt den Einsatz zurück",game.money==100 and g.shell_refund==0. and g.net_loss==0)
	game.ask("req_gamble",["shell_shove",0])
	check("Keine doppelte Erstattung",game.money==100)
	g.offer_coin()
	check("Chef-Abstimmung startet",g.vote_active and g.coin_offered)
	game.ask("req_gamble",["vote",1])
	check("Solo-Stimme entscheidet verbindlich",not g.vote_active and g.coin_accepted)
	game.earned=80
	game.service_paid=20
	game.money=120
	g.finish_day()
	check("Münzwurf verdoppelt Tageseinnahmen oder halbiert sie",game.money==220 if g.coin_win else game.money==70)
	check("Spielsüchtiger-Auszeichnung aus tatsächlichen Einsätzen",game.day_awards().any(func(a):return str(a[0]).begins_with("SPIELSÜCHTIGER")))
	finished+=1

func _gamble_host()->void:
	game.quiet=true
	game.start_host("Glückshost")
	await until(func()->bool:return game.names.size()==2,40)
	check("Glückshost mit Client",game.names.size()==2)
	game.money=100
	game.push()
	await until(func()->bool:return game.gamble.slot_owner!=0,30)
	check("Client-Einsatz vom Host verbucht",game.money==90 and game.gamble.net_loss==10 and game.gamble.slot_owner!=1)
	await until(func()->bool:return game.gamble.slot_owner==0,15)
	check("Host entscheidet Auszahlung",game.gamble.slot_owner==0 and game.money>=90)
	check("Host stoppt die drei Walzen und sendet einmaligen FX-Zustand",game.gamble.slot_reels.size()==3 and game.gamble.slot_fx_seq>0 and game.gamble.slot_revealed==3 and game.gamble.slot_result.size()==3)
	game.gamble.offer_coin()
	game.ask("req_gamble",["vote",1])
	await until(func()->bool:return not game.gamble.vote_active,15)
	check("Zwei unterschiedliche Stimmen, Chef entscheidet Gleichstand",game.gamble.coin_note.begins_with("CHEF ENTSCHEIDET"))
	await wait(2.)
	finished+=1

func _gamble_join()->void:
	game.quiet=true
	game.start_join("Glücksclient","127.0.0.1")
	await until(func()->bool:return game.me()!=null and game.money==100,40)
	check("Spielgeld auf Client identisch",game.money==100)
	game.ask("req_gamble",["slot",0])
	await wait(.55)
	check("Ferneinsatz vom Host abgelehnt",game.money==100 and game.gamble.slot_owner==0)
	_slot_view()
	await wait(.65)
	game.ask("req_gamble",["slot",0])
	await until(func()->bool:return game.gamble.slot_owner==game.me().id,8)
	check("Client sieht von Host akzeptierten Einsatz",game.money==90 and game.gamble.slot_owner==game.me().id)
	await until(func()->bool:return game.gamble.slot_owner==0,15)
	check("Client sieht Host-Gewinn und Ergebnis",game.money==100-game.gamble.net_loss and game.gamble.slot_owner==0)
	check("Client empfängt Host-Walzenresultat und FX-Zustand",game.gamble.slot_reels.size()==3 and game.gamble.slot_fx_seq>0 and game.gamble.slot_revealed==3 and game.gamble.slot_result.size()==3)
	await until(func()->bool:return game.gamble.vote_active,10)
	game.ask("req_gamble",["vote",0])
	await until(func()->bool:return not game.gamble.vote_active,10)
	check("Client sieht dieselbe Chef-Entscheidung",game.gamble.coin_note.begins_with("CHEF ENTSCHEIDET"))
	finished+=1


func _night_a_test()->void:
	game.quiet=true
	game.start_solo("Nachtgrafik")
	await wait(.2)
	var w=game.world
	var grass:=0
	var grass_low:=0
	var round_lamps:=0
	for n in w.find_children("*","MeshInstance3D",true,false):
		if n.get_meta("runde_lampe",false) and n.mesh is SphereMesh:round_lamps+=1
	for group in w.ufer.batches:
		if group.get_meta("kind","")=="gras":grass+=group.multimesh.instance_count
	check("Runde Brücken- und Geisterbahnfrontlampen (%d)"%round_lamps,round_lamps>=82)
	check("Dichte Grasflächen, %d Büschel"%grass,grass>3000)
	game.hud.set_quality(0)
	for group in w.ufer.batches:
		if group.get_meta("kind","")=="gras":grass_low+=group.multimesh.visible_instance_count
	check("Niedrig dünnt Gras zugunsten älterer Rechner aus",grass_low>0 and grass_low<grass*.7)
	game.hud.set_quality(2)
	var river:MeshInstance3D=w.gelaende.find_child("BachOberflaeche",false,false)
	check("Bach hat schmalen transparenten Uferrand",river!=null and river.material_override.shader.code.contains("ALPHA=mix(.97,.18") and river.material_override.shader.code.contains("smoothstep(.91,.966,edge)"))
	var booths:Node=w.zone_decor.zones["BudenDekor"]
	var depot:Node=w.zone_decor.zones["BetriebshofDekor"]
	check("Buden haben belebte Theken",booths.find_children("*","MeshInstance3D",true,false).size()>100)
	check("Betriebshof hat zusätzliche Ausrüstung",depot.find_children("*","MeshInstance3D",true,false).size()>25)
	var warm:=0
	for entry in w.grid_lights:
		var l:Light3D=entry[0]
		var at:Vector3=l.global_position
		if l is OmniLight3D and l.light_color.r>l.light_color.b*1.25 and ((at.x>-68 and at.x<-40 and at.z>13 and at.z<24) or (at.x>-2 and at.x<16 and at.z>-40 and at.z<-24)):
			warm+=1
	check("Warme Laufweg-Beleuchtung bei Buden und Hof (%d)"%warm,warm>=6)
	var origin:=Vector3(-60.5,2.3,14.4)
	var target:=Vector3(-60.8,1.8,20.9)
	var query:=PhysicsRayQueryParameters3D.create(origin,origin.lerp(target,.52),1)
	var hit:Dictionary=game.me().get_world_3d().direct_space_state.intersect_ray(query)
	check("Budenkamera nicht mehr hinter einem Mast",hit.is_empty())
	check("Spiegel-Schichten unverändert",w.refl_cam.cull_mask&8!=0 and w.refl_cam.cull_mask&4==0 and w.refl_cam.cull_mask&16==0)
	finished+=1


func _flow_test()->void:
	game.quiet=true
	game.start_solo("Spielfluss")
	await wait(.2)
	for i in 3:
		var a:Actor=game.actors[i]
		a.arrive(game.car.seat_foot(i))
		a.board(i)
		a.paid=i<2
		game.seats[i]=a.code()
	game.board_next()
	check("Beide bezahlten Gäste steigen sofort aus",game.seats[0]==0 and game.seats[1]==0 and game.actors[0].state==Actor.LEAVE and game.actors[1].state==Actor.LEAVE)
	check("Noch nicht bezahlter Gast bleibt sitzen",game.seats[2]==game.actors[2].code() and game.actors[2].state==Actor.RIDE)
	var guest:Actor=game.actors[2]
	game.car.omega=1.05
	guest.pot=0.
	guest.ridden=0.
	game.crew_peak=1
	game.car.tick(1.)
	var solo:float=guest.pot
	guest.pot=0.
	guest.ridden=0.
	game.crew_peak=4
	game.car.tick(1.)
	check("Soloschicht verdient pro Fahrgast mehr, Crewquote bleibt",solo>guest.pot*1.2 and game.quota_for(1)==300)
	game.crew_peak=1
	var thief:Actor=game.actors[3]
	thief.arrive(Vector3(-45.6,.05,1.))
	thief.wait=20.
	thief.behavior_clock=0.
	game.money=100
	_view(Vector3(-59,.05,4),Vector3(-59,1.2,0))
	await wait(.1)
	game._guest_macke(thief,0.)
	var loss:int=100-game.money
	check("Dieb bleibt lustig, leert aber nicht die Kasse",loss>0 and loss<=10 and thief.stole_this_day)
	thief.arrive(Vector3(-45.6,.05,1.))
	thief.wait=20.
	thief.behavior_clock=0.
	game._guest_macke(thief,0.)
	check("Derselbe Gast klaut nur einmal pro Tag",game.money==100-loss)
	check("Erster Zwischenfall ist ein Einstieg, kein Stromausfall",game.events.deck[0] in [2,6] and game.events.deck.size()==8)
	game.new_day()
	check("Diebstahlgrenze wird am nächsten Tag zurückgesetzt",not thief.stole_this_day)
	var safe:=Vector3(-44,.05,12.)
	_view(safe,safe+Vector3(0,1.62,-2.))
	game._puddle(safe+Vector3(0,0,-.45))
	Input.action_press("forward")
	await wait(.22)
	Input.action_release("forward")
	check("Vorsichtiges Gehen durch Pfütze ist möglich",game.me().state==Player.WALK)
	_view(safe,safe+Vector3(0,1.62,-2.))
	Input.action_press("forward")
	Input.action_press("run")
	await wait(.28)
	Input.action_release("forward")
	Input.action_release("run")
	check("Sprint durch Pfütze bleibt riskant",game.me().state==Player.RAG)
	finished+=1


func _polish_test()->void:
	var h=game.hud
	h.show_menu("")
	await wait(.2)
	h._open_settings()
	await wait(.2)
	check("Einstellungen auch im Hauptmenü sichtbar",h._settings.is_visible_in_tree() and h._sliders.size()==6)
	var settings_panel:Control=h._settings.get_child(1)
	var viewport_size:=get_viewport().get_visible_rect().size
	var area:Rect2=settings_panel.get_global_rect()
	check("Einstellungen passen auf den Bildschirm",area.position.x>=0 and area.position.y>=0 and area.end.x<=viewport_size.x+1 and area.end.y<=viewport_size.y+1)
	var old_music:float=h._sliders["Musik"].value
	var old_fov:float=h.field_of_view
	var old_sens:float=h.sensitivity
	var old_motion:float=h.motion_strength
	var old_guide:bool=h.tutorial_enabled
	h._sliders["Musik"].value=0.
	check("Musikregler schaltet nur Musik stumm",AudioServer.is_bus_mute(AudioServer.get_bus_index("Musik")) and not AudioServer.is_bus_mute(AudioServer.get_bus_index("Effekte")))
	h._sliders["fov"].value=90.
	h._sliders["sensitivity"].value=1.5
	h._sliders["motion"].value=0.
	var config:=ConfigFile.new()
	config.load("user://einstellungen.cfg")
	check("Kamera-Optionen gespeichert",config.get_value("spiel","fov",0.)==90. and config.get_value("spiel","sensitivity",0.)==1.5 and config.get_value("spiel","motion",1.)==0.)
	h._close_settings()
	game.quiet=true
	game.start_solo("Einweisung")
	await wait(.25)
	if not h.tutorial_enabled:h.toggle_tutorial()
	check("Sichtfeld wird auch für neue Figur übernommen",is_equal_approx(game.me().cam.fov,90.))
	var yaw:float=game.me().yaw
	game.me().look(Vector2(100,0))
	check("Mausempfindlichkeit wirkt",absf(game.me().yaw-yaw+.36)<.005)
	h._guide_t=9.
	h._tutorial(.1,game.me())
	check("Einstieg zeigt ersten echten Auftrag",h.tutorial_stage==1 and h._guide.is_visible_in_tree())
	var actor:Actor=game.actors[0]
	actor.arrive(Vector3(-52,.05,3))
	actor.board(0)
	game.seats[0]=actor.code()
	h._tutorial(.1,game.me())
	check("Einweisung erkennt besetzten Sitz",h.tutorial_stage==3)
	check("Einweisung erklärt, auf mehrere Gäste zu warten",h._guide_text.text.contains("mehrere"))
	game.ask("req_bars",[])
	h._tutorial(.1,game.me())
	check("Einweisung schaltet nach Bügel zu weiter",h.tutorial_stage==4)
	game.ask("req_lever",[1])
	h._tutorial(.1,game.me())
	check("Einweisung erkennt laufende Fahrt",h.tutorial_stage==5)
	h.toggle_pause()
	var frozen_time:float=game.time_left
	var frozen_omega:float=game.car.omega
	await wait(.35)
	check("Solopause hält Uhr und Fahrgeschäft wirklich an",get_tree().paused and is_equal_approx(game.time_left,frozen_time) and is_equal_approx(game.car.omega,frozen_omega))
	h._open_settings()
	check("Pause und Einstellungen blockieren lokale Steuerung",h.paused() and not game.me().controls)
	h.toggle_pause()
	check("Zurück zu Pause ohne Spielsteuerung",h._pause.visible and not h._settings.visible and not game.me().controls)
	var resume_event:=InputEventKey.new()
	resume_event.physical_keycode=KEY_ESCAPE
	resume_event.pressed=true
	Input.parse_input_event(resume_event)
	await wait(.18)
	check("Escape beendet echte Solopause und Zeit läuft weiter",not get_tree().paused and not h.paused() and game.me().controls and game.time_left<frozen_time)
	check("Controller-Achsen und Interaktionen definiert",InputMap.action_get_events("look_left").size()>0 and InputMap.action_get_events("use").any(func(x):return x is InputEventJoypadButton))
	check("Cart hat visuelle Radpartikel",game.carts[0]._wheel_spray!=null and not game.carts[0]._wheel_spray.emitting)
	h._sliders["Musik"].value=old_music
	h._sliders["fov"].value=old_fov
	h._sliders["sensitivity"].value=old_sens
	h._sliders["motion"].value=old_motion
	if old_guide!=h.tutorial_enabled:h.toggle_tutorial()
	finished+=1


func _sound_test()->void:
	game.quiet=true
	game.start_solo("Tonprobe")
	await wait(.4)
	var sound=game.parkton
	check("Alle sechs Parkviertel haben räumliche Musik",sound.radios.size()==8 and sound.radios[0].bus=="Musik")
	check("Separat regelbare Musik, Effekte und Stimmen",AudioServer.get_bus_index("Musik")>=0 and AudioServer.get_bus_index("Effekte")>=0 and AudioServer.get_bus_index("Stimmen")>=0)
	var valid:=true
	for i in 15:
		var sample:AudioStream=game.sfx.stream("chef_pa%d"%i)
		valid=valid and sample!=null and sample.get_length()>2.0
	check("15 deutsche Durchsagen inklusive Ansager",valid)
	check("Schichtbeginn löst Durchsage aus",sound.last_announcement==0)
	check("Bach an sechs Positionen",sound.streams.size()==6 and sound.streams[0].stream.get_length()>2.)
	game.side.states[0]["level"]=2
	await wait(1.0)
	check("Fahrgeschäftgeräusch reagiert auf Stufe",sound.machinery[0].volume_db>-25. and sound.machinery[0].pitch_scale>1.)
	game.events.begin(0)
	await wait(1.)
	check("Stromausfall stoppt Musik und Fahrgeräusch",sound.radios[0].volume_db<-60. and sound.machinery[0].volume_db<-60.)
	check("Host-Stromausfall löst passende Chef-Durchsage aus",sound.last_announcement==10)
	game.events.finish(true)
	await wait(1.)
	check("Musik kehrt nach Sicherung zurück",sound.radios[0].volume_db>-25.)
	game._end_day()
	check("Abrechnung mit Feierabend-Durchsage",sound.last_announcement==9)
	finished+=1


func _progression_test()->void:
	game.quiet=true
	game.start_solo("Fortschritt")
	await wait(.25)
	check("Soloquote Tag 1/2 erhalten",game.quota_for(1)==300 and game.quota_for(2)==700)
	check("Spätere Quoten steigen moderater und ohne exponentiellen Sprung",game.quota_for(3)==1100 and game.quota_for(4)==1200 and game.quota_for(5)==1350 and game.quota_for(6)==1500)
	check("Crewgröße beeinflusst Quoten",game.crew_quota(3,1)<game.crew_quota(3,2) and game.crew_quota(3,2)<game.crew_quota(3,4))
	game.money=500
	_buy_view("gurte")
	await wait(.12)
	game.ask("req_buy",["gurte"])
	await wait(.1)
	check("Billiggurte wirklich gekauft",game.up.get("gurte",false) and game.money==405)
	check("Billiggurt wird am Sitz sichtbar",game.car._strap_visuals[0].visible)
	_buy_view("fett")
	await wait(.12)
	game.ask("req_buy",["fett"])
	await wait(.1)
	check("Schmierfett gekauft und sichtbar",game.up.get("fett",false) and game.money==265 and game.side.grease_visuals[0].visible)
	var side:Dictionary=game.side.states[0]
	side["level"]=1
	game.up["fett"]=false
	side["wear"]=0.0
	game.side.tick(1.)
	var normal:float=side["wear"]
	game.up["fett"]=true
	side["wear"]=0.
	game.side.tick(1.)
	check("Schmierfett verringert Verschleiß",float(side["wear"])<normal*.8)
	game.stat(1,"repariert",2)
	game.stat(1,"dixi",1)
	var awards:Array=game.day_awards()
	check("Auszeichnungen aus echten Statistiken",awards.size()==2 and str(awards[0][0]).contains("Fortschritt"))
	game.hud.show_result("LÄUFT DOCH!",[["Fahrgeld",200],awards[0]],200,true,1)
	await wait(.05)
	check("Auszeichnung im Abrechnungsmenü",game.hud._result!=null)
	game.new_day()
	check("Upgrades bleiben, Statistik zurückgesetzt",game.day==2 and game.quota==700 and game.up.get("gurte",false) and game.up.get("fett",false) and game.daily_stats.is_empty())
	finished+=1


func _friend_host()->void:
	game.quiet=true
	game.start_host("Freundhost")
	await until(func()->bool:return game.names.size()==2,40)
	check("Freundhost verbunden",game.names.size()==2)
	if game.names.size()!=2:return
	var pid:int=game.names.keys()[-1]
	var other:Player=game.players[pid]
	var p:Vector3=other.global_position
	_view(p+Vector3(0,.05,.95),p+Vector3.UP)
	await wait(.5)
	game.ask("req_friend_action",[pid,"highfive"])
	check("Abklatschen auf Host",other.highfive_t>0.)
	await wait(1.3)
	var tape_before:int=game.tape
	game.ask("req_friend_action",[pid,"tape"])
	check("Tape kostet einen Streifen",game.tape==tape_before-1 and game.friend_tape.has(pid))
	await until(func()->bool:return not game.friend_tape.has(pid),10)
	check("Mitspieler kann sich aus Tape lösen",not game.friend_tape.has(pid))
	await wait(2.2)
	p=other.global_position
	_view(p+Vector3(0,.05,.95),p+Vector3.UP)
	await wait(.3)
	game.ask("req_friend_action",[pid,"carry"])
	await until(func()->bool:return game.players.has(pid) and game.players[pid].state==Player.RAG,3)
	check("Wacher Mitspieler wird tragbar",game.held(1)==pid and other.state==Player.RAG)
	game.props[1].appear(Transform3D(Basis.IDENTITY,game.me().global_position+Vector3(1.,.35,0)))
	game.ask("req_put",["barrow",0])
	check("Mitspieler in Schubkarre gesetzt",game.cargo==pid)
	await wait(.75)
	game.ask("req_grab",[pid])
	check("Mitspieler wieder aus Karre",game.held(1)==pid and game.cargo==0)
	game.ask("req_drop",[Vector3(2.,2.,0.)])
	check("Mitspieler aus der Hand geworfen",game.held(1)==0)
	await until(func()->bool:return game.players.has(pid) and game.players[pid].state==Player.WALK,12)
	p=other.global_position
	_view(p+Vector3(0,.05,.8),p+Vector3.UP)
	await wait(.3)
	game.ask("req_friend_action",[pid,"shove"])
	await until(func()->bool:return game.players.has(pid) and game.players[pid].state==Player.RAG,3)
	check("Schubser wirft Mitspieler um",game.players.has(pid) and game.players[pid].state==Player.RAG)
	await wait(3.)
	finished+=1


func _friend_join()->void:
	game.quiet=true
	game.start_join("Freundclient","127.0.0.1")
	await until(func()->bool:return game.me()!=null,35)
	check("Freundclient verbunden",game.me()!=null)
	if not game.me():return
	var id:int=game.me().id
	await until(func()->bool:return game.me().highfive_t>0.,12)
	check("Client sieht Abklatschgeste",game.me().highfive_t>0.)
	await until(func()->bool:return game.friend_tape.has(id),12)
	await wait(.12)
	check("Client sieht Tape-Effekt und sichtbare Bänder",game.friend_tape.has(id) and game.me()._friend_bands.visible)
	game.ask("req_friend_action",[id,"free"])
	await until(func()->bool:return not game.friend_tape.has(id),8)
	check("Client reißt Tape ab",not game.friend_tape.has(id))
	await until(func()->bool:return game.holders(id).size()>0,12)
	check("Client wird getragen",not game.holders(id).is_empty())
	await until(func()->bool:return game.cargo==id,6)
	check("Client sieht sich in Schubkarre",game.cargo==id)
	await until(func()->bool:return game.cargo!=id and game.holders(id).is_empty(),6)
	check("Client wird geworfen",game.me().state==Player.RAG)
	await until(func()->bool:return game.me().state==Player.WALK,12)
	await until(func()->bool:return game.me().state==Player.RAG,8)
	check("Client sieht echten Schubser",game.me().state==Player.RAG)
	await wait(3.0)
	finished+=1


func _event_view(index:int)->void:
	var p:Vector3=game.events.ACTIONS[index]
	_view(p+Vector3(0,.05,.95),p+Vector3.UP)


func _event_test()->void:
	game.quiet=true
	game.start_solo("Ereignisse")
	await wait(.25)
	var e=game.events
	var unique:Dictionary={}
	for k in e.deck: unique[k]=true
	check("Acht verschiedene Zwischenfälle im gemischten Deck",unique.size()==8 and e.TIMES.size()==8)
	e.begin(0)
	check("Stromausfall schaltet echte Lichter und Fahrt",game.world.power<.2 and game.car.level==0)
	_event_view(0)
	await wait(.12)
	game.ask("req_event_action",[0])
	check("Sicherung durch Spieler repariert",e.current==-1 and game.world.power==1.)
	game.money=100
	e.begin(1)
	game.lying=2
	e.finish(false)
	check("TÜV zieht sichtbare Solostrafen ab (2 Gäste, 30 €)",game.money==70)
	e.begin(2)
	check("JGA bringt echte Besucher",game._line.size()>=4)
	e.finish(false)
	e.begin(3)
	var start: Vector3=e._boar_at()
	await wait(.8)
	check("Wildschwein bewegt sich durch den Platz",e.boar.visible and e._boar_at().distance_to(start)>1.)
	game.me().place(e._boar_at(),0.)
	e.tick(.016)
	check("Wildschwein wirft einen Spieler um",game.me().state==Player.RAG)
	game.me().place(Vector3(-52,.05,1.6),0.)
	e.finish(false)
	e.begin(4)
	check("Sturm aktiviert Regen",game.world.raining)
	game.carts[0].speed=3.0
	var wobble_before:float=game.carts[0].wobble
	e.gust_time=.001
	e.tick(.02)
	check("Windböe bringt Cart ins Wackeln",game.carts[0].wobble>wobble_before)
	game.carts[0].reset()
	e.finish(false)
	check("Regen beendet sich",not game.world.raining)
	e.begin(5)
	var before: int=game.money
	game.earned+=32
	e.finish(false)
	check("Wartungsbonus zahlt sich tatsächlich aus",game.money==before+35)
	e.begin(6)
	var tape_before: int=game.tape
	_event_view(2)
	await wait(.15)
	game.ask("req_event_action",[2])
	check("Tape-Ereignis gibt zwei Streifen",game.tape==tape_before+2)
	e.begin(7)
	var loose:=0
	for k in game.car.seat:
		if k==game.car.LOOSE:loose+=1
	check("Materialermüdung lockert echte zwei Sitze",loose>=2)
	e.finish(false)
	check("Acht Zwischenfälle gezählt",e.triggered==8)
	e.begin(0)
	check("Soloschicht hat lokale Notsicherung",e.active_action(3) and e.local_fuse.visible)
	var at:=Vector3.ZERO
	for sp in game.world.spots:
		if sp["kind"]=="event_action" and sp["arg"]==3:at=sp["node"].global_transform*sp["off"];break
	# Actual E08 spot missed during the drop from the path edge.
	_view(Vector3(-56.24994,.651678,2.675896),at)
	await wait(.28)
	var target:Dictionary=game.me().find_target()
	check("Notsicherung beim Heruntertreten von der Kante erreichbar",target.get("kind","")=="event_action" and target.get("arg",-1)==3)
	_event_view(3)
	await wait(.12)
	game.ask("req_event_action",[3])
	check("Notsicherung am Drehwurm repariert",e.current==-1 and game.world.power==1.)
	game.crew_peak=2
	game.money=100
	e.begin(1)
	game.lying=2
	e.finish(false)
	check("Zweiercrew hat ursprüngliche TÜV-Strafe (2 Gäste, 60 €)",game.money==40)
	finished+=1


func _emergency_net(slot:int)->void:
	game.quiet=true
	if slot==0:
		game.start_host("Notstrom Host")
		await until(func()->bool:return game.names.size()==2,40)
		check("Notstrom Host verbunden",game.names.size()==2)
		game.events.begin(0)
		check("Hauptsicherung sofort benutzbar, lokale gesperrt",game.events.active_action(0) and not game.events.active_action(3))
		var guidance:Dictionary=game.events.suggested_fuse()
		check("Beide am Drehwurm: naher Notstrom trotz Wartezeit schneller als Hof",guidance.get("index",-1)==3 and float(guidance.get("eta",99.))<game.events.fuse_time(game.me().position.distance_to(game.events.ACTIONS[0])))
		await wait(5.)
		check("Frühe lokale Anfrage hat Stromausfall nicht aufgehoben",game.events.current==0 and game.world.power<.2)
		await until(func()->bool:return game.events.emergency_ready() and game.events.local_fuse.visible,13.)
		check("Echte zwölf Sekunden schalten vorhandenen Notstrom frei",game.events.current==0 and game.events.local_fuse.visible and game.events.active_action(3))
		await until(func()->bool:return game.events.current==-1,9.)
		check("Host übernimmt tatsächliche lokale Client-Reparatur",game.events.current==-1 and game.world.power==1.)
		await until(func()->bool:return game.names.size()==1,8.)
	else:
		game.start_join("Notstrom Gast","127.0.0.1")
		await until(func()->bool:return game.me()!=null and game.events.current==0,40)
		check("Client sieht Ausfall und noch gesperrte lokale Sicherung",game.events.current==0 and not game.events.active_action(3))
		_event_view(3)
		await wait(.6)
		game.ask("req_event_action",[3])
		await wait(.6)
		check("Client kann Notstrom nicht zu früh erzwingen",game.events.current==0 and game.world.power<.2)
		await until(func()->bool:return game.events.emergency_ready() and game.events.local_fuse.visible,16.)
		await wait(.12)
		check("Lokales Notstrommodell und HUD im Koop erscheinen",game.events.active_action(3) and game.hud._buff.text.contains("Notstrom"))
		await wait(.8)
		game.ask("req_event_action",[3])
		await until(func()->bool:return game.events.current==-1,4.)
		check("Client sieht vom Host reparierten Strom vor Timeout",game.events.current==-1 and game.world.power==1.)
		await wait(.6)
	finished+=1


func _event_host()->void:
	game.quiet=true
	game.start_host("Eventhost")
	await until(func()->bool:return game.names.size()==2,40)
	check("Eventhost verbunden",game.names.size()==2)
	game.events.begin(0)
	check("Host bestimmt Stromausfall",game.world.power<.2)
	check("Host spielt Stromausfall-Durchsage",game.parkton.last_announcement==1)
	check("Koop-Notstrom ist anfangs noch gesperrt",not game.events.active_action(3) and not game.events.local_fuse.visible)
	await until(func()->bool:return game.hud.fuse_status(1).contains("Eventclient"),4.)
	check("Host sieht den nächsten tatsächlichen Mitspieler zur Sicherung",game.hud.fuse_status(1).contains("Eventclient"))
	await until(func()->bool:return game.events.current==-1,18)
	check("Host sieht durch Client reparierte Sicherung",game.world.power==1. and game.events.current==-1)
	await wait(.8)
	game.earned=100
	game.money=100
	game.events.begin(5)
	game.earned+=14
	game.money+=14
	game.push()
	await wait(3.)
	check("Host-Bonus behält Anfangseinnahmen",game.events.current==5 and game.events.base_earned==100)
	finished+=1


func _event_join()->void:
	game.quiet=true
	game.start_join("Eventclient","127.0.0.1")
	await until(func()->bool:return game.me()!=null,35)
	check("Eventclient verbunden",game.me()!=null)
	await until(func()->bool:return game.events.current==0,20)
	check("Client sieht Host-Stromausfall",game.world.power<.2)
	await wait(.25)
	check("Client hört dieselbe Host-Durchsage",game.parkton.last_announcement==1)
	_event_view(0)
	await wait(.8)
	check("Sicherungs-HUD zeigt dem nächsten Client seine Entfernung",game.hud.fuse_status(game.me().id).contains("Du") and game.hud.fuse_status(game.me().id).contains(" m"))
	game.ask("req_event_action",[0])
	await until(func()->bool:return game.events.current==-1,12)
	check("Client sieht reparierten Zustand",game.world.power==1. and game.events.current==-1)
	await until(func()->bool:return game.events.current==5 and game.earned==114,10)
	await wait(.2)
	check("Client erhält Bonus-Startwert und echte Differenz",game.events.base_earned==100 and game.hud._buff.text.contains("14 / 30"))
	finished+=1


func _guest_test()->void:
	game.quiet=true
	game.start_solo("Gäste")
	await wait(.25)
	var profiles:Dictionary={}
	for a in game.actors:
		profiles[a.persona()["name"]]=a.persona()
	check("Acht unterscheidbare Gast-Persönlichkeiten",profiles.size()==8)
	check("Oma ungeduldig, Metaller geduldig",profiles["Oma"]["patience"]<profiles["Metaller"]["patience"])
	check("JGA schneller übel als Metaller",profiles["JGA"]["nausea"]>profiles["Metaller"]["nausea"]*2.)
	check("Kraftsportler schwerer zu tragen",profiles["Kraftsportler"]["carry"]<profiles["Tourist"]["carry"])
	var thief:Actor=game.actors[3]
	thief.arrive(Vector3(-45.6,.05,1.))
	thief.wait=20.
	thief.behavior_clock=0.
	game.money=50
	_view(Vector3(-59,.05,4),Vector3(-59,1.2,0))
	await wait(.1)
	game._guest_macke(thief,0.)
	check("Anzugtyp klaut echtes Geld",thief.state==Actor.THIEF and thief.stolen_cash>0 and game.money<50)
	_view(thief.global_position+Vector3(0,.05,1.),thief.centre())
	await wait(.1)
	game.ask("req_grab",[thief.code()])
	check("Gestohlenes Geld durch Packen gerettet",game.money==50 and thief.stolen_cash==0)
	game.ask("req_drop",[Vector3.ZERO])
	var tourist:Actor=game.actors[2]
	tourist.arrive(Vector3(-45.6,.05,2.))
	tourist.wait=20.
	tourist.behavior_clock=0.
	game._guest_macke(tourist,0.)
	check("Tourist verläuft sich mit neuem Ziel",tourist.state==Actor.LOST)
	tourist.t=18.
	game._guests_tick(.1)
	check("Tourist findet wieder zur Schlange",tourist.state==Actor.QUEUE)
	var party:Actor=game.actors[5]
	party.arrive(Vector3(-45.3,.05,2.6))
	party.wait=12.
	party.behavior_clock=0.
	game._guest_macke(party,0.)
	check("JGA erbricht sich in Schlange",party.misbehaved and party.sick_t>0.)
	check("Sprechblase mit typischem Spruch",party.speech.text.length()>0 and party.speech_t>0.)
	finished+=1


func _guest_net_host()->void:
	game.quiet=true
	game.start_host("Gast-Host")
	await until(func()->bool:return game.names.size()==2,40)
	check("Gast-Host verbunden",game.names.size()==2)
	var guest:Actor=game.actors[0]
	guest.arrive(Vector3(-45.6,.05,2.))
	await wait(1.)
	game.rpc("guest_line",0,"FRÜHER WAR DAS BILLIGER!")
	await wait(.25)
	check("Host sieht Spruch",guest.speech.text=="FRÜHER WAR DAS BILLIGER!")
	await wait(4.)
	finished+=1


func _guest_net_join()->void:
	game.quiet=true
	game.start_join("Gast-Client","127.0.0.1")
	await until(func()->bool:return game.me()!=null,35)
	check("Gast-Client verbunden",game.me()!=null)
	await until(func()->bool:return game.actors[0].speech.text=="FRÜHER WAR DAS BILLIGER!",12)
	check("Client sieht hostgesteuerten Gast-Spruch",game.actors[0].speech.text=="FRÜHER WAR DAS BILLIGER!")
	finished+=1


func _side_view(i:int,repair:bool=false)->void:
	var p:Vector3=game.side.REPAIRS[i] if repair else game.side.CONTROLS[i]
	_view(p+Vector3(0,.05,.95),p+Vector3.UP*.8)


# Physical player input (same path as F5), never set repair progress directly.
func _repair_circle(key:int,finish_at:=.96,max_time:=12.)->void:
	var p:Player=game.me()
	Input.action_press("use")
	await wait(.18)
	var angle:=0.
	var time:=0.
	while time<max_time and game.repair._fault(key) and game.repair.turn_value(key)<finish_at and p.state in [Player.WALK,Player.HANG]:
		angle+=4.65/60.;time+=1./60.
		p.look(Vector2.from_angle(angle)*12.)
		await get_tree().physics_frame
	Input.action_release("use")
	await wait(.45)

func _repair_brake()->void:
	Input.action_press("use")
	await until(func()->bool:return game.repair.brake_lock>=3.,4.5)
	Input.action_press("forward")
	await until(func()->bool:return game.side.states[0]["repair"]==2,7.)
	Input.action_release("forward");Input.action_release("use")
	await wait(.22)

func _cable_view(pin:int)->void:
	var point:=Vector3.ZERO
	for sp in game.world.spots:
		if sp["kind"]=="repair_cable" and sp["arg"]==pin:point=sp["node"].global_transform*sp["off"];break
	_view(game.side.REPAIRS[2]+Vector3(0,.05,1.38),point)
	await wait(.25)
	var p:Player=game.me()
	var dir:=point-p.cam.global_position
	var yaw:=atan2(-dir.x,-dir.z)
	var pitch:=atan2(dir.y,Vector2(dir.x,dir.z).length())
	p.look(Vector2(wrapf(p.yaw-yaw,-PI,PI),p.pitch-pitch)/(.0024*maxf(.35,game.hud.sensitivity)))
	await wait(.12)
	print("  Kabelziel ",pin," getroffen ",p.find_target())

func _repair_wires()->void:
	for wire in 3:
		for pin in [wire,3+game.repair.PLUGS.find(wire)]:
			await _cable_view(pin)
			check("Kabelanschluss %d gezielt"%pin,game.me().find_target().get("kind","")=="repair_cable" and game.me().find_target().get("arg",-1)==pin)
			await tap("use")
			await wait(.42)

func _physical_repair_test()->void:
	game.quiet=true;game.start_solo("Werkstatt")
	await wait(.25)
	var car:Carousel=game.car
	check("Drei Pfusch-Gegenstände und Ersatzschraube im Spiel",game.props.size()==27 and game.props[23].active and game.props[24].active and game.props[25].active and game.props[26].kind=="schraube")
	car.seat[0]=Carousel.LOOSE
	game.ask("req_fix",[0])
	check("Alte Sofort-Anfrage repariert nie aus der Ferne",car.seat[0]==Carousel.LOOSE and not game.repair.has_session(1,0))
	_view(car.seat_foot(0),car.seat_pos(0));await wait(.22)
	Input.action_press("use");await wait(.8);Input.action_release("use");await wait(.2)
	check("E allein repariert nicht",car.seat[0]==Carousel.LOOSE and game.repair.turn_value(0)<.06)
	await _repair_circle(0,.32,5.)
	check("Zu wenig Drehung ist nur kurz Pfusch",car.seat[0]==Carousel.TAPED and game.repair.patch[0]==5 and car.tape_t[0]<17.)
	car.tape_t[0]=.005;await wait(.15)
	check("Lockerer Pfusch läuft sichtbar ab",car.seat[0]==Carousel.LOOSE and game.repair.patch[0]==0)
	await _repair_circle(0,1.3,12.)
	check("Zu viel Drehung schleudert die Schraube",game.props[26].active and car.seat[0]==Carousel.LOOSE and game.repair.turn_value(0)<.06)
	await _repair_circle(0,.96,12.)
	check("Beim Knarzen loslassen repariert wirklich",car.seat[0]==Carousel.OK)
	for kind in range(2,5):
		var idx:int=kind+21
		game.props[idx].appear(Transform3D(Basis.IDENTITY,game.me().global_position+Vector3.UP*.8))
		game.ask("req_grab",[game.props[idx].code()])
		car.seat[0]=Carousel.LOOSE
		_view(car.seat_foot(0),car.seat_pos(0));await wait(.2)
		game.ask("req_repair",["patch",0])
		check("%s bleibt physisch am kaputten Sitz"%game.repair.PATCH_NAMES[kind],car.seat[0]==Carousel.TAPED and game.repair.patch[0]==kind and not game.props[idx].active and game.held(1)==0)
		car.tape_t[0]=.005;await wait(.12)
	# Out-of-range and non-finite messages cannot invoke a side repair or touch seat arrays.
	for k in [-100,12,99,104,99999]:game.ask("req_repair",["begin",k]);game.ask("req_repair",["turn",k,INF,true]);game.ask("req_repair",["hit",k])
	check("Ungültige Reparaturanfragen ignoriert",game.repair.sessions.is_empty())
	game.ask("req_hang",[0]);await wait(.2)
	game.repair.grips[1]=.08;game.repair.grip_pressed[1]=0.;await until(func()->bool:return game.hang_of(1)<0,2.)
	check("Host entscheidet bei verlorener Griffkraft",game.hang_of(1)<0)
	game.start_solo("Spukfehler")
	await wait(.3)
	game.side.fail(2,false)
	_side_view(2);await wait(.2);game.ask("req_side_control",[2,-1])
	await _cable_view(0);await tap("use");await wait(.55)
	# Socket 3 belongs to blue, not red.
	await _cable_view(3);await tap("use");await wait(.32)
	check("Falsches Kabel schlägt Spieler um und kehrt Spuk um",game.side.states[2]["reverse"] and game.side.states[2]["reverse_t"]>0. and game.me().state==Player.RAG)
	finished+=1


func _physical_repair_host()->void:
	game.quiet=true;game.start_host("Schrauber")
	await until(func()->bool:return game.names.size()==2,32)
	check("Reparatur-LAN verbunden",game.names.size()==2)
	var peer:=0
	for id in game.names:
		if id!=1:peer=id
	game.car.seat[0]=Carousel.LOOSE;game.push()
	await until(func()->bool:return game.repair.braces.has(peer),12.)
	check("Host sieht Mitspieler am lockeren Sitz halten",game.repair.braced(0))
	_view(game.car.seat_foot(0),game.car.seat_pos(0));await wait(.25);await _repair_circle(0)
	check("Mit Festhalter gemeinsam repariert",game.car.seat[0]==Carousel.OK)
	game.side.fail(0,false)
	_side_view(0,true);await wait(.4)
	Input.action_press("use")
	var began:=Time.get_ticks_msec()
	await until(func()->bool:return game.side.states[0]["repair"]==2,12.)
	Input.action_release("use")
	check("Zwei echte Spieler lösen Bremse zusammen",game.side.states[0]["repair"]==2 and Time.get_ticks_msec()-began<10000)
	_side_view(0);await wait(.4);game.ask("req_side_control",[0,1])
	await wait(.6)
	# Host hängt, Client hält an den Beinen. Griff fällt ohne Sicherung aus.
	_view(game.car.seat_foot(0),game.car.seat_pos(0));await wait(.12)
	game.ask("req_hang",[0]);Input.action_press("run")
	await until(func()->bool:return game.repair.supported(1),10.)
	check("Host sieht echte Bein-Sicherung",game.repair.supported(1))
	await wait(.5)
	Input.action_release("run");game.ask("req_leave",[])
	await wait(1.)
	finished+=1

func _physical_repair_join()->void:
	game.quiet=true;game.start_join("Festhalter","127.0.0.1")
	await until(func()->bool:return game.me()!=null,35)
	check("Reparaturclient verbunden",game.me()!=null)
	await until(func()->bool:return game.car.seat[0]==Carousel.LOOSE,12.)
	_view(game.car.seat_foot(0)+Vector3(.1,0,.2),game.car.seat_pos(0));await wait(.45)
	Input.action_press("friend_tape")
	await until(func()->bool:return game.car.seat[0]==Carousel.OK,14.)
	Input.action_release("friend_tape")
	check("Client sieht gemeinsam fertigen Sitz",game.car.seat[0]==Carousel.OK)
	await until(func()->bool:return game.side.states[0]["fault"],10.)
	_side_view(0,true);await wait(.5)
	Input.action_press("use");Input.action_press("forward")
	await until(func()->bool:return game.side.states[0]["repair"]==2,12.)
	Input.action_release("use");Input.action_release("forward")
	check("Client sieht zu zweit gelöste Bremse",game.side.states[0]["repair"]==2)
	await until(func()->bool:return game.hang_of(1)>=0,12.)
	var k:int=game.hang_of(1)
	if k>=0:
		var legs:Vector3=game.hang_xf(k).origin-Vector3.UP*1.05
		_view(game.car.seat_foot(k),legs);await wait(.35)
		# Real reliable requests for the host's moving-leg reach validation.
		var start:=Time.get_ticks_msec()
		while Time.get_ticks_msec()-start<2500 and game.hang_of(1)>=0:
			game.ask("req_repair",["help",1]);await wait(.16)
			if game.repair.supported(1):break
	check("Client sieht Bein-Sicherung im Hostzustand",game.repair.supported(1))
	await wait(1.)
	finished+=1


func _side_test()->void:
	game.quiet=true
	game.start_solo("Nebenfahrten")
	await wait(.25)
	for i in 3:
		_side_view(i)
		await wait(.1)
		game.ask("req_side_control",[i,1])
		await wait(.65)
		var s:Dictionary=game.side.states[i]
		check("%s fährt mit Gästen"%game.side.NAMES[i],s["level"]==1 and s["motion"]>0.0 and s["riders"].size()==2)
		var previous:int=game.money
		s["cycle"]=16.
		s["time"]=25.
		s["motion"]=TAU*.75 if i==0 else 0.0
		await wait(.15)
		check("%s nimmt echtes Fahrgeld ein"%game.side.NAMES[i],game.money>=previous+16)
		# Erhöhtes Tempo löst einen echten Fehler aus.
		game.ask("req_side_control",[i,1])
		game.ask("req_side_control",[i,1])
		await wait(.2)
		var candidate:int=s["riders"][0]
		s["wear"]=.999
		await until(func()->bool:return bool(s["fault"]),2)
		check("%s Panne und Teilflug"%game.side.NAMES[i],s["fault"] and s["level"]==0 and game.side.part(i).active)
		check("%s wirft Gast raus"%game.side.NAMES[i],game.actors[candidate].state==Actor.RAG)
		if i==0:check("Riesenrad-Pult weist zur Wartung statt falschem Halten",game.side.control_hint(i,1).contains("Wartungsbock") and not game.side.control_hint(i,1).contains("[E halten]"))
		if i==2:
			check("Spuk-Pult erklärt echten ersten Reparaturschritt",game.side.control_hint(i,1).contains("[R] Sicherung aus"))
			game.ask("req_side_control",[i,-1])
			check("Geisterbahn Sicherung abgeschaltet",s["repair"]==1)
		_side_view(i,true)
		await wait(.15)
		if i==1:
			game.ask("req_grab",[game.side.part(i).code()])
			check("Wilde Hilde Ersatzteil aufgenommen",game.held(1)==game.side.part(i).code())
			check("Kettenträger sieht tatsächliche Einsetz-Taste",game.side.repair_hint(i,1,true)=="[E] Kettenteil einsetzen")
		if i==0:await _repair_brake()
		elif i==1:await _repair_circle(101)
		else:await _repair_wires()
		check("%s korrekt repariert"%game.side.NAMES[i],s["repair"]==2)
		check("%s: Neustart nur am richtigen Pult"%game.side.NAMES[i],game.side.repair_hint(i,1,true)=="Zum Pult · Neustart" and game.side.control_hint(i,1).contains("[E] Neu starten"))
		_side_view(i)
		await wait(.2)
		game.ask("req_side_control",[i,1])
		check("%s zurückgesetzt"%game.side.NAMES[i],not s["fault"])
		# Kontrolle aus der Ferne darf keine Nebenfahrt aktivieren.
		_view(Vector3(-52,.05,1.6),Vector3(-52,1.2,-.9))
		await wait(.1)
		game.ask("req_side_control",[i,1])
		check("%s Host verweigert Fernbedienung"%game.side.NAMES[i],s["level"]==0)
	finished+=1


func _side_host_test()->void:
	game.quiet=true
	game.start_host("Fahrhost")
	await until(func()->bool:return game.names.size()==2,40)
	check("Fahrhost verbunden",game.names.size()==2)
	await until(func()->bool:return game.side.states[0]["level"]==1,20)
	check("Host entscheidet über Riesenradtempo",game.side.states[0]["level"]==1)
	await wait(.8)
	check("Host setzt echte Besucher in Gondeln",game.side.states[0]["riders"].size()==2)
	game.side.fail(0,true)
	await until(func()->bool:return not game.side.states[0]["fault"],20)
	check("Client löst Panne und Host setzt zurück",not game.side.states[0]["fault"])
	await until(func()->bool:return game.side.states[1]["level"]==1,20)
	check("Hilde vom realen Client gestartet",game.side.states[1]["level"]==1)
	game.side.fail(1,false)
	check("Host setzt tatsächliches Kettenteil in die Welt",game.side.part(1).active and game.side.states[1]["fault"])
	var peer:=0
	for id in game.players:
		if id!=1:peer=id
	var code:int=game.side.part(1).code()
	await until(func()->bool:return game.held(peer)==code,12)
	check("Client nimmt das verlorene Kettenteil tatsächlich auf",game.held(peer)==code)
	await until(func()->bool:return int(game.side.states[1]["repair"])==2,12)
	check("Host setzt Kette ein, Hand frei, Teil weg",game.side.states[1]["repair"]==2 and game.held(peer)==0 and not game.side.part(1).active)
	await until(func()->bool:return not game.side.states[1]["fault"],12)
	check("Hilde durch denselben Client neu gestartet",not game.side.states[1]["fault"])
	await wait(3.)
	finished+=1


func _side_join_test()->void:
	game.quiet=true
	game.start_join("Fahrgast","127.0.0.1")
	await until(func()->bool:return game.me()!=null,35)
	check("Fahrgast verbunden",game.me()!=null)
	if not game.me():return
	_side_view(0)
	await wait(.75)
	game.ask("req_side_control",[0,1])
	await until(func()->bool:return game.side.states[0]["level"]==1,15)
	check("Client sieht Hosttempo",game.side.states[0]["level"]==1)
	await until(func()->bool:return game.side.states[0]["fault"],15)
	check("Client sieht Radpanne",game.side.states[0]["fault"])
	_side_view(0,true)
	await wait(.75)
	await _repair_brake()
	await until(func()->bool:return game.side.states[0]["repair"]==2,5)
	check("Client sieht gelöste Bremse",game.side.states[0]["repair"]==2)
	_side_view(0)
	await wait(.75)
	game.ask("req_side_control",[0,1])
	await until(func()->bool:return not game.side.states[0]["fault"],12)
	check("Client sieht reparierten Zustand",not game.side.states[0]["fault"])
	_side_view(1)
	await wait(.75)
	game.ask("req_side_control",[1,1])
	await until(func()->bool:return game.side.states[1]["fault"],15)
	check("Client sieht echte Hilde-Kettenpanne",game.side.states[1]["fault"])
	var began:=Time.get_ticks_msec()
	var part:Node=game.side.part(1)
	await until(func()->bool:return part.active,2.)
	var frames_waited:float=float(Time.get_ticks_msec()-began)/1000.
	check("Kettenteil erreicht Client in %.3f s nach Panne"%frames_waited,part.active)
	check("Client sieht Holhinweis statt falscher Einsetztaste",game.side.control_hint(1,game.me().id).contains("Kettenteil holen"))
	_side_view(1,true)
	await wait(.75)
	game.ask("req_grab",[part.code()])
	await until(func()->bool:return game.held(game.me().id)==part.code(),6.)
	check("Client sieht getragenes Originalteil",game.held(game.me().id)==part.code() and game.side.repair_hint(1,game.me().id,true)=="[E] Kettenteil einsetzen")
	await _repair_circle(101)
	await until(func()->bool:return game.side.states[1]["repair"]==2 and game.held(game.me().id)==0,5.)
	check("Client sieht eingesetzte Kette und freie Hand",game.side.states[1]["repair"]==2 and game.held(game.me().id)==0)
	_side_view(1)
	await wait(.75)
	game.ask("req_side_control",[1,1])
	await until(func()->bool:return not game.side.states[1]["fault"],6.)
	check("Client sieht Hilde-Neustart nach echter Reparatur",not game.side.states[1]["fault"])
	finished+=1


func _zone_test() -> void:
	game.quiet=true
	game.start_solo("Zonentest")
	await wait(.25)
	var world=game.world
	var decor=world.zone_decor
	for name in ["RiesenradDekor","AchterbahnDekor","GeisterbahnDekor","BudenDekor","BetriebshofDekor","EingangDekor"]:
		var zone:Node3D=decor.zones[name]
		check("Ort ausgestattet: "+name,zone.find_children("*","MeshInstance3D",true,false).size()>=4 and zone.find_children("*","Label3D",true,false).size()>=2)
	check("Sichtbare Accent-Fluter",decor.find_children("*","SpotLight3D",true,false).size()>=7)
	check("Alle Schilder an den Buden",decor.zones["BudenDekor"].find_children("*","Label3D",true,false).size()==16)
	var clean:=true
	for spot in world.spots:
		if decor.is_ancestor_of(spot["node"]): clean=false
	check("Keine neuen Spielspots durch Dekor",clean and not world.spots.is_empty())
	finished+=1


func _forest_test() -> void:
	game.quiet=true
	game.start_solo("Waldtest")
	await wait(.25)
	var world=game.world
	var bush: ArrayMesh=world.ufer.meshes["busch_nah"]
	var grass: ArrayMesh=world.ufer.meshes["gras_nah"]
	check("Blattgeometrie statt Pyramiden",bush.surface_get_array_len(0)>800)
	check("Gebogene Grashalme",grass.surface_get_array_len(0)==16*3*3)
	check("Runde Lichterketten",world._festoon_lamps>=100)
	check("Glühwürmchen instanziert",world._fireflies.multimesh.instance_count>60)
	game.hud.set_quality(0)
	check("Niedrig ohne Glühwürmchen",not world._fireflies.visible)
	game.hud.set_quality(2)
	check("Hoch mit Glühwürmchen",world._fireflies.visible)
	check("Bachrand-Mesh vorhanden",world.gelaende.find_child("BachOberflaeche",false,false)!=null)
	check("Brücken bleiben befahrbar",absf(world.ground_height(-18.,-10.))<.08)
	finished+=1


func _looktest() -> void:
	game.quiet=true
	game.start_solo("Looktest")
	await wait(.25)
	var world=game.world
	var custom_count:=0
	var light_count:=0
	var panel_found:=false
	for mi: MeshInstance3D in world.find_children("*","MeshInstance3D",true,false):
		if mi.material_override is StandardMaterial3D and mi.material_override.albedo_texture == preload("res://assets/grafik/geisterfassade.svg"):
			panel_found=true
		for i in mi.mesh.get_surface_count() if mi.mesh else 0:
			var mat:=mi.get_surface_override_material(i)
			if mat is ShaderMaterial:
				if mat.shader == preload("res://shaders/kirmes/oberflaeche.gdshader"):
					custom_count+=1
				elif mat.shader == preload("res://shaders/kirmes/fahrlicht.gdshader"):
					light_count+=1
	check("Materialstruktur an Park und Fahrgeschäft",custom_count>40)
	check("Fahrt- und Stromlicht erhalten",light_count>10)
	check("Geisterbahn-Fassade importiert und im Spiel",panel_found)
	var detailed: ArrayMesh=world.ufer.meshes["fichte"]
	var simple: ArrayMesh=world.ufer.meshes["fichte_fern"]
	var high_count:=detailed.surface_get_array_len(0)/3
	var low_count:=simple.surface_get_array_len(0)/3
	check("Detaillierte und sparsame Baumgeometrie (%d / %d Dreiecke)" % [high_count,low_count],high_count>low_count*2 and high_count<1400)
	var tree: MultiMeshInstance3D
	var close_tree: MultiMeshInstance3D
	for g in world.ufer.batches:
		if g.get_meta("tree"):
			if g.get_meta("near") and close_tree==null: close_tree=g
			elif not g.get_meta("near") and tree==null: tree=g
	var near_count: int=close_tree.multimesh.mesh.surface_get_array_len(0)/3
	check("Nahbaum mit echten Zweigen (%d Dreiecke)" % near_count,near_count>high_count*3 and near_count<9000)
	game.hud.set_quality(0)
	check("Niedrig verwendet vereinfachten Baum",tree.multimesh.mesh==simple and not close_tree.visible and tree.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	check("Niedrig: originale einfache Brückengeometrie",world._bevel_parts[0][0].mesh==world._bevel_parts[0][1])
	game.hud.set_quality(2)
	check("Hoch verwendet detaillierten Baum",tree.multimesh.mesh==detailed and close_tree.visible and close_tree.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
	check("LOD: gleicher Übergang und gleiche Instanzzahl",is_equal_approx(tree.visibility_range_begin,close_tree.visibility_range_end) and tree.multimesh.instance_count==close_tree.multimesh.instance_count)
	check("Hoch: abgerundete Brückengeometrie",world._bevel_parts[0][0].mesh==world._bevel_parts[0][2])
	var photo_materials:=0
	for name in ["gras","weg","matsch","fels","rinde","holz"]:
		var texture:Texture2D=load("res://assets/grafik/pbr/"+name+"_farbe.jpg")
		var nr:Texture2D=load("res://assets/grafik/pbr/"+name+"_nr.jpg")
		if texture and nr and texture.get_width()==1024 and nr.get_width()==1024: photo_materials+=1
	check("Sechs fotografische PBR-Texturpaare importiert",photo_materials==6)
	check("Spiegel-Fix-Schichten erhalten",world.refl_cam.cull_mask & 8 != 0 and world.refl_cam.cull_mask & 16 == 0)
	finished+=1


func _look_shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	game.quiet=true
	game.start_solo("Kamera")
	game.hud._ui.hide()
	game.me().lamp_on=false
	game.hud.set_quality(2)
	game.time_left=game.DAY_TIME*.28
	game.world.dawn=.17
	var views:=[
		["01-drehwurm",Vector3(-42,2.1,2),Vector3(-52,3.1,-10)],
		["02-pult",Vector3(-52,1.72,.8),Carousel.PANEL+Vector3(0,1.2,0)],
		["03-waldweg",Vector3(-57,1.9,-39),Vector3(-55,2.3,-57)],
		["04-bruecke",Vector3(-10,1.82,-10),Vector3(-37,2,-10)],
		["05-geisterbahn",Vector3(-55,2,-52),Vector3(-55,4,-63)],
		["06-bach",Vector3(-15,2.2,-16),Vector3(-20,-.55,-24)],
		["07-riesenrad",Vector3(49,2.1,-7),Vector3(63,5.4,4)],
		["08-betriebshof",Vector3(-2,2.4,-24),Vector3(8,1.2,-32)]]
	for entry in views:
		var cam:=Camera3D.new()
		cam.fov=64
		cam.near=.07
		game.add_child(cam)
		cam.position=game.world.safe_ground(entry[1],entry[1].y)
		cam.look_at(entry[2])
		cam.current=true
		await RenderingServer.frame_post_draw
		await _snap(dir,entry[0])
		_render_metrics()
		cam.queue_free()
	finished+=1


func _render_metrics() -> void:
	var lights := 0
	var shadowed := 0
	for l: Light3D in get_tree().root.find_children("*", "Light3D", true, false):
		if l.is_visible_in_tree() and l.light_energy > .01:
			lights += 1
			if l.shadow_enabled:
				shadowed += 1
	print("METRIK Draw Calls ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " / Primitives ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " / Lichter ", lights, " / Schattenlichter ", shadowed)


func _grafik_shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	game.quiet = true
	game.start_solo("Kalle")
	game.hud.set_quality(2)
	game.me().lamp_on = false
	game.world.dawn = .4
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var a: Actor = game.actors[0]
	a.home(Vector3(-52, .05, 2.5))
	await wait(.4)
	var q: Vector3 = a.global_position
	var front: Vector3 = -a.global_basis.z
	_view(q + front*2.2, q + Vector3(0,1.0,0))
	await wait(.25)
	await _snap(dir,"g05_oma_neues_licht")
	for i in 12:
		var gast: Actor = game.actors[i]
		gast.home(Vector3.ZERO)
		gast.board(i)
		game.seats[i] = gast.code()
	game.car.bars = true
	_view(Vector3(-48,.05,1), Vector3(-52,4.2,-10))
	await wait(.5)
	await _snap(dir,"g06_drehwurm")
	_render_metrics()
	game.car.level = 3
	game.car.omega = 1.05
	game.car.lever_tape = true
	await wait(.4)
	_view(Vector3(-47,.05,0), Vector3(-52,3.8,-10))
	await _snap(dir,"g07_fahrt")
	game.hud.set_quality(0)
	await wait(.5)
	await _snap(dir,"g08_fahrt_niedrig")
	_render_metrics()
	finished += 1


func _werkstatttest() -> void:
	game.quiet = true
	game.start_solo("Werkstatttest")
	await wait(.5)
	var c: Carousel = game.car
	var me: Player = game.me()
	check("Drei originale sichtbare Dixi-Türen", c._dixi_tueren.slice(0,3).size() == 3 and c._dixi_tueren.slice(0,3).all(func(door):return is_instance_valid(door) and door.visible))
	check("Zwei sichtbare Not-Dixis", c._dixi_tueren.size()==5 and c._dixi_lbl.size()==5 and game.dixi==PackedInt32Array([0,0,0,0,0]))
	game.dixi[0] = 1
	await wait(.35)
	check("Tür öffnet bei Belegung", c._dixi_tueren[0].rotation.y < -.5 and c._dixi_lbl[0].text.contains("1/2"))
	await wait(.8)
	check("Tür schließt wieder", absf(c._dixi_tueren[0].rotation.y) < .15)
	game.dixi[0] = 2
	await wait(.2)
	check("Zweite Person sichtbar gezählt", c._dixi_lbl[0].text.contains("2/2"))
	game.dixi[0] = 0
	var original := {"lever":Carousel.PANEL+Vector3(0,1.25,0),"estop":Carousel.PANEL+Vector3(.42,1.13,0),"bars":Carousel.PANEL+Vector3(-.42,1.14,0),"motor":Carousel.MOTOR+Vector3(0,.6,0),"barrel":Carousel.BARREL+Vector3(0,.8,0)}
	for k in original:
		var hit := false
		for sp in game.world.spots:
			if sp["kind"] == k:
				var pos: Vector3 = sp["node"].global_transform * sp["off"]
				hit = pos.is_equal_approx(original[k])
		check("Bedienpunkt unverändert: " + k, hit)
	check("Eigene Hände/Schlüssel ausschließlich im Hand-Layer", me._wrench.find_children("*","MeshInstance3D",true,false)[0].layers == Player.LAYER_HAND and me._grip_l.find_children("*","MeshInstance3D",true,false)[0].layers == Player.LAYER_HAND)
	game.ask("req_grab",[game.props[0].code()])
	await wait(.3)
	check("Getragener Eimer: sichtbare Hände, Werkzeug weg", game.held(1) == game.props[0].code() and me._grip_l.visible and me._grip_r.visible and not me._wrench.visible and is_instance_valid(me._carried_preview))
	game.ask("req_drop",[Vector3.ZERO])
	await wait(.3)
	check("Schlüssel zurück, Hände beim Tragen ausgeblendet", me._wrench.visible and not me._grip_l.visible and not me._grip_r.visible and me._carried_preview == null)
	finished += 1


func _werkstatt_shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	game.quiet = true
	game.start_solo("Kalle")
	game.hud.set_quality(2)
	game.world.dawn = .4
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_view(Vector3(-52,.05,.22),Carousel.PANEL+Vector3(0,1.2,0))
	await wait(.4)
	await _snap(dir,"g09_pult")
	_view(Carousel.MOTOR+Vector3(-.4,.05,2.4),Carousel.MOTOR+Vector3(0,.71,0))
	game.car.heat = .88
	await wait(.4)
	await _snap(dir,"g10_motor")
	_view(Carousel.DIXI[1]+Vector3(3.2,.05,1.4),Carousel.DIXI[1]+Vector3(0,1.2,0))
	await wait(.3)
	await _snap(dir,"g11_dixis")
	_view(Vector3(7,.05,-40.6),Vector3(7,1.5,-37.2))
	await wait(.4)
	await _snap(dir,"g12_werkzeugbude")
	game.ask("req_grab",[game.props[0].code()])
	await wait(.6)
	await _snap(dir,"g13_eimer_haende")
	finished += 1


func _fig_shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	game.quiet = true
	game.start_solo("Kalle")
	game.hud.set_quality(2)
	game.world.dawn = .5
	game.me().lamp_on = false
	game.set_physics_process(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for a: Actor in game.actors:
		a.gone()
	for i in 8:
		var a: Actor = game.actors[i]
		a.home(Vector3(-52.0+(i-3.5)*1.02,.05,2.4), PI)
	_view(Vector3(-52,.05,9.0),Vector3(-52,1.14,2.4))
	await wait(.4)
	await _snap(dir,"g14_acht_gaeste")
	_render_metrics()
	for a: Actor in game.actors:
		a.gone()
	# Reale Player-Setup-Pfade; für die Aufnahme lokaler Test-Roster ohne Netzwerk.
	game.names = {1:"Kalle", 2:"Aushilfe 2", 3:"Aushilfe 3", 4:"Aushilfe 4"}
	game._apply(game.day)
	for i in 4:
		var p: Player = game.players[i+1]
		p.place(Vector3(-52.0+(i-1.5)*1.02,.05,2.4),PI)
		p._fig.set_layers(2)
	var cam := Camera3D.new()
	cam.fov = 70
	cam.far = 190
	game.add_child(cam)
	cam.position = Vector3(-52,1.5,6.2)
	cam.look_at(Vector3(-52,1.1,2.4))
	cam.current = true
	await wait(.5)
	await _snap(dir,"g15_vier_aushilfen")
	finished += 1


func _uitest() -> void:
	var hud = game.hud
	hud.show_menu("")
	await wait(.3)
	check("Hauptmenü und Bodycam-Schalter vorhanden",hud._menu.visible and hud._cam_toggle.visible)
	hud.set_quality(2)
	hud.set_bodycam(false)
	check("Bodycam aus: Render-Overlay unsichtbar",not hud._post_rect.visible)
	var cfg := ConfigFile.new()
	cfg.load("user://einstellungen.cfg")
	check("Bodycam-Einstellung gespeichert",not cfg.get_value("grafik","bodycam",true))
	hud.set_bodycam(true)
	check("Bodycam auf Hoch dezent",hud._post_rect.visible and absf(hud._post.get_shader_parameter("strength")-.16)<.001)
	hud.set_quality(0)
	check("Auf Niedrig kein Bodycam-Overlay",not hud._post_rect.visible)
	hud.set_quality(2)
	game.start_solo("UI-Test")
	await wait(.5)
	var size := get_viewport().get_visible_rect().size
	var cash: Rect2 = hud._cash.get_global_rect()
	var prompt: Rect2 = hud._prompt.get_global_rect()
	check("Kasse links oben, freie Bildmitte",cash.position.x < size.x*.25 and cash.position.y< size.y*.25)
	check("Benutzen-Hinweis unten",prompt.position.y > size.y*.7)
	# Long combined prompts arise, for example, holding a pack with an
	# attached winch. Measure the actual HUD's wrapped minimum height.
	var long_hint:="KIRMESLUFT · 12 Stück · [R] Kippe nehmen · [E] ablegen · [Linksklick] werfen\nWinde · Felsblock · [Q] Lösen"
	hud.set_process(false)
	hud._prompt.text=long_hint
	await get_tree().process_frame
	hud._fit_prompt()
	await get_tree().process_frame
	var long_rect:Rect2=hud._prompt.get_global_rect()
	var grip_rect:Rect2=hud._bar.get_global_rect()
	check("Langer Mehrzeilen-Hinweis bleibt über Bildschirmrand und unter Fortschrittsbalken",long_rect.size.y>=hud._prompt.get_minimum_size().y-.1 and long_rect.end.y<=size.y-65. and not grip_rect.intersects(long_rect) and grip_rect.end.y<=long_rect.position.y)
	check("Langer Benutzen-Hinweis bleibt zwischen den beiden Statusspalten",not long_rect.intersects(hud._buff.get_global_rect()) and not long_rect.intersects(hud._guide.get_global_rect()))
	hud._prompt.text="";hud._fit_prompt();hud.set_process(true)
	# UI snapshots of actual runtime conditions; restore synchronously.
	var p=game.me()
	var saved_target:Dictionary=p.target.duplicate()
	var saved_state:int=p.state
	var saved_level:int=game.car.level
	var saved_jam:bool=game.car.jam
	var saved_heat:float=game.car.heat
	var saved_stop:float=game.car.stop_t
	var saved_power:float=game.world.power
	p.target={"kind":"lever"}
	game.world.power=0.
	check("Hebel zeigt fehlenden Strom statt nutzlosem E",hud._prompt_text(p).contains("KEIN STROM") and not hud._prompt_text(p).contains("[E]"))
	game.world.power=1.;game.car.jam=true
	check("Verklemmter Hebel nennt echte Lösung",hud._prompt_text(p).contains("Wasser"))
	game.car.jam=false;game.car.level=0;game.car.heat=.82
	check("Heißer stehender Motor erklärt Neustart-Sperre",hud._prompt_text(p).contains("ZU HEISS"))
	game.car.heat=0.;game.car.stop_t=1.6
	check("Notaus-Hinweis zählt bis zur Freigabe",hud._prompt_text(p).contains("2s bis Neustart"))
	game.car.stop_t=0.
	check("Freier Hebel zeigt normalen Eingabehinweis",hud._prompt_text(p).contains("[E] schneller"))
	game.car.level=saved_level;game.car.jam=saved_jam;game.car.heat=saved_heat;game.car.stop_t=saved_stop;game.world.power=saved_power
	p.target=saved_target
	p.state=p.RAG
	p.ko_t=0.
	check("Umgefallener Spieler erhält statt leerem HUD Aufstehhinweis",hud._prompt_text(p).contains("UMGEFALLEN"))
	p.current_t=1.
	check("Im Bach kein falscher Aufstehhinweis",hud._prompt_text(p).contains("Ufer"))
	p.current_t=0.;p.state=saved_state
	game.events.current=1
	game.lying=0
	game.hud._process(0.)
	await wait(.2)
	var status_rect:Rect2=hud._buff.get_global_rect()
	var guide_rect:Rect2=hud._guide.get_global_rect()
	var vote_rect:Rect2=hud._vote_panel.get_global_rect()
	var queue_rect:Rect2=hud._list.get_global_rect()
	check("Interaktionshinweise und rechter Status sind getrennt",not prompt.intersects(status_rect))
	check("Einweisung und Interaktionshinweise sind getrennt",not prompt.intersects(guide_rect))
	check("Münzwurf überdeckt die Warteschlange nicht",not vote_rect.intersects(queue_rect))
	check("Status bleibt auf dem Bildschirm",status_rect.end.y<=size.y and status_rect.position.y>=0)
	# Exercise the real guest/ragdoll position, not a fictional HUD count.
	var ko_guest:Actor=game.actors[0]
	ko_guest.arrive(game.world.safe_ground(Carousel.PANEL+Vector3(3.2,0,2.1),.05))
	ko_guest.limp(Vector3.ZERO,false)
	ko_guest.ko=true
	game.lying=1
	var ko_tip:String=hud.ko_hint(p.id)
	check("TÜV-Hinweis findet tatsächlichen freien K.O. am Drehwurm",ko_tip.contains("Drehwurm") and ko_tip.contains(" m") and ko_tip.contains("Dixi"))
	game.holds[p.id]=ko_guest.code()
	check("Träger erhält statt neuer Suche tatsächliches Dixie-Ziel",hud.ko_hint(p.id).contains("Du schleppst"))
	game.holds.erase(p.id)
	ko_guest.gone()
	game.lying=0
	game.events.base_earned=100
	game.earned=114
	game.events.current=5
	game.hud._process(0.)
	check("Wartungsbonus zeigt tatsächlich bezahlte Einnahmen",hud._buff.text.contains("14 / 30"))
	var data:Array=game.events.state_pack()
	game.events.base_earned=0
	game.events.state_unpack(data)
	check("Startwert des Bonus wird zusammen mit Ereignis synchronisiert",game.events.base_earned==100)
	var side=game.side
	var saved=side.state_pack()
	side.states[0]["fault"]=true
	side.states[1]["fault"]=true
	side.states[2]["fault"]=false
	side.states[2]["wear"]=.63
	side.states[2]["total"]=57
	side.states[2]["level"]=0
	var local:String=hud.side_status(side.CONTROLS[2])
	check("Spukarbeiter sieht eigenen bezahlten Ertrag und Abkühlung vor fernen Pannen",local.contains("GEISTERBAHN") and local.contains("57 €") and local.contains("63%") and local.contains("kühlt ab") and local.contains("2 weitere"))
	var wheel:String=hud.side_status(side.CONTROLS[0])
	check("Nächste Panne statt zufällig erste Anzeige",wheel.contains("RIESENRAD") and wheel.contains("1 weitere") and not wheel.contains("Wilde Hilde"))
	_view(side.CONTROLS[2]+Vector3(0,.01,1.7),side.CONTROLS[2]+Vector3.UP)
	game.hud._process(0.)
	await wait(.2)
	status_rect=hud._buff.get_global_rect()
	check("Lokaler Fahrtstatus plus Ereignis bleibt getrennt vom Interaktionshinweis",not status_rect.intersects(hud._prompt.get_global_rect()) and status_rect.position.y>=0)
	side.state_unpack(saved)
	game.events.current=-1
	hud.toggle_pause()
	await wait(.2)
	check("Pause mit eigenem Bodycam-Schalter",hud._pause.visible and hud._pause_cam.is_visible_in_tree())
	hud.toggle_pause()
	game._puddle(Vector3(-52,0,2))
	check("Neue Pfütze hat ursprünglichen Spielradius",game.in_puddle(Vector3(-52.45,0,2)) and not game.in_puddle(Vector3(-52.62,0,2)))
	game._droplets(Vector3(-52,1,2))
	game._droplets(Vector3(-52,1,2),true)
	hud.show_result("TAG GESCHAFFT",[["Fahrgeld",400],["Abzüge",-50]],350,true,1)
	await wait(.3)
	check("Tageskasse sichtbar",hud._result != null and hud._result.visible)
	finished += 1


func _servicetest() -> void:
	game.quiet=true
	game.start_solo("Service")
	await wait(.6)
	game._start_service()
	var p = game.me()
	var crate = game.service_crate()
	check("Auftrag und Kiste beim Betriebshof",game.job==0 and crate.active and crate.global_position.distance_to(game.SERVICE_DEPOT)<.2)
	check("Service-Hinweis zeigt Abholung und echtes Ziel",game.service_text(1).contains("Betriebshof") and game.service_text(1).contains("Geisterbahn"))
	p.place(game.SERVICE_DEPOT+Vector3(0,0,-1),0)
	await wait(.1)
	game.ask("req_grab",[crate.code()])
	game.events.begin(0)
	_event_view(0)
	await wait(.25)
	var blocked:Dictionary=p.find_target()
	check("Mit Servicekiste vor Sicherung klare Hände-voll-Rückmeldung",blocked.get("kind","")=="carry" and blocked.get("hands_full_control",false) and game.hud._prompt_text(p).contains("Hände voll"))
	check("Solo mit voller Hand sieht Sicherung und Handfrei-Hinweis",game.hud.fuse_status(1).contains("Notsicherung") and game.hud.fuse_status(1).contains("Hände frei"))
	game.events.finish(true)
	await wait(.12)
	check("Inaktive Sicherung erzeugt keinen unsichtbaren Hände-voll-Hinweis",not game.me().find_target().get("hands_full_control",false))
	var cart = game.carts[1]
	p.place(cart.exit_pos(1),0)
	await wait(.1)
	game.ask("req_cart_load",[1])
	await wait(.2)
	check("Servicekiste passt auf Cart",cart.cargo==crate.code() and crate.global_position.distance_to(cart.load_pos())<.2)
	check("Service-Hinweis zeigt abgestellte Kiste auf Cart",game.service_text(1).contains("Kiste auf Cart"))
	game.ask("req_cart_unload",[1])
	check("Kiste wieder aufgenommen",game.held(1)==crate.code() and cart.cargo==0)
	check("Träger sieht Ziel statt Abholung",game.service_text(1).begins_with("KISTE → Geisterbahn"))
	game.ask("req_service",[0])
	check("Fernauslieferung zurückgewiesen",game.service_paid==0)
	var pos: Vector3 = game.SERVICE_POS[0]
	p.place(pos+Vector3(0,.05,1.8),0)
	await wait(.2)
	game.ask("req_service",[0])
	check("Lieferung zahlt einmalig 75 €",game.service_paid==75 and game.money==75 and game.jobs_done==1)
	check("Nächster Auftrag an anderer Attraktion",game.job==1 and crate.active and crate.global_position.distance_to(game.SERVICE_DEPOT)<.3)
	check("Nächster Auftrag im Hinweis zeigt neuen Abholort und Ziel",game.service_text(1).contains("Betriebshof") and game.service_text(1).contains("Wilde Hilde"))
	game.ask("req_service",[0])
	check("Keine Doppelzahlung",game.money==75)
	finished += 1


# Host conditions, real interaction prompts, door animations and the optional
# follow-up work are covered without requiring a second ENet process.
func _logistiktest()->void:
	game.quiet=true
	game.start_solo("Logistiktest")
	await wait(.6)
	var p:Player=game.me()
	for i in [3,4]:
		var base:Vector3=Carousel.DIXI[i]
		var at:=base+Vector3(-.5,1.1,0)
		var feet:=base+Vector3(-2.0,.05,0)
		check("Not-Dixi %d auf echtem Boden"%i,absf(game.world.ground_height(base.x,base.z)-base.y)<.13)
		var a:Actor=game.actors[i]
		a.arrive(feet+Vector3(-.6,0,1.0))
		a.limp(Vector3.ZERO,true)
		await wait(.8)
		_view(feet,a.centre())
		await wait(.15)
		game.ask("req_grab",[a.code()])
		check("Gast %d aufgenommen"%i,game.held(p.id)==a.code())
		game.ask("req_put",["dixi",3 if i==4 else 4])
		check("Fernes Not-Dixi weist Transport ab",game.held(p.id)==a.code())
		_view(feet,at)
		await wait(.18)
		check("Not-Dixi %d vor Ort anvisierbar: %s"%[i,p.target.get("kind")],p.target.get("kind")=="dixi" and p.target.get("arg")==i)
		await tap("use")
		await wait(.30)
		check("Not-Dixi %d Gast abgelegt und Tür offen"%i,game.dixi[i]==1 and a.state==Actor.HIDDEN and game.held(p.id)==0 and game.car._dixi_tueren[i].rotation.y<-.5)
		await wait(.75)
		check("Not-Dixi %d Tür schließt, Belegung sichtbar"%i,absf(game.car._dixi_tueren[i].rotation.y)<.15 and game.car._dixi_lbl[i].text.contains("1/2"))
	# Two original contracts, then no instant third reward. Time passes
	# through the same scheduler; the next crate is physically at the Hof.
	game._start_service()
	var box:Node=game.service_crate()
	for i in 2:
		_view(game.SERVICE_DEPOT+Vector3(0,0,1.3),game.SERVICE_DEPOT)
		await wait(.15)
		game.ask("req_grab",[box.code()])
		var dest:Vector3=game.SERVICE_POS[game.job]
		p.place(dest+Vector3(0,.05,1.2),0)
		await wait(.15)
		if i==1:game.quiet=false
		game.ask("req_service",[game.job])
	check("Zwei Originalaufträge, dann Hof-Pause",game.jobs_done==2 and game.service_paid==150 and game.job<0 and not box.active and game.service_next_at>0.)
	game.time_left=game.service_next_at+.5
	game._service_tick()
	check("Kein früher Folgeauftrag",game.job<0 and not box.active)
	game.time_left=game.service_next_at-.1
	game._service_tick()
	check("Neuer optionaler physischer Hof-Auftrag",game.job==2 and box.active and game.service_pay()==50)
	_view(game.SERVICE_DEPOT+Vector3(0,0,1.3),game.SERVICE_DEPOT)
	await wait(.15)
	game.ask("req_grab",[box.code()])
	var dest:Vector3=game.SERVICE_POS[game.job]
	p.place(dest+Vector3(0,.05,1.2),0)
	await wait(.15)
	game.ask("req_service",[game.job])
	check("Zusatzauftrag genau 50 € und nur einmal",game.jobs_done==3 and game.service_paid==200 and game.job<0)
	# Use the actual host ride tick to trigger the optional walk; not an
	# unvalidated client-supplied timer or a new mandatory failure.
	var ride:Dictionary=game.side.states[0]
	ride["level"]=1
	ride["wear"]=.32
	ride["check_clock"]=game.side.CHECK_TIME-.01
	await wait(.2)
	check("Kontrollgang erscheint bei laufender Fahrt",ride["check_ready"] and game.side.control_hint(0).contains("Kontrollgang"))
	var earned_before:int=game.earned
	game.ask("req_side_repair",[0])
	check("Kontrollgang von fern ungültig",ride["check_ready"] and game.earned==earned_before)
	_side_view(0,true)
	await wait(.22)
	check("Spieler kann Wartungsbock anvisieren",p.target.get("kind","")=="side_repair")
	await tap("use")
	await wait(.22)
	check("E erledigt einmalig Kontrollgang",not ride["check_ready"] and game.earned>=earned_before+12 and float(ride["wear"])<.33)
	game.ask("req_side_repair",[0])
	check("Kontrollgang nicht beliebig wiederholbar",not ride["check_ready"] and game.earned==earned_before+12)
	finished+=1


func _logistikhost()->void:
	game.quiet=true
	game.start_host("LogistikHost")
	await until(func()->bool:return game.names.size()==2,60.)
	check("LOGISTIK HOST: Client verbunden",game.names.size()==2)
	if game.names.size()!=2:finished+=1;return
	# Later optional order: tickets to the wheel, with a genuine host handoff.
	game.jobs_done=2
	game._start_service()
	_side_view(0)
	await wait(.2)
	await tap("use")
	check("LOGISTIK HOST: Riesenrad in Betrieb",game.side.states[0]["level"]==1)
	_view(game.SERVICE_DEPOT+Vector3(0,0,1.3),game.SERVICE_DEPOT)
	await wait(.2)
	game.ask("req_grab",[game.service_crate().code()])
	await wait(.2)
	game.ask("req_drop",[Vector3.ZERO])
	await wait(.35)
	# Re-grab with the same peer once: not a relay.
	game.ask("req_grab",[game.service_crate().code()])
	await wait(.2)
	check("LOGISTIK HOST: derselbe Träger zählt nur einmal",game.service_handlers==[1] and game.service_pay()==50)
	game.ask("req_drop",[Vector3.ZERO])
	await wait(.2)
	await until(func()->bool:return game.service_paid==60,35.)
	check("LOGISTIK HOST: echte zweite Hand liefert einmalig 60 €",game.service_paid==60 and game.jobs_done==3 and game.job<0 and game.service_handlers.is_empty())
	check("LOGISTIK HOST: Lieferung macht lokalen Kontrollgang verfügbar",game.side.states[0]["check_ready"])
	await until(func()->bool:return not game.side.states[0]["check_ready"],25.)
	check("LOGISTIK HOST: Client-Kontrollgang bestätigt",not game.side.states[0]["check_ready"] and game.earned>=12)
	var a:Actor=game.actors[12]
	var base:Vector3=Carousel.DIXI[4]
	a.arrive(base+Vector3(-2.2,.05,1.1))
	a.limp(Vector3.ZERO,true)
	game.push()
	await until(func()->bool:return game.dixi[4]==1,30.)
	check("LOGISTIK HOST: Not-Dixi nimmt vom Client den echten Gast auf",game.dixi[4]==1 and a.state==Actor.HIDDEN)
	await until(func()->bool:return game.names.size()==1,15.)
	check("LOGISTIK HOST: Client hat Beobachtungen abgeschlossen",game.names.size()==1)
	finished+=1


func _logistikjoin()->void:
	game.start_join("LogistikGast","127.0.0.1")
	await until(func()->bool:return game.me()!=null,60.)
	check("LOGISTIK GAST: verbunden",game.me()!=null)
	if not game.me():finished+=1;return
	# Host performs two genuine catches, then the second peer takes over.
	await until(func()->bool:return game.job==2 and game.service_handlers.size()==1 and game.held(1)==0 and game.service_crate().active,25.)
	await wait(1.5)
	var box:Node=game.service_crate()
	var pos:Vector3=box._net_pos
	_view(game.world.safe_ground(pos+Vector3(0,0,1.35)),pos)
	await wait(.5)
	game.ask("req_grab",[box.code()])
	await until(func()->bool:return game.held(game.me().id)==box.code(),8.)
	check("LOGISTIK GAST: Staffel zählt zwei echte Träger",game.service_handlers.size()==2 and game.service_pay()==60)
	_view(game.SERVICE_POS[2]+Vector3(0,.05,1.6),game.SERVICE_POS[2]+Vector3.UP)
	await wait(.65)
	game.ask("req_service",[2])
	await until(func()->bool:return game.service_paid==60,8.)
	check("LOGISTIK GAST: Staffelprämie und Lieferung repliziert",game.service_paid==60 and game.jobs_done==3 and game.job<0 and game.side.states[0]["check_ready"])
	var before:int=game.earned
	_side_view(0,true)
	await wait(.6)
	check("LOGISTIK GAST: Kontrollgang physisch anvisiert",game.me().target.get("kind")=="side_repair")
	await tap("use")
	await until(func()->bool:return not game.side.states[0]["check_ready"],10.)
	check("LOGISTIK GAST: Kontrollgang-Auszahlung repliziert",game.earned>=before+12 and not game.side.states[0]["check_ready"])
	var a:Actor=game.actors[12]
	await until(func()->bool:return a.state==Actor.RAG,20.)
	var base:Vector3=Carousel.DIXI[4]
	var feet:=base+Vector3(-2,.05,0)
	_view(feet,a.centre())
	await wait(.55)
	game.ask("req_grab",[a.code()])
	await until(func()->bool:return game.held(game.me().id)==a.code(),6.)
	_view(feet,base+Vector3(-.5,1.1,0))
	await wait(.55)
	check("LOGISTIK GAST: Not-Dixi physisch anvisiert",game.me().target.get("kind")=="dixi" and game.me().target.get("arg")==4)
	await tap("use")
	await until(func()->bool:return game.dixi[4]==1 and a.state==Actor.HIDDEN and game.car._dixi_lbl[4].text.contains("1/2"),10.)
	check("LOGISTIK GAST: Belegung und Gastzustand sichtbar",game.dixi[4]==1 and a.state==Actor.HIDDEN and game.car._dixi_lbl[4].text.contains("1/2"))
	await until(func()->bool:return game.car._dixi_tueren[4].rotation.y<-.15,1.)
	check("LOGISTIK GAST: Tür öffnet sichtbar",game.car._dixi_tueren[4].rotation.y<-.15)
	await wait(1.0)
	finished+=1


func _carttest() -> void:
	game.quiet = true
	game.start_solo("Carttest")
	await wait(.6)
	var me = game.me()
	var cart = game.carts[1]
	var at: Vector3 = cart.global_position
	check("Drei Carts im Spiel",game.carts.size()==3)
	check("Cart-Räder liegen auf dem Gelände",absf(cart.global_position.y-game.world.ground_height(cart.position.x,cart.position.z))<.12)
	game.ask("req_cart_enter",[1])
	check("Server lehnt entferntes Einsteigen ab",cart.driver==0)
	me.place(at+Vector3(-1.4,.05,0),0)
	await wait(.2)
	game.ask("req_cart_enter",[1])
	await wait(.3)
	check("Einsteigen: Host ist Fahrer",cart.driver==1 and me.state==Player.CART)
	Input.action_press("forward")
	await wait(2.1)
	Input.action_release("forward")
	check("WASD fährt sichtbaren Cart",cart.global_position.distance_to(at)>3.0 and absf(cart.speed)>2.0)
	Input.action_press("run")
	await wait(.85)
	Input.action_release("run")
	check("Bremse hält an",absf(cart.speed)<.5)
	game.ask("req_cart_leave",[])
	await wait(.3)
	check("Aussteigen frei neben Cart",game.cart_for(1)==null and me.state==Player.WALK)
	var bucket = game.props[0]
	bucket.global_position=me.global_position+Vector3.UP*.5
	game.ask("req_grab",[bucket.code()])
	game.ask("req_cart_load",[1])
	await wait(.3)
	check("Eimer sichtbar auf Ladefläche",cart.cargo==bucket.code() and bucket.global_position.distance_to(cart.load_pos())<.2)
	var stance:Vector3=game.world.safe_ground(cart.global_position+Basis(Vector3.UP,cart.heading)*Vector3(1.7,0,0))
	_view(stance,cart.global_position+Vector3.UP*.85)
	await wait(.2)
	check("Beladenen Cart vorn anvisieren erlaubt Einsteigen",me.find_target().get("kind","")=="cart_enter" and me.find_target().get("arg",-1)==cart.idx)
	_view(stance,cart.load_pos())
	await wait(.2)
	check("Ladefläche separat anvisieren erlaubt Entladen",me.find_target().get("kind","")=="cart_unload")
	game.ask("req_cart_unload",[1])
	await wait(.2)
	check("Ladung abnehmen",cart.cargo==0 and game.held(1)==bucket.code())
	game.ask("req_drop",[Vector3.ZERO])
	var a: Actor = game.actors[0]
	a.arrive(me.global_position)
	a.limp(Vector3.ZERO,true)
	a.ko=true
	game.ask("req_grab",[a.code()])
	game.ask("req_cart_load",[1])
	await wait(.4)
	check("Bewusstlosen transportieren",cart.cargo==a.code() and game.hold_point(a.code()).distance_to(cart.load_pos())<.01)
	game.cart_spill(cart,Vector3(3,3,0))
	check("Ladungsverlust",cart.cargo==0 and game.hold_point(a.code())==Vector3.INF)
	# Fahrversuch in der echten Schlammsenke.
	cart.position=game.world.safe_ground(Vector3(66,0,-12),.04)
	cart.heading=0
	cart.speed=0
	cart.velocity=Vector3.ZERO
	me.place(cart.exit_pos(1),0)
	await wait(.25)
	game.ask("req_cart_enter",[1])
	await wait(.2)
	Input.action_press("forward")
	await wait(3.1)
	Input.action_release("forward")
	check("Schlamm verursacht Festfahren",cart.stuck)
	game.ask("req_cart_leave",[])
	await wait(.2)
	game.ask("req_cart_push",[1])
	await wait(.18)
	check("Cart: einmal antippen reicht nicht",cart.stuck)
	for j in 28:
		game.ask("req_cart_push",[1])
		await wait(.11)
		if not cart.stuck:break
	check("Aus Schlamm geschoben",not cart.stuck)
	me.place(cart.exit_pos(1),0)
	game.ask("req_cart_enter",[1])
	await wait(.25)
	game.cart_tip(cart,Vector3(4,3,0))
	await wait(.15)
	check("Umkippen wirft Fahrer heraus",cart.tipped and cart.driver==0 and me.state==Player.RAG)
	finished += 1


func _cartnethost() -> void:
	game.quiet=true
	game.start_host("CartHost")
	await until(func() -> bool: return game.names.size()==2,30)
	check("CART HOST: Client verbunden",game.names.size()==2)
	if game.names.size()!=2: return
	var id: int = game.names.keys()[-1]
	game._start_service()
	game.push()
	var cart = game.carts[1]
	var start: Vector3 = cart.global_position
	await until(func() -> bool: return cart.driver==id,15)
	check("CART HOST: Client als Fahrer",cart.driver==id)
	game.me().place(cart.exit_pos(99),0)
	game.ask("req_cart_enter",[1])
	await wait(.4)
	check("CART HOST: Mitfahrer",cart.passenger==1)
	await until(func() -> bool: return cart.global_position.distance_to(start)>3.0,12)
	check("CART HOST: Fahrer-Eingabe bewegt Cart",cart.global_position.distance_to(start)>3.0)
	await until(func() -> bool: return cart.driver==0,15)
	check("CART HOST: Fernausstieg",cart.driver==0)
	game.ask("req_cart_leave",[])
	await wait(.6)
	check("CART HOST: frei nach Ausstieg",cart.passenger==0)
	cart.stuck=true
	cart.bog=2.2
	game.push()
	game.me().place(cart.exit_pos(1),0)
	await wait(.65)
	for j in 17:
		game.ask("req_cart_push",[1])
		await wait(.12)
		if not cart.stuck:break
	check("CART HOST: Freischieben zu zweit schneller als allein",not cart.stuck)
	await until(func()->bool:return game.held(id)==game.service_crate().code(),15)
	check("SERVICE HOST: Hinweis zeigt tatsächlichen Client-Träger",game.service_text(1).contains("CartGast liefert"))
	await until(func() -> bool: return game.service_paid==game.SERVICE_PAY,15)
	check("SERVICE HOST: Lieferung vom Client verbucht",game.service_paid==game.SERVICE_PAY and game.job==1)
	# Don't make a successful final state vanish by shutting down the host
	# before the remote process can observe it. The client must finish its
	# own assertions and leave normally before this probe ends.
	await until(func()->bool:return game.names.size()==1,12.)
	check("SERVICE HOST: Gast nach bestätigter Auszahlung abgemeldet",game.names.size()==1 and game.service_paid==game.SERVICE_PAY)
	finished += 1


func _cartnetjoin() -> void:
	game.start_join("CartGast","127.0.0.1")
	await until(func() -> bool: return game.me()!=null,25)
	check("CART GAST: verbunden",game.me()!=null)
	if not game.me(): return
	var cart = game.carts[1]
	var start: Vector3 = cart.global_position
	game.me().place(cart.exit_pos(5),0)
	await wait(.7)
	game.ask("req_cart_enter",[1])
	await until(func() -> bool: return game.cart_for(game.me().id)==cart,10)
	check("CART GAST: Fahrersitz bestätigt",cart.driver==game.me().id)
	await until(func() -> bool: return cart.passenger==1,10)
	check("CART GAST: Host sitzt mit",cart.passenger==1)
	Input.action_press("forward")
	await wait(2.4)
	Input.action_release("forward")
	Input.action_press("run")
	await wait(.8)
	Input.action_release("run")
	check("CART GAST: Hostposition repliziert",cart.global_position.distance_to(start)>3.0)
	game.ask("req_cart_leave",[])
	await wait(.5)
	check("CART GAST: Ausstieg",game.cart_for(game.me().id)==null)
	await until(func()->bool:return cart.stuck,7.)
	check("CART GAST: Festfahren repliziert",cart.stuck)
	game.me().place(cart.exit_pos(game.me().id),0)
	await wait(.25)
	for j in 28:
		game.ask("req_cart_push",[1])
		await wait(.12)
		if not cart.stuck:break
	check("CART GAST: gemeinsames Freischieben repliziert",not cart.stuck)
	await until(func() -> bool: return game.job==0 and game.service_crate().active,10)
	check("SERVICE GAST: Auftrag repliziert",game.job==0 and game.service_crate().active)
	game.me().place(game.SERVICE_DEPOT+Vector3(0,0,-1),0)
	await wait(.6)
	game.ask("req_grab",[game.service_crate().code()])
	await wait(.5)
	check("SERVICE GAST: Transporthinweis zeigt eigenes Ziel",game.service_text(game.me().id).begins_with("KISTE → Geisterbahn"))
	game.me().place(game.SERVICE_POS[0]+Vector3(0,.05,1.8),0)
	await wait(.7)
	game.ask("req_service",[0])
	await until(func() -> bool: return game.service_paid==game.SERVICE_PAY,5)
	check("SERVICE GAST: Auszahlung repliziert",game.service_paid==game.SERVICE_PAY and game.job==1)
	var crate=game.service_crate()
	await until(func()->bool:return crate._net_pos.distance_to(game.SERVICE_DEPOT)<.8,3.)
	await get_tree().physics_frame
	await get_tree().physics_frame
	check("SERVICE GAST: Neue Kiste erscheint am Hof ohne Fernflug",crate._net_pos.distance_to(game.SERVICE_DEPOT)<.8 and crate.global_position.distance_to(game.SERVICE_DEPOT)<1.)
	check("SERVICE GAST: Folgeauftrag zeigt neue Abholung",game.service_text(game.me().id).contains("Betriebshof") and game.service_text(game.me().id).contains("Wilde Hilde"))
	await wait(1)
	finished += 1


func _maptest() -> void:
	game.quiet = true
	game.start_solo("Geländetest")
	await wait(.6)
	var world = game.world
	check("Drehwurm und Hauptplatz unverändert", world.v3(world.data["carousel"]) == Vector3(-52,6.5,-10) and absf(world.ground_height(-52,-10))<.01)
	check("Hügel +12 m, Wald +2 m, Senke -2 m",absf(world.ground_height(54,-65)-12)<.05 and absf(world.ground_height(-55,-72)-2)<.05 and absf(world.ground_height(63,4)+2)<.05)
	check("Fünf befahrbare Verbindungen",world.gelaende.routes.size()==5 and world.gelaende.road_points.size()>200)
	check("Riesenrad verlegt",game.car._wheel.position.is_equal_approx(Vector3(63,8.5,4)))
	check("Schienenpfad angehoben",world.track.p[0].y>12)
	for p in [Vector2(-54,-5),Vector2(42,-67),Vector2(-39,-70),Vector2(62,6),Vector2(8,-30),Vector2(-21,-43)]:
		var y: float = world.ground_height(p.x,p.y)
		var query := PhysicsRayQueryParameters3D.create(Vector3(p.x,y+.6,p.y),Vector3(p.x,y-.65,p.y),1)
		var hit: Dictionary = game.me().get_world_3d().direct_space_state.intersect_ray(query)
		check("Bodenkollision bei %s" % p,not hit.is_empty() and absf(hit.get("position",Vector3.INF).y-y)<.12)
	var pos := Vector3(63,-2.0,12)
	check("Tiefland und neue Außenbereiche erreichbar",world.within_park(pos) and world.safe_ground(pos).y<-.5)
	check("Spiegelungsschicht bleibt separat",(world.refl_cam.cull_mask & 16) == 0)
	finished += 1


func _parktest() -> void:
	game.quiet = true
	game.start_solo("Parktest")
	await wait(.4)
	var world = game.world
	var c: Carousel = game.car
	check("Park vollständig neues Modell, kein altes West-/Props-Mesh", world.find_child("park_neu",true,false)!=null and world.find_child("west",true,false)==null and world.find_child("props",true,false)==null)
	var trees := false
	for mi: MultiMeshInstance3D in world.find_children("*","MultiMeshInstance3D",true,false):
		trees = trees or mi.multimesh.instance_count == 208
	check("208 Wald-Instanzen statt Einzelbäume",trees)
	check("Neues Riesenrad mit acht beweglichen Gondeln",c._wheel!=null and c._gonds.size()==8)
	check("Schienenpfad und alle Support-Anker vorhanden",world.track.n==world.data["p"].size() and world.bolts.size()==world.data["supports"].size())
	check("Parkkollisionen vorhanden",world._solid.get_child_count() >= world.data["colliders"].size())
	world.open_gate(false)
	await wait(1.0)
	check("Tor geschlossen: Kollisionskörper aktiv", not world.gate_shape.disabled)
	world.open_gate(true)
	await wait(1.0)
	check("Tor geöffnet: Originalkollision deaktiviert und Flügel geöffnet",world.gate_shape.disabled and absf(world.gate_bars[0].rotation.y)>1.3)
	world.open_gate(false)
	finished += 1


func _park_shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	game.quiet = true
	game.start_solo("Kalle")
	game.hud.set_quality(2)
	game.world.dawn = .5
	game.me().lamp_on = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_view(Vector3(-48,.05,12),Vector3(-60,4,-16))
	await wait(.25)
	await _snap(dir,"g16_riesenrad_drehwurm")
	_render_metrics()
	_view(Vector3(-43,.05,14),Vector3(-45,2,21.5))
	await wait(.25)
	await _snap(dir,"g17_budengasse")
	_view(Vector3(-47,.05,13),Vector3(-56,3,16))
	await wait(.25)
	await _snap(dir,"g18_geisterbahn")
	_view(Vector3(0,.05,7),Vector3(0,5,-12))
	await wait(.25)
	await _snap(dir,"g19_achterbahn")
	_view(Vector3(11.8,.05,20),Vector3(11.8,2,27))
	await wait(.25)
	await _snap(dir,"g20_eingang")
	_render_metrics()
	finished += 1


func _selftest() -> void:
	game.quiet = true
	game.start_solo("Test")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await wait(0.5)
	var me = game.me()
	var car = game.car
	check("Tag 1, Quote %d" % game.quota, game.day == 1 and game.quota == 300 and game.phase == game.Phase.WORK)
	# jede Bedienstelle muss mit Fadenkreuz erreichbar sein
	for k in ["lever", "estop", "bars"]:
		for sp in game.world.spots:
			if sp["kind"] == k:
				_view(Vector3(-52, 0.05, 0.1), sp["node"].global_transform * sp["off"])
				await wait(0.1)
				check("Pult: %s anvisierbar (%s)" % [k, me.target.get("kind", "-")], me.target.get("kind", "") == k)
	_view(Vector3(-52, 0.05, 0.1), Carousel.PANEL + Vector3(0, 1.25, 0))
	await wait(0.1)
	await tap("use")
	check("E am Hebel: Stufe %d" % car.level, car.level == 1)
	await tap("alt")
	check("R am Hebel: Stufe %d" % car.level, car.level == 0)
	# Gast packen und in den Sitz stopfen, alles ueber Tasten
	await until(func() -> bool: return car.still(), 10)
	var a: Actor = game.actors[0]
	a.arrive(Vector3(-52, 0.05, 3.0))
	_view(Vector3(-52, 0.05, 1.4), a.centre())
	await wait(0.1)
	await tap("use")
	check("Gast gepackt", game.held(1) == a.code() and a.state == Actor.RAG)
	await wait(1.2)
	check("Ragdoll haengt vor einem (%.2f m)" % a.centre().distance_to(game.hold_point(a.code())), a.centre().distance_to(game.hold_point(a.code())) < 0.6)
	var n := 0
	for i in 12:
		if car.seat_foot(i).z > car.seat_foot(n).z:
			n = i
	await _haul(car.seat_foot(n) + Vector3(0, 0, 0.9), car.seat_pos(n))
	await wait(0.2)
	check("Ziel mit Gast: %s" % me.target.get("kind", "-"), me.target.get("kind", "") == "stuff")
	await tap("use")
	check("Gast sitzt", game.seats[n] == a.code() and a.state == Actor.RIDE)
	# normale Fahrt
	_view(Vector3(-52, 0.05, 0.1), Carousel.PANEL + Vector3(0, 1.25, 0))
	car.bars = true
	for i in 3:
		game.ask("req_lever", [1])
	await until(func() -> bool: return car.omega > 1.0, 15)
	await wait(6.0)
	check("Stufe 3 laeuft, Fahrgeld waechst (%.1f €)" % a.pot, car.omega > 1.0 and a.pot > 1.0)
	for i in 3:
		game.ask("req_lever", [-1])
	await until(func() -> bool: return car.still(), 15)
	await wait(0.2)
	check("Bezahlt: Kasse %d" % game.money, game.money > 0 and a.paid)
	game.ask("req_bars", [])
	await until(func() -> bool: return a.state == Actor.LEAVE, 5)
	check("Gast steigt aus", a.state == Actor.LEAVE and game.seats[n] == 0)
	await until(func() -> bool: return a.state == Actor.HIDDEN, 40)
	check("Gast geht nach Hause", a.state == Actor.HIDDEN)
	# Haengen und bei voller Fahrt schrauben
	car.seat[3] = Carousel.LOOSE
	_spin(3, 1.05)
	await wait(2.0)
	_view(car.seat_foot(3),car.seat_pos(3));await wait(.10)
	game.ask("req_hang", [3])
	await wait(0.4)
	check("Haengt am drehenden Sitz (Hoehe %.1f m)" % me.global_position.y, me.state == Player.HANG)
	await _repair_circle(3)
	check("Sitz waehrend der Fahrt repariert", car.seat[3] == Carousel.OK)
	Input.action_press("right")
	await wait(0.3)
	Input.action_release("right")
	check("Zum Nachbarsitz geklettert (%d)" % (game.hang_of(1) + 1), game.hang_of(1) == 4)
	await tap("jump")
	await wait(0.5)
	check("Losgelassen und geflogen", me.state == Player.RAG and game.hang_of(1) < 0)
	await until(func() -> bool: return me.state == Player.WALK, 15)
	check("Steht wieder", me.state == Player.WALK and me.global_position.y < 0.6)
	# Anspringen vom Boden: ist ein Sitz im Vorbeiflug zu greifen?
	var got := {}
	for lv in [2, 3, 4, 5]:
		_spin(lv, car.SPEEDS[lv])
		car.heat = 0.2
		me.grip = 1.0
		await wait(4.0)
		var r: float = car.radius()
		var stand: Vector3 = car.hub + Vector3(0.0, 0, r - 0.6)
		_view(Vector3(stand.x, 0.05, stand.z), car.hub + Vector3(0, -5.2 * cos(car.tilt), r))
		me.pitch = clampf(me.pitch, -1.4, 1.4)
		got[lv] = await until(func() -> bool: return me.target.get("kind", "") == "hang" or me.state == Player.RAG, 4)
		got[lv] = got[lv] and me.state != Player.RAG
		await until(func() -> bool: return me.state == Player.WALK, 15)
	check("Sitz vom Boden greifbar je Stufe: %s" % got, got[3] and got[5])
	# Sitz reisst ab, Gast fliegt und wird bewusstlos
	game.actors[1].arrive(Vector3.ZERO)
	game.actors[1].board(6)
	game.seats[6] = game.actors[1].code()
	_view(Vector3(-52, 0.05, 4), car.hub)
	car.seat[6] = Carousel.LOOSE
	car.tear[6] = 0.99
	var from: Vector3 = car.seat_pos(6)
	await until(func() -> bool: return car.seat[6] == Carousel.TORN, 5)
	var b: Actor = game.actors[1]
	check("Sitz 7 abgerissen, Gast fliegt", car.seat[6] == Carousel.TORN and b.state == Actor.RAG and game.props[2].active)
	await until(func() -> bool: return b.ko, 10)
	await wait(2.5)
	check("Gast bewusstlos, %.0f m geflogen, Hoehe %.2f" % [b.centre().distance_to(from), b.centre().y], b.ko and b.centre().y < 0.9 and b.centre().y > 0.0)
	var stretch := 0.0
	for bd in b.doll.bodies.values():
		stretch = maxf(stretch, bd.global_position.distance_to(b.doll.torso.global_position))
	check("Ragdoll haelt zusammen (%.2f m)" % stretch, stretch < 1.4)
	check("Wird gezaehlt: %d" % game.lying, game.lying == 1)
	# wegschleifen und ins Dixi
	_spin(0, 0.0)
	var q := b.centre()
	_view(Vector3(q.x, 0.05, q.z + 1.4), q)
	await wait(0.1)
	await tap("use")
	check("Bewusstlosen gepackt", game.held(1) == b.code())
	Input.action_press("forward")
	await wait(1.0)
	check("Schleifen ist langsam (%.1f m/s)" % me.pace_now, me.pace_now > 0.7 and me.pace_now < 1.7)
	Input.action_release("forward")
	await _haul_to_dixi(Carousel.DIXI[0] + Vector3(2.0, 0.05, 0), Carousel.DIXI[0] + Vector3(0.5, 1.1, 0))
	await wait(0.3)
	check("Ziel Dixi: %s" % me.target.get("kind", "-"), me.target.get("kind", "") == "dixi")
	await tap("use")
	check("Im Dixi verschwunden", game.dixi[0] == 1 and b.state == Actor.HIDDEN and game.held(1) == 0)
	# Same existing HUD interaction, including a full Dixi. No hidden
	# fifth slot or repeated request changes the real capacity.
	var saved_target:Dictionary=me.target.duplicate()
	me.target={"kind":"dixi","arg":0}
	check("Dixi-Hinweis zeigt tatsächlichen freien zweiten Platz",game.hud._prompt_text(me).contains("1/2"))
	game.dixi[0]=2
	check("Volles Dixi fordert sofort zur anderen Kabine auf",game.hud._prompt_text(me).contains("VOLL") and game.hud._prompt_text(me).contains("Nächstes"))
	game.dixi[0]=1
	me.target=saved_target
	# Sitz wieder einhaengen
	await until(func() -> bool: return car.still(), 5)
	await wait(1.5)
	game.ask("req_grab", [game.props[2].code()])
	game.ask("req_put", ["swing", 6])
	check("Sitz haengt wieder, noch locker", car.seat[6] == Carousel.LOOSE and not game.props[2].active)
	_view(car.seat_foot(6),car.seat_pos(6))
	await wait(.12)
	game.ask("req_tape", [6])
	check("Panzertape drauf, noch %d" % game.tape, car.seat[6] == Carousel.TAPED and game.tape == 1)
	# Ueberhitzung und Wasser
	_spin(5, 1.7)
	car.heat = 0.99
	await until(func() -> bool: return car.jam, 5)
	check("Regler klemmt", car.jam)
	game.ask("req_grab", [game.props[0].code()])
	game.ask("req_fill", [])
	_view(Carousel.MOTOR + Vector3(-0.2, 0, 2.6), Carousel.MOTOR + Vector3(0, 0.6, 0))
	await wait(0.2)
	await tap("throw")
	check("Wasser hilft (Hitze %.2f)" % car.heat, not car.jam and car.heat < 0.6 and not game.bucket_full)
	game.ask("req_drop", [Vector3.ZERO])
	# Notaus ohne Buegel
	car.bars = false
	for i in 4:
		game.actors[5 + i].arrive(Vector3.ZERO)
		game.actors[5 + i].board(i * 2)
		game.seats[i * 2] = game.actors[5 + i].code()
	_spin(4, 1.35)
	await wait(0.5)
	_view(Vector3(-52, 0.05, 4), car.hub)
	game.ask("req_estop", [])
	await wait(1.0)
	var flew := 0
	for i in 4:
		flew += 1 if game.actors[5 + i].state == Actor.RAG else 0
	check("Notaus ohne Buegel: %d von 4 fliegen, steht nach 1 s: %s" % [flew, car.still()], flew == 4 and car.still())
	await wait(4.0)
	# Wasser weckt auf
	var w: Actor = game.actors[5]
	check("liegt k. o.", w.ko)
	game.ask("req_grab", [game.props[0].code()])
	game.bucket_full = true
	q = w.centre()
	game.ask("req_splash", [q + Vector3(0, 1.4, 1.2), Vector3(0, -1.4, -1.2).normalized()])
	check("Wasser weckt auf", not w.ko and w.state == Actor.LEAVE)
	game.ask("req_drop", [Vector3.ZERO])
	# Schubkarre
	game.money = 1000
	for it in ["barrow", "turbo", "tape"]:
		game.ask("req_buy", [it])
	check("Eingekauft, Kasse %d, Stufen bis %d" % [game.money, car.top_level_now()], game.money == 590 and car.top_level_now() == 7 and game.tape == 5)
	var v: Actor = game.actors[6]
	game.ask("req_grab", [v.code()])
	game.ask("req_put", ["barrow", 0])
	game.ask("req_grab", [game.props[1].code()])
	check("Bewusstloser in der Schubkarre", game.cargo == v.code() and game.held(1) == game.props[1].code())
	_view(Vector3(-50, 0.05, 6), Vector3(-50, 1.6, 0))
	v.doll.torso.global_position = Vector3(-50, 1.4, 5)
	await wait(1.2)
	Input.action_press("back")
	await wait(1.5)
	Input.action_release("back")
	check("Ladung faehrt mit (%.1f m)" % v.centre().distance_to(me.global_position), game.cargo == v.code() and v.centre().distance_to(me.global_position) < 2.6)
	Input.action_press("back")
	Input.action_press("run")
	await until(func() -> bool: return game.cargo == 0, 6)
	Input.action_release("back")
	Input.action_release("run")
	check("Rennen kippt die Karre", game.cargo == 0)
	game.ask("req_drop", [Vector3.ZERO])
	# vom Sitz umgehauen werden
	_spin(2, 0.75)
	await wait(2.5)
	var r2: float = car.radius()
	_view(car.hub + Vector3(0, -car.hub.y + 0.05, r2), car.hub)
	await until(func() -> bool: return me.state == Player.RAG, 6)
	check("Sitz haut einen um", me.state == Player.RAG)
	await until(func() -> bool: return me.state == Player.WALK, 15)
	_spin(0, 0.0)
	# wuetender Gast
	game.quiet = true
	var z: Actor = game.actors[12]
	z.arrive(Vector3(-50, 0.05, 8))
	z.state = Actor.ANGRY
	z.t = 0.0
	_view(Vector3(-52, 0.05, 4), car.hub)
	await until(func() -> bool: return me.state == Player.RAG, 8)
	check("Wuetender Gast schubst", me.state == Player.RAG)
	await until(func() -> bool: return me.state == Player.WALK, 15)
	# Kotze
	game.puke(0)
	check("Pfuetze liegt da", game._puddles.size() == 1)
	# Tagesende
	game.money = 900
	game.time_left = 0.2
	await wait(0.6)
	check("Tag geschafft: Kasse %d" % game.money, game.phase == game.Phase.RESULT and not game.fired and game.money < 600)
	game.ask("req_next", [])
	await wait(0.4)
	check("Tag 2, Quote %d, Turbo bleibt" % game.quota, game.day == 2 and game.quota == 700 and game.up.get("turbo", false) and game.phase == game.Phase.WORK)
	game.money = 5
	game.time_left = 0.2
	await wait(0.6)
	check("Gefeuert", game.fired)
	game.ask("req_next", [])
	await wait(0.4)
	check("Neustart bei Tag 1 ohne Upgrades", game.day == 1 and game.up.is_empty() and game.money == 0)
	finished += 1


## Bot am Pult: laedt voll, faehrt 40 s auf fester Stufe, repariert nur im Stand
func _autoplay() -> void:
	Engine.time_scale = 6.0
	Engine.physics_ticks_per_second = 360
	Engine.max_physics_steps_per_frame = 60
	for lv in [2, 3, 4, 5]:
		game.start_solo("Bot")
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		var car = game.car
		var rides := 0
		var ko := 0
		var torn := 0
		_view(Vector3(-52, 0.05, 0.1), Carousel.PANEL + Vector3(0, 1.25, 0))
		while game.phase == game.Phase.WORK:
			await until(func() -> bool: return car.still() or game.phase != game.Phase.WORK, 30)
			for i in 12:
				if car.seat[i] == Carousel.TORN:
					torn += 1
				car.seat[i] = Carousel.OK
			if car.bars:
				game.ask("req_bars", [])
			await until(func() -> bool: return _riders() >= 10 or game.phase != game.Phase.WORK, 45)
			if game.phase != game.Phase.WORK:
				break
			game.ask("req_bars", [])
			for i in lv:
				game.ask("req_lever", [1])
			await until(func() -> bool: return car.jam or game.phase != game.Phase.WORK or not game.actors.any(func(x) -> bool: return x.state == Actor.RIDE and x.ridden < 38.0), 60)
			if car.jam:
				car.heat = 0.3
				car.jam = false
			for i in lv:
				game.ask("req_lever", [-1])
			rides += 1
			await wait(1.0)
			if game.me().state != Player.WALK:
				await until(func() -> bool: return game.me().state == Player.WALK, 20)
			_view(Vector3(-52, 0.05, 0.1), Carousel.PANEL + Vector3(0, 1.25, 0))
		for x in game.actors:
			ko += 1 if x.ko else 0
		print("  Stufe %d: %d Fahrten, Fahrgeld %d €, %d Bewusstlose, %d Sitze ab" % [lv, rides, game.earned, ko, torn])
		game.to_menu()
		await wait(1.0)
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = 60
	finished += 1


func _riders() -> int:
	return game.actors.filter(func(x) -> bool: return x.state == Actor.RIDE and not x.paid).size()


func _shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	await wait(1.5)
	await _snap(dir, "n00_menue")
	game.start_solo("Kalle")
	game.hud.set_quality(2)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	game.world.dawn = 0.6
	await wait(1.0)
	await _snap(dir, "n01_start")
	_view(Vector3(-52, 0.05, 0.25), Carousel.PANEL + Vector3(0, 1.3, 0))
	await wait(0.3)
	await _snap(dir, "n02_pult")
	_view(Vector3(-49.5, 0.05, 4.0), Vector3(-45, 1.3, 1.5))
	await wait(0.3)
	await _snap(dir, "n03_schlange")
	for i in 12:
		var a: Actor = game.actors[i]
		game._line.erase(i)
		a.arrive(Vector3.ZERO)
		a.board(i)
		game.seats[i] = a.code()
	game.car.bars = true
	_spin(4, 1.35)
	_view(Vector3(-46, 0.05, 1.5), Vector3(-53, 3.6, -10))
	await wait(4.0)
	await _snap(dir, "n04_fahrt")
	game.car.seat[2] = Carousel.LOOSE
	_view(game.car.seat_foot(2),game.car.seat_pos(2));await wait(.10)
	game.ask("req_hang", [2])
	await wait(1.0)
	await _snap(dir, "n05_haengen")
	game.ask("req_leave", [])
	await wait(0.35)
	await _snap(dir, "n06_flug")
	await until(func() -> bool: return game.me().state == Player.WALK, 15)
	game.car.heat = 0.99
	_view(Vector3(-55.5, 0.05, 1.6), Carousel.MOTOR + Vector3(0, 1.0, 0))
	await wait(4.0)
	await _snap(dir, "n07_motor")
	_view(Vector3(-47, 0.05, 3.5), Vector3(-53, 3.0, -8))
	game.car.bars = false
	game.ask("req_estop", [])
	await wait(0.45)
	await _snap(dir, "n08_notaus")
	await wait(4.0)
	var b: Actor = null
	for x in game.actors:
		if x.ko and (b == null or x.centre().distance_to(Vector3(-55, 0, 0)) < b.centre().distance_to(Vector3(-55, 0, 0))):
			b = x
	var q := b.centre()
	_view(Vector3(q.x + 1.6, 0.05, q.z + 1.8), q)
	await wait(0.4)
	await _snap(dir, "n09_bewusstlos")
	_view(Vector3(q.x, 0.05, q.z + 1.3), q)
	game.ask("req_grab", [b.code()])
	await wait(1.0)
	game.me().yaw = PI / 2
	game.me().pitch = -0.35
	await wait(1.0)
	await _snap(dir, "n10_schleifen")
	game.ask("req_drop", [Vector3.ZERO])
	_view(Carousel.DIXI[1] + Vector3(4.2, 0.05, 1.5), Carousel.DIXI[1] + Vector3(0, 1.2, 0))
	await wait(0.4)
	await _snap(dir, "n11_dixi")
	_view(Vector3(7,0.05,-40.6),Vector3(7,1.5,-37.2))
	await wait(0.4)
	await _snap(dir, "n12_bude")
	for bild in [
		["n14_riesenrad",Vector3(-63,.05,1),Vector3(-66,5,-12)],
		["n15_achterbahn",Vector3(-1,.05,-14),Vector3(10,4,-10)],
		["n16_geisterbahn",Vector3(-46,.05,13),Vector3(-55,2.7,16.5)],
		["n17_budengasse",Vector3(-45,.05,15),Vector3(-45,1.8,22)],
		["n18_eingang",Vector3(11.8,.05,21),Vector3(11.8,2.5,27)]]:
		_view(bild[1],bild[2])
		await wait(.4)
		await _snap(dir,bild[0])
	_render_metrics()
	game.time_left = 0.1
	await wait(0.8)
	await _snap(dir, "n13_abrechnung")
	finished += 1


# ------------------------------------------------------------------ Koop
func _party_host() -> void:
	game.quiet=true
	check("4er-Lobby gestartet",game.start_host("Nacht-Host"))
	await until(func()->bool: return game.names.size()==4,45)
	check("Vier Spieler auf Host",game.names.size()==4 and game.players.size()==4)
	check("Viererquote durch Host angepasst",game.quota==game.crew_quota(1,4))
	var t_before:float=game.time_left
	game.hud.toggle_pause()
	await wait(.45)
	check("Host-Pause im Koop hält die gemeinsame Uhr nicht an",game.hud.paused() and not get_tree().paused and game.time_left<t_before-.15)
	game.hud.toggle_pause()
	await until(func()->bool: return game.car.level==1,20)
	check("Host übernimmt Hebel-Anfrage des Clients",game.car.level==1)
	await until(func()->bool:return game.side.states[0]["level"]==1,20)
	check("Viererparty: zweiter Client betreibt Riesenrad",game.side.states[0]["level"]==1)
	await wait(6.0)
	check("Fahrt bleibt einheitlich auf Host",game.car.level==1)
	finished+=1


func _party_join(slot:int) -> void:
	game.quiet=true
	game.start_join("Nacht-%d"%slot,"127.0.0.1")
	await until(func()->bool: return game.players.size()==4 and game.me()!=null,45)
	check("Client %d sieht vier Spieler"%slot,game.players.size()==4 and game.me()!=null)
	check("Client %d sieht gemeinsame Quote"%slot,game.quota==game.crew_quota(1,4))
	if game.me()==null:return
	if slot==1:
		_view(Vector3(-52,.05,.1),Carousel.PANEL+Vector3.UP)
		await wait(.5)
		game.ask("req_lever",[1])
	elif slot==2:
		_side_view(0)
		await wait(.9)
		game.ask("req_side_control",[0,1])
	await until(func()->bool: return game.car.level==1,20)
	check("Client %d sieht Hostfahrt"%slot,game.car.level==1)
	await until(func()->bool:return game.side.states[0]["level"]==1,20)
	check("Client %d sieht Nebenfahrt"%slot,game.side.states[0]["level"]==1)
	await wait(4.0)
	check("Client %d sieht gemeinsame Bewegung"%slot,game.car.omega>.1)
	finished+=1


func _nethost() -> void:
	game.quiet = true
	if _relay(0) != "":
		game.start_room("Host", _relay(0))
		await until(func() -> bool: return game.room != "", 20)
		FileAccess.open(_relay(1), FileAccess.WRITE).store_string(game.room)
		print("  Raum ", game.room)
	else:
		game.start_host("Host")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await until(func() -> bool: return game.names.size() == 2, 25)
	check("HOST: Mitspieler da", game.names.size() == 2)
	check("HOST: Besucher ist Oma-Rig", game.actors[0].fig.kind == "oma" and game.actors[0].fig._rig.get_bone_count() == 13)
	var other: int = game.names.keys()[-1]
	var a: Actor = game.actors[0]
	a.arrive(Vector3(-52, 0.05, 5))
	await until(func() -> bool: return game.held(other) == a.code(), 15)
	check("HOST: Gast packt Besucher", game.held(other) == a.code())
	await until(func() -> bool: return game.seats[4] == a.code(), 15)
	check("HOST: Besucher sitzt", game.seats[4] == a.code())
	await until(func() -> bool: return game.hang_of(other) == 5, 25)
	check("HOST: Mitspieler haengt am Karussell", game.hang_of(other) == 5)
	await until(func() -> bool: return game.players[other].state == Player.RAG, 15)
	check("HOST: Mitspieler fliegt als Ragdoll", game.players[other].state == Player.RAG)
	await wait(4.0)
	check("HOST: Mitspieler liegt k. o.", game.players[other].state == Player.RAG)
	var q: Vector3 = game.players[other].body_pos()
	_view(Vector3(q.x, 0.05, q.z + 1.2), q)
	game.ask("req_grab", [other])
	await wait(1.0)
	check("HOST: traegt den Mitspieler", game.held(1) == other)
	game.car.omega = 0.0
	game.car.level = 0
	await wait(1.0)
	game.ask("req_put", ["swing", 8])
	await wait(1.5)
	check("HOST: Mitspieler ins Karussell gesetzt", game.seat_of(other) == 8)
	var heard := false
	var visible_voice:=false
	var t0 := Time.get_ticks_msec()
	while game.names.size() > 1 and Time.get_ticks_msec() - t0 < 40000:
		heard = heard or (game.players.has(other) and game.players[other].talking)
		if game.players.has(other):
			var fig=game.players[other]._fig
			var jaw:int=fig._rig_parts["mouth"]
			visible_voice=visible_voice or (fig.voice_amount>.05 and fig._rig.get_bone_pose_scale(jaw).y>.5)
		await wait(0.05)
	check("HOST: Sprachpakete gehoert", heard)
	check("HOST: empfangenes Sprachpaket bewegt sichtbaren Mund",visible_voice)
	check("HOST: Abmeldung erkannt", game.names.size() == 1)
	finished += 1


func _netjoin() -> void:
	if _relay(0) != "":
		await until(func() -> bool: return FileAccess.file_exists(_relay(1)), 25)
		await wait(0.3)
		game.start_join("Gast", FileAccess.get_file_as_string(_relay(1)), _relay(0))
	else:
		game.start_join("Gast", "127.0.0.1")
	await until(func() -> bool: return game.me() != null, 15)
	check("GAST: verbunden, %d Spieler" % game.players.size(), game.players.size() == 2)
	if game.me() == null:
		return
	var a: Actor = game.actors[0]
	await until(func() -> bool: return a.state == Actor.QUEUE, 10)
	await wait(0.5)
	check("GAST: sieht Besucher", a.visible)
	check("GAST: identisches Oma-Rig lokal", a.fig.kind == "oma" and a.fig._rig.get_bone_count() == 13)
	game.ask("req_grab", [a.code()])
	_view(Vector3(-52, 0.05, 3), Vector3(-52, 1.2, 0))
	await wait(1.5)
	check("GAST: Besucher haengt an der Hand (%.1f m)" % a.centre().distance_to(game.me().global_position), a.state == Actor.RAG and a.centre().distance_to(game.me().global_position) < 2.2)
	game.ask("req_put", ["swing", 4])
	# The reliable seat array and the unreliable actor snapshot can arrive
	# on different frames. Require both, but don't assume a fixed delay.
	await until(func()->bool:return a.state==Actor.RIDE and game.seats[4]==a.code(),3.)
	check("GAST: Besucher sitzt auch hier", a.state == Actor.RIDE and game.seats[4] == a.code())
	game.ask("req_bars", [])
	for i in 4:
		game.ask("req_lever", [1])
	_view(Vector3(-52, 0.05, 0.1), Vector3(-52, 1.2, -1))
	await until(func() -> bool: return game.car.omega > 1.3, 20)
	check("GAST: Karussell dreht auch hier (%.2f)" % game.car.omega, game.car.omega > 1.3 and game.car.bars)
	_view(game.car.seat_foot(5),game.car.seat_pos(5));await wait(.2)
	game.ask("req_hang", [5])
	await wait(1.0)
	check("GAST: haengt", game.me().state == Player.HANG)
	await tap("jump")
	await wait(0.6)
	check("GAST: fliegt", game.me().state == Player.RAG)
	await until(func() -> bool: return game.me().state == Player.SEAT, 12)
	check("GAST: wurde ins Karussell gesetzt", game.me().state == Player.SEAT)
	await wait(3.5)
	check("GAST: im Sitz aufgewacht", game.me().ko_t <= 0.0)
	await _voice_packet_fixture(20)
	await wait(0.5)
	finished += 1


# Jeder Abschnitt startet mit definiertem Stand. Danach nur Eingaben, keine Positionskorrekturen.
func _travel(path: PackedVector2Array, driving: bool, haul := false) -> bool:
	var me: Player = game.me()
	var cart = game.carts[0]
	var body: CharacterBody3D = cart if driving else me
	var dir := path[1]-path[0]
	var yaw := atan2(-dir.x,-dir.y)
	var start: Vector3 = game.world.safe_ground(Vector3(path[0].x,0,path[0].y),.38)
	game.time_left = game.DAY_TIME
	if driving:
		cart.reset()
		cart.position=start
		cart.heading=yaw
		cart.rotation.y=yaw
		me.place(cart.exit_pos(1),yaw)
		game.ask("req_cart_enter",[0])
	else:
		me.place(start,yaw)
	await wait(.25)
	var guest: Actor = game.actors[0]
	if haul:
		guest.arrive(me.global_position)
		guest.limp(Vector3.ZERO,true)
		guest.ko=true
		game.ask("req_grab",[guest.code()])
	if not driving:
		Input.action_press("forward")
	var k := 1
	var stalled := 0
	var ok := false
	for frame in 7200:
		var p := Vector2(body.position.x,body.position.z)
		var prev := k
		while k < path.size()-1 and path[k].distance_to(p)<(3.1 if driving else 1.1):
			k+=1
		stalled = stalled+1 if prev==k else 0
		if body.position.y<game.world.ground_height(p.x,p.y)-.35 or stalled>360 or (haul and game.held(1)!=guest.code()):
			break
		if k==path.size()-1 and p.distance_to(path[k])<.95:
			ok=true
			break
		dir=path[k]-p
		yaw=atan2(-dir.x,-dir.y)
		if driving:
			var turn := wrapf(cart.heading-yaw,-PI,PI)
			game.ask("req_cart_drive",[0,Vector2(clampf(turn*2.7,-1,1),-.42),false])
		else:
			me.yaw=yaw
		await get_tree().physics_frame
	if not ok:
		print("Abbruch ",body.position," → ",path[k]," k=",k," / ",path.size()," Griff ",game.held(1)," Boden ",game.world.ground_height(body.position.x,body.position.z))
	if driving:
		cart.speed=0
		game.ask("req_cart_leave",[])
	else:
		Input.action_release("forward")
	if haul:
		game.ask("req_drop",[Vector3.ZERO])
		guest.gone()
	await get_tree().physics_frame
	return ok


func _shortcuts_test() -> void:
	game.quiet=true
	game.start_solo("Abkürzungen")
	await wait(.45)
	var terrain=game.world.gelaende
	for i in terrain.shortcuts.size():
		check("Solo-Cart Abkürzung %d"%i, await _travel(terrain.shortcuts[i],true))
	finished+=1


func _routes() -> void:
	game.quiet = true
	game.start_solo("Strecke")
	await wait(.45)
	var terrain = game.world.gelaende
	var gaps := 0
	var space: PhysicsDirectSpaceState3D = game.me().get_world_3d().direct_space_state
	for z in range(-93,27,3):
		for x in range(-80,95,3):
			var at := Vector3(x+.16,terrain.height_at(x+.16,z+.31),z+.31)
			var ray := PhysicsRayQueryParameters3D.create(at+Vector3.UP*.1,at-Vector3.UP*.12,1)
			if space.intersect_ray(ray).is_empty():
				gaps+=1
	check("Raster mit 2360 Strahlen, fehlende Treffer %d"%gaps,gaps==0)
	for i in [28,29,30,31,32,33,34,35,36,37,38,39,40,41,42,43,44,45,46,47,63,64,65,66,67,93,94]:
		var collider: Dictionary=game.world.data["colliders"][i]
		var at: Vector3=game.world.v3(collider.c)
		var dy: float=at.y-(collider.h if collider.t=="cyl" else collider.s[1])*.5-terrain.height_at(at.x,at.z)
		check("Auflage %d, Abstand %.2f m"%[i,dy],absf(dy)<.12)
	for i in terrain.routes.size():
		check("Solo-Cart Straße %d"%i, await _travel(terrain.routes[i],true))
	# Den gefahrenen Wagen zum Schluss neben der Route parken.
	game.carts[0].reset()
	game.carts[0].position=game.world.safe_ground(Vector3(-68,0,10))
	for i in terrain.routes.size():
		check("Straße zu Fuß %d"%i, await _travel(terrain.routes[i],false))
	for i in terrain.PATHS.size():
		check("Fußweg %d"%i, await _travel(terrain._smooth(terrain.PATHS[i]),false))
	if "shortcuts" in terrain:
		for i in terrain.shortcuts.size():
			check("Solo-Cart Abkürzung %d"%i, await _travel(terrain.shortcuts[i],true))
	for z in [-78,-49,-20,7]:
		var x: float = terrain.creek_x(z)
		for side in [-1,1]:
			var path = terrain._smooth([Vector2(x,z),Vector2(x+7*side,z)])
			check("Cart vom Bach %d / %d"%[z,side],await _travel(path,true))
			game.carts[0].reset()
			check("Gast vom Bach %d / %d"%[z,side],await _travel(path,false,true))
	finished+=1


func _valley_shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	game.quiet=true
	game.start_solo("Kamera")
	game.hud._ui.hide()
	game.me().lamp_on=false
	game.time_left=game.DAY_TIME*.28
	game.world.dawn=.17
	var views:=[
		["01-huegel",Vector3(35,2.2,-34),Vector3(24,8.9,-41)],
		["02-bach",Vector3(-15,2.2,-16),Vector3(-20,-.55,-24)],
		["03-bruecke",Vector3(-10,1.82,-10),Vector3(-37,2.0,-10)],
		["04-schlamm",Vector3(70.4,2.2,-19),Vector3(63,3.8,-1)],
		["05-wald",Vector3(-57,1.9,-39),Vector3(-55,2.3,-57)],
		["06-geisterbahn",Vector3(-55,2.0,-52),Vector3(-55,4,-63)],
		["07-senke",Vector3(20,1.9,-9),Vector3(49,.6,-5)],
		["08-betriebshof",Vector3(-2,2.4,-24),Vector3(8,1.2,-32)]]
	for q in [2,0]:
		if q==0 and not dir.ends_with("final"):
			break
		game.hud.set_quality(q)
		for entry in views:
			var cam:=Camera3D.new()
			cam.fov=64
			cam.near=.07
			game.add_child(cam)
			cam.position=game.world.safe_ground(entry[1],entry[1].y)
			cam.look_at(entry[2])
			cam.current=true
			await RenderingServer.frame_post_draw
			if q==2:
				await _snap(dir,entry[0])
			else:
				await RenderingServer.frame_post_draw
			print("BUDGET ",q," ",entry[0]," gesamt ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)," sichtbar ",get_viewport().get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME))
			cam.queue_free()
	finished+=1

func _river_test() -> void:
	game.quiet=true
	game.start_solo("Bachtest")
	await wait(.35)
	var me: Player=game.me()
	var land=game.world.gelaende
	var start:=Vector3(land.creek_x(-48),-1.6,-48)
	var guest: Actor=game.actors[0]
	var box=game.service_crate()
	me.place(start,0)
	guest.arrive(Vector3(land.creek_x(-78),-1.5,-78))
	guest.ko=true
	guest.limp(Vector3.ZERO)
	box.appear(Transform3D(Basis.IDENTITY,Vector3(land.creek_x(5),-1.25,5)))
	await wait(1)
	check("Spieler treibt nass bachabwärts",me.wet>0 and me.position.z>start.z+1.6)
	check("Gast und Lieferkiste treiben",guest.centre().z> -76.7 and box.position.z>6.3)
	await wait(3.4)
	check("Spieler wieder an Land",me.position.z>start.z+2.5 and me.position.y>-.7)
	check("Bewusstloser am Ufer",guest.ko and guest.centre().z> -75.5 and guest.centre().y>-.8)
	check("Kiste am Ufer",box.active and box.position.z>7.5 and box.position.y>-.8)
	print("Bachende ",me.position," ",guest.centre()," ",box.position)
	me.place(Vector3(land.creek_x(-10),.12,-10),0)
	await wait(.4)
	check("Keine Strömung auf dem Steg",me.current_t==0 and absf(me.position.z+10)<.1)
	finished+=1


func _park_cart(n: int,x: float,z: float) -> void:
	var cart=game.carts[n]
	cart.reset()
	cart.position=game.world.safe_ground(Vector3(x,0,z),.33)
	cart.heading=PI*.5
	cart.rotation.y=cart.heading
	cart._align_axles(0)


func _winch_test() -> void:
	game.quiet=true
	game.start_solo("Windentest")
	var cart=game.carts[0]
	_park_cart(0,64,-16)
	await wait(.6)
	game.ask("req_winch",[0,1])
	check("Fernbedienung aus der Ferne abgelehnt",cart.owner_id==0)
	game.me().place(cart.exit_pos(1),0)
	game.ask("req_cart_enter",[0])
	await wait(.4)
	cart.stuck=true
	var start: Vector3=cart.position
	Input.action_press("winch")
	await wait(.14)
	Input.action_release("winch")
	check("Taste Q verbindet den Baum",cart.owner_id==1 and cart.hook_id==1 and cart.cable.visible)
	await wait(2.6)
	print("DIAG Baum ",start," → ",cart.position)
	check("Eigenbergung und automatisches Lösen",start.x-cart.position.x>3 and not cart.stuck and cart.owner_id==0)
	game.ask("req_cart_leave",[])
	_park_cart(0,64,-16)
	await wait(.38)
	game.me().place(cart.exit_pos(1),0)
	game.ask("req_winch",[0,2])
	await wait(.48)
	check("Fels zieht Wagen vom Stand",cart.hook_id==2 and cart.position.z< -16.4)
	game.ask("req_winch",[0,0])
	check("Abbruch am Fels",cart.owner_id==0)
	# Die zweite Probe findet auf freier Hoffläche statt.
	_park_cart(0,1,-32)
	_park_cart(1,11,-32)
	await wait(.5)
	game.me().place(cart.exit_pos(1),0)
	game.carts[1].stuck=true
	game.ask("req_winch",[0,-2])
	await wait(1.38)
	check("Zweiter Cart wird geborgen",game.carts[1].position.x<8.7 and not game.carts[1].stuck and cart.position.x<1.2)
	game.ask("req_winch",[0,0])
	game.ask("req_winch",[0,-1])
	game.ask("req_winch",[0,999999])
	check("Selbstverbindung und ungültiger Haken abgewiesen",cart.owner_id==0)
	finished+=1


func _valley_host() -> void:
	game.quiet=true
	game.start_host("TalHost")
	_park_cart(0,64,-16)
	var cart=game.carts[0]
	cart.stuck=true
	await until(func() -> bool: return game.names.size()==2,30)
	check("Tal Host verbunden",game.names.size()==2)
	if game.names.size()!=2: return
	var id: int=game.names.keys()[-1]
	var guest: Actor=game.actors[0]
	guest.arrive(Vector3(game.world.gelaende.creek_x(-78),-1.5,-78))
	guest.ko=true
	guest.limp(Vector3.ZERO)
	game.service_crate().appear(Transform3D(Basis.IDENTITY,Vector3(game.world.gelaende.creek_x(5),-1.25,5)))
	game.push()
	await until(func() -> bool: return game.river.active.has(id),12)
	check("Host erkennt Client im Wasser",game.river.active.has(id))
	await until(func() -> bool: return not game.river.active.has(id),8)
	var p: Vector3=game.players[id].global_position
	check("Client am Ufer auf dem Host",p.z> -45.6 and p.y>-.8 and p.z< -40)
	check("Gast und Ladung auf dem Host",guest.centre().z> -75.9 and game.service_crate().position.z>7.5)
	check("Unberechtigte Winde blieb aus",cart.stuck and cart.owner_id==0)
	await until(func() -> bool: return cart.owner_id==id,14)
	check("Client darf lokale Winde nutzen",cart.owner_id==id and cart.hook_id==1)
	await until(func() -> bool: return cart.owner_id==0,9)
	check("Host sieht Bergung",not cart.stuck and cart.position.x<61)
	await wait(1.2)
	finished+=1


func _valley_join() -> void:
	game.start_join("TalGast","127.0.0.1")
	await until(func() -> bool: return game.me()!=null,25)
	check("Tal Client verbunden",game.me()!=null)
	if not game.me(): return
	var cart=game.carts[0]
	game.ask("req_winch",[0,1])
	var me: Player=game.me()
	me.place(Vector3(game.world.gelaende.creek_x(-48),-1.6,-48),0)
	await until(func() -> bool: return me.wet>0,7)
	check("Client erhält Strömung vom Host",me.wet>0)
	await wait(4.5)
	check("Client erreicht Ufer",me.position.z> -45.6 and me.position.y>-.8)
	check("Gast und Ladung repliziert",game.actors[0].centre().z> -75.9 and game.service_crate().active and game.service_crate().position.z>7.5)
	check("Fremde Fernbedienung abgelehnt",cart.stuck and cart.owner_id==0)
	me.place(cart.exit_pos(me.id),0)
	await wait(.68)
	game.ask("req_winch",[0,1])
	await until(func() -> bool: return cart.owner_id==me.id,4)
	check("Seil auf dem Client sichtbar",cart.hook_id==1 and cart.cable.visible)
	await until(func() -> bool: return cart.owner_id==0,8)
	check("Bergung am Client repliziert",not cart.stuck and cart.position.x<61)
	finished+=1
