"""The empty neon street with its lights. Importing this builds the scene."""
from neon_lib import *
lights(); HW=3.7; gb=P(); gb.box((2*HW+1.4,130,.6),(0,55,-.3),road,bev=.05); gb.obj('road')
ed=P()
for sx in(-1,1):
    for j in range(38):
        y=-7+j*3.0; ed.box((.42,2.86,.62),(sx*(HW+.42),y+1.4,.26),conc,bev=.09,taper=(.72,.99)); ed.box((.05,2.5,.07),(sx*(HW+.2),y+1.4,.36),cyd if sx<0 else glow(f'm{j}','#ff3fae',3),bev=.02,rot=(0,-sx*12,0)); ed.box((.16,2.6,.05),(sx*(HW+.42),y+1.4,.6),grey,bev=.02)
ed.obj('edge')
# dashed lane markers, glowing
ln=P()
for j in range(30): ln.box((.12,1.3,.012),(0,-5+j*3.1,.008),glow(f'd{j}','#8fa6ff',1.1),bev=0)
for sx in(-1,1): ln.box((.08,120,.012),(sx*(HW-.12),52,.008),cyd if sx<0 else mg,bev=0)
ln.obj('lines')
T=[tower_mat(i,a,b) for i,(a,b) in enumerate((('#ffc46a','#52d8ff'),('#ff6ac0','#7aa0ff'),('#ffd9a0','#ff7ab8'),('#6af0ff','#c08aff')))]
tr=random.Random(5)
for i in range(120):
    sx=tr.choice((-1,1)); y=tr.uniform(2,170); x=sx*(9.5+tr.uniform(0,34)*(0.5+y/110)); w=tr.uniform(3.4,7); d=tr.uniform(3.4,7); H=tr.uniform(9,24)+y*.17; q=P(); q.box((w,d,H),(0,0,H/2),T[i%4],bev=.12)
    if tr.random()<.6: q.box((w*.7,d*.7,H*.16),(0,0,H*1.07),T[(i+1)%4],bev=.1)
    if tr.random()<.6: q.box((w*1.02,d*1.02,.16),(0,0,H*tr.uniform(.6,1)),[cy,mg,am][i%3],bev=.04)
    q.obj('tw',(x,y,-13))
mm=glow('moon','#ff8fd0',1.25); nt=mm.node_tree; e_=[n for n in nt.nodes if n.type=='EMISSION'][0]; tc=nt.nodes.new('ShaderNodeTexCoord'); sx_=nt.nodes.new('ShaderNodeSeparateXYZ'); nt.links.new(tc.outputs['Object'],sx_.inputs[0]); mr=nt.nodes.new('ShaderNodeMapRange'); nt.links.new(sx_.outputs[2],mr.inputs[0]); mr.inputs[1].default_value=-24; mr.inputs[2].default_value=26; rp=nt.nodes.new('ShaderNodeValToRGB'); nt.links.new(mr.outputs[0],rp.inputs[0]); rp.color_ramp.elements[0].color=(*C('#ff3f9e'),1); rp.color_ramp.elements[1].color=(*C('#ffd79a'),1); nt.links.new(rp.outputs[0],e_.inputs[0])
moon=P(); moon.sph((27,27,27),(0,0,0),mm,seg=72); moon.obj('moon',(0,330,17))
rg=P(); 
for y,s in((36,1.0),(52,1.0),(70,1.0)): rg.tor(5.6*s,.16,(0,y,2.6),mg if y!=52 else cy,rot=(90,0,0),n=72,k=10); rg.tor(5.85*s,.3,(0,y+.12,2.6),dark,rot=(90,0,0),n=72,k=10)
rg.obj('rings')
sg=P()
for x,y,z,t,m,s in((-6.0,25,5.3,'הליל',mg,1.6),(6.6,31,6.8,'ןואינ',cy,1.8)): sg.box((len(t)*s*.62,.2,s*1.15),(x,y,z),dark,bev=.06); sg.text(t,s,.04,(x,y-.16,z),m,bev=.02,font='SecularOne')
sg.obj('signs')
for y in(10,14,19,26): point((-3,y,3),70,'#3fd8ff',.8); point((3,y+2,3),80,'#ff3fae',.8)
area((0,-9,8),(0,0,1),5,130,'#b9c8ff'); area((-6,1,4),(0,0,1),3,230,'#35d5ff'); area((6,2,4),(0,0,1),3,260,'#ff4fb8'); area((0,8,11),(0,17,0),5,520,'#e6dcff')
hz=soft('haze','#8a5cff',.7,.10)
for _ in range(16): puff((R.uniform(-3.6,3.6),R.uniform(24,60),.2),R.uniform(.7,1.3),hz,4)
