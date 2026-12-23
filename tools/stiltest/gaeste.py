"""Drei eigens modellierte Standposen. Das Spiel-Skelett bleibt unangetastet."""
from math import cos, sin, pi
import werkstatt as w

from werkstatt import (V, FARBEN, badge, ball, box, curve, disk, finish, hoop,
                       joint, local, loft, rod, rx, ry, rz, star, tube)

FARBEN.update({
    "Auge": ("fff4d7", .34, 0), "Pupille": ("150f21", .25, 0),
    "Glanz": ("fffdf7", .12, 0, .60), "Iris": ("227577", .27, .04),
    "Mund": ("470f26", .68, 0), "Zunge": ("f75c68", .61, 0),
    "Haut_Rose": ("e7a47f", .58, 0), "Wange": ("db755f", .64, 0),
    "Flieder": ("ac9bb3", .68, 0), "Silberhaar": ("e9d8e2", .58, .02),
    "Locke": ("c9bbcf", .63, 0), "Brauengrau": ("57405b", .74, 0),
    "Wolle": ("778f50", .91, 0), "Strick": ("b3c05b", .91, 0),
    "Samt": ("713268", .90, 0), "Brombeere": ("42203c", .66, 0),
    "Bernstein": ("b55322", .44, .03), "Keder": ("f6ac51", .43,.19),
    "Brille": ("a41337", .27, .17), "Perle": ("ffdec0", .28, .17),
    "Haut_Braun": ("995134", .53, 0), "Kupfer": ("bc6242", .55, 0),
    "Kakao": ("351523", .66, 0), "Haar": ("201829", .75, .01),
    "Orange": ("ff6927", .81, 0), "Top": ("ffc634", .87, 0),
    "Frottee": ("fff1ce", .92, 0), "Sport": ("27254c", .8, 0),
    "Aqua": ("26cbb8", .79, 0), "Los": ("ff86a7", .74, 0),
    "Haut_Sonne": ("ffc59a", .58, 0), "Brand": ("ed6a4e", .6, 0),
    "Bart": ("8b3420", .81, 0), "Tolle": ("c65b25", .71, 0),
    "Aloha": ("16a598", .84, 0), "Meer": ("084b5a", .81, 0),
    "Blume": ("ffb836", .7, 0), "Leinen": ("cf9966", .92, 0),
    "Hose": ("935d42", .89, 0), "Sonne": ("ffaf23", .82, 0),
    "Kamera": ("252335", .38, .32), "Linse": ("1a3457", .14, .5),
    "Reflex": ("499ed3", .16, .15, .41),
})


def auge(x, y, z, breite, hoehe, blick, iris=.038, drehung=0.):
    """Iris und Lichtpunkt liegen auf der Wölbung des Auges."""
    with local((x,y,z), ry(drehung)):
        tiefe = breite*.65
        ball("Auge",(0,0,0),(breite,tiefe,hoehe),16,10)
        u,v = blick
        with local((u,-tiefe*(1-.38*((u/breite)**2+(v/hoehe)**2)),v)):
            ball("Iris",(0,0,0),(iris,.009,iris*1.10),14,7)
            ball("Pupille",(0,-.006,0),(iris*.72,.008,iris*.88),14,7)
            ball("Glanz",(-iris*.24,-.014,iris*.5),iris*.217,8,5)


def face_auge(side, x,y,z,breite,hoehe,blick,iris=.038,drehung=0.):
    n = "eye_" + side
    w.FACE_POINTS[n] = tuple(w.M @ V((x,y,z)))
    with joint(n):
        auge(x,y,z,breite,hoehe,blick,iris,drehung)


def face_mundpunkt(p):
    w.FACE_POINTS["mouth"] = tuple(w.M @ V(p))


def glied(mat, p, q, dicke, e=.94):
    a,b = V(p),V(q)
    richtung = (b-a).to_track_quat('Z','Y').to_matrix().to_4x4()
    ball(mat,(a+b)*.5,(dicke,dicke,(b-a).length*.5+dicke*.63),14,9,richtung,e)


def faust(mat, p, s, r=.077, rot=0.):
    with local(p,ry(rot)):
        ball(mat,(0,0,0),(r,r*.87,r*1.1),14,9,e=.83)
        for k in range(3):
            ball(mat,(s*(k-1)*r*.54,-r*.51,-.42*r),(r*.34,r*.56,r*.56),10,6)
        ball(mat,(-s*r*.72,-.52*r,.21*r),(.43*r,.63*r,.67*r),10,7,ry(-s*.41))


def schuh(p, s, farbe, sohle, gross=1.):
    with local(p,rz(s*.19)):
        k = gross
        box(sohle,(0,-.043*k,.033*k),(.184*k,.314*k,.064*k),.031*k,seg=3)
        ball(farbe,(0,-.053*k,.087*k),(.092*k,.154*k,.071*k),16,9,e=.75)
        ball(farbe,(0,.022*k,.126*k),(.089*k,.08*k,.077*k),14,8,e=.82)
        for i in range(2):
            box(sohle,(0,-.049*k-i*.039*k,(.157-i*.005)*k),
                (.122*k,.018*k,.019*k),.009*k,rx(.14))


def handtasche():
    with local((-.441,-.143,.56),ry(.134) @ rz(-.13)):
        # Steifes Bügelschloss, gekederte Klappe und Metallfüße.
        box("Brombeere",(0,0,-.005),(.426,.175,.28),.061,seg=3)
        box("Bernstein",(0,-.018,.006),(.40,.174,.259),.05,seg=3)
        box("Leder",(0,-.102,.045),(.382,.038,.158),.018)
        curve("Keder",[(-.185,-.124,.068),(-.17,-.124,.005),(0,-.124,-.031),
                       (.17,-.124,.005),(.185,-.124,.068)],.007,6)
        box("Messing",(0,-.137,-.01),(.091,.018,.062),.009)
        disk("Kirsch",(0,-.15,-.008),.018,.017,.003,10,rx(pi/2))
        box("Messing",(0,0,.139),(.365,.067,.033),.014)
        for s in (-1,1):
            ball("Messing",(.021*s,-.022,.17),.019,10,6)
            rod("Messing",(.132*s,0,.139),(.132*s,0,.183),.015)
            disk("Messing",(.139*s,0,-.148),.023,.018,.005,10)
        curve("Leder",[(-.132,0,.163),(-.111,0,.268),(-.06,0,.302),
                       (.066,0,.302),(.111,0,.268),(.132,0,.163)],.022)


def oma(rig=False):
    haut = "Haut_Rose"
    if rig:
        for s, suffix in [(-1, "r"), (1, "l")]:
            with joint("leg_" + suffix):
                glied(haut, (s*.115, 0, .74), (s*.115, .015, .43), .079)
            with joint("shin_" + suffix):
                glied(haut, (s*.115, .015, .43), (s*.115, 0, .13), .074)
                with local((s*.115,0,0)):
                    schuh((0,-.021,0),s,"Brombeere","Leder",.98)
                    disk("Strick",(0,0,.19),.078,.062,.015,16)
    else:
        for s in (-1,1):
            with local((s*.115,.014*s,0)):
                glied(haut,(0,0,.129),(0,.03,.485),.074)
                schuh((0,-.021,0),s,"Brombeere","Leder",.98)
                disk("Strick",(0,0,.19),.078,.062,.015,16)
    loft("Samt",[(.386,.295,.212),(.41,.309,.225),(.47,.308,.224),
                 (.63,.295,.226),(.76,.241,.198),(.87,.211,.17)],24,.91)
    hoop("Brombeere",(0,0,.407),.304,.219,.016,24,7)
    for i in range(-4,5):
        a = i*.34
        tube("Brombeere",[(u*sin(a),-v*cos(a),z) for u,v,z in
                           [(.31,.229,.408),(.311,.231,.49),(.281,.224,.69)]],.006,5)

    # Um die Schultern runde, leicht nach vorn geneigte Strickjacke.
    loft("Wolle",[(.66,.25,.21,0,0),(.68,.30,.23,0,0),(.76,.323,.245,0,-.01),
                  (.88,.30,.252,0,-.036),(.97,.275,.218,0,-.04),(1.058,.229,.18,0,-.041),
                  (1.102,.136,.14,0,-.05)],24)
    hoop("Strick",(0,0,.686),.301,.232,.021,24,7)
    curve("Strick",[(0,-.229,.688),(0,-.284,.838),(0,-.277,.918),(0,-.213,1.04)],.024)
    for z, y in [(.74,-.268),(.84,-.300),(.936,-.279)]:
        ball("Messing",(0,y-.012,z),(.028,.017,.028),12,7)
    if rig:
        for s, suffix in [(-1, "r"), (1, "l")]:
            with joint("arm_" + suffix):
                glied("Wolle",(s*.198,-.012,.98),(s*.337,-.012,.786),.101)
            with joint("forearm_" + suffix):
                glied("Wolle",(s*.337,-.012,.786),(s*.364,-.035,.565),.083)
                glied("Strick",(s*.36,-.033,.61),(s*.364,-.035,.565),.072)
                faust(haut,(s*.364,-.06,.536),s,.069,.12*s)
                if s < 0:
                    # Die Tasche folgt der Hand statt dem Rumpf; dieselbe Originalgeometrie.
                    with local((.030,.075,-.342)):
                        handtasche()
    else:
        for s in (-1,1):
            glied("Wolle",(.198*s,-.012,.98),(.337*s,-.012,.786),.101)
        glied("Wolle",(-.327,0,.789),(-.421,-.135,.865),.084)
        faust(haut,(-.394,-.173,.878),-1,.073,.32)
        handtasche()
        # Eine Hand hat schon den Zeigefinger erhoben.
        glied("Wolle",(.334,-.027,.79),(.344,-.212,.987),.081)
        glied("Strick",(.343,-.178,.937),(.342,-.21,.977),.072)
        faust(haut,(.346,-.231,1.020),1,.065,.12)
        glied(haut,(.378,-.228,1.046),(.403,-.225,1.17),.025)
        ball(haut,(.403,-.225,1.169),.025,10,6)
    disk(haut,(0,-.061,1.106),.102,.19,.021,16)
    for j in range(13):
        t = -1.32 + j*.22
        ball("Perle",(.213*sin(t),-.059-.19*cos(t),1.059-.082*cos(t)),.023,10,6)
    with joint("head"):
        with local((0,-.097,1.286),rz(.18) @ ry(-.07)):
            loft(haut,[(-.204,.071,.075,0,-.034),(-.173,.151,.146,0,-.017),
                       (-.121,.202,.171,0,-.01),(-.065,.233,.195),
                       (.035,.225,.188),(.127,.192,.172),(.185,.155,.14),
                       (.224,.079,.075)],24,.95)
            # Angesetzter Dutt, zurückgelegte Wellen, Perlenstecker.
            ball("Flieder",(0,.071,.10),(.275,.201,.217),20,12)
            ball("Locke",(-.064,.105,.281),(.177,.159,.149),18,10)
            for k in range(-2,3):
                ball("Silberhaar" if k%2 else "Locke",(-.069+.048*k,.068,.293-.011*k*k),
                     (.078,.135,.134-.011*k*k),14,8,ry(.18*k))
            for s in (-1,1):
                ball(haut,(s*.221,0,-.053),(.052,.05,.083),12,8)
                ball("Perle",(s*.246,-.046,-.108),.033,12,8)
                ball("Locke",(.20*s,.02,.074),(.085,.124,.141),14,9,ry(-s*.22))
                ball("Silberhaar",(.192*s,-.049,.135),(.085,.111,.12),16,9,ry(.44*s))
            for i in range(5):
                ball("Locke" if i==0 else "Silberhaar",(-.148+i*.074,-.105,.18+.024*(2-abs(i-2))),
                     (.091,.097,.079),16,8,ry(-.52+i*.21))
            for s in (-1,1):
                ball("Wange",(s*.151,-.145,-.073),(.057,.025,.039),14,8,rz(.48*s))
                face_auge("r" if s < 0 else "l", s*.102,-.165,.008,.077,.064,(.025,.002),.031)
                with local((s*.108,-.229,.01),ry(-s*.19)):
                    hoop("Brille",(0,0,0),.103,.079,.0165,22,8,rx(pi/2))
                    hoop("Messing",(0,-.006,0),.092,.069,.0044,22,6,rx(pi/2))
                    badge("Brille",[(s*.057,.058),(s*.127,.099),(s*.105,.003),(s*.076,.003)],0,.032)
                    ball("Messing",(s*.101,-.019,.063),.010,8,5)
                curve("Brille",[(s*.217,-.227,.047),(s*.244,-.137,.034),(s*.238,-.016,.005)],.012)
                # Ein ungleiches Brauenpaar für den Seitenblick.
                curve("Brauengrau",[(s*.032,-.208,.099),(s*.109,-.197,.113+.023*s),
                                     (s*.174,-.154,.114+.018*s)],.017)
            curve("Messing",[(-.024,-.23,.019),(0,-.249,.03),(.024,-.23,.019)],.009)
            ball("Wange",(0,-.213,-.047),(.049,.056,.042),16,9)
            face_mundpunkt((0,-.188,-.127))
            with joint("mouth"):
                if rig:
                    ball("Mund",(0,-.191,-.127),(.066,.024,.044),18,10)
                    ball("Zunge",(0,-.214,-.147),(.037,.010,.015),12,7)
                else:
                    curve("Brombeere",[(-.06,-.177,-.141),(-.02,-.188,-.118),
                                      (.019,-.189,-.119),(.06,-.177,-.132)],.011,9)
                    ball("Wange",(0,-.182,-.144),(.035,.013,.012),12,6)
    if not rig:
        finish("oma")


def kraft(rig=False):
    haut = "Haut_Braun"
    for s in (-1,1):
        suffix = "r" if s < 0 else "l"
        # Schwerer Oberkörper, auffällig dürre Unterschenkel.
        with joint("leg_" + suffix):
            glied(haut,(s*.149,0,.776),(s*.215,-.04,.498),.117)
        with joint("shin_" + suffix):
            glied(haut,(s*.215,-.04,.544),(s*.246,.001,.198),.083)
            glied("Frottee",(s*.228,-.013,.332),(s*.24,.01,.14),.082)
            for k in range(2):
                disk("Himbeere",(s*.231,-.016,.31+.037*k),.086,.017,.005,16)
            schuh((s*.245,0,.0),s,"Frottee","Sport",1.20)
            box("Himbeere",(s*.25,.008,.163),(.201,.09,.019),.008,rz(s*.19))
        with joint("leg_" + suffix):
            with local((s*.166,.006,.743),ry(-s*.129)):
                loft("Sport",[(-.128,.155,.184),(-.097,.16,.19),(.084,.157,.194),
                              (.162,.128,.16)],16,.85)
                hoop("Aqua",(0,0,-.093),.162,.19,.015,18,6)
                box("Frottee",(.149*s,-.042,.016),(.027,.058,.195),.011)
    loft("Sport",[(.732,.304,.194),(.826,.318,.211),(.969,.255,.17)],20,.82)
    hoop("Himbeere",(0,0,.886),.269,.197,.028,24)
    loft("Top",[(.89,.267,.194),(.927,.279,.205),(1.016,.258,.184),
                (1.187,.289,.20),(1.33,.399,.251),(1.486,.425,.24),
                (1.574,.363,.202),(1.643,.259,.166)],24,.84)
    hoop("Orange",(0,0,.934),.279,.207,.019,24,7)
    for s in (-1,1):
        suffix = "r" if s < 0 else "l"
        with joint("arm_" + suffix):
            ball(haut,(s*.183,.013,1.598),(.274,.166,.146),16,9,ry(.37*s))
            ball(haut,(s*.403,.007,1.465),(.185,.189,.20),18,11,ry(-.42*s))
            glied(haut,(s*.427,.009,1.441),(s*.542,-.084,1.189),.139)
            ball(haut,(s*.512,-.092,1.324),(.152,.164,.188),16,10,ry(-.25*s))
            curve("Orange",[(s*.40,-.091,1.293),(s*.368,-.146,1.48),
                            (s*.298,-.139,1.63),(s*.274,-.055,1.68)],.025)
    # Paspel und gestickter Blitz.
    ball(haut,(0,-.093,1.593),(.233,.133,.16),20,11)
    curve("Orange",[(-.269,-.109,1.651),(-.161,-.215,1.532),(0,-.246,1.50),
                    (.161,-.215,1.532),(.269,-.109,1.651)],.023,8)
    badge("Kirsch",[(-.001,1.424),(.109,1.424),(.016,1.316),(.093,1.315),
                    (-.103,1.126),(-.042,1.268),(-.116,1.268)],-.256,.018)
    # Die gekrümmte Faust neben der Hüfte.
    with joint("forearm_r"):
        glied(haut,(-.548,-.077,1.216),(-.462,-.236,.90),.113)
        with local((-.475,-.205,.95),ry(-.246) @ rx(-.472)):
            disk("Frottee",(0,0,0),.115,.137,.025,18)
            disk("Himbeere",(0,0,0),.117,.035,.005,18)
        faust(haut,(-.438,-.261,.822),-1,.109,-.13)
    # Nur eine einzige, sehr kleine Fahrkarte.
    with joint("forearm_l"):
        glied(haut,(.538,-.088,1.207),(.442,-.318,1.418),.114)
        with local((.463,-.303,1.389),ry(-.36) @ rx(.76)):
            disk("Frottee",(0,0,0),.122,.141,.02,16)
            disk("Himbeere",(0,0,0),.124,.033,.005,16)
        faust(haut,(.402,-.365,1.49),1,.099,-.22)
        with local((.344,-.448,1.594),ry(.244) @ rz(-.15)):
            box("Los",(0,0,0),(.178,.012,.102),.006)
            for x in (-.06,.06):
                for i in range(-2,3):
                    box("Kirsch",(x,-.007,.019*i),(.004,.003,.01),.001)
            star("Kirsch",(0,-.009,0),.038,5,.50,.002)
        glied(haut,(.45,-.427,1.5),(.38,-.456,1.569),.033)
        glied(haut,(.331,-.42,1.497),(.32,-.464,1.559),.037)
    # Den Blick zur Oma gezogen, die Zähne vorsorglich zusammengebissen.
    disk(haut,(0,0,1.706),.184,.285,.054,20)
    with joint("head"):
        with local((-.013,-.064,1.918),rz(-.198) @ ry(-.07)):
            loft(haut,[(-.246,.166,.157,0,-.034),(-.223,.232,.198,0,-.027),
                       (-.123,.246,.191,0,-.014),(-.016,.213,.18),(.083,.216,.188),
                       (.184,.182,.139),(.229,.122,.103)],22,.65)
            for s in (-1,1):
                ball(haut,(s*.222,-.003,-.04),(.066,.055,.091),14,8)
                ball("Kakao",(s*.245,-.044,-.026),(.026,.017,.043),12,7)
                face_auge("r" if s < 0 else "l", .093*s,-.171,.005,.087,.085,(-.029,-.021),.031)
                curve("Haar",[(s*.02,-.212,.118),(s*.091,-.219,.109+.008*s),
                              (s*.185,-.171,.072)],.026,9)
                # Koteletten und Bartschatten.
                ball("Haar",(s*.206,.036,.047),(.031,.077,.139),12,7)
                for i in range(3):
                    x = (.139+.024*i)*s
                    y = -.214+.009*i
                    rod("Kakao",(x,y,-.185+.017*i),(x+s*.008,y,-.167+.017*i),.004,6)
            ball("Kupfer",(0,-.212,-.068),(.06,.046,.039),14,8)
            face_mundpunkt((0,-.220,-.138))
            with joint("mouth"):
                box("Mund",(0,-.220,-.138),(.231,.036,.095),.016,seg=3)
                box("Auge",(0,-.241,-.135),(.195,.019,.062),.009,seg=3)
                box("Kupfer",(0,-.252,-.136),(.186,.004,.006),.002)
                for i in (-2,-1,1,2):
                    box("Wange",(i*.038,-.252,-.135),(.003,.004,.056),.001)
            ball("Haar",(0,-.195,-.224),(.078,.039,.037),14,8,e=.72)
            ball("Haar",(0,.013,.157),(.223,.201,.124),18,9,e=.80)
            for j in range(7):
                x = -.16+j*.05
                ball("Haar",(x,-.078,.218+.033*cos(j*.8)),(.072,.108,.073),12,7,ry(-.3))
            with local((0,0,.155),ry(.049)):
                loft("Frottee",[(-.046,.224,.196),(-.034,.23,.201),
                               (.023,.228,.201),(.043,.221,.196)],24,.75)
                loft("Himbeere",[(-.019,.232,.204),(.009,.232,.204)],24,.75)
            # Ein einzelner Schweißtropfen.
            ball("Reflex",(.192,-.156,-.051),(.016,.012,.025),10,7)
    if not rig:
        finish("kraft")


def kamera():
    # Klassische Kompaktkamera mit Handgriff, Sucher und drei Linsenringen.
    with local((0,-.335,1.032),ry(-.094) @ rx(.04)):
        box("Kamera",(0,0,0),(.378,.142,.222),.028,seg=3)
        box("Stahl",(0,0,.083),(.388,.145,.065),.018)
        box("Gummi",(-.143,-.06,-.016),(.091,.086,.173),.026)
        box("Chrom",(.013,-.009,.12),(.134,.101,.07),.016)
        box("Linse",(.013,-.066,.12),(.091,.031,.047),.012)
        box("Glanz",(.133,-.077,.083),(.081,.019,.036),.005)
        disk("Patentrot",(-.135,-.013,.129),.036,.025,.006,12)
        for z,r,m in [(.082,.107,"Stahl"),(.111,.096,"Gummi"),(.14,.099,"Kamera"),
                      (.155,.087,"Chrom"),(.173,.072,"Linse")]:
            disk(m,(.019,-z,-.01),r,.038,.007,24,rx(pi/2))
        hoop("Aqua",(.019,-.194,-.01),.059,.059,.004,20,6,rx(pi/2))
        ball("Pupille",(.019,-.192,-.01),(.052,.018,.052),16,9)
        ball("Reflex",(-.002,-.207,.018),(.021,.007,.012),12,7,ry(-.56))
        ball("Glanz",(.051,-.207,-.028),.008,8,6)


def tourist(rig=False):
    haut = "Haut_Sonne"
    for s in (-1,1):
        suffix = "r" if s < 0 else "l"
        with local((s*.139,s*.052,0),rz(.18*s)):
            with joint("shin_" + suffix):
                glied(haut,(0,0,.698),(0,-.022,.266),.064)
                ball("Brand",(0,-.049,.498),(.069,.048,.077),12,8)
                disk("Frottee",(0,0,.215),.07,.248,.021,16)
                for k in range(2):
                    disk("Meer" if k else "Himbeere",(0,0,.28+.032*k),.075,.018,.004,14)
                box("Leder",(0,-.067,.031),(.168,.301,.061),.029,seg=3)
                ball("Frottee",(0,-.066,.082),(.079,.141,.064),14,8,e=.76)
                for k in range(2):
                    box("Bernstein",(0,-.138+.102*k,.113),(.171,.056,.069),.02)
                box("Messing",(s*.074,-.134,.136),(.041,.032,.031),.005)
            with joint("leg_" + suffix):
                loft("Leinen",[(.558,.126,.159),(.582,.138,.169),
                              (.768,.132,.178),(.843,.112,.127)],18,.79)
                box("Hose",(.096*s,-.091,.663),(.072,.148,.157),.018)
                box("Karton",(.104*s,-.101,.714),(.076,.144,.069),.014)
    loft("Hose",[(.711,.245,.179),(.837,.283,.204),(.917,.248,.173)],18,.76)
    # Der Bauch schiebt den Saum nach vorn.
    loft("Aloha",[(.748,.245,.194,0,-.008),(.786,.292,.219,0,-.048),
                  (.875,.304,.241,0,-.071),(.996,.289,.227,0,-.065),
                  (1.182,.246,.191,0,-.044),(1.282,.249,.157,0,-.031),
                  (1.354,.193,.139),(1.406,.13,.106)],24)
    curve("Meer",[(0,-.208,.744),(0,-.308,.877),(0,-.277,1.055),
                  (0,-.23,1.201),(0,-.177,1.32)],.018)
    for z, y in [(.816,-.302),(.904,-.327),(1.193,-.247)]:
        ball("Sahne",(0,y,z),(.014,.007,.014),10,6)
    disk(haut,(0,-.014,1.395),.111,.241,.021,16)
    for s in (-1,1):
        suffix = "r" if s < 0 else "l"
        with joint("arm_" + suffix):
            glied("Aloha",(s*.216,-.009,1.251),(s*.307,-.023,1.097),.098)
            glied("Meer",(s*.301,-.027,1.085),(s*.317,-.035,1.053),.088)
        with joint("forearm_" + suffix):
            glied(haut,(s*.308,-.03,1.074),(s*.325,-.139,.908),.072)
            glied(haut,(s*.317,-.135,.907),(s*.199,-.322,1.026),.066)
            faust(haut,(s*.184,-.357,1.019),s,.069,.28*s)
            glied(haut,(s*.181,-.406,1.015),(s*.136,-.414,1.063),.022)
            if s == -1:
                glied(haut,(-.214,-.366,1.05),(-.137,-.349,1.164),.025)
        curve("Leder",[(s*.128,0,1.43),(s*.18,-.147,1.322),
                       (s*.154,-.253,1.218),(s*.146,-.326,1.096)],.024,7)
        badge("Meer",[(s*.073,1.399),(s*.218,1.294),(s*.161,1.196),
                       (s*.082,1.29),(s*.012,1.232)],-.206,.031)
    with joint("forearm_r"):
        kamera()

    # Vom Sonnenbrand blieben unter der Hutkrempe zwei helle Augen.
    with joint("head"):
        with local((.022,-.067,1.598),ry(.077) @ rz(-.08)):
            loft(haut,[(-.223,.071,.085,0,-.028),(-.183,.149,.153),
                      (-.099,.19,.177),(.07,.184,.174),(.197,.154,.156),
                      (.241,.085,.097)],22,.88)
            ball("Bart",(0,.099,.024),(.213,.147,.206),18,10)
            for s in (-1,1):
                ball("Brand",(s*.176,-.008,-.064),(.057,.048,.083),14,8)
                ball("Tolle",(s*.177,.02,.025),(.045,.073,.105),12,8)
                ball("Brand",(s*.126,-.138,-.036),(.051,.023,.042),12,8,rz(s*.47))
                for j in range(3):
                    ball("Bart",(s*(.113+.014*j),-.167+.003*j,-.036+.013*(j%2)),.005,7,4)
            # Zähne über der Zunge, unter einem mächtigen Schnauzer.
            face_mundpunkt((0,-.16,-.130))
            with joint("mouth"):
                ball("Mund",(0,-.16,-.130),(.106,.021,.076),18,10)
                ball("Zunge",(0,-.177,-.168),(.059,.013,.024),14,7)
            for s in (-1,1):
                box("Auge",(s*.024,-.183,-.128),(.044,.018,.049),.008)
                face_auge("r" if s < 0 else "l", .081*s,-.164,.036,.073,.087,(.011,-.006),.034)
                curve("Bart",[(s*.027,-.175,.141),(s*.08,-.185,.161-.014*s),
                              (s*.149,-.139,.134)],.016,8)
                ball("Bart",(s*.063,-.192,-.078),(.091,.041,.045),16,9,ry(.236*s))
                ball("Tolle",(s*.114,-.171,-.088),(.041,.026,.023),10,6,ry(.32*s))
            ball("Brand",(0,-.232,-.026),(.067,.093,.058),16,10)
            with local((0,.015,.201),ry(-.13) @ rx(-.092)):
                loft("Sonne",[(-.068,.342,.308),(-.052,.352,.317),
                             (-.014,.303,.276),(.055,.218,.193),
                             (.173,.193,.171),(.196,.164,.148)],24,.91)
                hoop("Leinen",(0,0,-.059),.351,.313,.008,26,6)
                loft("Meer",[(.046,.23,.205),(.097,.215,.193)],24,.9)
                ball("Himbeere",(.114,-.179,.092),(.044,.021,.045),12,8)
                star("Sahne",(.114,-.199,.091),.031,5,.45,.006)
    if not rig:
        finish("tourist")


def bauen():
    oma()
    kraft()
    tourist()
