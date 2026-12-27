"""One of gil's creature sheets (4 x 3 poses on magenta) made into a sheet for the game.
creature_sheet.py SRC OUT.png POSES [tall=256] [core=blue|green|orange] [json=FILE:key] [fall] [crab] [stomp] [bug] [emperor] [head] [solid] [warm] [ivory] [bronze] [stride] [size=1]
stride: the poses are a whole stride, nothing is turned over for the other half.
ivory: bone white with red, nothing blue on it.
warm: it has reds and oranges of its own.
legs: one on two slender legs. bug, emperor: other bodies whose legs step by turns. solid: what was painted half see-through is made whole. size: how large it stands on the road.
head: the figure is held by the middle of its head, for one whose arms or shields would mislead.
crab: drawn on many legs of which only the foremost moves: the outer legs are made to step too, by turns. stomp: a heavy one on two legs, whose feet are lifted higher and whose arms swing.
POSES: the poses in their order, e.g. 5,9,8,6,7,3; an m turns one over (m5). For a run they are half a stride: the game shows the other half turned over.
cells=CxR: another number of poses in the picture. centre: the figure is held by the middle of its cell. walk=N: only the first N poses step, six to a whole stride (tools/break_sheet.py).
Writes under "creatures" in FILE how the sheet is laid out. The feet stand at the same height in every cell."""
import sys,json,numpy as np
from PIL import Image,ImageFilter
from scipy import ndimage as N
from scipy.spatial import ConvexHull
src,out,poses=sys.argv[1:4]; opt=dict(a.split('=',1) if '=' in a else (a,'1') for a in sys.argv[4:]); TALL=int(opt.get('tall',256)); FALL='fall' in opt; K=3; PX=296/1.79/float(opt.get('size',1))      # source pixels to a metre
im=Image.open(src).convert('RGB'); a=np.asarray(im.resize((im.width*K,im.height*K),Image.LANCZOS),np.float32)/255; r,g,b=a[...,0],a[...,1],a[...,2]
m=np.minimum(r,b)-g; al=np.clip(1-(m-.14)/.5,0,1); key=np.array([.99,.02,.98]); c=(a-(1-al[...,None])*key)/np.maximum(al[...,None],.1)
c[...,0]=c[...,0] if 'warm' in opt else np.minimum(c[...,0],np.maximum(c[...,1]*(1.36 if 'bronze' in opt else 1.22)+.02,0)); blue=c[...,2]>c[...,0]+.06; c[...,2]=np.where(blue,c[...,2],np.minimum(c[...,2],np.maximum(c[...,0],c[...,1])*1.06+.02)); c[...,2]=np.minimum(c[...,2],c[...,1]*1.04+.03) if 'ivory' in opt else c[...,2]; ex=np.clip(np.minimum(c[...,0],c[...,2])-c[...,1]-.015,0,1); c[...,0]-=ex; c[...,2]-=ex; c=np.clip(c,0,1); rm=(N.minimum_filter(al,9)<.97)&(c[...,1]>.16) if 'ivory' in opt else np.zeros(al.shape,bool); c[...,0]=np.where(rm,np.minimum(c[...,0],c[...,1]*1.30+.02),c[...,0]); al=np.clip((al-.16)/.22,0,1) if 'solid' in opt else np.clip((al-.4)/.5,0,1)          # no pink left at the edges
ins=(N.minimum_filter(al,5)>.96).astype(np.float32); w=N.gaussian_filter(ins,3)+1e-5; f=np.stack([N.gaussian_filter(c[...,i]*ins,3)/w for i in range(3)],-1); c=np.where(ins[...,None]>.5,c,f)
COLS,ROWS=map(int,opt.get('cells','4x3').split('x')); W,H=im.width*K/COLS,im.height*K/ROWS; l,n=N.label(N.binary_dilation(al>.5,iterations=3)); com=N.center_of_mass(al,l,range(1,n+1)); own=np.zeros(n+1,int)-1
for i,(y,x) in enumerate(com): own[i+1]=int(y//H)*COLS+int(x//W)
LIMBS=dict(crab=[((62,170),(12,254),13,17,0,0),((84,182),(52,284),15,19,1,0)],stomp=[((100,186),(98,262),26,15,0,0),((58,150),(43,240),30,0,0,-10)],bug=[((96,142),(14,186),24,13,0,0),((92,96),(46,130),24,9,1,0)],legs=[((126,176),(124,262),20,20,0,0)],emperor=[((78,184),(24,254),15,10,1,0)])          # where a limb begins and ends, how thick, how high it is lifted, whose turn, how far it swings
WALK=next((k for k in LIMBS if k in opt),None); LIMBS=LIMBS.get(WALK,[])
def crab(k,step,over=0):          # bends the limbs of pose k; half a step is drawn, the other half is the same turned over
    ph=2*np.pi*step/6 if 'walk' in opt else np.pi*step/len(poses.split(',')); x0,y0=int(k%COLS*W),int(k//COLS*H); z=np.s_[y0:y0+int(H),x0:x0+int(W)]; yy,xx=np.mgrid[0:int(H),0:int(W)].astype(np.float32); u,v=xx/W*288,yy/H*288; dx,dy=np.zeros_like(u),np.zeros_like(u)
    for hip,toe,wide,up,turn,swing in LIMBS:
        for left in(1,0):
            h_,t_=[np.array(q if left else (287-q[0],q[1]),float) for q in(hip,toe)]; d=t_-h_; L=np.hypot(*d); s_=((u-h_[0])*d[0]+(v-h_[1])*d[1])/L/L; e=np.abs((u-h_[0])*d[1]-(v-h_[1])*d[0])/L
            g=np.clip(s_,0,1.15)**1.4*np.clip((wide+15-e)/15,0,1); w=ph+np.pi*((turn+(not left)+over)%2); dy+=g*(up*max(0,np.sin(w))+swing*np.cos(w)); dx+=g*(7*np.cos(w))*(1 if left else -1)*(WALK!='stomp')
    q=[(v+dy)/288*H,(u+dx)/288*W]
    for i in range(3): c[...,i][z]=N.map_coordinates(c[...,i][z],q,order=1,mode='nearest')
    al[z]=N.map_coordinates(al[z],q,order=1,mode='nearest')
if WALK:
    for j,p in enumerate(poses.split(',')[:int(opt.get('walk',99))]): crab(int(p.strip('m')),j,'m' in p)
    l,n=N.label(N.binary_dilation(al>.5,iterations=3)); com=N.center_of_mass(al,l,range(1,n+1)); own=np.zeros(n+1,int)-1
    much=N.sum(al,l,range(1,n+1))
    for i,(y,x) in enumerate(com): own[i+1]=int(y//H)*COLS+int(x//W) if much[i]>400*K*K else -1
P=[]
for p in poses.split(','):
    k=int(p.strip('m')); q=(own[l]==k)*al; q[l==0]=0; ys,xs=np.where(q>.4); big=N.label(q>.5)[0]; body=big==np.argmax(np.bincount(big[big>0])); yb=np.where(body.any(1))[0]; y0,y1=yb[0],yb[-1]+1
    if FALL or 'centre' in opt: mid=(k%COLS+.5)*W
    elif 'head' in opt: s=np.where(body[y0:y0+int(.11*(y1-y0))])[1]; mid=(s.min()+s.max())/2
    else: t=np.where(body[y0+int(.36*(y1-y0)):y0+int(.46*(y1-y0))].any(0))[0]; s=body[y0+int(.40*(y1-y0))]; seg=np.split(np.where(s)[0],np.where(np.diff(np.where(s)[0])>2)[0]+1); s=max(seg,key=len); mid=(s[0]+s[-1])/2
    if opt.get('core'):          # the light in the chest was drawn as a four-pointed spark: made round
        s={'blue':c[...,2]-c[...,0],'green':c[...,1]-np.maximum(c[...,0],c[...,2]),'orange':np.minimum(c[...,0],c[...,1]*1.5)-c[...,2]*1.6}[opt['core']]; v=c.sum(-1)/3; e=N.gaussian_filter((np.clip(s,0,1)*(v>.55)*(q>.5)).astype(np.float32),4*K/3); e[:y0+int(.24*(y1-y0))]=0; e[y0+int(.55*(y1-y0)):]=0
        cy,cx=np.unravel_index(np.argmax(e),e.shape); yy,xx=np.mgrid[cy-40*K:cy+40*K,cx-40*K:cx+40*K]; d=np.hypot(yy-cy,xx-cx)/K; col=np.array({'blue':[.25,.80,1.],'green':[.30,1.,.42],'orange':[1.,.62,.16]}[opt['core']]); z=np.s_[cy-40*K:cy+40*K,cx-40*K:cx+40*K]
        base=np.stack([N.median_filter(c[z][::3,::3,i],19) for i in range(3)],-1); base=np.asarray(Image.fromarray((np.clip(base,0,1)*255).astype('uint8')).resize((80*K,80*K),Image.BICUBIC)).astype(np.float32)/255
        k1=np.clip((21-d)/5,0,1)[...,None]; u=c[z]*(1-k1)+base*k1*.8; u=np.clip(u+col*np.exp(-(d/10)**2)[...,None]*.95+.75*np.exp(-(d/4.2)**2)[...,None],0,1); c[z]=u
    P.append((q,mid,y0,y1,xs.min(),xs.max(),ys.min(),p[0]=='m',ys.max()+1))
if 'walk' in opt:          # a lifted foot doesn't lower the body: all six steps stand where their lowest foot stands
    for g in range(0,int(opt['walk']),6):
        low_=max(P[g+j][3]-int((g+j)//COLS*H) for j in range(6)); top_=min(P[g+j][2]-int((g+j)//COLS*H) for j in range(6))
        for j in range(6): q=P[g+j]; P[g+j]=q[:3]+(low_+int((g+j)//COLS*H),)+q[4:]
left=max(max(q[1]-q[4],q[5]-q[1]) for q in P)/K+3; up=max(q[3]-q[6] for q in P)/K+3; low=max([.07*up/.93]+[(q[8]-q[3])/K+3 for q in P if FALL or 'centre' in opt]); CW,CH=2*left,up+low; th=TALL; tw=int(round(th*CW/CH/4))*4; cols=(len(P)+1)//2 if len(P)>3 else len(P); rows=-(-len(P)//cols); S=np.zeros((th*rows,tw*cols,4),np.float32)
for j,(q,mid,y0,y1,x0,x1,yt,turn,yb_) in enumerate(P):
    T=int(y1-up*K); L=int(mid-CW*K/2); hh,ww=int(CH*K),int(CW*K); o=np.zeros((hh,ww,4),np.float32); a0,a1=max(T,0),min(T+hh,q.shape[0]); b0,b1=max(L,0),min(L+ww,q.shape[1]); s=q[a0:a1,b0:b1,None]; o[a0-T:a1-T,b0-L:b1-L]=np.concatenate([c[a0:a1,b0:b1]*s,s],-1)
    if turn: o=o[:,::-1]
    o=np.stack([np.asarray(Image.fromarray(np.ascontiguousarray(o[...,i])).resize((tw,th),Image.LANCZOS)) for i in range(4)],-1); S[j//cols*th:(j//cols+1)*th,j%cols*tw:(j%cols+1)*tw]=o; print(p,'cut' if o[:2].max()>.3 or o[:,:1].max()>.3 else 'whole',end=' ')
A=np.clip(S[...,3:],0,1); rgb=np.clip(S[...,:3]/np.maximum(A,1e-2),0,1); rgb=np.clip(rgb+.35*(rgb-np.stack([N.gaussian_filter(rgb[...,i],1.1) for i in range(3)],-1)),0,1); i_=(A[...,0]>.6).astype(np.float32); wt=N.gaussian_filter(i_,3)+1e-5; fl=np.stack([N.gaussian_filter(rgb[...,j]*i_,3)/wt for j in range(3)],-1); rgb=np.where(A>.4,rgb,fl); far=N.distance_transform_edt(wt[...]<2e-5,return_distances=False,return_indices=True); rgb=np.where((wt<2e-5)[...,None],rgb[far[0],far[1]],rgb)
Image.fromarray((np.clip(np.concatenate([rgb,A],-1),0,1)*255+.5).astype('uint8')).save(out,optimize=True)
M=np.zeros((th,tw),bool)
for j in range(len(P)): t=A[j//cols*th:(j//cols+1)*th,j%cols*tw:(j%cols+1)*tw,0]>.08; M|=t|(t[:,::-1] if not FALL else t)
ys,xs=np.where(N.binary_dilation(M,iterations=2)); pts=np.stack([xs/tw,ys/th],1); hv=pts[ConvexHull(pts).vertices]
while len(hv)>9:          # drop the edge whose neighbours meet closest outside it
    best=None
    for i in range(len(hv)):
        p0,p1,p2,p3=(hv[(i+j)%len(hv)] for j in range(-1,3)); d1,d2=p1-p0,p2-p3; det=d1[0]*-d2[1]+d2[0]*d1[1]
        if abs(det)<1e-9: continue
        t=((p2-p1)[0]*-d2[1]+d2[0]*(p2-p1)[1])/det
        if t<0: continue
        x=p1+d1*t; area=abs((p2-p1)[0]*(x-p1)[1]-(p2-p1)[1]*(x-p1)[0])/2
        if best is None or area<best[0]: best=(area,i,x)
    _,i,x=best; hv=np.array([x if j==i else hv[j] for j in range(len(hv)) if j!=(i+1)%len(hv)])
info=dict(grid=[cols,rows],count=len(P),extent=[round(CW/PX,3),round(CH/PX,3)],foot=round(up/CH,4),hull=[[round(float(np.clip(x,0,1)),4),round(float(np.clip(y,0,1)),4)] for x,y in hv]); info.update(dict(once=1,first=0,last=len(P)-1,rate=13) if FALL else dict(broken=1) if 'walk' in opt else dict() if 'stride' in opt else dict(both=1))
print(S.shape,info['extent'])
if 'json' in opt:
    f,k=opt['json'].split(':'); d=json.load(open(f)); e=d['creatures'].get(k,{}); e.pop('until',None); [e.pop(x,None) for x in('once','both','core_at')]; e.update(info); d['creatures'][k]=e; json.dump(d,open(f,'w'),indent=1)
