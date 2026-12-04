#!/usr/bin/env python3
"""Repair two Godot 4.7.2 stock Android exporter defects before signing.

Preserve AXML string indices/resource IDs, restore the template's missing themed icon.
Fail closed for unsupported manifest layouts or unexpected provider mappings.
"""
import argparse
import struct
import zipfile
from pathlib import Path

U16=lambda b,p: struct.unpack_from("<H",b,p)[0]
U32=lambda b,p: struct.unpack_from("<I",b,p)[0]
def p32(b,p,v): struct.pack_into("<I",b,p,v)

def chunks(b,start):
    p=start
    while p<len(b):
        typ,head,size=struct.unpack_from("<HHI",b,p)
        if head<8 or size<head or p+size>len(b):
            raise ValueError("Invalid AXML chunk")
        yield p,typ,head,size
        p+=size
    if p!=len(b): raise ValueError("Invalid AXML size")

def repair_manifest(blob):
    if U16(blob,0)!=3 or U32(blob,4)!=len(blob):
        raise ValueError("Not a binary XML document")
    entries=list(chunks(blob,U16(blob,2)))
    pos,typ,head,size=next(c for c in entries if c[1]==1)
    count,styles,flags,start,style_start=struct.unpack_from("<5I",blob,pos+8)
    if head!=28 or styles or style_start or flags&0x100:
        raise ValueError("Unsupported string pool layout")
    strings=[]
    for i in range(count):
        off=pos+start+U32(blob,pos+head+4*i)
        length=U16(blob,off)
        if length&0x8000: raise ValueError("Oversized UTF16 string")
        strings.append(blob[off+2:off+2+length*2].decode("utf-16le"))
    # Collect attribute positions of the two relevant provider elements.
    package=None
    providers={}
    for p,t,h,n in entries:
        if t!=0x102: continue
        ext=p+h
        name=strings[U32(blob,ext+4)]
        ast,asz,ac=struct.unpack_from("<3H",blob,ext+8)
        attrs={}
        for i in range(ac):
            a=ext+ast+i*asz
            idx=U32(blob,a+4)
            if blob[a+15]==3:
                attrs[strings[idx]]=(strings[U32(blob,a+16)],a)
        if name=="manifest": package=attrs["package"][0]
        if name=="provider":
            providers[attrs["name"][0]]=attrs["authorities"]
    if not package: raise ValueError("Missing package")
    file_auth,_=providers["androidx.core.content.FileProvider"]
    start_auth,a=providers["androidx.startup.InitializationProvider"]
    correct=package+".androidx-startup"
    if file_auth!=package+".fileprovider":
        raise ValueError("Unexpected FileProvider authority")
    if start_auth==correct: return blob
    if start_auth!=file_auth: raise ValueError("Unexpected Startup authority")
    # Append a new string instead of changing any shared original string.
    idx=len(strings)
    strings.append(correct)
    out=bytearray(blob)
    p32(out,a+8,idx)
    p32(out,a+16,idx)
    data=bytearray()
    offsets=[]
    for s in strings:
        encoded=s.encode("utf-16le")
        if len(encoded)//2>=0x8000: raise ValueError("Oversized UTF16 string")
        offsets.append(len(data))
        data.extend(struct.pack("<H",len(encoded)//2)+encoded+b"\0\0")
    data.extend(b"\0"*((-len(data))%4))
    new_start=28+len(strings)*4
    pool=struct.pack("<HH6I",1,28,new_start+len(data),len(strings),0,flags&~1,new_start,0)
    pool+=struct.pack("<"+"I"*len(offsets),*offsets)+data
    out[pos:pos+size]=pool
    p32(out,4,len(out))
    print("Fixed Startup authority:",correct)
    return bytes(out)

def main():
    ap=argparse.ArgumentParser()
    ap.add_argument("input",type=Path); ap.add_argument("template",type=Path); ap.add_argument("output",type=Path)
    args=ap.parse_args()
    icon="res/mipmap-anydpi-v26/themed_icon.xml"
    with zipfile.ZipFile(args.input) as src,zipfile.ZipFile(args.template) as tpl,zipfile.ZipFile(args.output,"w",allowZip64=False) as dst:
        for entry in src.infolist():
            name=entry.filename
            if name.upper().startswith("META-INF/") and (name.upper().endswith((".SF",".RSA",".DSA",".EC")) or name.upper()=="META-INF/MANIFEST.MF"): continue
            data=src.read(entry)
            if name=="AndroidManifest.xml": data=repair_manifest(data)
            dst.writestr(entry,data)
        if icon not in src.namelist():
            dst.writestr(tpl.getinfo(icon),tpl.read(icon))
            print("Restored themed icon resource")
if __name__=="__main__": main()
