extends RefCounted
## Three continuous ash fields. Each stone and its shadow travel with its dune.
const ROCK := preload("res://arcade/vista/cenere.gdshader")
# Local x, distance from the crest, radius.
const STONES := [
	[Vector3(-9.,1.1,.26),Vector3(-2.,1.4,.15),Vector3(10.,1.1,.3)],
	[Vector3(-6.,1.1,.24),Vector3(2.4,1.35,.39),Vector3(9.8,1.2,.22)],
	[Vector3(-18.,2.,.68),Vector3(-11.45,2.1,.82),Vector3(-11.99,2.2,.36),
		Vector3(5.15,1.95,.94),Vector3(4.44,2.05,.32),Vector3(13.7,1.8,.59)]
]
var noise := FastNoiseLite.new()

func _init() -> void:
	noise.seed = 7331482
	noise.frequency = 1.
	noise.fractal_octaves = 3

func _dune(x: float, z: float, layer: int) -> float:
	var t := x+z*.48+layer*3.1
	var drift := .58*sin(t*.84)+.3*cos(t*1.52)+.23*noise.get_noise_2d(t*.28,z*.25)
	var crest := 1.65-.35*layer+(.19+.067*layer)*drift
	return crest-z*(.19+.03*layer)+.075*sin(z*2.1+x*.78)*sin(z*1.3)

func build(parent: Node3D, layer: int) -> MeshInstance3D:
	var columns := 801 if layer==2 else 521
	var rows := 53 if layer==2 else 25
	var width := 52. if layer==2 else 36.
	var points := PackedVector3Array()
	var faces := PackedInt32Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	for j in rows:
		var u := float(j)/(rows-1)
		var z := u*5.
		for i in columns:
			var x := width*(float(i)/(columns-1)-.5)
			var stone := 0.
			var shadow := 0.
			for b: Vector3 in STONES[layer]:
				var dx := (x-b.x)/b.z
				if dx< -1.2 or dx>4.5:
					continue
				var dz := (z-b.y)/b.z
				var r := Vector2(dx,dz).length()
				if r<1.:
					var fracture := noise.get_noise_2d(x*4.,z*3.)
					stone = maxf(stone,b.z*(.59+.18*fracture)*(1.-smoothstep(.14,1.,r)))
				var tail := clampf(dx,0.,3.3)
				var d := Vector2(dx-tail,dz-tail*.10).length()
				shadow = maxf(shadow,1.-smoothstep(.62,1.,d+tail*.12))
			var k := points.size()
			points.append(Vector3(x,_dune(x,z,layer)+stone,-29.+layer*9.+z))
			colors.append(Color(shadow,smoothstep(.005,.07,stone),u))
			if i and j:
				faces.append(k-columns-1)
				faces.append(k-columns)
				faces.append(k)
				faces.append(k-columns-1)
				faces.append(k)
				faces.append(k-1)
	for k in points.size():
		var dx := points[k+int(k%columns<columns-1)]-points[k-int(k%columns>0)]
		var next := k+columns if k+columns<points.size() else k
		var prev := k-columns if k>=columns else k
		var dz := points[next]-points[prev]
		normals.append(dz.cross(dx).normalized())
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = faces
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var material := ShaderMaterial.new()
	material.shader = ROCK
	material.set_shader_parameter("layer",layer)
	var node := MeshInstance3D.new()
	node.name = ["Far dunes","Ash ridges","Landing dunes"][layer]
	node.mesh = mesh
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node
