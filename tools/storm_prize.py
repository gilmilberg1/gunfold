"""What stands on the road, painted with the bridge's own light and kept as flat pictures: barrel, three weapons, a burning heap. storm_prize.py OUT NAME"""
import sys; OUT_,W_=sys.argv[1],sys.argv[2]; sys.argv=[sys.argv[0],OUT_,'none']
from storm import *
import storm
gm=worn('gm',('#34393d','#23272a'),.34,.85,edge=1.0,ecol='#d5d9db',grime=.35,scale=2.2); gd=worn('gd',('#17191b','#0f1112'),.5,.5,edge=.8,ecol='#7f8486',grime=.2,scale=2); ol=worn('ol',('#565b3e','#454a33'),.6,.1,edge=.9,ecol='#a9a78f',grime=.5,scale=2,rust=.15); wd=worn('wd',('#74482a','#5a3620'),.5,0,edge=.7,ecol='#b98a5c',streak=.5,scale=2.5,grime=.4); br=worn('br',('#b08a3c','#8c6a2a'),.3,.9,edge=.8,ecol='#ffe4a0',grime=.3,scale=4)
ye=worn('ye',('#d99a1c','#c08312'),.45,.15,edge=.9,ecol='#8f8a80',rust=.75,streak=.6,grime=.55,scale=1.4); bk=worn('bk',('#1d1f20','#26282a'),.55,.2,edge=.8,ecol='#86898a',rust=.5,grime=.4,scale=1.4); ch=worn('ch',('#171310','#0d0b0a'),.95,0,edge=.4,ecol='#5b4636',grime=.5,scale=2)
def em(n,c,k):
    m=bpy.data.materials.new(n); m.use_nodes=True; N=m.node_tree.nodes; N.clear(); o=N.new('ShaderNodeOutputMaterial'); e=N.new('ShaderNodeEmission'); e.inputs[0].default_value=(*C(c),1); e.inputs[1].default_value=k; m.node_tree.links.new(e.outputs[0],o.inputs[0]); return m
hot=em('hotc','#ff8a24',3.2); red=em('redc','#ff3a1a',2.5)
X90=(0,90,0)
def rail(p,x0,x1,z,w=.05):
    p.box((x1-x0,w,.022),((x0+x1)/2,0,z),gd,bev=.004,seg=1)
    for x in np.arange(x0+.02,x1-.02,.045): p.box((.024,w*1.12,.02),(x,0,z+.018),gd,bev=.003,seg=1)
def rapid():
    p=P(); p.box((.62,.13,.17),(0,0,0),gm,bev=.018,seg=2); p.box((.5,.142,.05),(-.02,0,.04),ol,bev=.01,seg=1); rail(p,-.26,.3,.1)
    p.cyl(.052,.052,.62,(.60,0,.02),gd,rot=X90,bev=.006,seg=20)
    for k in range(6):
        for a in range(0,360,60): p.cyl(.017,.017,.02,(.36+k*.085,.05*math.cos(math.radians(a+30*(k%2))),.02+.05*math.sin(math.radians(a+30*(k%2)))),gm,rot=(a+30*(k%2)-90,0,0),bev=0,seg=8)
    p.cyl(.028,.028,.42,(1.02,0,.02),gm,rot=X90,bev=.004,seg=16); p.cyl(.046,.05,.15,(1.25,0,.02),gd,rot=X90,bev=.008,seg=16); [p.cyl(.053,.053,.014,(1.2+.04*k,0,.02),gm,rot=X90,bev=0,seg=16) for k in range(3)]
    p.box((.24,.17,.24),(.02,-.03,-.2),ol,bev=.022,seg=2); p.box((.2,.18,.03),(.02,-.03,-.12),gd,bev=.006,seg=1); [p.box((.012,.176,.2),(.02+o,-.03,-.2),ol,bev=.004,seg=1) for o in(-.07,0,.07)]
    for k in range(9): t=k/8; p.cyl(.012,.012,.12,(.12+.02*math.sin(t*3),-.1,-.08+.13*t),br,rot=(90,0,0),bev=0,seg=8)
    p.box((.07,.09,.2),(-.2,0,-.17),gd,rot=(0,18,0),bev=.02,seg=2); p.box((.36,.075,.075),(-.48,0,.01),gm,bev=.012,seg=2); p.box((.17,.09,.24),(-.7,0,-.04),gd,bev=.03,seg=3,taper=(1,.9)); p.box((.03,.1,.26),(-.795,0,-.04),bk,bev=.01,seg=1)
    p.cyl(.045,.045,.24,(.02,0,.19),gd,rot=X90,bev=.008,seg=18); p.cyl(.056,.05,.05,(.15,0,.19),gd,rot=X90,bev=.006,seg=18); p.cyl(.044,.044,.004,(.177,0,.19),red,rot=X90,bev=0,seg=18); p.box((.05,.05,.06),(.0,0,.14),gm,bev=.006,seg=1); p.box((.03,.03,.1),(1.14,0,.09),gd,bev=.005,seg=1); p.cyl(.014,.014,.34,(.72,.03,-.1),gm,rot=(0,62,6),bev=0,seg=8); p.cyl(.014,.014,.34,(.72,-.05,-.1),gm,rot=(0,62,-8),bev=0,seg=8); return p
def scatter():
    p=P(); p.box((.5,.2,.2),(-.05,0,0),gm,bev=.03,seg=3); p.box((.3,.212,.07),(-.05,0,.02),br,bev=.01,seg=1); p.cyl(.03,.03,.215,(.12,0,-.03),gd,rot=(90,0,0),bev=.004,seg=12)
    for y,z in((-.062,-.035),(.062,-.035),(0,.062)):
        p.cyl(.056,.056,.86,(.62,y,z+.02),gm,rot=X90,bev=.006,seg=22); p.cyl(.066,.066,.06,(1.03,y,z+.02),gd,rot=X90,bev=.01,seg=22); p.cyl(.044,.044,.01,(1.062,y,z+.02),bk,rot=X90,bev=0,seg=18)
    for x in(.34,.86): p.box((.05,.25,.2),(x,0,.02),gd,bev=.03,seg=2)
    p.box((.36,.2,.12),(.6,0,-.09),wd,bev=.04,seg=3); [p.box((.02,.206,.1),(.48+.06*k,0,-.1),gd,bev=.004,seg=1) for k in range(5)]
    p.box((.34,.1,.13),(-.42,0,-.05),wd,rot=(0,-14,0),bev=.04,seg=3); p.box((.2,.11,.22),(-.63,0,-.12),wd,rot=(0,-10,0),bev=.04,seg=3); p.box((.03,.12,.24),(-.735,0,-.14),gd,rot=(0,-10,0),bev=.01,seg=1); p.tor(.055,.01,(-.13,0,-.14),gd,rot=(90,0,0),n=20,k=8)
    for k in range(5): p.cyl(.026,.026,.09,(-.2+.065*k,-.125,.03),red_,bev=.004,seg=12); p.cyl(.027,.027,.025,(-.2+.065*k,-.125,-.02),br,bev=0,seg=12)
    p.box((.2,.03,.05),(.95,0,.17),gd,bev=.006,seg=1); return p
red_=worn('red_',('#8e2316','#741a10'),.5,0,edge=.5,ecol='#d08a70',grime=.3,scale=4)
def plasma():
    p=P(); p.cyl(.17,.17,.62,(-.12,0,.02),ol,rot=X90,bev=.03,seg=30); p.cyl(.18,.18,.05,(-.4,0,.02),gd,rot=X90,bev=.01,seg=30); p.cyl(.18,.18,.05,(.17,0,.02),gd,rot=X90,bev=.01,seg=30)
    p.cyl(.095,.095,.8,(.6,0,.02),hot,rot=X90,bev=0,seg=24)
    for k in range(7): p.tor(.12,.032,(.27+k*.095,0,.02),gm,rot=(0,90,0),n=30,k=10)
    for a in(0,90,180,270): p.box((.76,.035,.035),(.58,.135*math.cos(math.radians(a+45)),.02+.135*math.sin(math.radians(a+45))),gd,bev=.006,seg=1)
    p.cyl(.15,.18,.2,(1.02,0,.02),gm,rot=X90,bev=.02,seg=30); p.cyl(.19,.19,.04,(1.12,0,.02),gd,rot=X90,bev=.01,seg=30); p.cyl(.135,.135,.012,(1.145,0,.02),hot,rot=X90,bev=0,seg=26)
    p.box((.3,.12,.12),(-.1,0,.23),gd,bev=.02,seg=2); p.box((.2,.13,.02),(-.1,0,.25),hot,bev=0,seg=1); p.box((.08,.1,.24),(-.02,0,-.25),gd,rot=(0,14,0),bev=.025,seg=2); p.box((.07,.09,.2),(.36,0,-.2),gd,rot=(0,-6,0),bev=.02,seg=2); p.box((.2,.16,.26),(-.52,0,.02),gm,bev=.04,seg=3); p.box((.05,.18,.32),(-.64,0,.0),bk,bev=.015,seg=1)
    for k in range(8): t=k/7; p.sph((.03,.03,.03),(-.42+.5*t,-.17-.02*math.sin(t*3.1),-.09-.08*math.sin(t*3.14)),bk,seg=10)
    rail(p,-.36,.12,.185); return p
def barrel():
    p=P(); R=.80; H=1.46
    p.cyl(R,R,H,(0,0,H/2),ye,bev=.03,seg=72); [p.tor(R+.005,.035,(0,0,z),ye,n=72,k=10) for z in(.40,1.06)]; [p.tor(R+.01,.04,(0,0,z),bk,n=72,k=10) for z in(.04,H-.02)]
    p.cyl(R+.012,R+.012,.50,(0,0,.73),bk,bev=.01,seg=72); 
    for k in range(40):                         # slanted hazard marks above and below the dark band
        a=math.radians(k*9)
        for z in(1.25,.2):
            if k%2==0: p.box((.075,.02,.27),((R+.004)*math.sin(a),-(R+.004)*math.cos(a),z),bk,rot=(0,28,math.degrees(a)),bev=0,seg=1)
    p.cyl(R-.05,R-.05,.02,(0,0,H-.02),ye,bev=0,seg=60); p.cyl(.09,.09,.05,(.4,-.3,H+.01),gm,bev=.012,seg=20); p.cyl(.05,.05,.04,(-.45,.2,H+.01),gm,bev=.01,seg=16); p.tor(.32,.012,(0,0,H),ye,n=40,k=8); return p
def pyre():
    p=P(); rn=random.Random(8)
    for k in range(60): r=rn.uniform(0,.85); a=rn.uniform(0,6.28); s_=rn.uniform(.12,.36); p.box((s_*1.6,s_*.6,s_*.4),(r*math.cos(a),r*math.sin(a)*.6,.05+(.9-r)*rn.uniform(0,.42)),rn.choice((ch,ch,bk,rebar)),rot=(rn.uniform(-40,40),rn.uniform(-40,40),rn.uniform(0,180)),bev=.015,seg=1)
    p.tor(.27,.09,(.55,-.25,.12),ch,rot=(8,14,0),n=30,k=12)
    for x,y,z,a,b in((-.2,.1,.4,38,20),(.25,.0,.36,-44,-15),(0,-.2,.28,12,70)): p.box((1.3,.1,.06),(x,y,z),ch,rot=(0,a,b),bev=.01,seg=1)
    for k in range(26): r=rn.uniform(.1,.7); a=rn.uniform(0,6.28); p.box((.045,.03,.02),(r*math.cos(a),r*math.sin(a)*.6-.15,.12+rn.uniform(0,.3)),hot,rot=(rn.uniform(-40,40),20,rn.uniform(0,180)),bev=0,seg=1)
    return p
rd=worn('rd',('#a8261a','#861a12'),.42,.2,edge=.9,ecol='#b9b2aa',rust=.6,streak=.5,grime=.5,scale=.9); wh=worn('wh',('#b9b5aa','#9d988c'),.5,.1,edge=.6,ecol='#6f6a62',rust=.5,streak=.7,grime=.6,scale=.9); gl=worn('gl',('#0d141a','#121b22'),.08,.6,edge=0,grime=.2)
def truck():
    """a fuel truck standing nose to the player, its tank behind the cab"""
    p=P(); p.cyl(1.02,1.02,4.6,(0,2.9,1.78),rd,rot=(90,0,0),bev=.12,seg=60); [p.tor(1.03,.035,(0,y,1.78),steel2,rot=(90,0,0),n=60,k=8) for y in(1.0,2.4,3.9)]; p.cyl(.3,.3,.18,(0,1.7,2.82),steel2,bev=.03,seg=30); p.box((.5,4.2,.05),(0,3.0,2.82),steel2,bev=.01,seg=1)
    p.box((2.05,1.5,1.0),(0,-.2,1.02),wh,bev=.1,seg=3); p.box((1.95,1.2,1.0),(0,-.05,1.98),wh,bev=.16,seg=4,taper=(.92,.8)); p.box((1.66,.05,.58),(0,-.62,2.02),gl,rot=(-9,0,0),bev=.03,seg=2); p.box((2.2,.22,.34),(0,-1.0,.5),steel2,bev=.05,seg=2)
    p.box((1.1,.06,.5),(0,-.97,1.02),bk,bev=.02,seg=1); [p.box((1.08,.05,.03),(0,-1.01,.84+.09*k),steel2,bev=.004,seg=1) for k in range(5)]
    for i in(-1,1):
        p.cyl(.14,.14,.07,(i*.8,-.98,.98),hot,rot=(90,0,0),bev=.01,seg=20); p.tor(.15,.03,(i*.8,-1.0,.98),steel2,rot=(90,0,0),n=24,k=8); p.cyl(.44,.44,.3,(i*.9,-.35,.44),bk,rot=(0,90,0),bev=.06,seg=30); p.cyl(.44,.44,.34,(i*.9,3.6,.44),bk,rot=(0,90,0),bev=.06,seg=30); p.box((.05,.18,.4),(i*1.12,-.55,2.0),bk,bev=.02,seg=2); p.cyl(.05,.05,1.2,(i*.98,.62,2.4),steel2,bev=.01,seg=12)
    p.box((1.3,.03,.24),(0,-.68,2.56),ye,rot=(-6,0,0),bev=.01,seg=1); [p.box((.09,.035,.24),(-.55+.22*k,-.69,2.56),bk,rot=(-6,28,0),bev=0,seg=1) for k in range(6)]
    return p
def wall():
    """the road block at the end: concrete, scrap steel and sandbags right across"""
    p=P(); rn=random.Random(3)
    for k in range(3): x=-2.3+2.3*k; p.box((2.15,.5,1.0),(x,rn.uniform(-.1,.1),.5),conc,rot=(0,0,rn.uniform(-5,5)),bev=.08,seg=2,taper=(1,.5))
    for k in range(3): p.box((2.0,.4,.7),(-1.5+1.6*k,.1,1.3),conc,rot=(rn.uniform(-4,4),rn.uniform(-6,6),rn.uniform(-8,8)),bev=.07,seg=2,taper=(1,.55))
    for k in range(9): p.box((rn.uniform(1.5,3),.12,.12),(rn.uniform(-2.4,2.4),-.35,rn.uniform(.5,1.7)),rn.choice((steel,steel2,rebar)),rot=(0,rn.uniform(-34,34),rn.uniform(-10,10)),bev=.012,seg=1)
    for k in range(10): p.box((.5,.3,.2),(-3+.66*k,-.62,.12+.2*(k%2)),ol,rot=(rn.uniform(-8,8),rn.uniform(-8,8),rn.uniform(-14,14)),bev=.09,seg=3)
    p.box((2.4,.04,.42),(0,-.42,1.12),ye,bev=.01,seg=1); [p.box((.16,.045,.42),(-1.05+.35*k,-.425,1.12),bk,rot=(0,28,0),bev=0,seg=1) for k in range(7)]
    return p
ga=worn('ga',('#5a6038','#474d2c'),.62,.12,edge=1.0,ecol='#a7a78c',rust=.18,streak=.35,grime=.55,scale=.9); gb=worn('gb',('#3b4226','#30361f'),.66,.12,edge=.9,ecol='#8d8f78',rust=.2,streak=.3,grime=.6,scale=.9); tr=worn('tr',('#25282a','#33302b'),.55,.6,edge=1.0,ecol='#b4b0a6',rust=.45,grime=.6,scale=1.5)
def tank():
    """the squad's own tank, seen from behind: it fights up the road, away from the player"""
    p=P(); rn=random.Random(4)
    p.box((2.1,5.2,.75),(0,0,.95),gb,bev=.08,seg=2); p.box((3.3,5.0,.34),(0,.05,1.42),ga,bev=.07,seg=2); p.box((3.2,1.3,.5),(0,2.75,1.22),ga,rot=(-24,0,0),bev=.06,seg=2)
    for i in(-1,1):
        p.box((.62,5.5,.86),(i*1.36,0,.55),tr,bev=.26,seg=4)
        for k in range(24): p.box((.68,.10,.07),(i*1.36,-2.62+.228*k,.98),tr,bev=.012,seg=1)
        for k in range(9): p.box((.68,.07,.13),(i*1.36,-2.80,.16+.10*k),tr,bev=.012,seg=1)
        for k in range(6): p.cyl(.36,.36,.12,(i*1.68,-2.0+.8*k,.42),gb,rot=(0,90,0),bev=.03,seg=26)
        p.box((.10,4.7,.46),(i*1.76,.1,1.08),ga,bev=.025,seg=1); [p.box((.115,.04,.46),(i*1.765,-1.7+.75*k,1.08),gd,bev=0,seg=1) for k in range(6)]
        p.box((.5,.9,.26),(i*1.30,-1.75,1.72),gb,bev=.04,seg=2); p.box((.46,.7,.24),(i*1.32,-.6,1.70),ga,bev=.04,seg=2); p.cyl(.16,.16,.34,(i*.78,-2.72,1.22),gd,rot=(90,0,0),bev=.03,seg=22); p.cyl(.11,.11,.05,(i*.78,-2.90,1.22),red,rot=(90,0,0),bev=0,seg=20)
        p.box((.2,.06,.12),(i*1.38,-2.62,1.44),red,bev=.012,seg=1); p.tor(.13,.035,(i*.55,-2.70,.78),gm,rot=(90,0,0),n=20,k=8)
    for k in range(9): p.box((1.7,.09,.05),(0,-2.25+.15*k,1.62),gd,rot=(24,0,0),bev=.008,seg=1)
    p.box((1.25,.10,.42),(0,-2.62,1.05),gd,bev=.02,seg=1); [p.box((1.2,.05,.035),(0,-2.69,.90+.08*k),gm,bev=.004,seg=1) for k in range(5)]
    p.box((2.45,2.5,.72),(0,.35,2.02),ga,bev=.16,seg=3,taper=(.80,.80)); p.box((2.1,.95,.5),(0,-1.15,2.0),gb,bev=.08,seg=2,taper=(.92,.8)); p.box((1.5,.5,.5),(0,1.75,1.98),ga,bev=.12,seg=3)
    for k in range(6): p.box((.30,.42,.30),(-.80+.32*k,-1.78,1.95+.03*(k%2)),rn.choice((ol,gb,conc)),rot=(rn.uniform(-6,6),rn.uniform(-6,6),rn.uniform(-9,9)),bev=.09,seg=3)
    p.box((1.95,.05,.05),(0,-2.0,1.86),gm,bev=.01,seg=1); p.box((1.95,.05,.05),(0,-2.0,2.14),gm,bev=.01,seg=1); [p.box((.04,.05,.36),(-.95+.38*k,-2.0,2.0),gm,bev=.006,seg=1) for k in range(6)]
    p.cyl(.17,.15,3.6,(0,3.6,2.05),ga,rot=(-90,0,0),bev=.02,seg=28); p.cyl(.23,.23,.55,(0,3.3,2.05),gb,rot=(-90,0,0),bev=.05,seg=28); p.cyl(.25,.25,.5,(0,5.3,2.05),gd,rot=(-90,0,0),bev=.05,seg=28)
    p.cyl(.40,.40,.16,(-.48,.10,2.44),gb,bev=.04,seg=32); p.cyl(.33,.33,.07,(-.48,.10,2.55),ga,bev=.03,seg=32); p.cyl(.33,.33,.10,(.52,-.1,2.41),gb,bev=.03,seg=30)
    p.box((.12,.62,.14),(-.48,.62,2.74),gm,bev=.02,seg=1); p.cyl(.035,.035,.8,(-.48,1.2,2.76),gd,rot=(-90,0,0),bev=.005,seg=12); p.box((.2,.2,.2),(-.28,.55,2.70),ol,bev=.02,seg=1); p.box((.4,.36,.3),(.55,.75,2.54),gd,bev=.05,seg=2); p.box((.28,.02,.16),(.55,.565,2.56),gl,bev=.01,seg=1)
    p.cyl(.012,.006,1.7,(.95,-1.0,3.0),gd,rot=(0,5,0),bev=0,seg=8); p.cyl(.012,.006,1.4,(-.98,-1.0,2.9),gd,rot=(0,-7,0),bev=0,seg=8); [p.cyl(.05,.05,.26,(i*(1.05-.03*k),.55+.17*k,2.16),gd,rot=(-20,i*40,0),bev=.01,seg=12) for i in(-1,1) for k in range(4)]
    return p
def heli():
    """the squad's gunship from behind, without its rotor: that one is spun by the game"""
    p=P()
    p.sph((.80,1.9,.86),(0,1.5,1.9),ga,seg=48); p.box((1.36,2.3,1.05),(0,.6,1.85),ga,bev=.32,seg=5); p.sph((.60,1.1,.62),(0,2.3,2.25),gl,seg=40); p.box((.94,1.9,.5),(0,.35,2.55),gb,bev=.16,seg=4)
    p.cyl(.40,.16,3.9,(0,-2.3,2.22),ga,rot=(86,0,0),bev=.05,seg=30); p.box((2.2,.55,.08),(0,-3.85,2.42),ga,bev=.03,seg=2); [p.box((.09,.75,.85),(i*1.10,-3.95,2.72),gb,rot=(-14,i*-10,0),bev=.03,seg=2) for i in(-1,1)]
    p.sph((.17,.3,.17),(0,-4.25,2.42),gd,seg=20)
    for i in(-1,1):
        p.cyl(.29,.25,1.5,(i*.56,-.15,2.62),gb,rot=(90,0,0),bev=.06,seg=28); p.cyl(.21,.21,.06,(i*.56,-.92,2.62),bk,rot=(90,0,0),bev=0,seg=26); p.cyl(.15,.15,.07,(i*.56,-.93,2.62),red,rot=(90,0,0),bev=0,seg=24)
        p.box((1.55,.75,.11),(i*1.30,.55,1.80),gb,rot=(0,i*7,0),bev=.035,seg=2)
        for x in(1.12,1.80):
            p.box((.07,.5,.2),(i*x,.55,1.62),gd,bev=.02,seg=1); p.cyl(.24,.24,1.35,(i*x,.6,1.38),ol if x>1.5 else gm,rot=(90,0,0),bev=.04,seg=26)
            p.cyl(.215,.215,.02,(i*x,-.085,1.38),bk,rot=(90,0,0),bev=0,seg=24)
            for k in range(7):
                a=k*math.tau/6; q=0 if k==6 else .135; p.cyl(.045,.045,.03,(i*x+q*math.cos(a),-.10,1.38+q*math.sin(a)),gm,rot=(90,0,0),bev=0,seg=10)
        p.cyl(.05,.05,3.3,(i*.86,.5,.62),gd,rot=(90,0,0),bev=.02,seg=14); [p.cyl(.04,.04,.95,(i*.70,y,1.02),gd,rot=(0,i*-20,0),bev=.01,seg=12) for y in(-.25,1.35)]; p.box((.10,.05,.07),(i*2.06,.2,1.90),red if i<0 else hot,bev=.01,seg=1)
    p.cyl(.15,.12,.55,(0,.45,3.02),gd,bev=.03,seg=20); p.cyl(.27,.27,.16,(0,.45,3.28),gm,bev=.04,seg=26); p.cyl(.05,.05,1.1,(0,3.1,1.0),gd,rot=(-90,0,0),bev=.01,seg=14); p.box((.05,.4,.05),(0,-1.2,2.75),red,bev=.01,seg=1)
    return p
def sentry():
    """a gun that works by itself, seen from behind and above, as the player sees it on the railing"""
    p=P()
    for a in(90,212,328): r=math.radians(a); p.box((.80,.10,.07),(.36*math.cos(r),.36*math.sin(r),.10),gd,rot=(0,14,a),bev=.02,seg=2); p.box((.22,.2,.05),(.74*math.cos(r),.74*math.sin(r),.03),bk,rot=(0,0,a),bev=.015,seg=1)
    p.cyl(.17,.22,.34,(0,0,.30),gm,bev=.02,seg=28); p.cyl(.27,.27,.09,(0,0,.50),gd,bev=.02,seg=32)
    p.box((.56,.62,.40),(0,-.04,.78),ol,bev=.05,seg=3); p.box((.46,.10,.30),(0,-.37,.78),gd,bev=.03,seg=2); p.box((.30,.03,.10),(0,-.43,.84),hot,bev=0,seg=1)
    for s_ in(-1,1):
        p.box((.09,.46,.30),(s_*.33,-.02,.78),gm,bev=.03,seg=2); p.cyl(.075,.075,.34,(s_*.20,.40,.80),gd,rot=(90,0,0),bev=.01,seg=20); p.cyl(.042,.042,.86,(s_*.20,.90,.80),gm,rot=(90,0,0),bev=.006,seg=16); p.cyl(.07,.07,.16,(s_*.20,1.32,.80),gd,rot=(90,0,0),bev=.01,seg=16)
        for k in range(4): p.tor(.056,.012,(s_*.20,.66+.09*k,.80),gm,rot=(90,0,0),n=18,k=6)
    p.box((.30,.34,.32),(.52,-.06,.72),ye,bev=.03,seg=2); p.box((.31,.08,.33),(.52,-.06,.72),bk,bev=.01,seg=1)
    for k in range(6): t=k/5; p.cyl(.02,.02,.16,(.38-.02*k,.16+.03*k,.92+.03*math.sin(t*3)),br,rot=(90,0,20),bev=0,seg=8)
    p.box((.20,.22,.14),(0,.02,1.04),gm,bev=.03,seg=2); p.box((.12,.02,.07),(0,-.10,1.05),red,bev=0,seg=1); return p
def mine():
    p=P(); p.cyl(.50,.56,.13,(0,0,.08),bk,bev=.03,seg=48); p.cyl(.42,.46,.09,(0,0,.18),ol,bev=.03,seg=48); p.tor(.44,.022,(0,0,.15),gd,n=48,k=8)
    for k in range(7): a=math.radians(k*360/7+12); p.cyl(.035,.045,.07,(.33*math.cos(a),.33*math.sin(a),.24),gm,bev=.008,seg=14)
    p.cyl(.17,.20,.10,(0,0,.27),gd,bev=.02,seg=30); p.sph((.12,.12,.09),(0,0,.32),red,seg=24)
    for k in range(5): a=math.radians(k*72+40); p.box((.16,.09,.05),(.58*math.cos(a),.58*math.sin(a),.05),gd,rot=(0,0,k*72+40),bev=.012,seg=1)
    return p
def bullet():
    p=P(); p.cyl(.30,.30,1.05,(0,0,.55),brs,bev=.02,seg=56); p.cyl(.33,.33,.10,(0,0,.04),brs,bev=.02,seg=56); p.tor(.295,.022,(0,0,.14),bk,n=56,k=10); p.cyl(.30,.225,.20,(0,0,1.17),brs,bev=.02,seg=56)
    p.sph((.215,.215,.80),(0,0,1.28),cop,seg=56); p.tor(.215,.012,(0,0,1.34),gd,n=50,k=8); return p
def shell():
    p=P(); p.cyl(.42,.42,1.5,(0,0,.8),brs,bev=.03,seg=64); p.cyl(.47,.47,.13,(0,0,.06),brs,bev=.03,seg=64); p.cyl(.42,.36,.16,(0,0,1.62),brs,bev=.02,seg=64)
    p.sph((.36,.36,1.15),(0,0,1.75),gb,seg=64); [p.tor(.355-.012*k,.02,(0,0,1.80+.10*k),ye if k==1 else gd,n=60,k=8) for k in range(3)]; p.cyl(.09,.04,.22,(0,0,2.86),gm,bev=.01,seg=24); return p
def ice():
    p=P(); rn=random.Random(5)
    for k in range(15):
        a=k*2.4; r=.06+.052*k; h=1.9*(1-.045*k)*rn.uniform(.7,1.1); t=8+3.6*k
        p.cyl(.17,.13,h*.75,(r*math.cos(a),r*math.sin(a),h*.36),icem,rot=(-t*math.sin(a),t*math.cos(a),rn.uniform(0,60)),bev=.01,seg=6); q=Vector((0,0,h*.375+h*.18)); q.rotate(Euler((math.radians(-t*math.sin(a)),math.radians(t*math.cos(a)),0)))
        p.cyl(.13,.0,h*.36,(r*math.cos(a)+q.x,r*math.sin(a)+q.y,h*.36+q.z),icem,rot=(-t*math.sin(a),t*math.cos(a),rn.uniform(0,60)),bev=0,seg=6)
    return p
fan_=bpy.data.materials.new('fan_'); fan_.use_nodes=True; fan_.node_tree.nodes['Principled BSDF'].inputs['Alpha'].default_value=.28; fan_.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=(.03,.03,.03,1)
brs=worn('brs',('#c8892a','#a86a1a'),.24,1.0,edge=.7,ecol='#ffe9b0',grime=.25,scale=2.5); cop=worn('cop',('#b8562a','#97401c'),.24,1.0,edge=.5,ecol='#ffd0a8',grime=.2,scale=3)
icem=bpy.data.materials.new('icem'); icem.use_nodes=True; b_=icem.node_tree.nodes['Principled BSDF']; b_.inputs['Base Color'].default_value=(.28,.62,.95,1); b_.inputs['Roughness'].default_value=.12; b_.inputs['Emission Color'].default_value=(.10,.45,.95,1); b_.inputs['Emission Strength'].default_value=.55; b_.inputs['Coat Weight'].default_value=.6
def rocket():
    """a stand-in missile, seen from the side with its nose to the right; its fins sweep back like an arrow's feathers"""
    p=P(); X90_=(0,90,0)
    p.cyl(.30,.30,3.0,(0,0,0),wh,rot=X90_,bev=.03,seg=48); p.sph((.95,.30,.30),(1.5,0,0),rd,seg=48); p.tor(.302,.02,(1.48,0,0),gd,rot=X90_,n=48,k=8)
    for x,m in((.95,ye),(1.10,bk),(-.55,gd),(-1.05,rd)): p.cyl(.306,.306,.10,(x,0,0),m,rot=X90_,bev=.004,seg=48)
    p.cyl(.26,.30,.26,(-1.60,0,0),gd,rot=X90_,bev=.03,seg=40); p.cyl(.20,.20,.05,(-1.75,0,0),hot,rot=X90_,bev=0,seg=30); p.box((1.5,.06,.05),(.1,-.29,.06),gd,bev=.01,seg=1)
    for i in(-1,1): p.box((1.05,.05,.30),(-1.72,0,i*.42),rd,rot=(0,i*38,0),bev=.03,seg=2); p.box((.5,.04,.16),(.55,0,i*.33),gd,rot=(0,i*30,0),bev=.02,seg=1)
    return p
S={'sentry':(sentry,2.3,2.3,384,384,.92,32,(0,0,0),.12),'mine':(mine,1.4,1.0,280,200,.14,34,0,0),'truck':(truck,3.0,4.6,320,490,1.95,24,0,0),'wall':(wall,7.4,2.6,740,260,.95,20,0,0),'barrel':(barrel,1.86,2.12,308,352,.73,22,0,0),'rapid':(rapid,2.36,.98,560,232,.0,14,(0,0,16),.25),'scatter':(scatter,2.1,.87,560,232,-.02,14,(0,0,16),.14),'plasma':(plasma,2.1,.87,560,232,0,14,(0,0,16),.23),'pyre':(pyre,2.4,1.2,320,160,.42,20,0,0),'tank':(tank,4.0,6.4,400,640,2.25,30,0,0),'heli':(heli,4.6,4.6,460,460,2.0,20,0,0),'bullet':(bullet,2.6,2.6,520,520,.9,12,(0,42,20),.45),'shell':(shell,3.6,3.6,520,520,1.25,12,(0,28,20),.55),'rocket':(rocket,4.8,1.9,576,228,0,8,0,.12),'ice':(ice,3.0,3.0,480,480,.75,14,0,0)}
f,w,h,pw,ph,cz,pitch,rot,sx=S[W_]; o=f().obj('it'); 
if rot: o.rotation_euler=[math.radians(q) for q in rot]
if W_=='pyre': l=bpy.data.lights.new('f','POINT'); l.energy=160; l.color=(1,.45,.12); l.shadow_soft_size=.3; lo_=bpy.data.objects.new('f',l); lo_.location=(0,-.3,1.1); bpy.context.scene.collection.objects.link(lo_)
r=math.radians(pitch); c=bpy.data.cameras.new('c'); c.type='ORTHO'; c.ortho_scale=max(w,h); co=bpy.data.objects.new('c',c); co.location=(sx,-9*math.cos(r),cz+9*math.sin(r)); co.rotation_euler=(math.radians(90-pitch),0,0); s=bpy.context.scene; s.collection.objects.link(co); s.camera=co
k=bpy.data.lights.new('k','AREA'); k.energy=260; k.size=4; k.color=(.75,.85,1); ko=bpy.data.objects.new('k',k); ko.location=(3,-5,5); ko.rotation_euler=(Vector((0,0,.5))-Vector((3,-5,5))).to_track_quat('-Z','Y').to_euler(); s.collection.objects.link(ko)
s.render.engine='CYCLES'; s.cycles.samples=96; s.cycles.use_denoising=True; s.cycles.max_bounces=5; s.render.film_transparent=True; s.render.resolution_x=pw; s.render.resolution_y=ph; s.view_settings.view_transform='Raw'; s.render.image_settings.file_format='OPEN_EXR'; s.render.image_settings.color_mode='RGBA'; s.render.filepath=f'/tmp/pz_{W_}.exr'; bpy.ops.render.render(write_still=True)
im=bpy.data.images.load(f'/tmp/pz_{W_}.exr'); a=np.empty(pw*ph*4,np.float32); im.pixels.foreach_get(a); a=a.reshape(ph,pw,4)[::-1]; al=np.clip(a[...,3:],0,1); rgb=a[...,:3]/np.maximum(al,1e-3); from scipy import ndimage as ND
rgb=tone(rgb*(1.35 if 'pyre'!=W_!='barrel' else 1.1)); ins=(al[...,0]>.6).astype(np.float32); wt=ND.gaussian_filter(ins,4)+1e-5; fl=np.stack([ND.gaussian_filter(rgb[...,i]*ins,4)/wt for i in range(3)],-1); rgb=np.where(al>.4,rgb,fl)
Image.fromarray((np.clip(np.concatenate([rgb,al],-1),0,1)*255+.5).astype(np.uint8)).save(f'{OUT_}/{W_}.png'); print(W_,'ok')
