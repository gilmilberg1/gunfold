"""Bakes how each neon material looks from every angle, lit by the real scene, into a 4x4 sheet of spheres.
The game looks colours up by surface direction, which is as cheap as a phone can shade."""
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from neon_scene import *
import numpy as np, time
from PIL import Image
OUT,N,SPP=sys.argv[1],int(sys.argv[2]),int(sys.argv[3])
JB=jelly('jb','#ff5a3c','#8a0f6a','#ffc08a',0)
CREW=(0,0,1.0); HORDE=(0,13.5,.9)
T=[(J[0],HORDE),(J[1],HORDE),(J[3],HORDE),(JB,HORDE),(white,CREW),(dark,CREW),(grey,CREW),(orange,CREW),(eyew,HORDE),(pup,HORDE),(mouth,HORDE),(tooth,HORDE),(white,(2,7.6,1)),(dark,(2,7.6,1)),(orange,(2,7.6,1)),(grey,(2,7.6,1))]
s=bpy.context.scene; d=(Vector((0,8.0,.55))-Vector((0,-9.9,8.1))).normalized()
c=bpy.data.cameras.new('m'); c.type='ORTHO'; c.ortho_scale=1.15*1.03; co=bpy.data.objects.new('m',c); s.collection.objects.link(co); s.camera=co
co.rotation_euler=d.to_track_quat('-Z','Y').to_euler(); c.clip_start=.01
sheet=np.zeros((N*4,N*4,3),np.float32); t0=time.time(); only=[int(x) for x in sys.argv[4].split(',')] if len(sys.argv)>4 else range(16)
for i in only:
    m,(x,y,z)=T[i]
    b=bmesh.new(); bmesh.ops.create_uvsphere(b,u_segments=96,v_segments=64,radius=.575); bmesh.ops.translate(b,verts=b.verts[:],vec=(0,0,.575)); q=P(); q._add(b,m,Matrix.Identity(4)); o=q.obj('ball',(x,y,z-.575+.3))
    co.location=Vector((x,y,z+.3))-d*2.2; c.clip_end=2.2+.0
    f=f'/tmp/mc_{i}.png'; render(f,N,N,SPP,.3); a=np.asarray(Image.open(f)).astype(np.float32); a/=65535. if a.max()>255 else 255.
    sheet[(i//4)*N:(i//4+1)*N,(i%4)*N:(i%4+1)*N]=a[...,:3]; bpy.data.objects.remove(o)
# the game has no light bouncing between characters, so lift what that would have lit
def lift(i,g,k,tint=(1,1,1)):
    q=sheet[(i//4)*N:(i//4+1)*N,(i%4)*N:(i%4+1)*N]; q[:]=np.clip(q,0,1)**g*k*np.array(tint)
if len(sys.argv)<=4:
    for i in range(4): lift(i,.82,1.08)
    lift(4,.62,1.06,(.93,1.03,1.06)); lift(12,.8,1.05); lift(5,.85,1.1); lift(6,.8,1.15); lift(7,.85,1.1)
    np.save('/tmp/sheet.npy',sheet)
Image.fromarray((np.clip(sheet,0,1)*255).astype('uint8')).save(OUT); print('done',round(time.time()-t0))
