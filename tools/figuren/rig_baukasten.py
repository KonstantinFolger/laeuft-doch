"""Gemeinsamer Export der Spiel-Figuren und typbezogenen Physikmaße."""
from pathlib import Path
import math,sys,json
import bpy
from mathutils import Vector
ROOT=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(ROOT/'tools/stiltest'))
import werkstatt as w
OUT=ROOT/'assets/models/figuren'


def skeleton(hip,neck,head,limbs):
    bones={'torso':(hip,neck,None),'head':(neck,head,'torso')}
    for side,(shoulder,elbow,wrist,thigh,knee,ankle) in limbs.items():
        bones['arm_'+side]=(shoulder,elbow,'torso');bones['forearm_'+side]=(elbow,wrist,'arm_'+side)
        bones['leg_'+side]=(thigh,knee,'torso');bones['shin_'+side]=(knee,ankle,'leg_'+side)
    return bones


def profile(bones,torso_radius,head_radius,arm_radius,leg_radius,height):
    # Blender x/y/z -> Godot Figurenraum nach PI-Drehung: -x,z,y.
    cv=lambda q:[round(-q[0],5),round(q[2],5),round(q[1],5)]
    result={}
    for n,(a,b,parent) in bones.items():
        if n.startswith(('eye_','mouth')): continue
        av,bv=Vector(a),Vector(b); mid=(av+bv)*.5
        if n=='torso': r,h,m,span=torso_radius,max(.42,(bv-av).length+.14),32.,0.
        elif n=='head': r,h,m,span=head_radius,max(head_radius*2.,(bv-av).length+.10),5.,.65; mid.z+=.04
        elif n.startswith('arm_'): r,h,m,span=arm_radius,max(arm_radius*2,(bv-av).length+.08),2.4,1.35
        elif n.startswith('forearm_'): r,h,m,span=arm_radius*.84,max(arm_radius*1.68,(bv-av).length+.07),1.6,.95
        elif n.startswith('leg_'): r,h,m,span=leg_radius,max(leg_radius*2,(bv-av).length+.08),5.,1.
        else: r,h,m,span=leg_radius*.88,max(leg_radius*1.76,(bv-av).length+.11),4.,.85
        result[n]=[cv(mid),cv(av),round(r,4),round(h,4),m,span,parent or '']
    return {'parts':result,'hip':bones['torso'][0][2],'height':height}


def bucket(key):
    if key=='Warnweste': return 'Weste'
    if key=='ArbeitHelm': return 'Helm'
    if key.startswith('Haut') or key in ('Wange','Brand','Kupfer'): return 'Haut'
    if key in ['Wolle','Strick','Samt','Flieder','Silberhaar','Locke','Brauengrau','Frottee','Sport','Aloha','Leinen','Top','Anzug','Hemd','Hose','Jeans','Haar','Mantel','Fell','LederStoff']: return 'Textil'
    if key in ['Messing','Keder','Perle','Chrom','Stahl','ReflexBand']: return 'Metall'
    if key in ['Auge','Iris','Pupille','Glanz','Linse']: return 'Glanz'
    return 'Satin'


def build(name,bones,geometry,config,skirt=False):
    w.start(); [a.clear() for a in (w.VERTS,w.FACES,w.MATS,w.SMOOTH,w.VERTEX_BONES)]; geometry()
    body_bones=dict(bones)
    for n,p in w.FACE_POINTS.items():
        bones[n]=(p,(p[0],p[1],p[2]+.07),'head')
    arm=bpy.data.armatures.new(name+'Rig'); rig=bpy.data.objects.new(name+'Rig',arm); bpy.context.collection.objects.link(rig)
    bpy.context.view_layer.objects.active=rig; rig.select_set(True); bpy.ops.object.mode_set(mode='EDIT')
    for n,(a,b,parent) in bones.items():
        bone=arm.edit_bones.new(n); bone.head=a; bone.tail=b
        if parent: bone.parent=arm.edit_bones[parent]
    bpy.ops.object.mode_set(mode='OBJECT')
    mesh=bpy.data.meshes.new(name); mesh.from_pydata(w.VERTS,[],w.FACES)
    params={'Haut':(.59,0),'Textil':(.89,0),'Metall':(.34,.55),'Glanz':(.26,.02),'Satin':(.43,.06),'Weste':(.85,0),'Helm':(.42,.05)}
    ordered=[key for key in params if any(bucket(m)==key for m in set(w.MATS))]; ids={k:i for i,k in enumerate(ordered)}
    color=mesh.color_attributes.new(name='Color',type='FLOAT_COLOR',domain='CORNER');mesh.color_attributes.active_color=color
    for k in ordered:
        rough,metal=params[k]; mat=bpy.data.materials.new(name+'_'+k);mat.use_nodes=True
        bsdf=mat.node_tree.nodes['Principled BSDF'];bsdf.inputs['Roughness'].default_value=rough;bsdf.inputs['Metallic'].default_value=metal
        vertex=mat.node_tree.nodes.new('ShaderNodeVertexColor');vertex.layer_name='Color';mat.node_tree.links.new(vertex.outputs['Color'],bsdf.inputs['Base Color']);mesh.materials.append(mat)
    for poly,key in zip(mesh.polygons,w.MATS):
        poly.material_index=ids[bucket(key)]
        for i in poly.loop_indices: color.data[i].color=w.srgb(w.FARBEN[key][0])
    mesh.polygons.foreach_set('use_smooth',w.SMOOTH);mesh.validate(verbose=True);mesh.update();mesh.set_sharp_from_angle(angle=math.radians(54))
    obj=bpy.data.objects.new(name,mesh);bpy.context.collection.objects.link(obj);obj.parent=rig
    mod=obj.modifiers.new('Skelett','ARMATURE');mod.object=rig;mod.use_deform_preserve_volume=True
    vg={n:obj.vertex_groups.new(name=n) for n in bones}
    for k,(co,tag) in enumerate(zip(w.VERTS,w.VERTEX_BONES)):
        x,y,z=co
        if tag not in vg: tag='head' if tag.startswith(('eye','mouth')) else 'torso'
        weights={tag:1.0}
        if skirt and tag=='torso' and z<.67:
            t=max(0,min(1,(.68-z)/.20));l=max(0,min(1,.5+x/.42));weights={'torso':1-t,'leg_l':t*l,'leg_r':t*(1-l)}
        elif tag.startswith(('arm_','forearm_','leg_','shin_')):
            side=tag[-1];upper=tag.startswith(('arm_','leg_'));parent=bones[tag][2]
            child=('forearm_'+side if tag.startswith('arm_') else 'shin_'+side) if upper else None
            target=child if upper else parent
            distance=(Vector(co)-Vector(bones[target][0] if upper else bones[tag][0])).length
            blend=max(0,.5-distance/.16)
            if blend>0: weights={tag:1-blend,target:blend}
        for key,value in weights.items():
            if value>1e-5: vg[key].add([k],value,'REPLACE')
    bpy.ops.object.select_all(action='DESELECT');rig.select_set(True);obj.select_set(True);bpy.context.view_layer.objects.active=rig
    OUT.mkdir(parents=True,exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=str(OUT/(name+'_rig.glb')),export_format='GLB',use_selection=True,export_yup=True,export_animations=False,export_texcoords=False,export_cameras=False,export_lights=False)
    print(name,len(w.VERTS),'Punkte',len(bones),'Knochen',len(ordered),'Materialflächen')
    return profile(body_bones,*config)
