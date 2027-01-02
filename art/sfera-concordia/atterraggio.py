"""Blender 5.3, run in background with -P atterraggio.py -- [frame numbers]."""
import sys, random
from mathutils import Quaternion
from pathlib import Path
src=Path(__file__).with_name('sfera.py').read_text().split('scene.render.filepath=')[0]
# Centre the boarding hatch between the front and back legs.
src=src.replace('(-82,4,.224)','(-102,6,.174)').replace('for e in [-29,-26]:','for e in ([-29,-26] if s==1 else []):')
exec(compile(src,'sfera.py','exec'))
scene.name='Sfera • Atterraggio'
scene.render.film_transparent=False
scene.render.resolution_x=960
scene.render.resolution_y=720
scene.cycles.samples=6
scene.render.fps=30
scene.frame_end=133
cam=scene.camera
front=vec(-36)
right=tangent(-36)
cam.rotation_mode='QUATERNION'
group('06 • Imbarco')
def empty(name,pos):
    o=add(name,None,pos);o.empty_display_size=.1
    return o
def parent(o,p):
    o.parent=p
    o.location-=p.location
hull=empty('Assetto',C)
hull.rotation_mode='QUATERNION'
n=vec(-102); t=tangent(-102)
hinge=empty('Portello • cerniera superiore',C+n*.896+Z*.46)
hinge.rotation_mode='QUATERNION'
for o in list(scene.objects):
    if o.users_collection[0].name.startswith('02') and o.location.x<-.8:
        o.location+=n*.032
        parent(o,hinge)
# Rounded pressure hatch with a recessed inner sill.
def hatch(name,w,h,depth,m,r):
    return block(name,C+n*depth-Z*.039,n,t,(w,h,.42),m,r)
cut=hatch('Taglio',.62,1.016,.995,steel,.117)
cut.hide_render=True; cut.display_type='WIRE'; cut.hide_set(True)
def subtract(o,cutter):
    mod=o.modifiers.new('Apertura','BOOLEAN')
    mod.object=cutter
subtract(bpy.data.objects['Guscio'],cut)
# Clip the panel lines on this face.
for o in list(scene.objects):
    if o.type=='CURVE':
        pts=o.data.splines[0].points
        for p in pts:
            v=p.co.xyz-C
            if v.dot(n)>.75 and abs(v.dot(t))<.32 and -.56<v.z<.47:p.co.xyz=C+v*.74
for w,h,d,m in [(.616,1.01,.012,brass),(.568,.96,.023,ivory)]:
    vv=[];ff=[]
    for i in range(41):
        y=(i/40-.5)*h
        x=w/2-.092+sqrt(max(0,.092**2-max(0,abs(y)-h/2+.092)**2))
        z=y-.039
        for j in range(21):
            a=x*(j/10-1)
            vv.append(n*(sqrt(1-z*z-a*a)+d)+t*a+Z*z)
            k=i*21+j
            if i*j:ff.append((k-22,k-21,k,k-1))
    o=mesh('Battente',vv,ff,m,C)
    o.modifiers.new('Spessore','SOLIDIFY').thickness=.032
    o.modifiers.new('Smusso','BEVEL').width=.004
    parent(o,hinge)
block('Cabina',C+n*.79-Z*.039,n,t,(.619,1.005,.035),rubber,.015)
for j in (-1,1):
    block('Luce stipite',C+n*.852+t*j*.273,n,t,(.018,.69,.031),glow,.008)
    block('Montante',C+n*.824+t*j*.287,n,t,(.043,.86,.036),brass,.012)
block('Soglia',C+n*.89-Z*.526,Z,t,(.60,.19,.05),steel,.015)
for d,m,w in [(1.00,brass,.20),(1.013,glow,.125)]:
    parent(block('Serratura',C+n*d-Z*.277,n,t,(w,.046,.023),m,.01),hinge)
group('07 • Motore')
lathe('Ugello',[(.20,-.81),(.25,-.854),(.25,-.88),(.175,-.88),(.175,-.81)],steel,closed=True)
legs=[]
for i,a in enumerate([-64,64,-143,143]):
    u=vec(a)
    A=C+u*.88-Z*.5
    pivot=empty('Articolazione '+str(i+1),A)
    pivot.rotation_mode='QUATERNION'
    foot=None
    for o in list(bpy.data.collections['04 • Piede '+str(i+1)].objects):
        if o.name.startswith('Suola'):foot=o
        else:parent(o,pivot)
    legs.append((pivot,foot,u,A.copy(),foot.location.copy()))
for o in list(scene.objects):
    if o.parent or o==hull or o.type in {'LIGHT','CAMERA'} or any(o==pp or o==ff for pp,ff,*_ in legs):continue
    parent(o,hull)
fire=material('Plasma','FC4C06',emission=2.2)
core=material('Cuore','FFF5AB',emission=12)
jet=empty('Spinta',C-Z*.866)
parent(jet,hull)
for i in range(2):
    rr=.168 if i==0 else .109
    # Interleaved incandescent jets
    for j in range(1 if i else 8):
        v=vec(j*45)*(.112 if not i else 0)
        q=lathe('Getto',[(0,-(1.17 if i else .76+.13*sin(j*4))),(.046 if not i else .083,-.39),(.063 if not i else .103,-.13),(.035 if not i else .095,0),(0,0)],core if i else fire,C-Z*.866+v,steps=16)
        q.parent=jet;q.location=v
lamp=bpy.data.lights.new('Bagliore','POINT');lamp.color=(1,.26,.034);lamp.shadow_soft_size=.46
light=add('Bagliore',lamp,C-Z*1.12)
parent(light,hull)
group('08 • Pista')
floor=material('Pista petrolio','26454B',.24,.51)
pad=material('Basalto','345960',.23,.52)
line=material('Segnale pista','84DECB',emission=.48)
tube('Suolo',-Z*.2,-Z*.07,80,floor)
tube('Piazzola',-Z*.08,V((0,0,0)),2.55,pad)
for r,w,m in [(1.68,.016,line),(2.31,.048,brass),(2.39,.012,line),(3.8,.01,pad),(5,.02,pad),(7,.025,pad),(10,.03,pad),(14,.04,pad)]:
    z=.004 if r<2.5 else -.065
    lathe('Anello',[(r,z),(r+w,z),(r+w,z-.01),(r,z-.01)],m,V((0,0,0)),steps=192,closed=True)
for j in range(32):
    block('Tacca',vec(j*11.25)*2.185,Z,tangent(j*11.25),(.08,.15 if j%4==0 else .06,.01),line if j%4==0 else steel,.003)
random.seed(81)
dust=[]
for j in range(68):
    a=j*137
    d=vec(a)
    ob=ball('Detrito',d,.014+random.random()**3*.048,brass if j%6==0 else pad,stretch=.65)
    dust.append((ob,d,random.random(),random.random()))
def smooth(x):
    u=max(0,min(1,x))
    return u*u*(3-2*u)
def tween(f,*keys):
    for (a,x),(b,y) in zip(keys,keys[1:]):
        if f<=b:return x+(y-x)*smooth((f-a)/(b-a))
    return keys[-1][1]
def key(o,*attrs):
    for a in attrs:o.keyframe_insert(data_path=a,frame=f)
for f in range(1,134):
    # Free fall, motor arrest, overshoot, hover, ballistic drop, damped settling
    if f<17:h=5.56-.162*f-.004*f*f
    elif f<25:h=1.65+.018*(25-f)**2
    elif f<60:h=tween(f,(25,1.65),(43,2.52),(59,2.41))
    elif f<73:h=2.41-1.396*((f-59)/14)**2
    else:h=tween(f,(73,1.014),(76,.894),(81,1.051),(86,.996),(92,1.022),(99,1.014))
    yaw=tween(f,(1,-39),(26,16),(52,-8),(72,7),(82,5),(96,7))
    roll=tween(f,(1,-23),(18,13),(27,-8),(45,5),(59,-3),(73,0),(76,4),(81,-3),(87,1.6),(93,-.7),(99,0))
    rot=Quaternion(front,rad(roll))@Quaternion(Z,rad(yaw))
    p=Z*h+right*tween(f,(1,-1.23),(29,.18),(53,0))
    hull.location=p;hull.rotation_quaternion=rot;key(hull,'location','rotation_quaternion')
    # Feet unfold past neutral, then lock to the pad.
    for i,(pivot,foot,u,A,F) in enumerate(legs):
        top=p+rot@(A-C)
        v=F-A
        angle=tween(f,(23+i,-106),(42+i,10),(51+i,0))
        Q=Quaternion(u.cross(Z).normalized(),rad(angle))
        if f<73:
            targetfoot=top+rot@(Q@v)
        else:
            targetfoot=Quaternion(Z,rad(7))@F
        pivot.location=top
        pivot.rotation_quaternion=rot@v.rotation_difference(rot.inverted()@(targetfoot-top))
        pivot.scale=V((1,1,1))*((targetfoot-top).length/v.length)
        foot.location=targetfoot
        foot.rotation_quaternion=Quaternion(Z,rad(min(yaw,7) if f<73 else 7))@Z.rotation_difference(Z)@frame(Z,tangent([-64,64,-143,143][i]))
        key(pivot,'location','rotation_quaternion','scale');key(foot,'location','rotation_quaternion')
    power=tween(f,(1,0),(13,0),(18,1),(24,.88),(36,.53),(45,.29),(56,.25),(61,0))
    jet.scale=(max(.001,power**.4),)*2+(max(.001,min((h-.90)/1.17,2.1*power*(1+.09*sin(f*2)))),)
    lamp.energy=330*power
    key(jet,'scale');key(lamp,'energy')
    hinge.rotation_quaternion=Quaternion(t,rad(-97*smooth((f-110)/17)))
    key(hinge,'rotation_quaternion')
    for j,(ob,d,a,b) in enumerate(dust):
        u=(f-(19 if j%2 else 73)-4*a)/(11+b*16)
        x=max(0,min(1,u))
        ob.location=d*((.28 if j%2 else 1.07)+(1.1+a*1.7)*(1-(1-x)**2))+Z*(.04+4*x*(1-x)*(.12+b*.55))
        ob.scale=(max(.0001,sin(pi*x)**.45),)*3
        key(ob,'location','scale')
    cam.data.ortho_scale=tween(f,(1,6.8),(25,5.75),(59,5.66),(76,5.12),(96,4.52),(128,4.1))
    focus=Z*(tween(f,(1,5.08),(17,2.43),(25,1.86),(44,2.13),(59,2.11),(77,1.34),(131,1.15))+.057*sin((f-73)*2)*max(0,1-abs(f-76)/5))
    cam.location=focus+vec(-36-59*smooth((f-96)/28))*11+Z*2.18
    cam.rotation_quaternion=(focus-cam.location).to_track_quat('-Z','Y')
    key(cam,'location','rotation_quaternion');key(cam.data,'ortho_scale')
for j,label in [(1,'Picchiata'),(17,'Accensione'),(25,'Frenata'),(37,'Apertura'),(52,'Sospensione'),(76,'Impatto'),(81,'Rimbalzo'),(99,'Assestamento'),(130,'Imbarco')]:scene.timeline_markers.new(label,frame=j)
scene.frame_set(52)
scene.render.filepath='//atterraggio/'
bpy.context.preferences.filepaths.save_version=0
for ar in bpy.context.screen.areas:
    if ar.type=='VIEW_3D':
        v=ar.spaces.active;v.camera=cam;v.region_3d.view_perspective='CAMERA';v.overlay.show_overlays=False
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'atterraggio.blend'),compress=True)
for k in sys.argv[sys.argv.index('--')+1:]:
    scene.frame_set(int(k));scene.render.filepath=str(OUT/'atterraggio'/('%03d.png'%int(k)))
    bpy.ops.render.render(write_still=True,scene=scene.name)
