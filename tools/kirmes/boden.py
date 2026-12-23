"""Eigene, nahtlos kachelbare Bodennormalen. Python 3 mit NumPy und Pillow.
RG = Tangentialnormalen, B = Mulden und Kuppen, A = feine Materialmaske.
"""
from pathlib import Path
import numpy as np
from PIL import Image

rng = np.random.default_rng(4307)
size = 512
root = Path(__file__).resolve().parents[2] / "assets"
def layer(n):
    field = rng.normal(size=(n,n))
    u = np.arange(size)*n/size
    i = u.astype(int)
    j = (i+1)%n
    t = u-i
    t = t*t*(3-2*t)
    a = field[:,i]*(1-t)+field[:,j]*t
    return (a[i].T*(1-t)+a[j].T*t).T

for name,grit in [('lehm',.23),('schiefer',.7)]:
    fine = layer(98)
    height = .53*layer(9)+.32*layer(23)+grit*.38*layer(56)+.07*fine
    if name=='schiefer':
        height=np.tanh(height*3)+.12*fine
    nx,ny = [(np.roll(height,1,d)-np.roll(height,-1,d))*1.6 for d in (1,0)]
    inv = 1/np.sqrt(1+nx*nx+ny*ny)
    tile = np.stack([.5+.5*nx*inv,.5+.5*ny*inv,.5+height*.31,.5+fine*.22],axis=2)
    Image.fromarray((tile.clip(0,1)*255).astype('uint8')).save(root/(name+'.png'))
