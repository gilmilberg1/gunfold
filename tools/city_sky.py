"""The sky and the ruined skyline behind the bridge, out of one of gil's city pictures: his bridge is taken out, and the landmarks are moved
inwards so that a narrow phone sees them beside ours. city_sky.py PICTURE.jpg OUT.webp LEFT RIGHT QUAY [lamps] [haze]
LEFT, RIGHT: how far the two sides move in, as parts of the width; QUAY: where the water begins, in a picture 1125 wide; haze: only haze where his bridge hid the city"""
import sys,numpy as np
from PIL import Image,ImageDraw
from scipy import ndimage as N
sys.path.insert(0,__file__.rsplit('/',1)[0]); src,out,SL,SR=sys.argv[1],sys.argv[2],float(sys.argv[3]),float(sys.argv[4]); rg=np.random.default_rng(5)
def fill(a,m):
    c=[(a*(~m)[...,None],(~m).astype(np.float32))]
    while min(c[-1][1].shape)>2:
        p,w=c[-1]; h_,w_=w.shape; p=np.pad(p,((0,h_%2),(0,w_%2),(0,0))); w=np.pad(w,((0,h_%2),(0,w_%2))); g=lambda q:N.gaussian_filter(q,.8,mode='nearest'); w=g(w); p=np.stack([g(p[...,i]) for i in range(3)],-1); c.append((p[::2,::2],w[::2,::2]))
    o=c[-1][0]/np.maximum(c[-1][1],1e-6)[...,None]
    for p,w in reversed(c[:-1]): up=np.asarray([N.zoom(o[...,i],(w.shape[0]/o.shape[0],w.shape[1]/o.shape[1]),order=1) for i in range(3)]).transpose(1,2,0); o=p+up*(1-np.clip(w,0,1))[...,None] if p is c[0][0] else np.where(w[...,None]>1e-3,p/np.maximum(w,1e-3)[...,None],up)*np.clip(w*4,0,1)[...,None]+up*(1-np.clip(w*4,0,1))[...,None]
    return o
E_=Image.open(src).convert('RGB').resize((1449,2576),Image.LANCZOS); s=1449/1125; W,H=1449,1000; A=np.asarray(E_.crop((0,0,W,H))).astype(np.float32); d=Image.new('L',(W,H),0); I=ImageDraw.Draw(d); L=lambda p:[(x*s,y*s) for x,y in p]
I.polygon(L([(346,250),(398,250),(398,274),(728,272),(728,250),(778,250),(790,340),(850,470),(935,572),(1015,645),(1125,722),(1125,800),(0,800),(0,775),(60,735),(150,640),(215,565),(262,500),(300,440),(334,340)]),fill=255)
if 'lamps' in sys.argv:          # street lamps on his bridge, in front of the city
    d2=Image.new('L',(W,H),0); I=ImageDraw.Draw(d2)
    q=lambda x,y:(x*.756*1.488,(y*.756+90)*1.488)
    for p in ([(174,440),(174,306),(182,298),(224,300)],[(820,440),(820,300),(808,293),(772,297)]): I.line(L([q(*z) for z in p]),fill=255,width=22)
    for x,y in((225,322),(769,318)): X,Y=q(x,y); I.ellipse([(X-24)*s,(Y-30)*s,(X+24)*s,(Y+28)*s],fill=255)
    A=fill(A,N.binary_dilation(np.asarray(d2)>0,iterations=5))
m=N.binary_dilation(np.asarray(d)>0,iterations=13); F=fill(A,m); hz=480*s; quay=int(float(sys.argv[5])*s)
soft=np.stack([N.gaussian_filter(F[...,i],(5,16)) for i in range(3)],-1); wm=N.gaussian_filter(m.astype(np.float32),5)[...,None]*m[...,None]
cl=sum(N.zoom(rg.normal(size=(int(H/a)+2,int(W/(a*2.6))+2)),(H/(int(H/a)+2),W/(int(W/(a*2.6))+2)),order=3)[:H,:W]*k for a,k in((60,1.),(28,.6),(13,.35),(6,.2))); y=np.arange(H)[:,None]/hz; F=F*(1-wm)+(soft*(1+cl[...,None]*.08*np.clip(1.15-y,0,1)[...,None]))*wm
# where his bridge hid the city, more of the same city stands in the haze: the left end of it, turned over and over
ww=int(166*s); xs=np.arange(W); tri=lambda v: ww-1-np.abs((v%(2*ww-2))-(ww-1)); c0=int(330*s); city=A[c0:quay,tri(xs+int(40*s))]; mid=np.abs(xs/W-.5); hazy=np.interp(mid,[0,.12,.30,.5],[.90,.86,.42,.30])[None,:,None]
up=np.interp(np.arange(c0,quay)/s,[330,470,596],[0,1,1])[:,None,None]; q_=wm[c0:quay]*up*('haze' not in sys.argv); F[c0:quay]=F[c0:quay]*(1-q_)+(city*(1-hazy)+F[c0:quay]*hazy)*q_
# the water under the bridge: what shows at the two sides, mirrored inwards
ww=int(118*s); xs=np.arange(W); tri=lambda v: ww-1-np.abs((v%(2*ww-2))-(ww-1)); h0,h1=quay,int(655*s); LL=A[h0:h1,ww-1-tri(xs)]; RR=A[h0:h1,W-ww+tri(W-1-xs)]; t=np.clip((xs/W-.3)/.4,0,1)[None,:,None]; t=t*t*(3-2*t); sea=LL*(1-t)+RR*t
low=lambda q:np.stack([N.gaussian_filter(q[...,i],(6,60)) for i in range(3)],-1); keep=np.clip(N.gaussian_filter(m[h0:h1].astype(np.float32),4),0,1)[...,None]*np.clip(np.arange(h1-h0)/10.,0,1)[:,None,None]; mix=low(F[h0:h1])*.3+low(sea)*.7+(sea-low(sea)); F[h0:h1]=F[h0:h1]*(1-keep)+mix*keep; n=H-h1; F[h1:]=F[h1-1-(np.arange(n)%(h1-h0))]
# the two sides move in; the haze in the middle gives way
x=np.arange(W)/W; a0,a1=.30,.70; q=np.interp(x,[0,SL,a0+SL,a1-SR,1-SR,1],[SL,0,a0,a1,1,1-SR]); q=np.interp(x,[0,SL,a0+SL,a1-SR,1-SR,1],[SL*1.0,0.0,a0,a1,1.0,1-SR]); X=np.broadcast_to(np.clip(q*W,0,W-1),(H,W)); Y=np.broadcast_to(np.arange(H)[:,None],(H,W)).astype(float); F=np.stack([N.map_coordinates(F[...,i],[Y,X],order=1,mode='nearest') for i in range(3)],-1)
F+=rg.normal(0,1.2,F.shape); k=1336/W; o=Image.fromarray(np.clip(F,0,255).astype(np.uint8)).resize((1336,int(H*k)),Image.LANCZOS); f_=1260/np.tan(np.radians(33)); row=1260-np.tan(np.radians(19))*f_; top=row-hz*k; o=np.asarray(o); o=np.concatenate([o[:int(round(top))][::-1],o]) if top>0 else o[int(round(-top)):]
o=o[:944] if o.shape[0]>=944 else np.concatenate([o,o[-1:-(944-o.shape[0])-1:-1]]); Image.fromarray(o).save(out,quality=93); print(o.shape,'horizon',row)
