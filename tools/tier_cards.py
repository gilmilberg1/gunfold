"""The simpler fighters filmed the way the commando is: a sheet of a run seen from behind, in the light of the stormy bridge. STYLE=a tier_cards.py RANK OUT.png"""
import sys,os; os.environ.setdefault('STYLE','a'); sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from crowdify import *
import math,numpy as np
from PIL import Image
rank,out_=int(sys.argv[1]),sys.argv[2]; N_=20; CELL=(144,336)
lamps(); s=bpy.context.scene
for o in [o for o in s.objects if o.type=='LIGHT']: bpy.data.objects.remove(o)
def lamp(kind,energy,color,frm,size=.02):
    l=bpy.data.lights.new(kind,kind); l.energy=energy; l.color=color; 
    if kind=='SUN': l.angle=size
    else: l.size=size
    o=bpy.data.objects.new(kind,l); o.location=frm; o.rotation_euler=(Vector((0,0,.9))-Vector(frm)).to_track_quat('-Z','Y').to_euler(); s.collection.objects.link(o)
lamp('SUN',5.2,(1,.66,.38),(-6,-1.2,4.2),.04); lamp('AREA',230,(.62,.76,1),(4,-3.5,3.5),3.5); lamp('AREA',150,(1,.86,.72),(-1.5,-6,4.5),4)
w=bpy.data.worlds.new('w2'); s.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.42,.46,.54,1); w.node_tree.nodes['Background'].inputs[1].default_value=.55
h,wr,parts=build(rank); parts=list(parts)
if rank==2:                                 # a closed helmet: a smooth shell, a raised crest and a dark roll at the neck
    V_=h.V[:13380]; tp=V_[:,2].max(); m_=V_[V_[:,2]>tp-.2]; cy_=(m_[:,1].min()+m_[:,1].max())/2; g=P(); g.sph((.118,.142,.15),(0,cy_-.005,tp-.112),people.platem,seg=40); g.box((.03,.20,.05),(0,cy_-.05,tp+.012),people.black2,rot=(-18,0,0),bev=.012,seg=2); g.tor(.10,.03,(0,cy_-.01,tp-.235),people.black2,n=30,k=10); g.box((.11,.02,.05),(0,cy_-.147,tp-.12),people.black2,bev=.012,seg=2); g.box((.07,.012,.016),(0,cy_-.158,tp-.12),people.lampm,bev=.003,seg=1)
    for i in(-1,1): g.cyl(.045,.045,.03,(i*.118,cy_,tp-.13),people.black2,rot=(0,90,0),bev=.008,seg=20)
    parts.append((g.obj('shell'),'head',1.0))
base=dict(h.rot); wr.solid.hide_viewport=True
for p in parts:
    if p[0].name.startswith('gun_') and p[0].name!='gun_blaster': p[0].hide_render=True
wr.solid.hide_render=True
moving=[]                                   # every piece as plain points that follow the bones
for o,b,*_ in parts:
    if o.hide_render: continue
    h.pose(base); me,_x=evaluated(o); o.modifiers.clear(); o.data=me; r_,w_=rig(wr,o,b); r_=np.asarray(r_)
    if rank==2 and b is None: up=r_[:,2]>1.60; r_[up]=np.array([0,.03,1.62])+(r_[up]-np.array([0,.03,1.62]))*.55
    moving.append((o,r_,np.asarray(w_)))
seen_={o.name for o,_,_ in moving}
for o in s.objects:
    if o.type=='MESH' and o.name not in seen_: o.hide_render=True
def put_pose():
    for o,r_,w_ in moving:
        q=h.skin(r_,w_); m=np.linalg.inv(np.array(o.matrix_world)); q=q@m[:3,:3].T+m[:3,3]; o.data.vertices.foreach_set('co',q.astype(np.float32).ravel()); o.data.update()
top=2.05; pit=math.radians(22); W,H=.92,.92*336/144; c=bpy.data.cameras.new('c'); c.type='ORTHO'; c.ortho_scale=H; co=bpy.data.objects.new('c',c); mid=.90; co.location=(0,-8*math.cos(pit),mid+8*math.sin(pit)); co.rotation_euler=(math.pi/2-pit,0,0); s.collection.objects.link(co); s.camera=co
s.render.engine='CYCLES'; s.cycles.samples=int(os.environ.get('SPP','20')); s.cycles.use_denoising=True; s.cycles.max_bounces=3; s.render.film_transparent=True; s.render.resolution_x=CELL[0]*2; s.render.resolution_y=CELL[1]*2; s.view_settings.view_transform='Standard'; s.view_settings.look='None'; s.view_settings.exposure=float(os.environ.get('EXPO','0')); s.render.image_settings.file_format='PNG'; s.render.image_settings.color_mode='RGBA'
S=np.zeros((672,1440,4),np.float32); todo=range(N_) if len(sys.argv)<4 else [int(sys.argv[3])]
for i in todo:
    run_pose(h,base,i/N_); put_pose(); f=f'/tmp/tier_{rank}_{i:02d}.png'; s.render.filepath=f; bpy.ops.render.render(write_still=True)
    im=np.asarray(Image.open(f).convert('RGBA')).astype(np.float32); im[...,:3]*=im[...,3:]/255; q=np.stack([np.asarray(Image.fromarray(im[...,k]).resize(CELL,Image.LANCZOS)) for k in range(4)],-1); S[i//10*336:i//10*336+336,i%10*144:i%10*144+144]=np.clip(q,0,255); print(i,flush=True)
from scipy import ndimage as ND
al=S[...,3:]/255; rgb=S[...,:3]/np.maximum(al,1e-3); ins=(al[...,0]>.6).astype(np.float32); wt=ND.gaussian_filter(ins,3)+1e-6; fl=np.stack([ND.gaussian_filter(rgb[...,k]*ins,3)/wt for k in range(3)],-1); rgb=np.where(al>.3,rgb,fl)
Image.fromarray(np.clip(np.concatenate([rgb,al*255],-1),0,255).astype(np.uint8)).save(out_); print('sheet',out_)
