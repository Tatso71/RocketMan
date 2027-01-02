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
scene.name = 'Elio • Concordia'
bpy.context.window.scene = scene
scene.unit_settings.system = 'METRIC'
scene.render.engine = 'CYCLES'
scene.cycles.samples = 12
scene.cycles.max_bounces = 5
scene.cycles.use_denoising = True
scene.render.film_transparent = True
scene.render.resolution_x = 800
scene.render.resolution_y = 1080
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = 'PNG'
scene.render.image_settings.color_mode = 'RGBA'
scene.view_settings.view_transform = 'AgX'
scene.view_settings.look = 'AgX - Medium High Contrast'
scene.world = bpy.data.worlds.new("Cielo di giada")
scene.world.use_nodes = True
nt = scene.world.node_tree
tex = nt.nodes.new('ShaderNodeTexCoord')
split = nt.nodes.new('ShaderNodeSeparateXYZ')
remap = nt.nodes.new('ShaderNodeMapRange')
remap.inputs[1].default_value = -1
remap.inputs[2].default_value = 1
grad = nt.nodes.new('ShaderNodeValToRGB')
ramp = grad.color_ramp
ramp.elements[0].color = (.85,1.2,1.15,1)
ramp.elements[1].color = (.4,.6,.16,1)
for x,col in [(.42,(.24,.27,.12,1)),(.48,(.045,.085,.04,1)),(.51,(.07,.15,.13,1)),(.54,(.3,.49,.5,1))]:
    ramp.elements.new(1-x).color = col
nt.links.new(tex.outputs['Normal'],split.inputs[0])
nt.links.new(split.outputs['Z'],remap.inputs[0])
nt.links.new(remap.outputs[0],grad.inputs[0])
nt.links.new(grad.outputs[0],nt.nodes['Background'].inputs[0])
nt.nodes['Background'].inputs[1].default_value = .73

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
C = Z*1.014
def vec(a,el=0):
    a,e = rad(a),rad(el)
    return V((sin(a)*cos(e),-cos(a)*cos(e),sin(e)))
def tangent(a):
    return vec(a+90)
def frame(n,side):
    return Matrix([side,n.cross(side),n]).transposed().to_quaternion()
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
        b.segments=4
        b.harden_normals=True
        o.modifiers.new('Normali','WEIGHTED_NORMAL')
    return o
def lathe(name, profile, mat, loc=C, axis=Z, steps=64, closed=False):
    # Ordered bottom to top along outer edge
    v=[]; f=[]; rows=[]
    for r,z in profile:
        if not r:
            rows.append([len(v)]*steps)
            v.append((0,0,z))
        else:
            rows.append(list(range(len(v),len(v)+steps)))
            for i in range(steps):
                u=2*pi*i/steps
                v.append((r*cos(u),r*sin(u),z))
    for a,b in zip(rows,rows[1:]+([rows[0]] if closed else [])):
        for i in range(steps):
            f.append(tuple(dict.fromkeys([a[i-1],a[i],b[i],b[i-1]])))
    return mesh(name,v,f,mat,loc,Z.rotation_difference(axis))
def ball(name,loc,r,mat,axis=Z,stretch=1):
    return lathe(name,[(0 if abs(i)==12 else r*cos(i*pi/24),stretch*r*sin(i*pi/24)) for i in range(-12,13)],mat,loc,axis,32)
def tube(name,start,end,r,mat,k=1):
    d=end-start; h=d.length
    b=min(r*.15,h*.19)
    return lathe(name,[(0,0),(r-b,0),(r-b*.25,b*.18),(r,b),(r*k,h-b),(r*k-b*.25,h-b*.18),(r*k-b,h),(0,h)],mat,start,d.normalized(),32)
def block(name,loc,n,t,size,mat,b=.01,taper=1):
    x,y,z=V(size)/2
    v=[(a*x*k,j*y*k,z*l) for l,k in [(-1,1),(1,taper)] for a,j in [(-1,-1),(1,-1),(1,1),(-1,1)]]
    return mesh(name,v,[(3,2,1,0),(4,5,6,7)]+[(i,(i+1)%4,(i+1)%4+4,i+4) for i in range(4)],mat,loc,frame(n,t),False,b)
def wire(name,pts,r,mat):
    data=bpy.data.curves.new(name,'CURVE')
    data.dimensions='3D';data.bevel_depth=r;data.bevel_resolution=3
    sp=data.splines.new('POLY');sp.points.add(len(pts)-1)
    for p,v in zip(sp.points,pts):p.co=(*v,1)
    data.materials.append(mat)
    return add(name,data,(0,0,0))
import random
rng=random.Random(71)
N=-Y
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
def ell(name,p,r,m,rot=None):
    ob=ball(name,p,1,m)
    ob.scale = r
    if rot: ob.rotation_quaternion=rot
    return ob
def box(name,p,dim,m,b=.024):
    return block(name,V(p),Z,X,dim,m,b)
def stroke(name,points,width,m):
    data=bpy.data.curves.new(name,'CURVE')
    data.dimensions='3D'
    data.resolution_u=6
    data.bevel_depth=width
    data.bevel_resolution=3
    data.use_fill_caps=True
    sp=data.splines.new('BEZIER')
    sp.bezier_points.add(len(points)-1)
    anchor=V(points[0][:3])
    for cp,p in zip(sp.bezier_points,points):
        cp.co=V(p[:3])-anchor
        cp.radius=p[3] if len(p)>3 else 1.
        cp.handle_left_type=cp.handle_right_type='AUTO'
    data.materials.append(m)
    return add(name,data,anchor)

# Palette
white=material('Tuta • perla','FFF6F0',.10,.32,.23)
warm=material('Inviti e piastre','D9D4DD',.21,.32)
orange=material('Arancio missione','FF5E09',.21,.26,.23)
sunset=material('Arancio ombra','BD340A',.28,.32)
navy=material('Blu missione','152747',.2,.35)
rubber=material('Neoprene','191A2B',.02,.52)
steel=material('Cobalto','525C74',.5,.31)
silver=material('Acciaio','A1B0BD',.7,.28)
glove=material('Guanti','383548',.08,.44)
led=material('Segnale','42FFF9',.04,.18,.3,2.)
skin=material('Incarnato','FFAE73',0,.56,.01,.17)
beard=material('Barba corta','D09272',0,.61,.0,.19)
dots=material('Stoppia','925E48',0,.63,.0,.12)
blush=material('Naso','F0784F',0,.46,.05,.19)
lip=material('Zigomi','DB7952',0,.55,.0,.1)
ink=material('Espressione','241615',0,.64,0)
eye=material('Sclera','FFFAEB',0,.34,.0,.6)
iris=material('Iride','38211C',0,.42,.02)
black=material('Pupilla','0E0A0B',0,.31,.06)
pearl=material('Scintilla','FFFFFF',0,.17,.1,1.3)
hair=material('Capelli • ardesia','554E54',.04,.46,.04,.05)
gray=material('Capelli • cenere','898185',.04,.44,.03,.07)
light=material('Capelli • argento','DED7CE',.02,.4,.06,.10)
r=joint('Elio',O)
body=joint('Torace',Z*.63,r)
group('01 • Volto')
head=joint('Testa',H,body)

# A rounded squared jaw. The front function is also used to attach all facial marks.
rx,ry,rz=.307,.288,.305
cy=-.076
q=2.53
def front(x,z,d=0):
    return cy-ry*max(.0001,1-abs(x/rx)**q-abs(z/rz)**q)**(1/q)-d
def at(x,z,d=0): return H+V((x,front(x,z,d),z))
def signed(u): return math.copysign(abs(u)**(2/q),u)
def beardline(x):
    return -.087-.029*math.cos(17*x)-.14*math.exp(-((abs(x)-.242)/.059)**2)
def muzzle(x,z):
    return z<beardline(x) and not ((z+.173)**2/.033**2+x*x/.125**2 < 1)
v=[];f=[]
for j in range(73):
    a=pi*(j/72-.5)
    z=rz*signed(sin(a))
    for i in range(112):
        b=2*pi*i/112
        x=rx*signed(cos(a)*sin(b))
        y=cy-ry*signed(cos(a)*cos(b))
        v.append((x,y,z))
        if j:
            k=j*112+i
            n=j*112+(i+1)%112
            f.append((k-112,n-112,n,k))
facemat=skin.copy()
face=mesh('Viso',v,f,facemat,H)
colors=face.data.color_attributes.new(name='Sfumatura',type='FLOAT_COLOR',domain='POINT')
def smooth(t):
    t=min(1.,max(0.,t))
    return t*t*(3-2*t)
for i,(x,y,z) in enumerate(v):
    strength=smooth((beardline(x)-z+.025)/.05)*smooth((cy-y)/.08)
    strength*=smooth(((z+.173)**2/.033**2+x*x/.125**2-.35)/1.3)
    colors.data[i].color=V(skin.diffuse_color).lerp(V(beard.diffuse_color),strength)
nodes=facemat.node_tree.nodes
vc=nodes.new('ShaderNodeVertexColor')
vc.layer_name=colors.name
facemat.node_tree.links.new(vc.outputs[0],nodes['Principled BSDF'].inputs['Base Color'])
# Stippled chin, one mesh.
v=[];f=[]
for i in range(350):
    x=rng.uniform(-.292,.292);z=rng.uniform(-.282,-.064)
    if not muzzle(x,z) or abs(x/rx)**q+abs(z/rz)**q>.78:continue
    a=at(x,z,.0015)-H
    h=rng.uniform(.0018,.004)
    k=len(v)
    for j in range(6):
        u=pi*j/3
        v.append(at(x+h*cos(u),z+1.36*h*sin(u),.0014)-H)
    f.append(tuple(range(k,k+6)))
mesh('Barba del mattino',v,f,dots,H)
for s in [-1,1]:
    ell('Orecchio',H+V((s*.301,-.051,-.046)),(.072,.046,.078),skin)
    ell('Conca',H+V((s*.318,-.079,-.048)),(.039,.022,.052),lip)
ell('Naso',at(0,-.061,.022),(.071,.064,.05),blush)
def line(name,controls,radius,mat,depth=.002):
    stroke(name,[(*at(x,z,depth),size) for x,z,size in controls],radius,mat)
line('Sorriso',[(-.143,-.116,.3),(-.088,-.141,.94),(0,-.153,1),(.083,-.146,.84),(.137,-.127,.18)],.0066,ink,.004)
line('Fossetta',[(-.149,-.127,.1),(-.143,-.117,.85),(-.128,-.113,.1)],.005,ink)
line('Ruga',[(-.136,.129,.03),(-.061,.145,.92),(.083,.127,.86),(.144,.134,.02)],.005,lip)
for s in [-1,1]:
    x=s*.112
    angle=rad(s*17)
    spin=Matrix.Rotation(angle,3,'Z').to_quaternion()
    p=at(x,.004,.002)
    ell('Occhio',p,(.091,.033,.062),eye,spin)
    ell('Iride',p+spin@V((-.016*s,-.029,.003)),(.038,.013,.055),iris,spin)
    ell('Pupilla',p+spin@V((-.016*s,-.039,.003)),(.027,.009,.041),black,spin)
    ball('Riflesso',p+spin@V((-.016*s+.013,-.049,.025)),.008,pearl)
    stroke('Palpebra',[(*(p+spin@V((.092*cos(a),-.014,.06*sin(a)))),sin(a)**.5+.22) for a in [pi*i/8 for i in range(9)]],.008,ink)
    line('Sopracciglio',[(s*.024,.083,.32),(s*.047,.07,1.05),(s*.156,.113+(s+1)*.008,1.08),(s*.2,.105,.76),(s*.235,.072,.10)],.023,ink,.017)
    stroke('Basetta',[(*at(s*x,z,d),k) for x,z,d,k in [(.21,.158,.005,1.15),(.255,.108,.012,1),(.284,.035,.01,.83),(.295,-.072,.002,.25)]],.042,gray)
    for k,m in enumerate([light,hair,light]):
        stroke('Riflessi',[(*at(s*x,z-k*.017,d),r) for x,z,d,r in [(.21,.158,.036,.1),(.25,.125,.043,1),(.287,.067,.039,.2)]],.01,m)
ell('Capelli',H+V((0,-.03,.187)),(.341,.26,.167),hair)
for i,(w,m,d) in enumerate([(.076,hair,0),(.052,gray,.04),(.013,light,.088),(.01,hair,.086)]):
    path=[(-.25,-.183,.112,.32),(-.203,-.229,.19,1.),(-.116,-.276,.228,1.14),(.067,-.287,.208,1.),(.165,-.236,.221,.9),(.248,-.173,.14,.24)]
    stroke('Ciuffo',[(*(H+V((x,y-d*t,z+(.014 if i==2 else -.009 if i==3 else 0)))),t) for x,y,z,t in path],w,m)
group('02 • Casco')
helmet=joint('Casco',H,head)
def cap(name,lo,hi,mat,depth,steps=5,glass=False):
    v=[];f=[]
    for j in range(steps+1):
        for i in range(112):
            a=2*pi*i/112
            t=rad(20+14*sin(a)**2-2*sin(a))
            u=lo+(hi-lo)*j/steps
            b=t+(rad(90)-t)*u if u>=0 else t+(t+rad(90))*u
            d=depth+.06*max(u,0.) if glass else depth
            x=d*cos(b)*cos(a); y=-d*sin(b); z=.96*d*cos(b)*sin(a)
            v.append((x,y,z))
            if j:
                k=112*j+i
                l=112*j+(i+1)%112
                f.append((k-112,l-112,l,k))
    shell=mesh(name,v,f,mat,H)
    if not glass:
        mod=shell.modifiers.new('Spessore','SOLIDIFY');mod.thickness=.023
        mod=shell.modifiers.new('Smusso','BEVEL');mod.width=.006;mod.segments=3
    return shell
cap('Calotta',-1,-.11,white,.461,44)
for s in (-1,1):
    for lo,hi,m in [(.186,.264,orange),(.264,.303,navy)]:
        v=[];f=[]
        for i in range(9):
            x=s*(lo+(hi-lo)*i/8)
            d=.462
            rad_x=sqrt(d*d-x*x)
            ends=[]
            for side in (-1,1):
                u=.3
                for _ in range(8):
                    a=math.atan2(side*rad_x*cos(u),x)
                    b=rad(20+14*sin(a)**2-2*sin(a))
                    u=math.asin(d*sin(b-(b+pi/2)*.12)/rad_x)
                ends.append(side*(pi/2+u))
            for j in range(65):
                t=ends[0]+(ends[1]-ends[0])*j/64
                k=len(v)
                v.append((x,rad_x*cos(t),.96*rad_x*sin(t)))
                if i and j:f.append((k-66,k-65,k,k-1)[::s])
        mesh('Banda',v,f,m,H)
cap('Fascia',-.13,-.071,navy,.463)
cap('Cornice',-.083,.023,white,.475)
cap('Guarnizione',.016,.068,navy,.46)
glass=material('Visiera','178EAB',.28,.13,.48)
nt=glass.node_tree
bs=nt.nodes['Principled BSDF']
fresnel=nt.nodes.new('ShaderNodeFresnel')
fresnel.inputs[0].default_value=1.36
addval=nt.nodes.new('ShaderNodeMath')
addval.operation='MULTIPLY_ADD'
addval.inputs[1].default_value=1.54
addval.inputs[2].default_value=.05
nt.links.new(fresnel.outputs[0],addval.inputs[0])
nt.links.new(addval.outputs[0],bs.inputs['Alpha'])
cap('Visiera',.045,1,glass,.452,34,True)
def badge(p,s,r):
    for a,h,k,m in [(0,.059,1,white),(.055,.078,.80,navy),(.076,.092,.60,orange)]:
        tube('Disco',p+s*X*a,p+s*X*h,r*k,m)
    n=V((0,cos(.35),-sin(.35)))
    ell('Orbita',p+s*X*.094,(.009,r*.84,.007),white,Matrix.Rotation(-.35,3,'X').to_quaternion())
for s in [-1,1]:
    badge(H+s*X*.427-Y*.064-Z*.022,s,.151)
box('Luce fronte',H+V((0,-.272,.369)),(.19,.048,.045),orange,.02)
box('Batteria',H+V((0,.441,-.038)),(.48,.095,.189),orange,.042)
box('Pannello',H+V((0,.49,-.038)),(.362,.047,.117),navy,.02)
for i in [-1,0,1]:
    box('Indicatore',H+V((i*.109,.518,-.038)),(.074,.023,.044),led,.011)
group('03 • Tuta')
parent,pivot=body,Z*.63
box('Sottotuta',(0,0,.796),(.562,.45,.421),rubber,.146)
box('Corazza',(0,0,.942),(.651,.501,.353),white,.098)
box('Pettorale',(0,-.239,.933),(.472,.107,.194),warm,.046)
box('Controlli',(0,-.284,.955),(.245,.039,.096),navy,.012)
for i in [-1,0,1]:
    box('Spia',(i*.066,-.306,.955),(.042,.013,.024),orange if i<0 else led,.005)
tube('Tenuta',Z*1.065,Z*1.147,.306,navy)
tube('Fermo',Z*1.075,Z*1.105,.317,silver)
box('Cintura',(0,0,.686),(.654,.529,.134),steel,.058)
box('Fibbia',(0,-.263,.684),(.195,.072,.16),rubber)
box('Arancio',(0,-.295,.684),(.165,.049,.142),orange)
for s in [-1,1]:
    box('Tasca',(s*.177,-.261,.686),(.105,.041,.09),rubber,.019)
group('04 • Zaino')
pack=joint('Zaino',Y*.25+Z*.91,body)
box('Flangia',(0,.333,.904),(.443,.22,.46),navy,.061)
box('Serbatoio',(0,.412,.914),(.446,.177,.407),white,.062)
box('Computer',(0,.491,.925),(.238,.06,.221),steel)
for i in range(3):
    box('Spia',(0,.523,.88+.047*i),(.172,.017,.024),led,.006)
for s in [-1,1]:
    u=V((s*.211,.351,0))
    tube('Propulsore',u+Z*.663,u+Z*.999,.096,white)
    for z,m in [(.65,steel),(.604,navy),(.586,led),(.987,orange)]:
        tube('Fascia',u+Z*z,u+Z*(z+.028),.105,m)
for s in [-1,1]:
    side='L' if s>0 else 'R'
    group('05 • Braccio '+side)
    P=V((s*.338,.002,.959))
    arm=joint('Spalla.'+side,P,body)
    D=V((s*.347,0,-.938)).normalized()
    tube('Manica',P-D*.125,P+D*.181,.148,white,1.08)
    tube('Nastro',P-D*.027,P+D*.041,.16,orange,1.02)
    ell('Spalla',P-D*.10,(.148,.149,.081),white)
    E=P+D*.203
    elbow=joint('Gomito.'+side,E,arm)
    ball('Soffietto',E,.133,rubber)
    badge(E+X*s*.074,s,.089)
    F=V((s*.107,-.567,-.82)).normalized()
    tube('Avambraccio',E+F*.042,E+F*.225,.135,white,.96)
    tube('Fascia',E+F*.157,E+F*.212,.138,orange)
    tube('Polsino',E+F*.218,E+F*.248,.13,steel)
    W=E+F*.239
    hand=joint('Polso.'+side,W,elbow)
    ball('Pugno',W+F*.089,.126,glove)
    for i in range(3):
        ell('Dito',W+F*.132+V((0,i*.064-.077,-i*.033+.024)),(.102,.058,.067),glove)
    ell('Pollice',W+F*.071+V((-s*.055,-.095,.012)),(.066,.058,.086),steel)
    group('06 • Gamba '+side)
    hip=V((s*.181,0,.61))
    leg=joint('Anca.'+side,hip,r)
    box('Coscia',hip-Z*.094,(.306,.344,.281),white,.096)
    knee=joint('Ginocchio.'+side,hip-Z*.213,leg)
    ball('Ginocchio',hip-Z*.215,.136,rubber)
    box('Gambale',hip-Z*.291,(.322,.352,.273),white,.065)
    foot=joint('Caviglia.'+side,hip-Z*.461,knee)
    p=X*s*.181
    box('Scarpone',p+V((0,-.066,.15)),(.332,.498,.165),steel,.07)
    box('Punta',p+V((0,-.243,.156)),(.322,.166,.133),silver,.053)
    box('Suola',p+V((0,-.059,.066)),(.333,.512,.083),rubber,.025)
    for j in range(5):
        box('Battistrada',p+V((0,-.266+.102*j,.04)),(.353,.083,.08),steel,.016)
    c=p+Z*.211
    tube('Caviglia',c+s*X*.13,c+s*X*.188,.102,rubber)
    tube('Disco',c+s*X*.184,c+s*X*.214,.085,orange)
    box('Salvapunta',p+V((0,-.181,.27)),(.179,.053,.106),orange,.023)
parent,pivot=None,O
group('07 • Studio')
C=Z*1.18
def area(name,pos,energy,size,color,sy=None):
    data=bpy.data.lights.new(name,'AREA')
    data.energy=energy
    data.shape='DISK' if sy is None else 'RECTANGLE'
    data.size=size
    if sy:data.size_y=sy
    data.color=color
    add(name,data,pos,(C-V(pos)).to_track_quat('-Z','Y'))
area('Sole',(2.4,-3.7,4.4),385,2.,(1,.84,.68))
area('Controluce',(2.7,.6,3),335,2.1,(.78,.95,1))
area('Cielo',(-2.,1,3.8),212,2.5,(.63,.8,1))
area('Rimbalzo',(-2,-3,1.96),125,2.8,(1,.86,.75))
camera=bpy.data.cameras.new('Obiettivo')
target=Z
camera.type='ORTHO'
camera.ortho_scale=2.2
scene.camera=add('Tre quarti',camera,O)
def render(angle,name):
    pos=target+vec(angle,3)*9
    scene.camera.location=pos
    scene.camera.rotation_mode='QUATERNION'
    scene.camera.rotation_quaternion=(target-pos).to_track_quat('-Z','Y')
    scene.render.filepath=str(OUT/(name+'.png'))
    bpy.ops.render.render(write_still=True)
render(-90,'profilo')
render(-40,'elio')
scene.render.filepath='//elio.png'

for area in bpy.context.screen.areas:
    if area.type == 'VIEW_3D':
        viewport=area.spaces.active
        viewport.camera=scene.camera
        viewport.region_3d.view_perspective='CAMERA'
        viewport.region_3d.view_camera_zoom=5
        viewport.region_3d.view_location=target
        viewport.region_3d.view_distance=4
        viewport.overlay.show_overlays=False
        viewport.shading.type='MATERIAL'
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'elio.blend'),compress=True)
# Bake bevels and convert panel curves only for the GLB copy.
bpy.ops.object.select_all(action='DESELECT')
for o in scene.objects:
    if o.type in {'MESH','CURVE'}:
        o.select_set(True)
        bpy.context.view_layer.objects.active=o
bpy.ops.object.convert(target='MESH')
for o in scene.objects:
    if o.type=='EMPTY':o.select_set(True)
nt.links.remove(bs.inputs['Alpha'].links[0])
bs.inputs['Alpha'].default_value=.103
glass.surface_render_method='BLENDED'
bpy.ops.export_scene.gltf(filepath=str(OUT/'elio.glb'), export_format='GLB', use_selection=True, export_materials='EXPORT', export_lights=False, export_cameras=False)
