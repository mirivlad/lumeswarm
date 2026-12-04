#!/usr/bin/env python3
"""Compose the boot screen from the game's existing art, with no external assets."""
from pathlib import Path
import math, random
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageEnhance
ROOT=Path(__file__).resolve().parents[1]
A=ROOT/'assets'
W,H=720,1280
rng=random.Random(3482)
im=Image.new('RGBA',(W,H),(5,9,22,255))
# Soft nebula from the actual first biome, using a restrained palette.
bg=Image.open(A/'backgrounds/nebula.png').convert('RGB').resize((W,H),Image.Resampling.LANCZOS)
bg=ImageEnhance.Brightness(bg).enhance(.58).convert('RGBA')
im=Image.alpha_composite(im,bg)
glow=Image.new('RGBA',im.size)
d=ImageDraw.Draw(glow)
d.ellipse((75,145,645,715),fill=(23,137,180,90))
d.ellipse((195,220,530,600),fill=(77,221,228,70))
im=Image.alpha_composite(im,glow.filter(ImageFilter.GaussianBlur(105)))
d=ImageDraw.Draw(im)
for i in range(240):
    x=rng.randrange(W); y=rng.randrange(H)
    a=rng.randrange(50,175); r=rng.choices([1,2,3],[8,2,1])[0]
    d.ellipse((x-r,y-r,x+r,y+r),fill=(130+a//3,180+a//3,230,a))
    if i%7==0: d.line((x,y,x,y+12+r*5),fill=(75,180,213,60),width=1)
# Ring motif echoes the portal and swarm.
ring=Image.new('RGBA',im.size); d=ImageDraw.Draw(ring)
cx,cy=360,420
for r,a in [(274,50),(250,100),(210,60),(175,80)]:
    for start in range(0,360,90):
        d.arc((cx-r,cy-r,cx+r,cy+r),start+12,start+77,fill=(73,213,226,a),width=2)
for i in range(32):
    angle=i*math.tau/32
    x=cx+270*math.cos(angle); y=cy+270*math.sin(angle)
    d.line((x,y,cx+262*math.cos(angle),cy+262*math.sin(angle)),fill=(114,233,238,100),width=2)
im=Image.alpha_composite(im,ring)
def sprite(name,x,y,width):
    art=Image.open(A/'sprites'/f'{name}.png').convert('RGBA')
    art=art.crop(art.getbbox())
    art.thumbnail((width,width),Image.Resampling.LANCZOS)
    im.alpha_composite(art,(round(x-art.width/2),round(y-art.height/2)))
for i,(x,y) in enumerate([(135,310),(585,310),(112,470),(608,470),(220,585),(500,585)]):
    sprite('combat_drone' if i<4 else 'replicator',x,y,82 if i<4 else 69)
sprite('player',360,405,305)
# Readable bilingual title, center aligned.
fontpath='/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
def text(y,label,size,color,glow_color=None):
    f=ImageFont.truetype(fontpath,size)
    box=f.getbbox(label)
    x=(W-(box[2]-box[0]))/2-box[0]
    if glow_color:
        layer=Image.new('RGBA',im.size); ImageDraw.Draw(layer).text((x,y),label,font=f,fill=glow_color)
        im.alpha_composite(layer.filter(ImageFilter.GaussianBlur(12)))
    ImageDraw.Draw(im).text((x,y),label,font=f,fill=color)
text(748,'СВЕТОРОЙ',82,(224,255,255,255),(39,224,241,220))
text(860,'L U M E S W A R M',29,(147,182,214,255))
d=ImageDraw.Draw(im)
d.line((210,940,510,940),fill=(76,200,215,160),width=2)
text(968,'Из искры рождается рой',27,(190,213,229,255))
text(1170,'ЗАГРУЗКА',21,(120,170,194,255))
im.convert('RGB').save(A/'boot_splash.png',optimize=True)
