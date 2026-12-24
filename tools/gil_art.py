"""Cuts the three pictures gil made (empty bridge, road from above, interface sheet) into what the game loads. gil_art.py FOLDER OUT"""
import sys,glob,numpy as np
from PIL import Image,ImageDraw,ImageFilter
from scipy import ndimage as N
D,O=sys.argv[1:3]; G=lambda k:Image.open(glob.glob(f'{D}/*{k}.jpg')[0]).convert('RGB'); rg=np.random.default_rng(5)
def fill(a,m):
    c=[(a*(~m)[...,None],(~m).astype(np.float32))]
    while min(c[-1][1].shape)>2:
        p,w=c[-1]; h_,w_=w.shape; p=np.pad(p,((0,h_%2),(0,w_%2),(0,0))); w=np.pad(w,((0,h_%2),(0,w_%2))); g=lambda q:N.gaussian_filter(q,.8,mode='nearest'); w=g(w); p=np.stack([g(p[...,i]) for i in range(3)],-1); w2=w[::2,::2]; p2=p[::2,::2]; k=np.maximum(w2,1e-6); f=np.minimum(w2*4,1); c.append((p2/k[...,None]*f[...,None],f))
    out=c[-1][0]/np.maximum(c[-1][1],1e-6)[...,None]
    for p,w in reversed(c[:-1]): up=np.asarray([N.zoom(out[...,i],(w.shape[0]/out.shape[0],w.shape[1]/out.shape[1]),order=1) for i in range(3)]).transpose(1,2,0); out=p+up*(1-w)[...,None]
    return out
# --- interface: everything stands on flat magenta
S=G('839'); q=np.asarray(S).astype(np.float32); mag=np.minimum(q[...,0],q[...,2])-q[...,1]; al=1-np.clip((mag-24)/150,0,1); al=N.gaussian_filter(al,.6); al=np.clip((al-.45)/.5,0,1)
c=q.copy(); over=np.maximum(mag-6,0)*(al<.995); c[...,0]-=over; c[...,2]-=over; sheet=np.concatenate([np.clip(c,0,255),al[...,None]*255],-1)
def cut(name,b,size,fix=None):
    a=sheet[int(b[1]*1.248):int(b[3]*1.248),int(b[0]*1.248):int(b[2]*1.248)].copy(); a=fix(a) if fix else a; pm=a.copy(); pm[...,:3]*=pm[...,3:]/255; im=np.stack([np.asarray(Image.fromarray(pm[...,i]).resize(size,Image.LANCZOS)) for i in range(4)],-1); im[...,:3]/=np.maximum(im[...,3:]/255,1e-3); r=Image.fromarray(np.clip(im,0,255).astype(np.uint8),'RGBA')
    if name: r.save(f'{O}/ui/{name}.png'); print(name,r.size)
    return r
cut('coin',(80,322,420,462),(340,140)); cut('level',(485,294,1129,492),(670,206)); cut('pause',(1741,304,1921,480),(180,176)); cut('crew',(530,866,858,1002),(290,120))
def ring(a):
    h,w=a.shape[:2]; cy,cx=(935-800)*1.248,(251.5-112)*1.248; y,x=np.mgrid[0:h,0:w]; r=np.hypot(y-cy,x-cx); th=np.linspace(np.radians(150),np.radians(210),60); rr=np.arange(84,142)
    pr=np.array([[N.map_coordinates(a[...,i],[cy+k*np.sin(th),cx+k*np.cos(th)],order=1).mean() for i in range(3)] for k in rr]); m=(r>88)&(r<137)&(x>cx-60)
    for i in range(3): a[...,i]=np.where(m,np.interp(r,rr,pr[:,i]),a[...,i])
    return a
cut('power',(112,800,391,1070),(280,271),ring)
posts=Image.new('RGBA',(512,512),(0,0,0,0))
for k,(x0,x1) in enumerate(((964,1015),(1367,1418),(1480,1531),(1884,1935))): posts.paste(cut('',(x0,784,x1,1094),(84,511)),(k*128+22,0))
p=np.asarray(posts).astype(np.float32); m=p[...,3]<8; rgb=fill(p[...,:3],m); Image.fromarray(np.concatenate([np.where(m[...,None],rgb,p[...,:3]),p[...,3:]],-1).clip(0,255).astype(np.uint8),'RGBA').save(f'{O}/posts.png')
# --- road: his square, then the same mirrored, then turned round, each melting into the next along a ragged edge
R=np.asarray(G('840').resize((1024,1024),Image.LANCZOS)).astype(np.float32); big=N.gaussian_filter(R,(90,90,0),mode='wrap'); R=R+(big.mean((0,1))-big)*.45
T=[R,R[:,::-1],np.roll(R[::-1,::-1],300,0)]; ov=170; n=1024; L=np.zeros((3*n,n,3),np.float32)
for i in range(3): L[i*n:(i+1)*n]=T[i]
nz=N.gaussian_filter(rg.normal(size=(ov,n)),(9,14),mode='wrap'); nz=nz/nz.std()
for i in range(3):      # the first rows of each square fade out of what would have come next in the square before it
    was=T[i-1][:ov]; t=np.clip((np.linspace(-.35,1.35,ov)[:,None]+nz*.13-.5)*5+.5,0,1)[...,None]; L[i*n:i*n+ov]=was*(1-t)+T[i][:ov]*t
Image.fromarray(np.clip(L,0,255).astype(np.uint8)).save(f'{O}/road.webp',quality=90); print('road',L.mean((0,1)),'join',np.abs(L[0]-L[-1]).mean(),np.abs(L[500]-L[501]).mean())
# --- sky, sun, mountains and the far sea, with the bridge taken out
E=G('841'); s_=1449/1125; W,H=1449,1000; A=np.asarray(E.crop((0,0,W,H))).astype(np.float32); d=Image.new('L',(W,H),0); I=ImageDraw.Draw(d); P=lambda pts,w=None: I.polygon([(x*s_,y*s_) for x,y in pts],fill=255) if w is None else I.line([(x*s_,y*s_) for x,y in pts],fill=255,width=int(w*s_),joint='curve')
P([(346,250),(398,250),(398,274),(728,272),(728,250),(778,250),(790,340),(850,470),(935,572),(1015,645),(1125,722),(1125,800),(0,800),(0,775),(60,735),(150,640),(215,565),(262,500),(300,440),(334,340)])
m=N.binary_dilation(np.asarray(d)>0,iterations=5); F=fill(A,m); hz=480*s_
sm=np.stack([N.gaussian_filter(F[...,i],(7,22)) for i in range(3)],-1); wm=N.gaussian_filter(m.astype(np.float32),6)[...,None]*m[...,None]; cl=sum(N.zoom(rg.normal(size=(int(H/a)+2,int(W/(a*2.6))+2)),(H/(int(H/a)+2),W/(int(W/(a*2.6))+2)),order=3)[:H,:W]*k for a,k in((60,1.),(28,.6),(13,.35),(6,.2))); y=np.arange(H)[:,None]/hz; F=F*(1-wm)+(sm*(1+cl[...,None]*.10*np.clip(1.1-y,0,1)[...,None]))*wm
# the sea near the horizon: what shows beside the bridge, mirrored inwards from each side
h0=int(hz)+2; ww=int(150*s_); xs=np.arange(W); tri=lambda v: ww-1-np.abs((v%(2*ww-2))-(ww-1)); LL=A[h0:825,ww-1-tri(xs)]; RR=A[h0:825,W-ww+tri(W-1-xs)]; t=np.clip((xs/W-.32)/.36,0,1)[None,:,None]; t=t*t*(3-2*t); sea=LL*(1-t)+RR*t
low=lambda q:np.stack([N.gaussian_filter(q[...,i],(6,60)) for i in range(3)],-1); wl=np.clip((np.arange(825-h0)/26.),0,1)[:,None,None]; keep=np.clip(N.gaussian_filter(m[h0:825].astype(np.float32),4),0,1)[...,None]; base=low(F[h0:825]); mix=base*.35+low(sea)*.65+(sea-low(sea)); F[h0:825]=F[h0:825]*(1-keep*wl)+mix*keep*wl; F[825:]=F[824:824-(H-825):-1]
F+=rg.normal(0,1.2,F.shape); k=1336/W; out=Image.fromarray(np.clip(F,0,255).astype(np.uint8)).resize((1336,int(H*k)),Image.LANCZOS); f_=1260/np.tan(np.radians(33)); row=1260-np.tan(np.radians(19))*f_; top=row-hz*k; print('sky wants its horizon at',row,'has',hz*k,'of',out.size)
o=np.asarray(out); o=np.concatenate([o[:max(int(round(top)),0)][::-1],o]) if top>0 else o[int(round(-top)):]; Image.fromarray(o).save(f'{O}/sky.webp',quality=93); print('sky',o.shape,'part',o.shape[0]/2520,'waterline',row/o.shape[0])

# --- his fuel truck on green: whole, burnt out, and five pieces that fly
t=np.asarray(Image.open(glob.glob(f'{D}/truck_green.jpg')[0]).convert('RGB')).astype(np.float32)[75:950,268:757]; r,gg,b=t[...,0],t[...,1],t[...,2]; ex=gg-np.maximum(r,b)
al=1-np.clip((ex-22)/90,0,1); al=np.clip((N.gaussian_filter(al,.6)-.35)/.55,0,1); c=t.copy(); c[...,1]=np.minimum(gg,np.maximum(r,b)*1.0+3)     # no green left in the gaps or along the edges
def put(rgb,al,name,size):
    pm=np.concatenate([rgb*al[...,None],al[...,None]*255],-1).astype(np.float32); im=np.stack([np.asarray(Image.fromarray(pm[...,i]).resize(size,Image.LANCZOS)) for i in range(4)],-1); a=np.clip(im[...,3:],0,255); q=im[...,:3]/np.maximum(a/255,1e-3); solid=a[...,0]>150; w=N.gaussian_filter(solid.astype(np.float32),3)+1e-6; f=np.stack([N.gaussian_filter(q[...,i]*solid,3)/w for i in range(3)],-1); q=np.where(a>90,q,f); Image.fromarray(np.concatenate([np.clip(q,0,255),a],-1).astype(np.uint8),'RGBA').save(f'{O}/{name}.png'); print(name,size)
put(c,al,'truck',(286,512))
h,w=al.shape; n=sum(N.zoom(rg.normal(size=(h//s+3,w//s+3)),(h/(h//s+3),w/(w//s+3)),order=3)[:h,:w]*k for s,k in((60,1.),(26,.7),(11,.4),(5,.2))); n/=n.std(); y=np.arange(h)[:,None]/h
eat=np.clip((n*.09+(y-.23))*14+.5,0,1); lum=c.mean(-1,keepdims=True); burnt=lum*np.array([.62,.56,.52])*(.55+.45*np.clip(n[...,None]*.5+.6,0,1)); glow=np.exp(-((n*.09+(y-.23))*22)**2)*(y<.6); hot=np.clip(glow+.5*np.exp(-((n-1.1)*7)**2)*(y>.25),0,1)[...,None]; lb,k_=N.label(al*eat>.5); keep=lb==1+int(np.argmax(N.sum(al*eat>.5,lb,range(1,k_+1)))); eat=eat*N.binary_dilation(keep,iterations=2)
put(burnt*(1-hot)+np.array([255,120,28])*hot,al*eat,'truck_burnt',(286,512))
P=[(20,795,102,868),(447,375,479,447),(92,465,398,640),(194,90,292,140),(382,570,477,730)]; o=np.zeros((128,640,4),np.float32)
for i,(x0,y0,x1,y1) in enumerate(P):
    q=c[y0:y1,x0:x1]*.62+np.array([18,9,3]); a=al[y0:y1,x0:x1]*255; k=min(120/(x1-x0),120/(y1-y0)); W_,H_=int((x1-x0)*k),int((y1-y0)*k); im=np.stack([np.asarray(Image.fromarray(np.dstack([q,a])[...,j].astype(np.float32)).resize((W_,H_),Image.LANCZOS)) for j in range(4)],-1); o[64-H_//2:64-H_//2+H_,i*128+64-W_//2:i*128+64-W_//2+W_]=im
Image.fromarray(np.clip(o,0,255).astype(np.uint8),'RGBA').save(f'{O}/truck_parts.png')
