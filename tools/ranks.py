"""The three ranks of the squad on one believable body: 1 plain recruits, 2 armoured troopers, 3 the heavies (big bare arms, a
beret worn to one side, a cigar in the corner of the mouth). V = 0..2 changes gear and skin.
Heights in metres: ankle .1, knee .5, hip .93, shoulder 1.45, crown 1.82; the game draws the heavies larger. Everyone faces +Y, away from the player."""
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from grit import *
def mm(n,c,r=.6,na=.25,dirt='#2a2723',scale=8,**k): return mat('F'+n,c,r,noise=(scale,na,dirt),fog=False,bump=(55,.35,.006) if r>.7 else (25,.12,.004),**k)
def cloth_(b,m_,v=.018,a=.02,f=7): return blob(b,m_,v,2,disp=(f,a))      # folds, so sleeves and trousers hang like cloth
skin2=mm('skin','#c98f6b',.55,.1,'#8a553c'); black=mm('black','#23262b',.7,.2); boot2=mm('boot2','#3a2f27',.65,.4,'#6d6252'); sole=mm('sole','#17171a',.8,0); steelg=mm('steelg','#4b525b',.4,.3,'#1d2024',metal=.45); steell=mm('steell','#8f99a4',.38,.25,'#3c4248',metal=.4); glove=mm('glove','#2e3138',.7,.2); glass=mm('glass','#0f1a24',.1,0,coat=1)
ember2=bpy.data.materials.new('ember2'); gunl2=mm('gunl2','#5d6a3e',.55,.3,'#33391f')
def gun2(g,x,y,z,kind,s=1.18,big=False):
    """bigger than life by a fifth, so the hands have something to hold and the player something to see; big adds what only the strongest can carry"""
    B=lambda sz,l,m_,rot=(0,0,0):g.box(tuple(q*s for q in sz),(x+l[0]*s,y+l[1]*s,z+l[2]*s),m_,rot=rot,bev=0)
    Y=lambda r,h,l,m_,seg=8:g.cyl(r*s,r*s,h*s,(x+l[0]*s,y+l[1]*s,z+l[2]*s),m_,rot=(90,0,0),bev=0,seg=seg)
    if kind=='blaster': B((.055,.36,.1),(0,0,0),steelg); B((.06,.27,.065),(0,.29,.0),steell); Y(.017,.26,(0,.54,.01),steelg); Y(.027,.09,(0,.69,.01),black); B((.04,.08,.18),(0,.08,-.13),black,(-12,0,0)); B((.045,.06,.11),(0,-.1,-.09),black,(18,0,0)); B((.05,.24,.1),(0,-.28,-.02),black); B((.05,.15,.05),(0,.02,.085),black)
    elif kind=='rapid':
        B((.1,.42,.14),(0,0,0),steelg); B((.11,.2,.05),(0,.05,.09),paint); Y(.11,.14,(0,-.02,-.14),steell,12); B((.06,.24,.12),(0,-.3,-.02),black); Y(.07,.05,(0,.25,0),steell,10); Y(.07,.05,(0,.62,0),steell,10); B((.045,.07,.11),(0,-.14,-.11),black)
        for i in range(4): a=i*1.571+.785; Y(.021,.5,(.04*math.cos(a),.46,.04*math.sin(a)),steelg,6)
    elif kind=='scatter':
        B((.14,.42,.11),(0,0,0),steelg); B((.15,.18,.07),(0,.17,-.05),h_belt); B((.06,.28,.11),(0,-.3,-.03),h_belt); B((.045,.07,.11),(0,-.14,-.11),black)
        for i in(-1,0,1): Y(.031,.5,(i*.052,.43,.012),steell if i else steelg)
    else: Y(.085,.85,(0,.2,0),steell,12); Y(.11,.13,(0,.62,0),steelg,12); Y(.1,.1,(0,-.22,0),black,12); B((.06,.3,.08),(0,.1,.1),paint); Y(.13,.18,(0,.08,-.11),steelg,12); B((.055,.08,.13),(0,-.12,-.14),black); Y(.065,.03,(0,.69,0),hot,10)
    if big: B((.15,.2,.17),(-.02,.0,-.17),gunl2); B((.16,.05,.03),(-.02,.0,-.075),black); Y(.034,.1,(0,.7,.01),black,9); B((.02,.22,.03),(0,.1,.12),black); B((.02,.03,.05),(0,.01,.1),black); B((.02,.03,.05),(0,.2,.1),black)
SK=[mm('skA','#c98f6b',.5,.1,'#8a553c'),mm('skB','#9a6240',.5,.1,'#633a25'),mm('skC','#e0ab88',.5,.1,'#a8694b')]
# 1 recruits
s_top=mm('s_top','#4d7299',.8,.25,'#30455e'); s_leg=mm('s_leg','#8a8a78',.85,.3,'#55564a'); s_helm=mm('s_helm','#5b80a6',.5,.3,'#3a506a'); s_pack=mm('s_pack','#6d6f5c',.85,.3,'#3c3d32')
# 2 troopers
a_suit=mm('a_suit','#2c3138',.75,.25,'#14171b'); a_shell=mm('a_shell','#7e97a3',.4,.35,'#3f4d55',coat=.25); a_dark=mm('a_dark','#39424d',.4,.3,'#22262b',metal=.3); a_glow=bpy.data.materials.new('hotblue')
# 3 heavies
h_top=mm('h_top','#3a4030',.85,.3,'#20241a'); h_leg=mm('h_leg','#77704f',.88,.45,'#474a30',5); h_belt=mm('h_belt','#5a3b22',.6,.35,'#2c1b0e'); h_beret=mm('h_beret','#1d8a55',.85,.2,'#115a37'); brass=mm('brass','#e0a63a',.35,.2,'#8a5c14',metal=.35); cigar=mm('cigar','#6b4023',.8,.3,'#3d2212'); ash=mm('ash','#cfcac2',.9,.1); stub=mm('stub','#7a5a48',.7,.2,'#4c382c')
def limb(g,a,e,b,r,upper,lower,belly=1.0,cuff=None,fold=.018,vox=.016):
    """an arm from shoulder a over elbow e to wrist b: fuller at the muscle, narrow at the joints"""
    a,e,b=Vector(a),Vector(e),Vector(b); q=P(); L=lambda u,v,t:tuple(u.lerp(v,t))
    q.sph((r*1.18,r*1.22,r*1.22),tuple(a),upper,seg=16); q.tube([L(a,e,0),L(a,e,.45),L(a,e,.8),L(a,e,1)],[r*1.02,r*1.06*belly,r*.82,r*.74],upper,k=14)
    f=P(); f.tube([L(e,b,-.02),L(e,b,.3),L(e,b,.7),L(e,b,1)],[r*.74,r*.84*(1+(belly-1)*.6),r*.62,r*.5],lower,k=12); f.sph((r*.76,)*3,tuple(e),lower,seg=12)
    if upper is lower:
        for x in(q,f): 
            x.bm.verts.ensure_lookup_table()
        q.merge(f); g.merge(cloth_(q,upper,vox,fold,9))
    else: g.merge(cloth_(q,upper,vox,fold,9)); g.merge(cloth_(f,lower,vox,.003,9))
def man(rank=1,gun='blaster',V=0):
    """returns (soft parts, which may be simplified; hard details, which never are; the weapon). 0 torso, 1/3 thighs, 2/4 shins, 5 head, 6 arms"""
    G={k:P() for k in range(7)}; D={k:P() for k in range(7)}; W=P(); R1,R2,R3=rank==1,rank==2,rank==3; sk=SK[V]
    top,leg=(s_top,s_leg) if R1 else (a_suit,a_suit) if R2 else (h_top,h_leg); w=.94 if R1 else 1.1 if R2 else 1.3
    # --- legs
    for sx,a,b in((-1,1,2),(1,3,4)):
        x=sx*.125*(w if not R3 else 1.24); t=P(); t.sph((.105*w,.115 if not R3 else .14,.12),(x*.86,-.01,.91),leg); t.tube([(x*.88,0,.9),(x*1.03,.02,.7),(x*1.1,.02,.5)],[.104*w,(.092 if not R2 else .07)*w,(.074 if not R2 else .062)*w],leg); G[a].merge(cloth_(t,leg))
        t=P(); t.tube([(x*1.1,.02,.52),(x*1.13,-.025,.36),(x*1.15,-.005,.14)],[(.074 if not R2 else .06)*w,(.08 if not R2 else .055)*w,(.06 if not R2 else .05)*w],leg); t.sph((.083*w,.085*max(1,w*.9),.05),(x*1.15,-.01,.285),leg) if not R2 else None; G[b].merge(cloth_(t,leg))
        q=D[b]; bx=x*1.17; bm_=(boot2,a_dark,black)[rank-1]; q.cyl((.076 if not R2 else .072)*w,(.096 if not R2 else .06)*w,(.2 if not R2 else .12),(bx,-.008,.19 if not R2 else .15),bm_,bev=0,seg=9); q.cyl(.1*w,.1*w,.035,(bx,-.008,.285),sole if R1 else h_belt,bev=0,seg=9) if not R2 else None; q.box((.135*w,.31 if not R3 else .36,.12),(bx,.05,.085),bm_,bev=0,taper=(.8,.62),shift=(0,-.05)); q.box((.15*w,.34 if not R3 else .39,.04),(bx,.05,.02),sole,bev=0)
        if R2: G[a].cyl(.1*w,.124*w,.25,(x*1.03,.005,.725),a_shell,rot=(0,0,22.5),bev=.014,seg=8); D[b].box((.17*w,.2,.13),(x*1.12,.035,.5),a_dark,bev=0,taper=(.9,.8)); G[b].cyl(.08*w,.106*w,.27,(x*1.14,-.012,.32),a_shell,rot=(0,0,22.5),bev=.012,seg=8); D[b].box((.045,.02,.17),(x*1.14,-.1,.33),a_dark,bev=0)
        if R3: q=D[a]; q.box((.06,.17,.19),(x+sx*.14,-.01,.73),h_leg,bev=0); q.box((.065,.18,.05),(x+sx*.142,-.01,.81),h_belt,bev=0)
    # --- trunk: hips, a waist, a chest that widens to the shoulders
    p=G[0]; q=D[0]; b=P(); b.sph((.155*w,.115 if not R3 else .15,.11),(0,0,.97),leg); p.merge(cloth_(b,leg))
    if not R3:
        b=P(); b.sph((.148*w,.11,.13),(0,0,1.08),top); b.sph((.21*w,.14,.19),(0,0,1.28),top); b.sph((.255*w,.12,.09),(0,-.01,1.41),top); b.tube([(-.13,-.01,1.44),(0,-.01,1.5),(.13,-.01,1.44)],[.06,.075,.06],top); p.merge(cloth_(b,top,a=.022))
    q.box((.33*w if not R3 else .4,.25 if not R3 else .32,.055 if not R3 else .07),(0,0,1.02),black if not R3 else h_belt,bev=0)
    if R1:                     # little more than a shirt, a belt and what fits on it
        for i in(-1,1): q.box((.035,.27,.03),(i*.115,-.005,1.435),s_pack,bev=0,rot=(0,i*14,0)); q.box((.035,.02,.36),(i*.1,-.137,1.26),s_pack,bev=0,rot=(-4,i*3,0)); q.box((.035,.02,.34),(i*.105,.138,1.26),s_pack,bev=0)
        if V==0: p.box((.22,.11,.24),(0,-.18,1.24),s_pack,bev=.04,seg=3,taper=(.86,.85)); q.box((.16,.04,.1),(0,-.245,1.19),s_pack,bev=0,taper=(.9,.7)); q.box((.15,.012,.03),(0,-.238,1.3),paint,bev=0)
        elif V==1: q.cyl(.055,.055,.09,(.12,-.15,1.03),steell,rot=(90,0,0),bev=0,seg=10); q.box((.11,.08,.12),(-.1,-.15,1.03),s_pack,bev=0); q.box((.17,.012,.03),(0,-.135,1.36),paint,bev=0)
        else: q.cyl(.065,.065,.3,(0,-.18,1.12),s_pack,rot=(0,90,0),bev=0,seg=10); [q.cyl(.069,.069,.025,(i*.09,-.18,1.12),h_belt,rot=(0,90,0),bev=0,seg=10) for i in(-1,1)]; q.box((.17,.012,.03),(0,-.135,1.36),paint,bev=0)
    if R2:
        p.box((.44,.32,.34),(0,.0,1.28),a_shell,bev=.035,seg=2,taper=(1.16,.9)); q.box((.05,.012,.2),(0,.163,1.33),a_dark,bev=0); q.box((.46,.02,.025),(0,-.02,1.2),a_dark,bev=0); q.box((.3,.05,.12),(0,.16,1.24),a_dark,bev=0); p.box((.3,.24,.14),(0,0,1.06),a_dark,bev=.04,seg=2)
        p.box((.32,.17,.36),(0,-.22,1.31),a_dark,bev=.05,seg=3,taper=(.8,.8))
        for i in(-1,1): p.box((.12,.11,.32),(i*.115,-.3,1.3),a_shell,bev=.025,seg=2,taper=(.8,.8)); q.box((.075,.02,.03),(i*.115,-.362,1.38),a_dark,bev=0); q.box((.075,.02,.03),(i*.115,-.362,1.32),a_dark,bev=0); q.cyl(.045,.045,.03,(i*.11,-.3,1.135),a_glow,bev=0,seg=10)
        q.box((.05,.03,.2),(0,-.325,1.33),a_glow if V!=1 else paint,bev=0)
        if V==2: q.box((.1,.1,.12),(-.15,-.24,1.53),a_dark,bev=0); q.cyl(.03,.03,.05,(-.15,-.17,1.54),a_glow,rot=(90,0,0),bev=0,seg=8)
    if R3:                     # a wedge of a man in a sleeveless top
        b=P(); b.sph((.33,.165,.12),(0,-.01,1.41),sk); b.sph((.2,.16,.14),(-.13,-.015,1.36),sk); b.sph((.2,.16,.14),(.13,-.015,1.36),sk); b.tube([(-.24,-.01,1.45),(-.1,-.02,1.55),(0,-.02,1.58),(.1,-.02,1.55),(.24,-.01,1.45)],[.075,.095,.1,.095,.075],sk); p.merge(cloth_(b,sk,.02,.004))
        b=P(); b.sph((.205,.155,.14),(0,0,1.08),top); b.sph((.27,.185,.17),(0,-.005,1.24),top); b.sph((.24,.17,.13),(0,.02,1.34),top); p.merge(cloth_(b,top,.02,.018))
        for i in(-1,1): b=P(); b.tube([(i*.13,.175,1.33),(i*.145,.12,1.47),(i*.14,-.03,1.545),(i*.12,-.15,1.46),(i*.1,-.19,1.3)],[.036]*5,top,k=8,flat=.5); p.merge(b)
        if V==0:               # one belt of rounds over the left shoulder
            for k in range(9): t=k/8; q.cyl(.021,.012,.12,(-.17+.36*t,-.185-.035*math.sin(t*3.14),1.47-.4*t),brass,rot=(0,48+90,0),bev=0,seg=6)
            q.tube([(-.2,.1,1.5),(-.19,-.04,1.535),(-.16,-.17,1.47),(.01,-.21,1.27),(.2,-.16,1.06)],[.032]*5,h_belt,k=6,flat=.5)
        elif V==1: p.box((.27,.15,.27),(0,-.235,1.27),h_leg,bev=.045,seg=3,taper=(.9,.85)); q.box((.2,.05,.13),(0,-.33,1.2),h_belt,bev=0,taper=(.9,.8)); q.cyl(.028,.028,.4,(.19,-.24,1.3),steelg,rot=(0,8,0),bev=0,seg=7); q.cyl(.05,.05,.1,(.215,-.24,1.5),brass,rot=(0,8,0),bev=0,seg=8)
        else: q.cyl(.085,.085,.4,(0,-.235,1.12),h_leg,rot=(0,90,0),bev=0,seg=11); [q.cyl(.09,.09,.03,(i*.12,-.235,1.12),h_belt,rot=(0,90,0),bev=0,seg=11) for i in(-1,1)]; q.box((.07,.03,.42),(-.04,-.205,1.36),steell,bev=0,rot=(0,32,0)); q.box((.05,.05,.12),(-.15,-.21,1.55),h_belt,bev=0,rot=(0,32,0))
    # --- arms: both hands on the weapon, the elbows bent and close
    g=G[6]; q=D[6]; r={1:.058,2:.066,3:.1}[rank]; sh=.235*w if not R3 else .365; sl=top if not R3 else sk; fo=sk if not R2 else top; bl=1.0 if not R3 else 1.22
    gx,gy,gz=(.13,.3,1.27) if not R3 else (.17,.36,1.2); eR=(sh+(.09 if not R3 else .12),-.1,1.15 if not R3 else 1.12); eL=(-sh-(.02 if not R3 else .07),.19 if not R3 else .17,1.13 if not R3 else 1.1)
    hR=(gx+.02,gy-.11,gz-.1); hL=(gx-.035,gy+(.25 if not R3 else .3),gz-.05); A_=(sh,-.01,1.4); B_=(-sh,.02,1.4)
    limb(g,A_,eR,hR,r,sl,fo,bl,fold=.018 if not R3 else .004); limb(g,B_,eL,hL,r,sl,fo,bl,fold=.018 if not R3 else .004); gm=(h_belt,a_dark,black)[rank-1]
    for h_,e in((hR,eR),(hL,eL)): d=(Vector(h_)-Vector(e)).normalized(); c=Vector(h_)+d*.03; q.sph((r*.8,r*.95,r*.75),tuple(c),(sk if R1 else gm),seg=8)
    if R1:                     # sleeves rolled to the elbow
        for e,a in((eR,A_),(eL,B_)): d=Vector(a)-Vector(e); c=Vector(e)+d*.16; q.cyl(.06,.06,.05,tuple(c),s_top,rot=tuple(math.degrees(v) for v in d.to_track_quat('Z','Y').to_euler()),bev=0,seg=9)
    if R3:                     # leather round the wrists
        for h_,e in((hR,eR),(hL,eL)): d=Vector(h_)-Vector(e); c=Vector(e)+d*.82; q.cyl(.064,.066,.09,tuple(c),h_belt,rot=tuple(math.degrees(v) for v in d.to_track_quat('Z','Y').to_euler()),bev=0,seg=9)
    if R2:
        for i,yy in((1,-.01),(-1,.03)): g.box((.2,.26,.13),(i*.325,yy,1.42),a_shell,rot=(0,i*24,0),bev=.03,seg=2,taper=(.72,.8)); g.box((.17,.23,.1),(i*.35,yy,1.32),a_shell,rot=(0,i*10,0),bev=.02,seg=2)
        for h_,e in((hR,eR),(hL,eL)): d=Vector(h_)-Vector(e); c=Vector(e)+d*.45; g.box((.12,.12,.19),tuple(c),a_shell,bev=.02,seg=2,rot=tuple(math.degrees(v) for v in d.to_track_quat('Z','Y').to_euler()))
    gun2(W,gx,gy,gz,gun,1.1 if R1 else 1.22 if R2 else 1.42,R3)
    # --- neck and head
    h=G[5]; q=D[5]; z=1.665; h.cyl(.06 if R1 else .068 if R2 else .1,.07 if R1 else .08 if R2 else .125,.14,(0,-.005,1.525 if not R3 else 1.56),sk if not R2 else a_suit,bev=0,seg=12)
    if R1:
        h.sph((.095,.112,.125),(0,.012,z),sk,seg=20); h.sph((.022,.03,.025),(0,.124,z-.02),sk,seg=8); d=P(); d.dome((.135,.158,.135),(0,-.002,z+.025),s_helm,cut=-.05,thick=.08,seg=26); d.cyl(.152,.142,.03,(0,.0,z+.03),s_helm,bev=.01,seg=22); h.merge(blob(d,s_helm,.012,2))
        for i in(-1,1): q.box((.014,.018,.13),(i*.098,.0,z-.06),black,bev=0,rot=(0,i*10,0)); q.box((.028,.012,.016),(i*.035,.113,z+.012),black,bev=0)
        q.box((.14,.03,.02),(0,.08,z-.125),black,bev=0); q.box((.3,.02,.03),(0,-.152,z+.055),black if V else paint,bev=0,taper=(.8,1)); q.box((.045,.17,.014),(0,-.03,z+.153),paint,bev=0,rot=(8,0,0)) if V!=1 else None
    if R2:
        d=P(); d.sph((.135,.155,.14),(0,0,z+.015),a_shell,seg=24); d.box((.25,.24,.1),(0,-.01,z-.05),a_shell,bev=.03,seg=2,taper=(1,.95)); d.box((.17,.1,.12),(0,.115,z-.07),a_shell,bev=.025,seg=2,taper=(1.2,1)); h.merge(blob(d,a_shell,.014,3)); h.box((.235,.09,.06),(0,.125,z+.025),glass,bev=.014,seg=2); q.box((.05,.27,.04),(0,-.03,z+.15),paint,bev=0,taper=(.6,.8)); q.box((.2,.05,.06),(0,-.155,z-.03),a_dark,bev=0); q.box((.12,.02,.022),(0,-.185,z-.03),a_glow,bev=0)
        for i in(-1,1): q.box((.035,.12,.1),(i*.15,-.01,z-.01),a_dark,bev=0)
        if V==1: q.cyl(.01,.006,.22,(.15,-.05,z+.16),a_dark,bev=0,seg=5)
    if R3:
        z=1.7; d=P(); d.sph((.108,.125,.13),(0,.01,z),sk,seg=20); d.box((.17,.15,.1),(0,.045,z-.08),sk,bev=.035,seg=3,taper=(1.1,1)); d.sph((.028,.035,.03),(0,.138,z-.015),sk,seg=10); h.merge(blob(d,sk,.012,2)); h.box((.186,.15,.075),(0,.047,z-.098),stub,bev=.03,seg=3)
        for i in(-1,1): q.sph((.022,.035,.045),(i*.115,-.0,z-.01),sk,seg=8)
        q.box((.2,.03,.05),(0,.13,z+.022),glass,bev=0,taper=(1,.9)); [q.box((.012,.13,.014),(i*.112,.07,z+.03),black,bev=0) for i in(-1,1)]; q.box((.1,.02,.014),(0,.13,z-.075),black,bev=0)
        d=P(); X=M((.012,-.005,z+.085),(-6,20,0)); d.X=X; d.cyl(.128,.126,.05,(0,0,0),h_beret,bev=.012,seg=24); d.sph((.185,.18,.062),(.045,-.01,.052),h_beret,seg=26); d.sph((.075,.12,.055),(.185,-.01,.015),h_beret,seg=16); h.merge(blob(d,h_beret,.014,3,disp=(9,.01)))
        q.X=X; q.cyl(.13,.13,.022,(0,0,-.02),black,bev=0,seg=16); q.cyl(.034,.034,.016,(-.075,.112,.05),brass,rot=(-70,0,-32),bev=0,seg=10); q.box((.016,.004,.05),(-.02,-.135,-.035),black,bev=0,rot=(0,-14,0)); q.X=Matrix.Identity(4)
        c0,c1,c2,c3=[Vector((-.045,.13,z-.072)).lerp(Vector((-.24,.29,z-.045)),t) for t in(0,.74,.94,1)]; rt=tuple(math.degrees(v) for v in (c3-c0).to_track_quat('Z','Y').to_euler())
        for u,v,mt,rr in((c0,c1,cigar,.021),(c1,c2,ash,.0205),(c2,c3,ember2,.022)): q.cyl(rr,rr,(v-u).length,tuple((u+v)/2),mt,rot=rt,bev=0,seg=8)
    return G,D,W
def lamp(n,c,k=1.2):
    x=bpy.data.materials[n]; x.use_nodes=True; N=x.node_tree.nodes; N.clear(); o=N.new('ShaderNodeOutputMaterial'); e=N.new('ShaderNodeEmission'); e.inputs[0].default_value=(*c,1); e.inputs[1].default_value=k; x.node_tree.links.new(e.outputs[0],o.inputs[0])
BIG={1:1.0,2:1.06,3:1.3}
if __name__=='__main__':      # ranks.py sheet RANK OUT : from behind and from the front
    light(); q=P(); q.box((40,40,.1),(0,0,-.05),mat('fl','#a3a8ad',.9,fog=False),bev=0); q.obj('f'); [lamp(n,c) for n,c in(('hot',(1,.55,.12)),('hotblue',(1.,.62,.12)),('ember',(1,.6,.1)),('ember2',(1,.35,.08)))]
    d=int(sys.argv[2]); V=int(sys.argv[4]) if len(sys.argv)>4 else 0
    for i,rz in enumerate((0,160)):
        p=P(); a,b,c=man(d,'blaster',V)
        for D_ in(a,b,{0:c}): [p.merge(x) for x in D_.values()]
        o=p.obj('s',((i-.5)*1.3,0,0),(0,0,rz)); o.scale=(BIG[d],)*3
    cam((.05,-6.6,3.0),(.05,.0,1.17),24.5); render(sys.argv[3],720,820,28,.4)
