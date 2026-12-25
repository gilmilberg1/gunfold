"""The explosions, flashes and dust of the storm world, painted once into a sheet: the same shapes the shader used to work out
for every pixel of every frame. fx_sheet.py OUT.png FIRE.npy. Tiles of 256, 8 by 8. fire: 0..23 (24 ages); hit: 24..31 and 32..39 (8 ages, two kinds);
muzzle 40..43; dust 44..47; ring 48; glow 49. In all but the fire, red says how much of the effect's own colour and green how
much white heat there is."""
import numpy as np,sys
from PIL import Image
T,S=256,2; n=T*S; y,x=np.mgrid[0:n,0:n]; q0=((x+.5)/n*2-1).astype(np.float32); q1=((y+.5)/n*2-1).astype(np.float32); r=np.hypot(q0,q1); a=np.arctan2(q1,q0)
ss=lambda e0,e1,v: (lambda t:t*t*(3-2*t))(np.clip((v-e0)/(e1-e0),0,1)); mix=lambda a_,b,t:a_*(1-t)+b*t; fract=lambda v:v-np.floor(v)
sheet=np.zeros((8*T,8*T,4),np.float32)
def put(i,rgb,al):
    edge=ss(1.0,.93,np.maximum(np.abs(q0),np.abs(q1)))          # nothing may touch a tile's edge
    o=np.concatenate([np.stack([np.broadcast_to(c,r.shape) for c in rgb],-1),np.broadcast_to(al,r.shape)[...,None]],-1)*edge[...,None]; o=o.reshape(T,S,T,S,4).mean((1,3)); Y,X=i//8*T,i%8*T; sheet[Y:Y+T,X:X+T]=np.clip(o,0,1)
# the fire was let go in a box of air and looked at (tools/blast_sim.py); its ages are closer together while it burns
import scipy.ndimage as N
o=np.load(sys.argv[2]); m=o.shape[1]; c=int(m*.075); o=o[:,c:m-c,c:m-c]; e=np.linspace(-1,1,o.shape[1]); far=np.hypot(*np.meshgrid(e,e)); rim=ss(1.0,.86,far)[...,None]
for i in range(24):
    k=i/23; at=len(o)*(.54*k+.40*k*k); j=int(min(at,len(o)-1)); f=min(at-j,1); q=o[j]*(1-f)+o[min(j+1,len(o)-1)]*f; q=N.zoom(q,(T/q.shape[0],T/q.shape[1],1),order=1)[:T,:T]
    rgb=1-np.exp(-q[...,:3]*1.35); rgb=np.clip(rgb*1.04,0,1); al=np.clip(q[...,3:],0,1); left=1-ss(.56,.94,k)*.98; r2=N.zoom(rim,(T/rim.shape[0],T/rim.shape[1],1),order=1)[:T,:T]; Y,X=i//8*T,i%8*T
    sheet[Y:Y+T,X:X+T]=np.concatenate([rgb*(1-.25*k),al],-1)*left*r2
for v in range(2):
    z=(.23,.71)[v]
    for i in range(8):
        k=(i+.5)/8; left=1-k; on=ss(.36+.06*np.sin(a*3+z*20)+.04*np.sin(a*7-z*33),0*r,r)*left*1.1
        for j in range(3):       # three sparks, all to one side
            t=-1.5708+(j-1)*.95+(fract(z*7+j*.618)-.5)*.5; reach=.45+.5*fract(z*31+j*.377); d0,d1=np.cos(t),np.sin(t); along=q0*d0+q1*d1; off=np.abs(q0*d1-q1*d0); tip=reach*(.45+.55*k); on=on+ss(.045,0,off)*ss(tip-.22,tip,along)*(along<=tip)*left
        on=np.minimum(on,1); put(24+8*v+i,(on*(1-on),on*on,0*on),on*.75)
for v in range(4):
    z=(.11,.36,.62,.87)[v]; p0,p1=q0,-q1+.35; d=np.hypot(p0,p1); g=np.arctan2(p0,p1); lobe=.34+.40*np.exp(-g*g*3.2)+.13*np.sin(g*5+z*40)*np.exp(-g*g)+.07*np.sin(g*11-z*70); on=ss(lobe,lobe*.25,d); w=ss(.35,.95,on); put(40+v,(on*(1-w)+np.maximum(0,1-d)*.22,on*w,0*on),on*.7)
    w=.8+.08*np.sin(a*2+z*30)+.05*np.sin(a*3-z*51)+.03*np.sin(a*8+z*17); al=ss(w,w*.25,r)*.62; put(44+v,((.8+.35*-q1)*al,0*al,0*al),al)
b=ss(.84,.95,r)*ss(1,.96,r); put(48,(b*.9,b*.11,0*b),b); g=np.maximum(0,1-r); put(49,(g*g,0*g,0*g),0*g)
Image.fromarray((sheet*255+.5).astype('uint8')).save(sys.argv[1]); print('fx sheet',sheet.shape)
