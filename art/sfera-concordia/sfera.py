"""Blender 5.3: blender -b --factory-startup --python sfera.py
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
scene.name = 'Sfera • Concordia'
bpy.context.window.scene = scene
scene.unit_settings.system = 'METRIC'
scene.render.engine = 'CYCLES'
scene.cycles.samples = 28
scene.cycles.max_bounces = 5
scene.cycles.use_denoising = True
scene.render.film_transparent = True
scene.render.resolution_x = 1100
scene.render.resolution_y = 1040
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

ivory = material('Ceramica avorio','F6E1BC',.12,.31,.23)
warm = material('Ceramica calda','EAD3B6',.18,.32)
brass = material('Ottone satinato','EFAB4A',.68,.27)
gold = material('Bordo champagne','FFDA8F',.64,.225)
orange = material('Smalto mandarino','FF8202',.24,.275,.34)
rim = material('Bronzo','876042',.65,.3)
steel = material('Titanio','66635F',.76,.29)
iron = material('Ferro brunito','484744',.64,.38)
rubber = material('Gomma','222424',.1,.48)
seam = material('Fughe','624A39',.39,.45)
lens = material('Oblò • smalto oceano opaco','008989',.78,.114,.6)
glow = material('Faro','FFE397',.1,.23,.24,4)
beacon = material('Segnale','FF8909',.33,.2,.39,.45)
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
    o.location=loc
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
def lathe(name, profile, mat, loc=C, axis=Z, steps=96, closed=False):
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
    return lathe(name,[(0 if abs(i)==12 else r*cos(i*pi/24),stretch*r*sin(i*pi/24)) for i in range(-12,13)],mat,loc,axis,48)
def tube(name,start,end,r,mat,k=1):
    d=end-start; h=d.length
    b=min(r*.15,h*.19)
    return lathe(name,[(0,0),(r-b,0),(r-b*.25,b*.18),(r,b),(r*k,h-b),(r*k-b*.25,h-b*.18),(r*k-b,h),(0,h)],mat,start,d.normalized(),48)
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
def panel(coords,depth=.004,mat=seam):
    pts=[]
    for (a,e),(b,g) in zip(coords,coords[1:]):
        for i in range(61):
            t=i/60
            pts.append(C+vec(a+(b-a)*t,e+(g-e)*t)*.999)
    wire('Giuntura',pts,depth,mat)
group('01 • Scafo')
lathe('Guscio',[(0,-.55)]+[(cos(rad(i)),sin(rad(i))) for i in range(-33,74)]+[(0,.956)],ivory,steps=144)
lathe('Giunto inferiore',[(0,-.582),(.805,-.582),(.839,-.553),(.84,-.541),(0,-.541)],seam)
lathe('Linea arancio',[(.795,-.584),(.816,-.584),(.834,-.558),(.83,-.555),(.796,-.555)],orange,closed=True)
lathe('Carter',[(0,-.802),(.513,-.802),(.632,-.76),(.712,-.688),(.821,-.584),(.813,-.575),(0,-.575)],iron)
lathe('Fascetta',[(.77,-.613),(.803,-.613),(.826,-.588),(.821,-.577),(.77,-.577)],steel,closed=True)
lathe('Base',[(0,-.833),(.435,-.833),(.512,-.815),(.545,-.79),(0,-.79)],rubber)
for s in [-1,1]:
    def trace(coords,r=.004,mat=seam):panel([(s*a,b) for a,b in coords],r,mat)
    trace([(49,-33),(49,72)],.006)
    trace([(84,72),(84,37),(50,37)])
    trace([(168,-17),(60,-17),(52,-8),(49,-8)])
    trace([(105,-17),(105,-33)])
    trace([(126,72),(126,-17)])
    trace([(126,23),(179.99,23)])
    trace([(40,46),(44,46)],.007,rim)
    trace([(37,6),(39,6)],.005,rim)
    trace([(40,6),(44,6)],.003)
    a=s*49;n=vec(a,5);t=tangent(a)
    for d,w,h,m in [(1,.137,.198,seam),(1.012,.12,.18,orange),(1.021,.052,.086,steel)]:
        block('Fermo',C+n*d,n,t,(w,h,.023),m,.01)
    for e in [-29,-26]:
        n=vec(s*82,e)
        block('Presa',C+n,n,tangent(s*82),(.16,.021,.014),seam,.005)
group('02 • Oblò e fanali')
for a,e,r in [(0,17,.523),(-82,4,.224),(82,4,.224)]:
    n=vec(a,e)
    loc=C+n*sqrt(1-r*r)
    def ring(name,coords,m):
        lathe(name,[(r*x,r*z) for x,z in coords],m,loc,n,96,True)
    ring('Incastro',[(.81,-.04),(1,-.04),(1.018,-.016),(1.016,.005),(.89,.065)],seam)
    ring('Cerchio esterno',[(.85,-.02),(1,-.02),(1,.015),(.975,.067),(.935,.106),(.89,.106),(.855,.075)],brass)
    ring('Filetto',[(.88,.08),(.926,.102),(.906,.118),(.885,.116),(.873,.106)],gold)
    ring('Guarnizione',[(.80,.05),(.898,.055),(.89,.103),(.88,.11),(.86,.111),(.85,.093)],rubber)
    peak=.344 if a==0 else .165
    lathe('Cupola',[(0,0),(.883*r,0)]+[(r*.88*sin(rad(i)),r*(.09+peak*cos(rad(i))))for i in range(90,-1,-3)],lens,loc,n)
for deg,size,d,m in [(-24,(.385,.115,.045),.999,rim),(-24,(.335,.084,.034),1.016,brass),(-24,(.293,.059,.02),1.034,glow),(-31,(.455,.08,.07),1,steel),(-43,(.34,.101,.063),.971,rubber),(-43,(.285,.053,.063),.98,steel)]:
    n=vec(0,deg)
    block('Modulo frontale',C+n*d,n,X,size,m,.018)
group('03 • Corona e antenna')
lathe('Guarnizione',[(0,.935),(.38,.92),(.369,.949),(.345,.958),(0,.96)],rubber)
lathe('Corona',[(0,.946),(.369,.946),(.353,.982),(.315,1.005),(.25,1.02),(.12,1.031),(0,1.031)],steel)
lathe('Coperchio',[(0,1.01),(.294,1.009),(.27,1.023),(.195,1.033),(0,1.038)],warm)
for a in range(0,360,60):ball('Rivetto',C+vec(a)*.353+Z*.968,.016,brass)
P=C+Z*1.028+vec(-90)*.18
D=(Z+V((-.059,0,0))).normalized()
tube('Perno',P,P+D*.079,.061,rim,.85)
tube('Antenna',P+D*.065,P+D*.498,.024,steel,.74)
tube('Anello',P+D*.422,P+D*.47,.029,iron)
ball('Fanalino',P+D*.505,.072,beacon,stretch=1.07)

for i,a in enumerate([-64,64,-143,143]):
    group('04 • Piede '+str(i+1))
    u=vec(a); t=tangent(a)
    A=C+u*.88-Z*.5
    D=(u*(.65 if i==0 else .76)-Z).normalized()
    tube('Boccola',A-D*.19,A+D*.015,.167,rubber)
    tube('Perno',A-D*.1,A+D*.155,.109,steel,.85)
    tube('Collare',A+D*.1,A+D*.148,.093,iron)
    L=(.514-.077)/(-D.z)
    B=A+D*L
    block('Gamba',A+D*((.136+L)*.5),D,t,(.276,.246,L-.136),orange,.054,.77)
    for k in (-1,1):
        p=A+D*.294+t*k*.125
        tube('Bullone',p-t*k*.026,p+t*k*.007,.024,steel)
    normal=D.cross(t)
    p=A+D*.288+normal*.117
    tube('Borchia',p-normal*.024,p+normal*.004,.02,steel)
    tube('Pattino',B-D*.068,B+D*.014,.085,rubber,.95)
    block('Suola',B-Z*.043-u*.012,Z,t,(.187,.185,.068),iron,.021)
group('05 • Studio')
def area(name,pos,energy,size,color,sy=None):
    data=bpy.data.lights.new(name,'AREA')
    data.energy=energy
    data.shape='DISK' if sy is None else 'RECTANGLE'
    data.size=size
    if sy:data.size_y=sy
    data.color=color
    add(name,data,pos,(C-V(pos)).to_track_quat('-Z','Y'))
area('Luce principale',(4.4,-3.7,4.95),528,1.8,(1,.89,.73))
area('Controluce',(3.7,1,2.56),430,2.8,(.8,.99,1))
area('Cielo',(-2,1.3,4.5),222,3,(.84,.93,1))
area('Rimbalzo',(-2.2,-4,-1.7),39,2,(1,.82,.59),.9)
camera=bpy.data.cameras.new('Obiettivo')
target=C+Z*.258
pos=C+vec(-36,3)*10
camera.type='ORTHO'
camera.ortho_scale=3.09
scene.camera=add('Tre quarti',camera,pos,(target-pos).to_track_quat('-Z','Y'))
scene.render.filepath=str(OUT/'sfera.png')
bpy.ops.render.render(write_still=True,scene=scene.name)
scene.render.filepath='//sfera.png'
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
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'sfera.blend'),compress=True)
# Bake bevels and convert panel curves only for the GLB copy.
bpy.ops.object.select_all(action='DESELECT')
for o in scene.objects:
    if o.type in {'MESH','CURVE'}:
        o.select_set(True)
        bpy.context.view_layer.objects.active=o
bpy.ops.object.convert(target='MESH')
bpy.ops.export_scene.gltf(filepath=str(OUT/'sfera.glb'), export_format='GLB', use_selection=True, export_materials='EXPORT', export_lights=False, export_cameras=False)
