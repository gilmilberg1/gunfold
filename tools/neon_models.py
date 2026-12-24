"""Real-time versions of the neon characters and props. usage: neon_models.py OUTDIR [name,...]"""
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import gmesh
from gmesh import *
from neon_lib import *
OUT=sys.argv[1]; ONLY=sys.argv[2].split(',') if len(sys.argv)>2 else None
W1=(1,1,1)
def srgb(h): h=h.lstrip('#'); return tuple(int(h[i:i+2],16)/255 for i in (0,2,4))
GLOW=dict(cy='#b4fbff',cyd='#6fe6ff',mg='#ff8ad0',am='#ffe08a',flash='#ffffff',tracer='#d8ffff',ng='#f4feff',fl='#ffffff',tr='#d8ffff')
CREWT=dict(white=4,dark=5,grey=6,orange=7); PROPT=dict(white=12,dark=13,orange=14,grey=15,nb=13)
MONT=dict(eyew=8,pup=9,mouth=10,tooth=11)
def tiler(tab):
    def f(n):
        if n in GLOW: return (0,srgb(GLOW[n]),0.)
        if n in tab: return (tab[n],W1,1.)
        return (-1,W1,1.)       # jelly: the colour comes from each monster
    return f
CAMD=Vector((0,-17.9,7.55)).normalized()     # from the street towards the game camera
def want(n): return ONLY is None or n in ONLY

# ---------------------------------------------------------------- crew robot, split into moving parts
def bot_parts(gun='blaster'):
    G={k:P() for k in range(7)}; p=G[0]
    for sx,a,b in((-1,1,2),(1,3,4)):
        t,s=G[a],G[b]; fy=.03*sx
        t.tube([(sx*.15,0,.64),(sx*.19,.05,.38)],[.115,.1],dark); t.box((.21,.24,.26),(sx*.18,.03,.52),white,bev=.07,seg=4,taper=(1.05,1.05)); t.sph((.085,.06,.085),(sx*.19,.15,.39),orange,seg=14)
        s.tube([(sx*.19,.05,.38),(sx*.2,fy,.16)],[.1,.085],dark); s.box((.2,.22,.27),(sx*.2,fy,.24),white,bev=.06,seg=4,taper=(.85,.85))
        s.box((.23,.4,.13),(sx*.2,fy+.06,.075),dark,bev=.055,seg=4,taper=(.85,.8),shift=(0,-.03)); s.box((.2,.35,.03),(sx*.2,fy+.05,.03),cyd,bev=0); s.box((.03,.015,.16),(sx*.2,fy-.112,.25),cy,bev=0)
    p.sph((.2,.17,.12),(0,0,.67),dark,seg=16); p.box((.42,.3,.12),(0,0,.7),grey,bev=.05,seg=3)
    p.box((.4,.3,.42),(0,0,.96),white,bev=.12,seg=5,taper=(1.35,1.12)); p.box((.3,.05,.2),(0,.17,1.0),grey,bev=.024); p.cyl(.06,.06,.04,(0,.2,1.02),cy,rot=(90,0,0),bev=0)
    p.box((.34,.17,.4),(0,-.24,1.0),dark,bev=.06,seg=4,taper=(.85,1))
    for sx in(-1,1):
        p.cyl(.095,.085,.36,(sx*.16,-.31,1.0),white,bev=.045); p.cyl(.07,.095,.1,(sx*.16,-.31,.79),grey,bev=.0); p.cyl(.075,.075,.02,(sx*.16,-.31,.735),am,bev=0); p.tor(.096,.016,(sx*.16,-.31,1.1),cy,n=24,k=8)
    p.box((.05,.03,.27),(0,-.33,1.02),cy,bev=0)
    for sx in(-1,1):
        p.dome((.15,.17,.15),(sx*.34,0,1.09),white,rot=(0,sx*28,0),cut=.05,thick=.12); p.tor(.15,.022,(sx*.345,0,1.095),orange,rot=(0,sx*28,0),sc=(1,1.12,1),n=26,k=8); p.box((.03,.2,.03),(sx*.42,0,1.24),cyd,rot=(0,-sx*40,0),bev=0)
    g=G[6]; rx,rz=.1,1.0
    g.tube([(.34,0,1.08),(.42,.04,.92),(.22,.26,.93)],[.08,.075,.07],dark); g.tube([(-.34,0,1.08),(-.37,.24,.92),(-.02,.56,.95)],[.08,.075,.07],dark)
    g.tube([(.41,.07,.92),(.25,.24,.93)],[.105,.09],white); g.tube([(-.35,.28,.92),(-.1,.5,.945)],[.105,.09],white)
    for q in((.17,.3,.92),(.03,.6,.95)): g.sph((.08,.09,.075),q,grey,seg=12)
    if gun=='blaster':
        g.box((.12,.5,.17),(rx,.34,rz),white,bev=.045,seg=4,taper=(.75,.95)); g.box((.09,.34,.1),(rx,.72,rz),dark,bev=.03); g.box((.13,.4,.03),(rx,.38,rz),cy,bev=0); g.cyl(.05,.05,.14,(rx,.94,rz),grey,rot=(90,0,0),bev=.012); g.cyl(.036,.036,.02,(rx,1.015,rz),cy,rot=(90,0,0),bev=0)
        for y in(.62,.7,.78): g.tor(.06,.014,(rx,y,rz),cy,rot=(90,0,0),n=18,k=8)
        g.box((.05,.18,.05),(rx,.34,rz+.12),dark,bev=.02); g.box((.07,.09,.17),(rx,.34,rz-.15),orange,rot=(10,0,0),bev=.025)
    elif gun=='rapid':                               # three short barrels
        g.box((.2,.46,.2),(rx,.34,rz),white,bev=.06,seg=4,taper=(.8,.95)); g.box((.21,.3,.04),(rx,.36,rz+.02),orange,bev=0); g.cyl(.12,.12,.12,(rx,.62,rz),dark,rot=(90,0,0),bev=.02,seg=14)
        for a in range(3):
            t=a*2.094+.52; g.cyl(.04,.04,.42,(rx+.07*math.cos(t),.86,rz+.07*math.sin(t)),grey,rot=(90,0,0),bev=.0,seg=10); g.cyl(.03,.03,.02,(rx+.07*math.cos(t),1.08,rz+.07*math.sin(t)),mg,rot=(90,0,0),bev=0,seg=8)
        g.tor(.13,.018,(rx,.72,rz),mg,rot=(90,0,0),n=18,k=8); g.cyl(.1,.1,.16,(rx,.3,rz+.17),orange,rot=(90,0,0),bev=.02,seg=14)
    else: g.merge(cannon(),M((rx+.02,.5,rz+.06),(0,0,0),(.52,.52,.52)))
    h=G[5]; hz=1.47; h.cyl(.12,.13,.1,(0,0,1.24),dark,bev=.0); h.sph((.27,.28,.26),(0,0,hz),white,seg=30); h.sph((.2,.16,.14),(0,.14,hz-.13),white,seg=14)
    h.sph((.235,.2,.13),(0,.135,hz+.02),dark,seg=18); h.tor(.262,.022,(0,.05,hz+.03),cy,sc=(.95,1.09,1.2),rot=(4,0,0)); h.box((.36,.03,.04),(0,.332,hz+.03),cy,bev=0)
    for q in(-1,1): h.box((.05,.26,.09),(q*.12,-.05,hz+.235),orange,rot=(-10,q*24,0),bev=.02,taper=(.7,.6),shift=(0,-.05))
    h.tube([(0,.1,hz+.262),(0,-.1,hz+.25),(0,-.235,hz+.13),(0,-.275,hz-.02)],.03,cy,flat=.7,k=8); h.dome((.283,.292,.2),(0,-.01,hz-.05),dark,rot=(180,0,0),cut=.12,thick=.05)
    for q in(-1,1): h.cyl(.032,.032,.03,(q*.17,-.225,hz+.03),orange,rot=(90,0,-q*36),bev=0,seg=10)
    for sx in(-1,1): h.cyl(.085,.075,.06,(sx*.27,0,hz),grey,rot=(0,sx*90,0),bev=.018,seg=16); h.cyl(.04,.04,.065,(sx*.275,0,hz),cy,rot=(0,sx*90,0),bev=0,seg=10)
    h.tube([(.28,-.02,hz+.04),(.31,-.06,hz+.26),(.31,-.09,hz+.38)],[.014,.011,.008],grey,k=5); h.sph((.026,)*3,(.31,-.09,hz+.4),mg,seg=8); return G
def cannon():
    wq=P(); wq.box((.34,1.0,.38),(0,0,0),white,bev=.12,seg=5,taper=(.75,.95)); wq.box((.36,.6,.08),(0,-.02,.0),orange,bev=.03); wq.box((.26,.4,.26),(0,-.62,-.02),dark,bev=.08,seg=4); wq.box((.12,.14,.34),(0,-.35,-.3),dark,rot=(15,0,0),bev=.04)
    for sz in(-1,1): wq.box((.1,.95,.09),(0,.85,sz*.13),grey,bev=.03); wq.box((.12,.8,.036),(0,.85,sz*.08),am,bev=0)
    wq.sph((.1,.3,.1),(0,.72,0),am,seg=14)
    for yy in(.5,.8,1.1): wq.tor(.2,.035,(0,yy,0),dark,rot=(90,0,0),n=24,k=8)
    wq.cyl(.14,.14,.3,(0,.0,.28),grey,rot=(90,0,0),bev=.04); wq.cyl(.1,.1,.31,(0,.0,.28),am,rot=(90,0,0),bev=.0); return wq
def rapid_gun():
    g=P(); g.box((.4,.95,.42),(0,0,0),white,bev=.12,seg=5,taper=(.8,.95)); g.box((.42,.6,.09),(0,.02,.04),orange,bev=0); g.box((.26,.4,.26),(0,-.6,-.03),dark,bev=.08,seg=4); g.cyl(.25,.25,.24,(0,.58,0),dark,rot=(90,0,0),bev=.04,seg=20); g.box((.12,.14,.34),(0,-.3,-.32),dark,rot=(15,0,0),bev=.04)
    for a in range(3):
        t=a*2.094+.52; x,z=.145*math.cos(t),.145*math.sin(t); g.cyl(.085,.085,.9,(x,1.08,z),grey,rot=(90,0,0),bev=.02,seg=14); g.cyl(.06,.06,.03,(x,1.55,z),mg,rot=(90,0,0),bev=0,seg=12)
    g.tor(.27,.04,(0,.8,0),mg,rot=(90,0,0),n=24,k=8); g.tor(.26,.035,(0,1.25,0),dark,rot=(90,0,0),n=24,k=8); g.cyl(.2,.2,.34,(0,-.05,.34),orange,rot=(90,0,0),bev=.05,seg=20); return g
for gun in('blaster','rapid','plasma'):
    for lod,q,cull in((0,.55,-.25),(1,.2,-.15)):
        n=f'crew_{gun}_{lod}'
        if not want(n): continue
        o=Out()
        for k in range(7): setq(q if lod==0 or k!=5 else .36,.55 if lod==0 else .2); o.add(bot_parts(gun)[k],tiler(CREWT),k,(CAMD,cull))
        o.ao(.45,strength=.8).write(f'{OUT}/{n}.gmesh')
if want('crew_hero'):
    setq(.9); o=Out(); [o.add(p,tiler(CREWT),k) for k,p in bot_parts('blaster').items()]; o.ao(.45,strength=.8).write(f'{OUT}/crew_hero.gmesh')

# ---------------------------------------------------------------- jelly monsters
def slime_low(kind,target,q,boss=False,cull=-.25,hero=False):
    """body part ids: 0 body, 1 horn or feeler, 2 left arm, 3 right arm (the game bends them)"""
    setq(1); m=J[0]; b=P()
    b.sph((.5,.46,.47),(0,0,.5),m); b.sph((.58,.54,.17),(0,0,.16),m)
    for i in range(7): t=i*.9; b.sph((.16,.16,.12),(math.cos(t)*.5,math.sin(t)*.47,.1),m)
    if kind==0: b.tube([(0,0,.85),(.04,.04,1.12),(.16,.02,1.26)],[.2,.1,.05],m)
    elif kind==1:
        for sx in(-1,1): b.tube([(sx*.2,0,.8),(sx*.34,0,1.05),(sx*.3,-.05,1.27)],[.15,.09,.035],m)
    else:
        for i in range(5): b.tube([((i-2)*.13,.02,.8),((i-2)*.19,.04,(1.16-.05*abs(i-2)))],[.11,.03],m)
    for sx in(-1,1): b.tube([(sx*.4,-.05,.5),(sx*.66,-.2,.55+.2*sx),(sx*.7,-.42,.62+.28*sx)],[.14,.1,.115],m)
    body=blob(b,m,.032,9); d=decimated(body,target); o=Out(); bot=[f for f in d.bm.faces if f.normal.z<-.6 and f.calc_center_median().z<.1]; bmesh.ops.delete(d.bm,geom=bot,context='FACES_ONLY')
    c=None if hero else (CAMD,cull); keep=d.N; d.bm.verts.index_update(); o.add(d,tiler(MONT),0,c); setq(q); p=P(); ez=.62; f=-.43
    if kind==2: p.sph((.2,.11,.2),(0,f,ez),eyew); p.sph((.1,.05,.12),(0,f-.085,ez),pup,seg=16); p.sph((.04,)*3,(.05,f-.13,ez+.06),eyew,seg=8)
    else:
        for sx in(-1,1): p.sph((.135,.09,.155),(sx*.17,f+.02,ez+.02*sx),eyew,seg=20); p.sph((.068,.04,.09),(sx*.155,f-.05,ez),pup,seg=14); p.sph((.03,)*3,(sx*.155+.03,f-.085,ez+.045),eyew,seg=7)
        for sx in(-1,1): p.tube([(sx*.06,f-.05,ez+.13),(sx*.2,f-.02,ez+.2),(sx*.31,f+.05,ez+.19)],[.035,.045,.02],m,k=7)
    p.sph((.21,.09,.105),(0,f,.31),mouth,seg=16)
    for i in range(4): x=(i-1.5)*.1; p.cyl(.036,.006,.09,(x,f-.075+abs(x)*.12,.375),tooth,rot=(180,0,0),bev=0,seg=6)
    for i in range(2): x=(i-.5)*.17; p.cyl(.034,.006,.08,(x,f-.07,.25),tooth,bev=0,seg=6)
    if boss:
        for sx in(-1,1): p.sph((.11,.11,.11),(sx*.3,-.05,1.29),am,seg=20)
    o.add(p,tiler(MONT),0,c); return o
for kind in range(3):
    for lod,t,q in((0,1300,.6),(1,420,.34)):
        n=f'slime{kind}_{lod}'
        if want(n): slime_low(kind,t,q).ao(.5,strength=.7,floor=0).write(f'{OUT}/{n}.gmesh')
if want('boss'): slime_low(1,5000,1.0,True,-.4).ao(.5,strength=.7,floor=0).write(f'{OUT}/boss.gmesh')

# ---------------------------------------------------------------- props
if want('gate'):
    setq(.7); w,H=3.2,2.8; g=P()
    for sx in(-1,1):
        g.box((.34,.42,H),(sx*w/2,0,H/2),white,bev=.1,seg=4,taper=(.7,.8)); g.box((.56,.7,.3),(sx*w/2,0,.15),dark,bev=.08); g.box((.07,.03,H*.72),(sx*w/2,-.215,H*.52),cy,bev=0,rot=(-1,0,0)); g.sph((.14,.14,.14),(sx*w/2,0,H+.12),cy); g.tor(.2,.03,(sx*w/2,0,H+.12),grey,n=24,k=8)
    g.box((w-.3,.08,.07),(0,0,.18),cy,bev=0); Out().add(g,tiler(PROPT),0,(CAMD,-.3)).ao(.6,floor=0).write(f'{OUT}/gate.gmesh')
if want('crate'):
    setq(1); c=P(); c.cyl(1.0,.86,.34,(0,0,.17),dark,bev=.07,seg=8,bs=3); c.tor(.86,.035,(0,0,.35),am); c.cyl(.66,.74,.85,(0,0,.78),white,bev=.09,bs=4,seg=32); c.tor(.745,.04,(0,0,.5),orange); c.tor(.69,.03,(0,0,1.1),am); c.cyl(.5,.5,.05,(0,0,1.22),am,bev=0)
    Out().add(c,tiler(PROPT),0,(CAMD,-.3)).ao(.6,floor=0).write(f'{OUT}/crate.gmesh')
if want('gun_plasma'): setq(1); Out().add(cannon(),tiler(PROPT)).ao(.4).write(f'{OUT}/gun_plasma.gmesh')
if want('gun_rapid'): setq(1); Out().add(rapid_gun(),tiler(PROPT)).ao(.4).write(f'{OUT}/gun_rapid.gmesh')
for t,n in(('כפול','double'),('פי','times')): pass
