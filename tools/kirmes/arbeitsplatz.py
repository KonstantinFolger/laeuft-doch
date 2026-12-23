"""Reproduzierbare Spielmodelle für Arbeitsplatz, Werkzeug und Hände.
blender -b --factory-startup --python-exit-code 1 -P tools/kirmes/arbeitsplatz.py
Maß in Metern; +Z oben, -Y nach vorn. Ursprung entspricht den Spielfixpunkten.
"""
from pathlib import Path
import sys
from math import sin,cos,pi,tau
ROOT=Path(__file__).resolve().parents[2]; sys.path.insert(0,str(ROOT/'tools/stiltest'))
import werkstatt as w
from werkstatt import FARBEN, add, ball, badge, beam, box, curve, disk, finish, hoop, lathe, local, loft, rod, rx, ry, rz, tube
from schrift import schrift
from bude import rolle, schluessel
FARBEN.update({'MotorGlut':('4d5150',.46,.44),'EimerBlau':('21576d',.54,.02),'DixiBlau':('246879',.54,.01),'DixiHell':('cbd9d1',.48,.01),'Griffhaut':('c98e69',.63,0),'Neopren':('49303b',.89,0)})

def niet(p,r=.025):
    disk('Chrom',p,r,.018,.006,8,rx(pi/2))

def pult():
    box('Guss',(0,0,.055),(.82,.48,.11),.04,seg=3)
    box('Emaille',(0,0,.48),(.77,.43,.83),.065,seg=3)
    box('Benzin',(0,-.224,.49),(.61,.033,.60),.04,seg=3)
    box('Kirsch',(0,-.251,.31),(.49,.024,.185),.014)
    for i in range(-2,3):
        box('Messing',(i*.085,-.268,.31),(.035,.008,.105),.003,ry(.45))
    for x in (-.31,.31):
        for z in (.19,.78): niet((x,-.229,z),.018)
    box('Guss',(0,0,.94),(1.24,.50,.16),.07,seg=3)
    box('Emaille',(0,0,1.015),(1.21,.47,.045),.018)
    box('Messing',(0,-.239,1.02),(1.15,.016,.045),.006)
    # Platz für die originalen Knöpfe und Anzeigen, keine neuen Bedienpunkte.
    box('Gummi',(0,0,1.045),(.18,.37,.025),.012)
    for x in (-.42,.42):
        disk('Guss',(x,0,1.05),.139,.027,.008,24)
    for x in (-.56,.56): beam('Stahl',(x,.21,1.025),(x,.23,1.66),.07,.08,.012)
    box('Messing',(0,.24,1.68),(1.30,.11,.44),.045,seg=3)
    box('Benzin',(0,.168,1.68),(1.22,.04,.37),.023)
    box('Gummi',(0,.137,1.68),(1.14,.021,.31),.015)
    for x in (-.60,.60): ball('Licht_Eis',(x,.13,1.84),.038,10,6)
    finish('pult')

def hebel():
    disk('Stahl',(0,0,.008),.060,.045,.009,14)
    rod('Chrom',(0,0,0),(0,0,.31),.021,12,.006)
    box('Safran',(0,0,.345),(.125,.105,.094),.041,seg=3)
    for j in range(4):
        box('Leder',(0,-.052,.32+j*.014),(.074,.006,.008),.003)
    finish('hebel')

def notaus():
    box('Safran',(0,0,.016),(.255,.255,.035),.025,seg=3)
    disk('Guss',(0,0,.043),.074,.042,.006,20)
    lathe('Patentrot',[(.047,.06),(.075,.103),(.11,.105),(.131,.081)],28)
    hoop('Kirsch',(0,0,.073),.099,.099,.009,28)
    finish('notaus')

def schalter():
    disk('Gummi',(0,0,.016),.070,.040,.006,18)
    rod('Stahl',(0,0,.02),(0,0,.115),.022,12)
    box('Emaille',(0,0,.145),(.10,.09,.08),.028,seg=3)
    ball('Licht_Eis',(0,-.047,.142),.022,10,6)
    finish('schalter')

def motor():
    box('Guss',(.15,0,.075),(1.78,.86,.15),.053,seg=3)
    for x in (-.55,.59):
        box('Stahl',(x,0,.16),(.27,.72,.10),.026)
        for y in (-.28,.28): disk('Messing',(x,y,.23),.046,.045,.006,8)
    box('MotorGlut',(-.08,0,.53),(1.26,.79,.77),.125,seg=3)
    for i in range(7):
        x=-.59+i*.16
        box('Guss',(x,0,.53),(.077,.91,.66),.024)
        box('MotorGlut',(x,0,.87),(.073,.72,.07),.022)
    for x in (-.7,.67):
        disk('Patentrot',(x,0,.52),.36,.16,.03,28,ry(pi/2))
        disk('Stahl',(x,0,.52),.29,.19,.018,24,ry(pi/2))
    rod('Chrom',(.63,0,.52),(1.03,0,.52),.093,18,.012)
    for j in range(12):
        a=j*tau/12
        with local((.78, .239*cos(a), .52+.239*sin(a)), ry(pi/2)):
            disk('Guss',(0,0,0),.044,.052,.006,8)
    box('Benzin',(-.29,0,1.02),(.6,.44,.17),.035)
    rod('Guss',(-.48,.13,1.06),(-.48,.13,1.54),.075,14,.01)
    disk('Chrom',(-.48,.13,1.54),.093,.035,.01,18)
    curve('Gummi',[(.34,.0,1.06),(.48,.16,1.16),(.70,.33,.79),(.62,.44,.18)],.026,9)
    box('Sahne',(-.05,-.412,.63),(.41,.026,.13),.012)
    finish('motor')

def fass():
    loft('Emaille',[(0,.36,.36),(.055,.41,.41),(.2,.41,.41),(.5,.40,.40),(.91,.42,.42),(1.,.40,.40)],40)
    for z in (.065,.32,.72,.95): hoop('Stahl',(0,0,z),.416,.416,.025,40)
    disk('Benzin',(0,0,1.),.414,.020,.008,40)
    disk('Bonbon',(0,0,1.012),.389,.009,.002,40)
    for x in (-.17,.17):
        box('Messing',(x,-.409,.52),(.06,.018,.12),.01)
        niet((x,-.425,.56),.017)
    box('Sahne',(0,-.417,.63),(.38,.022,.23),.018)
    finish('wasserfass')

def dixi():
    box('Guss',(0,0,.06),(1.17,1.17,.12),.045)
    for x in (-.533,.533):
        box('DixiBlau',(x,0,1.16),(.084,1.13,2.13),.034)
        for z in (.27,.48,1.77,1.99): box('Benzin',(x*1.08,0,z),(.031,.88,.047),.012)
    box('DixiBlau',(0,.52,1.15),(1.08,.085,2.16),.04)
    for x in (-.49,.49): box('Benzin',(x,-.52,1.12),(.15,.16,2.16),.031)
    box('DixiBlau',(0,-.53,2.14),(.95,.11,.23),.045)
    box('DixiHell',(0,0,2.28),(1.25,1.25,.17),.071,seg=3)
    box('DixiHell',(0,.12,2.385),(.66,.65,.065),.026)
    # Sichtbarer Innenraum beim Türschwenk, die eigentliche Kollision bleibt außen.
    box('DixiHell',(0,.22,.46),(.48,.48,.41),.047)
    hoop('DixiHell',(0,.19,.69),.23,.20,.048,24)
    box('Papier',(0,-.547,2.09),(.67,.023,.09),.01)
    finish('dixi')
    # Tür relativ zur linken Drehachse (in Godot +Z Vorderseite).
    box('DixiHell',(.41,0,0),(.82,.075,1.92),.055,seg=3)
    box('DixiBlau',(.41,-.04,0),(.68,.027,1.75),.03)
    for z in (-.73,.63): box('Benzin',(.41,-.06,z),(.65,.018,.065),.015)
    box('Chrom',(.72,-.09,.025),(.045,.065,.17),.02)
    box('Gummi',(.72,-.053,.19),(.075,.04,.065),.012)
    box('Sahne',(.41,-.056,.50),(.61,.025,.21),.018)
    finish('dixituer')

def eimer():
    # Gefäßwand separat innen und außen, offen; Wasser ist eigene Spielfläche.
    n=32; profile=[(-.16,.128),(-.145,.135),(.16,.178),(.17,.18),(.17,.16),(-.135,.119)]
    verts=[(r*cos(t*tau/n),r*sin(t*tau/n),z) for z,r in profile for t in range(n)]
    faces=w.ring_faces(n,len(profile),True); add('EimerBlau',verts,faces,True)
    disk('EimerBlau',(0,0,-.145),.13,.027,.006,32)
    for z,r in ((-.13,.136),(.159,.177)): hoop('Stahl',(0,0,z),r,r,.01,32)
    curve('Chrom',[(-.18,0,.08),(-.15,0,.22),(0,0,.255),(.15,0,.22),(.18,0,.08)],.012,8)
    rod('Gummi',(-.060,0,.252),(.060,0,.252),.021,12,.008)
    finish('eimer')

def schubkarre():
    for s in (-1,1):
        beam('Stahl',(s*.23,-.68,-.06),(s*.20,.52,-.10),.045,.047,.01)
        beam('Stahl',(s*.22,.36,-.09),(s*.26,.4,-.23),.042,.042,.009)
        rod('Gummi',(s*.23,-.72,-.06),(s*.23,-.47,-.06),.033,12,.009)
    # Räder und Mulde; Boden liegt wie bisher am Ladungspunkt.
    disk('Gummi',(0,.62,-.13),.167,.10,.018,28,ry(pi/2))
    disk('Chrom',(0,.62,-.13),.09,.116,.012,20,ry(pi/2))
    rod('Stahl',(-.14,.62,-.13),(.14,.62,-.13),.022,12,.006)
    verts=[(-.26,-.46,.04),(.26,-.46,.04),(.23,.48,.04),(-.23,.48,.04),(-.33,-.50,.27),(.33,-.50,.27),(.31,.53,.27),(-.31,.53,.27)]
    add('Patentrot',verts,[(0,1,2,3),(0,4,5,1),(1,5,6,2),(2,6,7,3),(3,7,4,0)])
    tube('Guss',verts[4:],.023,8,True)
    box('Messing',(0,-.52,.19),(.25,.023,.11),.013)
    finish('schubkarre')

def hand(werkzeug):
    # Schutzhandschuh mit vier Fingern und Daumen, separat modelliert.
    ball('Neopren',(-.35,0,-.05),(.105,.078,.073),18,10)
    for i in range(4):
        x=-.32+(i-1.5)*.045
        curve('Griffhaut',[(x,-.04,.015),(x,-.078,.04),(x,-.085,-.025),(x,-.04,-.05)],.021,9)
    curve('Griffhaut',[(-.42,.03,0),(-.45,-.02,.045),(-.40,-.07,.055)],.027,10)
    box('Emaille',(-.46,0,-.063),(.10,.13,.115),.035,seg=3)
    ball('Benzin',(-.67,.02,-.10),(.24,.072,.077),16,9,ry(-.12))
    if werkzeug:
        with local((-.08,0,.025),ry(pi/2)):
            schluessel(0,0,0,1.25,0)
        box('Chrom',(-.27,0,.025),(.32,.048,.045),.009)
    finish('hand_schluessel' if werkzeug else 'hand_griff')

def lose_sitz():
    box('Safran',(0,0,-.16),(.55,.53,.12),.05,seg=3)
    box('Leder',(0,.17,.10),(.55,.10,.62),.045,seg=3)
    for s in (-1,1):
        curve('Chrom',[(s*.25,.16,-.15),(s*.26,-.16,.10),(s*.28,-.20,.24)],.029,9)
        for j in range(3): hoop('Stahl',(s*.24,.14,.35+j*.094),.038,.052,.013,10,6,rx(pi/2) @ rz(j*pi/2))
    finish('lose_sitz')

def bauen():
    w.start(); pult(); hebel(); notaus(); schalter(); motor(); fass(); dixi(); eimer(); schubkarre(); hand(True); hand(False); lose_sitz(); rolle((0,0,0),w.I); finish('panzerrolle')
if __name__=='__main__': bauen()
