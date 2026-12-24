extends SceneTree
func _initialize()->void:
	call_deferred("go")
func go()->void:
	var game:Node=load("res://main.tscn").instantiate()
	root.add_child(game)
	game.quiet=true;game.start_solo("Brückenprobe")
	await process_frame
	var world:Node=game.world
	var good:bool=world.wackel_planks.size()==26
	var a:Array=world.wackel_planks[12]
	var plank:MeshInstance3D=a[0]
	var y:float=a[1]
	var cart:Node=game.carts[0]
	cart.global_position=plank.global_position+Vector3.UP*.1
	cart.speed=5.
	for i in 12:world._flex_wackel(.06)
	good=good and plank.position.y<y-.021 and plank.position.y>y-.07
	var deflect:float=y-plank.position.y
	cart.global_position=Vector3(7,0,-32)
	for i in 15:world._flex_wackel(.06)
	good=good and absf(plank.position.y-y)<.002
	print("WACKELBRÜCKE: ",world.wackel_planks.size()," bewegliche Deko-Planken, Auslenkung ",snappedf(deflect,.001),"m, Rückkehr zur Bodenform: ",good)
	game.shutdown(0 if good else 1)
