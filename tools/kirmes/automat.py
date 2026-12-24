"""Alter Kirmesautomat, eigene reproduzierbare Geometrie.
blender -b --factory-startup --python-exit-code 1 -P tools/kirmes/automat.py
Godot-Koordinaten des Modells: +Z zur Bedienerseite, +Y oben.
"""
from pathlib import Path
import math, random, sys
ROOT=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(ROOT/'tools/stiltest'))
import werkstatt as w
from werkstatt import (FARBEN,box,ball,loft,disk,rod,beam,badge,star,curve,local,rx,ry,rz,tube,add)
w.AUSGABE=ROOT/'assets/models/kirmes'
FARBEN.update({'AutomatEmaille':('62332c',.48,.24), 'AutomatPetrol':('183a3e',.60,.13), 'AutomatDunkel':('272827',.72,.18),'AutomatGold':('b19150',.60,.54),'AutomatCreme':('cbb883',.68,.03),'AutomatSchild':('714338',.68,.10),'AutomatKaugummi':('b36f79',.83,0),'AutomatKaugummiAlt':('897c58',.92,0),'AutomatSchramme':('b1a38a',.67,.61),'AutomatRiss':('332520',.88,.10)})
rng=random.Random(384091)
PI=math.pi

def p(x,y,z):return (x,-z,y)
def cb(mat, at, size, bevel=.015, seg=3):
    x,y,z=size
    box(mat,p(*at),(x,z,y),bevel,seg=seg)
def pearl(mat, at, r):disk(mat,p(*at),r,.015,.003,14,rx(PI/2))
def screw(x,y,z,ang=0.):
    pearl('Chrom',(x,y,z),.014)
    with local(p(x,y,z+.009),ry(ang)):box('Schwarz',(0,0,0),(.019,.003,.003),.001,seg=1)
def cheek(side):
    profile=[(-.31,.68),(-.32,1.58),(-.30,1.72),(-.23,1.89),(-.11,1.97),(.04,1.99),(.20,1.95),(.30,1.87),(.37,1.72),(.405,1.53),(.405,1.18),(.37,.99),(.29,.83),(.25,.68)]
    center=(.04,1.30)
    def ring(x,inset):return [p(x,center[1]+(h-center[1])*inset,center[0]+(z-center[0])*inset) for z,h in profile]
    n=len(profile)
    if side>0:rings=[ring(.35,.95),ring(.365,1),ring(.447,1),ring(.464,.965)]
    else:rings=[ring(-.464,.965),ring(-.447,1),ring(-.365,1),ring(-.35,.95)]
    vertices=sum(rings,[])
    faces=[tuple(reversed(range(n))),tuple(range((len(rings)-1)*n,len(rings)*n))]
    faces.extend((a*n+i,a*n+(i+1)%n,(a+1)*n+(i+1)%n,(a+1)*n+i) for a in range(len(rings)-1) for i in range(n))
    add('AutomatEmaille',vertices,faces,True)
    trace=[p(side*.448,h,z+.002) for z,h in reversed(profile[5:])]
    curve('Chrom',trace,.014,10)
    for h in (.90,1.04,1.48):rod('AutomatGold',p(side*.468,h,-.16),p(side*.468,h,.18),.006,9)
    for j in range(7):
        h=.82+.036*j
        cb('Schwarz',(side*.466,h,-.11),(.007,.012,.16),.004)
        cb('AutomatGold',(side*.472,h+.009,-.11),(.006,.005,.154),.002)
def ring_frame(mat,y,z,wid,hei,r=.018):
    x=wid*.5; h=hei*.5; points=[]
    for cx,cy,a in ((x-r,h-r,0),(-x+r,h-r,90),(-x+r,-h+r,180),(x-r,-h+r,270)):
        for t in range(7):
            a1=math.radians(a+t*15)
            points.append(p(cx+r*math.cos(a1),y+cy+r*math.sin(a1),z))
    tube(mat,points,.011,10,loop=True)
def build():
    w.start()
    loft('Guss',[(.018,.43,.30),(.035,.485,.345),(.085,.49,.35),(.12,.48,.34),(.145,.445,.305)],48,.43)
    loft('AutomatEmaille',[(.13,.436,.30),(.21,.455,.315),(.42,.467,.326),(.64,.466,.32),(.73,.451,.306),(.80,.435,.292)],48,.43)
    loft('Chrom',[(.14,.443,.307),(.152,.46,.319),(.168,.46,.318),(.178,.444,.308)],48,.45)
    cb('AutomatDunkel',(0,1.22,-.237),(.80,1.00,.15),.065)
    loft('AutomatEmaille',[(1.625,.405,.305),(1.72,.451,.30),(1.85,.424,.255),(1.935,.343,.193),(1.965,.245,.125),(1.973,.145,.07)],44,.49)
    for side in (-1,1):cheek(side)
    cb('AutomatPetrol',(0,.79,.265),(.84,.16,.28),.060)
    cb('Chrom',(0,.775,.375),(.83,.065,.09),.025)
    cb('AutomatDunkel',(0,1.02,.332),(.80,.265,.14),.045)
    cb('AutomatGold',(0,1.055,.401),(.78,.165,.027),.025)
    cb('Schwarz',(0,1.055,.415),(.737,.135,.020),.020)
    cb('AutomatPetrol',(0,1.154,.342),(.80,.058,.165),.020)
    cb('AutomatPetrol',(0,1.535,.342),(.80,.092,.17),.027)
    for x in (-.394,.394):cb('AutomatGold',(x,1.344,.382),(.066,.36,.115),.02)
    ring_frame('Chrom',1.344,.446,.769,.322,.036)
    ring_frame('AutomatGold',1.344,.448,.727,.286,.018)
    for x in (-.115,.115):cb('Schwarz',(x,1.344,.433),(.016,.285,.025),.006)
    cb('AutomatGold',(0,1.67,.385),(.76,.12,.075),.035)
    cb('AutomatPetrol',(0,1.667,.427),(.69,.083,.012),.010)
    with local(p(0,1.817,.365),ry(math.radians(-5.0))):
        box('Guss',(0,0,0),(.785,.055,.17),.026,seg=3)
        box('AutomatSchild',(0,-.031,0),(.747,.017,.135),.013,seg=3)
        box('AutomatCreme',(0,-.042,0),(.725,.006,.117),.009,seg=2)
        for x in (-.332,.332):screw(x,0,.052,ang=x)
    for x in (-.24,0,.24):
        disk('Chrom',p(x,.833,.36),.086,.034,.010,32)
        disk('Schwarz',p(x,.855,.36),.077,.018,.004,32)
        cb('AutomatGold',(x,.727,.432),(.18,.065,.011),.008)
        cb('Schwarz',(x,.727,.439),(.166,.054,.009),.004)
    cb('AutomatDunkel',(0,.405,.326),(.45,.17,.050),.012)
    cb('Schwarz',(0,.423,.354),(.405,.095,.015),.013)
    cb('Guss',(0,.337,.407),(.48,.037,.24),.025)
    cb('Chrom',(0,.348,.511),(.48,.056,.031),.014)
    for x in (-.224,.224):cb('AutomatGold',(x,.365,.424),(.028,.089,.176),.013)
    cb('AutomatGold',(0,.476,.384),(.46,.036,.115),.014)
    cb('Guss',(0,.605,.316),(.55,.245,.028),.02)
    for x in (-.258,.258):cb('AutomatGold',(x,.605,.344),(.025,.227,.026),.009)
    for y in (.502,.708):cb('AutomatGold',(0,y,.344),(.53,.025,.026),.009)
    cb('AutomatDunkel',(0,.605,.322),(.48,.177,.012),.006)
    for x in (-.245,.245):
        for yy in (.52,.69):screw(x,yy,.357,ang=x)
    pearl('Chrom',(.306,.59,.351),.035)
    cb('Schwarz',(.306,.59,.363),(.008,.024,.004),.001)
    for x in (-.38,.38):
        for h,z in ((.22,.325),(.71,.34),(1.09,.411),(1.57,.428)):screw(x,h,z,rng.uniform(-1,1))
    cb('Guss',(.478,1.005,-.05),(.045,.17,.16),.030)
    disk('Chrom',p(.516,1.005,-.05),.072,.053,.012,28,ry(PI/2))
    for x,h,z in ((-.335,.50,.340),(.365,.29,.327),(-.37,.77,.415),(.37,.46,.334)):
        for j in range(3):
            ball('AutomatKaugummi' if j%2==0 else 'AutomatKaugummiAlt',p(x+rng.uniform(-.015,.015),h+rng.uniform(-.009,.009),z+.003),(.012+rng.random()*.013,.005,.010+rng.random()*.009),12,8,e=.83)
    for side in (-1,1):
        for j in range(32):
            x=side*rng.uniform(.31,.414); h=rng.uniform(.20,.69); z=.329-(max(0.,abs(x)-.335))*.58; length=rng.uniform(.009,.044)
            rod('AutomatSchramme' if j%4 else 'AutomatRiss',p(x,h,z+.006),p(x+side*length*.22,h+length,z+.006),rng.uniform(.001,.002),6)
        for j in range(18):
            h=rng.uniform(.85,1.56); z=rng.uniform(-.21,.26)
            rod('AutomatSchramme' if j%3 else 'AutomatRiss',p(side*.465,h,z),p(side*.465,h+rng.uniform(.01,.05),z+.009),.0012,6)
    for x,h,angle in ((-.316,.264,.14),(.324,.454,-.19),(-.323,.697,.07)):
        with local(p(x,h,.333),ry(angle)):
            badge('AutomatCreme',[(-.045,-.025),(.045,-.025),(.046,.025),(.018,.022),(.006,.031),(-.041,.029)],0.,.003)
            badge('AutomatSchild',[(-.033,-.006),(.031,-.006),(.029,.008),(-.033,.008)],-.003,.0015)
    w.finish('automat_kasse_kaputt')
if __name__=='__main__':build()
