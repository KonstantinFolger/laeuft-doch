extends SceneTree
var failed:=0
var checks:=0
func _initialize()->void:
	call_deferred("_run")
func check(msg:String,ok:bool)->void:
	checks+=1
	if not ok:failed+=1
	print("AUTOMAT ","OK" if ok else "FEHLER",": ",msg)
func seed_for(g:Node,mult:int)->int:
	var r:=RandomNumberGenerator.new()
	for i in range(1,10000):
		r.seed=i
		var jam:=r.randf()<.12
		if not jam and g.multiplier(r.randi_range(0,999))==mult:return i
	return -1
func _run()->void:
	var game:Node=load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.quiet=true;game.start_solo("Automatentest")
	await process_frame
	var g:Node=game.gamble
	var v:Node=g.slot_visual
	var p:Node=game.me()
	p.place(game.world.safe_ground(g.slot.to_global(Vector3(0,0,1.3)),.05),PI*.5)
	game.money=100
	check("Drei physische UV-Zylinder",v.reels.size()==3 and v.reels[0].get_child(0).mesh.get_aabb().size.z>.46)
	check("Fenster ist separate transparente Fläche",v.get_node_or_null("GewölbtesWalzenglas")!=null)
	var img:Texture2D=load("res://assets/textures/automat/walzenband.png")
	check("Fünf Bildfelder im eigenen Band",img.get_width()==384 and img.get_height()==2560)
	var odds:=0
	for i in 1000:odds+=g.multiplier(i)
	check("Quoten weiterhin 900 / 1000 Erwartungswert",odds==900)
	g.rng.seed=seed_for(g,4)
	g.slot_start(1,0)
	check("Host bucht 10 € und plant Jackpot ohne Auszahlung",game.money==90 and g.slot_owner==1 and g.slot_plan==["7","7","7"])
	var t0:float=g.reel_stop(0);var t1:float=g.reel_stop(1);var t2:float=g.reel_stop(2)
	check("Dritte Walze bei zwei Siebenen länger",t0<t1 and t1<t2 and t2-t1>1.)
	g.tick(t0+.001)
	v.present(g,.02)
	check("Erster Klack, Geld bleibt gebucht",g.slot_revealed==1 and game.money==90 and g.slot_owner==1)
	g.tick(t1-t0+.001)
	v.present(g,.02)
	check("Zweites Bild steht, dritte läuft noch",g.slot_revealed==2 and game.money==90 and cos(v.reels[0].rotation.x)>.99 and cos(v.reels[1].rotation.x)>.99)
	var clone:Node=load("res://scripts/spielglueck.gd").new()
	clone.state_unpack(g.state_pack())
	check("Replikation derselben Zielbilder und Zwischenphase",clone.slot_plan==g.slot_plan and clone.slot_revealed==2 and is_equal_approx(clone.slot_timer,g.slot_timer))
	clone.free()
	g.tick(t2-t1+.002)
	v.present(g,.02)
	check("777 endet, Auszahlung genau 40 €, Quoten unverändert",game.money==130 and g.net_loss==-30 and g.slot_result==["7","7","7"] and g.slot_owner==0)
	check("Jackpot-FX: Münzen, Konfetti und Parklicht sichtbar",v.coins[0].visible and v.confetti[0].visible and v.park_lights.any(func(light):return light.light_energy>0.))
	var seq:int=g.slot_fx_seq
	g._slot_finish()
	check("Keine zweite Auszahlung / kein doppelter FX",game.money==130 and g.slot_fx_seq==seq)
	g.tick(.55);v.present(g,.02)
	check("Münzen im Fach und davor",v.coins[0].visible and v.coins[1].position.z>.51 and v.coins[0].position.y<.46)
	g.reset();game.money=100
	g.rng.seed=seed_for(g,0);g.slot_start(1,0)
	g.slot_jammed=true;v.present(g,.1)
	check("Klemmer kippt Walze und raucht",v.tilters[1].rotation.z>.08 and v.smoke.emitting and v.smoke.color_ramp==null and v.smoke.mesh.material.shader.resource_path.ends_with("rauch.gdshader"))
	var prior:float=v.dent.mesh.get_aabb().size.z
	g.slot_hit(1);v.present(g,.02)
	check("Schlag löst Klemmer und macht echte Geometriedelle",not g.slot_jammed and is_equal_approx(g.slot_timer,.8) and g.slot_dents==1 and v.dent.mesh.get_aabb().size.z>prior+.01)
	g.tick(.81);v.present(g,.02)
	check("Niete: Verlust nur 10 €, Lämpchen aus",game.money==90 and g.slot_owner==0 and g.slot_fx_multiplier==0 and v.lamps[0].emission_energy_multiplier==0. and not v.coins[0].visible)
	clone=load("res://scripts/spielglueck.gd").new();clone.state_unpack(g.state_pack())
	check("Replikation von Delle und einmaligem Nieten-FX",clone.slot_dents==1 and clone.slot_fx_seq==g.slot_fx_seq and clone.slot_fx_multiplier==0)
	clone.free()
	game.phase=game.Phase.RESULT
	g._process(1.0)
	check("FX endet auch nach der Abrechnung",g.slot_fx_time==0. and v.park_lights.all(func(light):return light.light_energy==0.) and not v.coins[0].visible)
	print("ERGEBNIS: ",checks-failed,"/",checks," AUTOMATENPRÜFUNGEN")
	game.shutdown(1 if failed>0 else 0)
