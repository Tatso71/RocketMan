extends MeshInstance3D
## Opaque foreground silhouettes traced in pixel coordinates on the valley art.
## One mesh for the entire strip. The storm and the camp stay on the sky plane.
const ART := preload("res://arcade/vista/fulmen.png")
const RIDGE := [424,785, 429,751, 421,738, 435,701, 480,683, 505,691, 535,713, 553,715,
	572,726, 580,732, 584,714, 594,704, 600,718, 597,736, 614,726,
	614,738, 609,748, 626,745, 626,750, 646,751, 685,756, 702,779]
const ROCKS := [1115,778, 1143,754, 1172,746, 1196,753, 1220,747,
	1255,722, 1288,729, 1323,721, 1341,726, 1369,745, 1398,757, 1405,780]
const SHARDS := [6,785, 22,753, 12,746, 26,723, 24,709, 41,717, 35,698, 41,686,
	51,697, 56,721, 62,696, 71,672, 89,657, 93,679, 82,720,
	103,705, 97,723, 109,729, 122,746, 144,748, 175,780]

func _init() -> void:
	var strip := SurfaceTool.new()
	strip.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(-4,5):
		var x := i*10.4
		_outcrop(strip,ROCKS,x-3.1,.014,i%2==0)
		_outcrop(strip,RIDGE if i%2==0 else SHARDS,x+1.6,.010 if i%2==0 else .008,i%3==0)
	mesh = strip.commit()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_texture = ART
	mat.albedo_color = Color(.78,.84,.9)
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	position.z = -10.

func _outcrop(strip: SurfaceTool, outline: Array, x: float, scale_px: float, flip: bool) -> void:
	var center: float = (float(outline.front())+outline[-2])*.5
	var polygon := PackedVector2Array()
	for i in range(0,outline.size(),2):
		polygon.append(Vector2(outline[i],outline[i+1]))
	polygon.append(Vector2(polygon[-1].x,792))
	polygon.append(Vector2(polygon[0].x,792))
	for index in Geometry2D.triangulate_polygon(polygon):
		var pixel := polygon[index]
		strip.set_uv(pixel/ART.get_size())
		strip.add_vertex(Vector3(x+(pixel.x-center)*scale_px*(-1. if flip else 1.),
			(792.-pixel.y)*scale_px-.22,0.))
