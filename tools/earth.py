"""The planet for the globe screen: NASA's Blue Marble with the relief of the shaded relief map, both from matplotlib's basemap-data, borders from
Natural Earth (public domain, out of geopandas). earth.py BASEMAP_DATA_DIR NATURALEARTH_SHP OUT"""
import sys,struct,numpy as np
from PIL import Image,ImageDraw
from scipy import ndimage as N
Image.MAX_IMAGE_PIXELS=None; D,S,O=sys.argv[1:4]
bm=Image.open(f'{D}/bmng.jpg').convert('RGB'); sr=Image.open(f'{D}/shadedrelief.jpg').convert('RGB')
def look(box,w,h):
    f=lambda i: np.asarray(i.resize((w,h),Image.LANCZOS,box=((box[0]+180)/360*i.width,(90-box[3])/180*i.height,(box[2]+180)/360*i.width,(90-box[1])/180*i.height))).astype(np.float32)/255
    a=f(bm); r=f(sr).mean(-1); land=np.clip((a[...,0]*1.25-a[...,2]+.03)*9+ (a.min(-1)>.55),0,1); shade=np.clip(1+(r-N.gaussian_filter(r,(h/60,w/60)))*3.2,.45,1.7); land=N.gaussian_filter(land,.7)
    v=a.mean(-1,keepdims=True); c=a**.80*1.12; c=c*(1-land[...,None])*np.array([.50,.66,.72])+(v**.8+(c-v**.8)*.80)*np.array([1.12,1.02,.86])*shade[...,None]*land[...,None]; coast=np.exp(-(N.distance_transform_edt(land<.5)/(w/520))**1.0)*(land<.5); return np.clip(c+coast[...,None]*np.array([.05,.13,.17]),0,1)
Image.fromarray((look((-180,-90,180,90),2048,1024)*255).astype('uint8')).save(f'{O}/earth.webp',quality=90)
E=(-16,33,40,64); W,H=1024,832; Image.fromarray((look(E,W,H)*255).astype('uint8')).save(f'{O}/europe.webp',quality=91)
# borders: the five countries, each in a channel of its own (Britain and Greece share one: one lies north, the other south)
b=open(S,'rb').read(); dbf=open(S[:-3]+'dbf','rb').read(); n,hs,rs=struct.unpack('<IHH',dbf[4:12]); fl=[]; p=32
while dbf[p]!=13: fl.append((dbf[p:p+11].split(bytes(1))[0].decode(),dbf[p+16])); p+=32
rec=[]
for i in range(n):
    q=hs+i*rs+1; r={}
    for name,l in fl: r[name]=dbf[q:q+l].decode('utf8','ignore').strip(); q+=l
    rec.append(r)
want={'United Kingdom':0,'France':1,'Italy':2,'Romania':3,'Greece':0}; K=3; ch=[Image.new('L',(W*K,H*K),0) for _ in range(4)]; p=100; i=0
while p<len(b):
    l=struct.unpack('>i',b[p+4:p+8])[0]*2; c=b[p+8:p+8+l]; name=rec[i].get('name') or rec[i].get('NAME'); p+=8+l; i+=1
    if name not in want: continue
    np_,nt=struct.unpack('<ii',c[36:44]); parts=list(struct.unpack(f'<{np_}i',c[44:44+4*np_]))+[nt]; P=np.frombuffer(c[44+4*np_:44+4*np_+16*nt],'<f8').reshape(-1,2)
    for a,e in zip(parts,parts[1:]): ImageDraw.Draw(ch[want[name]]).polygon([((x-E[0])/(E[2]-E[0])*W*K,(E[3]-y)/(E[3]-E[1])*H*K) for x,y in P[a:e]],fill=255)
m=np.stack([N.gaussian_filter(np.asarray(q.resize((W//2,H//2),Image.BOX)).astype(np.float32),1.2) for q in ch],-1); Image.fromarray(m.astype('uint8'),'RGBA').save(f'{O}/lands.png'); print([int((m[...,j]>127).sum()) for j in range(4)])
# clouds: noise on the sphere itself, so that there is no seam and no pinch
w,h=1024,512; lo,la=np.meshgrid((np.arange(w)+.5)/w*2*np.pi,(np.arange(h)+.5)/h*np.pi-np.pi/2); X=np.stack([np.cos(la)*np.cos(lo),np.sin(la)*1.6,np.cos(la)*np.sin(lo)],-1); rg=np.random.default_rng(4); V=rg.normal(size=(64,64,64)).astype(np.float32)
def nz(q,s): return N.map_coordinates(V,[(q[...,i]*s+17*i+s)%64 for i in range(3)],order=1,mode='grid-wrap')
warp=X+.16*np.stack([nz(X,3.1),nz(X,3.7),nz(X,4.3)],-1); c=sum(nz(warp,s)*a for s,a in((3.4,1.),(7,.62),(14,.40),(29,.26),(58,.17))); c=np.clip((c-.35)/1.5,0,1)**1.2; Image.fromarray((c*255).astype('uint8')).save(f'{O}/clouds.png',optimize=True)
