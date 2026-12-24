"""App icon: one jelly monster on a neon ring. usage: neon_icon.py OUT SIZE SAMPLES"""
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from neon_lib import *
OUT,N,SPP=sys.argv[1],int(sys.argv[2]),int(sys.argv[3])
kit.FOG.update(start=900,end=1000)
sky([(-1,'#1a0f5c'),(0,'#4a1f9c'),(1,'#120a45')],1.0,[(-1,'#1a1040'),(0,'#5a35b0'),(1,'#5a7cff')],.7)
bk=P(); bk.box((30,.2,30),(0,5,0),mat('bk','#2a1470',.6),bev=0); bk.obj('bk')
r=P(); r.tor(1.42,.1,(0,1.2,.82),cy,rot=(90,0,0),n=96,k=16); r.obj('r')
put(slime(0,J[0],0).mesh('s'),(.02,0,.02),(0,0,-8),1.22)
area((-4,-3,3),(0,0,.8),3,240,'#52d8ff'); area((4,-1,3),(0,0,.8),3,240,'#ff6fd0'); area((0,-5,5),(0,0,.8),3,260,'#ffffff')
cam((0,-6.2,1.35),(0,0,.82),30.5); render(OUT,N,N,SPP,.35)
