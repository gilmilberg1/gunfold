"""Metal frames for the upgrade cards, cut from gil's interface sheet (the frame around the pause button). card_frame.py OUTDIR"""
import sys; import numpy as np; from PIL import Image
from scipy import ndimage as N
U='../game/worlds/storm/ui/'; O=sys.argv[1]
p=np.asarray(Image.open(U+'pause.png').convert('RGBA'),np.float32)/255; h,w=p.shape[:2]; print(w,h)
c=p.copy()
# the two bars go: the plate under them is even, so it is filled from its own rows left and right of them
x0,x1,y0,y1=48,132,44,132
for y in range(y0,y1):
    a,b=c[y,x0-4:x0].mean(0),c[y,x1:x1+4].mean(0); t=np.linspace(0,1,x1-x0)[:,None]; c[y,x0:x1]=a*(1-t)+b*t
def nine(W,H,m=52,k=1.0,tint=None,inner=None):
    s=Image.fromarray((np.clip(c,0,1)*255).astype('uint8')); o=Image.new('RGBA',(W,H)); X=[0,m,w-m,w]; Y=[0,m,h-m,h]; q=int(m*k); XX=[0,q,W-q,W]; YY=[0,q,H-q,H]
    for i in range(3):
        for j in range(3): o.paste(s.crop((X[i],Y[j],X[i+1],Y[j+1])).resize((XX[i+1]-XX[i],YY[j+1]-YY[j]),Image.LANCZOS),(XX[i],YY[j]))
    a=np.asarray(o,np.float32)/255
    if tint:
        g=a[...,:3].mean(-1,keepdims=True); y,x=np.mgrid[0:H,0:W]; d=np.minimum(np.minimum(x,W-1-x),np.minimum(y,H-1-y))[...,None]; e=np.clip(1-(d-17*k)/(6*k),0,1); t=np.array(tint); lit=np.clip(g*2.1,0,1.25)
        a=np.concatenate([a[...,:3]*(1-e)+(lit*t+np.clip(lit-.75,0,1)*.6)*e,a[...,3:]],-1)
    return a
def save(a,n): Image.fromarray((np.clip(a,0,1)*255).astype('uint8')).save(f'{O}/{n}.png'); print(n,a.shape)
for n,t in(('card',None),('card_gold',(1.0,.66,.20)),('card_red',(.95,.20,.13)),('card_up',None)):
    a=nine(224,430,tint=t)
    if n=='card_up': pass
    save(a,n)
