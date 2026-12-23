"""Acht Gäste und eine Aushilfe mit gemeinsamem Spiel-Rig. Nur eigene Modelle.
blender -b --factory-startup --python-exit-code 1 -P tools/figuren/varianten.py
"""
from pathlib import Path
import sys,json
from math import pi,cos,sin,tau
ROOT=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(ROOT/'tools/stiltest'));sys.path.insert(0,str(Path(__file__).resolve().parent))
import werkstatt as w
import gaeste as g
import bude  # Gemeinsame Materialpalette (Karton, Stoff, Werkzeug).
from werkstatt import FARBEN,joint,ball,box,loft,hoop,curve,rod,beam,badge,star,disk,local,ry,rz,rx
from rig_baukasten import build,skeleton
FARBEN.update({
    'Haut_Hell':('e8b895',.58,0),'Haut_Warm':('bc7750',.58,0),'Haut_Dunkel':('7e452d',.58,0),
    'Anzug':('303548',.86,0),'Hemd':('ece1cf',.87,0),'Krawatte':('9f284c',.60,0),'Jeans':('344a60',.85,0),
    'Mantel':('65264d',.91,0),'LederStoff':('302936',.67,0),'Fell':('dfb254',.9,0),'FellHell':('f7db8f',.9,0),
    'Warnweste':('ffffff',.87,0),'ArbeitHelm':('ffffff',.4,0),'ReflexBand':('d7dce0',.32,.42),
    'Pink':('dc5791',.84,0),'Mint':('389e90',.79,0),'Braunhaar':('643524',.70,0),'RotHaar':('c76432',.72,0),
})


def paired(hip,shoulder,elbow,wrist,thigh,knee,ankle):
    return {side:tuple((sign*x,y,z) for x,y,z in [shoulder,elbow,wrist,thigh,knee,ankle]) for sign,side in [(-1,'r'),(1,'l')]}


def oma():
    limbs=paired(.74,(.198,-.012,.98),(.337,-.012,.786),(.364,-.035,.565),(.115,0,.74),(.115,.015,.43),(.115,0,.13))
    return build('oma',skeleton((0,0,.74),(0,-.061,1.106),(0,-.097,1.49),limbs),lambda:g.oma(rig=True),(.215,.19,.087,.079,1.71),True)


def kraft():
    limbs={
      'r':((-.403,.007,1.465),(-.548,-.077,1.216),(-.438,-.261,.822),(-.149,0,.776),(-.215,-.04,.498),(-.246,.001,.198)),
      'l':((.403,.007,1.465),(.538,-.088,1.207),(.402,-.365,1.49),(.149,0,.776),(.215,-.04,.498),(.246,.001,.198))}
    return build('kraft',skeleton((0,0,.83),(0,-.064,1.706),(0,-.064,2.14),limbs),lambda:g.kraft(rig=True),(.32,.23,.145,.116,2.24))


def tourist():
    limbs=paired(.82,(.216,-.009,1.251),(.317,-.035,1.053),(.184,-.357,1.019),(.139,0,.843),(.139,0,.49),(.139,-.022,.215))
    return build('tourist',skeleton((0,0,.82),(0,-.014,1.395),(.022,-.067,1.82),limbs),lambda:g.tourist(rig=True),(.23,.18,.083,.074,2.0))

# Körperproportionen (Hüfte, Schulter, Hals, Kopfhöhe/-breite, Bauch, Becken, Armstärke)
VARIANTS={
 'anzug':(.89,1.51,1.61,.39,.17,.22,.17,.075,'Haut_Warm','Anzug','Hemd','Braunhaar'),
 'metaller':(.83,1.38,1.49,.40,.19,.29,.21,.10,'Haut_Hell','LederStoff','Jeans','Haar'),
 'junggeselle':(.75,1.13,1.24,.39,.23,.36,.25,.115,'Haut_Hell','Pink','Jeans','RotHaar'),
 'riesin':(1.02,1.58,1.70,.41,.19,.24,.20,.083,'Haut_Dunkel','Mantel','Jeans','Haar'),
 'maskottchen':(.73,1.32,1.42,.51,.31,.39,.29,.13,'Fell','Fell','Fell','FellHell'),
 'aushilfe':(.87,1.40,1.51,.35,.17,.235,.19,.082,'Haut_Warm','Warnweste','Anzug','Braunhaar'),
}


def modular(name):
    hip,shoulder,neck,hh,headw,waist,hw,ar,skin,shirt,pants,hair=VARIANTS[name]
    mascot=name=='maskottchen'; worker=name=='aushilfe'; wide=waist+.04
    sx=wide*.85; elbow=(sx+.08,-.01,shoulder-.24); wrist=(sx+.09,-.07,shoulder-.48)
    thigh=(hw*.62,0,hip); knee=(hw*.70,.01,hip*.53);ankle=(hw*.71,0,.15)
    head_z=neck+hh*.44
    limbs=paired(hip,(sx,0,shoulder),elbow,wrist,thigh,knee,ankle)
    bones=skeleton((0,0,hip),(0,-.028,neck),(0,-.05,neck+hh*.82),limbs)
    def geom():
        for s,side in [(-1,'r'),(1,'l')]:
            with joint('leg_'+side):
                g.glied(pants,(s*thigh[0],0,hip),(s*knee[0],.01,knee[2]),hw*.53)
            with joint('shin_'+side):
                g.glied(pants,(s*knee[0],.01,knee[2]),(s*ankle[0],0,.15),hw*.43)
                g.schuh((s*ankle[0],0,0),s,'FellHell' if mascot else 'Leder','Benzin',1.22 if mascot else 1.0)
        loft(pants,[(hip-.1,hw*1.12,hw*.86),(hip+.04,hw*1.22,hw*.92),(hip+.13,waist*.83,waist*.62)],20,.8)
        loft(shirt,[(hip+.06,waist*.84,waist*.71),(hip+.16,waist,waist*.80),(hip+.35,waist*.95,waist*.75),(shoulder,wide,waist*.63),(neck,wide*.48,waist*.50)],24,.82)
        for s,side in [(-1,'r'),(1,'l')]:
            with joint('arm_'+side):
                g.glied(shirt,(s*sx,0,shoulder),(s*elbow[0],elbow[1],elbow[2]),ar)
                if name in ('metaller','aushilfe'):
                    hoop('Guss',(s*sx,0,shoulder-.06),ar*.96,ar*.88,.013,16)
            with joint('forearm_'+side):
                g.glied(skin if not mascot else 'Fell',(s*elbow[0],elbow[1],elbow[2]),(s*wrist[0],wrist[1],wrist[2]),ar*.82)
                g.faust(skin if not mascot else 'FellHell',(s*wrist[0],wrist[1]-.02,wrist[2]-.05),s,ar*.79,.12*s)
                if name=='anzug' and s<0 or name=='riesin' and s>0:
                    x=s*wrist[0];z=wrist[2]-.23
                    box('Leder',(x,-.06,z),(.30,.14,.27),.045,seg=3)
                    curve('Guss',[(x-.09,-.06,z+.13),(x-.075,-.06,z+.215),(x+.075,-.06,z+.215),(x+.09,-.06,z+.13)],.014,7)
                    box('Messing',(x,-.139,z+.035),(.064,.021,.047),.006)
        if worker:
            for z in (hip+.23,hip+.34): hoop('ReflexBand',(0,0,z),waist*.97,waist*.79,.024,24,7)
            for s in (-1,1): box('ReflexBand',(s*waist*.49,-waist*.70,shoulder-.11),(.065,.027,.29),.014,ry(-s*.15))
            box('Benzin',(0,-waist*.79,hip+.42),(.18,.018,.10),.011)
            box('Sahne',(0,-waist*.81,hip+.42),(.14,.009,.071),.005)
        elif name=='anzug':
            badge('Hemd',[(-waist*.51,neck-.06),(waist*.51,neck-.06),(0,hip+.14)],-waist*.62,.018)
            badge('Krawatte',[(-.045,neck-.14),(.045,neck-.14),(.06,hip+.26),(0,hip+.20),(-.06,hip+.26)],-waist*.66,.021)
        elif name=='metaller':
            star('Safran',(0,-waist*.81,hip+.37),.13,5,.43,.015)
            for j in range(10): disk('Stahl',((j-4.5)*.045,-waist*.81,hip+.075),.019,.025,.004,6,rx(pi/2))
        elif name=='junggeselle':
            beam('Safran',(-waist*.79,-waist*.82,shoulder), (waist*.79,-waist*.82,hip+.17),.125,.035,.01)
            star('Sahne',(0,-waist*.85,hip+.39),.104,5,.45,.012)
        elif name=='riesin':
            hoop('Mantel',(0,0,neck-.06),.14,.12,.038,24,8)
            curve('Sahne',[(-.065,-waist*.66,neck-.05),(-.071,-waist*.76,neck-.30),(-.08,-waist*.77,neck-.35)],.012,8)
        elif mascot:
            ball('FellHell',(0,-waist*.72,hip+.32),(waist*.65,.05,.22),18,10)
        with joint('head'):
            with local((0,-.045,head_z)):
                ball(skin,(0,0,0),(headw,headw*.83,hh*.55),22,14,e=.88)
                for s in (-1,1):
                    ball(skin,(s*headw*.94,0,-.04),(.051,.046,.069),14,9)
                    if not mascot:
                        ball('Wange',(s*headw*.58,-headw*.68,-hh*.15),(.043,.023,.035),12,8)
                    g.face_auge('r' if s<0 else 'l',s*headw*.42,-headw*.70,hh*.035,headw*.33,headw*.31,(0,0),headw*.135)
                    curve('Haar',[(s*headw*.19,-headw*.77,hh*.25),(s*headw*.43,-headw*.74,hh*.28),(s*headw*.70,-headw*.60,hh*.23)],.014,8)
                ball('Wange' if not mascot else 'Brombeere',(0,-headw*.88,-hh*.12),(headw*.23,headw*.24,headw*.20),16,9)
                g.face_mundpunkt((0,-headw*.82,-hh*.30))
                with joint('mouth'):
                    ball('Mund',(0,-headw*.82,-hh*.30),(.50*headw,.026,.038),16,9)
                    ball('Zunge',(0,-headw*.82-.024,-hh*.33),(.21*headw,.009,.012),12,7)
                if mascot:
                    for s in (-1,1):
                        ball('Fell',(s*.23,.015,hh*.49),(.14,.12,.20),18,10)
                        ball('FellHell',(s*.23,-.074,hh*.49),(.086,.042,.125),14,9)
                    hoop('FellHell',(0,-headw*.78,-hh*.2),headw*.71,headw*.40,.024,20,6,rx(pi/2))
                elif worker:
                    loft('ArbeitHelm',[(hh*.30,headw*1.08,headw*.94),(hh*.37,headw*1.05,headw*.91),(hh*.51,headw*.89,headw*.78),(hh*.65,headw*.48,headw*.45)],24,.92)
                    box('ArbeitHelm',(0,-headw*.72,hh*.34),(headw*2.18,headw*.87,.045),.022,seg=3)
                    box('Guss',(0,-headw*.56,hh*.49),(.10,.055,.07),.016)
                elif name=='metaller':
                    for z in range(5):
                        box('Haar',(0,(z-2)*.048,hh*.53+(.09 if z%2 else .13)),(.09,.076,.16),.017,ry(-.1))
                    for side in (-1,1): hoop('Chrom',(side*headw*.98,-.024,-.065),.035,.035,.007,14,6,rx(pi/2))
                elif name=='junggeselle':
                    hoop('Pink',(0,0,hh*.36),headw*1.01,headw*.86,.029,24,8)
                    loft('Safran',[(hh*.45,headw*.8,headw*.8),(hh*.85,.025,.025)],18)
                    ball('Licht_Rot',(0,0,hh*.89),.035,12,8)
                else:
                    ball(hair,(0,.022,hh*.32),(headw*1.02,headw*.91,hh*.27),20,11)
                    for i in range(-2,3): ball(hair,(i*headw*.3,-headw*.44,hh*.39),(.076,.09,.08),12,8,ry(i*.12))
                    if name=='riesin': ball(hair,(0,headw*.76,-hh*.03),(.13,.12,.24),16,11,rx(-.3))
                    if name=='anzug':
                        for s in (-1,1): hoop('Benzin',(s*headw*.42,-headw*.91,hh*.035),headw*.36,headw*.29,.012,20,7,rx(pi/2))
    cfg=(waist*.78,headw*.9,ar,hw*.50,neck+hh*1.05)
    return build(name,bones,geom,cfg)


def bauen():
    result={'oma':oma(),'kraft':kraft(),'tourist':tourist()}
    for name in VARIANTS: result[name]=modular(name)
    path=ROOT/'assets/models/figuren/rig_profile.json';path.write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n')
if __name__=='__main__': bauen()
