"""The commando with his gun up (gil's second clip): cut from magenta, one even stride, mirrored so that the light comes from the left. gunner.py FRAMES measure | pack START COUNT OUT"""
import sys,numpy as np
from scipy import ndimage as N
from PIL import Image
from concurrent.futures import ProcessPoolExecutor
D=sys.argv[1]; W,H=720,1280
def smooth(x,a,b): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def matte(i):
    a=np.asarray(Image.open(f'{D}/{i+1:03d}.png').convert('RGB')).astype(np.float32)/255; r,g,b=a[...,0],a[...,1],a[...,2]
    m=(np.minimum(r,b)-g)/np.maximum(np.maximum(r,b),.10)            # how pink, whatever the shade: the shadow is a darker screen, still screen
    al=1-smooth(m,.13,.34); al[1090:1230,540:680]=0; l,n=N.label(al>.5); s=N.sum(al>.5,l,range(1,n+1)); keep=l==1+int(np.argmax(s))
    for k in range(1,n+1):                                          # the cigar may hang on by a thread
        if s[k-1]>60:
            y,x=N.center_of_mass(l==k)
            if 280<y<360 and 270<x<380: keep|=l==k
    al=al*N.binary_dilation(keep,iterations=2); 
    b2=np.minimum(b,np.maximum(g*1.04,.0)+.012); r2=np.minimum(r,g*2.2+.05); c=np.stack([r2,g,b2],-1); ins=(N.minimum_filter(al,3)>.97).astype(np.float32); w=N.gaussian_filter(ins,1.6)+1e-5; q=np.stack([N.gaussian_filter(c[...,k]*ins,1.6)/w for k in range(3)],-1); t=ins[...,None]
    return np.where(w[...,None]>2e-3,c*t+q*(1-t),c),al
def info(i):
    c,al=matte(i); on=al>.5; ys,xs=np.where(on); top=ys.min(); gx=xs[ys<top+12].mean(); y0=int(top+165); belt=on[640:690]; bx=np.where(belt.any(0))[0]; bx=(bx[0]+bx[-1])/2
    s=(c*al[...,None]).mean(-1); leg=s[660:1270].reshape(61,10,90,8).mean((1,3)); return leg.ravel(),(top,gx,ys.max(),xs.min(),xs.max(),bx)
def one(p):
    i,dx,box,cell=p; c,al=matte(i); q=np.concatenate([c*al[...,None],al[...,None]],-1); q=np.stack([N.shift(q[...,k],(0,-dx),order=1) for k in range(4)],-1); x0,y0,x1,y1=box; q=q[y0:y1,x0:x1][:,::-1]
    return np.stack([np.asarray(Image.fromarray(q[...,m].astype(np.float32)).resize(cell,Image.LANCZOS)) for m in range(4)],-1)
if __name__=='__main__':
    if sys.argv[2]=='measure':
        with ProcessPoolExecutor(4) as e: R=list(e.map(info,range(240),chunksize=10))
        F=np.stack([r[0] for r in R]); F=(F-F.mean(0)); d=np.sqrt(((F[:,None]-F[None])**2).mean(-1)); I=np.array([r[1] for r in R]); np.save('/tmp/vid/c_info.npy',I); med=sorted([(round(float(np.median(np.diagonal(d,L))),4),L) for L in range(10,60)])[:6]; print('strides',med)
        g=I[:,1]-I[:,5]
        S=[]
        for L in range(14,60):
            for i in range(0,240-L): S.append((d[i,i+L]+.0006*np.ptp(g[i:i+L])+.0004*np.ptp(I[i:i+L,5]),i,L,round(float(d[i,i+L]),4),round(float(np.ptp(g[i:i+L])),1),round(float(np.ptp(I[i:i+L,5])),1)))
        S.sort(); print(*S[:14],sep='\n'); print('range',I.min(0),I.max(0))
    else:
        i0,n,out=int(sys.argv[3]),int(sys.argv[4]),sys.argv[5]; I=np.load('/tmp/vid/c_info.npy'); use=np.linspace(0,n,21)[:-1].round().astype(int)+i0 if n>20 else np.arange(i0,i0+n); m=len(use)
        bx=I[use,5]; t=(use-i0)/n; drift=(I[(i0+n)%240,5]-I[i0,5])*t; box=(100,8,640,1268); cell=(144,336)
        with ProcessPoolExecutor(4) as e: R=list(e.map(one,[(int(i),float(dr),box,cell) for i,dr in zip(use,drift)]))
        rows=-(-m//10); o=np.zeros((rows*336,1440,4),np.float32)
        for j,im in enumerate(R): o[j//10*336:j//10*336+336,j%10*144:j%10*144+144]=np.clip(im,0,1)
        a=o[...,3:]; rgb=o[...,:3]/np.maximum(a,1e-3); ins=(a[...,0]>.6).astype(np.float32); w=N.gaussian_filter(ins,3)+1e-6; f=np.stack([N.gaussian_filter(rgb[...,k]*ins,3)/w for k in range(3)],-1); rgb=np.where(a>.3,rgb,f)
        Image.fromarray((np.clip(np.concatenate([rgb,a],-1),0,1)*255+.5).astype(np.uint8)).save(out); print(out,o.shape,'frames',m,'touch',[float((o[j//10*336:j//10*336+336,j%10*144+k,3]).max()) for j in range(3) for k in(0,143)])
        im=Image.open(out); b=Image.new('RGBA',im.size,(120,125,132,255)); b.alpha_composite(im); b.convert('RGB').save('/tmp/c.jpg',quality=93)
