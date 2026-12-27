"""gil's plane, cut from magenta: plane.py [sheet.jpg]. The sheet is 2 x 2: flying level, leaning left, leaning right, and one bomb, all seen from behind and above.
prize/plane.png (three poses side by side), prize/bomb.png, cards/plane.webp. To give the plane another look, run this on another sheet of the same kind and
set the places of its exhausts in PLANE of hold_allies.gd: this one still resembles a real aircraft and should be redrawn before the game is sold in a store."""
import sys; ARG=sys.argv[1:]; sys.argv=['x','nothing']
import os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from gil_evening import *
from PIL import ImageFilter
im=Image.open(ARG[0] if ARG else F+'/plane.jpg'); C=im.width//2; p=clean(*key(im))
def cell(i): return p[i//2*C:i//2*C+C,i%2*C:i%2*C+C].copy()
S=640; o=np.zeros((S,3*S,4),np.float32)
def shown(q):          # as it has to look on a phone, over a dark bridge: crisp, a little brighter, with the low sun along its upper edges
    c,a=q[...,:3],q[...,3]; soft=np.stack([N.gaussian_filter(c[...,i],1.6) for i in range(3)],-1); c=np.clip(c+(c-soft)*.9,0,1); g=c.mean(-1,keepdims=True); hot=np.clip((c[...,:1]-c[...,2:3]-.25)*4,0,1)
    lit=np.clip(c**.86*1.20,0,1)*np.array([1.03,1.0,.96]); lit=lit*(1-hot)+c*hot
    e=np.clip(a-N.shift(a,(5,3),order=1),0,1); e=N.gaussian_filter(e,1.1)*a; ins=np.clip(g[...,0]*2.2,.35,1); return np.dstack([np.clip(lit+(e*ins)[...,None]*np.array([.62,.44,.24]),0,1),np.clip((a-.12)/.76,0,1)])
for i in range(3):
    q=cell(i); l,_=N.label(q[...,3]>.3); q[...,3]*=(l==np.argmax(np.bincount(l[l>0])))|(q[...,3]<=.3)*(N.binary_dilation(l==np.argmax(np.bincount(l[l>0])),iterations=3))
    ys,xs=np.where(q[...,3]>.5); print('pose',i,'x',xs.min()/C,xs.max()/C,'y',ys.min()/C,ys.max()/C); hot=(q[...,0]>.85)&(q[...,1]>.5)&(q[...,2]<.55)&(q[...,3]>.9); m,k=N.label(N.binary_dilation(hot,iterations=2)); print('  exhausts',[tuple(round(float(v)/C,3) for v in N.center_of_mass(m==j)[::-1]) for j in range(1,k+1) if (m==j).sum()>60])
    o[:,i*S:i*S+S]=shown(size(q,S,S))
save(o,'prize/plane')
q=cell(3); ys,xs=np.where(q[...,3]>.3); y0,y1,x0,x1=ys.min(),ys.max(),xs.min(),xs.max(); s=max(y1-y0,x1-x0)+12; cy,cx=(y0+y1)//2,(x0+x1)//2; t=np.zeros((s,s,4),np.float32); part=q[max(0,cy-s//2):cy-s//2+s,max(0,cx-s//2):cx-s//2+s]; t[:part.shape[0],:part.shape[1]]=part; save(shown(size(t,192,192)),'prize/bomb')
# the small picture that waits at the side: his plane before the fire of the other cards
back=Image.open(O+'/cards/tank.webp').convert('RGB'); a=np.asarray(back.filter(ImageFilter.GaussianBlur(26)),np.float32)/255; n=a.shape[0]; yy,xx=np.mgrid[0:n,0:n]/n; glow=np.exp(-(((xx-.5)/.4)**2+((yy-.42)/.3)**2)); a=a*.45+glow[...,None]*np.array([.50,.24,.09]); q=size(cell(0),int(n*1.04),int(n*1.04))
k=q.shape[0]; dy,dx=-int(.05*n),(n-k)//2; q=q[max(0,-dy):,max(0,-dx):][:n,:n]; a[:q.shape[0],:q.shape[1]]=a[:q.shape[0],:q.shape[1]]*(1-q[...,3:])+q[...,:3]*q[...,3:]
Image.fromarray((a.clip(0,1)*255).astype('uint8')).save(O+'/cards/plane.webp',quality=90); print('cards/plane',n)
