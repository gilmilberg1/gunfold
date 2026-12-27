"""The two paintings behind the STEEL menus: London under the ship, the many-legged queen over the bridge, her aliens, and the commando. paint.py OUT"""
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from back import *
O=sys.argv[1]
def keep(a,n): Image.fromarray((np.clip(a,0,1)*255+.5).astype('uint8')).save(f'{O}/{n}.webp',quality=92,method=6); print(n)
T=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))+'/../game/worlds/london/'
def pose(n,i): im=Image.open(T+n+'.png').convert('RGBA'); w,h=im.width//3,im.height//2; im=im.crop((i%3*w,i//3*h,i%3*w+w,i//3*h+h)); return im.crop(im.getchannel('A').point(lambda v:255*(v>40)).getbbox())
def cut(n,k):          # one pose straight from gil's picture, larger than in the game
    f='/tmp/puppets/'+n+'.png'; im=Image.open(f if os.path.exists(f) else G+n+'.jpg').convert('RGB'); w,h=im.width/4,im.height/3; im=im.crop((int(k%4*w),int(k//4*h),int(k%4*w+w),int(k//4*h+h))); im=im.resize((im.width*4,im.height*4),Image.LANCZOS); a=np.asarray(im,np.float32)/255
    al=np.clip(1-(np.minimum(a[...,0],a[...,2])-a[...,1]-.14)/.5,0,1); c=(a-(1-al[...,None])*np.array([.99,.02,.98]))/np.maximum(al[...,None],.1); ex=np.clip(np.minimum(c[...,0],c[...,2])-c[...,1]-.015,0,1); c[...,0]-=ex; c[...,2]-=ex; al=np.clip((al-.4)/.5,0,1)
    im=Image.fromarray((np.clip(np.dstack([c,al]),0,1)*255).astype('uint8')); return im.crop(im.getchannel('A').point(lambda v:255*(v>40)).getbbox())
ICE=(.35,.80,1.); HAZE=(.40,.52,.60)
def host(a,rows,seed=2):
    r=random.Random(seed); run=[pose('run',i) for i in range(6)]; arm=[pose('armour',i) for i in range(6)]
    for foot,h,n,half,fk in rows:
        xs=[360+half*((i+.5)/n*2-1)+r.uniform(-.25,.25)*half/n for i in range(n)]; r.shuffle(xs)
        for x in xs: big=r.random()<.22; a=figure(a,r.choice(arm if big else run),x,foot+r.uniform(-5,5),h*r.uniform(.93,1.07)*(1.05 if big else 1),shade=.80,flip=r.random()<.5,rim=[(-2,2,ICE,.8)],fog=HAZE,fogk=fk)
    return a
def london(zoom,cx,top): im=Image.open(G+'london_alien.jpg').convert('RGB'); w,h=im.size; cw=w/zoom*(W/H)/(w/h); ch=cw*H/W; x=(w-cw)*cx; y=(h-ch)*top; return lin(im.resize((W,H),Image.LANCZOS,box=(x,y,x+cw,y+ch)))
a=london(1.0,.5,0)*np.array([.62,.70,.80]); a=glow(a,360,640,330,320,(.12,.55,.85),.60); a=smoke(a,360,900,(.20,.28,.34),.6,3)
a=figure(a,cut('alien_ice_boss',0),360,1010,640,shade=.92,rim=[(-5,4,ICE,1.3),(5,3,(.2,.6,1.),.8)],low=(930,1015),sharp=60)
a=glow(a,360,880,420,130,(.15,.55,.80),.40); a=smoke(a,800,990,(.24,.33,.40),.7,7,1.3); a=host(a,[(950,150,8,260,.35),(1000,190,7,300,.18),(1065,240,5,330,.05)]); a=smoke(a,960,1110,(.12,.17,.21),.6,11,1.5)
a=figure(a,A(80),205,1560,800,shade=.90,rim=[(-5,5,(1,.62,.30),1.2),(4,3,ICE,1.1)],sharp=110)
yy=np.mgrid[0:H,0:W][0]; a*=(1-.80*np.clip((yy-1080)/330,0,1))[...,None]; keep(grade(embers(a,40,5,col=(.5,.85,1.)),tint=(.98,1.,1.03)),'back')
b=london(1.0,.5,0)*np.array([.36,.44,.54]); b=glow(b,360,420,420,300,(.05,.30,.55),.45); b=host(b,[(620,150,8,200,.3),(760,230,6,260,.15),(930,330,4,300,.05)],5); b=figure(b,cut('alien_ice_giant',0),330,1560,640,shade=.66,rim=[(4,3,ICE,1.0)],sharp=50); b=N.gaussian_filter(b,(2.5,2.5,0)); keep(grade(embers(b*.62,40,9,col=(.5,.85,1.)),1.1,tint=(.98,1.,1.03)),'back_end')
