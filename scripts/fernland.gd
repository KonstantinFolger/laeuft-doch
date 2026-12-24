extends Node3D
## Kulisse außerhalb des begehbaren Geländes. Das Raster beginnt exakt am
## letzten Tal-Rasterpunkt. Keine neue Kollisionsfläche und keine Spielphysik.
const INNER := preload("res://scripts/gelande.gd").GRID
const PAD := 60
const PLANE_Y := -4.2
var _hills := FastNoiseLite.new()
var _folds := FastNoiseLite.new()

func _init() -> void:
	_hills.seed=341779
	_hills.frequency=.033
	_folds.seed=341781
	_folds.frequency=.071

func _sample(x:float,z:float) -> float:
	var p:=Vector2(x,z)
	var outside:=Vector2(maxf(maxf(INNER.position.x-p.x,p.x-INNER.end.x),0.0),maxf(maxf(INNER.position.y-p.y,p.y-INNER.end.y),0.0))
	var d:=maxf(outside.x,outside.y)
	# Die erste Kante ist eben wie Bachtal. Dahinter erheben sich Waldhügel,
	# die vor dem Fernboden wieder langsam abfallen.
	var base:=PLANE_Y*smoothstep(0.,60.,d)
	var shape:=smoothstep(0.,15.,d)*(1.-smoothstep(40.,60.,d))
	var relief:=4.0+_hills.get_noise_2d(x,z)*11.5+_folds.get_noise_2d(x,z)*2.1
	return maxf(PLANE_Y,base+shape*relief)

func height_at(x:float,z:float) -> float:
	# Baryzentrische Interpolation wie im Rastermesh, damit auch die schmalen
	# Stämme nie über einem Hang schweben oder darin verschwinden.
	var a:=floorf(x)
	var b:=floorf(z)
	var u:=x-a
	var v:=z-b
	var h10:=_sample(a+1,b)
	var h01:=_sample(a,b+1)
	if u+v<=1.:
		var h00:=_sample(a,b)
		return h00+(h10-h00)*u+(h01-h00)*v
	var h11:=_sample(a+1,b+1)
	return h11+(h01-h11)*(1.-u)+(h10-h11)*(1.-v)

func build(mat:Material) -> void:
	name="Fernland"
	var outer:=INNER.grow(PAD)
	# Vier nicht überlappende Streifen; ihre Kanten stimmen bis zum Eck überein.
	_strip(Rect2(outer.position,Vector2(outer.size.x,PAD)),mat)
	_strip(Rect2(outer.position.x,INNER.end.y,outer.size.x,PAD),mat)
	_strip(Rect2(outer.position.x,INNER.position.y,PAD,INNER.size.y),mat)
	_strip(Rect2(INNER.end.x,INNER.position.y,PAD,INNER.size.y),mat)

func _strip(rect:Rect2,mat:Material) -> void:
	var v:=PackedVector3Array()
	var n:=PackedVector3Array()
	var uv:=PackedVector2Array()
	var idx:=PackedInt32Array()
	var w:=int(rect.size.x)+1
	var d:=int(rect.size.y)+1
	for z in d:
		for x in w:
			var p:=rect.position+Vector2(x,z)
			v.append(Vector3(p.x,_sample(p.x,p.y),p.y))
			n.append(Vector3(_sample(p.x-1,p.y)-_sample(p.x+1,p.y),2.,_sample(p.x,p.y-1)-_sample(p.x,p.y+1)).normalized())
			uv.append(Vector2(7,7))
			if x<w-1 and z<d-1:
				var i:=z*w+x
				idx.append_array(PackedInt32Array([i,i+1,i+w,i+1,i+1+w,i+w]))
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=v
	arrays[Mesh.ARRAY_NORMAL]=n
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_INDEX]=idx
	var m:=ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var mi:=MeshInstance3D.new()
	mi.mesh=m
	mi.material_override=mat
	mi.layers=16
	mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
