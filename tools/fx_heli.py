"""fx_heli.py FX.png PICTURE.jpg: gil's flashes, rocket flames and smoke (4 x 3 on black) put into the free tiles of the effects' sheet (tools/fx_sheet.py):
smoke instead of the painted dust, 44..47; flashes 50..53, their root four fifths down the tile; flames 54..57, their root at the top. The little barrel stub under every flash and the
nozzle over every flame are cut away. Flashes and flames keep their own colours, with little cover, so that they light up what is behind them."""
import sys,numpy as np
from PIL import Image
from scipy import ndimage as N
T=256; fx=Image.open(sys.argv[1]).convert('RGBA'); s=np.asarray(fx).astype(np.float32)/255; a=np.asarray(Image.open(sys.argv[2]).convert('RGB')).astype(np.float32)/255; C=288
cell=lambda r,c: a[r*C:r*C+C,c*C:c*C+C].copy()
def put(i,rgb,al):
    y,x=np.mgrid[0:T,0:T]; e=np.minimum(np.minimum(x,T-1-x),np.minimum(y,T-1-y)); k=np.clip(e/14,0,1)[...,None]; Y,X=i//8*T,i%8*T; s[Y:Y+T,X:X+T]=np.concatenate([rgb,al[...,None]],-1).clip(0,1)*k
def fit(q,x0,y0,w): return np.stack([np.asarray(Image.fromarray(q[...,i]).transform((T,T),Image.AFFINE,(w/T,0,x0,0,w/T,y0),Image.BICUBIC)) for i in range(q.shape[-1])],-1).clip(0,1)
y,x=np.mgrid[0:C,0:C].astype(np.float32)
for c in range(4):
    q=cell(0,c); v=q.max(-1); row=np.where((q.min(-1)>.7).sum(1)>3)[0]; root=row[-1]; cols=np.where(q[root-6].min(-1)>.6)[0]; mid=cols.mean() if len(cols) else C/2          # the white heart ends where the barrel begins
    q*=1-np.clip((y-root+5)/6,0,1)[...,None]*np.clip((26-np.abs(x-mid))/8,0,1)[...,None]; q=np.clip((q-.035)/.965,0,1); ball=np.exp(-(((x-mid)/17)**2+((y-root+14)/19)**2)**1.5)[...,None]*np.array([1.,.97,.86]); q=np.maximum(q,ball); q*=1-np.clip((y-root-4)/14,0,1)[...,None]; print('flash',c,'root',root,round(float(mid),1))
    f=fit(q,mid-130,root-208,260); put(50+c,f,f.max(-1)*.35)
for c in range(4):
    q=cell(1,c); hot=np.where((q.min(-1)>.75).sum(1)>6)[0]; root=hot[0]+3; cols=np.where(q[root+8].min(-1)>.6)[0]; mid=cols.mean(); q=np.clip((q-.035)/.965,0,1); q*=np.clip((y-root)/7,0,1)[...,None]; print('flame',c,'root',root,round(float(mid),1))
    f=fit(q,mid-112,root-16,224); put(54+c,f,f.max(-1)*.35)
for i,(c,flip) in enumerate(((0,0),(1,0),(2,0),(1,1))):
    q=cell(2,c).mean(-1); top=np.percentile(q[q>.08],97); al=np.clip((q-.02)/(top*.62),0,1); ys,xs=np.where(al>.25); w=max(xs.ptp() if hasattr(xs,'ptp') else np.ptp(xs),np.ptp(ys))*1.22; cx,cy=(xs.min()+xs.max())/2,(ys.min()+ys.max())/2
    g=N.gaussian_filter(q/top,.7); f=fit(np.stack([g,al],-1),cx-w/2,cy-w/2,w); f=f[:,::-1] if flip else f; l=f[...,1]*.8; put(44+i,np.stack([(.35+.75*f[...,0]).clip(0,1)*l,0*l,0*l],-1),l)
Image.fromarray((s.clip(0,1)*255+.5).astype('uint8')).save(sys.argv[1])
