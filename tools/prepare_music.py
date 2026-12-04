#!/usr/bin/env python3
"""Convert the six user-provided soundtrack masters, preserving the originals."""
import json
import re
import subprocess as sp
from pathlib import Path
root = Path(__file__).resolve().parents[1] / "assets/music"
tracks = {
    "Crystal Velocity": "09_crystal",
    "Ancient Forge": "10_forge",
    "Into the Abyss": "11_abyss",
    "Plasma Storm": "12_storm",
    "Iron Colossus": "13_boss_iron",
    "Beyond the Void": "14_boss_void",
}
for title, stem in tracks.items():
    source = root / (title + ".mp3")
    out = root / (stem + ".ogg")
    temp = root / (stem + ".tmp.ogg")
    base = "loudnorm=I=-16:TP=-1.5:LRA=11"
    result = sp.run(["ffmpeg","-hide_banner","-nostats","-i",str(source),"-af",base+":print_format=json","-f","null","-"],capture_output=True,text=True,check=True)
    stats = json.loads(re.findall(r"\{[^{}]+\}",result.stderr)[-1])
    filt = base + "".join(":"+k+"="+stats[v] for k,v in [("measured_I","input_i"),("measured_TP","input_tp"),("measured_LRA","input_lra"),("measured_thresh","input_thresh"),("offset","target_offset")])+":linear=true"
    sp.run(["ffmpeg","-hide_banner","-loglevel","error","-y","-i",str(source),"-vn","-af",filt,"-ar","48000","-ac","2","-c:a","libvorbis","-q:a","5","-map_metadata","-1","-metadata","title="+title,str(temp)],check=True)
    sp.run(["ffmpeg","-v","error","-i",str(temp),"-f","null","-"],check=True)
    temp.replace(out)
    print(f"{title} -> {out.name} ({out.stat().st_size} bytes), source {stats['input_i']} LUFS",flush=True)
