#!/usr/bin/env python3
"""Deterministic, seamless procedural nebula layers. Requires numpy and Pillow."""
from pathlib import Path
import numpy as np
from PIL import Image
OUT = Path(__file__).resolve().parents[1] / "assets/backgrounds"
OUT.mkdir(exist_ok=True)
W,H=384,684
rng=np.random.default_rng(17401)
y,x=np.mgrid[0:H,0:W]
u=x/W; v=y/H
def noise(nx,ny):
    g=rng.random((ny,nx))
    X=u*nx; Y=v*ny
    i=X.astype(int); j=Y.astype(int)
    a=X-i; b=Y-j
    a=a*a*(3-2*a); b=b*b*(3-2*b)
    return (g[j,i]*(1-a)+g[j,(i+1)%nx]*a)*(1-b)+(g[(j+1)%ny,i]*(1-a)+g[(j+1)%ny,(i+1)%nx]*a)*b
def fbm():
    return sum(noise(3*2**i,5*2**i)*(.5**i) for i in range(5))/1.9375
def save(name,arr):
    Image.fromarray(np.uint8(np.clip(arr,0,255))).save(OUT/name,optimize=True)
n=fbm(); m=fbm()
ridges=(.5+.5*np.sin(2*np.pi*(u+v+1.6*n)))**3
cloud=np.clip((n-.30)*1.6,0,1)*(.35+.65*ridges)
violet=np.clip((m-.35)*1.7,0,1)
base=np.stack([5+cloud*23+violet*15,10+cloud*40+violet*8,23+cloud*56+violet*39],axis=-1)
save("nebula.png",base)
n=fbm(); m=fbm()
filament=np.exp(-((np.sin(2*np.pi*(u*2-v+1.1*n))+.05)/.18)**2)*np.clip((m-.37)*1.9,0,1)
alpha=np.clip(filament*67,0,60)
save("currents.png",np.stack([24+filament*32,76+filament*42,100+filament*55,alpha],axis=-1))
yy,xx=np.mgrid[-1:1:128j,-1:1:128j]
r=np.sqrt(xx*xx+yy*yy)
a=np.exp(-r*r*5.5)*np.clip((1-r)*5,0,1)
save("glow.png",np.stack([np.ones_like(a)*255]*3+[a*255],axis=-1))
