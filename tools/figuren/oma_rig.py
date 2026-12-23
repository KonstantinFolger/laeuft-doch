"""Spielbare Oma: gemeinsame Geometrie aus dem freigegebenen Stiltest.
Blender 4.3: blender -b --factory-startup --python-exit-code 1 -P tools/figuren/oma_rig.py
Skelett mit zehn Gelenken, gewichtete Haut; Tasche und Gesicht bleiben am Körperteil.
"""
from pathlib import Path
import sys
import math
import bpy
from mathutils import Vector
ROOT=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(ROOT/'tools/stiltest'))
import werkstatt as w
import gaeste
w.start()
gaeste.oma(rig=True)
# In Blender blickt Oma nach -Y. Godot dreht die Figur um PI, damit vorne -Z ist.
# Bone-Namen sind aus Blickrichtung der Figur benannt.
BONES={
 'torso':((0,0,.74),(0,-.04,1.106),None),
 'head':((0,-.061,1.106),(0,-.097,1.49),'torso'),
}
for sign, side in [(-1,'r'),(1,'l')]:
    BONE_ARM=(sign*.198,-.012,.98); ELBOW=(sign*.337,-.012,.786); WRIST=(sign*.364,-.035,.565)
    HIP=(sign*.115,0,.74); KNEE=(sign*.115,.015,.43); ANKLE=(sign*.115,0,.13)
    BONES['arm_'+side]=(BONE_ARM,ELBOW,'torso')
    BONES['forearm_'+side]=(ELBOW,WRIST,'arm_'+side)
    BONES['leg_'+side]=(HIP,KNEE,'torso')
    BONES['shin_'+side]=(KNEE,ANKLE,'leg_'+side)
arm=bpy.data.armatures.new('OmaRig'); rig=bpy.data.objects.new('OmaRig',arm); bpy.context.collection.objects.link(rig)
bpy.context.view_layer.objects.active=rig; rig.select_set(True); bpy.ops.object.mode_set(mode='EDIT')
for name,(head,tail,parent) in BONES.items():
    b=arm.edit_bones.new(name); b.head=head; b.tail=tail
    if parent: b.parent=arm.edit_bones[parent]
bpy.ops.object.mode_set(mode='OBJECT')
mesh=bpy.data.meshes.new('Oma'); mesh.from_pydata(w.VERTS,[],w.FACES)
# Originalfarben als Vertexfarben, nur fünf Materialgruppen statt 21 Draw Calls.
# Metalle, Haut, Stoff und glänzende Flächen behalten eigene Materialeigenschaften.
def bucket(key):
    if key.startswith('Haut') or key=='Wange': return 'Haut'
    if key in ['Wolle','Strick','Samt','Flieder','Silberhaar','Locke','Brauengrau']: return 'Textil'
    if key in ['Messing','Keder','Perle']: return 'Metall'
    if key in ['Auge','Iris','Pupille','Glanz']: return 'Glanz'
    return 'Satin'
params={'Haut':(.59,0),'Textil':(.89,0),'Metall':(.34,.55),'Glanz':(.26,.02),'Satin':(.43,.06)}
ordered=list(params); ids={name:i for i,name in enumerate(ordered)}
color=mesh.color_attributes.new(name='Color',type='FLOAT_COLOR',domain='CORNER')
mesh.color_attributes.active_color=color
for key,(rough,metal) in params.items():
    mat=bpy.data.materials.new('Oma_'+key); mat.use_nodes=True
    bsdf=mat.node_tree.nodes['Principled BSDF']; bsdf.inputs['Roughness'].default_value=rough; bsdf.inputs['Metallic'].default_value=metal
    vertex=mat.node_tree.nodes.new('ShaderNodeVertexColor'); vertex.layer_name='Color'; mat.node_tree.links.new(vertex.outputs['Color'],bsdf.inputs['Base Color'])
    mesh.materials.append(mat)
for poly,key in zip(mesh.polygons,w.MATS):
    poly.material_index=ids[bucket(key)]
    for i in poly.loop_indices: color.data[i].color=w.srgb(w.FARBEN[key][0])
mesh.polygons.foreach_set('use_smooth',w.SMOOTH)
mesh.validate(verbose=True); mesh.update(); mesh.set_sharp_from_angle(angle=math.radians(54))
obj=bpy.data.objects.new('Oma',mesh); bpy.context.collection.objects.link(obj); obj.parent=rig
mod=obj.modifiers.new('Skelett','ARMATURE'); mod.object=rig;mod.use_deform_preserve_volume=True
vg={name:obj.vertex_groups.new(name=name) for name in BONES}
for k,(co,tag) in enumerate(zip(w.VERTS,w.VERTEX_BONES)):
    x,y,z=co
    weights={tag:1.0}
    # Das Rockgewebe folgt beim Sitzen den beiden Oberschenkeln; der Bund bleibt stabil.
    if tag=='torso' and z<.67:
        t=max(0,min(1,(.68-z)/.20)); l=max(0,min(1,.5+x/.42))
        weights={'torso':1-t,'leg_l':t*l,'leg_r':t*(1-l)}
    elif tag.startswith(('arm_','forearm_','leg_','shin_')):
        # Am Gelenk beide benachbarten Knochen belasten, außerhalb davon fest mitführen.
        side=tag[-1]; upper=tag.startswith(('arm_','leg_'))
        parent=BONES[tag][2]; child=('forearm_'+side if tag.startswith('arm_') else 'shin_'+side) if upper else None
        point=Vector(co)
        target=child if upper else parent
        joint=Vector(BONES[target][0] if upper else BONES[tag][0]); distance=(point-joint).length
        blend=max(0,.5-distance/.16)
        if blend>0: weights={tag:1-blend,target:blend}
    for key,value in weights.items():
        if value>1e-5: vg[key].add([k],value,'REPLACE')
# Export genau die Figur und ihr Skelett, keine Kamera oder Fotowelt.
bpy.ops.object.select_all(action='DESELECT'); rig.select_set(True); obj.select_set(True); bpy.context.view_layer.objects.active=rig
path=ROOT/'assets/models/figuren/oma_rig.glb'; path.parent.mkdir(parents=True,exist_ok=True)
bpy.ops.export_scene.gltf(filepath=str(path),export_format='GLB',use_selection=True,export_yup=True,export_animations=False,export_texcoords=False,export_cameras=False,export_lights=False)
print(f'Oma-Rig: {len(w.VERTS)} Punkte, {len(BONES)} Knochen, {len(ordered)} Materialien')
