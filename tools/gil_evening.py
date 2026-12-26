"""gil's pictures of the evening of 26 Dec, cut from magenta: gil_evening.py [barrel] [offer] [heli] [sentry]
barrel: prize/barrels.png, 4 x 3: six standing with growing damage, six bursting. offer: offer/{laser,shield,sentry}.png. heli: prize/heli.png, whole, with its tail.
sentry: prize/sentry_turn.png, 33 directions from 64 degrees left to 64 right on the player's screen, the legs the same in all. He drew eight, with nothing between straight ahead and
46 degrees: the upper part of the nearest drawing is turned about its middle for those."""
import sys,os,numpy as np
from PIL import Image
from scipy import ndimage as N
T=os.path.dirname(os.path.abspath(__file__)); F=os.environ.get('GIL','/mnt/project-files/gunfold-build/unreleased/from-gil'); O=T+'/../game/worlds/storm'; do=sys.argv[1:] or ['barrel','offer','heli','sentry']
def key(im,blue=False):
    a=np.asarray(im.convert('RGB'),np.float32)/255; r,g,b=a[...,0],a[...,1],a[...,2]; m=np.minimum(r,b)-g; al=np.where(m<.10,1,1-np.clip((m-.10)/.62,0,1)); c=(a-(1-al[...,None])*np.array([.985,.012,.99]))/np.maximum(al[...,None],.08)
    ex=np.clip(np.minimum(c[...,0],c[...,2])-c[...,1]-.02,0,1); c[...,0]-=ex; c[...,2]-=ex
    if not blue: c[...,2]=np.minimum(c[...,2],np.maximum(c[...,0],c[...,1])*1.04+.01); grey=(c[...,2]>c[...,1]*1.05); c[...,1]=np.where(grey&(al<.999),np.maximum(c[...,1],c[...,0]*.97),c[...,1])          # no violet left on the thin steel
    return np.clip(c,0,1),al
def clean(c,al,lo=.42,q=2.5):
    ins=(N.minimum_filter(al,3)>.96).astype(np.float32); w=N.gaussian_filter(ins,q)+1e-5; f=np.stack([N.gaussian_filter(c[...,i]*ins,q)/w for i in range(3)],-1); c=np.where(ins[...,None]>.5,c,f); return np.dstack([c,np.clip((al-lo)/(.92-lo),0,1)]).astype(np.float32)
def size(p,w,h):
    q=np.dstack([p[...,:3]*p[...,3:],p[...,3]]).astype(np.float32); q=np.dstack([np.asarray(Image.fromarray(q[...,i]).resize((w,h),Image.LANCZOS)) for i in range(4)]); return done(q)
def done(q):          # premultiplied to plain, with the colour carried on beyond the edge
    a=np.clip(q[...,3:],0,1); rgb=np.clip(q[...,:3]/np.maximum(a,1e-2),0,1); ins=(a[...,0]>.6).astype(np.float32); w=N.gaussian_filter(ins,3)+1e-5; f=np.stack([N.gaussian_filter(rgb[...,i]*ins,3)/w for i in range(3)],-1); return np.dstack([np.where(a>.4,rgb,np.where(w[...,None]>.02,f,rgb)),a])
def save(p,n): Image.fromarray((np.clip(p,0,1)*255+.5).astype('uint8')).save(f'{O}/{n}.png',optimize=True); print(n,p.shape)
if 'barrel' in do:
    im=Image.open(F+'/barrel_break.jpg'); p=clean(*key(im)); C=288; o=np.zeros((3*256,4*256,4),np.float32); low=[]
    for k in range(12):
        q=p[k//4*C:k//4*C+C,k%4*C:k%4*C+C]; big=q[...,3]>.5; l,_=N.label(big); body=l==np.argmax(np.bincount(l[l>0])); low.append(np.where(body.any(1))[0][-1]); xs=np.where(body[low[-1]-40:low[-1]].any(0))[0]; mid=(xs[0]+xs[-1])/2 if k<9 else C/2
        s=np.zeros((C,C,4),np.float32); dy=int(276-low[-1]); dx=int(round(C/2-mid)); s=np.roll(q,(dy,dx),(0,1)); s[:max(0,dy)]=0; o[k//4*256:k//4*256+256,k%4*256:k%4*256+256]=size(s,256,256)
    b=o[:256,:256,3]>.5; ys,xs=np.where(b); print('barrel stands',ys.min(),ys.max(),xs.min(),xs.max(),'of 256'); save(o,'prize/barrels')
if 'offer' in do:
    im=Image.open(F+'/offer_icons.jpg').convert('RGB'); a=np.asarray(im).astype(np.float32); print(a.shape)
    y0,y1,x0,x1=362,414,966,1044; z=a[y0:y1,x0:x1]; f=np.stack([N.gaussian_filter(N.median_filter(z[...,i],25),4) for i in range(3)],-1); m=np.zeros(z.shape[:2]); m[6:-6,6:-6]=1; m=N.gaussian_filter(m,3)[...,None]; a[y0:y1,x0:x1]=z*(1-m)+f*m          # the box had two bars across each other
    p=clean(*key(Image.fromarray(a.clip(0,255).astype('uint8')),True),lo=.25); W=im.width//3; yy,xx=np.mgrid[0:im.height,0:W]
    for i,n in enumerate(('laser','shield','sentry')):
        q=p[:,i*W:i*W+W].copy()
        if n=='laser': q[...,3]*=np.clip((yy-70)/120,0,1)
        if n=='sentry': q[...,3]*=np.clip((W-2-xx)/40,0,1)
        ys,xs=np.where(q[...,3]>.2); q=q[max(0,ys.min()-6):ys.max()+6,max(0,xs.min()-6):xs.max()+6]; s=max(q.shape[:2]); t=np.zeros((s,s,4),np.float32); u,v=(s-q.shape[0])//2,(s-q.shape[1])//2; t[u:u+q.shape[0],v:v+q.shape[1]]=q; save(size(t,320,320),'offer/'+n)
if 'heli' in do:
    c,al=key(Image.open(F+'/vehicle_b.jpg')); yy,xx=np.mgrid[0:al.shape[0],0:al.shape[1]]; al=al.copy()
    al[:172]=0; al[172:236,:534]=0; al[172:236,618:]=0          # what sticks up from the mast, and the hub's bare arms: the game turns its blades there
    al[476:706,506:528]*=(yy[476:706,506:528]>678)|((yy[476:706,506:528]>556)&(yy[476:706,506:528]<612)&(xx[476:706,506:528]>521))          # the thin rotor at its tail is a smear of air
    p=clean(c,al); ys,xs=np.where(p[...,3]>.2); y0,y1,x0,x1=ys.min()-6,ys.max()+6,xs.min()-6,xs.max()+6; h=int(460*(y1-y0)/(x1-x0)*.80); save(size(p[y0:y1,x0:x1],460,h),'prize/heli'); f=lambda x,y:(round((x-x0)/(x1-x0),3),round((y-y0)/(y1-y0),3)); print('hub',f(576,212),'pods',f(371,433),f(778,433),'guns',f(434,460),f(717,460))
if 'sentry' in do:
    p=clean(*key(Image.open(F+'/sentry_turn.jpg'))); W,H=336,378; K=400/W
    SRC=[(-64,0,0,179),(-58,1,0,172),(-49,2,0,160),(0,0,1,120),(47,1,1,158),(58,2,1,172),(64,3,1,179)]          # how far each drawing's barrels lean, its cell, how long they are, in 400ths of a cell
    far=lambda a:120+41*(abs(a)/50)**2 if abs(a)<=50 else 161+18*(abs(a)-50)/14
    yy,xx=np.mgrid[0:H,0:W].astype(np.float32); X,Y=xx*K-200,yy*K-150; frames=[]; whose=[]
    for a in range(-64,65,4):
        src=min(SRC,key=lambda s:abs(s[0]-a)+(0 if s[0] else -3)); t=np.radians(a-src[0]); w=np.clip((225-(Y+150))/50,0,1); w=w*w*(3-2*w); ca,sa=np.cos(-t*w),np.sin(-t*w); u,v=X*ca-Y*sa,X*sa+Y*ca          # the point of the drawing that comes here
        d=np.radians(src[0]); e=np.array([np.sin(d),-np.cos(d)]); on=u*e[0]+v*e[1]; k=(far(a)-55)/(src[3]-55); more=np.where(on>55,55+(on-55)/k-on,0)*w; u=u+more*e[0]; v=v+more*e[1]
        cell=p[src[2]*H:src[2]*H+H,src[1]*W:src[1]*W+W]; pre=np.dstack([cell[...,:3]*cell[...,3:],cell[...,3]]); q=np.dstack([N.map_coordinates(pre[...,i],[(v+150)/K,(u+200)/K],order=1) for i in range(4)])
        frames.append(size(done(q),256,288)); whose.append(SRC.index(src))
    o=np.zeros((3*288,11*256,4),np.float32)
    for i,f in enumerate(frames): o[i//11*288:i//11*288+288,i%11*256:i%11*256+256]=f
    save(o,'prize/sentry_turn'); print('drawn by',whose)
