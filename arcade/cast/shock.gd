extends Node3D
var art = preload("res://arcade/cast/sculpt.gd").new()
const WHITE = "fffef0"
const DARK = "06081a"
var root_bones: Node3D
var skull: Node3D
var sparks: Node3D
var limbs: Array[Node3D] = []
var silhouette := ShaderMaterial.new()
var original := {}
var until := -1.

func _init() -> void:
	hide()
	silhouette.shader = preload("res://arcade/cast/shock.gdshader")

func start(time: float) -> void:
	until = time+.12
	if not skull:
		_build()

# Restore the costume before the puppet updates cloak, equipment and animations.
func restore() -> void:
	hide()
	for node in original:
		if not is_instance_valid(node):
			continue
		if node.mesh is QuadMesh:
			node.visible = original[node]
		else:
			node.material_override = original[node]
	original.clear()

func sync(h, time: float) -> void:
	if time>=until:
		return
	show()
	transform = h.mirror.transform.translated_local(Vector3(0,0,2.95))
	for node in h.mirror.find_children("*","MeshInstance3D",true,false):
		if node.mesh is QuadMesh:
			original[node] = node.visible
			node.hide()
		else:
			original[node] = node.material_override
			node.material_override = silhouette
	var hp: Vector3 = h.body.transform*h.head.position
	skull.position = Vector3(hp.x,hp.y+.028,.24)
	sparks.rotation.z = .08*sin(time*115.)
	if h.hand.visible:
		h.hand.position.x = -.26
		h.hand.rotation.z = -1.32
	for i in 2:
		var leg: Transform3D = h.body.transform*h.legs[i].transform
		var knee: Transform3D = leg*h.knees[i].transform
		var ankle: Vector3 = knee*h.soles[i].transform*Vector3(-.042,.15,0.)
		var mid := knee.origin
		if h.grips.visible:
			ankle = h.boots[i].position
			mid = leg.origin.lerp(ankle,.5)+Vector3(.07,0,0)
		_link(i*3,leg.origin,mid)
		_link(i*3+1,mid,ankle)
		_link(i*3+2,ankle,ankle+Vector3(.115,-.062,0))
	var tip: Vector3 = h.arm.transform*Vector3(.61,0,0)
	var shoulder := Vector3(.174,-.086,0)
	var elbow := shoulder.lerp(tip,.5)+Vector3(0,-.045,0)
	_link(6,shoulder,elbow)
	_link(7,elbow,tip)

func _link(index: int, a: Vector3, b: Vector3) -> void:
	var link := limbs[index]
	var delta := Vector2(b.x-a.x,b.y-a.y)
	link.position = Vector3(a.x,a.y,0)
	link.rotation.z = delta.angle()
	link.scale.x = maxf(.01,delta.length()/.22)


func oval(x,y,z,w,h,color=WHITE,shape=1.):
	return art.part(root_bones,color,x,y,z,w,h,.025,shape,art.LED)
func bone(a: Vector2,b: Vector2,w:=.055,z:=0.,color:=WHITE):
	var c = (a+b)*.5
	oval(c.x,c.y,z,a.distance_to(b),w,color,art.PUFF).rotation.z = (b-a).angle()
	for p in [a,b]:
		oval(p.x,p.y,z,w*1.35,w*1.35,color)
# The lost explorer and Elio's shock pose share the same skull.
static func make_skull(model, parent: Node3D) -> Node3D:
	var head: Node3D = model.joint(parent)
	model.part(head,WHITE,0,.035,0,.736,.562,.025,.82,model.LED)
	model.part(head,WHITE,.02,-.115,.025,.55,.213,.025,model.OVAL,model.LED)
	model.part(head,WHITE,.02,-.228,.015,.44,.17,.025,model.BLOCK,model.LED)
	for side in [-1,1]:
		model.part(head,DARK,.04+side*.156,.036,.055,.204,.224,.025,model.OVAL,model.LED).rotation.z = -.17*side
		model.part(head,"a9faff",.06+side*.156,.065,.09,.047,.05,.025,model.OVAL,model.LED)
		model.part(head,DARK,.04+side*.026,-.095,.06,.049,.075,.025,model.OVAL,model.LED).rotation.z=.34*side
	model.part(head,DARK,.02,-.237,.046,.452,.026,.025,model.OVAL,model.LED)
	for i in 3:
		model.part(head,DARK,.02+(i-1)*.106,-.233,.065,.022,.16,.025,model.BLOCK,model.LED)
	head.rotation.z = .08
	return head

func _build() -> void:
	skull = make_skull(art,self)
	root_bones = self
	bone(Vector2(.01,.14),Vector2(-.04,-.354),.06)
	for side in [-1,1]:
		for i in 3:
			var y = -.056-i*.094
			oval(-.024+side*(.107-.009*i),y,.065,.233-.023*i,.052).rotation.z=-side*.17
		oval(-.04+side*.093,-.353,.04,.18,.092).rotation.z=-side*.24
	bone(Vector2(-.202,-.032),Vector2(-.414,-.115))
	bone(Vector2(-.414,-.115),Vector2(-.615,-.016))
	for i in 8:
		root_bones = art.joint(self)
		limbs.append(root_bones)
		bone(Vector2.ZERO,Vector2(.22,0))
	sparks = art.joint(self)
	root_bones = sparks
	for i in 9:
		var a = Vector2.RIGHT.rotated(.23+i*TAU/9.)
		var b = a.orthogonal()
		var start = a*(.89+.12*sin(12.*i))
		var prev = start
		for delta in [a*.157+b*.081,a*.124-b*.047,a*.297+b*.091]:
			bone(prev,start+delta,.024,.35,"aaffff")
			prev=start+delta
	art.group_parts(self,"shock")
