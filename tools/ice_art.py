"""The frozen world, out of gil's frozen bridge and frozen road: sky with the northern light, ice sea at the horizon, road. ice_art.py FOLDER OUT"""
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
# --- road: his square, then the same mirrored, then turned round, each melting into the next along a ragged edge
R=np.asarray(G('ice_a').resize((1024,1024),Image.LANCZOS)).astype(np.float32); big=N.gaussian_filter(R,(90,90,0),mode='wrap'); R=R+(big.mean((0,1))-big)*.45
T=[R,R[:,::-1],np.roll(R[::-1,::-1],300,0)]; ov=170; n=1024; L=np.zeros((3*n,n,3),np.float32)
for i in range(3): L[i*n:(i+1)*n]=T[i]
nz=N.gaussian_filter(rg.normal(size=(ov,n)),(9,14),mode='wrap'); nz=nz/nz.std()
for i in range(3):      # the first rows of each square fade out of what would have come next in the square before it
    was=T[i-1][:ov]; t=np.clip((np.linspace(-.35,1.35,ov)[:,None]+nz*.13-.5)*5+.5,0,1)[...,None]; L[i*n:i*n+ov]=was*(1-t)+T[i][:ov]*t
Image.fromarray(np.clip(L,0,255).astype(np.uint8)).save(f'{O}/road.webp',quality=90); print('road',L.mean((0,1)),'join',np.abs(L[0]-L[-1]).mean(),np.abs(L[500]-L[501]).mean())
# --- sky, sun, mountains and the far sea, with the bridge taken out
E=G('ice_c').resize((1449,2576),Image.LANCZOS); s_=1449/1125; W,H=1449,1000; A=np.asarray(E.crop((0,0,W,H))).astype(np.float32); d=Image.new('L',(W,H),0); I=ImageDraw.Draw(d); P=lambda pts,w=None: I.polygon([(x*s_,y*s_) for x,y in pts],fill=255) if w is None else I.line([(x*s_,y*s_) for x,y in pts],fill=255,width=int(w*s_),joint='curve')
P([(346,250),(398,250),(398,274),(728,272),(728,250),(778,250),(790,340),(850,470),(935,572),(1015,645),(1125,722),(1125,800),(0,800),(0,775),(60,735),(150,640),(215,565),(262,500),(300,440),(334,340)])
m=N.binary_dilation(np.asarray(d)>0,iterations=16); F=fill(A,m); hz=480*s_
sm=np.stack([N.gaussian_filter(F[...,i],(7,22)) for i in range(3)],-1); wm=N.gaussian_filter(m.astype(np.float32),6)[...,None]*m[...,None]; cl=sum(N.zoom(rg.normal(size=(int(H/a)+2,int(W/(a*2.6))+2)),(H/(int(H/a)+2),W/(int(W/(a*2.6))+2)),order=3)[:H,:W]*k for a,k in((60,1.),(28,.6),(13,.35),(6,.2))); y=np.arange(H)[:,None]/hz; F=F*(1-wm)+(sm*(1+cl[...,None]*.10*np.clip(1.1-y,0,1)[...,None]))*wm
# the sea near the horizon: what shows beside the bridge, mirrored inwards from each side
h0=int(hz)+2; ww=int(150*s_); xs=np.arange(W); tri=lambda v: ww-1-np.abs((v%(2*ww-2))-(ww-1)); LL=A[h0:825,ww-1-tri(xs)]; RR=A[h0:825,W-ww+tri(W-1-xs)]; t=np.clip((xs/W-.15)/.16,0,1)[None,:,None]; t=t*t*(3-2*t); sea=LL*(1-t)+RR*t
low=lambda q:np.stack([N.gaussian_filter(q[...,i],(6,60)) for i in range(3)],-1); wl=np.clip((np.arange(825-h0)/26.),0,1)[:,None,None]; keep=np.clip(N.gaussian_filter(m[h0:825].astype(np.float32),4),0,1)[...,None]; base=low(F[h0:825]); mix=base*.35+low(sea)*.65+(sea-low(sea)); F[h0:825]=F[h0:825]*(1-keep*wl)+mix*keep*wl; F[825:]=F[824:824-(H-825):-1]
F+=rg.normal(0,1.2,F.shape); k=1336/W; out=Image.fromarray(np.clip(F,0,255).astype(np.uint8)).resize((1336,int(H*k)),Image.LANCZOS); f_=1260/np.tan(np.radians(33)); row=1260-np.tan(np.radians(19))*f_; top=row-hz*k; print('sky wants its horizon at',row,'has',hz*k,'of',out.size)
o=np.asarray(out); o=np.concatenate([o[:max(int(round(top)),0)][::-1],o]) if top>0 else o[int(round(-top)):]; Image.fromarray(o).save(f'{O}/sky.webp',quality=93); print('sky',o.shape,'part',o.shape[0]/2520,'waterline',row/o.shape[0])

