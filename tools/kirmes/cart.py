"""Eigenes elektrisches Kirmes-Dienstcart, 2 Sitze und Ladepritsche.
blender -b --factory-startup --python-exit-code 1 -P tools/kirmes/cart.py
"""
from pathlib import Path
import sys
from math import pi
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'stiltest'))
import werkstatt as w
from werkstatt import box,disk,rod,hoop,ball,beam,rx,ry,rz,finish
w.start()
w.FARBEN.update({'Brett':('906b47',.8,0),'Latte_Nuss':('64412f',.84,0)})
# Fahrtrichtung +Y in Blender (= -Z in Godot).
box('Benzin',(0,0,.37),(1.60,3.10,.36),.12,seg=3)
box('Safran',(0,.79,.70),(1.56,1.18,.44),.15,seg=4)
box('Guss',(0,1.49,.47),(1.73,.19,.16),.055,seg=3)
box('Messing',(0,1.33,.75),(1.13,.09,.16),.038)
for side in (-1,1):
 for y in (-1.02,1.02):
  disk('Gummi',(side*.78,y,.35),.34,.24,.055,32,ry(pi/2))
  disk('Guss',(side*.93,y,.35),.20,.04,.025,24,ry(pi/2))
  disk('Chrom',(side*.96,y,.35),.085,.025,.014,16,ry(pi/2))
  for j in range(5):ball('Messing',(side*.978,y+(.08 if j%2==0 else -.08),.31+.02*j),.015,8,5)
  box('Safran',(side*.73,y,.69),(.18,.72,.10),.035,seg=3)
 for y in (-.43,.93):
  rod('Benzin',(side*.70,y,.55),(side*.70,y,1.98),.047,12,.006)
 box('Guss',(side*.75,-.90,.69),(.12,1.08,.38),.044)
 box('Messing',(side*.75,-.90,.89),(.12,1.08,.07),.022)
 ball('Licht_Milch',(side*.52,1.41,.80),.115,16,10)
 ball('Licht_Rot',(side*.60,-1.47,.65),.075,12,8)
# seats and steering
for x in (-.43,.43):
 box('Leder',(x,.16,.68),(.73,.65,.15),.085,seg=3)
 box('Leder',(x,-.15,1.10),(.72,.15,.65),.11,seg=3)
 box('Guss',(x,.17,.48),(.47,.47,.29),.052)
rod('Chrom',(-.40,.89,.73),(-.40,.62,1.12),.04,12)
hoop('Guss',(-.40,.60,1.14),.19,.19,.027,24,8,rx(pi/4))
box('Sahne',(0,.20,2.00),(1.86,1.94,.13),.07,seg=3)
# open cargo tray behind seats
box('Brett',(0,-.96,.68),(1.45,1.10,.12),.035)
for j in range(6):box('Latte_Nuss',(-.60+j*.24,-.96,.75),(.04,1.05,.025),.006)
box('Benzin',(0,-1.47,.87),(1.51,.12,.43),.055)
box('Himbeere',(0,-1.54,.87),(1.12,.025,.19),.018)
finish('dienstcart')
# Ersatzteilkiste mit verriegeltem Deckel, Griffen und gelben Warnstreifen.
box('Guss',(0,0,0),(.66,.44,.47),.065,seg=3)
box('Safran',(0,0,.24),(.68,.46,.075),.035,seg=3)
for x in (-.26,.26):
 box('Chrom',(x,-.235,.06),(.075,.04,.32),.012)
 box('Himbeere',(x,-.248,.17),(.11,.025,.07),.01)
for y in (-.17,.17):
 box('Benzin',(0,y,.285),(.34,.055,.055),.02)
box('Sahne',(0,-.235,-.04),(.28,.025,.095),.012)
finish('servicekiste')
