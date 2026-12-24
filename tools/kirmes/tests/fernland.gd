extends SceneTree
# godot --headless --path . --script res://tools/kirmes/tests/fernland.gd
const Fernland:=preload("res://scripts/fernland.gd")
func _initialize()->void:
	var hill:=Fernland.new()
	root.add_child(hill)
	hill.build(StandardMaterial3D.new())
	var inner:=Fernland.INNER
	assert(hill.get_child_count()==4)
	for x in range(int(inner.position.x),int(inner.end.x)+1):
		assert(is_equal_approx(hill.height_at(x,inner.position.y),0.))
		assert(is_equal_approx(hill.height_at(x,inner.end.y),0.))
	for z in range(int(inner.position.y),int(inner.end.y)+1):
		assert(is_equal_approx(hill.height_at(inner.position.x,z),0.))
		assert(is_equal_approx(hill.height_at(inner.end.x,z),0.))
	for strip in hill.get_children():
		var a:Array=strip.mesh.surface_get_arrays(0)
		var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		var idx:PackedInt32Array=a[Mesh.ARRAY_INDEX]
		for i in range(0,idx.size(),3*41):
			var p:Vector3=v[idx[i]]*.22+v[idx[i+1]]*.35+v[idx[i+2]]*.43
			assert(absf(p.y-hill.height_at(p.x,p.z))<.003)
			assert(hill.height_at(p.x,p.z)>=-4.201)
	print("FERNLAND OK: Kanten, Rasterinterpolation und Fernboden geprüft.")
	quit()
