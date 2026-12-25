"""A river of lava as one repeating picture: dark cooled plates, a net of glowing cracks and wide molten channels. lava.py OUT.png
Red: how light the crust is; green: how hot it is; blue: slow large patches, for the shader to let it breathe."""
import sys,numpy as np
from PIL import Image
from scipy import ndimage as N
from scipy.spatial import cKDTree as T
S=1024
def noise(sc,seed):          # runs on without a seam
    r=np.random.default_rng(seed); k=max(2,S//sc); q=N.spline_filter(r.normal(size=(k,k)),order=3,mode='grid-wrap'); y=np.arange(S)*k/S; return N.map_coordinates(q,np.meshgrid(y,y,indexing='ij'),order=3,mode='grid-wrap',prefilter=False)
def net(n,seed,w):
    r=np.random.default_rng(seed); p=r.random((n,2))*S; q=np.concatenate([p+np.array([i,j])*S for i in(-1,0,1) for j in(-1,0,1)]); y,x=np.mgrid[0:S,0:S].astype(float); X=np.stack([(x+w*(noise(170,seed+1)+.45*noise(50,seed+2)+.18*noise(16,seed+5))).ravel(),(y+w*(noise(170,seed+3)+.45*noise(50,seed+4)+.18*noise(16,seed+6))).ravel()],1)
    d,i=T(q).query(X,k=2); a=q[i[:,0]]; b=q[i[:,1]]; u=b-a; u/=np.maximum(np.hypot(*u.T)[:,None],1e-6); return (((a+b)/2-X)*u).sum(1).reshape(S,S),(i[:,0]%n).reshape(S,S),r
e,i,r=net(26,5,30); f,j,r2=net(240,9,12)
wide=np.clip(4+26*np.clip(noise(260,30)+.35,0,1.4),4,40)                     # the big channels swell and narrow
hot=np.exp(-(np.clip(e,0,None)/wide)**1.6)+.55*np.exp(-np.clip(e,0,None)/46.)*.55
fine=np.exp(-(np.clip(f,0,None)/2.1)**1.2)*np.clip(.75-e/70+.4*noise(120,41),0,1)*(.55+.45*r2.random(240)[j]); hot=np.maximum(hot,fine*.8)
hot*=.86+.16*noise(40,50)+.10*noise(12,51); skin=np.exp(-((noise(60,60)+.5*noise(24,61))/.10)**2)*np.exp(-(np.clip(e,0,None)/wide)**2)*.35; hot-=skin          # thin dark skin drifting on the molten part
g=noise(70,70)*.45+noise(24,71)*.3+noise(9,72)*.25; rel=g-np.roll(np.roll(g,3,1),3,0); crust=.30+rel*.55+.07*g+.10*r.random(26)[i]+.07*r2.random(240)[j]
big=np.clip(.5+.28*noise(340,80)+.12*noise(150,81),0,1)
o=np.stack([crust,hot,big],-1).clip(0,1); Image.fromarray((o*255+.5).astype('uint8')).save(sys.argv[1])
