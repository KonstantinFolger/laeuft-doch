"""Drehwurm. Mittelmast, Drehkranz und ein Hängesitz mit eigenem Aufhängepunkt."""
from math import cos, sin, tau, pi

from werkstatt import (add, badge, ball, beam, box, disk, finish, hoop,
                       lathe, local, rod, rx, ry, rz, star, tube)
from schrift import schrift
import werkstatt as w


def birne(p, farbe="Licht_Honig", r=.055):
    ball(farbe, p, r, 8, 4)


def mast():
    # Getreppter Sockel. Die Rostfahnen sitzen ausschließlich an den Ankern.
    lathe("Gummi", [(0,2.38),(.07,2.45),(.16,2.45),(.19,2.42)], 64)
    lathe("Kirsch", [(.14,2.41),(.2,2.45),(.37,2.40),(.41,2.32)], 64)
    disk("Guss", (0,0,.4), 2.35, .10, .032, 64)
    hoop("Messing", (0,0,.37), 2.401, 2.401, .025, 64)
    hoop("Licht_Honig", (0,0,.22), 2.435, 2.435, .014, 64, 5)
    lathe("Emaille", [(.43,1.21),(.49,1.21),(.58,1.1),(1.2,.71),(1.3,.68)], 40)
    for k in range(24):
        with local(rotation=rz(k*tau/24)):
            box("Safran", (0,-2.445,.29), (.23,.022,.10), .008, ry(-.32))
            if k % 3:
                continue
            box("Guss", (0,-1.68,.495), (.36,.68,.09), .035)
            beam("Himbeere", (0,-1.83,.54), (0,-.565,1.88), .17, .18, .023)
            beam("Messing", (0,-1.85,.64), (0,-.595,1.98), .048, .05)
            for x in (-.11, .11):
                if k in (3, 12, 21):
                    disk("Oxid", (x,-1.895,.545), .073, .008, .002, 9)
                disk("Stahl", (x,-1.88,.568), .047, .055, .004, 6, smooth=False)

    lathe("Emaille", [(1.15,.62),(1.5,.65),(2.15,.55),(4.5,.55),
                      (5.1,.68),(5.5,.91),(6.1,1.1),(6.6,1.1)], 48)
    for k in range(12):
        with local(rotation=rz(k * tau/12)):
            path = []
            for j in range(14):
                a = 1.65*j/13
                path.append((.558*sin(a), -.558*cos(a), 2.12 + 2.52*j/13))
            tube("Messing" if k % 2 else "Licht_Eis", path, .019 if k%2 else .012, 6)
    for z, r, width in [(1.28,.70,.2),(1.78,.65,.14),(2.06,.62,.18),
                        (4.62,.65,.23),(4.95,.72,.15),(5.38,.96,.2),
                        (5.9,1.18,.24),(6.47,1.22,.16)]:
        disk("Kirsch", (0,0,z), r, width, .03, 40)
        for s in (-1, 1):
            hoop("Messing", (0,0,z+s*width*.42), r-.015,r-.015,.028,40)
    for k in range(12):
        with local(rotation=rz(k*tau/12)):
            with local((0,-.742,5.13), rx(.37)):
                star("Safran",(0,-.06,0), .13)
            for j in range(3):
                birne((.22*(j-1),-1.176,5.92), "Licht_Milch", .044)
    finish("mast")


def dachfeld(winkel, farbe):
    # Leicht durchhängende Stoffsegmente mit radialen Nähten.
    n = 5
    rippe = [(5.00,7.36),(4.7,7.53),(3.8,7.72),(2.3,7.98),
             (1.35,8.29),(.69,8.61),(.27,8.73)]
    verts, faces = [], []
    for k,(r,z) in enumerate(rippe):
        for j in range(n+1):
            a = (j/n-.5)*winkel
            verts.append((r*sin(a),-r*cos(a),z-.055*sin(pi*j/n)*min(1,r)))
            if k and j:
                i = len(verts)-1
                faces.append((i-n-2, i-n-1, i, i-1))
    add(farbe, verts, faces)
    a = -.5*winkel
    tube("Messing", [(r*sin(a),-r*cos(a),z+.006) for r,z in rippe], .028, 6)
    for r,z in rippe[1:-1]:
        birne((r*sin(a),-r*cos(a),z+.037),"Licht_Honig",.04)


def kranz():
    lathe("Benzin", [(6.47,4.87),(6.54,5.01),(7.32,5.01),(7.4,4.91)], 72)
    # Sichtbare Unterseite mit Schattenfugen, Speichen und Bolzen.
    disk("Sahne", (0,0,6.456), 4.77, .05, .02, 72)
    for r, z, s, mat in [(4.97,6.50,.085,"Messing"),(5.04,6.60,.045,"Himbeere"),
                         (5.03,7.38,.07,"Messing"),(5.09,7.34,.021,"Licht_Eis"),
                         (4.74,6.41,.044,"Licht_Honig"),(4.21,6.38,.075,"Guss"),
                         (3.4,6.407,.045,"Himbeere"),(2.28,6.42,.065,"Messing"),
                         (1.55,6.38,.045,"Licht_Milch")]:
        hoop(mat, (0,0,z),r,r,s,72,8)
    for k in range(24):
        with local(rotation=rz(k*tau/24)):
            dachfeld(tau/24, "Himbeere" if k%2 else "Sahne")
            box("Emaille", (0,-2.98,6.396), (.115,3.8,.112), .026)
            box("Messing", (0,-2.99,6.329), (.055,3.57,.026), .01)
            for j in range(5):
                birne((0,-1.65-j*.60,6.30),"Licht_Milch" if j%2 else "Licht_Honig",.06)
            if k%2 == 0:
                box("Stahl",(0,-4.2,6.313),(.31,.97,.135),.04)
                for off in (-.36,.36):
                    box("Guss",(0,-4.2+off,6.23),(.22,.105,.15),.026)
                    rod("Chrom",(-.13,-4.2+off,6.185),(.13,-4.2+off,6.185),.038)

            # Jede Front hat ein konvexes Emailschild, eine Raute und ein Bord.
            with local((0,-5.015,6.94)):
                linie = [(-.656,.395),(.656,.395),(.656,-.30),
                         (.51,-.34),(.31,-.50),(0,-.58),(-.31,-.5),(-.51,-.34),(-.656,-.3)]
                badge("Kirsch" if k%2 else "Emaille", linie, 0, .138)
                tube("Messing", [(x,-.078,z) for x,z in linie], .035, 6, True, (0,-1,0))
                badge("Safran", [(0,.325),(.47,.025),(0,-.37),(-.47,.025)],-.087,.02)
                badge("Himbeere" if k%2==0 else "Benzin",
                      [(0,.246),(.368,.019),(0,-.26),(-.368,.019)],-.103,.02)
                star("Licht_Schrift",(0,-.13,0),.18,5,.50)
                for side in (-1,1):
                    for j in range(3):
                        birne((side*.55,-.118,-.13+.176*j),"Licht_Milch",.046)
                for x,z in linie[3:8]:
                    birne((x,-.105,z),"Licht_Honig",.064)
            for j in range(4):
                birne((-.49+j*.327,-5.101,7.43),"Licht_Milch",.057)

    lathe("Messing", [(8.56,.36),(8.64,.52),(8.76,.50),(8.85,.28),(9.05,.12)], 28)
    ball("Himbeere", (0,0,9.12), .22)
    with local((0,0,9.68), rz(.24)):
        star("Messing",(0,0,0),.525,5,.52,.112)
        star("Licht_Schrift",(0,-.067,0),.405,5,.52)
        star("Licht_Schrift",(0,.067,0),.405,5,.52)
    # Die aufgesetzte Reklame zeigt in Richtung der Schlange.
    with local((0,0,0), rz(.27)):
        for s in (-1,1):
            beam("Guss",(s*2.35,-4.4,6.94),(s*2.35,-5.13,7.26),.12,.11)
        with local((0,-5.29,7.09), rx(-.17)):
            platte = [(-2.70,-.47),(-3.17,.03),(-2.77,.57),(-1.4,.74),(0,.80),
                      (1.4,.74),(2.77,.57),(3.17,.03),(2.70,-.47),(1.24,-.34),(0,-.30),(-1.24,-.34)]
            badge("Himbeere", platte, 0, .17)
            tube("Messing", [(x,-.098,z) for x,z in platte],.069,8,True,(0,-1,0))
            tube("Licht_Honig", [(x,-.16,z) for x,z in platte],.022,6,True,(0,-1,0))
            schrift("DREHWURM", (0,-.152,.02), 5.14, .67, "Licht_Schrift", "Kirsch", .20)
            for sign in (-1,1):
                star("Licht_Milch",(2.83*sign,-.129,.04),.128)
    finish("kranz")


def sitz(spiel=False):
    # Ursprung ist das Kettengelenk, unten sitzt der Bügel auf zwei Lagerbolzen.
    for sign in (-1, 1):
        x = sign*.36
        for j in range(43):
            hoop("Stahl" if j % 2 else "Chrom", (x,0,-.06-.098*j),
                 .037,.064,.0125,10,5,rz((j % 2)*pi/2 + .20) @ rx(pi/2))
        rod("Guss",(x,0,-4.10),(x,0,-4.23),.034)
        for y in (-.26,.23):
            rod("Chrom", (x,0,-4.19),(x,y,-4.64),.022,8)
        disk("Messing",(x,0,-4.20),.067,.056,.009,14,ry(pi/2))
        disk("Guss",(x+sign*.032,0,-4.2),.034,.021,.005,6,ry(pi/2),False)
        box("Stahl", (x,0,-4.68),(.07,.59,.09),.033)
        rod("Guss", (x,.235,-4.68),(x,.235,-4.15),.025)
    with local((0,.24,-4.35),rx(-.09)):
        box("Safran",(0,0,0),(.71,.127,.66),.059,seg=3)
        box("Leder",(0,-.078,.015),(.598,.088,.465),.04,seg=3)
        box("Sahne",(0,.068,.018),(.478,.029,.328),.014)
        for x in (-.296,.296):
            for z in (-.224,.23):
                disk("Chrom",(x,.069,z),.023,.014,.004,8,rx(pi/2))
    box("Safran",(0,-.011,-4.746),(.74,.65,.14),.064,seg=3)
    box("Leder",(0,-.045,-4.656),(.64,.53,.105),.047,seg=3)
    if not spiel:
        tube("Chrom", [(-.36,-.24,-4.69),(-.36,-.34,-4.39),(-.3,-.37,-4.32),
                       (.30,-.37,-4.32),(.36,-.34,-4.39),(.36,-.24,-4.69)],.027,10)
        rod("Patentrot",(-.275,-.37,-4.32),(.275,-.37,-4.32),.044,14,.01)
        for x in (-.31,.31):
            birne((x,-.33,-4.745),"Licht_Rot",.034)
        finish("sitz")
        return
    # Der Spiel-Anker bleibt exakt auf hub.y - 0.05, unten bleibt seat_pos -5.10.
    # Die Testszene hatte kürzere Ketten: nur das Unterteil versetzen und die Kette strecken.
    w.VERTS[:] = [(x,y,z*1.0885 if z>-4.0 else z-.354) for x,y,z in w.VERTS]
    finish("spiel_sitz")
    # Separater, beweglicher Sicherheitsbügel mit Drehpunkt an den Lagerbolzen.
    with local((0,.24,4.69)):
        tube("Chrom", [(-.36,-.24,-4.69),(-.36,-.34,-4.39),(-.3,-.37,-4.32),
                       (.30,-.37,-4.32),(.36,-.34,-4.39),(.36,-.24,-4.69)],.027,10)
        rod("Patentrot",(-.275,-.37,-4.32),(.275,-.37,-4.32),.044,14,.01)
    finish("spiel_buegel")
    for sign in (-1,1):
        x=sign*.36
        for j in range(7 + (1 if sign == 1 else 0)):
            hoop("Stahl" if j%2 else "Chrom",(x,0,-.055-.10*j),.037,.064,.0125,10,5,rz((j%2)*pi/2+.2) @ rx(pi/2))
        rod("Guss",(x,0,-.69),(x+sign*.055,.045,-.80),.022,8)
    finish("ketten_rest")
    for sign in (-1,1):
        for j in range(5):
            with local((sign*.36,0,-4.56+j*.043),rx(.13*sign)):
                box("Stahl",(0,0,0),(.17,.145,.05),.018,seg=3)
                box("Gummi",(0,-.076,0),(.135,.005,.006),.002)
    finish("sitz_tape")



def bauen():
    mast()
    kranz()
    sitz()


def spielbauen():
    sitz(spiel=True)
