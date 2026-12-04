#!/usr/bin/env python3
"""Generate original short prototype SFX (no third-party samples)."""
import math
import random
import struct
import wave
from pathlib import Path

OUT = Path(__file__).resolve().parents[1] / "assets" / "sfx"
RATE = 44100
TAU = math.tau

def tone(f, t):
    return math.sin(TAU*f*t)

def render(name, duration, signal, seed):
    rng = random.Random(seed)
    n = round(duration*RATE)
    samples = []
    for i in range(n):
        t = i/RATE
        edge = min(1.0, i/100, (n-1-i)/220)
        samples.append(signal(t, rng)*edge)
    peak = max(0.001, max(abs(s) for s in samples))
    with wave.open(str(OUT / (name+".wav")), "wb") as w:
        w.setparams((1,2,RATE,n,"NONE","not compressed"))
        w.writeframes(b"".join(struct.pack("<h", round(s/peak*19000)) for s in samples))

def sweep(t, start, end, duration):
    return math.sin(TAU*(start*t+(end-start)*t*t/(2*duration)))

def explosion(t, rng):
    env = math.exp(-t*14)
    return env*(0.6*sweep(t,135,36,0.28)+0.4*rng.uniform(-1,1))

def chime(t, notes):
    result = 0.0
    for i,f in enumerate(notes):
        u = t-i*0.055
        if u >= 0:
            result += (tone(f,u)+0.22*tone(f*2.01,u))*math.exp(-u*16)
    return result

OUT.mkdir(parents=True, exist_ok=True)
render("shot",0.095,lambda t,r: math.exp(-t*35)*(sweep(t,980,240,0.095)+0.17*r.uniform(-1,1)),1)
render("hit",0.10,lambda t,r: math.exp(-t*38)*(0.6*sweep(t,230,78,0.10)+0.4*r.uniform(-1,1)),2)
render("explosion",0.28,explosion,3)
render("pickup",0.13,lambda t,r: chime(t,[587.33,880]),4)
render("level_up",0.42,lambda t,r: chime(t,[293.66,349.23,440,587.33,880]),5)
render("hurt",0.23,lambda t,r: math.exp(-t*14)*(sweep(t,190,65,0.23)+0.25*tone(77,t)),6)
render("confirm",0.15,lambda t,r: chime(t,[440,587.33]),7)
# Deep impact and electrical crackle, original synthesized effects.
render("boss_impact",0.65,lambda t,r: math.exp(-t*7)*(0.72*sweep(t,145,35,0.65)+0.23*r.uniform(-1,1))+0.18*math.exp(-t*30)*tone(170,t),8)
render("electric",0.37,lambda t,r: math.exp(-t*10)*(0.47*r.uniform(-1,1)*(0.65+0.35*tone(47,t))+0.34*sweep(t,720,185,0.37)+0.13*tone(1510,t)),9)
render("boss_volley",.42,lambda t,r: math.exp(-t*9)*(0.55*sweep(t,290,65,.42)+.24*r.uniform(-1,1)+.26*tone(95,t)),10)
render("boss_beam",.72,lambda t,r: math.exp(-t*4.5)*(0.48*sweep(t,1200,190,.72)+.30*tone(112,t)+.25*r.uniform(-1,1)*(0.65+0.35*tone(38,t))),11)
render("boss_charge",.55,lambda t,r: (t/.55)**.8*(.55*sweep(t,115,850,.55)+.24*tone(210,t)+.12*r.uniform(-1,1)),12)
render("boss_support",.45,lambda t,r: chime(t,[155.56,233.08,311.13,466.16])*.8+.28*math.exp(-t*7)*tone(80,t),13)
render("boss_gravity",.95,lambda t,r: math.exp(-t*3)*(0.65*sweep(t,210,48,.95)+.25*tone(82,t)+.18*r.uniform(-1,1)*(0.6+.4*tone(13,t))),14)
