"""Three designs for the squad, on one believable body. DESIGN = strike | armour | ranger, V = 0..2 changes the gear.
Heights in metres: ankle .1, knee .5, hip .93, shoulder 1.45, crown 1.82. Everyone faces +Y, away from the player."""
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from grit import *
def mm(n,c,r=.6,na=.25,dirt='#2a2723',scale=8,**k): return mat('F'+n,c,r,noise=(scale,na,dirt),fog=False,bump=(55,.35,.006) if r>.7 else (25,.12,.004),**k)
def cloth_(b,m_,v=.018,a=.02,f=7): return blob(b,m_,v,2,disp=(f,a))      # folds, so sleeves and trousers hang like cloth
skin2=mm('skin','#c98f6b',.55,.1,'#8a553c'); black=mm('black','#23262b',.7,.2); boot2=mm('boot2','#3a2f27',.65,.4,'#6d6252'); sole=mm('sole','#17171a',.8,0); steelg=mm('steelg','#4b525b',.4,.3,'#1d2024',metal=.45); steell=mm('steell','#8f99a4',.38,.25,'#3c4248',metal=.4); glove=mm('glove','#2e3138',.7,.2); glass=mm('glass','#0f1a24',.1,0,coat=1)
# strike team
s_top=mm('s_top','#3f6187',.8,.25,'#26364a'); s_leg=mm('s_leg','#7487a0',.85,.3,'#36404f'); s_vest=mm('s_vest','#2b3442',.75,.3,'#4c5566'); s_helm=mm('s_helm','#4a6b91',.45,.3,'#2d3f56'); s_pack=mm('s_pack','#55647c',.85,.3,'#22293a'); s_plate=mm('s_plate','#8b97a6',.45,.35,'#5f676f')
# heavy armour
a_suit=mm('a_suit','#2c3138',.75,.25,'#14171b'); a_shell=mm('a_shell','#7e97a3',.4,.35,'#3f4d55',coat=.25); a_dark=mm('a_dark','#39424d',.4,.3,'#22262b',metal=.3); a_glow=bpy.data.materials.new('hotblue')
# rangers
r_shirt=mm('r_shirt','#c9b48d',.85,.35,'#7c6a4a'); r_leg=mm('r_leg','#6b6249',.88,.35,'#3d3726'); r_leather=mm('r_leather','#7a4a2a',.6,.4,'#3a2214'); r_hat=mm('r_hat','#a5885a',.85,.35,'#5c4727'); r_scarf=mm('r_scarf','#1fa3a0',.85,.2,'#0f5c63'); r_roll=mm('r_roll','#8c9a6a',.9,.3,'#4d573a')
def gun2(g,x,y,z,kind,s=1.18):
    """bigger than life by a fifth, so the hands have something to hold and the player something to see"""
    B=lambda sz,l,m_,rot=(0,0,0):g.box(tuple(q*s for q in sz),(x+l[0]*s,y+l[1]*s,z+l[2]*s),m_,rot=rot,bev=0)
    Y=lambda r,h,l,m_,seg=8:g.cyl(r*s,r*s,h*s,(x+l[0]*s,y+l[1]*s,z+l[2]*s),m_,rot=(90,0,0),bev=0,seg=seg)
    if kind=='blaster': B((.055,.36,.1),(0,0,0),steelg); B((.06,.27,.065),(0,.29,.0),steell); Y(.017,.26,(0,.54,.01),steelg); Y(.027,.09,(0,.69,.01),black); B((.04,.08,.18),(0,.08,-.13),black,(-12,0,0)); B((.045,.06,.11),(0,-.1,-.09),black,(18,0,0)); B((.05,.24,.1),(0,-.28,-.02),black); B((.05,.15,.05),(0,.02,.085),black)
    elif kind=='rapid':
        B((.1,.42,.14),(0,0,0),steelg); B((.11,.2,.05),(0,.05,.09),paint); Y(.11,.14,(0,-.02,-.14),steell,12); B((.06,.24,.12),(0,-.3,-.02),black); Y(.07,.05,(0,.25,0),steell,10); Y(.07,.05,(0,.62,0),steell,10); B((.045,.07,.11),(0,-.14,-.11),black)
        for i in range(4): a=i*1.571+.785; Y(.021,.5,(.04*math.cos(a),.46,.04*math.sin(a)),steelg,6)
    elif kind=='scatter':
        B((.14,.42,.11),(0,0,0),steelg); B((.15,.18,.07),(0,.17,-.05),r_leather); B((.06,.28,.11),(0,-.3,-.03),r_leather); B((.045,.07,.11),(0,-.14,-.11),black)
        for i in(-1,0,1): Y(.031,.5,(i*.052,.43,.012),steell if i else steelg)
    else: Y(.085,.85,(0,.2,0),steell,12); Y(.11,.13,(0,.62,0),steelg,12); Y(.1,.1,(0,-.22,0),black,12); B((.06,.3,.08),(0,.1,.1),paint); Y(.13,.18,(0,.08,-.11),steelg,12); B((.055,.08,.13),(0,-.12,-.14),black); Y(.065,.03,(0,.69,0),hot,10)
def fighter(design='strike',gun='blaster',V=0,lod=0):
    """returns (soft parts, which may be simplified; hard details, which never are). 0 torso, 1/3 thighs, 2/4 shins, 5 head, 6 arms and weapon"""
    G={k:P() for k in range(7)}; D={k:P() for k in range(7)}; AR=design=='armour'; RA=design=='ranger'; ST=design=='strike'
    top,leg=(s_top,s_leg) if ST else (a_suit,a_suit) if AR else (r_shirt,r_leg); w=1.1 if AR else 1.0
    # --- legs: strong thighs, a calf, a boot you can see
    for sx,a,b in((-1,1,2),(1,3,4)):
        x=sx*.125*w; t=P(); t.sph((.105*w,.115,.12),(x*.86,-.01,.91),leg); t.tube([(x*.88,0,.9),(x*1.03,.02,.7),(x*1.1,.02,.5)],[.104*w,(.092 if not AR else .07)*w,(.074 if not AR else .062)*w],leg); G[a].merge(cloth_(t,leg))
        t=P(); t.tube([(x*1.1,.02,.52),(x*1.13,-.025,.36),(x*1.15,-.005,.14)],[(.074 if not AR else .06)*w,(.08 if not AR else .055)*w,(.06 if not AR else .05)*w],leg); t.sph((.083*w,.085,.05),(x*1.15,-.01,.285),leg) if not AR else None; G[b].merge(cloth_(t,leg))
        q=D[b]; bx=x*1.17; bm_=boot2 if not AR else a_dark; q.cyl((.076 if not AR else .072)*w,(.096 if not AR else .06)*w,(.2 if not AR else .12),(bx,-.008,.19 if not AR else .15),bm_,bev=0,seg=9); q.cyl(.1*w,.1*w,.035,(bx,-.008,.285),sole if not RA else r_leather,bev=0,seg=9) if not AR else None; q.box((.135*w,.31,.12),(bx,.05,.085),bm_,bev=0,taper=(.8,.62),shift=(0,-.05)); q.box((.15*w,.34,.04),(bx,.05,.02),sole,bev=0)
        q=D[a]
        if ST: q.box((.13,.06,.14),(x*1.1,.09,.5),s_plate,bev=0,taper=(.85,1)); q.box((.05,.15,.2),(x+sx*.115,-.01,.74),s_vest,bev=0); q.box((.02,.27,.045),(x*1.0+sx*.0,.0,.8),black,bev=0) if 0 else None
        if AR: G[a].cyl(.1*w,.124*w,.25,(x*1.03,.005,.725),a_shell,rot=(0,0,22.5),bev=.014,seg=8); D[b].box((.17*w,.2,.13),(x*1.12,.035,.5),a_dark,bev=0,taper=(.9,.8)); G[b].cyl(.08*w,.106*w,.27,(x*1.14,-.012,.32),a_shell,rot=(0,0,22.5),bev=.012,seg=8); D[b].box((.045,.02,.17),(x*1.14,-.1,.33),a_dark,bev=0)
        if RA: q.box((.06,.14,.17),(x+sx*.12,.02,.74),r_leather,bev=0)
    # --- trunk: hips, a waist, a chest that widens to the shoulders
    p=G[0]; b=P(); b.sph((.155*w,.115,.11),(0,0,.97),leg); p.merge(cloth_(b,leg)); b=P(); b.sph((.148*w,.11,.13),(0,0,1.08),top); b.sph((.215*w,.14,.19),(0,0,1.28),top); b.sph((.265*w,.12,.09),(0,-.01,1.41),top); b.tube([(-.13,-.01,1.44),(0,-.01,1.5),(.13,-.01,1.44)],[.06,.075,.06],top); p.merge(cloth_(b,top,a=.022)); q=D[0]
    q.box((.33*w,.25,.055),(0,0,1.02),black if not RA else r_leather,bev=0)
    if ST:
        p.box((.37,.32,.31),(0,.005,1.27),s_vest,bev=.045,seg=3,taper=(1.12,.93)); q.box((.26,.03,.1),(0,.165,1.2),s_pack,bev=0); 
        for i in(-1,1): q.box((.055,.29,.05),(i*.13,-.005,1.44),s_vest,bev=0,rot=(0,i*14,0)); q.box((.09,.08,.13),(i*.13,-.13,1.03),s_vest,bev=0)
        if V==0:   # pack
            p.box((.28,.16,.34),(0,-.22,1.27),s_pack,bev=.045,seg=3,taper=(.86,.85)); q.box((.2,.06,.14),(0,-.32,1.19),s_pack,bev=0,taper=(.9,.7)); q.cyl(.055,.055,.3,(0,-.23,1.475),s_leg,rot=(0,90,0),bev=0,seg=9)
        elif V==1: # radio
            p.box((.24,.14,.27),(0,-.21,1.29),s_pack,bev=.035,seg=2); q.box((.08,.06,.2),(.08,-.3,1.3),black,bev=0); q.cyl(.008,.005,.5,(.1,-.28,1.68),black,rot=(6,0,0),bev=0,seg=4); q.box((.09,.09,.2),(-.17,-.17,1.2),s_vest,bev=0)
        else:      # light: hydration pack with a coiled rope
            p.box((.2,.11,.35),(0,-.19,1.27),s_leg,bev=.035,seg=2); q.box((.13,.05,.17),(0,-.265,1.22),s_vest,bev=0,taper=(.9,.7)); q.box((.2,.02,.03),(0,-.25,1.37),black,bev=0)
    if AR:
        p.box((.44,.32,.34),(0,.0,1.28),a_shell,bev=.035,seg=2,taper=(1.16,.9)); q.box((.05,.012,.2),(0,.163,1.33),a_dark,bev=0); q.box((.46,.02,.025),(0,-.02,1.2),a_dark,bev=0); q.box((.3,.05,.12),(0,.16,1.24),a_dark,bev=0); p.box((.3,.24,.14),(0,0,1.06),a_dark,bev=.04,seg=2)
        p.box((.32,.17,.36),(0,-.22,1.31),a_dark,bev=.05,seg=3,taper=(.8,.8))
        for i in(-1,1): p.box((.12,.11,.32),(i*.115,-.3,1.3),a_shell,bev=.025,seg=2,taper=(.8,.8)); q.box((.075,.02,.03),(i*.115,-.362,1.38),a_dark,bev=0); q.box((.075,.02,.03),(i*.115,-.362,1.32),a_dark,bev=0); q.cyl(.045,.045,.03,(i*.11,-.3,1.135),a_glow,bev=0,seg=10)
        q.box((.05,.03,.2),(0,-.325,1.33),a_glow if V!=1 else paint,bev=0)
        if V==2: q.box((.1,.1,.12),(-.15,-.24,1.53),a_dark,bev=0); q.cyl(.03,.03,.05,(-.15,-.17,1.54),a_glow,rot=(90,0,0),bev=0,seg=8)
    if RA:
        b=P(); b.box((.36,.27,.3),(0,0,1.27),r_leather,bev=.08,seg=3,taper=(1.05,.92)) if V==1 else None
        if V==1: p.merge(b)
        for i in(-1,1): q.box((.05,.28,.05),(i*.12,0,1.43),r_leather,bev=0,rot=(0,i*12,0)); q.box((.05,.02,.32),(i*.12,.135,1.27),r_leather,bev=0)
        p.box((.27,.17,.3),(0,-.215,1.24),r_leather,bev=.055,seg=3,taper=(.86,.82)); q.box((.21,.035,.16),(0,-.305,1.27),r_hat,bev=0,rot=(8,0,0)); q.cyl(.07,.07,.4,(0,-.23,1.44),r_roll if V!=2 else r_scarf,rot=(0,90,0),bev=0,seg=10)
        for i in(-1,1): q.cyl(.074,.074,.03,(i*.11,-.23,1.44),r_leather,rot=(0,90,0),bev=0,seg=10)
        if V==0: q.cyl(.045,.045,.14,(-.18,-.2,1.13),steell,bev=0,seg=8)
        s=P(); s.tor(.1,.04,(0,.01,1.485),r_scarf,n=18,k=8,rot=(12,6,0)); s.tor(.095,.036,(0,-.005,1.525),r_scarf,n=18,k=8,rot=(-10,-7,0)); s.tube([(.05,.1,1.49),(.03,.16,1.42),(.02,.165,1.34)],[.05,.055,.02],r_scarf,k=7,flat=.5); s.tube([(.06,-.1,1.5),(.1,-.2,1.43),(.13,-.33,1.32)],[.045,.055,.03],r_scarf,k=7,flat=.45); p.merge(cloth_(s,r_scarf,.015,.016,14))
    # --- arms: both hands on the weapon, right elbow out, left arm reaching along the barrel
    g=G[6]; sleeve=top; fore=top if not RA else skin2; gx,gy,gz=.17,.36,1.33; b=P()
    b.sph((.078*w,.085,.085),(.25*w,-.01,1.4),sleeve); b.tube([(.255*w,-.01,1.4),(.345*w,-.02,1.26),(.365*w,.03,1.16)],[.068*w,.058*w,.046*w],sleeve); g.merge(cloth_(b,sleeve,.016,.02,9))
    b=P(); b.sph((.078*w,.085,.085),(-.245*w,.03,1.4),sleeve); b.tube([(-.25*w,.03,1.4),(-.27*w,.17,1.27),(-.2*w,.33,1.19)],[.068*w,.058*w,.046*w],sleeve); g.merge(cloth_(b,sleeve,.016,.02,9))
    b=P(); b.tube([(.365*w,.03,1.16),(.3,.14,1.19),(gx+.015,.25,1.24)],[.058*w,.052*w,.042*w],fore); b.tube([(-.2*w,.33,1.19),(-.03,.5,1.24),(gx-.03,.64,1.29)],[.058*w,.052*w,.042*w],fore); g.merge(cloth_(b,fore,.016,.014 if not RA else .003,9)); q=D[6]
    for h in((gx+.005,.26,1.245),(gx-.01,.665,1.3)): q.sph((.055,.062,.05),h,glove if not RA else r_leather,seg=7)
    if RA: q.tor(.05,.016,(.345,.06,1.168),r_shirt,n=9,k=4,rot=(70,40,0)); q.tor(.05,.016,(-.16,.37,1.2),r_shirt,n=9,k=4,rot=(75,45,0))
    if ST:
        for i,yy in((1,-.01),(-1,.03)): q.box((.035,.17,.15),(i*.325,yy,1.375),s_vest,bev=0,rot=(0,-i*14,0),taper=(.8,.72)); q.box((.012,.11,.028),(i*.341,yy,1.385),paint,bev=0,rot=(0,-i*14,0))
    if AR:
        for i,yy in((1,-.01),(-1,.03)): g.box((.2,.26,.13),(i*.325,yy,1.42),a_shell,rot=(0,i*24,0),bev=.03,seg=2,taper=(.72,.8)); g.box((.17,.23,.1),(i*.35,yy,1.32),a_shell,rot=(0,i*10,0),bev=.02,seg=2)
        g.box((.13,.2,.13),(.33,.09,1.17),a_shell,bev=.018,seg=2,rot=(0,0,30)); g.box((.13,.2,.13),(-.13,.41,1.21),a_shell,bev=.018,seg=2,rot=(0,0,-50))
    gun2(q,gx,gy,gz,gun)
    # --- neck and head
    h=G[5]; q=D[5]; z=1.665; h.cyl(.062*w,.075*w,.14,(0,-.005,1.525),skin2 if not AR else a_suit,bev=0,seg=12)
    if not AR: h.sph((.098,.115,.125),(0,.012,z),skin2,seg=20); h.sph((.03,.03,.025),(0,.13,z-.02),skin2,seg=8)
    if ST:
        d=P(); d.dome((.138,.162,.145),(0,-.002,z+.02),s_helm,cut=-.05,thick=.08,seg=26); d.sph((.13,.07,.08),(0,-.095,z-.015),s_helm,seg=16); h.merge(blob(d,s_helm,.013,2)); q.box((.2,.07,.02),(0,.155,z+.045),s_helm,bev=0,rot=(-14,0,0))
        q.box((.3,.02,.045),(0,-.166,z+.03),black,bev=0); 
        for i in(-1,1): q.box((.022,.3,.045),(i*.142,-.01,z+.03),black,bev=0); q.cyl(.05,.05,.05,(i*.128,.0,z-.045),black,rot=(0,90,0),bev=0,seg=8); q.box((.016,.02,.12),(i*.085,-.115,z-.09),black,bev=0,rot=(0,i*14,0))
        q.box((.19,.05,.07),(0,.115,z+.005),glass,bev=0,taper=(1,.8)); q.box((.21,.03,.018),(0,.12,z-.036),black,bev=0); q.box((.215,.035,.03),(0,.1,z-.105),black,bev=0,taper=(.6,1)) if V==1 else None
        if V==0: q.box((.055,.2,.014),(0,-.03,z+.165),paint,bev=0,rot=(8,0,0))
        elif V==1: q.box((.12,.06,.07),(0,-.165,z+.09),s_vest,bev=0,rot=(-24,0,0)); q.box((.09,.05,.1),(0,.15,z+.12),black,bev=0); q.box((.06,.012,.05),(0,-.2,z+.1),paint,bev=0,rot=(-24,0,0))
        else: q.box((.3,.05,.03),(0,-.02,z+.13),black,bev=0); q.box((.055,.2,.014),(0,-.03,z+.165),paint,bev=0,rot=(8,0,0))
    if AR:
        d=P(); d.sph((.135,.155,.14),(0,0,z+.015),a_shell,seg=24); d.box((.25,.24,.1),(0,-.01,z-.05),a_shell,bev=.03,seg=2,taper=(1,.95)); d.box((.17,.1,.12),(0,.115,z-.07),a_shell,bev=.025,seg=2,taper=(1.2,1)); h.merge(blob(d,a_shell,.014,3)); h.box((.235,.09,.06),(0,.125,z+.025),glass,bev=.014,seg=2); q.box((.05,.27,.04),(0,-.03,z+.15),paint,bev=0,taper=(.6,.8)); q.box((.2,.05,.06),(0,-.155,z-.03),a_dark,bev=0); q.box((.12,.02,.022),(0,-.185,z-.03),a_glow,bev=0)
        for i in(-1,1): q.box((.035,.12,.1),(i*.15,-.01,z-.01),a_dark,bev=0)
        if V==1: q.cyl(.01,.006,.22,(.15,-.05,z+.16),a_dark,bev=0,seg=5)
    if RA:
        q.box((.17,.04,.045),(0,.115,z+.012),glass,bev=0); h.sph((.082,.07,.06),(0,.055,z-.085),r_leather,seg=12)
        for i in(-1,1): q.box((.012,.12,.014),(i*.097,.05,z+.02),black,bev=0)
        if V!=2:   # field hat with a dipping brim
            h.cyl(.122,.108,.11,(0,-.005,z+.1),r_hat,bev=.03,seg=20,bs=3); b=P(); n=20
            pts=[(math.cos(i*2*math.pi/n)*.215,math.sin(i*2*math.pi/n)*.235) for i in range(n)]; b.poly(pts,.02,(0,.0,z+.05),r_hat,bev=0)
            for v_ in b.bm.verts: v_.co.z-=.055*abs(v_.co.x/.215)**2-.02*max(0,-v_.co.y/.235)
            h.merge(b); q.cyl(.126,.126,.03,(0,-.005,z+.065),r_leather if V==0 else r_scarf,bev=0,seg=14)
        else:      # hood down, cap and headset
            h.dome((.125,.14,.13),(0,0,z+.02),r_hat,cut=0,thick=.08,seg=20); q.box((.17,.13,.018),(0,.17,z+.035),r_hat,bev=0,rot=(-10,0,0)); q.box((.29,.05,.022),(0,-.01,z+.14),black,bev=0)
            for i in(-1,1): q.cyl(.048,.048,.05,(i*.115,.0,z-.01),black,rot=(0,90,0),bev=0,seg=8)
    return G,D
def lamp(n,c,k=1.2):
    x=bpy.data.materials[n]; x.use_nodes=True; N=x.node_tree.nodes; N.clear(); o=N.new('ShaderNodeOutputMaterial'); e=N.new('ShaderNodeEmission'); e.inputs[0].default_value=(*c,1); e.inputs[1].default_value=k; x.node_tree.links.new(e.outputs[0],o.inputs[0])
if __name__=='__main__':      # fighters.py sheet OUT : every design from behind and from the front
    os.environ['STYLE']='a'; light(); q=P(); q.box((40,40,.1),(0,0,-.05),mat('fl','#a3a8ad',.9,fog=False),bev=0); q.obj('f'); lamp('hot',(1,.55,.12)); lamp('hotblue',(1.,.62,.12)); lamp('ember',(1,.6,.1))
    d=sys.argv[2]; 
    for i,(rz,V) in enumerate(((0,0),(160,0))):
        p=P(); a,b=fighter(d,'blaster',V)
        for D_ in(a,b): [p.merge(x) for x in D_.values()]
        p.obj('s',((i-.5)*1.08,0,0),(0,0,rz))
    cam((.05,-6.4,2.7),(.05,.0,.93),18.6); render(sys.argv[3],720,740,28,.4)
