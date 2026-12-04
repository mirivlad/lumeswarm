#!/usr/bin/env python3
"""Check manifest provider uniqueness and packaging invariants in a signed APK."""
import re
import subprocess
import sys
import zipfile
from pathlib import Path
apk=Path(sys.argv[1])
aapt2=sys.argv[2]
manifest=subprocess.check_output([aapt2,"dump","xmltree",str(apk),"--file","AndroidManifest.xml"],text=True)
authorities=re.findall(r'android:authorities\([^)]*\)="([^"]+)"',manifest)
assert len(authorities)==len(set(authorities)) and len(authorities)>=2, authorities
package=re.search(r'A: package="([^"]+)"',manifest).group(1)
assert package+".fileprovider" in authorities
assert package+".androidx-startup" in authorities
with zipfile.ZipFile(apk) as z:
    assert z.testzip() is None
    names=set(z.namelist())
    assert "res/mipmap-anydpi-v26/themed_icon.xml" in names
    for abi in ("arm64-v8a","armeabi-v7a"):
        assert f"lib/{abi}/libgodot_android.so" in names
    assert "AndroidManifest.xml" in names and "classes.dex" in names
    expected=len(list((Path(__file__).resolve().parents[1]/"assets/music").glob("*.ogg")))
    actual=len([n for n in names if n.endswith(".oggvorbisstr")])
    assert actual==expected and actual>=8,(actual,expected)
print("PACKAGE PASS: distinct provider IDs, both ARM ABIs, themed icon, all installed music streams, valid ZIP")
