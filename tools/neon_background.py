"""Renders the neon street once, from the game camera, with nobody on it. The game draws it behind the live 3D characters."""
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from neon_scene import *
OUT,H,SPP=sys.argv[1],int(sys.argv[2]),int(sys.argv[3])
# studio lights would show up as pale boxes in the wet road; keep only the city's own reflections there
for o in bpy.context.scene.objects:
    if o.type=='LIGHT': o.visible_glossy=False
# tall neon tubes just out of view: the wet road shows them as long streaks
for k,(x,y,c,e,h) in enumerate(((-5.4,2,'#24e4ff',5,5),(5.4,4,'#ff2fa0',5,5),(-5.6,9,'#7a5cff',5,6),(5.6,12,'#ff5ac0',4,6),(-5.8,17,'#24e4ff',4,7),(5.8,21,'#ff8a3a',4,7),(-6,27,'#ff2fa0',4,8),(6,32,'#24e4ff',4,8),(5.2,-2.5,'#7a5cff',4,4),(-5.2,-3.5,'#2f7aff',4,4))):
    q=P(); q.cyl(.3,.3,h*3,(0,0,h*1.5+1),glow(f'tube{k}',c,e*.95),bev=0,seg=12); o=q.obj('tube',(x,y,0)); o.visible_camera=False; o.visible_diffuse=False
# wider and taller than the game view (54 degrees) so wide screens and camera shake never show an edge
cam((0,-9.9,8.1),(0,8.0,.55),58); render(OUT,int(H*.62),H,SPP,.3)
