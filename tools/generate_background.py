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
# Different periodic structures, not merely recolored starfields.
n=fbm(); m=fbm()
cell=(0.5+0.5*np.cos(2*np.pi*(u*3+0.7*np.sin(v*2*np.pi)+n)))**7
membrane=cell*np.clip((m-.27)*2,0,1)
save("living.png",np.stack([8+membrane*32+n*19,13+membrane*66+m*20,24+membrane*46+n*30],axis=-1))
n=fbm(); m=fbm()
girders=(np.abs(np.sin(2*np.pi*(u*3+v*2)))<0.08).astype(float)
cross=(np.abs(np.sin(2*np.pi*(v*5-u)))<0.05).astype(float)
ruins=(girders*.65+cross*.40)*np.clip((n-.30)*3,0,1)
save("ruins.png",np.stack([12+n*22+ruins*64,10+m*15+ruins*39,19+m*16+ruins*20],axis=-1))
Y,X=np.mgrid[0:256,0:144]
d=np.maximum(np.abs((X-71.5)/71.5),np.abs((Y-127.5)/127.5))
alpha=np.clip((d-.55)/.45,0,1)**2
save("damage.png",np.stack([np.ones_like(d)*255,np.ones_like(d)*22,np.ones_like(d)*45,alpha*255],axis=-1))
# Ice: periodic faceted crystalline veins.
n=fbm(); m=fbm()
facet=np.maximum(0,1-np.abs(np.sin(2*np.pi*(u*4+v*3+n*0.65)))*8)
facet2=np.maximum(0,1-np.abs(np.sin(2*np.pi*(u*3-v*5+m*.5)))*12)
ice=(facet+facet2*.6)*np.clip((n-.32)*2,0,1)
save("ice.png",np.stack([8+n*16+ice*58,19+m*30+ice*95,35+n*45+ice*115],axis=-1))
# Rift: periodic turbulent red-violet fractures and dark wells.
n=fbm(); m=fbm()
fracture=np.exp(-np.abs(np.sin(2*np.pi*(u*2+v*2+n*1.8)))*8)
rift=fracture*np.clip((m-.25)*2,0,1)
save("rift.png",np.stack([16+n*29+rift*100,5+m*10+rift*19,25+m*43+rift*100],axis=-1))

# Additional worlds: deterministic independent noise, geometry, and palettes.
worlds = [('ash', '#ff8b49', 'ash'), ('coral', '#ff9da8', 'cell'), ('magnetar', '#88b8ff', 'rings'), ('forge', '#ffcc72', 'grid'), ('void', '#a594ff', 'void'), ('storm', '#79faff', 'storm'), ('garden', '#7fffb9', 'crystal'), ('ocean', '#68d5ff', 'waves'), ('dust', '#dba77d', 'waves'), ('mirror', '#d4eaff', 'grid'), ('hive', '#d4f178', 'cell'), ('aurora', '#79ffd9', 'waves'), ('ember', '#ff7266', 'rings'), ('temple', '#d8a1ff', 'grid'), ('horizon', '#fbe9a0', 'rings')]

for idx,(name,hue,style) in enumerate(worlds):
    n=fbm(); m=fbm()
    X=u*2*np.pi; Y=v*2*np.pi
    if style=="rings":
        field=np.cos(X*(2+idx%3)+np.sin(Y*2))*np.cos(Y*3+np.sin(X))
        motif=np.exp(-np.abs(field-.4)*12)
    elif style=="cell":
        motif=np.exp(-np.abs(np.cos(X*3+np.sin(Y*2))+np.cos(Y*4)-.25)*8)
    elif style=="grid":
        motif=(np.exp(-np.abs(np.sin(X*3+Y))*17)+np.exp(-np.abs(np.sin(Y*5-X))*15))*.65
    elif style=="crystal":
        motif=np.exp(-np.abs(np.sin(X*4+Y*2+n*2))*12)+.4*np.exp(-np.abs(np.sin(X*2-Y*5))*13)
    elif style=="waves":
        motif=(.5+.5*np.sin(Y*4+np.sin(X*2+idx)*2+n*3))**8
    elif style=="storm":
        motif=np.exp(-np.abs(np.sin(X*2+Y*3+n*5))*15)
    elif style=="ash":
        motif=np.clip((noise(32,56)-.79)*4,0,1)*np.clip(n*2,0,1)
    else:
        motif=np.clip((n-.48)*4,0,1)*(.5+.5*np.cos(X*2-Y*2))
    rgb=np.array([int(hue[j:j+2],16) for j in (1,3,5)])
    intensity=.035+.09*n+.20*motif*np.clip(m*1.6,.15,1)
    save(name+".png",np.stack([5+rgb[k]*intensity+9*m for k in range(3)],axis=-1))
