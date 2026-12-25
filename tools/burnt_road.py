"""A square road picture of gil's made into a long one that repeats without a seam: his square, then mirrored, then turned round, each melting
into the next along a ragged edge. Large differences of light are evened out along the road only, so that ash at the kerbs stays.
burnt_road.py PICTURE.jpg OUT.webp"""
import sys,numpy as np
from PIL import Image
from scipy import ndimage as N
rg=np.random.default_rng(5); n=1024; ov=170
R=np.asarray(Image.open(sys.argv[1]).convert('RGB').resize((n,n),Image.LANCZOS)).astype(np.float32); big=N.gaussian_filter(R,(110,40,0),mode=('wrap','nearest','nearest')); R=R+(big.mean(0,keepdims=True)-big)*.6
T=[R,R[:,::-1],np.roll(R[::-1,::-1],300,0)]; L=np.concatenate(T,0)
nz=N.gaussian_filter(rg.normal(size=(ov,n)),(9,14),mode='wrap'); nz=nz/nz.std()
for i in range(3):      # the first rows of each square fade out of what would have come next in the square before it
    t=np.clip((np.linspace(-.35,1.35,ov)[:,None]+nz*.13-.5)*5+.5,0,1)[...,None]; L[i*n:i*n+ov]=T[i-1][:ov]*(1-t)+T[i][:ov]*t
Image.fromarray(np.clip(L,0,255).astype(np.uint8)).save(sys.argv[2],quality=90); print('road',L.mean((0,1)),'join',np.abs(L[0]-L[-1]).mean(),np.abs(L[500]-L[501]).mean())
