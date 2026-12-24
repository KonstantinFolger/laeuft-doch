extends Node3D
## Lokale, räumliche Tonkulisse. Alle spielwichtigen Durchsagen kommen vom Host.
const Land := preload("res://scripts/gelande.gd")
const MUSIC := [
	["musik_rad", Vector3(65,1,7)],
	["musik_hilde", Vector3(57,15,-52)],
	["musik_spuk", Vector3(-44.5,5,-70)],
	["musik_buden", Vector3(-57,2.4,20)],
	["musik_hof", Vector3(7,2.5,-37)],
	["musik_tor", Vector3(-49,3.8,27)],
	["musik_buden", Vector3(79,15,-49)],
	["musik_buden", Vector3(-66,5,-59)]
]
var game: Node
var radios: Array[AudioStreamPlayer3D] = []
var machinery: Array[AudioStreamPlayer3D] = []
var carts: Array[AudioStreamPlayer3D] = []
var streams: Array[AudioStreamPlayer3D] = []
var pa: AudioStreamPlayer3D
var last_announcement := -1

func setup(g: Node) -> void:
	game = g
	for entry in MUSIC:
		var a: AudioStreamPlayer3D = game.sfx.looped(entry[0],self,-80.,true,"Musik")
		a.position = entry[1]
		a.unit_size = 3.8
		a.max_distance = 23. if entry[0]!="musik_tor" else 12.
		radios.append(a)
	for i in 3:
		var a: AudioStreamPlayer3D = game.sfx.looped(["rad_getriebe","hilde_rollen","spuk_motor"][i],self,-80.)
		a.position = game.side.REPAIRS[i]+Vector3.UP
		a.unit_size=3.
		a.max_distance=38.
		machinery.append(a)
	for c in game.carts:
		var a: AudioStreamPlayer3D=game.sfx.looped("cart_motor",c,-80.)
		a.position=Vector3(0,.35,-.65)
		a.unit_size=2.1
		a.max_distance=25.
		carts.append(a)
	for z in [-76.,-58.,-40.,-22.,-4.,12.]:
		var a: AudioStreamPlayer3D=game.sfx.looped("bachlauf",self,-10.)
		a.position=Vector3(Land.creek_x(z),Land.WATER+.18,z)
		a.unit_size=2.
		a.max_distance=14.
		streams.append(a)
	pa=AudioStreamPlayer3D.new()
	pa.bus="Effekte"
	pa.unit_size=16.
	pa.max_distance=95.
	pa.volume_db=-5.
	add_child(pa)

func announce(index:int)->void:
	if index<0 or index>14:return
	last_announcement=index
	var listener:Vector3=game.me().global_position if game.me() else Vector3(-52,0,-1)
	var best:=Vector3(-52,4,-1)
	for a in radios:
		if listener.distance_squared_to(a.position)<listener.distance_squared_to(best):
			best=a.position
	pa.position=best+Vector3.UP*1.6
	pa.stop()
	pa.stream=game.sfx.stream("chef_pa%d"%index)
	pa.play()

func _process(delta:float)->void:
	if game==null or pa==null:return
	var work:bool=game.phase==game.Phase.WORK
	var powered:bool=work and game.world.power>.2
	var f:=minf(1.,delta*5.)
	for a in radios:
		a.volume_db=lerpf(a.volume_db,-12. if powered else -80.,f)
	for i in machinery.size():
		var a:=machinery[i]
		var level:int=game.side.states[i]["level"]
		a.volume_db=lerpf(a.volume_db,-11.+float(level)*2. if powered and level>0 else -80.,f)
		a.pitch_scale=lerpf(a.pitch_scale,.68+.23*level,f)
		if i==1:a.global_position=game.side.wagon.global_position
		if i==2:a.global_position=game.side.ghost_cart.global_position
	for i in carts.size():
		var c:Node=game.carts[i]
		carts[i].volume_db=lerpf(carts[i].volume_db,-16.+minf(absf(c.speed),8.) if work and c.driver else -80.,f)
		carts[i].pitch_scale=lerpf(carts[i].pitch_scale,.75+minf(absf(c.speed),10.)*.085,f)
	if i_am_done():pa.stop()

func i_am_done()->bool:
	return game.phase==game.Phase.MENU and pa.playing
