"""Daylight version of the sheet of spheres: a bright sun, a blue sky and light bouncing off the road."""
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from kit import *
import kit, numpy as np, time
from PIL import Image
OUT,N,SPP=sys.argv[1],int(sys.argv[2]),int(sys.argv[3])
reset(); kit.FOG.clear()
def V(n,c,**k): return mat(n,c,k.pop('rough',.3),coat=k.pop('coat',.45),sss=k.pop('sss',.08),fog=False,**k)
def furm(n,c,lo): return mat(n,c,.8,sss=.15,sheen=.6,grad=.55,gz=(.05,.75),gcol=lo,fog=False)
T=[furm('f0','#ff4338','#8e1030'),furm('f1','#8a48f2','#3a1590'),furm('f2','#ff8a12','#b03a08'),furm('f3','#6a2ce0','#2a0c80'),V('w','#f8f5ee',rough=.35),V('t','#0fbab4'),V('g','#7c86a8'),V('o','#ff6f12'),
 mat('ey','#ffffff',.1,coat=1,emit=.25,fog=False),mat('pu','#150a28',.06,coat=1,fog=False),mat('mo','#6e1230',.5,fog=False),V('ho','#ffe6ae',rough=.4),V('pw','#fbf8f0',rough=.4),V('pb','#1d73ea'),V('po','#ff7a1c'),V('pt','#12b5b0')]
sky([(-1,'#cfeeff'),(0,'#d6f1ff'),(1,'#4aa8ff')],1.0,[(-1,'#ffe9cf'),(-.05,'#fff4e2'),(.05,'#e4f4ff'),(1,'#9fd0ff')],.95)
sun((44,0,-36),3.6,'#fff0d2',3.0); sun((70,0,150),.9,'#cfe6ff',8)
q=P(); q.box((40,40,.1),(0,0,-.06),mat('fl','#e9dcc4',.8,fog=False),bev=0); q.obj('floor').visible_camera=False
s=bpy.context.scene; d=Vector((0,math.cos(math.radians(24)),-math.sin(math.radians(24))))
c=bpy.data.cameras.new('m'); c.type='ORTHO'; c.ortho_scale=1.15*1.03; co=bpy.data.objects.new('m',c); s.collection.objects.link(co); s.camera=co
co.rotation_euler=d.to_track_quat('-Z','Y').to_euler(); c.clip_start=.01; c.clip_end=2.2
sheet=np.zeros((N*4,N*4,3),np.float32); t0=time.time()
for i,m in enumerate(T):
    b=bmesh.new(); bmesh.ops.create_uvsphere(b,u_segments=96,v_segments=64,radius=.575); bmesh.ops.translate(b,verts=b.verts[:],vec=(0,0,.575)); q=P(); q._add(b,m,Matrix.Identity(4)); o=q.obj('ball',(0,0,.12))
    co.location=Vector((0,0,.695))-d*2.2; f=f'/tmp/day/mc_{i}.png'; render(f,N,N,SPP,.0); a=np.asarray(Image.open(f)).astype(np.float32); a/=65535. if a.max()>255 else 255.
    sheet[(i//4)*N:(i//4+1)*N,(i%4)*N:(i%4+1)*N]=a[...,:3]; bpy.data.objects.remove(o)
np.save('/tmp/day/sheet.npy',sheet)
Image.fromarray((np.clip(sheet,0,1)*255).astype('uint8')).save(OUT); print('done',round(time.time()-t0))
