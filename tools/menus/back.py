"""What stands behind the menus: gil's bridge, demons and commando in one picture, with smoke, embers and rim light."""
import numpy as np, random, math, sys
from PIL import Image,ImageFilter,ImageDraw
from scipy import ndimage as N
G='/mnt/project-files/gunfold-build/unreleased/from-gil/'; W,H=720,1600
def lin(im): return np.asarray(im.convert('RGB'),np.float32)/255
def bridge(zoom=1.0,cx=.5,top=0.,blur=0):
    im=Image.open(G+'0e9d28a5-IMG_1000247841.jpg').convert('RGB'); w,h=im.size; cw=w/zoom*(W/H)/(w/h) if W/H<w/h else w/zoom; ch=cw*H/W; x=(w-cw)*cx; y=(h-ch)*top
    im=im.resize((W,H),Image.LANCZOS,box=(x,y,x+cw,y+ch)); return lin(im.filter(ImageFilter.GaussianBlur(blur)) if blur else im)
def cloud(seed,s=1.,oct=5):
    r=np.random.RandomState(seed); o=np.zeros((H,W),np.float32); a=1
    for i in range(oct):
        k=int(5*2**i*s)+2; n=r.rand(int(k*H/W)+2,k).astype(np.float32); o+=a*np.asarray(Image.fromarray(n).resize((W,H),Image.BICUBIC)); a*=.55
    o-=o.min(); return o/o.max()
def figure(a,im,x,foot,h,shade=1.,sat=1.,rim=None,fog=None,fogk=0.,low=None,blur=0,flip=False,sharp=0):
    """im on the picture a, its feet at (x,foot), h tall. rim: (dx,dy,colour,strength); low: it sinks into haze from here down"""
    im=im.transpose(Image.FLIP_LEFT_RIGHT) if flip else im; im0=im.height; w=int(im.width*h/im.height); im=im.resize((w,int(h)),Image.LANCZOS)
    up=h/im0; 
    if up>1.05: q=np.asarray(im.getchannel('A'),np.float32)/255; q=np.clip((N.gaussian_filter(q,1.15*up)-.5)*1.5/up*1.6+.42,0,1); im.putalpha(Image.fromarray((q*255).astype('uint8')))
    if sharp: q=im.filter(ImageFilter.UnsharpMask(2.2,sharp,1)); q.putalpha(im.getchannel('A')); im=q
    if blur: im=im.filter(ImageFilter.GaussianBlur(blur))
    L=Image.new('RGBA',(W,H)); L.paste(im,(int(x-w/2),int(foot-h))); l=np.asarray(L,np.float32)/255; al=l[...,3]; c=l[...,:3]; g=c.mean(-1,keepdims=True); c=(g+(c-g)*sat)*shade
    if rim:
        for dx,dy,col,k in rim: e=np.clip(al-N.shift(al,(dy,dx),order=1),0,1); e=N.gaussian_filter(e,1.8); c=c+e[...,None]*np.array(col)*k*(.35+g)
    if fog is not None: c=c*(1-fogk)+np.array(fog)*fogk
    if low: al=al*np.clip((low[1]-np.mgrid[0:H,0:W][0])/(low[1]-low[0]),0,1)
    return a*(1-al[...,None])+c*al[...,None]
def glow(a,x,y,rx,ry,col,k): yy,xx=np.mgrid[0:H,0:W]; m=np.exp(-(((xx-x)/rx)**2+((yy-y)/ry)**2)); return 1-(1-np.clip(a,0,1))*(1-np.clip(m[...,None]*np.array(col)*k,0,1))
def smoke(a,y0,y1,col,k,seed,s=1.):
    yy=np.mgrid[0:H,0:W][0]; m=np.exp(-(((yy-(y0+y1)/2)/((y1-y0)/2))**2)*1.2)*np.clip(cloud(seed,s)*1.9-.45,0,1)*k; return a*(1-m[...,None])+np.array(col)*m[...,None]
def embers(a,n,seed,y0=0,y1=H,col=(1,.5,.12)):
    r=random.Random(seed); S=2; L=Image.new('L',(W*S,H*S)); d=ImageDraw.Draw(L)
    for _ in range(n): x,y=r.uniform(0,W)*S,r.uniform(y0,y1)*S; q=r.uniform(.8,2.6)*S*r.random(); t=r.uniform(-.6,.3); l=q*r.uniform(1,5); d.line((x,y,x+l*math.sin(t),y-l*math.cos(t)),fill=int(255*r.uniform(.4,1)),width=max(1,int(q)))
    m=np.asarray(L.resize((W,H),Image.LANCZOS),np.float32)/255; m=m*1.3+N.gaussian_filter(m,4)*1.6; return a+m[...,None]*np.array(col)
def grade(a,con=1.15,ex=1.,vig=.55,tint=(1.03,1.,.96)):
    a=np.clip(a,0,None)*ex; a=np.where(a<.8,a,.8+.2*(1-np.exp(-(a-.8)/.2))); a=np.clip((a-.5)*con+.5-.02,0,1); yy,xx=np.mgrid[0:H,0:W]; v=1-vig*np.clip((np.hypot((xx-W/2)/(W*.75),(yy-H/2)/(H*.62))-.55)/.7,0,1); return a*v[...,None]*np.array(tint)
def D(i): return Image.open(f'/tmp/art/cut_b{i}.png')
def A(i):
    im=Image.open(f'/tmp/art/cut_a{i}.png')
    if i==80:          # the sliver of the rifle at his left elbow is cut off by the edge of the picture and would only shine there
        a=np.asarray(im.getchannel('A')).copy(); a[int(im.height*.24):int(im.height*.36),:int(im.width*.185)]=0; im=im.copy(); im.putalpha(Image.fromarray(a))
    return im
def horde(a,rows,seed=2,fog=(.55,.34,.22)):
    r=random.Random(seed)
    for foot,h,n,half,fk in rows:
        xs=[360+half*((i+.5)/n*2-1)+r.uniform(-.25,.25)*half/n for i in range(n)]; r.shuffle(xs)
        for x in xs: a=figure(a,D(r.choice([170,171,172,174,176,178,180,182,184,186])),x,foot+r.uniform(-5,5),h*r.uniform(.93,1.07),shade=.85,rim=[(-2,2,(1,.55,.2),.9)],fog=fog,fogk=fk)
    return a
def join(back,ui,out,shadow=.6):
    u=np.asarray(Image.open(ui).convert('RGBA'),np.float32)/255; al=u[...,3]; s=N.gaussian_filter(N.shift(al,(14,4),order=0),13)*shadow; s=np.maximum(s,N.gaussian_filter(N.shift(al,(5,1),order=0),4)*shadow); b=back*(1-s[...,None]); c=b*(1-al[...,None])+u[...,:3]*al[...,None]
    br=np.clip(u[...,:3]-.72,0,1)*al[...,None]; g=N.gaussian_filter(br,(16,16,0))*1.0+N.gaussian_filter(br,(5,5,0))*.45; c=1-(1-np.clip(c,0,1))*(1-np.clip(g,0,1)); Image.fromarray((np.clip(c,0,1)*255).astype('uint8')).save(out,quality=94)
