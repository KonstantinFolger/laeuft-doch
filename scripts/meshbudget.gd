extends Node
## CPU-Geometrieabschätzung, keine GPU-Zeit, keine Renderstatistik behauptet.
var counts:Dictionary={}

func triangles(mesh:Mesh)->int:
	if mesh==null:return 0
	var key:=mesh.get_instance_id()
	if counts.has(key):return counts[key]
	var total:=0
	for i in mesh.get_surface_count():
		var a:Array=mesh.surface_get_arrays(i)
		if a.size()<=Mesh.ARRAY_INDEX:continue
		var n:int=a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX]!=null else 0
		if n==0 and a[Mesh.ARRAY_VERTEX]!=null:n=a[Mesh.ARRAY_VERTEX].size()
		total+=n/3
	counts[key]=total
	return total

func sphere_visible(box:AABB,at:Vector3,basis:Basis,fov:float,far:float,aspect:float)->bool:
	var q:=basis.inverse()*(box.get_center()-at)
	var r:=box.size.length()*.5
	var depth:float=-q.z
	if depth+r<.05 or depth-r>far:return false
	var spread:=tan(deg_to_rad(fov*.5))
	return absf(q.y)<=maxf(0.,depth)*spread+r*1.6 and absf(q.x)<=maxf(0.,depth)*spread*aspect+r*1.6

func ranged(g:GeometryInstance3D,at:Vector3,aabb:AABB)->bool:
	var d:=at.distance_to(aabb.get_center())
	if g.visibility_range_begin>0. and d<g.visibility_range_begin-g.visibility_range_begin_margin:return false
	if g.visibility_range_end>0. and d>g.visibility_range_end+g.visibility_range_end_margin:return false
	return true

func sample(game:Node,at:Vector3,to:Vector3,mask:int,far:float)->Dictionary:
	var basis:=Basis.looking_at(to-at,Vector3.UP)
	var fov:float=game.hud.field_of_view
	var all:=0
	var draw:=0
	var mm_count:=0
	var mm_unknown:=0
	var group:Dictionary={}
	for node in game.find_children("*","MeshInstance3D",true,false)+game.find_children("*","MultiMeshInstance3D",true,false):
		var g:GeometryInstance3D=node
		if not g.is_visible_in_tree() or g.layers&mask==0:continue
		var mesh:Mesh=g.mesh if g is MeshInstance3D else g.multimesh.mesh if g.multimesh else null
		if mesh==null:continue
		var local_box:AABB=g.get_meta("cpu_bounds",g.get_aabb())
		var box:AABB=g.global_transform*local_box
		# No source bounds: count the whole batch as a conservative worst case.
		var unknown:bool=g is MultiMeshInstance3D and local_box.size.length_squared()<=.001
		if not unknown and (not ranged(g,at,box) or not sphere_visible(box,at,basis,fov,far,16./9.)):continue
		var instances:=1
		if g is MultiMeshInstance3D:
			instances=g.multimesh.visible_instance_count if g.multimesh.visible_instance_count>=0 else g.multimesh.instance_count
			mm_count+=instances
			if unknown:mm_unknown+=instances
		var n:=triangles(mesh)*instances
		all+=n
		draw+=mesh.get_surface_count()
		var label:=str(g.get_parent().name)
		if g is MultiMeshInstance3D:
			label="MultiMesh:"+str(g.get_meta("species",g.get_meta("kind",g.get_meta("tree","other"))))
		group[label]=int(group.get(label,0))+n
	var order:=group.keys()
	order.sort_custom(func(a,b):return group[a]>group[b])
	var top:Array=[]
	for i in mini(5,order.size()):top.append([order[i],group[order[i]]])
	return {"triangle_upper_bound":all,"surface_batches":draw,"instances":mm_count,"instances_without_bounds":mm_unknown,"top":top}

func run(game:Node)->void:
	game.quiet=true
	game.start_solo("Geometriebudget")
	await get_tree().create_timer(.3).timeout
	for a in game.actors:
		a.arrive(game._slot(a.idx%7))
	await get_tree().create_timer(.3).timeout
	var views:=[
		["Drehwurm",Vector3(-45,1.7,-1),Vector3(-54,5,-11)],
		["Wald",Vector3(-55,2.4,-39),Vector3(-55,3,-58)],
		["Bruecke",Vector3(-10,1.8,-10),Vector3(-37,2,-10)],
		["Betriebshof",Vector3(10,1.6,-30),Vector3(7,2,-37)],
		["Hilde",Vector3(62,14,-42),Vector3(50,27,-54)],
		["Riesenrad",Vector3(65,0,12),Vector3(65,8,2)],
		["Geisterbahn",Vector3(-48,3.8,-57),Vector3(-61,4,-72)],
		["Eingang",Vector3(-49,1.7,23),Vector3(-49,3,-5)]
	]
	for q in [0,2]:
		game.hud.set_quality(q)
		await get_tree().create_timer(.1).timeout
		for view in views:
			var r:=sample(game,view[1],view[2],0xFFFFF&~8,190.)
			print("CPU-BUDGET ",q," ",view[0]," ",r)
	game.hud.set_quality(2)
