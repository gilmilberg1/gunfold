"""The stormy bridge at sunset: riveted steel, concrete, cracked asphalt, all lit once by a low sun from the left and kept as pictures.
usage: storm.py OUTDIR deck|bay|span|props|look   (SPP, SIZE in the environment)"""
import sys,os,struct; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from kit import *
import numpy as np
from PIL import Image
reset(); kit_fog=None
OUT,WHAT=sys.argv[1],sys.argv[2]; os.makedirs(OUT,exist_ok=True); SPP=int(os.environ.get('SPP','32')); SIZE=int(os.environ.get('SIZE','1024')); BAY=10.; SPAN=60.; EXPO=1.0; ICE=os.environ.get('WORLD')=='ice'; LAVA=os.environ.get('WORLD')=='lava'
CAMD=Vector((0,-math.cos(math.radians(22)),math.sin(math.radians(22))))
def light():
    # low, warm, from the left and ahead; the rest of the sky is cold cloud
    e,a=math.radians(27),math.radians(28); d=Vector((-math.cos(e)*math.cos(a),math.cos(e)*math.sin(a),math.sin(e)))
    l=bpy.data.lights.new('sun','SUN'); l.energy=7.5; l.color=(1,.60,.30); l.angle=math.radians(1.6); o=bpy.data.objects.new('sun',l); o.rotation_euler=d.to_track_quat('Z','Y').to_euler(); bpy.context.scene.collection.objects.link(o)
    w=bpy.data.worlds.new('w'); bpy.context.scene.world=w; w.use_nodes=True; N=w.node_tree.nodes; L=w.node_tree.links; bg=N['Background']; tc=N.new('ShaderNodeTexCoord'); s=N.new('ShaderNodeSeparateXYZ'); L.new(tc.outputs['Generated'],s.inputs[0])
    r=N.new('ShaderNodeMapRange'); r.inputs[1].default_value=-1; r.inputs[2].default_value=1; L.new(s.outputs[0],r.inputs[0]); c=N.new('ShaderNodeValToRGB'); L.new(r.outputs[0],c.inputs[0]); q=c.color_ramp.elements; q[0].color=(.95,.62,.40,1); q[1].color=(.30,.42,.55,1); q[1].position=.75; m=c.color_ramp.elements.new(.4); m.color=(.52,.52,.55,1)
    L.new(c.outputs[0],bg.inputs[0]); bg.inputs[1].default_value=1.15
_light=light
def light():
    _light()
    if LAVA:           # night: the glow of the mountain from ahead, a little cold sky from above, and fire from the river below
        o=bpy.data.objects['sun']; o.data.energy=3.4; o.data.color=(1,.42,.17); e,a=math.radians(24),math.radians(52); o.rotation_euler=Vector((-math.cos(e)*math.cos(a),math.cos(e)*math.sin(a),math.sin(e))).to_track_quat('Z','Y').to_euler(); o.data.angle=math.radians(7)
        t=bpy.context.scene.world.node_tree; N,L=t.nodes,t.links; bg=N['Background']; bg.inputs[1].default_value=.62
        for n in N:
            if n.type=='VALTORGB':
                for el,c in zip(n.color_ramp.elements,((.62,.40,.34),(.36,.38,.50),(.30,.40,.62),(.30,.40,.62))): el.color=(*c,1)
            if n.type=='SEPXYZ': xyz=n
            if n.type=='OUTPUT_WORLD': out=n
        low=N.new('ShaderNodeBackground'); low.inputs[0].default_value=(1,.27,.045,1); low.inputs[1].default_value=3.6; r=N.new('ShaderNodeMapRange'); r.inputs[1].default_value=-.02; r.inputs[2].default_value=-.25; L.new(xyz.outputs[2],r.inputs[0]); m=N.new('ShaderNodeMixShader'); L.new(r.outputs[0],m.inputs[0]); L.new(bg.outputs[0],m.inputs[1]); L.new(low.outputs[0],m.inputs[2]); L.new(m.outputs[0],out.inputs[0]); return
    if not ICE: return
    o=bpy.data.objects['sun']; o.data.energy=4.2; o.data.color=(1,.84,.68); w=bpy.context.scene.world.node_tree.nodes
    for n in w:
        if n.type=='VALTORGB':
            for e,c in zip(n.color_ramp.elements,((.95,.90,.86),(.55,.72,.95),(.42,.60,.88),(.40,.58,.86))): e.color=(*c,1)
        if n.type=='BACKGROUND': n.inputs[1].default_value=1.35
def worn(name,cols,rough=.6,metal=0,rust=0,edge=.6,ecol='#9a9d9c',streak=0,bump=.5,scale=1.0,grime=.6):
    """colour that changes from patch to patch, rust and runs of dirt, bright worn edges"""
    if ICE: rust*=.3
    m=bpy.data.materials.new(name); m.use_nodes=True; nt=m.node_tree; N=nt.nodes; L=nt.links; p=N['Principled BSDF']; g=N.new('ShaderNodeNewGeometry')
    def nz(sc,det=6,ro=.6,st=(1,1,1),off=0):
        t=N.new('ShaderNodeTexNoise'); t.inputs['Scale'].default_value=sc*scale; t.inputs['Detail'].default_value=det; t.inputs['Roughness'].default_value=ro; mp=N.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value=st; mp.inputs['Location'].default_value=(off,off*2.3,off*.7); L.new(g.outputs['Position'],mp.inputs[0]); L.new(mp.outputs[0],t.inputs['Vector']); return t.outputs[0]
    def rg(v,a,b,c=0,d=1): x=N.new('ShaderNodeMapRange'); x.interpolation_type='SMOOTHSTEP'; L.new(v,x.inputs[0]); [x.inputs[i+1].__setattr__('default_value',q) for i,q in enumerate((a,b,c,d))]; return x.outputs[0]
    def mx(a,b,f):
        x=N.new('ShaderNodeMix'); x.data_type='RGBA'
        for i,v in((0,f),(6,a),(7,b)):
            if hasattr(v,'node'): L.new(v,x.inputs[i])
            else: x.inputs[i].default_value=v if i==0 else (*C(v),1)
        return x.outputs[2]
    def mt(op,a,b): 
        x=N.new('ShaderNodeMath'); x.operation=op
        for i,v in enumerate((a,b)): (L.new(v,x.inputs[i]) if hasattr(v,'node') else x.inputs[i].__setattr__('default_value',v))
        return x.outputs[0]
    c=mx(cols[0],cols[1],rg(nz(1.1),.38,.62)); c=mx(c,'#14110e',mt('MULTIPLY',rg(nz(2.7,7,.68,off=9),.5,.68),grime))
    if streak: c=mx(c,'#1a1512',mt('MULTIPLY',rg(nz(5,4,.6,(1,1,.07),3),.5,.66),streak))
    if rust: rr=mt('MULTIPLY',rg(nz(1.9,8,.72,(1,1,.55),5),.52,.62),rust); c=mx(c,mx('#6b3417','#8c4a20',rg(nz(14,4),.4,.6)),rr)
    if edge:
        bv=N.new('ShaderNodeBevel'); bv.samples=6; bv.inputs['Radius'].default_value=.02; d=N.new('ShaderNodeVectorMath'); d.operation='DOT_PRODUCT'; L.new(bv.outputs[0],d.inputs[0]); L.new(g.outputs['Normal'],d.inputs[1]); c=mx(c,ecol,mt('MULTIPLY',rg(d.outputs['Value'],.985,.86),mt('MULTIPLY',rg(nz(7,5,.7,off=2),.36,.56),edge)))
    if ICE:             # snow lies on whatever faces up, frost clings to the rest
        c=mx(c,'#8fa3b5',mt('MULTIPLY',rg(nz(3.1,7,.7,off=21),.44,.62),.42)); q=N.new('ShaderNodeSeparateXYZ'); L.new(g.outputs['Normal'],q.inputs[0]); up_=mt('ADD',q.outputs[2],mt('MULTIPLY',nz(2.3,5,.6,off=31),.55)); c=mx(c,'#e6edf5',rg(up_,.72,.98))
    L.new(c,p.inputs['Base Color']); p.inputs['Roughness'].default_value=rough; p.inputs['Metallic'].default_value=metal; b=N.new('ShaderNodeBump'); b.inputs['Strength'].default_value=bump; b.inputs['Distance'].default_value=.015; L.new(nz(20,6,.7),b.inputs['Height']); L.new(b.outputs[0],p.inputs['Normal']); return m
snow_m=worn('snow_m',('#e9eff6','#d3deea'),.9,edge=0,grime=0,bump=.35)
steel=worn('steel',('#4a4e4f','#3b3e40'),.5,.35,rust=.55,edge=.7,ecol='#a3a29c',streak=.55); steel2=worn('steel2',('#3d4143','#303335'),.55,.35,rust=.45,streak=.5); conc=worn('conc',('#8b867c','#726d64'),.9,edge=.5,ecol='#b5afa3',streak=.75,bump=.9,grime=.75); cable=worn('cable',('#2b2d2e','#222425'),.6,.3,edge=0); bag=worn('bag',('#9a8259','#7d6845'),.95,edge=0,bump=1.,scale=2.2,grime=.5); rub=worn('rub',('#6d685f','#4b4741'),.95,edge=.3,bump=1.); rebar=worn('rebar',('#5b3520','#43281a'),.7,rust=.6,edge=0)
gate_=worn('gate_',('#3c4247','#2f3439'),.45,.4,edge=.8,ecol='#b7bcbd',grime=.3,bump=.25); slot=worn('slot',('#0b0d10','#0b0d10'),.5,edge=0,grime=0)
def flat_(n,c):
    m=bpy.data.materials.new(n); m.use_nodes=True; b=m.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value=(*C(c),1); b.inputs['Roughness'].default_value=1; b.inputs['Specular IOR Level'].default_value=0; return m
if ICE:
    ice_m=bpy.data.materials.new('ice'); ice_m.use_nodes=True; _b=ice_m.node_tree.nodes['Principled BSDF']; _b.inputs['Base Color'].default_value=(.62,.80,.93,1); _b.inputs['Roughness'].default_value=.18; _b.inputs['Emission Color'].default_value=(.45,.68,.9,1); _b.inputs['Emission Strength'].default_value=.10
def icicles(p,rn,ends,hi,long=.55):
    """rows of ice hanging along a line from ends[0] to ends[1]"""
    if not ICE: return
    a,b=Vector(ends[0]),Vector(ends[1]); n=int((b-a).length/.17)
    for i in range(n):
        q=rn.random(); l=long*(.18+.82*q*q)*(1.25-abs((i/7.)%2-1)*.8); r_=.022+.05*l; c=a.lerp(b,(i+rn.random()*.8)/n); p.cyl(r_,.002,l,(c.x+rn.uniform(-.03,.03),c.y,c.z-l/2+.02),ice_m,rot=(180,0,0),bev=0,seg=8 if hi else 4)
def bank(p,sx,hi):
    """snow blown against the barrier: a low, uneven bank along the whole span, that repeats after it"""
    f=lambda y,k: (math.sin(y*2*math.pi*5/SPAN+k)+.7*math.sin(y*2*math.pi*13/SPAN+2.1*k)+.45*math.sin(y*2*math.pi*31/SPAN+3.7*k))/2.15
    b=bmesh.new(); n=400 if hi else 100; m=8 if hi else 3; R=[]
    for j in range(n+1):
        y=SPAN*j/n; w=max(.02,.24+.36*f(y,1.+sx)); h=max(.01,.13+.20*f(y,1.6+sx)); row=[]
        for i in range(m+1):
            t=i/m; g=(1-t)**1.6*(1+(.10*math.sin(y*7+t*5)*t*(1-t)*4 if hi else 0)); row.append(b.verts.new((sx*(3.46-w*t),y,h*g-.004)))
        R.append(row)
    for j in range(n):
        for i in range(m): b.faces.new((R[j][i],R[j][i+1],R[j+1][i+1],R[j+1][i]))
    bmesh.ops.recalc_face_normals(b,faces=b.faces[:])
    if sum(q.normal.z for q in b.faces)<0: bmesh.ops.reverse_faces(b,faces=b.faces[:])
    p._add(b,snow_m,Matrix.Identity(4),smooth=True)
def rot_box(p,a,b,w,t,m,bev=0):
    """a flat bar from a to b (points in y,z), at x"""
    x=a[0]; dy,dz=b[1]-a[1],b[2]-a[2]; ln=math.hypot(dy,dz); p.box((w,ln,t),(x,(a[1]+b[1])/2,(a[2]+b[2])/2),m,rot=(math.degrees(math.atan2(dz,dy)),0,0),bev=bev,seg=1)
def rivets(p,pts,axis,m,r=.035):
    for q in pts: p.cyl(r,r*.55,.03,q,m,rot={'x':(0,90,0),'-x':(0,-90,0),'z':(0,0,0),'y':(90,0,0),'-y':(-90,0,0)}[axis],bev=0,seg=7)
JERSEY=[(-.30,0),(-.30,.10),(-.13,.36),(-.085,.95),(.085,.95),(.13,.36),(.30,.10),(.30,0)]
def jersey(p,x,y0,ln,m,hi,mxr=None,n=1):
    b=bmesh.new(); R=[[b.verts.new((a,y0+ln*j/n-(0 if mxr is None else 0),z)) for a,z in JERSEY] for j in range(n+1)]
    for j in range(n):
        for i in range(len(JERSEY)-1): b.faces.new((R[j][i],R[j][i+1],R[j+1][i+1],R[j+1][i]))
    b.faces.new(R[0]); b.faces.new(R[-1][::-1]); bmesh.ops.recalc_face_normals(b,faces=b.faces[:])
    if hi: bmesh.ops.bevel(b,geom=b.edges[:],offset=.018,segments=2,profile=.5,affect='EDGES')
    p._add(b,m,mxr or Matrix.Translation((x,0,0)),smooth=False)
def bay(y0,hi,sides=(-1,1)):
    p=P(); v=.02 if hi else 0
    for sx in sides:
        for k in(0,1): jersey(p,sx*3.72,y0+k*5+.03,4.94,conc,hi)
        X=sx*4.75; p.box((1.3,BAY,.3),(sx*4.5,y0+5,-.17),conc,bev=0)
        for z,h,w in((3.05,.46,.62),(.12,.4,.5)):              # chords: a box girder with lips and rows of rivets
            p.box((w*.72,BAY,h),(X,y0+5,z),steel,bev=0); p.box((w,BAY,.06),(X,y0+5,z+h/2+.03),steel,bev=0); p.box((w,BAY,.06),(X,y0+5,z-h/2-.03),steel,bev=0)
            if hi:
                for i in range(40):
                    y=y0+.125+.25*i
                    for o in(-1,1): rivets(p,[(X+o*w*.42,y,z+h/2+.06)],'z',steel); rivets(p,[(X-sx*w*.36,y,z+o*h*.36)],'-x' if sx>0 else 'x',steel)
        for k in range(4):                                       # leaning members, laced, with gusset plates
            up=k%2==0; a,b=(y0+k*2.5,.32 if up else 2.82),(y0+k*2.5+2.5,2.82 if up else .32)
            for o in(-1,1): rot_box(p,(X+o*.17,a[0],a[1]),(X+o*.17,b[0],b[1]),.07,.34,steel2)
            if not hi: rot_box(p,(X,a[0],a[1]),(X,b[0],b[1]),.27,.05,steel2)
            else:
                rot_box(p,(X,a[0],a[1]),(X,b[0],b[1]),.27,.035,steel2)
                for j in range(12):
                    t=(j+.5)/12; c=(a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t); an=math.degrees(math.atan2(b[1]-a[1],b[0]-a[0]))
                    for s_ in(-1,1): p.box((.045,.36,.03),(X,c[0],c[1]+.04),steel,rot=(an,0,0) if 0 else (an,s_*0,s_*42),bev=0)
        for k in range(5):
            y=y0+k*2.5; z=.3 if k%2==0 else 2.84; full=0<k<4; w=.95 if full else .5; yy=y if full else y+(.25 if k==0 else -.25)
            p.box((.4,w,.66),(X,yy,z+(.12 if k%2==0 else -.12)),steel,bev=0)
            if hi:
                for a_ in np.linspace(-w/2+.09,w/2-.09,5 if full else 3):
                    for b_ in(-.22,0,.22): rivets(p,[(X-sx*.2,yy+a_,z+(.12 if k%2==0 else -.12)+b_)],'-x' if sx>0 else 'x',steel,.032)
        rn_=random.Random(int(5+sx)); icicles(p,rn_,((X-sx*.33,y0+.1,2.80),(X-sx*.33,y0+BAY-.1,2.80)),hi); icicles(p,rn_,((X-sx*.30,y0+.1,-.10),(X-sx*.30,y0+BAY-.1,-.10)),hi,.3)
        for k in range(4): p.box((.1,.1,.34),(sx*3.72,y0+1.25+2.5*k,1.1),steel2,bev=v,seg=1)
        p.cyl(.05,.05,BAY,(sx*3.72,y0+5,1.26),steel2,rot=(90,0,0),bev=0,seg=10 if hi else 5)
    return p
TOWER_X=5.0; TOP=14.6
def cable_z(y): t=(y%SPAN)/SPAN*2-1; return 3.7+(TOP-.3-3.7)*t*t       # y=0 at a tower
def span(hi):
    """one tower with its arch, and the cables that hang to the next"""
    p=P()
    for sx in(-1,1):
        X=sx*TOWER_X; p.box((.95,1.05,TOP+.6),(X,0,(TOP+.6)/2-.4),steel,bev=.03 if hi else 0,seg=1); p.box((1.25,1.35,.4),(X,0,TOP+.25),steel,bev=.03 if hi else 0,seg=1); p.box((1.35,1.45,.9),(X,0,.1),conc,bev=.04 if hi else 0,seg=1)
        if hi:
            for z in np.arange(1.2,TOP-.6,1.9):                      # sunk panels between rows of rivets, on the side the player sees
                p.box((.13,.05,1.75),(X-.36,-.54,z+.85),steel2,bev=.01,seg=1); p.box((.13,.05,1.75),(X+.36,-.54,z+.85),steel2,bev=.01,seg=1); p.box((.95,.06,.2),(X,-.54,z-.1),steel2,bev=.01,seg=1)
                rivets(p,[(X+o*.36,-.57,z+.12+.24*j) for o in(-1,1) for j in range(7)],'y',steel,.03); rivets(p,[(X+.2*j,-.58,z-.1) for j in range(-2,3)],'y',steel,.03)
                s_=-sx; p.box((.05,.13,1.75),(X+s_*.49,-.4,z+.85),steel2,bev=0); p.box((.05,.13,1.75),(X+s_*.49,.4,z+.85),steel2,bev=0)
    # the portal: a straight top beam, an arch under it, leaning braces between
    W=TOWER_X-.45; arch=lambda x: 11.0+2.0*(1-(x/W)**2)**.5 if abs(x)<W else 11.0
    p.box((2*W+.2,.6,.6),(0,0,TOP-.1),steel,bev=.03 if hi else 0,seg=1); n=14; xs=np.linspace(-W,W,n+1)
    for i in range(n):
        a,b=(xs[i],arch(xs[i])),(xs[i+1],arch(xs[i+1])); ln=math.hypot(b[0]-a[0],b[1]-a[1])+.2; p.box((ln,.6,.36),((a[0]+b[0])/2,0,(a[1]+b[1])/2),steel,rot=(0,-math.degrees(math.atan2(b[1]-a[1],b[0]-a[0])),0),bev=0)
        if hi: rivets(p,[((a[0]*(1-t)+b[0]*t),-.31,(a[1]*(1-t)+b[1]*t)+o) for t in(.25,.75) for o in(-.11,.11)],'y',steel,.03)
    if hi: rivets(p,[(x,-.31,TOP-.1+o) for x in np.linspace(-W+.1,W-.1,36) for o in(-.2,.2)],'y',steel,.03)
    icicles(p,random.Random(8),((-W,-.32,TOP-.38),(W,-.32,TOP-.38)),hi,.95)
    for i in range(n): icicles(p,random.Random(20+i),((xs[i],-.2,arch(xs[i])-.16),(xs[i+1],-.2,arch(xs[i+1])-.16)),hi,1.0)
    m=8; xs=np.linspace(-W,W,m+1)
    for i in range(m):
        z0=arch(xs[i] if i>=m/2 else xs[i]) ; a,b=(xs[i],arch(xs[i])+.1),(xs[i+1],TOP-.35); c,d=(xs[i],TOP-.35),(xs[i+1],arch(xs[i+1])+.1); first=(a,b) if i%2==0 else (c,d)
        for (u,v_) in ((a,b),(c,d)) if 0 else (first,):
            ln=math.hypot(v_[0]-u[0],v_[1]-u[1]); p.box((ln,.3,.2),((u[0]+v_[0])/2,0,(u[1]+v_[1])/2),steel2,rot=(0,-math.degrees(math.atan2(v_[1]-u[1],v_[0]-u[0])),0),bev=0)
    for sx in(-1,1):
        X=sx*TOWER_X; N_=24
        for i in range(N_):
            y0,y1=SPAN*i/N_,SPAN*(i+1)/N_; f=lambda y: cable_z(min(max(y,.001),SPAN-.001)); a,b=(X,y0,f(y0)),(X,y1,f(y1)); ln=math.hypot(y1-y0,b[2]-a[2])+.05
            p.cyl(.17,.17,ln,(X,(y0+y1)/2,(a[2]+b[2])/2),cable,rot=(90+math.degrees(math.atan2(b[2]-a[2],y1-y0)),0,0),bev=0,seg=12 if hi else 5)
        for i in range(1,24):
            y=SPAN*i/24; z=cable_z(y)
            if z-3.3>.5: p.box((.06,.06,z-3.2),(X,y,(z+3.2)/2),cable,bev=0); p.box((.36,.16,.36),(X,y,z),steel2,bev=0)
    return p
def sandbags(p,x,y,rows,hi,rn,ang=0):
    for r in range(rows):
        for i in range(4-r):
            for d in range(2 if r==0 else 1):
                q=P(); s_=rn.uniform(.92,1.08); q.sph((.36*s_,.23,.13),(0,0,0),bag,seg=20 if hi else 7)
                for v in q.bm.verts: v.co.x=math.copysign(abs(v.co.x/.36)**.62*.36,v.co.x); v.co.y=math.copysign(abs(v.co.y/.23)**.7*.23,v.co.y); v.co.z=math.copysign(abs(v.co.z/.13)**.8*.13,v.co.z)
                p.merge(q,Matrix.Translation((x,y,0))@Matrix.Rotation(math.radians(ang),4,'Z')@M(((i+r*.5)*.66-1,d*.42+rn.uniform(-.04,.04),.12+.215*r),(rn.uniform(-5,5),rn.uniform(-5,5),rn.uniform(-9,9))))
def props(hi):
    """what lies along the edges of one span"""
    p=P(); rn=random.Random(4)
    sandbags(p,-3.05,7,3,hi,rn,84); sandbags(p,3.05,37,3,hi,rn,95); sandbags(p,3.0,53,2,hi,rn,80)
    for x,y,a,t in((3.12,16,14,8),(-3.12,27,-17,-6),(-3.05,46,8,78)):
        jersey(p,0,-1.1,2.2,conc,hi,Matrix.Translation((x,y,.02 if abs(t)<30 else .26))@Matrix.Rotation(math.radians(a),4,'Z')@Matrix.Rotation(math.radians(t),4,'Y'))
        for i in range(3): p.cyl(.02,.02,.5,(x+rn.uniform(-.2,.2),y+1.2,.4+.2*i),rebar,rot=(80+rn.uniform(-20,20),rn.uniform(-30,30),0),bev=0,seg=5)
    if ICE: bank(p,-1,hi); bank(p,1,hi)
    for i in range(46):
        sx=rn.choice((-1,1)); x=sx*rn.uniform(2.6,3.38); s_=rn.uniform(.05,.2); p.box((s_*1.4,s_,s_*.7),(x,rn.uniform(0,60),s_*.3),rn.choice((rub,rub,conc,rebar)),rot=(rn.uniform(-25,25),rn.uniform(-25,25),rn.uniform(0,180)),bev=s_*.12 if hi else 0,seg=1)
    for x,y,a in((-3.0,12,30),(3.0,24,-70),(-2.6,37,100)): p.box((.9,.55,.03),(x,y,.07),steel2,rot=(6,-7,a),bev=0)
    return p
def post(hi):
    """one side post of a gate, its light slot left dark for the game to light; faces the player"""
    p=P(); v=.018 if hi else 0; y=0
    p.box((.46,.6,.5),(0,y,.25),steel2,bev=v,seg=2,taper=(.86,.86)); p.box((.36,.34,2.05),(0,y,1.45),gate_,bev=v*1.6,seg=2); p.box((.46,.42,.26),(0,y,2.52),gate_,bev=v*2,seg=2,taper=(.8,.8)); p.box((.44,.4,.42),(0,y,1.0),steel2,bev=v*1.4,seg=2)
    if hi:
        p.box((.2,.05,1.05),(0,y-.2,1.6),slot,bev=.01,seg=1); p.box((.3,.06,.1),(0,y-.17,2.25),steel2,bev=.01,seg=1); p.box((.2,.05,.2),(0,y-.285,.3),slot,bev=.01,seg=1); rivets(p,[(o*.16,-.19,z) for o in(-1,1) for z in(.62,.95,1.3,2.38)],'y',steel,.022)
    return p
def deckmat(ln):
    mt=bpy.data.materials.new('deck'); mt.use_nodes=True; nt=mt.node_tree; N=nt.nodes; L=nt.links; p=N['Principled BSDF']; g=N.new('ShaderNodeNewGeometry'); s=N.new('ShaderNodeSeparateXYZ'); L.new(g.outputs['Position'],s.inputs[0])
    def M_(op,a,b=0.):
        x=N.new('ShaderNodeMath'); x.operation=op
        for k,v in enumerate((a,b)): (L.new(v,x.inputs[k]) if hasattr(v,'node') else x.inputs[k].__setattr__('default_value',v))
        return x.outputs[0]
    ang=M_('MULTIPLY',s.outputs[1],2*math.pi/ln); co=N.new('ShaderNodeCombineXYZ'); r_=ln/(2*math.pi); L.new(M_('MULTIPLY',M_('COSINE',ang),r_),co.inputs[0]); L.new(M_('MULTIPLY',M_('SINE',ang),r_),co.inputs[1]); L.new(s.outputs[0],co.inputs[2])
    def nz(sc,det=5,ro=.55,off=0): t=N.new('ShaderNodeTexNoise'); t.inputs['Scale'].default_value=sc; t.inputs['Detail'].default_value=det; t.inputs['Roughness'].default_value=ro; mp=N.new('ShaderNodeMapping'); mp.inputs['Location'].default_value=(off,off,off*2); L.new(co.outputs[0],mp.inputs[0]); L.new(mp.outputs[0],t.inputs['Vector']); return t.outputs[0]
    def ss(v,a,b): x=N.new('ShaderNodeMapRange'); x.interpolation_type='SMOOTHSTEP'; L.new(v,x.inputs[0]); x.inputs[1].default_value=a; x.inputs[2].default_value=b; return x.outputs[0]
    def mx(a,b,f):
        x=N.new('ShaderNodeMix'); x.data_type='RGBA'
        for k,v in((0,f),(6,a),(7,b)): (L.new(v,x.inputs[k]) if hasattr(v,'node') else x.inputs[k].__setattr__('default_value',v if k==0 else (*C(v),1)))
        return x.outputs[2]
    X=s.outputs[0]; line=lambda x0,w,soft=.012: ss(M_('ABSOLUTE',M_('SUBTRACT',X,x0)),w+soft,w-soft)
    c=mx('#6a665f','#55524d',ss(nz(.55),.4,.62)); c=mx(c,'#8f8a80',M_('MULTIPLY',ss(nz(34,2),.58,.74),.55)); c=mx(c,'#2c2a28',M_('MULTIPLY',ss(nz(28,2,off=7),.6,.74),.6)); c=mx(c,'#33302d',M_('MULTIPLY',ss(nz(1.3,7,.68,3),.56,.68),.65)); c=mx(c,'#7f7768',M_('MULTIPLY',ss(M_('ABSOLUTE',X),2.7,3.6),.6))
    for x0 in(-2.35,-1.0,.95,2.3): c=mx(c,'#26241f',M_('MULTIPLY',ss(M_('ABSOLUTE',M_('SUBTRACT',X,x0)),.42,.08),M_('MULTIPLY',ss(nz(.9,3,off=5),.42,.6),.5)))
    wear=ss(nz(5.5,7,.72,2),.40,.53); worn_=M_('ADD',.22,M_('MULTIPLY',wear,.75))
    for x0,w,col in((-.15,.06,'#d59b26'),(.15,.06,'#d59b26'),(-3.05,.06,'#cfcac0'),(3.05,.06,'#cfcac0')): c=mx(c,col,M_('MULTIPLY',line(x0,w),worn_))
    H=[M_('MULTIPLY',nz(38,3),.35)]
    for sc,w,off,lim in((.42,.018,0,(.44,.52)),(1.1,.014,4,(.5,.58)),(2.6,.02,8,(.55,.62))):          # cracks: long ones, then finer nets in places
        v=N.new('ShaderNodeTexVoronoi'); v.feature='DISTANCE_TO_EDGE'; v.inputs['Scale'].default_value=sc; wob=N.new('ShaderNodeVectorMath'); wob.operation='ADD'; nn=N.new('ShaderNodeTexNoise'); nn.inputs['Scale'].default_value=2.4; nn.inputs['Detail'].default_value=8; nn.inputs['Roughness'].default_value=.7; L.new(co.outputs[0],nn.inputs['Vector']); L.new(co.outputs[0],wob.inputs[0]); L.new(nn.outputs[1],wob.inputs[1]); L.new(wob.outputs[0],v.inputs['Vector'])
        k=M_('MULTIPLY',ss(v.outputs[0],w*sc**.5,w*.2),ss(nz(.5,3,off=off),*lim)); c=mx(c,'#0f0d0c',M_('MULTIPLY',k,.92)); H.append(M_('MULTIPLY',k,-1.4))
    yy=M_('MODULO',M_('ADD',s.outputs[1],100.),ln/2); j=ss(M_('ABSOLUTE',M_('SUBTRACT',yy,1.2)),.07,.045); c=mx(c,'#161412',M_('MULTIPLY',j,.85)); H.append(M_('MULTIPLY',j,-1.))
    h=H[0]
    for q in H[1:]: h=M_('ADD',h,q)
    L.new(c,p.inputs['Base Color']); wet=ss(nz(.8,5,.6,11),.5,.62); rg=N.new('ShaderNodeMapRange'); L.new(wet,rg.inputs[0]); rg.inputs[3].default_value=.82; rg.inputs[4].default_value=.5; L.new(rg.outputs[0],p.inputs['Roughness'])
    b=N.new('ShaderNodeBump'); b.inputs['Strength'].default_value=.75; b.inputs['Distance'].default_value=.03; L.new(h,b.inputs['Height']); L.new(b.outputs[0],p.inputs['Normal']); q=P(); q.box((7.6,100,.1),(0,10,-.05),mt,bev=0); return q
def tone(a):
    """linear light to the screen: soft shoulder, a little more contrast, warm lights over cold shadows"""
    a=np.maximum(a*EXPO,0); a=a*(1+a/9)/(1+a*.55); a=np.clip(a,0,1); return np.where(a<.0031308,a*12.92,1.055*np.maximum(a,1e-6)**(1/2.4)-.055)
def shot_ortho(w,h,loc,W_,H_,f):
    s=bpy.context.scene; c=bpy.data.cameras.new('o'); c.type='ORTHO'; c.ortho_scale=max(w,h); o=bpy.data.objects.new('o',c); o.location=loc; s.collection.objects.link(o); s.camera=o; s.render.engine='CYCLES'; s.cycles.samples=SPP; s.cycles.use_denoising=False; s.cycles.max_bounces=4; s.render.resolution_x=W_; s.render.resolution_y=H_; s.view_settings.view_transform='Raw'; s.render.image_settings.file_format='OPEN_EXR'; s.render.filepath=f; bpy.ops.render.render(write_still=True)
    im=bpy.data.images.load(f); a=np.empty(W_*H_*4,np.float32); im.pixels.foreach_get(a); return a.reshape(H_,W_,4)[::-1,:,:3]
def bake(hi,lo,name,size,extr=.06):
    b=bmesh.new(); b.from_mesh(lo.data); b.normal_update(); bad=[f for f in b.faces if f.normal.dot(CAMD)<-.25 or f.normal.z<-.8]; bmesh.ops.delete(b,geom=bad,context='FACES'); bmesh.ops.triangulate(b,faces=b.faces[:]); b.to_mesh(lo.data); b.free()
    bpy.ops.object.select_all(action='DESELECT'); lo.select_set(True); bpy.context.view_layer.objects.active=lo; bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=1.15,island_margin=.002); bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.average_islands_scale(); bpy.ops.uv.pack_islands(margin=.0025,rotate=True); bpy.ops.object.mode_set(mode='OBJECT')
    im=bpy.data.images.new(name,size,size,float_buffer=True); m=bpy.data.materials.new('bk'); m.use_nodes=True; t=m.node_tree.nodes.new('ShaderNodeTexImage'); t.image=im; m.node_tree.nodes.active=t; lo.data.materials.clear(); lo.data.materials.append(m)
    for f in lo.data.polygons: f.material_index=0
    s=bpy.context.scene; s.render.engine='CYCLES'; s.cycles.samples=SPP; s.cycles.max_bounces=4; s.cycles.use_denoising=False; k=s.render.bake; k.use_selected_to_active=True; k.cage_extrusion=extr; k.max_ray_distance=extr*2.2; lo.hide_render=False; hi.select_set(True); lo.select_set(True); bpy.context.view_layer.objects.active=lo; bpy.ops.object.bake(type='COMBINED',use_clear=True,margin=5)
    a=np.empty(size*size*4,np.float32); im.pixels.foreach_get(a); a=tone(a.reshape(size,size,4)[::-1,:,:3]); Image.fromarray((a*255).astype('uint8')).save(f'{OUT}/{name}.webp',quality=92)
    from bleed import bleed; bleed(f'{OUT}/{name}.webp',3); me=lo.data; me.calc_loop_triangles(); uv=me.uv_layers.active.data; V=[];I=[];mp={}
    for t in me.loop_triangles:
        q=[]
        for li in t.loops:
            v=me.loops[li].vertex_index; u=uv[li].uv; ky=(v,round(u.x,4),round(u.y,4))
            if ky not in mp: mp[ky]=len(V); co=me.vertices[v].co; V.append((co.x,co.z,-co.y,0,1,0,u.x,1-u.y,1,1,1,0))
            q.append(mp[ky])
        I+=[q[0],q[2],q[1]]
    with open(f'{OUT}/{name}.gmesh','wb') as f: f.write(b'GMSH'+struct.pack('<II',len(V),len(I))); f.write(np.array(V,np.float32).tobytes()); f.write(np.array(I,np.uint32).tobytes())
    print(name,'points',len(V),'tris',len(I)//3,flush=True)
light(); DL=20.
if WHAT=='deck':
    deckmat(DL).obj('deck')
    for k in range(-2,5): o=bay(k*BAY,0).obj('b'); o.visible_camera=False
    H_=SIZE*2; a=shot_ortho(7.2,DL,(0,DL/2,40),int(round(H_*.36)),H_,f'{OUT}/deck.exr'); os.remove(f'{OUT}/deck.exr'); im=Image.fromarray((tone(a)*255).astype('uint8')); im.resize((SIZE,H_),3).save(f'{OUT}/deck.webp',quality=90); print('deck',im.size)
if WHAT=='light':          # nothing but the light that falls on the road, over one whole span
    p=P(); p.box((9,200,.02),(0,30,-.01),flat_('white','#cfcfcf')); p.obj('ground')
    for k in range(-2,9): bay(k*BAY,0).obj('b').visible_camera=False
    for k in(-1,0,1): span(0).obj('s',loc=(0,6+k*SPAN,0)).visible_camera=False; props(0).obj('p',loc=(0,k*SPAN,0)).visible_camera=False
    a=shot_ortho(7.2,60.,(0,30,40),154,1280,f'{OUT}/light.exr'); from scipy import ndimage as ND; a=ND.gaussian_filter(a,(.8,.8,0)); print('light',a.mean((0,1)),np.percentile(a,5,(0,1)),np.percentile(a,95,(0,1))); a=a/np.percentile(a,90,(0,1)).max(); Image.fromarray((np.clip(a,0,1)**(1/2.2)*255).astype('uint8')).resize((128,1024),Image.LANCZOS).save(f'{OUT}/light.webp',quality=92)
if WHAT=='bay':
    deckmat(DL).obj('deck'); [bay(k*BAY,0).obj('b') for k in(-2,-1,1,2)]; bake(bay(0,1).obj('hi'),bay(0,0).obj('lo'),'bay',SIZE)
if WHAT=='span':
    deckmat(DL).obj('deck'); bake(span(1).obj('hi'),span(0).obj('lo'),'span',SIZE,.09)
if WHAT=='props':
    deckmat(DL).obj('deck'); [bay(k*BAY,0).obj('b') for k in range(-1,7)]; bake(props(1).obj('hi'),props(0).obj('lo'),'props',SIZE,.07)
if WHAT=='post':
    deckmat(DL).obj('deck'); bake(post(1).obj('hi'),post(0).obj('lo'),'post',256)
if WHAT=='look':
    deckmat(DL).obj('deck'); [bay(k*BAY,1).obj('b') for k in range(-1,6)]; [span(1).obj('s',loc=(0,k*SPAN+18,0)) for k in(0,)]; props(1).obj('p')
    cam((0,-10.5,8.2),(0,-10.5+math.cos(math.radians(19)),8.2-math.sin(math.radians(19))),60); s=bpy.context.scene; s.render.resolution_x=540; s.render.resolution_y=1200; s.render.engine='CYCLES'; s.cycles.samples=SPP; s.cycles.use_denoising=True; s.cycles.max_bounces=4; s.view_settings.view_transform='Raw'; s.render.image_settings.file_format='OPEN_EXR'; s.render.filepath='/tmp/look.exr'; bpy.ops.render.render(write_still=True); im=bpy.data.images.load('/tmp/look.exr'); a=np.empty(540*1200*4,np.float32); im.pixels.foreach_get(a); Image.fromarray((tone(a.reshape(1200,540,4)[::-1,:,:3])*255).astype('uint8')).save(f'{OUT}/look.png')
