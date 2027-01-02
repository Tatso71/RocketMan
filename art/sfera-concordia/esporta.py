"""Run on atterraggio.blend in Blender background mode with -P esporta.py."""
import bpy
from pathlib import Path
sc=bpy.context.scene
sc.frame_set(99)
bpy.ops.object.select_all(action='DESELECT')
for o in sc.objects:
    if o.type not in ('MESH','CURVE','EMPTY') or o.hide_render or o.users_collection[0].name.startswith('08'):continue
    o.select_set(True)
    if o.type=='MESH':bpy.context.view_layer.objects.active=o
bpy.ops.export_scene.gltf(filepath=str(Path(__file__).resolve().parents[2]/'arcade/sfera/volo.glb'),export_format='GLB',use_selection=True,export_apply=True,export_cameras=False,export_lights=False,export_animation_mode='SCENE',export_force_sampling=True)
# Join the per-object clips into one take without re-sampling the curves.
import struct,json
file=Path(__file__).resolve().parents[2]/'arcade/sfera/volo.glb'
data=file.read_bytes()
offset=20+struct.unpack_from('<I',data,12)[0]
doc=json.loads(data[20:offset])
take={'name':'Atterraggio','channels':[],'samplers':[]}
for track in doc['animations']:
    for channel in track['channels']:
        channel['sampler']+=len(take['samplers'])
        take['channels'].append(channel)
    take['samplers'].extend(track['samplers'])
doc['animations']=[take]
chunk=json.dumps(doc,separators=(',',':')).encode()
chunk+=b' '*(-len(chunk)%4)
file.write_bytes(data[:8]+struct.pack('<II',20+len(chunk)+len(data)-offset,len(chunk))+b'JSON'+chunk+data[offset:])
