extends RefCounted
## Schienenverlauf: liefert zu einer Bogenlaenge die Lage des Wagens.

var total := 0.0
var step := 0.5
var n := 0
var p := PackedVector3Array()
var t := PackedVector3Array()
var u := PackedVector3Array()
var lift_a := 0.0
var lift_b := 0.0


func _init(d: Dictionary) -> void:
	total = d["total"]
	step = d["step"]
	lift_a = d["lift"][0]
	lift_b = d["lift"][1]
	p = _vecs(d["p"])
	t = _vecs(d["t"])
	u = _vecs(d["u"])
	n = p.size()


static func _vecs(a: Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	out.resize(a.size())
	for i in a.size():
		out[i] = Vector3(a[i][0], a[i][1], a[i][2])
	return out


## x = Fahrtrichtung, y = oben, z = rechts
func frame(s: float) -> Transform3D:
	var f := fposmod(s, total) / step
	var i := int(f) % n
	var j := (i + 1) % n
	var w := f - floorf(f)
	var fwd := t[i].lerp(t[j], w).normalized()
	var up := u[i].lerp(u[j], w)
	var right := fwd.cross(up).normalized()
	up = right.cross(fwd)
	return Transform3D(Basis(fwd, up, right), p[i].lerp(p[j], w))


func slope(s: float) -> float:
	var f := fposmod(s, total) / step
	var i := int(f) % n
	return lerpf(t[i].y, t[(i + 1) % n].y, f - floorf(f))
