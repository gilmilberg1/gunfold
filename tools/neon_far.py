"""The part of the neon city that is too far away to move: sky, moon and the distant skyline. usage: neon_far.py OUT HEIGHT SAMPLES"""
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from neon_lib import *
OUT,HH,SPP=sys.argv[1],int(sys.argv[2]),int(sys.argv[3])
kit.FOG.update(col='#4a2496',start=60,end=300,mx=.9,p=.8); lights()
T=[tower_mat(i+20,a,b) for i,(a,b) in enumerate((('#ffc46a','#52d8ff'),('#ff6ac0','#7aa0ff'),('#ffd9a0','#ff7ab8'),('#6af0ff','#c08aff')))]
tr=random.Random(8)
for i in range(190):
    y=tr.uniform(95,250); sx=tr.choice((-1,1)); x=sx*(7+y*.05+tr.uniform(0,95)); w=tr.uniform(5,11); H=tr.uniform(24,52)+y*.12+(abs(x)*.12); q=P(); q.box((w,w,H),(0,0,H/2),T[i%4],bev=.15)
    if tr.random()<.5: q.box((w*.65,w*.65,H*.16),(0,0,H*1.07),T[(i+1)%4],bev=.1)
    if tr.random()<.5: q.box((w*1.02,w*1.02,.3),(0,0,H*tr.uniform(.6,1)),[cy,mg,am][i%3],bev=.04)
    q.obj('tw',(x,y,-16))
mm=glow('moon','#ff8fd0',1.25); nt=mm.node_tree; e_=[n for n in nt.nodes if n.type=='EMISSION'][0]; tc=nt.nodes.new('ShaderNodeTexCoord'); sx_=nt.nodes.new('ShaderNodeSeparateXYZ'); nt.links.new(tc.outputs['Object'],sx_.inputs[0]); mr=nt.nodes.new('ShaderNodeMapRange'); nt.links.new(sx_.outputs[2],mr.inputs[0]); mr.inputs[1].default_value=-24; mr.inputs[2].default_value=26; rp=nt.nodes.new('ShaderNodeValToRGB'); nt.links.new(mr.outputs[0],rp.inputs[0]); rp.color_ramp.elements[0].color=(*C('#ff3f9e'),1); rp.color_ramp.elements[1].color=(*C('#ffd79a'),1); nt.links.new(rp.outputs[0],e_.inputs[0])
moon=P(); moon.sph((29,29,29),(0,0,0),mm,seg=96); moon.obj('moon',(0,330,17))
cam((0,-9.9,8.1),(0,8.0,.55),58); render(OUT,int(HH*.62),HH,SPP,.3)
