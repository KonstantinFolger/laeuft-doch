"""Werkzeugbude und die drei Angebote aus dem Spiel, alle relativ zur Theke."""
from math import cos, sin, tau, pi

from werkstatt import (FARBEN, add, badge, ball, beam, box, curve, disk, finish, hoop,
                       local, loft, rod, rx, ry, rz, star, tube)
from schrift import schrift

FARBEN.update({
    "Latte_Honig": ("ae592d", .53, 0), "Latte_Nuss": ("713226", .67, 0),
    "Latte_Kakao": ("48222b", .66, 0), "Brett": ("82402b", .55, 0),
    "Zelt_Wein": ("c42145", .83, 0), "Zelt_Milch": ("ffe4ae", .78, 0),
    "Karton": ("d7975c", .86, 0), "Klebeband": ("8197a3", .44, .42),
    "Bonbon": ("13a397", .31, .12), "Papier": ("ffe2a5", .69, 0),
})


def schluessel(x, y, z, s, winkel, material="Chrom"):
    with local((x,y,z), ry(winkel)):
        with local(rotation=rx(pi/2)):
            hoop(material,(0,-.165*s,0),.04*s,.042*s,.017*s,12,6)
        box(material, (0,0,.0), (.052*s,.032*s,.30*s), .01*s)
        badge(material, [(s*u,s*v) for u,v in [
            (-.025,.10),(-.084,.15),(-.078,.225),(-.046,.253),(-.04,.18),
            (.036,.17),(.051,.237),(.081,.193),(.072,.129),(.026,.10)]],0,.036*s)


def haus():
    # Dunkler Rumpf, einzeln gefaste Bretter, Scharniere, verzinkte Schuhe.
    box("Benzin", (0,1.05,.15), (5.16,2.52,.27), .076)
    for x in (-2.47, 2.47):
        for y in (.16,2.17):
            box("Latte_Nuss",(x,y,1.47),(.19,.21,2.9),.022)
            box("Emaille",(x,y,.27),(.22,.24,.38),.025)
            for k in (.19,.35):
                disk("Stahl",(x,y-.128,k),.034,.022,.005,8,rx(pi/2))
        for j in range(10):
            box(("Latte_Honig","Brett","Latte_Nuss")[j%3],(x,1.19,.33+.255*j),
                (.085,2.08,.246),.014)
        beam("Latte_Honig",(x,.14,2.11),(x,-.83,2.61),.086,.092)
        box("Himbeere",(x,0,1.9),(.14,.135,1.67),.028)
        for k in range(7):
            ball("Licht_Honig",(x,-.08,1.23+k*.212),.045,8,5)
    for j in range(11):
        box(("Brett","Latte_Nuss","Latte_Kakao","Latte_Nuss")[j%4],
            (0,2.21,.177+.259*j),(5.0,.13,.255),.015)
    # Rahmen und Kassetten an der Vorderseite.
    box("Benzin",(0,.05,.57),(5.12,.35,.99),.048)
    for i in range(-1,2):
        x = i*1.63
        box("Messing",(x,-.131,.55),(1.57,.056,.78),.027)
        box("Himbeere",(x,-.17,.55),(1.505,.05,.71),.022)
        box("Kirsch",(x,-.2,.55),(1.41,.03,.62),.012)
        for s in (-1,1):
            star("Sahne",(x+s*.59,-.23,.54),.07,5,.46,.014)
        if i:
            for s in (-1,1):
                schluessel(x,-.247+s*.016,.548,1.27, s*.92,"Messing")
            disk("Chrom",(x,-.292,.548),.049,.026,.008,8,rx(pi/2))
    # Die Oberseite der Theke ist aus versiegeltem Holz.
    box("Latte_Kakao",(0,.05,1.04),(5.42,.97,.135),.041)
    for i in range(4):
        box("Latte_Honig" if i%2 else "Brett",(0,-.312+i*.24,1.113),
            (5.40,.237,.051),.015)
    box("Messing",(0,-.44,1.071),(5.28,.032,.046),.014)
    box("Licht_Eis",(0,-.14,.988),(4.94,.04,.019),.008)
    # Das Schild mit dem Kleingedruckten sitzt absichtlich schief.
    with local((0,-.26,.553),ry(-.094)):
        box("Papier",(0,0,0),(1.02,.024,.448),.009)
        for s in (-1,1):
            box("Klebeband",(s*.438,-.024,s*.176),(.235,.012,.07),.003,ry(.51))
    for k in range(-1,2):
        x = k*1.56
        box("Emaille",(x,-.457,.999),(1.30,.092,.35),.043)
        box("Sahne",(x,-.507,.994),(1.23,.027,.293),.012)
        for sx in (-1,1):
            disk("Guss",(x+sx*.553,-.526,.992),.024,.016,.005,8,rx(pi/2))
        box("Gummi",(x,.0,1.164),(1.1,.56,.05),.018)
        box("Messing",(x,0,1.195),(1.05,.54,.035),.016)


def markise():
    box("Latte_Kakao",(0,1.1,2.83),(5.53,2.8,.22),.045)
    for i in range(15):
        farbe = "Zelt_Wein" if i%2==0 else "Zelt_Milch"
        with local(((i-7)*.38,0,0)):
            box(farbe,(0,.64,2.865),(.38,3.54,.069),.014,rx(.123))
            falte = [(-.189,2.694),(.189,2.694),(.189,2.553)]
            falte += [(.188*cos(t*pi/10),2.553-.131*sin(t*pi/10)) for t in range(1,11)]
            badge(farbe,falte,-1.106,.054)
            tube("Sahne",[(x,-1.138,z+.01) for x,z in falte[2:]],.011,5)
            if i%2 == 0:
                rod("Guss",(0,-.97,2.38),(0,-.97,2.64),.034)
                ball("Licht_Honig",(0,-.97,2.362),(.062,.062,.083),10,6)
    box("Messing",(0,-1.132,2.675),(5.77,.061,.059),.022)
    for i in range(-1,2):
        box("Benzin",(i*1.56,.055,2.646),(1.27,.34,.12),.04)
        box("Licht_Milch",(i*1.56,.034,2.574),(1.1,.26,.055),.021)
    for s in (-1,1):
        box("Guss",(s*1.77,.05,3.12),(.086,.21,.65),.025)
    with local((0,-.32,3.429),rx(-.102)):
        umrandung = [(-2.44,-.42),(-2.72,-.16),(-2.72,.19),(-2.46,.414),
                     (-.95,.49),(-.72,.606),(.72,.606),(.95,.49),
                     (2.46,.414),(2.72,.19),(2.72,-.16),(2.44,-.42)]
        badge("Himbeere",umrandung,0,.245)
        innen = [(x*.977,z*.88) for x,z in umrandung]
        badge("Emaille",innen,-.129,.023)
        tube("Messing",[(x,-.135,z) for x,z in umrandung],.043,7,True,(0,-1,0))
        tube("Licht_Eis",[(x,-.168,z) for x,z in innen],.017,6,True,(0,-1,0))
        schrift("WERKZEUG",(0,-.191,0),3.83,.56,"Licht_Schrift","Kirsch",.055,.084)
        for s in (-1,1):
            schluessel(s*2.235,-.198,.011,1.38,s*.679,"Licht_Milch")
        for j in range(19):
            ball("Licht_Honig",((j-9)*.26,-.176,-.431),.033,8,4)
        for j in range(7):
            ball("Licht_Honig",((j-3)*.204,-.175,.565),.036,8,4)


def rolle(p, rotation):
    with local(p,rotation):
        hoop("Karton",(0,0,0),.081,.081,.013,24)
        for k in (-1,1):
            hoop("Karton",(0,0,k*.041),.08,.08,.011,24)
            hoop("Chrom",(0,0,k*.047),.129,.129,.034,24,8)
        n = 24
        punkte = [(r*cos(i*tau/n),r*sin(i*tau/n),z)
                  for r,z in [(.084,-.072),(.169,-.072),(.169,.072),(.084,.072)]
                  for i in range(n)]
        seiten = [(j*n+i,j*n+(i+1)%n, ((j+1)%4)*n+(i+1)%n, ((j+1)%4)*n+i)
                  for i in range(n) for j in range(4)]
        add("Klebeband",punkte,seiten)
        hoop("Stahl",(0,0,-.041),.169,.169,.0035,24,4)
        hoop("Stahl",(0,0,.031),.169,.169,.0035,24,4)


def tape():
    with local((-1.56,0,1.215)):
        for k in range(3):
            rolle((-.21,.02,.079+.148*k),rz(.08*k))
        rolle((.155,.0,.173),rz(-.23) @ rx(pi/2))
        box("Klebeband",(.31,.031,.159),(.297,.143,.013),.004,ry(.51))
        box("Safran",(.446,.031,.081),(.059,.16,.017),.006,ry(.51))


def turbo():
    with local((0,0,1.217)):
        for s in (-1,1):
            box("Gummi",(s*.228,0,.047),(.21,.41,.09),.017)
        box("Patentrot",(0,0,.228),(.70,.40,.34),.067,seg=3)
        for s in (-1,1):
            with local((.184*s,0,.39),ry(.5*s)):
                for k in range(5):
                    box("Stahl" if k%2==0 else "Guss",(0,0,.053*k),(.23,.36,.048),.018)
                box("Himbeere",(0,0,.249),(.247,.391,.099),.039)
                for k in (-1,1):
                    disk("Chrom",(0,.11*k,.319),.044,.068,.011,10)
            curve("Chrom",[(s*.28,.015,.42),(s*.41,.015,.40),(s*.43,.015,.67)],.041,8)
            disk("Schwarz",(s*.43,.015,.673),.029,.007,.002,10)
        disk("Guss",(0,-.209,.255),.196,.08,.017,24,rx(pi/2))
        hoop("Chrom",(0,-.253,.255),.17,.17,.016,24,8,rx(pi/2))
        for j in range(8):
            with local((0,-.259,.255),ry(j*pi/4)):
                box("Stahl",(0,0,.103),(.055,.014,.112),.006,ry(.32))
        disk("Safran",(0,-.28,.255),.068,.046,.006,10,rx(pi/2))
        box("Messing",(0,0,.545),(.163,.19,.1),.019)


def karre():
    with local((1.62,0,1.25),rz(.18)):
        for s in (-1,1):
            tube("Guss", [(-.36,.14*s,.139),(-.176,.14*s,.24),(.22,.14*s,.269),
                          (.35,.18*s,.304),(.49,.2*s,.318)], .024)
            tube("Stahl", [(.10,.148*s,.257),(.117,.16*s,.002),
                           (.222,.16*s,.002),(.245,.148*s,.272)], .019)
            rod("Patentrot",(.319,.178*s,.30),(.52,.20*s,.32),.036,10,.01)
        disk("Gummi",(-.36,0,.121),.152,.129,.032,20,rx(pi/2))
        for s in (-1,1):
            disk("Himbeere",(-.36,.059*s,.121),.092,.039,.012,16,rx(pi/2))
        rod("Chrom",(-.36,-.175,.121),(-.36,.175,.121),.031)
        # Gezogene Blechwanne mit sichtbarer Innenseite und Falz.
        ecken = [[(-.26,-.127,.245),(.165,-.127,.245),(.165,.127,.245),(-.26,.127,.245)],
                 [(-.577,-.234,.517),(.231,-.234,.45),(.231,.234,.45),(-.577,.234,.517)]]
        a,b = ecken
        for j in range(4):
            k = (j+1)%4
            add("Safran",[a[j],a[k],b[k],b[j]],[(0,1,2,3)])
        add("Himbeere",a,[(0,1,2,3)])
        tube("Messing",b,.019,7,True)


def werkbank():
    # Werkzeuge an der schattigen Rückwand.
    box("Benzin",(0,1.91,1.875),(4.36,.20,1.27),.047)
    box("Emaille",(0,1.798,1.875),(4.25,.04,1.155),.017)
    for k in range(7):
        x = -.938+.235*k
        s = 1.77-.148*k
        schluessel(x,1.70,2.214-.239*s,s,.18,"Stahl")
        rod("Messing",(x,1.766,2.244),(x,1.647,2.244),.019)
    box("Latte_Honig",(0,1.71,1.35),(4.61,.62,.129),.021)
    for k in range(4):
        hoop("Kirsch" if k%2 else "Patentrot",(1.57,1.738-.04*k,1.947),.252,.342,.038,20,6,rx(pi/2))
    rod("Messing",(1.57,1.784,2.266),(1.57,1.531,2.266),.028)
    tube("Guss",[(-2.,1.62,1.7),(-1.97,1.62,1.84),(-1.69,1.62,1.84),(-1.66,1.62,1.70)],.031)
    box("Himbeere",(-1.827,1.61,1.568),(.571,.372,.315),.041)
    box("Benzin",(-1.827,1.61,1.65),(.596,.387,.047),.016)
    box("Messing",(-1.827,1.41,1.63),(.097,.05,.106),.01)


def bauen():
    haus()
    markise()
    werkbank()
    tape()
    turbo()
    karre()
    finish("werkzeug")
