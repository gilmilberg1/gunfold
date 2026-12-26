"""Italy under the insects' ship. Two steps round city_sky.py:
ship_italy.py clean PICTURE.jpg OUT.png     the picture without the ship, its beam and the flag on the tower; the mountain a little lower and further right
ship_italy.py ship PICTURE.jpg SKY.webp     the ship back in the finished sky, larger and lower, so that it shows round the interface, firing into the mountain"""
import sys,numpy as np
from PIL import Image,ImageDraw
from scipy import ndimage as N
what,src,out=sys.argv[1:4]; A=Image.open(src).convert('RGB'); U=1400
HULL=[(256,155),(285,120),(330,93),(365,78),(420,66),(470,62),(530,66),(590,90),(640,110),(682,142),(704,180),(716,214),(694,244),(655,270),(600,277),(520,276),(470,264),(420,242),(370,224),(330,202),(290,182)]
def mask(p,size,s,blur,k=3): m=Image.new('L',(size[0]*k,size[1]*k)); ImageDraw.Draw(m).polygon([(x*s*k,y*s*k) for x,y in p],fill=255); return N.gaussian_filter(np.asarray(m.resize(size,Image.LANCZOS)).astype(np.float32)/255,blur)
def fill(a,m):
    c=[(a*(~m)[...,None],(~m).astype(np.float32))]
    while min(c[-1][1].shape)>2:
        p,w=c[-1]; h_,w_=w.shape; p=np.pad(p,((0,h_%2),(0,w_%2),(0,0))); w=np.pad(w,((0,h_%2),(0,w_%2))); g=lambda q:N.gaussian_filter(q,.8,mode='nearest'); w=g(w); p=np.stack([g(p[...,i]) for i in range(3)],-1); c.append((p[::2,::2],w[::2,::2]))
    o=c[-1][0]/np.maximum(c[-1][1],1e-6)[...,None]
    for p,w in reversed(c[:-1]): up=np.asarray([N.zoom(o[...,i],(w.shape[0]/o.shape[0],w.shape[1]/o.shape[1]),order=1) for i in range(3)]).transpose(1,2,0); o=np.where(w[...,None]>1e-3,p/np.maximum(w,1e-3)[...,None],up)*np.clip(w*4,0,1)[...,None]+up*(1-np.clip(w*4,0,1))[...,None]
    return o
if what=='clean':
    im=A.resize((U,int(A.height*U/A.width)),Image.LANCZOS); a=np.asarray(im).astype(np.float32); H,W=a.shape[:2]; h=340; rg=np.random.default_rng(4)
    m=np.maximum.reduce([mask(HULL,(W,h),1,0),mask([(640,205),(665,205),(895,300),(885,325),(840,312),(640,235)],(W,h),1,0),mask([(212,118),(236,118),(236,184),(214,184)],(W,h),1,0)])>.02; m=N.binary_dilation(m,iterations=9)
    f=fill(a[:h],m); cl=sum(N.zoom(rg.normal(size=(h//s+3,W//(s*2)+3)),(h/(h//s+3),W/(W//(s*2)+3)),order=3)[:h,:W]*k for s,k in((46,1.),(20,.5),(9,.3))); w=N.gaussian_filter(m.astype(np.float32),4)[...,None]; a[:h]=a[:h]*(1-w)+(f*(1+cl[...,None]*.10)+rg.normal(0,1.5,f.shape))*w
    y,x=np.mgrid[0:H,0:W].astype(np.float32); s=lambda a_,b,v: (lambda t:t*t*(3-2*t))(np.clip((v-a_)/(b-a_),0,1))
    k=s(560,800,x)*(1-s(1010,1400,x))*(1-s(290,430,y)); a=np.stack([N.map_coordinates(a[...,i],[y-62*k,x-69*k],order=1,mode='mirror') for i in range(3)],-1); Image.fromarray(a.clip(0,255).astype('uint8')).save(out)
else:
    S=np.asarray(Image.open(out).convert('RGB')).astype(np.float32); h,w=S.shape[:2]; s=1.29; X0,Y0=356,196; bx=(250,56,722,284); t=A.width/U; q=A.crop([int(v*t) for v in bx]); size=(int((bx[2]-bx[0])*s),int((bx[3]-bx[1])*s)); c=np.asarray(q.resize(size,Image.LANCZOS)).astype(np.float32)
    al=mask([(x-bx[0],y-bx[1]) for x,y in HULL],size,s,4.0); c=c+.6*(c-np.stack([N.gaussian_filter(c[...,i],2.) for i in range(3)],-1)); hot=np.clip((c[...,:1]-c[...,2:]-70)/60,0,1); c=c*(1.22+.2*hot)
    X=X0-6; ys=slice(Y0,Y0+size[1]); xs=slice(X,X+size[0]); S[ys,xs]=S[ys,xs]*(1-al[...,None])+c*al[...,None]
    at=lambda x,y:(X0+(x-256)*s,Y0+(y-62)*s); p=np.array(at(650,220)); e=np.array((973.,300.)); yy,xx=np.mgrid[0:h,0:w].astype(np.float32); d=e-p; L=np.hypot(*d); d/=L; u=(xx-p[0])*d[0]+(yy-p[1])*d[1]; v=np.abs(-(xx-p[0])*d[1]+(yy-p[1])*d[0]); on=np.clip(u/6,0,1)*np.clip((L-u)/6,0,1)
    ray=(np.exp(-(v/5.)**2)*1.25+np.exp(-(v/15)**2)*.45)*on+np.exp(-((xx-e[0])**2+(yy-e[1])**2)/26**2)*.9+np.exp(-((xx-p[0])**2+(yy-p[1])**2)/16**2)*.9
    G=ray[...,None]*np.array([255,150,60]); S=255-(255-S)*(255-np.clip(G,0,255))/255; Image.fromarray(S.clip(0,255).astype('uint8')).save(out,quality=93)
