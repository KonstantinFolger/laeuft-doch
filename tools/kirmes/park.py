"""Der Kirmesplatz aus unveränderten Spielmaßen und Schienenpfad (park.json).
blender -b --factory-startup --python-exit-code 1 -P tools/kirmes/park.py
Alle Modelle Eigenproduktion. Die statischen Bauteile teilen Flächen je Material.
"""
from pathlib import Path
import sys,json,random
from math import sin,cos,pi,tau,ceil
from mathutils import Vector
ROOT=Path(__file__).resolve().parents[2];sys.path.insert(0,str(ROOT/'tools/stiltest'))
import werkstatt as w
from werkstatt import FARBEN,box,ball,beam,rod,loft,lathe,disk,hoop,curve,tube,badge,star,add,finish,local,ry,rz,rx
from festschmuck import kette
from bude import rolle
sys.path.insert(0,str(Path(__file__).resolve().parent))
from map2 import BASE, transform, off, COASTER, HAUNT, WHEEL, BOOTH_OFFSETS
D=BASE; C=D['colliders']; rng=random.Random(920)
FARBEN.update({'Fichtenholz':('574a3b',.84,0),'GlasDunkel':('20495a',.19,.25),'AsphaltGrau':('313941',.94,0),'Kohle':('242735',.78,0),'Wurst':('c76837',.55,0),'Zucker':('f4a8cc',.94,0),'ZuckerBlau':('98dbe8',.94,0),'Mandel':('af6837',.65,0),'Waffel':('da9c52',.67,0),'Wein':('85353f',.36,0)})
def v(p): return Vector((p[0],-p[2],p[1]))
def size(p): return (p[0],p[2],p[1])
def bx(c,mat='Benzin',bevel=.035):
    box(mat,v(c['c']),size(c['s']),bevel,rz(c.get('yaw',0)),seg=3)
def cy(c,mat='Emaille'): disk(mat,v(c['c']),c['r'],c['h'],.012,18)
def screw(p): disk('Chrom',p,.041,.045,.009,8)

def coaster():
    pts=[Vector(p) for p in D['p']]; tang=[Vector(t) for t in D['t']]; up=[Vector(u) for u in D['u']]
    right=[t.cross(u).normalized() for t,u in zip(tang,up)]
    for sign in (-1,1):
        path=[v(p+r*.46+u*.02) for p,r,u in zip(pts,right,up)]
        tube('Chrom',path,.065,10,True)
        tube('Himbeere',[v(p+r*.46-u*.095) for p,r,u in zip(pts,right,up)],.047,8,True)
    tube('Benzin',[v(p-u*.25) for p,u in zip(pts,up)],.12,10,True)
    for i in range(0,len(pts),2):
        p,r,u=pts[i],right[i],up[i]
        a,b=v(p-r*.53-u*.095),v(p+r*.53-u*.095)
        beam('Emaille',a,b,.10,.12,.012)
        if i%6==0:
            ball('Licht_Honig' if i%12 else 'Licht_Eis',a,.044,8,5)
            ball('Licht_Honig',b,.044,8,5)
    for s in D['supports']:
        a,b=v(s['pos']),v(s['top']);r=s['r']
        disk('Guss',a+Vector((0,0,.03)),r+.24,.06,.02,16)
        disk('Emaille',a+Vector((0,0,.13)),r+.10,.18,.018,16)
        rod('Himbeere',a+Vector((0,0,.14)),b,r,16,.014)
        for h in (.22,max(.35,b.z-.27)):
            hoop('Messing',(a.x,a.y,h),r+.016,r+.016,.021,18,6)
        if b.z>1.0:
            disk('Guss',b,r+.10,.13,.025,14)
            side=v(s['side']).normalized();beam('Benzin',b-side*.55,b+side*.55,.16,.13,.025)
    # Plattform und Rampenbelag folgen hundertprozentig den Kollidern.
    bx(C[16],'Fichtenholz',.045)
    for k in range(28):
        x=-7.72+k*.57;box('Latte_Nuss' if k%2 else 'Brett',(x,-13.85,1.151),(.55,3.5,.025),.008)
    a,b=v(C[17]['a']),v(C[17]['b']); delta=b-a
    rotation=ry(-__import__('math').atan2(delta.z,delta.x))
    box('Brett',(a+b)*.5-Vector((0,0,.135)),(delta.length,2.0,.29),.02,rotation)
    for j in (18,19,20):
        c=C[j];p=v(c['c']);s=size(c['s']);long=max(s[0],s[1]);axis=0 if s[0]>s[1] else 1
        for z in (-.41,.4): box('Benzin',p+Vector((0,0,z)),(s[0],s[1],.07),.016)
        for i in range(ceil(long/.37)+1):
            q=p.copy();q[axis]+=-long*.5+min(i*.37,long);box('Stahl',q,(.045,.055,1.),.012)
    for j in range(21,27): cy(C[j],'Emaille')
    box('Himbeere',(0,-12.33,4.58),(17.2,7.2,.23),.065,seg=3)
    for x in (-7.6,0,7.6):
        for y in (-15.25,-9.4):
            disk('Messing',(x,y,4.4),.20,.17,.025,18)
    for i in range(18):
        x=-7.6+i*.88;ball('Licht_Honig',(x,-15.88,4.46),.065,10,6)
    # Große Leuchtschrift als Label3D am originalen Dachpunkt.
    box('Benzin',(0,-D['roof_sign'][2],D['roof_sign'][1]),(9.8,.20,1.75),.18,seg=3)
    box('Messing',(0,-D['roof_sign'][2]-.13,D['roof_sign'][1]),(9.65,.05,1.6),.14,seg=3)
    box('Himbeere',(0,-D['roof_sign'][2]-.17,D['roof_sign'][1]),(9.45,.04,1.42),.12)
    bx(C[27],'Emaille',.08)
    box('Gummi',(5.6,-13,2.17),(1.4,.69,.07),.04)

def lamps():
    for j,item in enumerate(D['lamps']):
        with local(v(off(j+28))):
            c=C[28+j];p=v(c['c']);base=Vector((p.x,p.y,0));head=v(item['pos'])
            disk('Guss',base+Vector((0,0,.08)),.25,.16,.02,18)
            rod('Emaille',base+Vector((0,0,.13)),base+Vector((0,0,5.51)),.12,18,.018)
            for z in (.23,.43,4.95): hoop('Messing',base+Vector((0,0,z)),.134,.134,.02,20)
            curve('Emaille',[base+Vector((0,0,5.20)),base+Vector((0,0,5.47)),head+Vector((0,0,.10))],.075,10)
            box('Benzin',head+Vector((0,0,.09)),(.48,.33,.15),.065,seg=3)
            box('Guss',head+Vector((0,0,.008)),(.395,.26,.06),.032)
            box('Gummi' if item['dead'] else 'Licht_Milch',head+Vector((0,0,-.035)),(.31,.20,.035),.025,seg=3)
    # Lichterkette nur zwischen den bestehenden Hauptplatzleuchten.
    pa=v(D['lamps'][0]['pos'])+v(off(28))+Vector((0,0,.13))
    pb=v(D['lamps'][1]['pos'])+v(off(29))+Vector((0,0,.13))
    kette(pa,pb,.55,max(8,int((pa-pb).length*2)),True,.67)

def booth(index,name,body,trim):
    c=C[index];width,depth,h=size(c['s']);p=v(c['c']);p.z=0
    with local(p,rz(c['yaw'])):
        # Vorderseite ist -Y; Körper und Theke enden am originalen Kollisionskasten.
        box('Benzin',(0,0,.52),(width-.07,depth-.08,1.04),.07,seg=3)
        for sign in (-1,1):
            box(body,(sign*(width*.5-.07),.04,h*.53),(.14,depth-.10,h*.91),.035)
            for k in range(6):
                box('Messing',(sign*(width*.5+.005),0,.41+k*.33),(.018,depth-.14,.035),.008)
        box('Fichtenholz',(0,depth*.5-.065,h*.52),(width-.17,.13,h*.87),.033)
        for k in range(8):
            box('Brett' if k%2 else 'Latte_Nuss',(0,depth*.5-.15,.19+k*.29),(width-.21,.06,.28),.012)
        for k in range(3):
            x=(k-1)*width/3
            box('Messing',(x,-depth/2-.003,.55),(width/3-.055,.035,.80),.025)
            box(body,(x,-depth/2-.030,.55),(width/3-.105,.03,.72),.025)
            star(trim,(x,-depth/2-.058,.54),.12,5,.45,.012)
        box('Brett',(0,-depth*.34,1.11),(width+.04,.46,.14),.045,seg=3)
        box(trim,(0,-depth/2-.04,1.10),(width+.05,.035,.065),.012)
        for side in (-1,1):
            box('Benzin',(side*(width*.5-.11),-depth*.43,1.82),(.18,.18,1.55),.038)
            for j in range(6): ball('Licht_Honig',(side*(width*.5-.12),-depth*.49,1.34+.20*j),.045,8,5)
        box('Latte_Kakao',(0,0,h-.06),(width+.12,depth+.12,.20),.05,seg=3)
        n=max(7,int(width/.36));seg=(width+.22)/n
        for i in range(n):
            x=(i-(n-1)/2)*seg
            mat=body if i%2 else trim
            box(mat,(x,-.16,h-.01),(seg+.003,depth+.38,.065),.012,rx(.12))
            outline=[(-seg*.5,h-.20),(seg*.5,h-.20),(seg*.5,h-.31)]+[(seg*.5*cos(j*pi/8),h-.31-.12*sin(j*pi/8)) for j in range(1,9)]
            with local((x,0,0)): badge(mat,outline,-depth*.5-.27,.045)
            if i%2==0: ball('Licht_Milch',(x,-depth*.50-.16,h-.47),.056,8,5)
        # Schildplatte in der Mitte; live Label3D nutzt den Namen aus park.json.
        box('Benzin',(0,-depth*.45,h+.26),(width*.94,.16,.64),.075,seg=3)
        box('Messing',(0,-depth*.45-.09,h+.26),(width*.90,.038,.56),.05)
        box(body,(0,-depth*.45-.117,h+.26),(width*.86,.025,.48),.045)
        # Waren sind individuelle Formen und bleiben innerhalb der vorhandenen Bude.
        for x in (-width*.30,0,width*.30):
            y=-depth*.19; z=1.19
            if name=='KASSE':
                box('Guss',(x,y,z+.10),(.36,.25,.20),.04); box('Licht_Eis',(x,y-.13,z+.16),(.23,.015,.075),.007)
            elif name=='BRATWURST':
                box('Guss',(x,y,z+.08),(.44,.34,.16),.035)
                for j in range(4): rod('Wurst',(x-.15+j*.10,y-.12,z+.19),(x-.15+j*.10,y+.12,z+.19),.040,14,.01)
            elif name=='LOSBUDE':
                for j in range(3): box(['Pink','Licht_Eis','Safran'][j] if j!=0 else 'Himbeere',(x+(j-1)*.14,y,z+.08),(.13,.21,.16),.018)
            elif name=='GLÜHWEIN':
                lathe('Kirsch',[(z,.09),(z+.18,.115),(z+.21,.11)],20) if False else disk('Kirsch',(x,y,z+.10),.12,.20,.012,24)
                hoop('Sahne',(x,y,z+.207),.114,.114,.008,20)
                hoop('Messing',(x+.13,y,z+.11),.055,.052,.016,16,6,rx(pi/2))
            elif name=='ZUCKERWATTE':
                rod('Sahne',(x,y,z),(x,y,z+.35),.018,8)
                for j in range(4):ball('Zucker' if j%2 else 'ZuckerBlau',(x+.06*cos(j*1.7),y+.05*sin(j*1.7),z+.29+j*.055),.10,12,8)
            elif name=='MANDELN':
                disk('Karton',(x,y,z+.10),.13,.20,.012,20)
                for j in range(12): ball('Mandel',(x+.085*cos(j*2.39),y+.085*sin(j*2.39),z+.20+.018*(j%3)),(.037,.024,.027),10,6)
            elif name=='CREPES':
                disk('Guss',(x,y,z+.07),.18,.13,.012,24);disk('Waffel',(x,y,z+.14),.16,.025,.006,24)
                rod('Leder',(x,y,z+.16),(x+.19,y+.08,z+.16),.025,10)
            elif name=='SCHIESSBUDE':
                for r,mat in ((.17,'Sahne'),(.12,'Himbeere'),(.07,'Safran')): disk(mat,(x,y+.32-r*.04,z+.65),r,.022,.005,24,rx(pi/2))

def booths():
    names=[('KASSE','Emaille','Sahne'),('BRATWURST','Himbeere','Sahne'),('LOSBUDE','Bonbon','Safran'),('WERKZEUG','Benzin','Messing'),('GLÜHWEIN','Kirsch','Safran'),('ZUCKERWATTE','Himbeere','Sahne'),('MANDELN','Emaille','Safran'),('CREPES','Safran','Sahne'),('SCHIESSBUDE','Benzin','Himbeere')]
    for j,(name,body,trim) in enumerate(names):
        if name!='WERKZEUG':
            with local(v(BOOTH_OFFSETS[j])): booth(39+j,name,body,trim)

def fence():
    for j in (48,50,51,52,53):
        c=C[j]; p=v(c['c']);dx,dy,h=size(c['s']);length=max(dx,dy);rot=rz(0 if dx>dy else pi/2)
        with local((p.x,p.y,0),rot):
            for z in (.15,1.3,2.7,3.94):box('Benzin',(0,0,z),(length,.14,.12),.018)
            n=ceil(length/.55)
            for k in range(n+1):
                x=-length*.5+length*k/n
                if k%4==0:
                    box('Emaille',(x,0,2.),(.20,.24,4.0),.035)
                    ball('Messing',(x,0,4.07),.11,12,7)
                else:
                    box('Guss',(x,0,2.),(.07,.07,3.86),.012)
    # Torrahmen und beidseitige Leuchtschilder oberhalb der vorhandenen Torlücke.
    for p in D['gate']:
        q=v(p);box('Himbeere',(q.x,q.y,2.1),(.26,.26,4.2),.052)
        for z in (.3,1.6,3.2,4.0): disk('Messing',(q.x,q.y,z),.18,.12,.018,18)
    x=(D['gate'][0][0]+D['gate'][1][0])*.5;y=-D['gate'][0][2]
    box('Benzin',(x,y,3.78),(5.6,.30,.71),.12,seg=3)
    for s in (-1,1):
        box('Himbeere',(x,y+s*.17,3.78),(5.43,.045,.60),.09,seg=3)
        for i in range(14):ball('Licht_Honig',(x-2.52+i*.387,y+s*.21,4.11),.055,8,5)

def props():
    for j in range(54,60):
        with local(v(off(j))):
            c=C[j];p=v(c['c']);disk('Benzin',p,.29,.88,.04,24);hoop('Chrom',p+Vector((0,0,.37)),.28,.28,.022,24)
            disk('Guss',p+Vector((0,0,.43)),.28,.04,.016,24)
    for j in (60,61,62,63,64,92):
        with local(v(off(j))):
            c=C[j];bx(c,'Latte_Nuss',.042);p=v(c['c']);sx,sy,sz=size(c['s'])
            with local(p,rz(c.get('yaw',0))):
                for x in (-sx*.35,sx*.35): box('Guss',(x,-sy*.50-.007,0),(.07,.024,sz*.92),.012)
                box('Sahne',(0,-sy*.50-.012,sz*.18),(sx*.45,.022,sz*.20),.009)
    for j in (65,66,67):
        with local(v(off(j))):
            c=C[j];p=v(c['c']);sx,sy,sz=size(c['s'])
            with local(p,rz(c['yaw'])):
                for s in (-1,1):box('Emaille',(s*.68,0,-.07),(.14,.46,.34),.028)
                for i in range(4):box('Brett',(0,-.20+i*.13,.19),(1.8,.12,.075),.015)
    for j in (89,90,91):
        with local(v(off(j))):
            c=C[j];p=v(c['c']);sx,sy,sz=size(c['s'])
            box('Emaille',p,(sx,sy,sz),.05,seg=3)
            box('Sahne',p+Vector((0,-sy/2-.016,sz*.26)),(sx*.81,.026,sz*.24),.029)

def haunt():
    for j in range(68,78):
        bx(C[j],'Benzin',.025)
        c=C[j];p=v(c['c']);sx,sy,sz=size(c['s']);wide=max(sx,sy);axis=0 if sx>sy else 1
        for i in range(ceil(wide/1.5)+1):
            q=p.copy();q[axis]+=-wide*.5+min(i*1.5,wide)
            box('Emaille',q,(.065,.27,sz*.92) if axis==0 else (.27,.065,sz*.92),.018)
    for j in range(78,82): bx(C[j],'Himbeere',.08)
    # Gedeckter Gebäudekörper; Öffnungen an den Originalmaßen bleiben frei.
    box('Kirsch',(-66,-15,4.27),(20.3,18.3,.22),.055)
    for x in (-74,-70,-66,-62,-58):
        box('Benzin',(x,-15,4.43),(3.8,18.0,.13),.04)
    with local((-55.8,-16.5,5.0),rz(pi/2)):
        box('Emaille',(0,0,0),(8.2,.23,1.40),.15,seg=3)
        box('Kirsch',(0,-.13,0),(7.95,.05,1.25),.11)
        for s in (-1,1):
            ball('Licht_Rot',(s*3.55,-.19,.24),.17,14,9)
            for j in range(4):
                badge('Sahne',[(s*(2.84+j*.20),-.37),(s*(3.00+j*.20),-.37),(s*(2.93+j*.20),-.61)],-.20,.045)
fin=lambda p,mat:box(mat,p,(.12,.28,.03),.009)
def vehicles():
    # Wohnwagen (94) und Betreiber-Auto (93), exakt an den vorhandenen Boxen.
    for j,mat in ((94,'Sahne'),(93,'Emaille')):
        c=C[j];p=v(c['c']);sx,sy,sz=size(c['s']);p.z=0
        with local(p+v(off(j))):
            box('Guss',(0,0,.30),(sx*.91,sy*.90,.30),.075)
            box(mat,(0,0,sz*.55),(sx*.96,sy*.94,sz*.82),.25,seg=3)
            box('Himbeere' if j==94 else 'Messing',(0,0,.69),(sx*.96+.015,sy*.94+.015,.16),.05)
            for s in (-1,1):
                for x in (-sx*.31,sx*.31):
                    disk('Gummi',(x,s*sy*.43,.33),.32,.19,.035,24,rx(pi/2))
                    disk('Chrom',(x,s*sy*.53,.33),.17,.03,.012,16,rx(pi/2))
                    box('GlasDunkel',(x,s*sy*.48,sz*.73),(sx*.25,.035,sz*.25),.045,seg=3)
                box('Benzin',(sx*.03,s*sy*.481,sz*.58),(sx*.20,.025,sz*.53),.025)
                box('Chrom',(sx*.11,s*sy*.50,sz*.60),(.12,.025,.04),.012)
            for s in (-1,1):
                ball('Licht_Milch',(sx*.49,s*sy*.29,.61),.10,16,9)
                ball('Licht_Rot',(-sx*.49,s*sy*.29,.61),.09,16,9)

def wheel_supports():
    center=v(D['wheel']);
    for j in range(84,88):
        c=C[j];p=v(c['c']);base=p-Vector((0,0,1.2));disk('Guss',base+Vector((0,0,.08)),.30,.16,.03,18)
        rod('Emaille',base,base+Vector((0,0,2.4)),c['r'],20,.025)
        beam('Himbeere',base+Vector((0,0,2.4)),center,.38,.35,.08)
        for z in (.24,1.2,2.38): hoop('Messing',(p.x,p.y,z),.24,.24,.025,24)

def park():
    global D,C
    with local(v(COASTER)): coaster()
    lamps();booths();props()
    with local(v(HAUNT)): haunt()
    vehicles()
    with local(v(WHEEL)): wheel_supports()
    D=transform();C=D['colliders'];fence();D=BASE;C=D['colliders']
    finish_sections()


def finish_sections():
    """Eine gemeinsame GLB, räumlich getrennte Teilnetze für Sichtbarkeit und LOD."""
    import bpy
    from collections import defaultdict
    groups=defaultdict(list)
    for i,face in enumerate(w.FACES):
        a=w.VERTS[face[0]]
        groups[(int(a[0]//24),int(a[1]//24))].append(i)
    for cell,indices in sorted(groups.items()):
        vertices={}
        faces=[tuple(vertices.setdefault(index,len(vertices)) for index in w.FACES[i]) for i in indices]
        name='Abschnitt_%d_%d'%cell
        mesh=bpy.data.meshes.new(name)
        mesh.from_pydata([w.VERTS[j] for j in vertices],[],faces)
        materials=list(dict.fromkeys(w.MATS[i] for i in indices))
        for key in materials:mesh.materials.append(w.material(key))
        mesh.polygons.foreach_set('material_index',[materials.index(w.MATS[i]) for i in indices])
        mesh.polygons.foreach_set('use_smooth',[w.SMOOTH[i] for i in indices])
        mesh.validate()
        mesh.update()
        mesh.set_sharp_from_angle(angle=pi*.3)
        obj=bpy.data.objects.new(name,mesh)
        bpy.context.collection.objects.link(obj)
    bpy.ops.export_scene.gltf(filepath=str(ROOT/'assets/models/kirmes/park_neu.glb'),
                              export_format="GLB",export_yup=True,export_animations=False,
                              export_texcoords=False,export_cameras=False,export_lights=False)
    for data in (w.VERTS,w.FACES,w.MATS,w.SMOOTH,w.VERTEX_BONES):
        data.clear()

def rad():
    for side in (-1,1):
        y=side*.32
        with local((0,y,0),rx(pi/2)):
            hoop('Himbeere',(0,0,0),9.0,9.0,.11,120,8)
            hoop('Messing',(0,0,0),8.83,8.83,.045,120,6)
            hoop('Emaille',(0,0,0),4.5,4.5,.06,72,6)
        for i in range(16):
            a=i*tau/16;x,z=9*cos(a),9*sin(a)
            beam('Sahne',(0,y,0),(x,y,z),.16,.14,.022)
            for k in range(1,5):ball('Licht_Honig' if i%2 else 'Licht_Eis',(x*k/5,y-.026*side,z*k/5),.10,10,6)
        for j in range(80):
            a=j*tau/80;ball('Licht_Milch' if j%2 else 'Licht_Rot',(9*cos(a),y-.09*side,9*sin(a)),.067,10,6)
    for i in range(16):
        a=i*tau/16;x,z=9*cos(a),9*sin(a);rod('Stahl',(x,-.39,z),(x,.39,z),.09,12,.02)
    disk('Messing',(0,0,0),.75,.92,.07,32,rx(pi/2))
    disk('Emaille',(0,-.5,0),.53,.14,.055,28,rx(pi/2))
    star('Licht_Honig',(0,-.58,0),.36,5,.44,.03)
    finish('rad_neu')

def gondel():
    box('Guss',(0,0,-.53),(1.34,1.17,.15),.08,seg=3)
    for s in (-1,1):
        box('Safran',(s*.62,0,-.13),(.13,1.02,.68),.065,seg=3)
        for y in (-.47,.47): rod('Chrom',(s*.58,y,-.47),(s*.58,y,.61),.025,10)
    box('Emaille',(0,.43,-.13),(1.26,.14,.66),.065)
    box('Leder',(0,.23,-.27),(1.12,.35,.13),.05,seg=3)
    box('Sahne',(0,0,.62),(1.48,1.22,.13),.075,seg=3)
    for s in (-1,1):rod('Guss',(s*.52,0,.67),(s*.45,0,.91),.04,12)
    rod('Guss',(-.49,0,.91),(.49,0,.91),.06,12)
    box('Messing',(0,-.56,-.30),(1.2,.04,.09),.02)
    finish('gondel_neu')

def wagen():
    box('Guss',(0,0,.08),(2.6,.94,.18),.085,seg=3)
    box('Himbeere',(0,0,.39),(2.63,1.01,.57),.22,seg=4)
    box('Emaille',(0,0,.67),(2.35,.86,.24),.092,seg=3)
    for s in (-1,1):
        for x in (-.78,.78):
            disk('Gummi',(x,s*.49,.14),.14,.12,.028,24,rx(pi/2));disk('Chrom',(x,s*.56,.14),.085,.025,.009,18,rx(pi/2))
    for x in (-.61,.38):
        box('Leder',(x,0,.76),(.59,.77,.13),.07,seg=3)
        box('Benzin',(x-.26,0,1.02),(.15,.80,.52),.085,seg=3)
        tube('Chrom',[(x-.22,-.38,.82),(x+.23,-.37,1.01),(x+.25,.37,1.01),(x-.22,.38,.82)],.035,10)
    for s in (-1,1):ball('Licht_Milch',(1.29,s*.32,.45),.09,12,7)
    finish('wagen_neu')

def bolt():
    disk('Stahl',(0,0,.045),.065,.09,.009,6,smooth=False)
    hoop('Messing',(0,0,.009),.063,.063,.012,16,6)
    finish('bolt_neu')

def tor():
    for z in (-.95,.24,1.7,2.95):box('Benzin',(1.5,0,z),(3.0,.12,.12),.022)
    for k in range(9):
        x=k*3./8;box('Emaille' if k%3 else 'Himbeere',(x,0,1.),(.08,.14,4.0),.021)
        if k%3==0:ball('Messing',(x,0,3.02),.085,10,6)
    finish('torfluegel')

def fichte():
    FARBEN['WaldFichte']=('142337',.96,0)
    FARBEN['WaldDunkel']=('172b3b',.98,0)
    rod('Fichtenholz',(0,0,0),(0,0,1.05),.036,10)
    rgen=random.Random(102)
    for k in range(7):
        z=.126*k; ring=[]
        for j in range(18):
            a=j*tau/18+k*.55;r=(1.-.127*k)*rgen.uniform(.68,1.09)*(.67 if j%2 else 1.)
            ring.append((r*sin(a),r*cos(a),z+(.062 if j%2 else -.034)+rgen.uniform(-.04,.04)))
        verts=ring+[(.08,0,z+.27)]
        faces=[(j,18,(j+1)%18) for j in range(18)]
        add('WaldFichte' if k%2 else 'WaldDunkel',verts,faces)
        add('WaldDunkel',ring,[tuple(reversed(range(18)))])
    finish('fichte')

def rad_schild():
    box('Guss',(0,0,.06),(.78,.44,.12),.04)
    box('Emaille',(0,0,.73),(.16,.16,1.39),.035)
    box('Messing',(0,-.04,1.50),(1.60,.14,.77),.08,seg=3)
    box('Benzin',(0,-.13,1.50),(1.48,.04,.65),.058,seg=3)
    finish('rad_schild')

if __name__=='__main__':
    w.start();park()
    if '-- alles' in sys.argv:
        rad();gondel();wagen();bolt();tor();fichte();rad_schild()
