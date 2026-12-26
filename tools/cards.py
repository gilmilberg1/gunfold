"""The pictures on the upgrade cards: gil's demon and commando, things painted for this bridge, fire, ice and lightning. cards.py OUTDIR"""
import sys,os,math,random; import numpy as np
from PIL import Image,ImageDraw,ImageFilter
from scipy import ndimage as N
OUT=sys.argv[1]; os.makedirs(OUT,exist_ok=True); S=512
sky=Image.open('../game/worlds/storm/sky.webp').convert('RGB')
FROM='/mnt/project-files/gunfold-build/unreleased/from-gil/'
def alien(i):          # gil's crystal aliens, where the demon used to stand: one pose out of a sheet, off its magenta
    sheet,k={170:('run',8),171:('run',4),172:('run',9),174:('run',8),176:('run',5),178:('run',10),180:('run',4),182:('run',6),184:('run',9),186:('giant',10)}[i]; f=f'/tmp/art/alien_{sheet}{k}.png'
    if not os.path.exists(f):
        im=Image.open(FROM+f'alien_ice_{sheet}.jpg').convert('RGB'); w,h=im.width/4,im.height/3; im=im.crop((int(k%4*w),int(k//4*h),int(k%4*w+w),int(k//4*h+h))); a=np.asarray(im.resize((im.width*3,im.height*3),Image.LANCZOS),np.float32)/255
        al=np.clip(1-(np.minimum(a[...,0],a[...,2])-a[...,1]-.14)/.5,0,1); c=(a-(1-al[...,None])*np.array([.99,.02,.98]))/np.maximum(al[...,None],.1); ex=np.clip(np.minimum(c[...,0],c[...,2])-c[...,1]-.015,0,1); c[...,0]-=ex; c[...,2]-=ex; al=np.clip((al-.4)/.5,0,1)
        g=c.mean(-1,keepdims=True); c=np.clip((c-.45)*1.15+.45,0,1); im=Image.fromarray((np.clip(np.dstack([c,al]),0,1)*255).astype('uint8')); im.crop(im.getchannel('A').point(lambda v:255*(v>60)).getbbox()).save(f)
    return Image.open(f)
def cut(k,i):
    if k=='b': return alien(i)
    f=f'/tmp/art/cut_{k}{i}.png'
    if not os.path.exists(f):
        sys.path.insert(0,'/tmp/vid'); sys.path.insert(0,'filmed'); import cut as Q
        c,al=Q.get(k,i); o=np.concatenate([c,al[...,None]],-1); ys,xs=np.where(al>.3); o=o[ys.min():ys.max()+1,xs.min():xs.max()+1]; Image.fromarray((np.clip(o,0,1)*255).astype('uint8')).save(f)
    return Image.open(f)
def load(f): return Image.open(f).convert('RGBA')
class Pic:
    def __init__(s,glow=(1,.55,.2),at=(.5,.5),dark=.42,cold=False):
        w,h=sky.size; b=sky.crop((int(w*.1),int(h*.08),int(w*.9),int(h*.08+w*.8))).resize((S,S),Image.LANCZOS).filter(ImageFilter.GaussianBlur(9)); a=np.asarray(b,np.float32)/255
        y,x=np.mgrid[0:S,0:S]/S; s.x,s.y=x,y; g=a.mean(-1,keepdims=True); a=(a*.7+g*.3)*dark
        if cold: a=g*np.array([.55,.85,1.15])*dark
        r=np.hypot(x-at[0],y-at[1]); a+=np.array(glow)*(np.exp(-(r/.34)**2)*.62)[...,None]
        a*=(1-.75*np.clip((np.hypot(x-.5,y-.5)-.38)/.4,0,1))[...,None]; s.a=a
    def add(s,m,c): s.a+=m[...,None]*np.array(c)
    def glow(s,x,y,r,c,k=1): d=np.hypot(s.x-x,s.y-y)/r; s.add(np.exp(-d*d*2.2)*k,c)
    def put(s,im,x,y,h,rot=0,flip=False,shade=1.,rim=None,tint=(1,1,1),blur=0,white=0,alpha=1.):
        im=im.transpose(Image.FLIP_LEFT_RIGHT) if flip else im; H=int(h*S); im=im.resize((max(1,int(im.width*H/im.height)),H),Image.LANCZOS)
        if rot: im=im.rotate(rot,Image.BICUBIC,expand=True)
        if blur: im=im.filter(ImageFilter.GaussianBlur(blur))
        L=Image.new('RGBA',(S,S)); L.paste(im,(int(x*S-im.width/2),int(y*S-im.height/2))); l=np.asarray(L,np.float32)/255; al=l[...,3:]*alpha; c=l[...,:3]**1.05*shade*np.array(tint); c=c+(1-c)*white
        if rim is not None:
            e=np.clip(l[...,3]-np.roll(np.roll(N.gaussian_filter(l[...,3],1.5),rim[1],0),rim[0],1),0,1); c=c+e[...,None]*np.array(rim[2])
        s.a=s.a*(1-al)+c*al; return l[...,3]
    def streak(s,p,q,w,c,k=1.2,head=True):
        p,q=np.array(p),np.array(q); d=q-p; L=np.hypot(*d); d/=L; X,Y=s.x-p[0],s.y-p[1]; t=np.clip((X*d[0]+Y*d[1])/L,0,1); o=np.hypot(X-t*d[0]*L,Y-t*d[1]*L); wd=w*(.12+.88*t); s.add(np.exp(-(o/wd)**2*2)*t**1.3*k,c); s.add(np.exp(-(o/(wd*.4))**2*2)*t**1.6*k,(1,.95,.8))
    def bolt(s,p,q,seed,w=.012,c=(.45,.75,1),kids=3):
        rn=random.Random(seed); im=Image.new('L',(S*2,S*2)); d=ImageDraw.Draw(im)
        def line(p,q,wd,deep):
            pts=[p,q]
            for lv in range(5):
                n=[]
                for a,b in zip(pts,pts[1:]): L=math.hypot(b[0]-a[0],b[1]-a[1]); m=((a[0]+b[0])/2+rn.uniform(-.17,.17)*L*(-(b[1]-a[1])/max(L,1e-5)),(a[1]+b[1])/2+rn.uniform(-.17,.17)*L*((b[0]-a[0])/max(L,1e-5))); n+=[a,m]
                pts=n+[q]
            d.line([(a*2*S,b*2*S) for a,b in pts],fill=255,width=max(1,int(wd*2*S)),joint='curve')
            for k in range(deep):
                i=rn.randrange(4,len(pts)-6); a=pts[i]; an=math.atan2(q[1]-p[1],q[0]-p[0])+rn.choice((-1,1))*rn.uniform(.4,.9); r=rn.uniform(.1,.22); line(a,(a[0]+r*math.cos(an),a[1]+r*math.sin(an)),wd*.45,0)
        line(p,q,w,kids); m=np.asarray(im.resize((S,S),Image.LANCZOS),np.float32)/255
        s.add(N.gaussian_filter(m,22)*4.,c); s.add(N.gaussian_filter(m,6)*1.8,c); s.a=s.a*(1-m[...,None])+m[...,None]*np.array([.93,.98,1.])
    def fire(s,x,y,r,seed,t=.12,smoke=1.):
        X,Y=(s.x-x)/r,(s.y-y)/r; rn=np.random.default_rng(seed); n=np.zeros((S,S))
        for o,am in ((5,.5),(10,.28),(22,.15),(45,.08)): n+=am*N.zoom(rn.standard_normal((o+3,o+3)),S/(o+0.0),order=3)[:S,:S]
        d=np.hypot(X,Y*1.05); body=1-d*1.05+n*.33; on=np.clip((body-.02)/.22,0,1); heat=np.clip(body*1.55+n*.28-t*1.6,0,1); f=lambda a,b,v:np.clip((v-a)/(b-a),0,1)[...,None]
        c=np.array([.07,.05,.05])*smoke; c=c+(np.array([.80,.17,.02])-c)*f(.02,.34,heat); c=c+(np.array([1.,.52,.08])-c)*f(.3,.64,heat); c=c+(np.array([1.,.88,.66])-c)*f(.62,1.,heat); s.glow(x,y,r*1.9,(1,.4,.08),.5); s.a=s.a*(1-on[...,None])+c*on[...,None]
    def flame(s,x,y,w,h,seed,k=1.):
        rn=np.random.default_rng(seed); u=(s.x-x)/w; v=(y-s.y)/h; n=N.zoom(rn.standard_normal((9,9)),S/6.,order=3)[:S,:S]; n2=N.zoom(rn.standard_normal((20,20)),S/17.,order=3)[:S,:S]; u=u+n*.34*np.clip(v,0,1)+n2*.10*np.clip(v,0,1); wd=np.sqrt(np.clip(v+.10,0,1))*np.clip(1.02-v,0,1)**.8*1.5; b=np.where((v>-.1)&(v<1.05),wd-np.abs(u),-1)
        on=np.clip(b/.16,0,1)*k; heat=np.clip(b*1.35+(1-v)*.42-.12,0,1); f=lambda a,b_,q:np.clip((q-a)/(b_-a),0,1)[...,None]; c=np.array([.62,.09,.02]); c=c+(np.array([1.,.42,.05])-c)*f(.08,.42,heat); c=c+(np.array([1.,.80,.42])-c)*f(.42,.9,heat); s.a=s.a*(1-on[...,None])+c*on[...,None]
    def embers(s,n,seed,c=(1,.55,.15),box=(0,0,1,1),r=.006):
        rn=random.Random(seed)
        for k in range(n): x,y=rn.uniform(box[0],box[2]),rn.uniform(box[1],box[3]); q=r*rn.uniform(.5,1.4); d=np.hypot(s.x-x,(s.y-y)); s.add(np.exp(-(d/q)**2)*1.1+np.exp(-(d/(q*4))**2)*.14,c)
    def shard(s,x,y,l,w,ang,dark=1.):
        im=Image.new('RGBA',(S*2,S*2)); d=ImageDraw.Draw(im); a=math.radians(ang); ux,uy=math.sin(a),-math.cos(a); vx,vy=-uy,ux; P=lambda t,o:((x+ux*t*l+vx*o*w)*2*S,(y+uy*t*l+vy*o*w)*2*S)
        for poly,c in (([P(0,-.8),P(0,-.25),P(.72,-.3),P(.70,-1)],(96,170,226)),([P(0,-.25),P(0,.45),P(.74,.42),P(.72,-.3)],(196,234,252)),([P(0,.45),P(0,.85),P(.68,1),P(.74,.42)],(58,122,190)),([P(.70,-1),P(.72,-.3),P(1,0)],(150,208,244)),([P(.72,-.3),P(.74,.42),P(1,0)],(236,250,255)),([P(.74,.42),P(.68,1),P(1,0)],(84,150,212))): d.polygon(poly,fill=tuple(int(q*dark) for q in c)+(238,))
        l_=np.asarray(im.resize((S,S),Image.LANCZOS),np.float32)/255; al=l_[...,3:]; s.a=s.a*(1-al)+l_[...,:3]*al; s.add(N.gaussian_filter(al[...,0],12)*.10,(.4,.75,1))
    def save(s,n):
        a=np.clip(s.a,0,None); a=np.where(a<.75,a,.75+.25*(1-np.exp(-(a-.75)/.25))); v=1-.35*np.clip((np.hypot(s.x-.5,s.y-.5)-.42)/.3,0,1); Image.fromarray((np.clip(a*v[...,None],0,1)*255).astype('uint8')).resize((288,288),Image.LANCZOS).save(f'{OUT}/{n}.webp',quality=90)
D=lambda i:cut('b',i); A=lambda i:cut('a',i)
tank,heli=[load(f'../game/worlds/storm/prize/{n}.png') for n in('tank','heli')]; bul,shl=[load(f'/tmp/art/{n}.png') for n in('bullet','shell')]; bar=load('../game/worlds/storm/prize/barrel.png'); BR=(1.,.45,.12); warm=(-6,3,(1,.5,.18)); cold=(6,-3,(.35,.65,1.))
def crop(im,a,b): return im.crop((0,int(im.height*a),im.width,int(im.height*b)))
bul=bul.crop(bul.getbbox()); shl=shl.crop(shl.getbbox())
def pierce():
    p=Pic(at=(.35,.6)); p.put(D(178),.76,.60,.82,shade=.62,rim=warm); p.put(D(170),.34,.72,1.02,shade=.95,rim=warm); p.streak((-.12,.74),(.88,.30),.05,BR,1.5); p.glow(.36,.545,.10,(1,.7,.3),1.1); p.glow(.75,.36,.08,(1,.7,.3),.9); p.put(bul,.90,.27,.30,rot=-24); p.embers(26,1,box=(.2,.3,.9,.75)); return p
def bounce():
    p=Pic(at=(.5,.35)); p.put(D(182),.20,.62,.66,shade=.72,rim=warm); p.put(D(174),.80,.60,.66,shade=.72,rim=warm,flip=True); p.put(D(170),.52,.80,.74,shade=.95,rim=warm)
    p.streak((-.05,1.0),(.20,.46),.026,BR,1.3); p.streak((.20,.46),(.52,.60),.03,BR,1.3); p.streak((.52,.60),(.82,.42),.034,BR,1.4); 
    for x,y in((.2,.46),(.52,.60)): p.glow(x,y,.09,(1,.8,.45),1.4)
    p.put(bul,.86,.36,.24,rot=-14); p.embers(26,2,box=(.1,.3,.95,.7)); return p
def split():
    p=Pic(at=(.5,.45)); p.put(D(172),.5,.80,1.0,shade=.8,rim=warm); p.streak((.5,1.15),(.5,.50),.05,BR,1.3)
    for a in(-52,-26,26,52): r=math.radians(a); x,y=.5+.40*math.sin(r),.50-.40*math.cos(r); p.streak((.5,.5),(x,y),.028,BR,1.3); p.put(bul,x,y,.17,rot=-a+38)
    p.glow(.5,.5,.15,(1,.85,.5),1.7); p.embers(30,3,box=(.2,.1,.8,.7)); return p
def fire():
    p=Pic(at=(.5,.6)); p.flame(.5,1.0,.40,1.05,4,.85); p.put(D(176),.5,.70,1.05,shade=1.0,tint=(1.15,.72,.45),rim=(-5,4,(1.2,.7,.2))); p.flame(.24,1.02,.17,.62,7); p.flame(.76,1.04,.18,.70,8); p.flame(.52,1.06,.24,.42,9); p.embers(40,4); return p
def frost():
    p=Pic((.25,.6,1.),(.5,.5),.5,True); p.put(D(186),.5,.66,1.0,shade=.95,tint=(.42,.95,1.75),rim=(-5,4,(.5,.9,1.2)))
    for x,l,w,a in((.10,.62,.055,-16),(.90,.66,.06,15),(.24,.44,.05,-6),(.78,.42,.05,9),(.38,.28,.045,-14),(.62,.30,.045,12),(.5,.20,.045,2)): p.shard(x,1.02,l,w,a)
    p.embers(36,5,(.6,.85,1.),r=.007); return p
def boom():
    p=Pic(at=(.5,.5)); p.fire(.5,.50,.44,12,.06); p.put(D(180),.17,.74,.56,rot=22,shade=.55,rim=(5,-2,(1,.55,.2))); p.put(D(171),.86,.72,.56,rot=-24,shade=.55,rim=(-6,-2,(1,.55,.2)),flip=True); p.embers(50,6,r=.008); return p
def bolt():
    p=Pic((.2,.45,1.),(.5,.3),.42,True); p.put(D(176),.52,.76,.86,shade=.75,tint=(.85,.9,1.15),rim=(0,8,(.5,.8,1.2))); p.put(D(171),.16,.84,.56,shade=.45,tint=(.7,.85,1.2)); p.put(D(184),.87,.84,.56,shade=.45,tint=(.7,.85,1.2)); p.bolt((.36,-.03),(.52,.42),3,.020); p.bolt((.52,.42),(.17,.66),8,.010,kids=1); p.bolt((.52,.42),(.87,.66),9,.010,kids=1); p.glow(.52,.42,.16,(.6,.85,1),1.2); return p
def fan():
    p=Pic(at=(.5,.85)); g=crop(A(80),0,.62); p.put(g,.5,.80,.62,shade=.95,rim=warm)
    for a in(-46,-23,0,23,46): r=math.radians(a); q=(.5+.62*math.sin(r),.62-.62*math.cos(r)); p.streak((.5+.14*math.sin(r),.62-.14*math.cos(r)),q,.026,BR,1.4)
    for a in(-46,-23,0,23,46): r=math.radians(a); p.put(bul,.5+.50*math.sin(r),.62-.50*math.cos(r),.15,rot=-a+40)
    p.glow(.5,.5,.12,(1,.75,.35),1.0); return p
def men():
    p=Pic(at=(.5,.25)); p.put(crop(A(84),0,.80),.17,.68,.74,shade=.62,rim=(5,3,(1,.5,.18))); p.put(crop(A(90),0,.80),.83,.68,.74,shade=.62,rim=(-5,3,(1,.5,.18))); p.put(crop(A(80),0,.72),.5,.68,.88,shade=1.05,rim=(-5,4,(1,.6,.25))); p.embers(24,8,box=(0,0,1,.5)); return p
def fast():
    p=Pic(at=(.8,.3)); 
    for i,(x,y) in enumerate(((.24,.80),(.36,.55),(.56,.76),(.60,.40),(.80,.58))): p.streak((x-.62,y+.40),(x+.06,y-.04),.035,BR,1.0); p.put(bul,x+.07,y-.06,.26,rot=-12)
    p.streak((.1,.5),(.80,.10),.03,BR,.9); p.put(bul,.86,.10,.22,rot=-12); p.embers(20,9); return p
def heavy():
    p=Pic(at=(.55,.45)); p.glow(.5,.55,.42,(1,.5,.12),.55); p.streak((.02,1.12),(.50,.62),.17,BR,.9); p.put(shl,.55,.48,.98,rot=-10); p.embers(34,10,r=.008,box=(0,.3,.8,1)); return p
def drum():
    p=Pic(at=(.5,.85)); p.fire(.80,.36,.26,15,.16); p.put(bar,.20,.56,.44,rot=16,shade=.55); p.put(bar,.55,.62,.68,rot=-9,shade=1.05,rim=warm); p.flame(.16,1.05,.12,.35,3); p.flame(.90,1.04,.13,.40,5); p.embers(26,11); return p
def inferno():
    p=Pic((1.1,.42,.08),(.5,.55),.4); p.flame(.5,1.05,.62,1.2,21,.9); p.fire(.28,.40,.24,31,.05); p.fire(.75,.33,.26,33,.05); p.put(D(176),.5,.78,.92,shade=.30,rim=(-5,4,(1.4,.7,.2))); p.flame(.25,1.05,.22,.60,24); p.flame(.78,1.06,.22,.56,25); p.flame(.5,1.08,.26,.38,26); p.embers(70,12,r=.008); return p
def shatter():
    p=Pic((.3,.7,1.1),(.5,.5),.5,True); p.put(D(186),.5,.66,.92,shade=1.0,tint=(.40,.95,1.8),alpha=.9,rim=(-5,4,(.6,1.,1.3)))
    for k in range(13): a=k*360/13+8; r=math.radians(a); q=.20+.05*(k%3); p.shard(.5+q*math.sin(r),.5-q*math.cos(r),.20+.07*(k%2),.035+.008*(k%3),a)
    p.glow(.5,.48,.17,(.7,.95,1.1),1.1); p.embers(46,13,(.7,.9,1.),r=.008); return p
def storm():
    p=Pic((.25,.45,1.1),(.5,.4),.45,True); p.put(D(171),.18,.74,.66,shade=.6,tint=(.75,.9,1.25)); p.put(D(184),.83,.74,.66,shade=.6,tint=(.75,.9,1.25)); p.put(D(178),.5,.84,.74,shade=.85,tint=(.85,.95,1.25),rim=(0,8,(.6,.9,1.3)))
    for i,(a,b,w) in enumerate((((.2,-.03),(.18,.52),.015),((.8,-.03),(.83,.52),.015),((.55,-.03),(.5,.56),.02),((.18,.52),(.5,.56),.012),((.5,.56),(.83,.52),.012))): p.bolt(a,b,40+i,w,kids=2)
    for x,y in((.18,.52),(.5,.56),(.83,.52)): p.glow(x,y,.11,(.7,.9,1.1),1.3)
    p.put(bul,.5,.30,.20,rot=30); return p
def swarm():
    p=Pic(at=(.5,.4)); p.put(D(172),.5,.36,.62,shade=.7,rim=warm); rn=random.Random(3)
    for k in range(13):
        a=math.radians(-118+k*19.6); x0,y0=.5+.75*math.sin(a),.62-.0+.62*math.cos(a)*-.2+.45; x1,y1=.5+.20*math.sin(a),.44+.17*abs(math.cos(a)); d=math.degrees(math.atan2(x1-x0,-(y1-y0))); p.streak((x0,y0),(x1,y1),.018,BR,1.1); p.put(bul,x1,y1,.105,rot=-d+40)
    p.glow(.5,.42,.14,(1,.75,.35),.9); p.embers(34,14); return p
def rail():
    p=Pic((.25,.65,1.1),(.5,.45),.42,True)
    for x,h,i,sh in((.86,.50,184,.4),(.64,.66,178,.55),(.36,.88,171,.8)): p.put(D(i),x,.52+.24*h,h,shade=sh,tint=(1.,.85,1.),rim=(0,5,(.4,.8,1.1)))
    q=np.exp(-(np.abs((s_:=(p.y-(.60-.26*p.x))))/.020)**2); w=np.exp(-(np.abs(s_)/.075)**2); p.add(w*1.1,(.25,.7,1.2)); p.a=p.a*(1-q[...,None])+q[...,None]*np.array([.92,1.,1.])
    for x in(.36,.64,.86): p.glow(x,.60-.26*x,.09,(.6,.95,1.2),1.3)
    p.embers(30,15,(.5,.85,1.)); return p
def barrage():
    p=Pic(at=(.5,.9)); p.fire(.22,.84,.24,41,.10); p.fire(.80,.80,.26,43,.08); p.fire(.52,.95,.26,45,.05); p.put(D(171),.45,.86,.34,shade=.35,rim=(4,-3,(1,.6,.2)))
    for x,y,h in((.24,.40,.42),(.58,.28,.56),(.86,.42,.40)): p.streak((x+.16,y-.62),(x+.02,y-.04),.05*h*2,BR,.7); p.put(shl,x,y,h,rot=-208+16)
    p.embers(40,16,r=.008); return p
def pact():
    p=Pic((1.,.08,.05),(.5,.45),.30); p.put(crop(A(80),0,.72),.5,.66,.92,shade=.75,tint=(1.25,.45,.42),rim=(-7,3,(1.6,.2,.1))); p.put(crop(A(84),0,.8),.12,.76,.56,shade=.16); p.embers(46,17,(1,.18,.08),r=.008); p.glow(.5,.95,.4,(.8,.05,.03),.5); return p
def frenzy():
    p=Pic((1.,.12,.05),(.5,.35),.32); p.put(crop(D(178),0,.55),.14,.70,.62,shade=.5,rim=(5,2,(1.2,.2,.1))); p.put(crop(D(171),0,.55),.88,.70,.62,shade=.5,rim=(-5,2,(1.2,.2,.1))); p.put(crop(D(174),0,.50),.5,.62,.98,shade=1.05,tint=(1.5,.50,.45),rim=(-6,4,(1.4,.3,.1))); p.embers(30,18,(1,.25,.08)); return p
def bounty():
    p=Pic((1.,.35,.08),(.5,.3),.35); p.put(D(186),.5,.72,1.25,shade=.85,rim=warm); p.put(crop(A(80),0,.8),.14,.90,.34,shade=.5,rim=warm); p.put(crop(A(86),0,.8),.86,.90,.34,shade=.5,rim=warm); p.embers(26,19); return p
def tank_():
    p=Pic(at=(.5,.2)); p.fire(.5,.13,.20,51,.04); p.put(tank,.5,.62,.98,shade=1.2); p.embers(26,20); return p
def heli_():
    p=Pic(at=(.5,.6)); p.put(heli,.5,.60,.66,rot=9,shade=1.2); X,Y=(p.x-.45)/.44,(p.y-.31)/.15; r=np.hypot(X,Y); a=np.arctan2(Y,X); m=np.clip((1-r)/.05,0,1)*np.clip((r-.03)/.1,0,1); q=m*(.10+.30*np.abs(np.cos(a-.35))**22+.3*np.exp(-((r-.94)/.03)**2)); p.a=p.a*(1-q[...,None])+q[...,None]*np.array([.62,.60,.57]); p.streak((.25,.62),(.02,.06),.02,BR,1.2); p.streak((.75,.62),(.98,.06),.02,BR,1.2); return p
def rocket_():
    p=Pic(at=(.4,.7)); p.fire(.24,.86,.22,61,.05); p.fire(.10,.98,.20,63,.04); m=load('../game/worlds/storm/prize/missile.png'); p.streak((.30,.78),(-.05,1.10),.16,BR,1.6); p.put(m,.52,.52,1.12,rot=-38,shade=1.25,rim=warm); p.embers(30,21); return p
P_='../game/worlds/storm/prize/'
def slug():                      # one shell that ploughs through the line
    p=Pic(at=(.5,.55)); p.put(D(171),.16,.52,.70,rot=30,shade=.6,rim=warm); p.put(D(180),.86,.50,.70,rot=-32,shade=.6,rim=warm,flip=True); p.put(D(178),.52,.26,.50,shade=.5,rim=(0,-6,(1,.55,.2)))
    p.streak((.5,1.25),(.5,.52),.20,BR,1.1); p.glow(.5,.42,.26,(1,.7,.3),1.0); p.put(shl,.5,.60,.74,rot=-28,shade=1.15,rim=warm); p.embers(44,71,box=(.1,.1,.9,.8),r=.008); return p
def ghost(p,i,x,y,h,al=.9,rot=0):
    l=p.put(D(i),x,y,h,rot=rot,shade=.55,tint=(.35,.85,1.5),alpha=al*.62); p.add(N.gaussian_filter(l,10)*.55,(.2,.6,1.)); e=np.clip(N.gaussian_filter(l,1.5)-N.gaussian_filter(l,6),0,1); p.add(e*1.6,(.5,.9,1.2))
def haunt():
    p=Pic((.2,.5,1.),(.5,.35),.40,True); p.put(D(171),.22,.92,.46,rot=78,shade=.4,tint=(.8,.9,1.2)); p.put(D(184),.82,.90,.46,rot=-74,shade=.4,tint=(.8,.9,1.2))
    ghost(p,176,.5,.42,.86); ghost(p,172,.16,.36,.44,.7,-10); ghost(p,182,.86,.34,.44,.7,12)
    for x in (.3,.5,.7): p.streak((x,1.05),(x+.03,.70),.05,(.3,.75,1.1),.6)
    p.embers(40,72,(.55,.85,1.),r=.007); return p
def acid():
    p=Pic((.35,1.,.12),(.5,.85),.40); p.put(D(176),.5,.62,.86,shade=.75,tint=(.75,1.15,.45),rim=(0,-7,(.5,1.3,.2))); p.put(D(171),.14,.60,.50,shade=.45,tint=(.8,1.1,.5)); p.put(D(184),.87,.60,.50,shade=.45,tint=(.8,1.1,.5))
    rn=np.random.default_rng(5); n=N.zoom(rn.standard_normal((9,9)),S/6.,order=3)[:S,:S]; Y=(p.y-.90)/.17; X=(p.x-.5)/.54; d=np.hypot(X,Y)+n*.07; on=np.clip((1-d)/.05,0,1); w=np.clip((1-d)/.5,0,1)
    c=np.array([.10,.36,.03])+w[...,None]*np.array([.30,.62,.05]); hi=np.exp(-((d-.82)/.045)**2); p.a=p.a*(1-on[...,None])+(c+hi[...,None]*np.array([.6,.9,.3]))*on[...,None]
    r=random.Random(4)
    for k in range(15):
        x,y,q=r.uniform(.12,.88),r.uniform(.80,.98),r.uniform(.012,.034); d=np.hypot(p.x-x,(p.y-y)*1.25)/q; ring=np.exp(-((d-1)/.22)**2); p.add(ring*.75,(.7,1.,.4)); p.glow(x-q*.3,y-q*.35,q*.35,(1,1,.9),1.1)
    for x,y,l in ((.42,.30,.12),(.60,.36,.16),(.52,.55,.12)): p.streak((x,y),(x,y+l),.016,(.5,1.,.15),1.3)
    p.embers(30,73,(.6,1.,.2)); return p
def mine():
    p=Pic((1.,.25,.08),(.5,.6),.42); p.fire(.80,.26,.24,74,.05); p.put(D(180),.70,.16,.36,rot=34,shade=.4,rim=(5,-2,(1,.55,.2))); p.put(D(172),.24,.30,.50,shade=.6,rim=warm); m=load(P_+'mine.png'); m=m.crop(m.getbbox())
    p.put(m,.80,.60,.16,shade=.8); p.put(m,.46,.76,.40,shade=1.25,rim=warm); p.glow(.46,.62,.12,(1,.12,.05),1.1); p.embers(34,74,box=(.4,0,1,.6)); return p
def saw():
    p=Pic(at=(.55,.5)); p.put(D(171),.18,.66,.66,rot=14,shade=.6,rim=warm); p.put(D(184),.84,.70,.62,rot=-18,shade=.55,rim=warm,flip=True); m=load(P_+'saw.png'); m=m.crop(m.getbbox())
    p.streak((-.1,1.15),(.5,.52),.22,BR,.55); p.glow(.5,.5,.42,(1,.55,.2),.5); p.put(m,.5,.50,.70,rot=17,shade=1.2,rim=(-6,5,(1.,.6,.25)))
    r=random.Random(9)
    for k in range(26): a=math.radians(r.uniform(-60,100)); q=r.uniform(.12,.34); x,y=.74,.70; p.streak((x,y),(x+q*math.cos(a),y+q*math.sin(a)*.8),.006,(1,.7,.25),1.2)
    p.glow(.74,.70,.09,(1,.85,.5),1.3); return p
def wall():
    p=Pic((1.,.4,.1),(.5,.7),.38); [p.put(D(i),x,.42,.62,shade=.42,rim=(0,-6,(1.2,.55,.15))) for i,x in((171,.16),(184,.84),(176,.5))]
    for k in range(7): p.flame(.05+k*.15,1.03-.02*(k%2),.125,.60+.12*((k*3)%4)/3,80+k)
    for k in range(6): p.flame(.12+k*.15,1.07,.10,.36,95+k)
    p.embers(56,75,r=.008); return p
def wind():
    p=Pic((.35,.6,1.),(.5,.40),.48,True); p.glow(.5,.18,.34,(.55,.8,1.05),.9)
    for x,w in((.30,.07),(.5,.12),(.70,.07)): q=np.exp(-((p.x-x-(p.y-.0)*(x-.5)*.35)/w)**2)*np.clip(1.05-p.y,0,1); p.add(q*.42,(.45,.75,1.))
    p.put(crop(A(84),0,.80),.17,.86,.50,shade=.35,tint=(.8,.95,1.25)); p.put(crop(A(90),0,.80),.84,.86,.50,shade=.35,tint=(.8,.95,1.25)); p.put(crop(A(80),0,.74),.5,.66,.86,shade=1.05,tint=(.9,1.,1.2),rim=(0,7,(.6,.95,1.4)))
    p.embers(46,76,(.6,.85,1.),r=.007); return p
def laser():
    p=Pic((.10,.6,1.),(.5,.4),.38); p.put(D(176),.5,.30,.52,shade=.55,rim=(0,-6,(.3,.9,1.4))); p.put(D(171),.20,.34,.42,shade=.4,rim=(5,0,(.2,.7,1.2))); p.put(D(184),.82,.34,.42,shade=.4,rim=(-5,0,(.2,.7,1.2)))
    w=.012+.055*np.clip(p.y-.2,0,1); on=np.clip((p.y-.22)/.05,0,1); d=np.abs(p.x-.5)/w; p.add(np.exp(-(d/3.2)**2)*on*.9,(.08,.65,1.1)); q=np.exp(-d**2)*on; p.a=p.a*(1-q[...,None])+q[...,None]*np.array([.88,.98,1.])
    p.glow(.5,.24,.16,(.5,.9,1.1),1.5); p.put(crop(A(80),0,.62),.5,.92,.40,shade=.8,rim=(0,8,(.3,1.,1.5))); p.embers(40,77,(.4,.85,1.),r=.007); return p
def sentry():
    p=Pic(at=(.6,.3)); p.put(D(171),.86,.36,.44,shade=.45,rim=warm); m=load(P_+'sentry.png').crop((512,0,768,352)); m=m.crop(m.getbbox()); p.put(m,.40,.60,.98,shade=1.25,rim=warm)
    p.embers(24,78,box=(.3,0,1,.5)); return p
def shield():
    p=Pic((.2,.5,1.),(.5,.5),.42,True); p.put(crop(A(84),0,.80),.24,.82,.56,shade=.6,tint=(.8,.95,1.25)); p.put(crop(A(90),0,.80),.76,.82,.56,shade=.6,tint=(.8,.95,1.25)); p.put(crop(A(80),0,.80),.5,.80,.66,shade=1.,tint=(.9,1.,1.15))
    r=np.hypot((p.x-.5)/.44,(p.y-.88)/.72); up_=(p.y<.97); p.add(np.exp(-((r-1)/.030)**2)*1.5*up_,(.35,.75,1.2)); p.add(np.clip(1-r,0,1)**.0*(r<1)*(.10+.30*np.clip(r,0,1)**6)*up_,(.2,.55,1.))
    p.fire(.80,.20,.17,79,.05); p.glow(.72,.30,.13,(.8,.95,1.2),1.2); p.embers(28,79,(1,.6,.2),box=(.5,0,1,.4)); return p
if __name__=='__main__':
    ALL=[pierce,bounce,split,fire,frost,boom,bolt,fan,men,fast,heavy,drum,inferno,shatter,storm,swarm,rail,barrage,pact,frenzy,bounty,tank_,heli_,rocket_,slug,haunt,acid,mine,saw,wall,wind,laser,sentry,shield]; want=sys.argv[2].split(',') if len(sys.argv)>2 else None
    def go(f): f().save(f.__name__.strip('_')); return f.__name__
    for i in(170,171,172,174,176,178,180,182,184,186): D(i)
    for i in(80,84,86,90): A(i)
    L=[f for f in ALL if not want or f.__name__.strip('_') in want]
    import multiprocessing as mp
    ps=[]
    for f in L:
        q=mp.Process(target=go,args=(f,)); q.start(); ps.append(q)
        while sum(x.is_alive() for x in ps)>=4: import time; time.sleep(.1)
    [q.join() for q in ps]
