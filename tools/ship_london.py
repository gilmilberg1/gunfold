"""The mothership over London: cut out of gil's picture, set large and low so that it shows below the interface, behind the tower of the clock, with
its beam coming down where the road ends; and the two crystals out of the river, as a picture of their own. ship_london.py ALIEN.jpg SKY.webp ROCKS.png"""
import sys,numpy as np
from PIL import Image,ImageDraw,ImageFilter
from scipy import ndimage as N
A=Image.open(sys.argv[1]).convert('RGB'); a=np.asarray(A).astype(np.float32); H,W=a.shape[:2]
def poly(p,size,blur,k=4): m=Image.new('L',(size[0]*k,size[1]*k)); ImageDraw.Draw(m).polygon([(x*k,y*k) for x,y in p],fill=255); return N.gaussian_filter(np.asarray(m.resize(size,Image.LANCZOS)).astype(np.float32)/255,blur)
# the clock's spire stands before the ship: that piece of the hull is taken from the other side, turned over
b=a.copy(); mid=379; x0,x1,y0=140,196,112; k=np.zeros((190-y0,x1-x0),np.float32); k[9:,9:-9]=1; k=N.gaussian_filter(k,3,mode='nearest')[...,None]
b[y0:190,x0:x1]=a[y0:190,x0:x1]*(1-k)+a[y0:190,2*mid-x1+1:2*mid-x0+1][:,::-1]*np.array([1.06,1.02,.98])*k
hull=[(104,126),(120,109),(170,92),(240,77),(300,63),(340,58),(420,59),(490,68),(560,84),(620,105),(653,126),(642,142),(592,160),(524,172),(440,176),(318,176),(232,166),(165,148),(118,136)]
m=poly(hull,(W,H),1.1); box=(96,50,662,182); s=float(1130)/(box[2]-box[0]); up=lambda q,f=Image.LANCZOS: np.asarray(q.resize((int((box[2]-box[0])*s),int((box[3]-box[1])*s)),f)).astype(np.float32)
c=up(Image.fromarray(b.clip(0,255).astype('uint8')).crop(box)); al=up(Image.fromarray((m*255).astype('uint8')).crop(box))/255; c=c+.55*(c-np.stack([N.gaussian_filter(c[...,i],2.2) for i in range(3)],-1)); rg=np.random.default_rng(3); c+=N.gaussian_filter(rg.normal(0,9,c.shape[:2]),.8)[...,None]; v=c.mean(-1,keepdims=True); lamps=np.clip((c[...,2:]-c[...,:1]-28)/45,0,1); c=c*lamps+(1-lamps)*np.array([.96,1.,1.05])*((v-88)*1.25+62)          # darker than the clouds, so that its outline stands out
S=np.asarray(Image.open(sys.argv[2]).convert('RGB')).astype(np.float32); h,w=S.shape[:2]; cx,low=668,440          # its middle and its lowest point in the far picture
X=int(cx-(mid-box[0])*s); Y=int(low-(176-box[1])*s); full=np.zeros((h,w),np.float32); col=np.zeros_like(S); ys=slice(max(Y,0),min(Y+c.shape[0],h)); xs=slice(max(X,0),min(X+c.shape[1],w)); full[ys,xs]=al[ys.start-Y:ys.stop-Y,xs.start-X:xs.stop-X]; col[ys,xs]=c[ys.start-Y:ys.stop-Y,xs.start-X:xs.stop-X]
front=poly([(404,226),(409,226),(411,256),(420,275),(433,308),(437,338),(456,370),(467,396),(470,474),(388,482),(377,384),(383,366),(393,338),(393,310),(401,268)],(w,h),.8)          # the clock's spire
yy,xx=np.mgrid[0:h,0:w].astype(np.float32); veil=np.exp(-((yy-(low-150))/70)**2)*.0+.03+.13*np.clip(np.abs(xx-cx)/560,0,1)**3; full*=(1-front)
air=np.stack([N.gaussian_filter(S[...,i],26) for i in range(3)],-1); shade=np.exp(-(((xx-cx)/520)**2+((yy-low-10)/62)**2))[...,None]*.30*(1-front[...,None]); S=S*(1-shade)
S=S*(1-full[...,None])+(col*(1-veil[...,None])+air*veil[...,None])*full[...,None]
d=np.clip((yy-(low-14))/(610-low),0,1); on=np.clip((yy-(low-14))/8,0,1)*np.clip((640-yy)/60,0,1); wide=9+16*d; ray=np.exp(-((xx-cx)/wide)**2)*(1-.35*d)+.42*np.exp(-((xx-cx)/(wide*3.6))**2)*(1-.3*d); foot=np.exp(-(((xx-cx)/150)**2+((yy-580)/34)**2))*.55; lamp=np.exp(-(((xx-cx)/60)**2+((yy-low+6)/10)**2))*1.1
L=(ray*on+foot+lamp)[...,None]*np.array([95,200,235]); S=255-(255-S)*(255-np.clip(L,0,255))/255
Image.fromarray(S.clip(0,255).astype('uint8')).save(sys.argv[2],quality=93)
# the crystals
o=[]
for bx in((14,364,104,452),(654,376,748,462)):
    q=a[bx[1]:bx[3],bx[0]:bx[2]]; cy=q[...,2]-q[...,0]; sat=np.clip((cy-26)/40,0,1); l,n=N.label(sat>.5); keep=l==np.argmax(np.bincount(l[l>0])); keep=N.binary_fill_holes(N.binary_closing(keep,iterations=3)); al=N.gaussian_filter(keep.astype(np.float32),.8); al*=np.clip((q.shape[0]-1-np.arange(q.shape[0]))/14.,0,1)[:,None]
    fill=q.copy(); idx=N.distance_transform_edt(~N.binary_erosion(keep,iterations=1),return_distances=False,return_indices=True); fill=q[idx[0],idx[1]]; im=Image.fromarray(np.concatenate([fill,al[...,None]*255],-1).clip(0,255).astype('uint8'),'RGBA').resize((256,256),Image.LANCZOS); print('crystal',bx,round(float(al.mean()),2)); o.append(im)
r=Image.new('RGBA',(512,256)); [r.paste(q,(256*i,0)) for i,q in enumerate(o)]; r.save(sys.argv[3])
