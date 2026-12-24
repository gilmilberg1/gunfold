"""Neon world: materials and models shared by the background, matcap and mesh scripts."""
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from kit import *
import kit
from stage import *
reset(); kit.FOG.update(col='#3a1f7a',start=22,end=130,mx=.88,p=.85)
white=mat('white','#e9eef6',.28,coat=.6,edge=.3,crev=.5); grey=mat('grey','#5a6478',.4,metal=.6,edge=.5); dark=mat('dark','#151823',.38,metal=.3,edge=.3,coat=.3)
cy=glow('cy','#24e4ff',7); cyd=glow('cyd','#38dcff',3); mg=glow('mg','#ff2fa0',7); am=glow('am','#ffb23a',8); tracer=glow('tr','#7ff5ff',16); flash=glow('fl','#d8fdff',24); orange=mat('orange','#ff7a1e',.35,coat=.6,edge=.4)
def jelly(name,col,deep,rim,hue=.03):
    m=bpy.data.materials.new(name); m.use_nodes=True; nt=m.node_tree; N=nt.nodes; L=nt.links; N.clear()
    o=N.new('ShaderNodeOutputMaterial'); p=N.new('ShaderNodeBsdfPrincipled'); p.inputs['Roughness'].default_value=.12; p.inputs['Coat Weight'].default_value=1; p.inputs['Subsurface Weight'].default_value=.6; p.inputs['Subsurface Scale'].default_value=.35; p.inputs['Subsurface Radius'].default_value=(1,.6,.9)
    lw=N.new('ShaderNodeLayerWeight'); lw.inputs[0].default_value=.42; tc=N.new('ShaderNodeTexCoord'); s=N.new('ShaderNodeSeparateXYZ'); L.new(tc.outputs['Object'],s.inputs[0])
    r=N.new('ShaderNodeValToRGB'); mr=N.new('ShaderNodeMapRange'); L.new(s.outputs[2],mr.inputs[0]); mr.inputs[2].default_value=1.15; L.new(mr.outputs[0],r.inputs[0]); r.color_ramp.elements[0].color=(*C(deep),1); r.color_ramp.elements[1].color=(*C(col),1)
    oi=N.new('ShaderNodeObjectInfo'); h=N.new('ShaderNodeHueSaturation'); q=N.new('ShaderNodeMapRange'); L.new(oi.outputs['Random'],q.inputs[0]); q.inputs[3].default_value=.5-hue; q.inputs[4].default_value=.5+hue; L.new(q.outputs[0],h.inputs['Hue']); L.new(r.outputs[0],h.inputs['Color'])
    L.new(h.outputs[0],p.inputs['Base Color']); mx=N.new('ShaderNodeMix'); mx.data_type='RGBA'; L.new(lw.outputs['Facing'],mx.inputs[0]); L.new(h.outputs[0],mx.inputs[6]); mx.inputs[7].default_value=(*C(rim),1); L.new(mx.outputs[2],p.inputs['Emission Color'])
    pw=N.new('ShaderNodeMath'); pw.operation='POWER'; L.new(lw.outputs['Facing'],pw.inputs[0]); pw.inputs[1].default_value=2.2; ad=N.new('ShaderNodeMath'); ad.operation='MULTIPLY_ADD'; L.new(pw.outputs[0],ad.inputs[0]); ad.inputs[1].default_value=1.0; ad.inputs[2].default_value=.05; L.new(ad.outputs[0],p.inputs['Emission Strength'])
    L.new(p.outputs[0],o.inputs[0]); return m
J=[jelly('j1','#f01f8e','#4a0a8c','#ff6ac8'),jelly('j2','#7a35ff','#23109a','#a884ff'),jelly('j3','#f01f8e','#4a0a8c','#ff6ac8'),jelly('j4','#7dee1a','#0a7a5a','#c8ff5a')]
eyew=mat('eyew','#ffffff',.12,coat=1,emit=.35); pup=mat('pup','#160428',.08,coat=1); mouth=mat('mouth','#2a0638',.4); tooth=mat('tooth','#fff6e6',.3,emit=.15); bub=mat('bub','#ffffff',.1,emit=.8,alpha=.5)
def bot(pose=0):
    p=P(); st=[(.17,-.03),(-.05,.2),(.2,.12),(0,0)][pose%4]; lf,rf=.18+st[0],-.12-st[1]
    for sx,fy in((-1,lf),(1,rf)):
        p.tube([(sx*.15,0,.64),(sx*.19,fy*.55+.06,.38),(sx*.2,fy,.16)],[.115,.1,.085],dark)
        p.box((.21,.24,.26),(sx*.18,fy*.3+.03,.52),white,bev=.07,seg=4,taper=(1.05,1.05)); p.box((.2,.22,.27),(sx*.2,fy*.85,.24),white,bev=.06,seg=4,taper=(.85,.85)); p.sph((.085,.06,.085),(sx*.19,fy*.55+.15,.39),orange)
        p.box((.23,.4,.13),(sx*.2,fy+.06,.075),dark,bev=.055,seg=4,taper=(.85,.8),shift=(0,-.03)); p.box((.24,.41,.022),(sx*.2,fy+.06,.022),cyd,bev=.008); p.box((.03,.015,.16),(sx*.2,fy*.85-.112,.25),cy,bev=.006)
    p.sph((.2,.17,.12),(0,0,.67),dark); p.box((.42,.3,.12),(0,0,.7),grey,bev=.05,seg=4)
    p.box((.4,.3,.42),(0,0,.96),white,bev=.12,seg=5,taper=(1.35,1.12)); p.box((.3,.05,.2),(0,.17,1.0),grey,bev=.024); p.cyl(.06,.06,.04,(0,.2,1.02),cy,rot=(90,0,0),bev=.01)
    # jet pack
    p.box((.34,.17,.4),(0,-.24,1.0),dark,bev=.06,seg=4,taper=(.85,1)); 
    for sx in(-1,1):
        p.cyl(.095,.085,.36,(sx*.16,-.31,1.0),white,bev=.045); p.cyl(.07,.095,.1,(sx*.16,-.31,.79),grey,bev=.015); p.cyl(.075,.075,.02,(sx*.16,-.31,.735),am,bev=.005); p.cyl(.04,.0,.22,(sx*.16,-.31,.62),am,rot=(180,0,0),bev=0); p.tor(.096,.013,(sx*.16,-.31,1.1),cy,n=24,k=8)
    p.box((.05,.02,.27),(0,-.33,1.02),cy,bev=.01); 
    for sx in(-1,1):
        p.dome((.15,.17,.15),(sx*.34,0,1.09),white,rot=(0,sx*28,0),cut=.05,thick=.12); p.tor(.15,.022,(sx*.345,0,1.095),orange,rot=(0,sx*28,0),sc=(1,1.12,1),n=26,k=8); p.sph((.11,.12,.11),(sx*.35,0,1.06),dark); p.box((.03,.2,.03),(sx*.42,0,1.24),cyd,rot=(0,-sx*40,0),bev=.01)
    rx,rz=.1,1.0
    p.tube([(.34,0,1.08),(.42,.04,.92),(.22,.26,.93)],[.08,.075,.07],dark); p.tube([(-.34,0,1.08),(-.37,.24,.92),(-.02,.56,.95)],[.08,.075,.07],dark)
    p.tube([(.41,.07,.92),(.25,.24,.93)],[.105,.09],white); p.tube([(-.35,.28,.92),(-.1,.5,.945)],[.105,.09],white)
    for q in((.17,.3,.92),(.03,.6,.95)): p.sph((.08,.09,.075),q,grey)
    p.box((.12,.5,.17),(rx,.34,rz),white,bev=.045,seg=4,taper=(.75,.95)); p.box((.09,.34,.1),(rx,.72,rz),dark,bev=.03); p.box((.126,.4,.025),(rx,.38,rz+.0),cy,bev=.008); p.cyl(.05,.05,.14,(rx,.94,rz),grey,rot=(90,0,0),bev=.012); p.cyl(.036,.036,.02,(rx,1.015,rz),cy,rot=(90,0,0),bev=.004)
    for y in(.62,.7,.78): p.tor(.06,.012,(rx,y,rz),cy,rot=(90,0,0),n=18,k=8)
    p.box((.05,.18,.05),(rx,.34,rz+.12),dark,bev=.02); p.box((.07,.09,.17),(rx,.34,rz-.15),orange,rot=(10,0,0),bev=.025)
    hz=1.47; p.cyl(.12,.13,.1,(0,0,1.24),dark,bev=.02); b=P(); b.sph((.27,.28,.26),(0,0,hz),white); b.sph((.2,.16,.14),(0,.14,hz-.13),white); p.merge(blob(b,white,.03,5))
    # visor wraps the front, fin and light seam at the back
    p.sph((.235,.2,.13),(0,.135,hz+.02),dark); p.tor(.262,.022,(0,.05,hz+.03),cy,sc=(.95,1.09,1.2),rot=(4,0,0)); p.box((.36,.02,.03),(0,.332,hz+.03),cy,bev=.008)
    [p.box((.05,.26,.09),(q*.12,-.05,hz+.235),orange,rot=(-10,q*24,0),bev=.02,taper=(.7,.6),shift=(0,-.05)) for q in(-1,1)]; p.tube([(0,.1,hz+.262),(0,-.1,hz+.25),(0,-.235,hz+.13),(0,-.275,hz-.02)],.028,cy,flat=.7,k=10); p.dome((.283,.292,.2),(0,-.01,hz-.05),dark,rot=(180,0,0),cut=.12,thick=.05); [p.cyl(.03,.03,.02,(q*.17,-.225,hz+.03),orange,rot=(90,0,-q*36),bev=.006) for q in(-1,1)]
    for sx in(-1,1): p.cyl(.085,.075,.06,(sx*.27,0,hz),grey,rot=(0,sx*90,0),bev=.018); p.cyl(.04,.04,.065,(sx*.275,0,hz),cy,rot=(0,sx*90,0),bev=.008)
    p.tube([(.28,-.02,hz+.04),(.31,-.06,hz+.26),(.31,-.09,hz+.38)],[.014,.01,.006],grey,k=8); p.sph((.022,)*3,(.31,-.09,hz+.4),mg); return p
def slime(pose=0,m=None,kind=0,boss=False):
    m=m or J[0]; p=P(); q=[(1,1),(1.12,.86),(.9,1.16),(1.05,.95)][pose%4]; b=P(); a,h=q
    b.sph((.5*a,.46*a,.47*h),(0,0,.5*h),m); b.sph((.58*a,.54*a,.17),(0,0,.16),m)
    for i in range(7): t=i*.9+pose; b.sph((.16,.16,.12),(math.cos(t)*.5*a,math.sin(t)*.47*a,.1),m)
    if kind==0: b.tube([(0,0,.85*h),(.04,.04,1.12*h),(.16,.02,1.26*h)],[.2,.1,.05],m)
    elif kind==1:
        for sx in(-1,1): b.tube([(sx*.2,0,.8*h),(sx*.34,0,1.05*h),(sx*.3,-.05,1.27*h)],[.15,.09,.035],m)
    else:
        for i in range(5): b.tube([((i-2)*.13,.02,.8*h),((i-2)*.19,.04,(1.16-.05*abs(i-2))*h)],[.11,.03],m)
    s=[1,-1,.5,-.6][pose%4]
    for sx in(-1,1): b.tube([(sx*.4*a,-.05,.5*h),(sx*.66*a,-.2,(.55+.22*s*sx)*h),(sx*.68*a,-.42,(.62+.3*s*sx)*h)],[.14,.1,.11],m)
    p.merge(blob(b,m,.032,9))
    ez=.62*h; f=-.43*a
    if kind==2: p.sph((.2,.11,.2),(0,f-.0,ez),eyew); p.sph((.1,.05,.12),(0,f-.085,ez),pup); p.sph((.035,)*3,(.05,f-.13,ez+.06),eyew)
    else:
        for sx in(-1,1): p.sph((.135,.09,.155),(sx*.17,f+.02,ez+(.02*sx)),eyew); p.sph((.068,.04,.09),(sx*.155,f-.05,ez+.0),pup); p.sph((.024,)*3,(sx*.155+.03,f-.085,ez+.045),eyew)
        for sx in(-1,1): p.tube([(sx*.06,f-.05,ez+.13),(sx*.2,f-.02,ez+.2),(sx*.31,f+.05,ez+.19)],[.035,.04,.02],m,k=10)
    p.sph((.21,.09,.105),(0,f-.0,.31*h),mouth)
    for i in range(4): x=(i-1.5)*.1; p.cyl(.036,.006,.09,(x,f-.075+abs(x)*.12,.375*h),tooth,rot=(180,0,0),bev=0,seg=10)
    for i in range(2): x=(i-.5)*.17; p.cyl(.034,.006,.08,(x,f-.07,.25*h),tooth,bev=0,seg=10)
    return p
def asphalt():
    m=mat('asphalt','#23263a',.3,bump=(30,.04,.01),world=True); nt=m.node_tree; N=nt.nodes; L=nt.links; p=[n for n in N if n.type=='BSDF_PRINCIPLED'][0]
    t=N.new('ShaderNodeTexNoise'); t.inputs['Scale'].default_value=.55; t.inputs['Detail'].default_value=4; g=N.new('ShaderNodeNewGeometry'); L.new(g.outputs['Position'],t.inputs['Vector']); r=N.new('ShaderNodeMapRange'); L.new(t.outputs[0],r.inputs[0]); r.inputs[1].default_value=.42; r.inputs[2].default_value=.6; r.inputs[3].default_value=.06; r.inputs[4].default_value=.42; L.new(r.outputs[0],p.inputs['Roughness']); return m
road=asphalt(); conc=mat('conc','#3a3f5c',.6,noise=(2,.5,'#2a2d48'),edge=.4,world=True)
def tower_mat(i,c1,c2):
    m=mat(f'tw{i}','#171a35',.35,metal=.2); nt=m.node_tree; N=nt.nodes; L=nt.links; p=[n for n in N if n.type=='BSDF_PRINCIPLED'][0]
    g=N.new('ShaderNodeNewGeometry'); s=N.new('ShaderNodeSeparateXYZ'); L.new(g.outputs['Position'],s.inputs[0])
    def mt(op,a,b=0.):
        x=N.new('ShaderNodeMath'); x.operation=op
        for k,v in enumerate((a,b)):
            if hasattr(v,'node'): L.new(v,x.inputs[k])
            else: x.inputs[k].default_value=v
        return x.outputs[0]
    u=mt('MULTIPLY',mt('ADD',s.outputs[0],s.outputs[1]),1.5); v=mt('MULTIPLY',s.outputs[2],.95); c=N.new('ShaderNodeCombineXYZ'); L.new(mt('FLOOR',u),c.inputs[0]); L.new(mt('FLOOR',v),c.inputs[1]); c.inputs[2].default_value=i
    wn=N.new('ShaderNodeTexWhiteNoise'); L.new(c.outputs[0],wn.inputs['Vector']); on=mt('GREATER_THAN',wn.outputs['Value'],.55); a=mt('MULTIPLY',mt('GREATER_THAN',mt('FRACT',u),.35),mt('GREATER_THAN',mt('FRACT',v),.5)); f=mt('MULTIPLY',mt('MULTIPLY',on,a),mt('MULTIPLY',wn.outputs['Value'],2.6))
    r=N.new('ShaderNodeValToRGB'); L.new(mt('FRACT',mt('MULTIPLY',wn.outputs['Value'],17.3)),r.inputs[0]); r.color_ramp.interpolation='CONSTANT'; e=r.color_ramp.elements; e[0].color=(*C(c1),1); e[1].position=.7; e[1].color=(*C(c2),1); L.new(r.outputs[0],p.inputs['Emission Color']); L.new(f,p.inputs['Emission Strength']); return m
def lights(k=1):
    sky([(-1,'#120a35'),(-.03,'#5a2a9c'),(.03,'#7a35b0'),(.12,'#3b2590'),(.3,'#171a5c'),(1,'#0a0c30')],1.0,[(-1,'#1a1040'),(0,'#5a35b0'),(.3,'#3c4fc0'),(1,'#5a7cff')],.62*k)
    sun((50,0,152),1.5,'#8fb4ff',2.0)
