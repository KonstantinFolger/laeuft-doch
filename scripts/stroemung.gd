extends RefCounted
## Nur der Host startet die Strömung und legt den Ausstieg fest.
const Land := preload("res://scripts/gelande.gd")
var active := {}


func _stream(p: Vector3) -> bool:
	return absf(p.x-Land.creek_x(p.z))<3.7 and p.y<Land.WATER+.17 and Land.height_at(p.x,p.z)<Land.WATER-.04


func _advance(game: Node, code: int, p: Vector3, dt: float, body: RigidBody3D=null) -> bool:
	if not active.has(code):
		if not _stream(p):
			return false
		var end_z:=minf(23,p.z+4.4)
		for bridge in Land.CROSSINGS:
			if p.z<bridge:
				end_z=minf(end_z,bridge-4.1)
		var side:=1 if p.x>=Land.creek_x(p.z) else -1
		active[code]={"time":0.0,"end":end_z,"side":side,"send":0.0}
		game.effect("splash",Vector3(p.x,Land.WATER,p.z))
	var ride: Dictionary=active[code]
	var t: float=ride.time
	var z: float=ride.end
	var coasting:=t<1.17 and z-p.z>.33
	var x:=Land.creek_x(minf(z,p.z+.68)) if coasting else Land.creek_x(z)+float(ride.side)*5.75
	var target:=Vector3(x,0,z)
	var delta:=target-Vector3(p.x,0,p.z)
	if t>4.5 or (not coasting and (delta.length()<.5 or Land.height_at(p.x,p.z)>-.34)):
		active.erase(code)
		if code>0:
			game.tell(code,"river_push",[Vector3.ZERO,false])
		return false
	var flow:=delta.limit_length(1)*3.9
	if body:
		body.sleeping=false
		var y:=maxf(Land.WATER+.11,Land.height_at(p.x,p.z)+.49)
		# Auftrieb wirkt unabhängig von der Größe des Gegenstandes.
		flow.y=clampf((y-body.global_position.y)*8+.55,-2.5,4)
		body.linear_velocity=flow
	else:
		ride.send-=dt
		if ride.send<=0:
			game.tell(code,"river_push",[flow,t==0])
			ride.send=.09
	ride.time+=dt
	return true


func tick(game: Node,dt: float) -> void:
	for id in game.players:
		var player=game.players[id]
		if game.cart_for(id) or game.seat_of(id)>=0 or game.hang_of(id)>=0 or game.hold_point(id)!=Vector3.INF:
			active.erase(id)
		else:
			_advance(game,id,player.global_position,dt)
	for prop in game.props:
		if prop.active and not prop.freeze and game.hold_point(prop.code())==Vector3.INF:
			_advance(game,prop.code(),prop.global_position-Vector3.UP*.23,dt,prop)
		else:
			active.erase(prop.code())
	for a in game.actors:
		if a.state in [a.HIDDEN,a.RIDE] or game.hold_point(a.code())!=Vector3.INF:
			active.erase(a.code())
			continue
		if not a.doll and _stream(a.global_position):
			a.limp(Vector3.ZERO)
		if a.doll and _advance(game,a.code(),a.centre()-Vector3.UP*.38,dt,a.doll.torso):
			a.t=0.0
