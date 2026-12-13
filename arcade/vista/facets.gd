extends RefCounted
## Batches a complete parallax layer into a single mesh. Baked key and bounce
## lighting keep the distant cliffs independent of underground point lights.

var points := PackedVector3Array()
var colors := PackedColorArray()
var shade := 1.0
var origin := Vector3.ZERO
var sun := Vector3(0.71,0.65,0.31).normalized()


func finish(parent: Node3D, label: String, mat: Material) -> MeshInstance3D:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = mesh
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	points.clear()
	colors.clear()
	return node


func tri(a: Vector3,b: Vector3,c: Vector3,col: Color) -> void:
	var n := (b-a).cross(c-a).normalized()
	if n.z < 0:
		n = -n
	var l := n.dot(sun)
	var high := maxf(l,0.0)
	var spec := pow(maxf(0,n.dot((sun+Vector3.BACK).normalized())),24.0)
	var rim := pow(1.0-absf(n.z),4.0)
	var tint := col * Color(0.67+0.52*high,0.59+0.57*high,0.66+0.39*high)
	tint += Color(0.38,0.28,0.16)*spec + Color(0.23,0.14,0.11)*rim*high
	tint += Color(0.04,0.028,0.11)*maxf(0.0,-l)
	tint = col.lerp(tint,shade).clamp()
	tint.a = 1.0
	points.append(origin+a)
	points.append(origin+b)
	points.append(origin+c)
	colors.append(tint)
	colors.append(tint)
	colors.append(tint)


func face(a: Vector3,b: Vector3,c: Vector3,d: Vector3,col: Color) -> void:
	tri(a,b,c,col)
	tri(a,c,d,col)


func box(x: float,y: float,z: float,w: float,h: float,d: float,col: Color,bevel := 0.02) -> void:
	var p := Vector3(x,y,z)
	var r := Vector3(w,h,d)*0.5
	var cut := minf(bevel,minf(r.x,minf(r.y,r.z))*0.85)
	var f := r - Vector3.ONE*cut
	var top := p + Vector3.BACK*r.z
	var u := Vector3.RIGHT*f.x
	var v := Vector3.UP*f.y
	face(top-u-v,top+u-v,top+u+v,top-u+v,col)
	for s: float in [-1.0,1.0]:
		var i := s*Vector3.RIGHT*r.x
		var j := s*Vector3.UP*r.y
		var k := Vector3.BACK*f.z
		face(top+s*u-v,top+s*u+v,p+i+v+k,p+i-v+k,col)
		face(top+s*v-u,top+s*v+u,p+j+u+k,p+j-u+k,col)
		face(p+i+v+k,p+i-v+k,p+i-v-k,p+i+v-k,col)
		face(p+j+u+k,p+j-u+k,p+j-u-k,p+j+u-k,col)
		for t: float in [-1.0,1.0]:
			var q := p+i+t*v
			var h_edge := p+s*u+Vector3.UP*r.y*t
			tri(top+s*u+t*v,q+k,h_edge+k,col)
			face(q+k,h_edge+k,h_edge-k,q-k,col)
	face(p-u-v-Vector3.BACK*r.z,p+u-v-Vector3.BACK*r.z,p+u+v-Vector3.BACK*r.z,p-u+v-Vector3.BACK*r.z,col)


func tube(a: Vector3,b: Vector3,r: float,tip: float,col: Color,sides := 10) -> void:
	var axis := (b-a).normalized()
	var u := axis.cross(Vector3.BACK if absf(axis.z)<0.99 else Vector3.UP).normalized()
	var v := axis.cross(u)
	var old := u
	for j in range(1,sides+1):
		var angle := TAU*j/sides
		var dir := u*cos(angle)+v*sin(angle)
		face(a+r*old,a+r*dir,b+tip*dir,b+tip*old,col)
		if axis.z > 0.0:
			tri(b+tip*dir,b+tip*old,b,col)
		old = dir


func orb(p: Vector3,r: Vector3,col: Color,sides := 10) -> void:
	var bands := 6
	for i in bands:
		var a := PI*i/bands
		var b := PI*(i+1)/bands
		var dir := Vector3.RIGHT
		for j in range(1,sides+1):
			var t := TAU*j/sides
			var next := Vector3(cos(t),0,sin(t))
			var lo := Vector3.UP*cos(a)
			var hi := Vector3.UP*cos(b)
			face(p+(lo+dir*sin(a))*r,p+(lo+next*sin(a))*r,
				p+(hi+next*sin(b))*r,p+(hi+dir*sin(b))*r,col)
			dir = next
