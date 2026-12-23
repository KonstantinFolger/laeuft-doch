"""Festschmuck für die Testaufnahme. Positionen relativ zum Drehwurm."""
from math import sin, cos
from werkstatt import V, add, ball, box, disk, finish, local, rod, rz, tube


def kette(anfang, ende, durchhang, anzahl, wimpel=False, groesse=1.):
    a, b = V(anfang), V(ende)

    def punkt(t):
        return a.lerp(b, t) - V((0,0,4*t*(1-t)*durchhang))

    tube("Gummi", [punkt(k/40) for k in range(41)], .018*groesse, 6)
    farben = ["Licht_Honig","Licht_Milch","Licht_Honig","Licht_Rot","Licht_Milch","Licht_Eis"]
    stoff = ["Himbeere","Safran","Emaille","Sahne"]
    for k in range(anzahl):
        t = (k+.5)/anzahl
        p = punkt(t)
        if wimpel and k%2 == 0:
            bogen = .36/anzahl
            spitze = p+V((.042,.05*sin(k*1.72),-.38*groesse))
            links, rechts = punkt(t-bogen),punkt(t+bogen)
            knick = (p+spitze)*.5+V((.0,-.076,0))
            add(stoff[(k//2)%4],[links,p,rechts,knick,spitze],
                [(0,3,1),(1,3,2),(2,3,4),(4,3,0)])
        else:
            disk("Guss",p+V((0,0,-.061*groesse)),.043*groesse,.122*groesse,.006,8)
            ball(farben[(k//2 if wimpel else k)%len(farben)],p+V((0,0,-.151*groesse)),
                 (.071*groesse,.071*groesse,.091*groesse),8,5)


def bauen():
    # Seitlich offene Einfassung des Karussells mit Leuchten am hinteren Rand.
    for j in range(13):
        a = (j-6)*.278
        with local(rotation=rz(a)):
            box("Guss",(0,6.34,.052),(.34,.32,.105),.027)
            disk("Benzin",(0,6.34,.623),.074,1.19,.017,12)
            disk("Messing",(0,6.34,1.15),.087,.098,.014,14)
            ball("Licht_Honig" if j%2 else "Licht_Eis",(0,6.34,1.246),.09,10,6)
            if j < 12:
                for z in (.26,.97):
                    rod("Stahl",(0,6.34,z),(-6.34*sin(.278),6.34*cos(.278),z),.034)
                for k in range(1,6):
                    f = k/6
                    x = -6.34*sin(.278)*f
                    y = 6.34+6.34*(cos(.278)-1)*f
                    rod("Guss",(x,y,.26),(x,y,.97),.019,7)
    # Der Lampenzug liegt hinter dem Dach. Keine Leitung läuft durch die Ketten.
    kette((-27,8,7.77),(29,8,7.33),3.58,78,False,1.00)
    kette((2.,-4.1,10.8),(15.,-7.5,6.6),2.25,28,True,1.03)
    finish("festlicht")
