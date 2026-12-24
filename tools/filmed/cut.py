import sys; sys.path.insert(0,'/tmp/vid'); from mat import *
from concurrent.futures import ProcessPoolExecutor
H=800
def clean(a,al,k):
    """no pink left: a point at the rim takes its colour from inside the figure"""
    r,g,b=a[...,0],a[...,1],a[...,2]; a=a.copy()
    if k=='a': a[...,2]=np.minimum(b,g*1.02+.01); a[...,0]=np.minimum(r,np.maximum(g*2.1,a[...,0]*.0)+.04)
    else: a[...,2]=np.minimum(b,g*1.0+.015)
    ins=(N.minimum_filter(al,3)>.97).astype(np.float32); w=N.gaussian_filter(ins,2.2)+1e-5; c=np.stack([N.gaussian_filter(a[...,i]*ins,2.2)/w for i in range(3)],-1); t=ins[...,None]; return np.where(w[...,None]>2e-3,a*t+c*(1-t),a)
def get(k,i):
    al,a=matte(np.load(f'/tmp/vid/{k}.npy',mmap_mode='r')[i],k)
    if k=='a':            # the gun that sticks out sideways, and what is left of the smoke
        r,g,b=a[...,0],a[...,1],a[...,2]; skin=((r-b)>.10)&(r>.26); z=np.zeros_like(al,bool); z[185:395,:580]=True
        l,n=N.label(N.binary_opening(skin&z,iterations=3)); s=N.sum(np.ones_like(l),l,range(1,n+1)); arm=N.binary_dilation(l==1+int(np.argmax(s)),iterations=6); arm=N.binary_closing(arm,iterations=8)
        edge=np.array([np.argmax(row) if row.any() else 0 for row in arm]); 
        for y in range(185,395):
            e=edge[y] if edge[y] else 540
            al[y,:max(0,e)]=0
        hs=(al>.9); l,n=N.label(N.binary_opening(hs,iterations=1)); al[:150,640:]*=N.binary_dilation(hs[:150,640:],iterations=2)
    c=clean(a,al,k); return np.concatenate([c,np.zeros((H-720,1280,3),np.float32)]),np.concatenate([al,np.zeros((H-720,1280),np.float32)])
CUFF={78:(178,'L'),79:(163,'L'),80:(136,'L'),84:(158,'R'),85:(178,'R'),86:(185,'R'),87:(192,'R'),88:(190,'R'),89:(175,'R'),90:(163,'R'),91:(137,'R'),92:(128,'R'),94:(150,'L'),95:(167,'L'),96:(180,'L'),97:(186,'L')}
DON={'R':(83,133,1262-1150+530-0,58),'L':(93,126,284-230+530-0,55)}
def boot(c,al,i,don):
    if i not in CUFF: return c,al
    cy,side=CUFF[i]; dc,dal,dcy,x0,wd=don[side]; cut=717; off=cut-(490+cy); ys=490+dcy+off            # the donor's row that meets the cut
    row=al[cut-3]>.5; xs=np.where(row)[0]; 
    if len(xs)==0: return c,al
    g=np.split(xs,np.where(np.diff(xs)>6)[0]+1); g=max(g,key=len) if side is None else (g[0] if side=='L' and len(g)>1 else g[-1] if side=='R' else g[0]); a0,a1=g[0],g[-1]
    drow=np.where(dal[min(ys,799),x0-6:x0+wd+8]>.5)[0]
    if len(drow)<8 or ys>705: return c,al
    d0,d1=drow[0]+x0-6,drow[-1]+x0-6; k=np.clip((a1-a0+1)/(d1-d0+1),.85,1.25); mid=(a0+a1)/2; dm=(d0+d1)/2
    m0=c[cut-8:cut-2,a0+3:a1-2].reshape(-1,3).mean(0); m1=dc[ys-3:ys+4,d0+3:d1-2].reshape(-1,3).mean(0); gain=np.clip(m0/m1,.6,1.7)
    n=int((490+dcy+108-ys)*k); 
    for j in range(-6,n):
        y=cut+j
        if y>=H: break
        sy=ys+j/k; Y=np.full(a1-a0+61,sy); X=dm+(np.arange(a0-30,a1+31)-mid)/k; f=np.clip((j+6)/6,0,1)
        aa=N.map_coordinates(dal,[Y,X],order=1); aa=np.where((X>x0-8)&(X<x0+wd+10),aa,0); cc=np.stack([N.map_coordinates(dc[...,q],[Y,X],order=1) for q in range(3)],-1)*(gain*(1-.0*f)); s=slice(a0-30,a1+31)
        if j<0: c[y,s]=c[y,s]*(1-f*aa[:,None])+cc*(f*aa[:,None])
        else: c[y,s]=cc; al[y,s]=np.maximum(aa,0)
    return c,al
def frame(p):
    k,i,don=p; c,al=get(k,i); 
    if k=='a': c,al=boot(c,al,i,don)
    return c,al
def pack(k,idx,box,cell,cols,out):
    don={}
    if k=='a':
        for s,(i,cy,x0,wd) in DON.items(): don[s]=(*get('a',i),cy,x0,wd)
    with ProcessPoolExecutor(4) as e: R=list(e.map(frame,[(k,i,don) for i in idx]))
    x0,y0,x1,y1=box; W,Hh=cell; rows=-(-len(idx)//cols); o=np.zeros((rows*Hh,cols*W,4),np.float32)
    for j,(c,al) in enumerate(R):
        q=np.concatenate([c*al[...,None],al[...,None]],-1)[y0:y1,x0:x1]; im=np.stack([np.asarray(Image.fromarray(q[...,m]).resize((W,Hh),Image.LANCZOS)) for m in range(4)],-1); y,x=j//cols*Hh,j%cols*W; o[y:y+Hh,x:x+W]=np.clip(im,0,1)
    a=o[...,3:]; rgb=o[...,:3]/np.maximum(a,1e-3); ins=(a[...,0]>.6).astype(np.float32); w=N.gaussian_filter(ins,3)+1e-6; fill=np.stack([N.gaussian_filter(rgb[...,m]*ins,3)/w for m in range(3)],-1); rgb=np.where(a>.3,rgb,fill)
    Image.fromarray((np.clip(np.concatenate([rgb,a],-1),0,1)*255+.5).astype(np.uint8)).save(out); print(out,o.shape)
if __name__=='__main__':
    pack('a',list(range(78,98)),(484,44,484+378,800),(128,256),10,'/tmp/vid/commando.png')
    pack('b',list(range(168,192)),(440,76,440+410,76+656),(160,256),8,'/tmp/vid/demon.png')
    for n in('commando','demon'):
        im=Image.open(f'/tmp/vid/{n}.png'); b=Image.new('RGBA',im.size,(120,125,132,255)); b.alpha_composite(im); b.convert('RGB').save(f'/tmp/{n}.jpg',quality=93)
