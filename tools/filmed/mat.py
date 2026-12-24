import sys,numpy as np
from scipy import ndimage as N
from PIL import Image
def smooth(x,a,b): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def matte(A,kind):
    a=A.astype(np.float32)/255; r,g,b=a[...,0],a[...,1],a[...,2]; m=(np.minimum(r,b)-g) if kind=='a' else b-g
    bg={'a':.30,'b':.185}[kind]; lum=a.mean(-1); m=m/np.clip(lum/.55,.45,1.2)      # a shadow is a darker screen, still screen
    al=1-smooth(m,.18*bg,.62*bg); al[600-30:600+60,1120:1210]=0
    l,n=N.label(al>.5); 
    if n: s=N.sum(al>.5,l,range(1,n+1)); k=1+int(np.argmax(s)); keep=N.binary_dilation(l==k,iterations=3); al=al*keep
    return al,a
