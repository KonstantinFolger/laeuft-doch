"""Deterministische, eigene RGBA-Texturen für weiche Rauch-/Feuerbillboards.
python tools/kirmes/rauchtexturen.py  (Pillow, NumPy)
"""
from pathlib import Path
import numpy as np
from PIL import Image
ROOT=Path(__file__).resolve().parents[2]/'assets/textures/rauch'
ROOT.mkdir(parents=True,exist_ok=True)
N=256
rng=np.random.default_rng(4137)
y,x=np.mgrid[0:N,0:N].astype(float)/(N-1)*2-1

def smooth(a,b,t):
    z=np.clip((t-a)/(b-a),0,1);return z*z*(3-2*z)

def noise(sizes):
    out=np.zeros((N,N));total=0
    for k,w in sizes:
        a=(rng.random((k,k))*255).astype('uint8')
        n=np.asarray(Image.fromarray(a).resize((N,N),Image.Resampling.BICUBIC))/255.
        out+=n*w;total+=w
    return out/total
n=noise([(5,1.3),(12,.8),(27,.4),(65,.15)])
r=np.sqrt((x*.97)**2+(y*.94)**2)
edge=1-smooth(.4,.96,r+(n-.5)*.24)
cloud=np.clip(.28+(n-.25)*1.25,.16,1)**.85
alpha=edge*cloud*.85
alpha*=1-smooth(.82,.99,np.maximum(abs(x),abs(y)))
bright=.80+.20*n
smoke=np.stack([bright,bright,bright,alpha],-1)
Image.fromarray(np.uint8(np.clip(smoke,0,1)*255),'RGBA').save(ROOT/'wolke.png')
# irregular tapered tongues, broad soft base, narrow curved tip and yellow-white core.
t=np.clip((1-y)/2,0,1)
centre=.14*np.sin(t*7.1)+.08*np.sin(t*14.3)
width=.68*(1-t)**.70*(.85+.22*np.sin(t*13.4))+.012
f=np.abs(x-centre)/(width+.015)
body=(1-smooth(.16,1.03,f+(n-.5)*.19))*smooth(.015,.16,t)*(1-smooth(.87,.99,t))
body*=1-smooth(.83,1.,np.maximum(abs(x),abs(y)))
core=(1-smooth(.02,.60,f))*(1-smooth(.43,.88,t))
red=np.ones_like(t);green=.14+.46*(1-t)+.37*core;blue=.023+.44*core**1.5
fire=np.stack([red,green,blue,body],-1)
Image.fromarray(np.uint8(np.clip(fire,0,1)*255),'RGBA').save(ROOT/'flamme.png')
