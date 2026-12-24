"""Real-time characters and props of the daylight look. usage: day_models.py OUTDIR [name,...]"""
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import gmesh
from gmesh import *
from neon_lib import *
from guns import *
OUT=sys.argv[1]; ONLY=sys.argv[2].split(',') if len(sys.argv)>2 else None
def want(n): return ONLY is None or n in ONLY
def srgb(h): h=h.lstrip('#'); return tuple(int(h[i:i+2],16)/255 for i in (0,2,4))
def m(n): return bpy.data.materials.new(n)
suit,teal,skin,jar,ball1,ball2,ball3,yel,pnk,ora,fur_,horn,bell,blu=[m(n) for n in 'suit teal skin jar ball1 ball2 ball3 yel pnk ora fur horn bell blu'.split()]
CAMD=Vector((0,-17.9,7.55)).normalized()
# material name -> (sheet tile, tint, lit)
W=(1,1,1)
TILE=dict(suit=(4,W),teal=(5,W),skin=(4,srgb('#ffc39c')),jar=(4,srgb('#bfe9ff')),ball1=(7,W),ball2=(4,srgb('#ff6fa8')),ball3=(4,srgb('#ffd23a')),yel=(4,srgb('#ffc21a')),pnk=(4,srgb('#ff5f9a')),ora=(7,W),
 white=(4,W),dark=(4,srgb('#4a4f78')),grey=(4,srgb('#9aa6c8')),orange=(7,W),cy=(4,srgb('#ffd23a')),cyd=(4,srgb('#ffd23a')),mg=(4,srgb('#ff5f9a')),am=(4,srgb('#ffd23a')),
 eyew=(8,W),pup=(9,W),mouth=(10,W),tooth=(8,W),horn=(11,W),bell=(-1,(1,.95,.9)),fur=(-1,W),blu=(13,W))
def tl(n): t,c=TILE[n]; return (t,c,1.)
def prop(n):
    t,c=TILE[n]; return ({4:12,7:14,5:15}.get(t,t),c,1.)
def kid(gun):
    G={k:P() for k in range(7)}; p=G[0]
    for sx,a,b in((-1,1,2),(1,3,4)):
        t,s=G[a],G[b]
        t.tube([(sx*.14,0,.6),(sx*.17,.04,.38)],[.155,.14],suit)
        s.tube([(sx*.18,.04,.38),(sx*.19,0,.18)],[.138,.125],suit); s.tor(.125,.035,(sx*.19,0,.2),teal,n=20,k=8); s.box((.25,.4,.19),(sx*.19,.06,.1),ora,bev=.09,seg=4,taper=(.85,.8),shift=(0,-.03))
    p.sph((.28,.215,.36),(0,0,.8),suit,seg=22)
    for sx in(-1,1): p.tube([(sx*.13,.17,.88),(sx*.16,.1,1.08),(sx*.15,-.1,1.08),(sx*.13,-.2,.85)],.038,teal,flat=.6,k=8)
    # hopper of foam balls on the back
    p.cyl(.2,.17,.3,(0,-.32,.86),jar,bev=.04); p.cyl(.215,.215,.07,(0,-.32,1.04),blu,bev=.022); p.cyl(.19,.2,.07,(0,-.32,.69),blu,bev=.022); p.cyl(.07,.07,.05,(0,-.32,1.09),yel,bev=0)
    for i in range(7): a=i*.9; p.sph((.06,)*3,(math.cos(a)*.15,-.33-abs(math.sin(a))*.13,.79+.055*(i%3)),(ball1,ball2,ball3)[i%3],seg=8)
    g=G[6]; rx,rz=.1,.9
    g.tube([(.25,0,.98),(.36,.05,.83),(.2,.27,.83)],[.1,.09,.08],suit); g.tube([(-.25,0,.98),(-.32,.22,.83),(-.02,.52,.86)],[.1,.09,.08],suit)
    for q in((.17,.31,.83),(.02,.56,.86)): g.sph((.09,.1,.085),q,ora,seg=12)
    hold(g,gun,rx,rz)
    h=G[5]; hz=1.36; h.sph((.29,.275,.27),(0,.01,hz),skin,seg=24); h.dome((.355,.355,.33),(0,-.015,hz+.05),teal,cut=.05,thick=.1,seg=30); h.tor(.34,.045,(0,-.015,hz+.08),suit,n=30,k=8); h.box((.1,.52,.08),(0,-.02,hz+.35),yel,bev=.03,seg=3)
    for sx in(-1,1): h.cyl(.095,.1,.07,(sx*.115,.3,hz+.18),yel,rot=(-76,0,-sx*12),bev=.02); h.sph((.05,.04,.07),(sx*.285,0,hz-.03),skin,seg=8)
    h.cyl(.06,.06,.05,(0,-.355,hz+.12),yel,rot=(90,0,0),bev=0); return G
for gun in('blaster','rapid','scatter','plasma'):
    for lod,q,cull in((0,.55,-.25),(1,.24,-.15),(2,.05,-.1)):
        n=f'crew_{gun}_{lod}'
        if not want(n): continue
        o=Out()
        for k in range(7): setq(q if lod==0 or k!=5 else (.42,.3)[lod-1],.55 if lod==0 else .2); o.add(kid(gun)[k],tl,k,(CAMD,cull))
        o.ao(.45,strength=.7).write(f'{OUT}/{n}.gmesh')
def tufts(o,body,n,L,r,mt,seed,mask):
    """three-sided locks that share the body's own shading, so the coat reads as one soft mass"""
    rn=random.Random(seed); body.bm.normal_update(); fs=list(body.bm.faces); ar=[f.calc_area() for f in fs]; q=P(); q.mats=[mt]; N={}; k=0
    for f in rn.choices(fs,weights=ar,k=n):
        c=f.calc_center_median(); no=f.normal.copy()
        if not mask(c,no): continue
        d=(no+Vector((rn.uniform(-.35,.35),rn.uniform(-.35,.35),rn.uniform(-.75,.1)))).normalized(); x=d.cross(Vector((.3,.2,1))).normalized(); y=d.cross(x); l=L*rn.uniform(.7,1.25)
        vs=[q.bm.verts.new(c-no*.03+(x*math.cos(a)+y*math.sin(a))*r) for a in(0,2.09,4.19)]+[q.bm.verts.new(c+d*l)]
        for v in vs[:3]: N[k]=no; k+=1
        N[k]=(no+d*.6).normalized(); k+=1
        for a in range(3): q.bm.faces.new((vs[a],vs[(a+1)%3],vs[3]))
    q.bm.normal_update()
    for f in q.bm.faces: f.smooth=True
    for v in q.bm.verts: v.index=v.index
    q.bm.verts.index_update(); q.N=N; return q
def fuzz(kind,target,q,nt,cull=-.25,boss=False):
    setq(1); b=P(); mm=fur_
    if kind==0: b.sph((.47,.43,.46),(0,0,.6),mm)
    elif kind==1: b.sph((.38,.35,.4),(0,0,.86),mm); b.sph((.45,.41,.38),(0,0,.52),mm)
    else: b.sph((.56,.42,.36),(0,0,.54),mm); b.sph((.46,.36,.3),(0,0,.68),mm)
    body=blob(b,mm,.04,4); d=decimated(body,target); o=Out(); d.bm.verts.index_update(); c=(CAMD,cull); top={0:1.05,1:1.22,2:.94}[kind]; ez={0:.74,1:.94,2:.7}[kind]; fy={0:-.4,1:-.33,2:-.37}[kind]
    mask=lambda p_,n: not(n.y<-.5 and abs(p_.x)<.36 and p_.z>ez-.42 and p_.z<ez+.22) and p_.z>.2
    t=tufts(o,body,nt,.19 if not boss else .13,.075 if not boss else .045,mm,3+kind,mask); o.add(d,tl,0,c); o.add(t,tl,0,(CAMD,-.6)); setq(q); p=P()
    for sx in(-1,1):
        p.tube([(sx*.2,0,.3),(sx*.22,-.04*sx,.1)],[.12,.11],mm,k=8); p.sph((.16,.21,.09),(sx*.22,-.04*sx-.06,.08),bell,seg=10)
        p.tube([(sx*.4,-.02,.62),(sx*.62,-.14,.62+.14*sx),(sx*.68,-.32,.68+.24*sx)],[.14,.11,.13],mm,k=8); p.sph((.13,.12,.13),(sx*.68,-.34,.7+.24*sx),bell,seg=10)
        if kind!=1: p.tube([(sx*.22,0,top-.12),(sx*.37,-.01,top+.1),(sx*.33,-.03,top+.32)],[.11,.085,.03],horn,k=8)
        else: p.tube([(sx*.13,0,top-.06),(sx*.2,-.01,top+.16),(sx*.12,-.04,top+.3)],[.045,.035,.03],mm,k=6); p.sph((.1,)*3,(sx*.12,-.04,top+.34),bell,seg=9)
    if kind==1: p.sph((.24,.14,.24),(0,fy,ez),eyew,seg=22); p.sph((.12,.05,.135),(0,fy-.115,ez-.01),pup,seg=14); p.sph((.045,)*3,(.05,fy-.16,ez+.06),eyew,seg=6); p.tube([(-.26,fy+.02,ez+.17),(0,fy-.1,ez+.22),(.26,fy+.02,ez+.17)],[.05,.08,.05],mm,k=7)
    else:
        for sx in(-1,1): p.sph((.16,.1,.175),(sx*.155,fy-.02,ez),eyew,seg=18); p.sph((.08,.04,.1),(sx*.135,fy-.105,ez-.01),pup,seg=12); p.sph((.032,)*3,(sx*.135+.03,fy-.14,ez+.04),eyew,seg=6); p.tube([(sx*.02,fy-.1,ez+.11),(sx*.17,fy-.1,ez+.2),(sx*.33,fy+.02,ez+.2)],[.055,.06,.03],mm,k=7)
    mz=ez-.27; p.sph((.21,.08,.1),(0,fy-.02,mz),mouth,seg=14)
    for x in((-.1,.1) if kind!=1 else (0,)): p.box((.09,.05,.1),(x,fy-.09,mz+.05),tooth,bev=0)
    if boss:
        p.tor(.3,.05,(0,0,top+.02),yel,n=20,k=8)
        for i in range(7): a=i*.897+1.57; p.cyl(.07,.015,.3,(math.cos(a)*.3,math.sin(a)*.3,top+.18),yel,bev=0,seg=8); p.sph((.05,)*3,(math.cos(a)*.3,math.sin(a)*.3,top+.36),pnk,seg=8)
    o.add(p,tl,0,c); return o
for kind in range(3):
    for lod,t,q,nt in((0,500,.6,110),(1,160,.3,34)):
        n=f'fuzz{kind}_{lod}'
        if want(n): fuzz(kind,t,q,nt).ao(.5,strength=.75,floor=0).write(f'{OUT}/{n}.gmesh')
if want('boss'): fuzz(0,2500,1,900,-.4,True).ao(.5,strength=.7,floor=0).write(f'{OUT}/boss.gmesh')
for k,f in(('rapid',rapid_gun),('scatter',scatter_gun),('plasma',cannon)):
    if want('gun_'+k): setq(1); Out().add(f(),prop).ao(.4).write(f'{OUT}/gun_{k}.gmesh')
if want('barrel'):
    setq(1); c=P(); c.cyl(.84,.84,1.5,(0,0,.77),blu,bev=.12,bs=4,seg=30)
    for z in(.16,1.38): c.tor(.84,.075,(0,0,z),yel,n=34,k=8)
    c.cyl(.7,.7,.06,(0,0,1.53),white,bev=0,seg=26); Out().add(c,prop,0,(CAMD,-.3)).ao(.6,strength=.2).write(f'{OUT}/barrel.gmesh')
if want('rail'):       # 2.5 m of bridge railing, centred on its post
    setq(.6); c=P(); c.box((.26,.3,1.0),(0,0,.45),white,bev=.05,seg=2,taper=(.85,.85)); c.sph((.17,.17,.15),(0,0,1.02),ora,seg=12)
    for z in(.42,.76): c.box((.1,2.5,.13),(0,0,z),white if z<.5 else teal,bev=.0)
    c.box((.5,2.5,.24),(.0,0,-.1),white,bev=0); Out().add(c,prop,0,(CAMD,-.45)).ao(.5).write(f'{OUT}/rail.gmesh')
if want('side'):       # a tall bridge pylon beside the road, for the feeling of speed
    setq(.8); c=P(); c.box((.62,.8,9.5),(0,0,1.6),white,bev=.12,seg=3,taper=(.62,.62)); c.box((.7,.9,.3),(0,0,1.0),ora,bev=.06); c.sph((.42,.42,.42),(0,0,6.6),ora,seg=20); c.cyl(.3,.4,.3,(0,0,6.25),yel,bev=.03,seg=18)
    c.tube([(0,0,6.2),(0,4.4,2.6),(0,9.5,.8)],.05,white,k=6); c.tube([(0,0,6.2),(0,-4.4,2.6),(0,-9.5,.8)],.05,white,k=6); Out().add(c,prop,0,(CAMD,-.4)).ao(.6).write(f'{OUT}/side.gmesh')
