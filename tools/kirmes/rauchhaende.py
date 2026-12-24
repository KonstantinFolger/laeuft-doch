"""Zwei eigene Griffposen, Ursprung jeweils direkt im gehaltenen Gegenstand.
blender -b --factory-startup --python-exit-code 1 -P tools/kirmes/rauchhaende.py
"""
from pathlib import Path
import sys
ROOT=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(ROOT/'tools/stiltest'))
import werkstatt as w
w.AUSGABE=ROOT/'assets/models/kirmes'
w.FARBEN.update({'Handhaut':('bc7750',.72,0),'Nagel':('bc8b73',.83,0),'Aermel':('303548',.86,0),'Buendchen':('292c36',.86,0)})
# Coordinates are Godot x, y (up), z (back); convert to Blender.
def cv(p):return (p[0],-p[2],p[1])
def ball(m,p,r):w.ball(m,cv(p),(r[0],r[2],r[1]),18,12,e=.88)
def finger(points,r):
    w.curve('Handhaut',[cv(p) for p in points],r,12,5)
    ball('Handhaut',points[-1],(r,r,r))
def sleeve(palm):
    wrist=(palm[0]+.043,palm[1]-.039,palm[2]+.057)
    finger([palm,wrist],.038)
    w.curve('Aermel',[cv(wrist),cv((wrist[0]+.04,wrist[1]-.060,wrist[2]+.095)),cv((wrist[0]+.075,wrist[1]-.115,wrist[2]+.16))],.049,18,6)
    ball('Buendchen',wrist,(.047,.042,.044))

def cigarette():
    palm=(.042,-.058,.064)
    ball('Handhaut',palm,(.047,.034,.052));sleeve(palm)
    # Index and middle finger approach the paper from opposite sides, leaving
    # the centre of the pinching gap at x=0, y=0, z=.043 (filter).
    finger([(.018,-.044,.076),(.002,-.010,.061),(-.019,.005,.041),(-.020,.005,.026)],.0125)
    finger([(.046,-.036,.068),(.039,-.005,.051),(.020,.004,.040),(.020,.004,.025)],.013)
    finger([(.070,-.039,.063),(.079,-.027,.023),(.071,-.046,.012),(.053,-.053,.032)],.012)
    finger([(.079,-.056,.070),(.093,-.055,.043),(.073,-.073,.025)],.0105)
    finger([(.008,-.075,.079),(-.006,-.047,.062),(-.004,-.027,.043)],.016)
    w.finish('hand_kippe')

def pack():
    # The palm is behind the right edge, so the printed front remains visible.
    palm=(.057,-.020,-.022)
    ball('Handhaut',palm,(.040,.047,.028));sleeve(palm)
    for i,y in enumerate([.027,.006,-.015,-.034]):
        finger([(.078,y,-.021),(.052,y,-.024),(.036,y,-.014),(.030,y+.002,.005)],.0105 if i<3 else .009)
    finger([(.071,-.042,-.011),(.051,-.041,.018),(.021,-.029,.025)],.013)
    w.finish('hand_schachtel')
if __name__=='__main__':
    w.start();cigarette();pack()
