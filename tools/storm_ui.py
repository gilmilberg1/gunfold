"""Sky and interface pieces for the stormy bridge, taken from the picture gil made as the goal for the look. storm_ui.py PICTURE OUT"""
import sys,numpy as np
from PIL import Image,ImageDraw,ImageFilter
from scipy import ndimage as N
im=Image.open(sys.argv[1]).convert('RGB'); O=sys.argv[2]; A=np.asarray(im).astype(np.float32)
def fill(a,m,it=1):
    """grow the surroundings into the holes, coarse to fine"""
    c=[(a*(~m)[...,None],(~m).astype(np.float32))]
    while min(c[-1][1].shape)>2:
        p,w=c[-1]; h_,w_=w.shape; p=np.pad(p,((0,h_%2),(0,w_%2),(0,0))); w=np.pad(w,((0,h_%2),(0,w_%2))); g=lambda q:N.gaussian_filter(q,.8,mode='nearest'); w=g(w); p=np.stack([g(p[...,i]) for i in range(3)],-1); w2=w[::2,::2]; p2=p[::2,::2]; k=np.maximum(w2,1e-6); f=np.minimum(w2*4,1); c.append((p2/k[...,None]*f[...,None],f))
    out=c[-1][0]/np.maximum(c[-1][1],1e-6)[...,None]
    for p,w in reversed(c[:-1]):
        up=np.asarray([N.zoom(out[...,i],(w.shape[0]/out.shape[0],w.shape[1]/out.shape[1]),order=1) for i in range(3)]).transpose(1,2,0); out=p+up*(1-w)[...,None]
    return out
def piece(name,b,poly,erase=(),k=2,post=None):
    """a piece at twice the size, with a clean outline. poly and erase in quarter points of the picture, from the corner b"""
    q=np.asarray(im.crop(b).resize(((b[2]-b[0])*4,(b[3]-b[1])*4),Image.LANCZOS)).astype(np.float32).copy()
    for x0,y0,x1,y1 in erase: t=np.linspace(0,1,x1-x0)[None,:,None]; L=N.gaussian_filter1d(q[y0:y1,x0-14:x0-2].mean(1),1.5,axis=0)[:,None]; R=N.gaussian_filter1d(q[y0:y1,x1+2:x1+14].mean(1),1.5,axis=0)[:,None]; r=np.random.default_rng(1).normal(0,1.2,(y1-y0,x1-x0,1)); q[y0:y1,x0:x1]=L*(1-t)+R*t+N.gaussian_filter(r,(1.5,1.5,0))*2
    if post: q=post(q)
    m=Image.new('L',(q.shape[1],q.shape[0]),0); d=ImageDraw.Draw(m); (d.polygon(poly,fill=255) if isinstance(poly[0],tuple) else d.ellipse(poly,fill=255)); m=m.filter(ImageFilter.GaussianBlur(1.6))
    o=Image.merge('RGBA',(*Image.fromarray(np.clip(q,0,255).astype(np.uint8)).split(),m)).resize(((b[2]-b[0])*k,(b[3]-b[1])*k),Image.LANCZOS); o.save(f'{O}/{name}.png'); print(name,o.size)
def bar(q):
    dark=N.gaussian_filter1d(q[205:305,1000:1090].mean(1),1.,axis=0)[:,None]; end=q[205:305,1090:1215][:,::-1].copy(); q[205:305,240:905]=dark; q[205:305,130:255]=end; return q
if 1:
    piece('level',(210,35,545,130),[(32,122),(76,70),(188,70),(218,72),(296,72),(338,34),(1000,34),(1046,72),(1150,70),(1264,70),(1313,122),(1308,250),(1262,302),(1214,354),(1014,354),(994,340),(344,340),(326,354),(136,354),(44,268)],[(436,62,906,186)],post=bar)
    piece('pause',(640,40,730,125),[(36,76),(76,34),(288,34),(326,76),(326,278),(284,320),(76,320),(36,278)])
    piece('coin',(28,48,188,118),[(28,62),(62,32),(578,32),(608,62),(608,220),(578,252),(62,252),(28,220)],[(256,66,546,222)])
    piece('crew',(410,1160,550,1230),[(36,78),(76,40),(488,40),(528,80),(528,200),(488,242),(76,242),(36,202)],[(100,70,334,212)])
    def ring(q):
        cy,cx=273.,281.; y,x=np.mgrid[0:q.shape[0],0:q.shape[1]]; r=np.hypot(y-cy,x-cx); th=np.arctan2(y-cy,x-cx); m=(r>150)&(r<214); prof=np.stack([N.map_coordinates(q[...,i],[cy+rr*np.sin(np.linspace(2.75,3.5,40)),cx+rr*np.cos(np.linspace(2.75,3.5,40))],order=1).mean() for rr in range(145,222) for i in range(3)]).reshape(-1,3) if 0 else np.array([[N.map_coordinates(q[...,i],[cy+rr*np.sin(np.linspace(2.75,3.5,40)),cx+rr*np.cos(np.linspace(2.75,3.5,40))],order=1).mean() for i in range(3)] for rr in range(145,222)])
        for i in range(3): q[...,i]=np.where(m,np.interp(r,np.arange(145,222),prof[:,i]),q[...,i])
        return q
    piece('power',(25,1180,165,1315),[34,26,528,520],post=ring)
    # the yellow filling of the bar, long enough for a full one
    q=np.asarray(im.crop((210,35,545,130)).resize((1340,380),Image.LANCZOS)).astype(np.float32); f=q[222:292,152:1200].copy(); mid=N.gaussian_filter1d(q[222:292,400:760].mean(1),1.,axis=0)[:,None]; f[:,100:]=mid; f[:,-100:]=q[222:292,152:252][:,::-1]; a=(f[...,0]>150)*255.; a=N.gaussian_filter(N.binary_closing(a>0,iterations=3).astype(np.float32),1.2)*255; Image.fromarray(np.concatenate([np.clip(f,0,255),a[...,None]],-1).astype(np.uint8),'RGBA').resize((524,35),Image.LANCZOS).save(f'{O}/fill.png')
# --- sky: everything over the waterline that is not bridge, plate or flame
hor=319; S=A[:hor+1]; H,W=S.shape[:2]; m=np.zeros((H,W),bool); d=Image.new('L',(W,H),0); D=ImageDraw.Draw(d)
for r in((30,48,186,118),(212,36,546,130),(640,40,730,126)): D.rectangle(r,fill=255)
D.polygon([(228,168),(528,168),(530,215),(575,319),(180,319),(228,215)],fill=255); D.polygon([(536,262),(590,262),(592,319),(536,319)],fill=255)
m=np.asarray(d)>0; F=fill(S,m); rg=np.random.default_rng(3); n=sum(N.zoom(rg.normal(size=(int(H/s)+2,int(W/(s*2.4))+2)),(H/(int(H/s)+2),W/(int(W/(s*2.4))+2)),order=3)[:H,:W]*k for s,k in((46,1.),(22,.6),(11,.35),(5,.2))); soft=N.gaussian_filter(m.astype(np.float32),5)*m; y=np.arange(H)[:,None]/H; F=F*(1+(n*.06*soft*(1-y*.75))[...,None])
f_=800/np.tan(np.radians(30)); SH=int(round(2*np.tan(np.radians(33))*f_)); SW=int(round(SH*.53)); hy=SH/2-np.tan(np.radians(float(sys.argv[3]) if len(sys.argv)>3 else 19))*f_; k=1.2; T=Image.fromarray(np.clip(F,0,255).astype(np.uint8)).resize((int(W*k),int(H*k)),Image.LANCZOS); T=np.asarray(T).astype(np.float32)
py=int(round(hy))-T.shape[0]; px=(SW-T.shape[1])//2; o=np.pad(T,((max(py,0),0),(max(px,0),SW-T.shape[1]-max(px,0)),(0,0)),mode='reflect'); 
if py<0: o=o[-py:]
base=N.gaussian_filter1d(o[-8:].mean(0),30,axis=0); o=np.concatenate([o,np.repeat(base[None],SH-o.shape[0],0)]); Image.fromarray(np.clip(o,0,255).astype(np.uint8)).save(f'{O}/../sky.webp',quality=94); print('sky',o.shape,'horizon',hy,'haze',base[::190].round(0).tolist())
