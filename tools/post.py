import sys,numpy as np
from PIL import Image,ImageFilter
def post(src,dst,thr=.72,amt=.38,rad=(6,22,60),sat=1.08,con=1.06,vig=.22,tint=None):
    im=Image.open(src); a=np.asarray(im).astype(np.float32); a=a/(65535. if a.max()>255 else 255.); a=a[...,:3]
    k=a.shape[1]/900; l=a.max(-1,keepdims=True); b=a*np.clip((l-thr)/(1-thr),0,1)**1.5
    g=np.zeros_like(a); bi=Image.fromarray((np.clip(b,0,1)*255).astype('uint8'))
    for r in rad: g+=np.asarray(bi.filter(ImageFilter.GaussianBlur(r*k))).astype(np.float32)/255*(1/len(rad))*(1+r/30)
    a=1-(1-np.clip(a,0,1))*(1-np.clip(g*amt,0,1)); m=a.mean(-1,keepdims=True); a=m+(a-m)*sat; a=(a-.5)*con+.5
    if tint is not None: a=a*np.array(tint)
    h,w=a.shape[:2]; y,x=np.mgrid[0:h,0:w]; d=((x/w-.5)**2*1.2+(y/h-.5)**2)*2; a*=(1-vig*np.clip(d,0,1)**1.3)[...,None]
    Image.fromarray((np.clip(a,0,1)*255).astype('uint8')).save(dst)
