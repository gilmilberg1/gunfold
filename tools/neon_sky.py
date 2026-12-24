"""The quiet version of the neon distance: a clean night gradient, a big moon and one soft skyline, painted straight as numbers.
usage: neon_sky.py OUT.webp WIDTH HEIGHT ; the horizon sits where the game's camera (24 degrees down) sees it."""
import sys, math, random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
OUT,W,H=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]); FOV=66; K=2
hexc=lambda h:np.array([int(h[i:i+2],16) for i in(1,3,5)],float)
f=H/2/math.tan(math.radians(FOV/2)); hor=H/2-math.tan(math.radians(24))*f
y=np.arange(H*K)/K; t=(y-hor)/H
stops=[(-.2,'#140b45'),(-.09,'#2a1470'),(-.02,'#6a2aa8'),(.012,'#b23fae'),(.05,'#5a2a9c'),(.16,'#2c1668'),(.8,'#170d42')]
g=np.stack([np.interp(t,[s[0] for s in stops],[hexc(s[1])[c] for s in stops]) for c in range(3)],-1)
im=Image.fromarray(np.repeat(g[:,None],W*K,1).astype('uint8'))
cx,cy,r=W*K*.5,(hor-H*.012)*K,H*.088*K
yy,xx=np.mgrid[0:H*K,0:W*K]; d=np.hypot(xx-cx,yy-cy); a=np.asarray(im).astype(float)
a+=np.exp(-np.maximum(d-r,0)/(r*.55))[...,None]*hexc('#ff5fb0')*.35*(1-np.clip((r-d)/2+.5,0,1))[...,None]
m=np.clip((r-d)/2+.5,0,1)[...,None]; v=np.clip((yy-(cy-r))/(2*r),0,1)[...,None]; a=a*(1-m)+(hexc('#ffd9a0')*(1-v)+hexc('#ff5fa8')*v)*m
im=Image.fromarray(np.clip(a,0,255).astype('uint8')); rn=random.Random(5)
for layer,(col,win,lo,hi,n) in enumerate((('#7a35ae',None,.02,.055,60),('#4a2390','#8a6be0',.012,.045,44))):
    q=ImageDraw.Draw(im)
    for i in range(n):
        x=rn.uniform(-.02,1.02); w=rn.uniform(.018,.04)*W*K; hh=rn.uniform(lo,hi)*(1+1.3*abs(x-.5)*2)*H*K*.8; b=(hor+.012*H+layer*.01*H)*K
        q.rectangle((x*W*K-w/2,b-hh,x*W*K+w/2,b+H*K*.01),fill=col)
        if win:
            for k in range(int(hh/11)):
                for j in range(int(w/11)):
                    if rn.random()<.22: q.rectangle((x*W*K-w/2+3+j*11,b-hh+5+k*11,x*W*K-w/2+7+j*11,b-hh+9+k*11),fill=win)
a=np.asarray(im.resize((W,H),Image.LANCZOS)).astype(float); t=(np.arange(H)-hor)/H
k=(np.clip((t+.004)/.03,0,1))[:,None,None]; below=np.stack([np.interp(t,[0,.05,.8],[hexc(s)[c] for s in('#8a35ae','#4a2390','#170d42')]) for c in range(3)],-1)[:,None]
a=a*(1-k)+below*k; a+=np.random.default_rng(1).normal(0,1.1,a.shape); Image.fromarray(np.clip(a,0,255).astype('uint8')).save(OUT,quality=94)
