"""Reproduzierbare Map-2-Anordnung. Ausgangsgeometrie in park_basis.json.
Blender: park.py verwendet dieselben Verschiebungen; Laufzeitdaten: assets/park.json.
Die Position des Drehwurms und sein direkter Bedienplatz bleiben unverändert.
"""
from pathlib import Path
import json,copy,math
HERE=Path(__file__).resolve().parent
BASE=json.loads((HERE/'park_basis.json').read_text())
COASTER=(54,12,-65); HAUNT=(11,2,-87); WHEEL=(133,-2,22)
BOOTH_TARGETS=[(-30,0,20.5),(-31,0,4),(73,-2,8),(7,0,-36),(-57,0,22),(-65,0,20),(-67,2,-60),(29,12,-75),(80,12,-51)]
LAMP_TARGETS=[(-42,0,-18),(-32,0,-5),(-52,0,15),(-43,2,-66),(-12,0,-28),(12,0,-34),(35,12,-53),(70,12,-49),(65,-2,4),(51,-2,10),(10,0,-28)]
BOOTH_OFFSETS=[tuple(v[i]-(c['c'][i] if i!=1 else 0) for i in range(3)) for c,v in zip(BASE['colliders'][39:48],BOOTH_TARGETS)]
def add(v,o):return [round(float(a+b),5) for a,b in zip(v,o)]
def off(i):
 if i<=27:return COASTER
 if 28<=i<=38:
  p=BASE['colliders'][i]['c'];t=LAMP_TARGETS[i-28]
  return (t[0]-p[0],t[1],t[2]-p[2])
 if 39<=i<=47:return BOOTH_OFFSETS[i-39]
 if 54<=i<=59:return COASTER
 if i==63:return (9,12,-33)
 if i==64:return (-1,0,-33)
 if i==66:return (-32,0,-2)
 # Die Bank stand unter den Schaukeln am Zugangsring. Weiter nach außen,
 # damit Gast, Spieler und abgerissener Sitz dort nicht festklemmen.
 if i==67:return (-28.5,0,-5)
 if 60<=i<=62:return (9,0,-33)
 if 65<=i<=67:return (-22,0,-2)
 if 68<=i<=81:return HAUNT
 if 84<=i<=87 or i==89:return WHEEL
 if i in (90,91,92):return COASTER
 if i==93:return (6,0,-65)
 return (0,0,0)
def transform():
 d=copy.deepcopy(BASE)
 for i,c in enumerate(d['colliders']):
  o=off(i)
  for key in ('c','a','b'):
   if key in c:c[key]=add(c[key],o)
 # Outer fence: coordinate extents in meters. Entrance faces south.
 bounds=[-81,95,-94,27]; gate=[-52,-46]
 d['ground']=[-85,99,-98,31]
 d['play_bounds']=bounds
 d['colliders'][48].update(c=[(-81+gate[0])/2,2,27],s=[gate[0]+81,4,.3])
 d['colliders'][49].update(c=[sum(gate)/2,2,27],s=[6,4,.3])
 d['colliders'][50].update(c=[(gate[1]+95)/2,2,27],s=[95-gate[1],4,.3])
 d['colliders'][51].update(c=[95,2,-33.5],s=[.3,4,121])
 d['colliders'][52].update(c=[7,2,-94],s=[176,4,.3])
 d['colliders'][53].update(c=[-81,2,-33.5],s=[.3,4,121])
 d['gate']=[[gate[0],0,27],[gate[1],0,27]]
 d['wheel']=add(d['wheel'],WHEEL)
 d['caravan']=add(d['caravan'],off(94));d['van']=add(d['van'],off(93))
 d['haunt']=[BASE['haunt'][0]+HAUNT[0],BASE['haunt'][1]+HAUNT[0],BASE['haunt'][2]+HAUNT[2],BASE['haunt'][3]+HAUNT[2]]
 d['haunt_y']=HAUNT[1]
 for g in d['ghosts']:g['pos']=add(g['pos'],HAUNT)
 for g in d['haunt_lights']:g['pos']=add(g['pos'],HAUNT)
 d['p']=[add(p,COASTER) for p in d['p']]
 for s in d['supports']:
  for k in ('pos','top'):s[k]=add(s[k],COASTER)
  s['bolts']=[add(p,COASTER) for p in s['bolts']]
 d['tubes']=[add(p,COASTER) for p in d['tubes']]
 d['roof_sign']=add(d['roof_sign'],COASTER)
 d['desk']=add(d['desk'],COASTER);d['platform_h']+=COASTER[1]
 for i,item in enumerate(d['lamps']):
  item['pos']=add(item['pos'],off(i+28))
 for i,p in enumerate(d['neons']):
  d['neons'][i]=add(p,BOOTH_OFFSETS[i] if i<9 else HAUNT)
 for i,s in enumerate(d['signs']):
  o=BOOTH_OFFSETS[i] if i<9 else HAUNT if i==9 else off(93) if i==10 else off(94) if i==11 else (sum(gate)/2-11.8,0,0)
  for k in ('pos','counter'):
   if k in s:s[k]=add(s[k],o)
 d['map_version']=2
 d['depot']=[7,0,-32]
 d['station_bounds']=[46,62,-55.6,-49]
 return d
if __name__=='__main__':
 path=HERE.parents[1]/'assets/park.json'
 path.write_text(json.dumps(transform(),separators=(',',':'),ensure_ascii=False)+'\n')
 print('Parkdaten neu',path.name)
