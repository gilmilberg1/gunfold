"""Broken sea ice as one repeating picture: white plates with blue edges, alpha 0 where the water shows. floes.py OUT"""
import sys,numpy as np
from PIL import Image
from scipy import ndimage as N
from scipy.spatial import cKDTree as T
S=1024; rg=np.random.default_rng(11)
def noise(sc,seed): r=np.random.default_rng(seed); k=max(2,S//sc); n=N.zoom(np.pad(r.normal(size=(k,k)),3,mode='wrap'),S/k,order=3); a=int(3*S/k); return n[a:a+S,a:a+S]
def layer(n,gap,seed):
    r=np.random.default_rng(seed); p=r.random((n,2))*S; q=np.concatenate([p+np.array([i,j])*S for i in(-1,0,1) for j in(-1,0,1)]); y,x=np.mgrid[0:S,0:S].astype(float)
    wx,wy=noise(150,seed+1)*16+noise(40,seed+2)*5,noise(150,seed+3)*16+noise(40,seed+4)*5
    d,i=T(q).query(np.stack([(x+wx).ravel(),(y+wy).ravel()],1),k=2); a=q[i[:,0]]; b=q[i[:,1]]; m=(a+b)/2; u=b-a; u/=np.maximum(np.hypot(*u.T)[:,None],1e-6); e=((m-np.stack([(x+wx).ravel(),(y+wy).ravel()],1))*u).sum(1).reshape(S,S)
    id_=(i[:,0]%n).reshape(S,S); g=r.random(n)**2*gap+5; keep=r.random(n)>.10; e=e-g[id_]; return np.where(keep[id_],e,-9),id_,r
e,i,r=layer(46,34,3); e2,i2,r2=layer(420,6,9)
al=np.clip(e/2.2+.5,0,1); al2=np.clip(e2/1.6+.5,0,1)*(e<-9)*(noise(170,40)>-.2)
tone=r.random(46)*.10; snow=np.stack([.80+tone[i]*.8,.87+tone[i]*.6,.94+tone[i]*.4],-1); n=noise(60,50)*.5+noise(20,51)*.3+noise(8,52)*.2; gx=n-np.roll(n,3,1); snow=snow*(1+gx[...,None]*.22+n[...,None]*.035)
blue=np.array([.30,.56,.74]); rim=np.exp(-np.clip(e,0,None)/7.)[...,None]; c=snow*(1-rim*.62)+blue*rim*.62; crack=np.exp(-(noise(120,60)/.022)**2)*np.clip(e/20,0,1); c=c*(1-crack[...,None]*.35)+blue*crack[...,None]*.35
c2=np.stack([.66+.1*r2.random(420)[i2]]*3,-1)*np.array([.92,1.05,1.14]); k=al2[...,None]*(1-al[...,None]); A=al+al2*(1-al)*.9; C=(c*al[...,None]+c2*k)/np.maximum(al[...,None]+k,1e-3)
sub=np.clip(1+e/26,0,1)*(1-A); C=np.where(A[...,None]<.02,np.array([.16,.42,.52]),C); A=np.maximum(A,sub*.45); C=np.where((A[...,None]>.02)&(al[...,None]+al2[...,None]<.05),np.array([.16,.42,.52]),C)      # ice under the water around a plate
Image.fromarray((np.clip(np.concatenate([C,A[...,None]],-1),0,1)*255).astype('uint8')).save(sys.argv[1])
b=np.array([.05,.14,.19]); o=C*A[...,None]+b*(1-A[...,None]); Image.fromarray((np.clip(np.tile(o,(1,2,1)),0,1)*255).astype('uint8')).resize((1400,700)).save('/tmp/c.jpg')
