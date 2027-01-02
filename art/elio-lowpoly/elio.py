"""Blender 5.3: blender -b --factory-startup --python elio.py
Run in background from a factory-startup file.
"""
from pathlib import Path
import math
from math import sin, cos, radians as rad, sqrt, pi
import bpy
from mathutils import Vector as V, Matrix

OUT = Path(__file__).resolve().parent
if not bpy.app.background or bpy.data.filepath:
    raise RuntimeError('Usare Blender in background con --factory-startup')
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.name = 'Elio • Low Poly'
bpy.context.window.scene = scene
scene.unit_settings.system = 'METRIC'
def material(name, color, metal=0, rough=.35, coat=.15, emission=0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes.get('Principled BSDF')
    rgba = tuple((c/255)**2.2 for c in bytes.fromhex(color)) + (1,)
    m.diffuse_color = rgba
    for key,value in [('Base Color',rgba),('Metallic',metal),('Roughness',rough),('Coat Weight',coat),('Coat Roughness',.15),('Transmission Weight',0),('Alpha',1),('Emission Color',rgba),('Emission Strength',emission)]:
        b.inputs[key].default_value = value
    return m
Z = V((0,0,1))
X = V((1,0,0))
Y = V((0,1,0))
def group(name):
    global col
    col=bpy.data.collections.new(name)
    scene.collection.children.link(col)
def add(name,data,loc,rot=None):
    o=bpy.data.objects.new(name,data)
    col.objects.link(o)
    o.location=V(loc)-pivot
    o.parent=parent
    if rot is not None:
        o.rotation_mode='QUATERNION'
        o.rotation_quaternion=rot
    return o
def mesh(name,v,f,mat,loc,rot=None,smooth=True,bevel=0):
    m=bpy.data.meshes.new(name)
    m.from_pydata(v,[],f)
    m.materials.append(mat)
    m.update()
    o=add(name,m,loc,rot)
    if smooth:
        for p in m.polygons:p.use_smooth=True
    if bevel:
        b=o.modifiers.new('Raccordi','BEVEL')
        b.width=bevel
        b.segments=1
        b.harden_normals=True
        o.modifiers.new('Normali','WEIGHTED_NORMAL')
    return o
O=V((0,0,0))
H=Z*1.54
parent=None
pivot=O
group("00 • Controlli")
def joint(name,p,par=None):
    global parent,pivot
    parent,pivot=par,(V(par['anchor']) if par else O)
    o=add(name,None,p)
    o.empty_display_type='PLAIN_AXES'
    o.empty_display_size=.069
    o['anchor']=list(p)
    parent,pivot=o,p
    return o
from mathutils import Quaternion as Q
N=-Y
H=Z*1.637+N*.024
scene.render.engine='CYCLES'
scene.cycles.samples=10
scene.cycles.use_denoising=True
scene.render.resolution_x=800
scene.render.resolution_y=960
scene.render.resolution_percentage=100
scene.render.film_transparent=True
scene.view_settings.view_transform='Khronos PBR Neutral'
scene.world=bpy.data.worlds.new("Luce diffusa")
scene.world.color=(.58,.42,.76)
white=material('Porcellana','FFF4E9',.04,.45)
ice=material('Bianco ombra','D3C0C7',.1,.42)
navy=material('Blu profondo','36314C',.11,.5)
indigo=material('Guanti','696079',.14,.48)
black=material('Gomma','130F25',.04,.62)
orange=material('Arancio','FF610C',.1,.38)
gold=material('Oro','FFAD21',.32,.32)
aqua=material('Energia','31F6FF',.05,.26,.2,1.4)
teal=material('Visiera','06788F',.4,.22)
inner=material('Interno','033548',.25,.36)
def use(o):
    global parent,pivot
    parent=o
    pivot=V(o['anchor']) if o else O
def rings(name,p,rows,m,steps=8,axis=Z,smooth=False):
    vs=[];fs=[]
    for z,x,y in rows:
        for i in range(steps):
            a=2*pi*(i+.5)/steps
            vs.append((x*cos(a),y*sin(a),z))
    for k in range(len(rows)-1):
        for i in range(steps):
            a=k*steps+i;b=k*steps+(i+1)%steps
            fs.append((a,b,b+steps,a+steps))
    fs.extend([tuple(reversed(range(steps))),tuple(range(len(vs)-steps,len(vs)))])
    return mesh(name,vs,fs,m,p,Z.rotation_difference(axis),smooth)
def disc(name,p,r,d,m,axis=Z,count=12):
    return rings(name,p,[(-d/2,r,r),(d*.27,r,r),(d/2,r*.92,r*.92)],m,count,axis)
def box(name,p,dim,m,b=.018):
    x,y,z=V(dim)/2
    v=[(a*x,c*y,l*z)for l in (-1,1) for a,c in [(-1,-1),(1,-1),(1,1),(-1,1)]]
    return mesh(name,v,[(3,2,1,0),(4,5,6,7)]+[(i,(i+1)%4,(i+1)%4+4,i+4) for i in range(4)],m,p,None,False,b)
def gem(name,p,r,m,steps=10):
    return rings(name,p,[(sin(a*pi/8)*r.z,max(.001,cos(a*pi/8))*r.x,max(.001,cos(a*pi/8))*r.y) for a in range(-4,5)],m,steps)
def parts(name,p,rows,colors,steps=8):
    for i,m in enumerate(colors):
        rings(name,p,rows[i:i+2],m,steps)
root=joint('Elio',O)
pelvis=joint('Bacino',Z*.71,root)
body=joint('Torace',Z*.85,pelvis)
group('01 • Tuta')
parts('Corazza',O,[(.76,.21,.152),(.88,.235,.18),(.935,.276,.204),(1.04,.305,.218),(1.1,.324,.219),(1.18,.328,.202),(1.255,.238,.163)],[navy,ice,white,orange,white,white])
disc('Colletto',Z*1.25,.235,.124,navy)
disc('Guarnizione',Z*1.282,.238,.039,ice)
# Tapered breastplate with a recessed orange badge.
def shield(name,p,outline,depth,m):
    v=[(x*scale,y,z*scale) for scale,y in [(1,0),(1,-depth*.64),(.86,-depth)] for x,z in outline]
    n=len(outline)
    f=[tuple(range(n-1,-1,-1)),tuple(range(2*n,3*n))]
    for j in (0,n):
        for i in range(n):
            a=j+i;b=j+(i+1)%n
            f.append((a,b,b+n,a+n))
    return mesh(name,v,f,m,p,None,False)
shield('Pettorale',N*.195+Z*1.082,[(-.054,-.155),(.054,-.155),(.177,.049),(.099,.148),(-.099,.148),(-.177,.049)],.087,white)
shield('Emblema',N*.282+Z*1.1,[(-.035,-.076),(.035,-.076),(.058,.071),(.045,.085),(-.045,.085),(-.058,.071)],.021,orange)
for side in [-1,1]:
    box('Fianchetto',V((side*.217,-.125,.974)),(.079,.081,.224),white,.022).rotation_euler.y=side*.51
pack=joint('Zaino',V((0,.241,1.045)),body)
box('Modulo',pivot,(.412,.284,.459),navy,.061)
box('Coperchio',pivot+Y*.081,(.358,.156,.368),ice,.04)
box('Spia',pivot+Y*.145,(.215,.024,.044),aqua,.01)
use(pelvis)
gem('Bacino',Z*.72,V((.256,.17,.168)),navy)
disc('Cintura',Z*.79,.259,.126,black)
for i in range(10):
    a=i*2*pi/10
    box('Maglia',V((.247*sin(a),-.192*cos(a),.793)),(.135,.083,.109),indigo,.014).rotation_euler.z=a
box('Fibbia',V((0,-.247,.792)),(.185,.078,.147),orange,.018)
group('02 • Casco')
head=joint('Testa',H,body)
# Shell, gaskets and visor seat revolve around the gaze axis.
parts('Calotta',H,[(-.454,.08,.08),(-.415,.199,.191),(-.32,.319,.313),(-.214,.387,.375),(-.104,.433,.415),(-.018,.445,.433),(.067,.443,.431),(.162,.419,.406),(.22,.401,.376),(.244,.385,.364),(.251,.353,.333),(.258,.338,.319)],[navy,ice,white,white,navy,orange,white,white,ice,navy,teal],20)
# Rotate each shell section about the same centre.
for o in head.children:o.rotation_quaternion=Z.rotation_difference(N)
# Rounded visor, removable for the final portrait pass.
glass=material('Cristallo petrolio','03445D',.26,.28,.18)
dome=rings('Visiera',H,[(.252,.346,.323),(.31,.329,.301),(.374,.29,.26),(.426,.226,.194),(.48,.13,.115),(.496,.018,.018)],glass,24,N,True)
def rim(name,profile,m):
    # Sections travel from the cheek to the chin and back on the opposite side.
    path=profile+[(-x,y,z,h) for x,y,z,h in reversed(profile[:-1])]
    verts=[]
    for x,y,z,h in path:
        normal=V((x,-y,0)).normalized()
        for d,t in [(-.038,-.5),(.018,-.5),(.038,-.32),(.038,.32),(.018,.5),(-.038,.5)]:
            verts.append(V((x,-y,z))+normal*d+Z*h*t)
    faces=[]
    for i in range(len(path)-1):
        for j in range(6):
            a=6*i+j;b=6*i+(j+1)%6
            faces.append((a,a+6,b+6,b))
    faces.extend([tuple(range(6)),tuple(range(len(verts)-1,len(verts)-7,-1))])
    return mesh(name,verts,faces,m,H,None,False)
rim('Arcata',[(.4,.048,.095,.098),(.346,.182,.199,.088),(.24,.257,.293,.094),(.13,.317,.333,.089),(0,.337,.336,.084)],white)
rim('Mentoniera',[(.412,.022,-.076,.125),(.393,.136,-.126,.115),(.344,.226,-.168,.112),(.307,.261,-.198,.113),(.236,.302,-.313,.087),(.147,.345,-.327,.09),(.092,.382,-.293,.106),(0,.393,-.287,.113)],white)
# Cheek plates taper into the chin guard. Their inset follows the same slope.
for s in (-1,1):
    for dist,r,d,m in [(.413,.162,.061,navy),(.444,.152,.053,white),(.476,.118,.023,indigo),(.491,.092,.017,black),(.503,.082,.016,orange)]:
        disc('Auricolare',H+s*X*dist+Z*.012,r,d,m,X*s,18)
    box('Segno',H+X*s*.514+Z*.012,(.007,.145,.013),white,.002).rotation_euler.x=-.38
    for name,offset,m,shape in [
        ('Guanciale',.0,navy,[(.025,-.094),(.221,-.165),(.323,-.35),(.19,-.348),(.028,-.263),(-.036,-.142)]),
        ('Intarsio',.009,orange,[(.057,-.16),(.206,-.218),(.264,-.302),(.113,-.248)])]:
        pts=[]
        for d in [-.094,0]:
            for y,z in shape:pts.append((s*(.449-y*.415+offset+d),-y,z))
        n=len(shape)
        polys=[tuple(reversed(range(n))),tuple(range(n,2*n))]+[(j,(j+1)%n,n+(j+1)%n,n+j) for j in range(n)]
        mesh(name,pts,[f if s==1 else f[::-1] for f in polys],m,H,None,False,.005)
for name,y,z,w,h,m in [('Cornice',.432,-.29,.174,.071,navy),('Aria',.44,-.29,.147,.05,orange),('Sede',.369,.348,.206,.05,indigo),('Frontale',.377,.348,.184,.033,orange)]:
    box(name,H+N*y+Z*z,(w,.016,h),m,.006).rotation_euler.x=.27 if z>0 else -.24
# UVs retain all nine original cells. Selector uses the six in-game expressions.
face=material('Elio • espressioni','FFFFFF')
tree=face.node_tree
image=bpy.data.images.load(str(OUT.parents[1]/'arcade/cast/elio_faces.png'))
image.pack()
tex=tree.nodes.new('ShaderNodeTexImage');tex.image=image
b=tree.nodes.get('Principled BSDF')
for key in ['Base Color','Emission Color']:tree.links.new(tex.outputs['Color'],b.inputs[key])
tree.links.new(tex.outputs['Alpha'],b.inputs['Alpha'])
b.inputs['Emission Strength'].default_value=.60
b.inputs['Roughness'].default_value=1
b.inputs['Specular IOR Level'].default_value=0.
face.surface_render_method='DITHERED'
vs=[];fs=[];uv=[]
for j in range(13):
    for i in range(13):
        x=i/12-.5;z=j/12-.5
        vs.append((x*.631,-.316+.14*x*x+.04*z*z,z*.64))
        uv.append(((x+.49)/3,(z+2.515)/3))
        k=len(vs)-1
        if i*j:fs.append((k-14,k-13,k,k-1))
panel=mesh('Viso',vs,fs,face,H,None,True)
layer=panel.data.uv_layers.new(name='Sorriso')
for l in panel.data.loops:layer.data[l.index].uv=uv[l.vertex_index]
panel.hide_render=True
panel.hide_set(True)
group('03 • Gambe')
legs=[]
for s,side in [(-1,'D'),(1,'S')]:
    p=V((s*.157,0,.651))
    hip=joint('Anca.'+side,p,pelvis)
    parts('Coscia',p,[(-.236,.11,.119),(-.173,.132,.137),(-.044,.143,.144),(.019,.094,.1)],[ice,white,white])
    k=p-Z*.237
    knee=joint('Ginocchio.'+side,k,hip)
    gem('Snodo',k,V((.107,.11,.124)),navy)
    parts('Gambale',k,[(-.246,.143,.14),(-.204,.152,.147),(-.07,.144,.134),(-.025,.093,.091)],[ice,white,white])
    ankle=joint('Caviglia.'+side,p-Z*.491,knee)
    base=p-Z*.651+N*.062
    # Rounded heel, broad toe, moulded sole with recessed tread gaps.
    def edge(a):
        return V((.193*math.copysign(abs(sin(a))**.73,sin(a)),-.24*math.copysign(abs(cos(a))**.75,cos(a)),0))
    def band(label,rows,m):
        pts=[edge(i*pi/12)*r+Z*h for h,r in rows for i in range(24)]
        polys=[]
        for row in range(len(rows)-1):
            for i in range(24):
                a=row*24+i;b=row*24+(i+1)%24
                polys.append((a,b,b+24,a+24))
        polys.extend([tuple(reversed(range(24))),tuple(range(len(pts)-24,len(pts)))])
        mesh(label,pts,polys,m,base,None,False)
    band('Gomma',[(0,.885),(.066,.91),(.071,.979),(.102,.961),(.113,.916)],indigo)
    for i in range(12):
        pts=[edge(i*pi/6+angle)*r+Z*h for h,k in [(0,1.02),(.072,.985)] for r,angle in [(.86,-.201),(k,-.201),(k,.201),(.86,.201)]]
        mesh('Tassello',pts,[(3,2,1,0),(4,5,6,7)]+[(j,(j+1)%4,(j+1)%4+4,j+4) for j in range(4)],indigo,base,None,False,.004)
    band('Guardolo',[(.11,.911),(.12,.903),(.128,.86)],black)
    rings('Scafo',base-N*.032,[(.119,.174,.207),(.151,.169,.189),(.216,.147,.158)],navy,12)
    toe=base+Z*.122+N*.091
    rings('Bordo punta',toe,[(-.003,.15,.135),(.011,.148,.134),(.018,.138,.128)],orange,16)
    rings('Puntale',toe,[(.014,.139,.128),(.055,.131,.119),(.096,.099,.094),(.118,.054,.048)],orange,10,Z,False)
    legs.append((hip,knee,ankle))
group('04 • Braccia')
arms=[]
for s,side in [(-1,'D'),(1,'S')]:
    p=V((s*.361,0,1.147))
    arm=joint('Spalla.'+side,p,body)
    gem('Giunto',p,V((.122,.113,.132)),navy)
    parts('Spallaccio',p,[(-.199,.121,.124),(-.133,.163,.158),(-.066,.165,.161),(.032,.15,.146),(.097,.092,.093)],[white,orange,white,white])
    socket=p-Z*.172
    for dist,r,d,m in [(.115,.108,.086,navy),(.164,.055,.014,orange)]:
        disc('Rotore',socket+X*s*dist,r,d,m,X*s,14)
    box('Tacca',socket+X*s*.174,(.008,.144,.012),white,.002).rotation_euler.x=.32
    e=p-Z*.258
    elbow=joint('Gomito.'+side,e,arm)
    gem('Giunto',e,V((.116,.114,.114)),navy)
    parts('Avambraccio',e,[(-.247,.092,.092),(-.201,.123,.117),(-.088,.128,.13),(-.04,.084,.085)],[ice,white,white])
    box('Inserto',e+X*s*.117-Z*.148,(.015,.076,.106),orange,.006)
    wrist=joint('Polso.'+side,e-Z*.242,elbow)
    hand=p-Z*.563
    # Low, wide knuckles and folded fingertips under a single dorsal plate.
    box('Palmo',hand,(.172,.208,.158),navy,.032)
    box('Dorso',hand+X*s*.049+Z*.018,(.106,.215,.135),indigo,.023).rotation_euler.y=-s*.12
    for j in range(4):
        offset=(j-1.5)*.052
        digit=hand+Y*offset-Z*(.079-.008*abs(j-1.5))
        box('Nocca',digit+X*s*.031,(.121,.051,.094),navy,.012).rotation_euler.y=s*.38
        box('Falange',digit-X*s*.035-Z*.017,(.098,.049,.061),navy,.011).rotation_euler.y=-s*.23
    thumb=hand-X*s*.062+N*.097
    box('Pollice',thumb,(.095,.079,.114),indigo,.02).rotation_euler.y=-s*.58
    box('Presa',thumb-X*s*.039-Z*.044,(.077,.072,.077),navy,.016)
    arms.append((arm,elbow,wrist))
group('05 • Fucile')
G=N*.505+Z*1.124
gun=joint('Raggio',G,root)
box('Canna',G,(.214,.24,.203),white,.036)
box('Impugnatura',G-Z*.108,(.159,.113,.18),navy)
disc('Nucleo',G+N*.218,.096,.313,teal,N)
for i in range(3):
    centre=G+N*(.143+.094*i)
    disc('Bobina',centre,.157,.038,gold,N,16)
    disc('Carica',centre+N*.028,.111,.018,aqua,N)
disc('Mirino',G+N*.298+Z*.232,.058,.192,orange,N)
box('Supporto',G+N*.298+Z*.162,(.043,.05,.101),navy)
disc('Lente',G+N*.398+Z*.232,.05,.012,aqua,N)
gem('Scintilla',G+N*.431,V((.064,.117,.064)),aqua)
for side in [-1,1]:
    disc('Selettore',G+X*side*.116,.073,.032,orange,X*side)
    disc('Spia',G+X*side*.136,.045,.018,aqua,X*side)
# Two-link reach with a preferred elbow plane.
for frame,angle in [(1,None),(24,0),(48,26),(72,0),(95,None)]:
    for s,(hip,knee,ankle) in zip([-1,1],legs):
        pitch=rad(6 if angle is None else 32)
        hip.rotation_euler=(-pitch*s-rad(9),rad(-s*14),0)
        knee.rotation_euler.x=rad(18)
        ankle.rotation_euler=(hip.rotation_euler.to_quaternion()@knee.rotation_euler.to_quaternion()).inverted().to_euler()
        for obj in [hip,ankle]:
            obj.keyframe_insert(data_path='rotation_euler',frame=frame)
    pelvis.location.z=.71-(.491*(1-cos(pitch)*cos(rad(14))*cos(rad(9))))
    pelvis.keyframe_insert(data_path='location',frame=frame)
    gun.location.z=G.z+pelvis.location.z-.71
    gun.keyframe_insert(data_path='location',frame=frame)
    gun.scale=(1.,)*3 if angle is not None else (.0001,)*3
    gun.rotation_euler.x=-rad(angle or 0)
    head.rotation_euler=(rad(-(angle or 0)*.62),0,rad(-5 if angle is None else -23))
    for obj,prop in [(head,'rotation_euler'),(gun,'scale'),(gun,'rotation_euler')]:
        obj.keyframe_insert(data_path=prop,frame=frame)
    for s,(arm,elbow,wrist) in zip([-1,1],arms):
        qa=Q(Y,rad(-s*19))@Q(X,rad(12))
        qe=Q(X,rad(-22))
        if angle is not None:
            p=V(arm['anchor'])
            goal=G+gun.rotation_euler.to_quaternion()@(X*s*.148+N*(.05*s-.032)-Z*(.085-.037*s))
            v=goal-p
            u=v.normalized()
            along=(v.length_squared+.258**2-.305**2)/(2*v.length)
            bend=-Z+X*s*.48
            bend=(bend-u*bend.dot(u)).normalized()
            mid=p+u*along+bend*sqrt(max(0,.258**2-along**2))
            qa=(-Z).rotation_difference((mid-p).normalized())
            qe=qa.inverted()@(-Z).rotation_difference((goal-mid).normalized())
        qw=Q(Y,rad(s*7)) if angle is None else (qa@qe).inverted()@Q(X,-rad(86+angle))
        for obj,q in [(arm,qa),(elbow,qe),(wrist,qw)]:
            obj.rotation_mode='QUATERNION'
            obj.rotation_quaternion=q
            obj.keyframe_insert(data_path='rotation_quaternion',frame=frame)
scene.frame_end=95
scene.frame_set(1)
use(None)
group('06 • Studio')
def point(o,target):
    o.rotation_euler=(target-o.location).to_track_quat('-Z','Y').to_euler()
for pos,power,tint,size in [((-.5,-2,4.6),340,(1,.87,.92),2.3),((-3,-1,1.3),48,(.94,.72,1),3),((1.7,2,1.85),46,(.08,.72,1),1.4),((1,1,4),180,(1,.76,.62),1.5)]:
    lamp=bpy.data.lights.new('Softbox','AREA')
    lamp.energy=power
    lamp.color=tint
    lamp.size=size
    lamp.shape='DISK'
    if pos[1]<0:lamp.specular_factor=.18
    point(add('Softbox',lamp,V(pos)),Z)
cam=bpy.data.cameras.new('Studio')
cam.type='ORTHO'
scene.camera=add('Studio',cam,O)
def view(a,offset,scale):
    target=Z*1.04+N*offset
    scene.camera.location=target+V((sin(rad(a)),-cos(rad(a)),.067))*9
    point(scene.camera,target)
    cam.ortho_scale=scale
view(-52,0,2.38)
bpy.context.preferences.filepaths.save_version=0
bpy.ops.export_scene.gltf(filepath=str(OUT/'elio.glb'),export_format='GLB',export_apply=True,export_animation_mode='SCENE')
# Camera-space rim for the Blender study. Preserve the clean PBR export.
for mat in {o.data.materials[0] for o in scene.objects if o.type=='MESH'}:
    tree=mat.node_tree
    def node(kind,x,y):
        n=tree.nodes.new('ShaderNode'+kind)
        n.location=(x,y)
        return n
    def link(a,b):tree.links.new(a,b)
    def calc(op,a,b,x,y):
        n=node('Math',x,y)
        n.operation=op
        link(a,n.inputs[0])
        if isinstance(b,float):n.inputs[1].default_value=b
        else:link(b,n.inputs[1])
        return n.outputs[0]
    bs=tree.nodes.get('Principled BSDF')
    if mat!=glass:
        bs.inputs['Roughness'].default_value=.65
        bs.inputs['Coat Weight'].default_value=0.
        bs.inputs['Specular IOR Level'].default_value=.14
    geo=node('NewGeometry',-1050,-470)
    viewnormal=node('VectorTransform',-850,-470)
    viewnormal.vector_type='NORMAL'
    viewnormal.convert_from='WORLD'
    viewnormal.convert_to='CAMERA'
    link(geo.outputs['Normal'],viewnormal.inputs[0])
    xyz=node('SeparateXYZ',-650,-470)
    link(viewnormal.outputs[0],xyz.inputs[0])
    side=calc('MULTIPLY',xyz.outputs['X'],-1.,-460,-450)
    weight=calc('SUBTRACT',side,calc('MULTIPLY',xyz.outputs['Z'],-1.35,-460,-620),-270,-460)
    ramp=node('MapRange',-80,-460)
    ramp.clamp=True
    for i,v in enumerate([.46,.99,.0,1.18],1):ramp.inputs[i].default_value=v
    link(weight,ramp.inputs[0])
    glow=node('Emission',130,-420)
    glow.inputs[0].default_value=(.06,.67,1.,1.)
    ray=node('LightPath',-100,-850)
    link(calc('MULTIPLY',ramp.outputs[0],ray.outputs['Is Camera Ray'],100,-750),glow.inputs[1])
    add_shader=node('AddShader',430,0)
    link(bs.outputs[0],add_shader.inputs[0])
    link(glow.outputs[0],add_shader.inputs[1])
    output=tree.nodes.get('Material Output')
    output.location=(640,0)
    link(add_shader.outputs[0],output.inputs[0])

bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'elio.blend'),compress=True)
for name,t,a,d in [('riposo',1,-52,0),('mira',48,-70,.205),('profilo',24,-90,.225),('fronte',1,-5,0)]:
    scene.frame_set(t)
    if name=='fronte':head.rotation_euler.z=0;head.keyframe_insert(data_path='rotation_euler',frame=t)
    view(a,d,2.38)
    scene.render.filepath=str(OUT/(name+'.png'))
    bpy.ops.render.render(write_still=True)
# Join the per-object clips into one take without re-sampling the curves.
import struct,json
file=OUT/'elio.glb'
data=file.read_bytes()
offset=20+struct.unpack_from('<I',data,12)[0]
doc=json.loads(data[20:offset])
take={'name':'Mira','channels':[],'samplers':[]}
for track in doc['animations']:
    for channel in track['channels']:
        channel['sampler']+=len(take['samplers'])
        take['channels'].append(channel)
    take['samplers'].extend(track['samplers'])
doc['animations']=[take]
chunk=json.dumps(doc,separators=(',',':')).encode()
chunk+=b' '*(-len(chunk)%4)
file.write_bytes(data[:8]+struct.pack('<II',20+len(chunk)+len(data)-offset,len(chunk))+b'JSON'+chunk+data[offset:])
