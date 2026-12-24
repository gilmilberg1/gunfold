"""The grown-up daylight look: soldiers, beasts, a steel bridge. Two strengths share every model:
STYLE=a keeps clean shapes and fuller colour, STYLE=b goes towards the real thing (true proportions, wear, dust)."""
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import gmesh
from gmesh import *
ST=os.environ.get('STYLE','b'); A=ST=='a'
reset(); kit.FOG.clear()
def m(n,a,b,ra=.6,rb=None,na=0,nb=.5,dirt='#2a2520',scale=9,**k):
    """one material, clean or worn"""
    c=a if A else b; w=na if A else nb
    return mat(n,c,ra if A else (rb or ra),noise=(scale,w,dirt) if w else None,fog=False,**k)
CAMD=Vector((0,-math.cos(math.radians(24)),math.sin(math.radians(24))))     # towards the camera, seen from the road
# --- squad
cloth=m('cloth','#2c4668','#36424a',.85,na=.1,nb=.35,dirt='#22282c'); vest=m('vest','#1d2a3e','#2b3136',.8,nb=.45,dirt='#4d4a40'); plate=m('plate','#93a1ae','#8b9088',.45,.6,na=.12,nb=.55,dirt='#4c4a42'); strap=m('strap','#111a28','#1c1f20',.8,nb=.3); skin=m('skin','#c98d68','#b07c5c',.6,nb=.2,dirt='#6a4632')
helm=m('helm','#5b7a9c','#7a7f6e',.35,.55,na=.06,nb=.6,dirt='#5b584c'); boot=m('boot','#1b1d22','#2a241e',.7,nb=.4); accent=m('accent','#ffb000','#d8921e',.5,nb=.3); lensm=m('lens','#0c1218','#0c1012',.12,nb=0,coat=1); pack=m('pack','#23364f','#4a4d40',.85,na=.1,nb=.5,dirt='#2c2d25')
gunm=m('gunm','#3a434e','#33363a',.38,.45,metal=.5,nb=.3,dirt='#4a4a48'); gunl=m('gunl','#8a99a8','#74756f',.45,metal=.3,nb=.4); wood_=m('stock','#2e3b4c','#3b3a33',.6,nb=.3)
hot=bpy.data.materials.new('hot'); paint=m('paint','#f2f2ee','#e4e2da',.5,nb=.25)
def rifle(g,x,y,z,kind='blaster',s=1.0):
    """y is the middle of the receiver"""
    B=lambda sz,l,mt,bev=.008,rot=(0,0,0),**k: g.box(tuple(q*s for q in sz),(x+l[0]*s,y+l[1]*s,z+l[2]*s),mt,rot=rot,bev=bev*s,seg=2,**k)
    Y=lambda r,h,l,mt,seg=12: g.cyl(r*s,r*s,h*s,(x+l[0]*s,y+l[1]*s,z+l[2]*s),mt,rot=(90,0,0),bev=0,seg=seg)
    if kind=='blaster':
        B((.05,.34,.085),(0,0,0),gunm); B((.056,.26,.05),(0,.27,.01),gunl); Y(.013,.3,(0,.52,.012),gunm); Y(.021,.12,(0,.68,.012),gunm); B((.036,.07,.17),(0,.07,-.11),gunm,rot=(-12,0,0)); B((.036,.05,.1),(0,-.1,-.08),gunm,rot=(18,0,0)); B((.042,.2,.1),(0,-.26,-.02),wood_); B((.04,.13,.05),(0,.03,.075),gunm); Y(.024,.1,(0,.03,.1),lensm)
    elif kind=='rapid':
        B((.09,.4,.13),(0,0,0),gunm); B((.1,.2,.06),(0,.05,.07),accent); Y(.1,.13,(0,-.02,-.13),gunl,18); B((.05,.22,.12),(0,-.3,-.02),wood_); Y(.062,.05,(0,.24,.0),gunl,16); Y(.062,.04,(0,.6,.0),gunl,16)
        for i in range(5): a=i*1.257; Y(.017,.52,(.038*math.cos(a),.46,.038*math.sin(a)),gunm,8)
        B((.04,.06,.1),(0,-.14,-.1),gunm)
    elif kind=='scatter':
        B((.13,.4,.1),(0,0,0),gunm); B((.14,.16,.06),(0,.16,-.05),wood_); B((.05,.26,.11),(0,-.3,-.03),wood_); B((.04,.06,.1),(0,-.14,-.1),gunm); B((.12,.1,.02),(0,.02,.06),accent)
        for i in(-1,0,1): Y(.027,.5,(i*.047,.42,.012),gunl if i else gunm,12); Y(.034,.05,(i*.047,.66,.012),gunm,12)
    else:
        Y(.075,.8,(0,.2,.0),gunl,18); Y(.095,.12,(0,.6,.0),gunm,18); Y(.09,.1,(0,-.2,.0),gunm,18); B((.05,.3,.08),(0,.1,.09),accent); Y(.12,.17,(0,.08,-.1),gunm,18); B((.05,.07,.12),(0,-.12,-.13),gunm); B((.06,.2,.12),(0,-.32,-.02),wood_); Y(.06,.03,(0,.655,.0),hot,16)
def soldier(gun='blaster',lod=0):
    """body parts: 0 torso, 1/3 thighs, 2/4 shins, 5 head, 6 arms and weapon. Hips .92, knees .5"""
    G={k:P() for k in range(7)}; w=1.16 if A else 1.0; h=1.24 if A else 1.0; p=G[0]
    for sx,a,b in((-1,1,2),(1,3,4)):
        t,s=G[a],G[b]; x=sx*.115*w
        t.tube([(x*.85,0,.95),(x,.02,.74),(x*1.02,.03,.5)],[.112*w,.1*w,.075*w],cloth); t.box((.09*w,.15,.17),(x+sx*.09*w,0,.72),pack if not A else vest,bev=.02,seg=2); t.box((.13*w,.06,.13),(x*1.02,.095,.5),plate,bev=.03,seg=3)
        s.tube([(x*1.02,.03,.5),(x*1.03,-.015,.32),(x*1.05,0,.12)],[.076*w,.074*w,.055*w],cloth); s.cyl(.068*w,.07*w,.2,(x*1.05,-.005,.2),boot,bev=.01,seg=16); s.box((.115*w,.3,.11),(x*1.05,.055,.06),boot,bev=.035,seg=3,taper=(.85,.8),shift=(0,-.03)); s.box((.125*w,.31,.03),(x*1.05,.055,.015),strap,bev=0)
    p.sph((.175*w,.125,.13),(0,0,.96),cloth); p.cyl(.18*w,.175*w,.06,(0,0,1.03),strap,bev=.01); b=P(); b.sph((.2*w,.13,.25),(0,0,1.24),cloth); b.sph((.24*w,.12,.1),(0,-.01,1.4),cloth); p.merge(blob(b,cloth,.022,4))
    p.box((.37*w,.29,.38),(0,0,1.24),vest,bev=.07,seg=4,taper=(.9,.9)); p.box((.29*w,.05,.27),(0,.15,1.25),plate,bev=.03,seg=3)
    for i in(-1,0,1): p.box((.085*w,.07,.13),(i*.1*w,.17,1.07),pack,bev=.015,seg=2)
    for sx in(-1,1): p.box((.06,.17,.14),(sx*.2*w,-.02,1.0),pack if not A else vest,bev=.02,seg=2); p.box((.055,.3,.035),(sx*.13*w,-.01,1.45),strap,bev=0,rot=(0,sx*8,0))
    # what the player looks at all the time: the pack
    p.box((.3*w,.17,.36),(0,-.235,1.25),pack,bev=.05,seg=4,taper=(.88,.85)); p.box((.23*w,.07,.17),(0,-.34,1.17),pack,bev=.03,seg=3); p.cyl(.06,.06,.32*w,(0,-.245,1.485),vest if A else cloth,rot=(0,90,0),bev=.012,seg=16)
    for sx in(-1,1): p.box((.035,.19,.37),(sx*.085*w,-.235,1.25),strap,bev=0); p.box((.075,.12,.2),(sx*.185*w,-.23,1.18),pack,bev=.025,seg=3)
    if lod==0: p.box((.11*w,.012,.06),(0,-.38,1.2),accent,bev=0)
    p.tube([(-.12,-.26,1.42),(-.13,-.28,1.72),(-.14,-.31,1.98)],[.008,.006,.004],strap,k=5,sub=2)
    g=G[6]; gz=1.37; gx=.27*w
    g.tube([(.215*w,0,1.41),(.36*w,.02,1.2),(.28*w,.24,1.26)],[.075*w,.06*w,.05*w],cloth); g.tube([(-.215*w,0,1.41),(-.2*w,.28,1.2),(.2*w,.56,1.32)],[.075*w,.06*w,.05*w],cloth)
    for sx in(-1,1): g.dome((.095*w,.1,.09),(sx*.235*w,0,1.41),plate,rot=(0,sx*25,0),cut=-.2,thick=.1,seg=18); g.box((.012,.07,.05),(sx*.335*w,0,1.38),accent,rot=(0,-sx*18,0),bev=0)
    g.box((.075,.09,.075),(.27*w,.27,1.27),strap,bev=.025,seg=2); g.box((.07,.1,.07),(.23*w,.58,1.33),strap,bev=.025,seg=2); rifle(g,gx,.36,gz,gun,1.0 if not A else 1.12)
    e=G[5]; z=1.665+(.05 if A else 0); H=lambda x,y,zz: (x*h,y*h,z+zz*h)
    e.cyl(.06,.065,.12,(0,0,1.53),skin,bev=0,seg=14); e.sph((.1*h,.115*h,.13*h),H(0,.0,.0),skin); e.box((.17*h,.07*h,.07*h),H(0,.1,-.07),strap,bev=.02,seg=2)
    d=P(); d.sph((.136*h,.16*h,.125*h),H(0,-.01,.045),helm,seg=28); d.box((.27*h,.2*h,.1*h),H(0,-.06,-.02),helm,bev=.04,seg=3,taper=(.96,.9)); d.box((.11*h,.24*h,.05*h),H(0,-.02,.15),helm,bev=.02,seg=2); e.merge(blob(d,helm,.013,3))
    for sx in(-1,1): e.cyl(.05*h,.05*h,.045*h,H(sx*.137,-.005,-.035),strap,rot=(0,90,0),bev=.008,seg=14)
    e.box((.17*h,.045*h,.06*h),H(0,.12,.01),lensm,bev=.015,seg=2)
    D={5:P(),0:P(),6:P()}; q=D[5]           # small hard details that are never simplified away
    for sx in(-1,1): q.box((.03*h,.2*h,.04*h),H(sx*.142,-.02,.035),strap,bev=0); q.box((.02*h,.03*h,.11*h),H(sx*.12,-.13,-.03),strap,bev=0,rot=(0,sx*10,0))
    q.box((.25*h,.024,.036*h),H(0,-.163,.012),strap,bev=0); q.box((.1*h,.05*h,.06*h),H(0,-.175,-.01),vest,bev=0); q.box((.05*h,.15*h,.016*h),H(0,.02,.178),paint,bev=0); q.box((.05*h,.1*h,.016*h),H(0,-.115,.143),paint,bev=0,rot=(38,0,0)); q.box((.035*h,.05*h,.03*h),H(.09,-.02,.14),strap,bev=0)
    q=D[0]                                   # the team's mark: two stacked chevrons on the pack
    for zz in(0,.075):
        for sx in(-1,1): q.box((.085*w,.014,.035),(sx*.033*w,-.383,1.17+zz),paint,bev=0,rot=(0,sx*32,0))
    for sx in(-1,1): q.box((.05,.16,.012),(sx*.235*w,.0,1.51),paint if sx<0 else strap,bev=0,rot=(0,sx*25,0))
    q=D[6]; k_=1.12 if A else 1.0; q.box((.03*k_,.2*k_,.02*k_),(gx,.36+.27*k_,gz+.05*k_),gunl,bev=0); q.box((.036*k_,.03,.036*k_),(gx,.36+.72*k_,gz+.01),paint if gun!='blaster' else gunl,bev=0)
    return G,D
# --- beasts
hide=m('hide','#8a2a2c','#59342e',.5,.6,na=.35,nb=.7,dirt='#241416',scale=6); belly=m('belly','#b8543c','#7a5145',.6,.7,na=.3,nb=.6,dirt='#3a2020',scale=6); bone=m('bone','#e8d6b4','#b3a182',.45,.6,na=.2,nb=.6,dirt='#5a4a38'); hide2=m('hide2','#3d3f55','#33333a',.55,.65,na=.3,nb=.7,dirt='#16161c',scale=6); belly2=m('belly2','#6a5a78','#4e4a50',.6,na=.3,nb=.6,scale=6); maw=m('maw','#2b0c10','#1e0b0d',.5,nb=0); ember=bpy.data.materials.new('ember')
def beast(kind=0,big=False):
    """parts: 0 body and head, 1/2 legs, 3/4 arms. Faces the squad. Hips .66, shoulders 1.15"""
    H_,B_=(hide,belly) if kind!=1 else (hide2,belly2); G={k:P() for k in range(5)}; p=G[0]; t=1.25 if kind==1 else 1.0; b=P()
    b.sph((.33*t,.27,.3),(0,-.06,1.0),H_); b.sph((.3*t,.24,.24),(0,.1,1.17),H_); b.sph((.2*t,.17,.2),(0,.04,.7),H_); b.tube([(0,-.05,1.2),(0,-.3,1.22)],[.17,.14],H_)
    for sx in(-1,1): b.sph((.16*t,.15,.15),(sx*.3*t,-.02,1.17),H_)
    b.sph((.17,.2,.15),(0,-.4,1.24),H_); b.tube([(-.15,-.5,1.33),(0,-.56,1.31),(.15,-.5,1.33)],[.045,.055,.045],H_); p.merge(blob(b,H_,.026,5))
    c=P(); c.sph((.22*t,.12,.24),(0,-.26,.96),B_); p.merge(c)
    p.sph((.13,.15,.085),(0,-.47,1.13),maw,seg=18); j=P(); j.tube([(-.13,-.36,1.08),(-.11,-.56,1.04),(0,-.62,1.03),(.11,-.56,1.04),(.13,-.36,1.08)],[.04,.045,.05,.045,.04],H_); p.merge(j)
    for i in range(6): x=(i-2.5)*.042; p.cyl(.022,.002,.1,(x,-.585+abs(x)*.5,1.17),bone,rot=(180,0,0),bev=0,seg=6); p.cyl(.022,.002,.1,(x,-.6+abs(x)*.5,1.105),bone,bev=0,seg=6)
    for sx in(-1,1): p.box((.1,.04,.05),(sx*.082,-.565,1.28),ember,rot=(0,sx*22,0),bev=0)
    for i in range(4): p.cyl(.07-.007*i,.004,.3-.03*i,(0,.12+.09*i-(.06 if i==0 else 0),1.42-.08*i-.05*i*i*.4),bone,rot=(-18-20*i,0,0),bev=0,seg=8)
    for sx in(-1,1):
        p.cyl(.075,.004,.34,(sx*.34*t,.02,1.4),bone,rot=(-10,sx*28,0),bev=0,seg=8); p.cyl(.06,.004,.24,(sx*.44*t,.02,1.29),bone,rot=(-10,sx*52,0),bev=0,seg=8)
        if kind!=0: p.tube([(sx*.12,-.36,1.36),(sx*.26,-.36,1.5),(sx*.25,-.5,1.64)],[.07,.055,.014],bone,k=8)
        L=G[1 if sx<0 else 2]; b=P(); b.tube([(sx*.16*t,.02,.72),(sx*.23*t,-.12,.42),(sx*.21*t,.06,.2),(sx*.22*t,-.04,.06)],[.125*t,.09*t,.055*t,.06*t],H_); L.merge(blob(b,H_,.024,3))
        for i in(-1,0,1): L.cyl(.026,.004,.13,(sx*.22*t+i*.05,-.14,.035),bone,rot=(98,0,i*14),bev=0,seg=6)
        K=G[3 if sx<0 else 4]; r=.0 if sx<0 else .3; b=P(); b.tube([(sx*.33*t,-.02,1.17),(sx*.56*t,-.06,.92+r*.6),(sx*.52*t,-.4,.72+r*1.5)],[.11*t,.085*t,.075*t],H_); b.sph((.1*t,.1,.09),(sx*.52*t,-.43,.7+r*1.5),H_); K.merge(blob(b,H_,.024,3))
        for i in(-1,0,1): K.cyl(.034,.003,.24,(sx*.52*t+i*.058,-.55,.665+r*1.62),bone,rot=(112-r*110,0,i*10),bev=0,seg=6)
    return G
# --- light: a real sun and sky, the same for everything
def light(foe=False):
    sky([(-1,'#8a8f92'),(0,'#cfdbe4'),(1,'#4f86c0')],1.0,[(-1,'#8f867a'),(-.05,'#a39a8c'),(.05,'#d5dfe8'),(1,'#7fa8d8')],.85 if A else .72); sun((48,0,-36+(180 if foe else 0)),4.4 if A else 4.2,'#ffeccf',1.2)
def bake(o,spp=48,floor=True):
    """the whole of the light, written into the corners of the mesh"""
    s=bpy.context.scene; s.render.engine='CYCLES'; s.cycles.device='CPU'; s.cycles.samples=spp; s.cycles.max_bounces=4; me=o.data
    if 'c' not in me.color_attributes: me.color_attributes.new('c','FLOAT_COLOR','CORNER')
    me.color_attributes.active_color=me.color_attributes['c']; bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active=o; s.render.bake.target='VERTEX_COLORS'; bpy.ops.object.bake(type='COMBINED')
    a=np.empty(len(me.loops)*4,np.float32); me.color_attributes['c'].data.foreach_get('color',a); return a.reshape(-1,4)[:,:3]
