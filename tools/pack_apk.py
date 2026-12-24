"""Puts the exported game files into the engine shell and signs the result.
usage: pack_apk.py GODOT OUT.apk VERSION_NAME VERSION_CODE KEYSTORE PASSFILE"""
import sys,os,subprocess,zipfile,struct,tempfile,re
godot,out,vname,vcode,ks,pf=sys.argv[1:7]; root=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
tmp=tempfile.mkdtemp(); pck=f'{tmp}/game.zip'
r=subprocess.run([godot,'--headless','--path',f'{root}/game','--export-pack','Android',pck],capture_output=True,text=True)
if not os.path.exists(pck): sys.exit(r.stdout[-3000:]+r.stderr[-3000:])
def manifest(b):
    """bump the version inside Android's binary manifest: the code is a number, the name a string of the same length"""
    b=bytearray(b); n=struct.unpack_from('<I',b,16)[0]; flags,start=struct.unpack_from('<II',b,24); off=struct.unpack_from(f'<{n}I',b,36); names=[]; base=8+start
    for o in off:
        p=base+o
        if flags&256: l=b[p+1]; s=bytes(b[p+2:p+2+l]).decode('utf8','replace'); names.append((s,p+2,'u8'))
        else: l=struct.unpack_from('<H',b,p)[0]; names.append((b[p+2:p+2+2*l].decode('utf-16le','replace'),p+2,'u16'))
    idx={s:i for i,(s,_,_) in enumerate(names)}; p=8+struct.unpack_from('<I',b,12)[0]
    while p<len(b):
        t,h,size=struct.unpack_from('<HHI',b,p)
        if t==0x0102:
            a0,asz,ac=struct.unpack_from('<HHH',b,p+24)
            for i in range(ac):
                q=p+16+a0+i*asz; name=struct.unpack_from('<I',b,q+4)[0]
                if name==idx.get('versionCode'): struct.pack_into('<I',b,q+16,int(vcode))
                if name==idx.get('versionName'):
                    s,sp,k=names[struct.unpack_from('<I',b,q+16)[0]]; assert len(s)==len(vname),(s,vname); e=vname.encode('utf8' if k=='u8' else 'utf-16le'); b[sp:sp+len(e)]=e
            break
        p+=size
    return bytes(b)
raw=f'{tmp}/raw.apk'; seen=set()
with zipfile.ZipFile(raw,'w') as z, zipfile.ZipFile(f'{root}/android/engine-shell.apk') as s, zipfile.ZipFile(pck) as g:
    for i in s.infolist():
        if i.filename.startswith('META-INF/') or (i.filename.startswith('assets/') and 'dexopt' not in i.filename): continue
        d=s.read(i); d=manifest(d) if i.filename=='AndroidManifest.xml' else d
        z.writestr(zipfile.ZipInfo(i.filename),d,compress_type=zipfile.ZIP_STORED if i.compress_type==0 else zipfile.ZIP_DEFLATED,compresslevel=9)
    # start-up flags the engine reads on Android, same list the official exporter writes
    args=['--xr_mode_regular','--xr-mode','off','--fullscreen','--background_color','#0b0721']; z.writestr(zipfile.ZipInfo('assets/_cl_'),struct.pack('<I',len(args))+b''.join(struct.pack('<I',len(a))+a.encode() for a in args),compress_type=zipfile.ZIP_STORED)
    for i in g.infolist():
        if i.is_dir(): continue
        z.writestr(zipfile.ZipInfo('assets/'+i.filename),g.read(i),compress_type=zipfile.ZIP_DEFLATED if i.filename.endswith(('.gmesh','.vmesh','.gdc','.gdshader','.json','.bin','.fontdata')) else zipfile.ZIP_STORED,compresslevel=9)
al=f'{tmp}/aligned.apk'; subprocess.run(['zipalign','-f','-p','4',raw,al],check=True)
subprocess.run(['apksigner','sign','--ks',ks,'--ks-pass','file:'+pf,'--ks-key-alias','gunfold','--out',f'{tmp}/signed.apk',al],check=True,stdout=subprocess.DEVNULL)
subprocess.run(['apksigner','verify','--min-sdk-version','24',f'{tmp}/signed.apk'],check=True); subprocess.run(['cp',f'{tmp}/signed.apk',out],check=True); print(out,os.path.getsize(out))
