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
py,px=np.mgrid[:VH,:VW].astype(np.float32)+.5; END=H-6.; D0,_=ray(px[0],np.full(VW,END)); D0=D0[0]
near=py>END; D,X=ray(px,np.maximum(py,500)); qx,qy=spot(2*D0-D,X); px=np.where(near,qx,px); py=np.where(near,qy,py)          # nearer than the picture reaches, the road is turned over
u=(px-VW/2)/STRETCH+W/2; u=np.where(u<0,-u,u); u=np.where(u>W-1,2*(W-1)-u,u); v=py-1.
o=np.stack([N.map_coordinates(c[...,i],[v,u],order=3,mode='nearest') for i in range(3)]+[N.map_coordinates(city,[v,u],order=1,mode='nearest')],-1).clip(0,1)
o[...,:3]*=np.where(near,1.,1.)[...,None]
Image.fromarray((o*255+.5).astype('uint8')).save(O+'/square.webp',quality=90,method=6,alpha_quality=60,exact=True); print('square',os.path.getsize(O+'/square.webp')//1024,'KB')
# ---- what flies: a ship of dark blades round a red heart, its two halves, a missile, a burning scrap
S=4; A=Image.new('RGBA',(512,256)); rng=np.random.default_rng(4)
def ship():
    w,h=256*S,128*S; im=Image.new('RGBA',(w,h)); dr=ImageDraw.Draw(im)
    for side in(-1,1):
        for k,(ang,ln,wd) in enumerate([(-9,.66,10),(10,.60,10),(-5,.88,11),(6,.80,11),(0,1.0,13)] if side<0 else [(-14,.50,12),(13,.46,12),(-7,.62,13),(6,.60,13),(-1,.70,14)]):          # long blades before, short thick ones behind
            a=np.radians(ang); L=122*S*ln; p=[]
            for q in np.linspace(0,1,24): r=wd*S*np.sin(np.pi*min(1,(q*.86+.14)))**.6*(1-q*.35); p.append((q*L,r))
            pts=[(x,-r) for x,r in p]+[(x,r*.8) for x,r in p[::-1]]; R=lambda x,y:(w/2+side*(x*np.cos(a)-y*np.sin(a)),h/2+x*np.sin(a)+y*np.cos(a)-x*x/L*.02)
            b=20+k*6; dr.polygon([R(*q) for q in pts],fill=(b,b+3,b+12,255)); dr.line([R(x,-r) for x,r in p],fill=(82,86,104,255),width=S); dr.line([R(x,r*.1) for x,r in p[2:-3]],fill=(14,14,22,255),width=int(1.2*S))
            for q in(.35,.55,.75): x,r=p[int(q*23)]; dr.line([R(x,-r*.8),R(x+3*S,r*.6)],fill=(70,34,44,255),width=S)
    dr.ellipse([w/2-26*S,h/2-15*S,w/2+26*S,h/2+13*S],fill=(34,33,44,255))
    for e in range(9): q=e/9; dr.ellipse([w/2-(24-e*2)*S,h/2-(14-e*1.1)*S,w/2+(24-e*2)*S,h/2+(8-e*1.2)*S],fill=tuple(int(34+q*44+z) for z in(0,2,12))+(255,))
    for x_ in(-15,-8,8,15): dr.line([w/2+x_*S,h/2-10*S,w/2+x_*.8*S,h/2+10*S],fill=(18,18,26,255),width=int(1.2*S))
    gl=Image.new('RGBA',(w,h)); gd=ImageDraw.Draw(gl); gd.ellipse([w/2-13*S,h/2-5*S,w/2+13*S,h/2+6*S],fill=(255,58,40,255)); im.alpha_composite(gl.filter(ImageFilter.GaussianBlur(5*S))); im.alpha_composite(gl.filter(ImageFilter.GaussianBlur(S))); ImageDraw.Draw(im).ellipse([w/2-7*S,h/2-2*S,w/2+7*S,h/2+3*S],fill=(255,214,190,255))
    return im.resize((256,128),Image.LANCZOS)
sh=ship(); A.paste(sh,(0,0))
torn=np.asarray(sh).copy(); xx=np.arange(256)[None,:]; edge=150+10*np.sin(np.arange(128)*.32)+rng.normal(0,3,128); k=xx<edge[:,None]; e=np.clip(1-np.abs(xx-edge[:,None])/10,0,1)*k; torn[...,:3]=np.clip(torn[...,:3]+e[...,None]*np.array([255,120,20]),0,255); torn[...,3]=torn[...,3]*k; A.paste(Image.fromarray(torn),(256,0))
m=Image.new('RGBA',(64*S,64*S)); q=ImageDraw.Draw(m); q.polygon([(32*S,2*S),(36*S,14*S),(36*S,54*S),(28*S,54*S),(28*S,14*S)],fill=(196,200,210,255)); q.rectangle([34*S,14*S,36*S,54*S],fill=(255,190,120,255)); q.polygon([(28*S,42*S),(22*S,58*S),(28*S,54*S)],fill=(120,124,136,255)); q.polygon([(36*S,42*S),(42*S,58*S),(36*S,54*S)],fill=(200,150,110,255)); A.paste(m.resize((64,64),Image.LANCZOS),(0,128))
for j in range(3):
    m=Image.new('RGBA',(64*S,64*S)); q=ImageDraw.Draw(m); n=7; r=[rng.uniform(9,24)*S for _ in range(n)]; q.polygon([(32*S+r[i]*np.cos(i*6.283/n)*1.3,32*S+r[i]*np.sin(i*6.283/n)*.7) for i in range(n)],fill=(34,32,40,255),outline=(255,150,60,255),width=2*S); A.paste(m.resize((64,64),Image.LANCZOS),(64+64*j,128))
yy,xx=np.mgrid[:128,:128]/63.5-1; r=np.hypot(yy,xx)
puff=np.zeros((128,128,4)); no=sum(N.gaussian_filter(rng.normal(size=(128,128)),q)*q*w for q,w in((14,.5),(6,.5),(3,.35))); no/=np.abs(no).max(); puff[...,:3]=.80+.20*np.clip(-yy+no,-1,1)[...,None]*.7; puff[...,3]=np.clip((.74-r+no*.30)/.40,0,1)**1.3; A.paste(Image.fromarray((puff.clip(0,1)*255).astype('uint8')),(256,128))
glow=np.zeros((128,128,4)); glow[...,:3]=1; glow[...,3]=np.clip(np.exp(-(r/.33)**2)+.35*np.clip(1-r,0,1)**2,0,1)*np.clip((1-r)*6,0,1); A.paste(Image.fromarray((glow*255).astype('uint8')),(384,128)); A.save(O+'/skywar.png')
