"""Puts the exported game files into the engine shell and signs the result.
usage: pack_apk.py GODOT OUT.apk VERSION_NAME VERSION_CODE KEYSTORE PASSFILE
The countries after the first go into OUT.packs/ (tools/packs.py)"""
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import packs,subprocess,zipfile,struct,tempfile,re,zlib
godot,out,vname,vcode,ks,pf=sys.argv[1:7]; root=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
tmp=tempfile.mkdtemp(); pck=f'{tmp}/game.zip'
r=subprocess.run([godot,'--headless','--path',f'{root}/game','--export-pack','Android',pck],capture_output=True,text=True)
if not os.path.exists(pck): sys.exit(r.stdout[-3000:]+r.stderr[-3000:])
def renamed(b,at,to):
    """another text in the manifest's table of strings, however long it is"""
    size=struct.unpack_from('<I',b,12)[0]; n,styles,flags,start,_=struct.unpack_from('<IIIII',b,16); off=struct.unpack_from(f'<{n}I',b,36); assert styles==0
    end=lambda i: off[i+1] if i+1<n else size-start
    order=sorted(range(n),key=lambda i:off[i]); nxt={i:(off[order[j+1]] if j+1<n else size-start) for j,i in enumerate(order)}
    body=bytearray(); new=[0]*n
    for i in order:
        new[i]=len(body)
        if i==at: e=to.encode('utf8' if flags&256 else 'utf-16le'); body+=(bytes([len(to),len(e)])+e+b'\0') if flags&256 else struct.pack('<H',len(to))+e+b'\0\0'
        else: body+=b[8+start+off[i]:8+start+nxt[i]]
    while len(body)%4: body+=b'\0'
    head=bytearray(b[8:8+start]); struct.pack_into('<I',head,4,start+len(body)); struct.pack_into(f'<{n}I',head,28,*new)
    o=bytearray(b[:8])+head+body+b[8+size:]; struct.pack_into('<I',o,4,len(o)); return o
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
                    b=renamed(b,struct.unpack_from('<I',b,q+16)[0],vname); break          # everything after it has moved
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
    args=['--xr_mode_regular','--xr-mode','off','--fullscreen','--background_color','#0b0721']+os.environ.get('GAME_ARGS','').split(); z.writestr(zipfile.ZipInfo('assets/_cl_'),struct.pack('<I',len(args))+b''.join(struct.pack('<I',len(a))+a.encode() for a in args),compress_type=zipfile.ZIP_STORED)
    files={i.filename:g.read(i) for i in g.infolist() if not i.is_dir()}; packs.split(godot,files,out[:-4]+'.packs')
    for name,d in files.items():
        small=name.endswith(('.gmesh','.vmesh','.gdc','.gdshader','.json','.bin','.fontdata')) or (name.endswith('.ctex') and len(zlib.compress(d,6))<.95*len(d))       # textures for the graphics chip still hold a lot of air
        z.writestr(zipfile.ZipInfo('assets/'+name),d,compress_type=zipfile.ZIP_DEFLATED if small else zipfile.ZIP_STORED,compresslevel=9)
al=f'{tmp}/aligned.apk'; subprocess.run(['zipalign','-f','-p','4',raw,al],check=True)
subprocess.run(['apksigner','sign','--ks',ks,'--ks-pass','file:'+pf,'--ks-key-alias','gunfold','--out',f'{tmp}/signed.apk',al],check=True,stdout=subprocess.DEVNULL)
subprocess.run(['apksigner','verify','--min-sdk-version','24',f'{tmp}/signed.apk'],check=True); subprocess.run(['cp',f'{tmp}/signed.apk',out],check=True); print(out,os.path.getsize(out))
