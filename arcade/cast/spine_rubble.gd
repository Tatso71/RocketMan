extends RefCounted

# A central fractured tile and two skirts that disappear with adjacent terrain.
var tiles := SurfaceTool.new()

func build(section: int) -> ArrayMesh:
	tiles.begin(Mesh.PRIMITIVE_TRIANGLES)
	if section<0:
		faceted_rock(Vector2(-.467,.084),.121,.67,.23)
		rock(-.91,.013,.073,.035,-.012,1.04)
		rock(-.78,.018,.105,.055,-.02,1.05)
		rock(-.63,.011,.158,.085,-.04,1.06)
		rock(-.515,.008,.085,.043,-.02,1.09)
	elif section>0:
		faceted_rock(Vector2(.444,.075),.119,-.58,.91)
		rock(.625,.017,.155,.091,.029,1.06)
		rock(.76,.014,.102,.049,.021,1.05)
		rock(.92,.013,.064,.029,.009,1.04)
	else:
		fracture()
	return tiles.commit()

func face(a: Vector2,b: Vector2,c: Vector2,tint: String,z: float) -> void:
	tiles.set_color(Color(tint).darkened(.14))
	for p in [a,b,c]:
		tiles.add_vertex(Vector3(p.x,p.y,z))


func rock(x: float,y: float,w: float,h: float,lean: float,z: float) -> void:
	var m=Vector2(x,y)
	var a=m+Vector2(-w*.54,-.01)
	var b=m+Vector2(-w*.46+lean,h*.76)
	var c=m+Vector2(-w*.18+lean,h)
	var d=m+Vector2(w*.45+lean,h*.77)
	var e=m+Vector2(w*.52,h*.14)
	var f=m+Vector2(w*.29,-h*.19)
	var g=m+Vector2(-w*.27,-h*.25)
	var r=m+Vector2(lean*.65+w*.09,h*.55)
	face(a,b,g,"803b20",z)
	face(b,r,g,"c66328",z)
	face(b,c,r,"ffbe51",z)
	face(c,d,r,"ffdd75",z)
	face(r,d,e,"8c3f1b",z)
	face(f,r,e,"713519",z)
	face(g,r,f,"a44a1c",z)
	face(c,b,b.lerp(r,.23),"ffdb79",z+.002)

func fracture() -> void:
	for side in [-1,1]:
		var a=Vector2(.16*side,.03)
		var b=Vector2(.36*side,-.13)
		var c=Vector2(.31*side,-.21)
		face(a,b,b+Vector2(-.04*side,.012),"56271b",1.01)
		face(b,c,b+Vector2(-.04*side,.012),"56271b",1.01)
		face(c,c+Vector2(.16*side,-.15),c+Vector2(.006,.026),"652914",1.01)
		face(c,c+Vector2(-.12*side,-.19),c+Vector2(.022*side,0),"602919",1.01)
	face(Vector2(-.48,.045),Vector2(.48,.055),Vector2(.04,-.092),"512119",1.02)
	rock(-.44,.015,.224,.128,-.049,1.07)
	faceted_rock(Vector2(-.205,.082),.157,-.31,.51)
	faceted_rock(Vector2(.16,.092),.174,.46,.74)
	rock(.432,.014,.235,.141,.047,1.08)
	rock(-.025,.002,.18,.099,.009,1.10)
	rock(.334,.006,.136,.075,.025,1.11)

# Project the five pairs of kite faces of a pentagonal trapezohedron.
func faceted_rock(center: Vector2,r: float,tilt: float,turn: float) -> void:
	var rot=Basis(Vector3.FORWARD,tilt)*Basis(Vector3.RIGHT,1.05)*Basis(Vector3.UP,turn)
	var ring=[]
	for i in 10:
		var a=i*PI/5.
		ring.append(rot*Vector3(cos(a),.10557 if i%2==0 else -.10557,sin(a)))
	var palette=["6b301b","85391d","a54821","c15821","ca6125","df7b2c","ef983b","ffb653"]
	for i in 10:
		var peak=rot*Vector3(0,1. if i%2==0 else -1.,0)
		var a=ring[(i+9)%10]
		var b=ring[i]
		var c=ring[(i+1)%10]
		var normal=(a-peak).cross(c-peak).normalized()
		if normal.dot(peak)<0: normal=-normal
		if normal.z<=0: continue
		var light=normal.dot(Vector3(-.48,.86,.27).normalized())
		var tint=palette[clampi(roundi(3.35+light*4.2),0,7)]
		var pts=[]
		for v in [peak,a,b,c]:
			pts.append(center+Vector2(v.x*1.14,v.y)*r)
		face(pts[0],pts[1],pts[2],tint,1.085)
		face(pts[0],pts[2],pts[3],tint,1.085)
