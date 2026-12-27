"""gil's sheet of small things, cut from magenta: polish.py [sheet.jpg]. Four by two: the crystal wide, turned, narrow; the saw from above;
the mine with its dome off, on; the laser cannon from behind with its coils off, glowing.
prize/gem.png (three turns side by side), prize/saw.png, prize/mine_pair.png and prize/cannon.png (off, on), prize/polish.json (what the game has to know about them:
how wide the crystal is in each turn, where they stand, where the cannon's mouth is), cards/{mine,saw,laser}.webp and offer/laser.png (the small picture before the squad)."""
import sys; ARG=sys.argv[1:]; sys.argv=['x','nothing']
import os,json; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from gil_evening import *
from PIL import ImageFilter
im=Image.open(ARG[0] if ARG else F+'/polish.jpg').convert('RGB'); W,H=im.size; cw,ch=W/4,H/2; plain=clean(*key(im)); blue=clean(*key(im,True)); info={}
def cell(i,tone):
    y,x=divmod(i,4); q=tone[int(y*ch):int(y*ch+ch),int(x*cw):int(x*cw+cw)].copy(); l,n=N.label(q[...,3]>.3); big=np.argmax(np.bincount(l[l>0])); near=N.binary_dilation(l==big,iterations=6); q[...,3]*=near; return q
def box(a,t=.4): ys,xs=np.where(a>t); return ys.min(),ys.max()+1,xs.min(),xs.max()+1
def cut(q,y0,y1,x0,x1):          # with room beyond the edge
    o=np.zeros((y1-y0,x1-x0,4),np.float32); a,b,c,d=max(0,y0),min(q.shape[0],y1),max(0,x0),min(q.shape[1],x1); o[a-y0:b-y0,c-x0:d-x0]=q[a:b,c:d]; return o
def crisp(q,much=.7,gain=1.12,rim=.0):          # as it has to look small on a phone
    c,a=q[...,:3],q[...,3]; soft=np.stack([N.gaussian_filter(c[...,i],1.3) for i in range(3)],-1); c=np.clip(np.clip(c+(c-soft)*much,0,1)**.92*gain,0,1)
    if rim: e=N.gaussian_filter(np.clip(a-N.shift(a,(4,2),order=1),0,1),.9)*a; c=np.clip(c+e[...,None]*np.array([.62,.44,.24])*rim,0,1)
    return np.dstack([c,np.clip((a-.10)/.78,0,1)])
# the crystal: he got them standing in iron feet, so only what is above those is taken, down to where the sides run straight, and the same again upside down below it, a little darker
G=np.zeros((128,3*128,4),np.float32); info['gem']=[]; DOWN=150
for i in range(3):
    q=cell(i,blue)[:DOWN]; y0,_,x0,x1=box(q[...,3]); q=q[y0:]; n=len(q); low=q[::-1].copy(); low[...,:3]*=np.linspace(1,.66,n)[:,None,None]; w=np.vstack([q,low[1:]]); k=N.gaussian_filter1d(w,2.2,axis=0); f=np.exp(-((np.arange(len(w))-n+1)/5.)**2)[:,None,None]; w=w*(1-f)+k*f
    s=int(len(w)*1.10); cy,cx=len(w)//2,(x0+x1)//2; G[:,i*128:i*128+128]=crisp(size(cut(w,cy-s//2,cy-s//2+s,cx-s//2,cx-s//2+s),128,128),.9,1.16); info['gem'].append(round(float(x1-x0)/len(w),3))
a=G[...,3]; o=np.clip(N.gaussian_filter(N.maximum_filter(a,(7,7)),1.0),0,1)*.88; o[:,[0,127,128,255,256,383]]=0; G=np.dstack([(G[...,:3]*a[...,None]+np.array([.01,.05,.20])*(1-a[...,None])),np.maximum(a,o)]).astype(np.float32)          # a dark edge, so that it stands out on snow and before blue aliens
save(G,'prize/gem')
# the saw: its middle where its rim says, so that it turns without a wobble
q=cell(3,plain); y0,y1,x0,x1=box(q[...,3]); s=int(max(y1-y0,x1-x0)*1.03); cy,cx=(y0+y1)//2,(x0+x1)//2; saw=crisp(size(cut(q,cy-s//2,cy-s//2+s,cx-s//2,cx-s//2+s),256,256)); print('saw',(x1-x0)/(y1-y0)); save(saw,'prize/saw')
def pair(i,j,tall,tone,rim):          # the same thing off and on: laid over each other where its steel is, one box for both
    p,q=cell(i,tone),cell(j,tone); a,c=[N.gaussian_filter((z[...,:3].mean(-1)*z[...,3]),1.) for z in (p,q)]; f=np.fft.ifft2(np.fft.fft2(a)*np.conj(np.fft.fft2(c))).real; dy,dx=np.unravel_index(np.argmax(f),f.shape); dy,dx=[d-n if d>n//2 else d for d,n in ((dy,f.shape[0]),(dx,f.shape[1]))]
    if abs(dy)>40 or abs(dx)>40: B0,B1=box(p[...,3]),box(q[...,3]); dy,dx=B0[1]-B1[1],(B0[2]+B0[3]-B1[2]-B1[3])//2
    q=np.roll(q,(dy,dx),(0,1)); B0,B1=box(p[...,3]),box(q[...,3]); y0,y1,x0,x1=min(B0[0],B1[0])-4,max(B0[1],B1[1])+4,min(B0[2],B1[2])-4,max(B0[3],B1[3])+4; w=int(round(tall*(x1-x0)/(y1-y0)/4))*4; print('  moved by',dy,dx,'cell',w,tall)
    o=np.zeros((tall,2*w,4),np.float32)
    for k,z in enumerate((p,q)): o[:,k*w:k*w+w]=crisp(size(cut(z,y0,y1,x0,x1),w,tall),rim=rim)
    return o,w
m,w=pair(4,5,192,plain,.8); save(m,'prize/mine_pair'); info['mine']={'aspect':round(w/192,3)}
c,w=pair(6,7,320,blue,.8); save(c,'prize/cannon'); top=c[:,:w,3]>.5; ys=np.where(top.any(1))[0]; row=top[ys[0]+4:ys[0]+14].any(0); xs=np.where(row)[0]
info['cannon']={'aspect':round(w/320,3),'mouth':[round(float(xs[0]+xs[-1])/2/w,3),round(float(ys[0]+6)/320,3)]}
json.dump(info,open(O+'/prize/polish.json','w')); print(info)
# the cards: what is on them now stays behind, the new thing comes before it
def card(name,things,tint,keep):
    back=Image.open(O+'/cards/tank.webp').convert('RGB'); a=np.asarray(back.filter(ImageFilter.GaussianBlur(26)),np.float32)/255; n=a.shape[0]; yy,xx=np.mgrid[0:n,0:n]/n; glow=np.exp(-(((xx-.5)/.42)**2+((yy-.45)/.34)**2)); a=a*.45+glow[...,None]*np.array(tint)
    for draw in keep: a=draw(a,xx,yy)
    for q,h,x,y in things:          # its height, the middle of its foot
        k=int(n*h); z=size(q,int(k*q.shape[1]/q.shape[0]),k); y0,x0=int(n*y)-k,int(n*x)-z.shape[1]//2; u=cut(z,-y0,-y0+n,-x0,-x0+n); a=a*(1-u[...,3:])+u[...,:3]*u[...,3:]
    Image.fromarray((a.clip(0,1)*255).astype('uint8')).save(f'{O}/cards/{name}.webp',quality=91); print('cards/'+name,n)
def ray(a,xx,yy): d=np.abs(xx-.5); up=np.clip((.40-yy)/.05,0,1); return np.clip(a+up[...,None]*(np.exp(-(d/.022)**2)[...,None]*np.array([1.,1.,1.])+np.exp(-(d/.085)**2)[...,None]*np.array([.10,.55,.85])),0,1)
w=m.shape[1]//2; card('mine',[(m[:,w:],.34,.80,.52),(m[:,w:],.56,.44,.90)],[.52,.13,.08],[]); card('saw',[(saw,.80,.5,.90)],[.50,.26,.08],[]); w=c.shape[1]//2; card('laser',[(c[:,w:],.70,.5,1.0)],[.05,.24,.42],[ray])
q=np.zeros((320,320,4),np.float32); q[:,160-w//2:160-w//2+w]=c[:,w:]; save(q,'offer/laser')
