"""Eigene kachelbare Materialdaten: RG Höhenableitung, B Höhe, A Gebrauchsspur.
Ausführen: python tools/kirmes/oberflaechen.py (numpy, Pillow). Keine Fremdassets.
"""
from pathlib import Path
import numpy as np
from PIL import Image

N=512
OUT=Path(__file__).resolve().parents[2]/'assets'/'grafik'
OUT.mkdir(exist_ok=True)
rng=np.random.default_rng(70519)
y,x=np.mgrid[0:N,0:N]/N

def smooth(t):return t*t*(3-2*t)
def noise(nx,ny):
    g=rng.random((ny,nx)); u=x*nx;v=y*ny
    i=u.astype(int);j=v.astype(int);a=smooth(u-i);b=smooth(v-j)
    return (g[j%ny,i%nx]*(1-a)+g[j%ny,(i+1)%nx]*a)*(1-b)+(g[(j+1)%ny,i%nx]*(1-a)+g[(j+1)%ny,(i+1)%nx]*a)*b

def norm(h):return np.clip((h-np.quantile(h,.01))/(np.quantile(h,.99)-np.quantile(h,.01)),0,1)
def pack(name,h,wear):
    h=norm(h)
    dx=(np.roll(h,-1,1)-np.roll(h,1,1))*2.2
    dy=(np.roll(h,-1,0)-np.roll(h,1,0))*2.2
    out=np.stack((.5+np.clip(dx,-.49,.49),.5+np.clip(dy,-.49,.49),h,np.clip(wear,.35,.99)),axis=2)
    Image.fromarray(np.round(out*255).astype(np.uint8),'RGBA').save(OUT/(name+'.png'))

# Long fibres wrap periodically across each edge. Curved grain and alternating hard annual rings.
warp=(noise(3,5)-.5)*.11+(noise(7,11)-.5)*.017
rings=(.5+.5*np.sin(2*np.pi*(y*19+warp*15)))**2.5
fibres=noise(9,115)*.5+noise(24,240)*.5
wood=.39*noise(4,17)+.29*rings+.22*fibres+.10*noise(38,88)
pack('holz_faser',wood,.57+noise(3,8)*.28)

# Subtle powdercoat orange peel with scratches on larger patches, not all-over rust.
orange=noise(100,115)*.57+noise(215,198)*.43
scuff=noise(15,9)
brushed=noise(20,155)*.52+noise(1,240)*.48
scratch=(np.sin(2*np.pi*(x*2+y*163+noise(3,9)*.35))>.975)*np.maximum(0,(noise(12,21)-.66))*3
metal=.46*noise(7,6)+.28*orange+.21*brushed+.05*scratch
pack('lack_metall',metal,.46+.38*scuff+.14*scratch)

# Moulded elastomer / vinyl: small pebbled surface, wrinkles and dull abrasion.
grip=.54*noise(164,164)+.24*noise(92,92)+.14*noise(18,9)+.08*noise(5,9)
pack('gummi_narben',grip,.54+.32*noise(13,9))

# Pebble field: a periodic jittered Voronoi distribution produces discrete stones.
def pebble(cells):
    xx=x*cells;yy=y*cells; ix=xx.astype(int);iy=yy.astype(int);d=np.ones((N,N))*100
    val=np.zeros_like(d);off=rng.random((cells,cells,2));tone=rng.random((cells,cells))
    for j in [-1,0,1]:
        for i in [-1,0,1]:
            sx=(ix+i)%cells;sy=(iy+j)%cells
            fx=ix+i+off[sy,sx,0];fy=iy+j+off[sy,sx,1]
            dist=(xx-fx)**2+(yy-fy)**2
            val=np.where(dist<d,tone[sy,sx],val);d=np.minimum(d,dist)
    stone=np.clip(1-np.sqrt(d)*1.8,0,1)**.7
    return stone*(.42+.58*val)
stone=.40*pebble(48)+.22*pebble(87)+.23*noise(7,8)+.15*noise(144,144)
pack('kies_stein',stone,.48+.41*noise(28,27))
