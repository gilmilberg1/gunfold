"""Renders the neon street once, from the game camera, with nobody on it. The game draws it behind the live 3D characters."""
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from neon_scene import *
OUT,H,SPP=sys.argv[1],int(sys.argv[2]),int(sys.argv[3])
# studio lights would show up as pale boxes in the wet road; keep only the city's own reflections there
for o in bpy.context.scene.objects:
    if o.type=='LIGHT' and o.data.type in('AREA','SUN'): o.visible_glossy=False
for x,y,c in((-2.9,3.5,'#3fd8ff'),(3.0,1.5,'#ff3fae'),(-2.6,-3.5,'#3f7aff')): point((x,y,3),70,c,.8)
# wider and taller than the game view (54 degrees) so wide screens and camera shake never show an edge
cam((0,-9.9,8.1),(0,8.0,.55),58); render(OUT,int(H*.62),H,SPP,.3)
