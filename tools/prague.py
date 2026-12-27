"""prague.py FROM_GIL : Wenceslas Square for stages 31 to 40, from gil's two pictures (the same street empty, and defended under a sky battle).
The street never moves in HOLD THE LINE, so his picture is laid over the ground and the house fronts from the very place it is seen from (shaders/square.gdshader):
the screen shows it point for point, and it still turns and shakes like a real place. Writes square.webp (alpha: 1 the city, 0 open sky) and skywar.png (what flies over it)."""
import sys,os,numpy as np
from PIL import Image,ImageDraw,ImageFilter
from scipy import ndimage as N
F=sys.argv[1]; O=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','game','worlds','prague'); G=lambda n:np.asarray(Image.open(f'{F}/{n}.jpg').convert('RGB')).astype(np.float32)/255
c,t=G('prague_clean'),G('prague_target'); H,W=c.shape[:2]
def paste(m,src): global c; m=N.gaussian_filter(m.astype(np.float32),1.2)[...,None]; c=c*(1-m)+src*m
d=N.gaussian_filter(np.abs(c-t).mean(-1),1.5)>.035; d[:640]=0; d=N.binary_opening(d,iterations=2); l,n=N.label(N.binary_dilation(d,iterations=6)); big=np.isin(l,[i+1 for i,s in enumerate(N.sum(l>0,l,range(1,n+1))) if s>900]); m=N.binary_erosion(N.binary_fill_holes(big),iterations=4)
yy,xx=np.mgrid[:H,:W]; paste(m&~((yy>1000)&(xx>620))&(yy<1095),t)          # the nearest blocks stay away: one stands on the road itself, of the other only an end would show
# fine points on domes and spires go: open sky is drawn over them from both sides
def sky(x0,y0,x1,y1):
    a,b=c[y0:y1,x0-3:x0].mean(1),c[y0:y1,x1:x1+3].mean(1); k=np.linspace(0,1,x1-x0)[None,:,None]; c[y0:y1,x0:x1]=a[:,None]*(1-k)+b[:,None]*k
for b in((370,298,385,311),(230,372,239,390),(518,372,526,389),(190,360,196,372),(205,360,211,372),(445,362,452,372),(456,362,463,372)): sky(*b)
c=np.clip(c+.55*(c-np.stack([N.gaussian_filter(c[...,i],1.0) for i in range(3)],-1)),0,1)
# where the sky is open: up from the first dark or detailed thing in every column
g=c.mean(-1); s=np.zeros((H,W),bool); base=N.gaussian_filter1d(np.array([[c[y,:].mean(0)] for y in range(H)])[:,0],3,axis=0)
grad=np.abs(np.gradient(N.gaussian_filter(g,.8),axis=0))+np.abs(np.gradient(N.gaussian_filter(g,.8),axis=1))
for x in range(W):
    q=np.where(grad[200:460,x]>.022)[0]; s[:200+(q[0] if len(q) else 200),x]=1
top=N.median_filter(s.sum(0),11); mid=np.abs(np.arange(W)-378)<30; top=np.where(mid,s.sum(0),top); s=yy<top[None,:]; s[:290]=1; city=N.gaussian_filter((~s).astype(np.float32),.8)
# the view: 1600 high, 64 degrees, looking 17 degrees down from 9 m; the picture's horizon falls on the game's
VW,VH,f=1300,1600,800/np.tan(np.radians(32)); down=np.radians(17); STRETCH=1.08
def ray(px,py): a=down+np.arctan((py-800)/f); D=9/np.tan(a); z=D*np.cos(down)+9*np.sin(down); return D,(px-VW/2)*z/f          # how far off on the ground, and how far to the side
def spot(D,X): a=np.arctan(9/D)-down; z=D*np.cos(down)+9*np.sin(down); return VW/2+X*f/z,800+f*np.tan(a)
py,px=np.mgrid[:VH,:VW].astype(np.float32)+.5; g_=c[H-60:H-5,190:570].mean((1,2)); END=float(H-60+int(np.argmin(g_-N.gaussian_filter(g_,9))))+1.; print('turned over at',END); D0,_=ray(px[0],np.full(VW,END)); D0=D0[0]
near=py>END; D,X=ray(px,np.maximum(py,500)); X2=X+.37*np.clip((3.2-np.abs(X))/.9,0,1); qx,qy=spot(2*D0-D,X2); px=np.where(near,qx,px); py=np.where(near,qy,py)          # nearer than the picture reaches, the road is turned over
u=(px-VW/2)/STRETCH+W/2; u=np.where(u<0,-u,u); u=np.where(u>W-1,2*(W-1)-u,u); v=py-1.
o=np.stack([N.map_coordinates(c[...,i],[v,u],order=3,mode='nearest') for i in range(3)]+[N.map_coordinates(city,[v,u],order=1,mode='nearest')],-1).clip(0,1)
o[...,:3]*=np.where(near,1.,1.)[...,None]
Image.fromarray((o*255+.5).astype('uint8')).save(O+'/square.webp',quality=90,method=6,alpha_quality=60,exact=True); print('square',os.path.getsize(O+'/square.webp')//1024,'KB')
# ---- what flies, from his sheet of ships: the mothership whole and hit, a fighter whole and in two burning halves; and a missile, scraps, smoke, a glow
p=np.asarray(Image.open(f'{F}/prague_ships.jpg').convert('RGB')).astype(np.float32)/255; al=np.clip(1-(np.minimum(p[...,0],p[...,2])-p[...,1]-.14)/.5,0,1); q=(p-(1-al[...,None])*np.array([.99,.02,.98]))/np.maximum(al[...,None],.1); q[...,2]=np.minimum(q[...,2],q[...,1]*1.04+.03); al=np.clip((al-.35)/.5,0,1)
yy,xx=np.mgrid[:864,:1152].astype(np.float32)
for x,y in((201,156),(377,156),(115,163),(477,163),(680,162),(1046,163)):          # the glints on its seam were four-pointed: round now
    r=np.hypot(xx-x,yy-y); z=np.s_[y-24:y+24,x-24:x+24]; k=np.clip((17-r[z])/5,0,1)[...,None]; b=np.stack([N.median_filter(q[...,i][z],21) for i in range(3)],-1); q[z]=q[z]*(1-k)+b*k; q[z]=np.clip(q[z]+np.exp(-(r[z]/7)**2)[...,None]*np.array([1.,.20,.14])+np.exp(-(r[z]/3)**2)[...,None]*np.array([.2,.6,.5]),0,1)
P=np.dstack([q,al]).clip(0,1); A=Image.new('RGBA',(1024,640)); rng=np.random.default_rng(4)
def lay(x0,y0,x1,y1,at,size,keep=None):
    c=P[y0:y1,x0:x1].copy()
    if keep is not None: c[...,3]*=keep(xx[y0:y1,x0:x1],yy[y0:y1,x0:x1])
    im=Image.fromarray((np.dstack([c[...,:3]*c[...,3:],c[...,3]])*255+.5).astype('uint8')).resize(size,Image.LANCZOS); a=np.asarray(im).astype(np.float32); a[...,:3]=np.where(a[...,3:]>0,a[...,:3]*255/np.maximum(a[...,3:],1),0); A.paste(Image.fromarray(a.clip(0,255).astype('uint8')),at)
lay(32,90,544,410,(0,0),(512,320)); lay(608,90,1120,410,(512,0),(512,320))
lay(70,520,518,800,(0,320),(256,160)); cutl=lambda x,y: np.clip(((862+(y-650)*.55)-x)/6,0,1)
lay(646,520,1094,800,(256,320),(256,160),cutl); lay(646,520,1094,800,(512,320),(256,160),lambda x,y:1-cutl(x,y))
S=4; m=Image.new('RGBA',(64*S,64*S)); d=ImageDraw.Draw(m); d.polygon([(32*S,2*S),(36*S,14*S),(36*S,54*S),(28*S,54*S),(28*S,14*S)],fill=(196,200,210,255)); d.rectangle([34*S,14*S,36*S,54*S],fill=(255,190,120,255)); d.polygon([(28*S,42*S),(22*S,58*S),(28*S,54*S)],fill=(120,124,136,255)); d.polygon([(36*S,42*S),(42*S,58*S),(36*S,54*S)],fill=(200,150,110,255)); A.paste(m.resize((64,64),Image.LANCZOS),(0,480))
for j in range(3):
    m=Image.new('RGBA',(64*S,64*S)); d=ImageDraw.Draw(m); n=7; r=[rng.uniform(10,24)*S for _ in range(n)]; d.polygon([(32*S+r[i]*np.cos(i*6.283/n)*1.3,32*S+r[i]*np.sin(i*6.283/n)*.7) for i in range(n)],fill=(168,156,136,255),outline=(255,140,50,255),width=3*S); A.paste(m.resize((64,64),Image.LANCZOS),(64+64*j,480))
yy,xx=np.mgrid[:128,:128]/63.5-1; r=np.hypot(yy,xx)
puff=np.zeros((128,128,4)); no=sum(N.gaussian_filter(rng.normal(size=(128,128)),q)*q*w for q,w in((14,.5),(6,.5),(3,.35))); no/=np.abs(no).max(); puff[...,:3]=.80+.20*np.clip(-yy+no,-1,1)[...,None]*.7; puff[...,3]=np.clip((.74-r+no*.30)/.40,0,1)**1.3; A.paste(Image.fromarray((puff.clip(0,1)*255).astype('uint8')),(256,480))
glow=np.zeros((128,128,4)); glow[...,:3]=1; glow[...,3]=np.clip(np.exp(-(r/.33)**2)+.35*np.clip(1-r,0,1)**2,0,1)*np.clip((1-r)*6,0,1); A.paste(Image.fromarray((glow*255).astype('uint8')),(384,480)); A.save(O+'/skywar.png')
