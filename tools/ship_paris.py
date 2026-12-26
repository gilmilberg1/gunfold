"""Paris under the metal ship, whose beam breaks the Eiffel Tower. Two steps round city_sky.py:
ship_paris.py clean PICTURE.jpg OUT.png     the picture without the ship, its beam and the fighters; the tower a little lower, so that the hit shows under the interface
ship_paris.py ship PICTURE.jpg SKY.webp     the ship back in the finished sky, smaller, lower and tilted towards the tower. The beam itself is drawn by the game (shaders/skybeam); prints where it starts and ends"""
import sys,numpy as np
from PIL import Image,ImageDraw
from scipy import ndimage as N
what,src,out=sys.argv[1:4]; A=Image.open(src).convert('RGB'); U=1300; t=A.width/U
HULL=[(478,178),(486,150),(505,118),(530,104),(556,112),(552,74),(556,40),(576,18),(606,22),(640,34),(676,44),(684,0),(985,0),(1000,30),(1040,34),(1090,62),(1140,96),(1176,130),(1188,168),(1150,150),(1090,134),(1060,150),(1050,182),(1040,240),(1010,276),(960,298),(918,298),(944,262),(900,214),(880,240),(860,280),(820,310),(784,308),(752,284),(736,250),(712,282),(706,232),(668,256),(644,274),(622,262),(628,214),(640,190),(612,182),(590,160),(560,124),(530,120)]
EYE,HIT=(762,146),(298,330); S0=.72; TURN=17.
def mask(p,size,s,blur,k=3,o=(0,0)): m=Image.new('L',(size[0]*k,size[1]*k)); ImageDraw.Draw(m).polygon([((x-o[0])*s*k,(y-o[1])*s*k) for x,y in p],fill=255); return N.gaussian_filter(np.asarray(m.resize(size,Image.LANCZOS)).astype(np.float32)/255,blur)
sys.path.insert(0,__file__.rsplit('/',1)[0])
def fill(a,m):
    c=[(a*(~m)[...,None],(~m).astype(np.float32))]
    while min(c[-1][1].shape)>2:
        p,w=c[-1]; h_,w_=w.shape; p=np.pad(p,((0,h_%2),(0,w_%2),(0,0))); w=np.pad(w,((0,h_%2),(0,w_%2))); g=lambda q:N.gaussian_filter(q,.8,mode='nearest'); w=g(w); p=np.stack([g(p[...,i]) for i in range(3)],-1); c.append((p[::2,::2],w[::2,::2]))
    o=c[-1][0]/np.maximum(c[-1][1],1e-6)[...,None]
    for p,w in reversed(c[:-1]): up=np.asarray([N.zoom(o[...,i],(w.shape[0]/o.shape[0],w.shape[1]/o.shape[1]),order=1) for i in range(3)]).transpose(1,2,0); o=np.where(w[...,None]>1e-3,p/np.maximum(w,1e-3)[...,None],up)*np.clip(w*4,0,1)[...,None]+up*(1-np.clip(w*4,0,1))[...,None]
    return o
if what=='clean':
    im=A.resize((U,int(A.height/t)),Image.LANCZOS); a=np.asarray(im).astype(np.float32); H,W=a.shape[:2]; h=470; rg=np.random.default_rng(4)
    grow=[(x+(x-800)*.05,y+(y-120)*.06) for x,y in HULL]; ray=[(330,292),(740,120),(770,160),(700,205),(345,345)]; m=np.maximum.reduce([mask(q,(W,h),1,0) for q in(grow,ray,[(540,280),(582,280),(582,302),(540,302)],[(1118,258),(1196,258),(1196,292),(1118,292)],[(1184,356),(1226,356),(1226,380),(1184,380)],[(690,0),(1000,0),(1000,30),(690,30)],[(468,192),(474,140),(500,104),(560,94),(640,60),(640,200),(520,250),(400,300),(500,190)])])>.02; m=N.binary_dilation(m,iterations=9)
    f=fill(a[:h],m); cl=sum(N.zoom(rg.normal(size=(h//s+3,W//(s*2)+3)),(h/(h//s+3),W/(W//(s*2)+3)),order=3)[:h,:W]*k for s,k in((60,1.),(28,.6),(12,.35))); w=N.gaussian_filter(m.astype(np.float32),5)[...,None]; a[:h]=a[:h]*(1-w)+(f*(1+cl[...,None]*.09)+rg.normal(0,1.5,f.shape))*w
    y,x=np.mgrid[0:H,0:W].astype(np.float32); s=lambda a_,b,v: (lambda q:q*q*(3-2*q))(np.clip((v-a_)/(b-a_),0,1))
    k=(1-s(365,520,x))*(1-s(455,640,y)); a=np.stack([N.map_coordinates(a[...,i],[y-70*k,x],order=1,mode='mirror') for i in range(3)],-1); Image.fromarray(a.clip(0,255).astype('uint8')).save(out)
else:
    left=float(sys.argv[4]); S=np.asarray(Image.open(out).convert('RGB')).astype(np.float32); h,w=S.shape[:2]; f=w/U; top=22.; hit=(HIT[0]*f+left*w,(HIT[1]+70)*f+top); eye=(900.,391.)
    bx=(470,0,1200,320); s=S0*f; q=A.crop([int(v*t) for v in bx]); size=(int((bx[2]-bx[0])*s),int((bx[3]-bx[1])*s)); c=np.asarray(q.resize(size,Image.LANCZOS)).astype(np.float32); al=mask(HULL,size,s,1.6,o=bx[:2]); yy=np.mgrid[0:size[1],0:size[0]][0]; al*=np.clip(yy/(46*s),0,1)**1.3          # it comes out of the clouds
    c=c+.5*(c-np.stack([N.gaussian_filter(c[...,i],2.) for i in range(3)],-1)); im=Image.fromarray(np.dstack([c.clip(0,255),al*255]).astype('uint8')); P=900; big=Image.new('RGBA',(2*P,2*P)); big.paste(im,(int(P-(EYE[0]-bx[0])*s),int(P-(EYE[1]-bx[1])*s))); a=np.asarray(big).astype(np.float32); a[...,:3]*=a[...,3:]/255; big=Image.fromarray(a.clip(0,255).astype('uint8')).rotate(-TURN,Image.BICUBIC); a=np.asarray(big).astype(np.float32)
    x0,y0=int(P-eye[0]),int(P-eye[1]); a=a[y0:y0+h,x0:x0+w]; S=S*(1-a[...,3:]/255)+a[...,:3]*.94; Image.fromarray(S.clip(0,255).astype('uint8')).save(out,quality=93); print('hit',[round(v) for v in hit],'eye',[round(v) for v in eye])
