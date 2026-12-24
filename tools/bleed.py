"""Fills the empty space of a baked picture with the colour next to it, so no black creeps in at the seams. bleed.py FILES..."""
import sys,numpy as np
from PIL import Image
def bleed(path,low=7):
    a=np.asarray(Image.open(path).convert('RGB')).astype(np.float32); ok=a.max(2)>low
    e=ok.copy()
    for d,s in ((0,1),(0,-1),(1,1),(1,-1)): e&=np.roll(ok,s,d)
    # pull: averages of what is there, coarser and coarser; push: empty places take the next coarser answer
    c=[(a*e[...,None],e.astype(np.float32))]
    while c[-1][1].shape[0]>1:
        p,w=c[-1]; n=w.shape[0]//2; w2=w.reshape(n,2,n,2).sum((1,3)); p2=p.reshape(n,2,n,2,3).sum((1,3)); m=np.maximum(w2,1e-6)
        c.append((p2/m[...,None]*np.minimum(w2,1)[...,None],np.minimum(w2,1)))
    out=c[-1][0]/np.maximum(c[-1][1],1e-6)[...,None]
    for p,w in reversed(c[:-1]):
        up=out.repeat(2,0).repeat(2,1); out=p+up*(1-w)[...,None]
    Image.fromarray(np.clip(out+.5,0,255).astype(np.uint8)).save(path,quality=90)
if __name__=='__main__':
    for f in sys.argv[1:]: bleed(f); print(f)
