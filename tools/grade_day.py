"""Gives the daylight spheres a clearer light and shade side, so small characters read from afar. usage: grade_day.py SHEET.npy OUT.webp"""
import sys, numpy as np
from PIL import Image
s=np.load(sys.argv[1]); N=s.shape[0]//4; y,x=np.mgrid[0:N,0:N]; x=(x+.5)/N*2-1; y=1-(y+.5)/N*2; x=x/.966; y=y/.966; z=np.sqrt(np.clip(1-x*x-y*y,0,1))
L=np.array((.42,.78,.46)); L/=np.linalg.norm(L); d=np.clip((x*L[0]+y*L[1]+z*L[2])*.5+.5,0,1)
for i in range(16):
    q=s[(i//4)*N:(i//4+1)*N,(i%4)*N:(i%4+1)*N]; lo,hi=(.5,1.06) if i<4 else (.62,1.03) if i in(4,8,11,12) else (.58,1.05)
    k=(lo+(hi-lo)*np.clip(d*1.15,0,1)**1.15)[...,None]; cool=np.array((.92,.95,1.12))*(1-d[...,None])+d[...,None]
    g=q.mean(-1,keepdims=True); v=np.clip(g+(q-g)*(1.18 if i not in(4,8,12) else 1.0),0,1.2)*k*cool; q[:]=v
Image.fromarray((np.clip(s,0,1)*255).astype('uint8')).save(sys.argv[2],quality=95)
