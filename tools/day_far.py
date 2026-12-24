"""Daylight distance: sky, soft clouds and a few green islands. The horizon sits where the game's camera sees it."""
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from kit import *
import kit
W,H,SPP=int(sys.argv[2]),int(sys.argv[3]),int(sys.argv[4])
reset(); kit.FOG.clear(); R=random.Random(7)
cloudm=mat('cloud','#ffffff',.95,sss=.3,emit=.22,fog=False)
def cloud(loc,s,seed):
    rn=random.Random(seed); b=P()
    for i in range(13): x=rn.uniform(-1,1); r=(1-abs(x)*.6)*rn.uniform(.45,.8); b.sph((r,r,r*.9),(x*1.9,rn.uniform(-.35,.35),r*.5),cloudm,seg=14)
    blob(b,cloudm,.09,6).obj('cloud',loc,(0,0,rn.uniform(-15,15)),(s,s,s*.8))
sea=mat('sea','#1fb6d6',.35,fog=False); q=P(); q.box((3000,3000,.1),(0,900,-40),mat('sea2','#25bcd8',.5,emit=.35,fog=False),bev=0); q.obj('sea')
for i,(x,y,s) in enumerate(((-150,560,34),(60,700,30),(190,520,42),(-40,820,44),(-260,600,46),(300,640,44))): cloud((x,y,14+R.uniform(0,30)),s,i)
gr=mat('gr','#58c26a',.9,noise=(.06,.6,'#2f9c5c'),fog=False); sd=mat('sd','#f6dfa6',.9,fog=False)
for i,(x,y,r,h) in enumerate(((-120,420,46,30),(118,470,60,40),(-240,600,90,46),(20,760,70,24))):
    p=P(); p.sph((r*1.2,r*.8,6),(0,0,0),sd); p.sph((r,r*.65,h),(0,0,2),gr); p.sph((r*.55,r*.5,h*1.35),(r*.35,4,2),gr); p.obj('isl',(x,y,-40))
sky([(-1,'#9fe0f2'),(0,'#d8f4ff'),(.05,'#a9e0ff'),(.16,'#5cbcff'),(.5,'#2f93f2'),(1,'#1f6fe0')],1.0,[(-1,'#fff4e2'),(0,'#eef8ff'),(1,'#a8d4ff')],.9)
sun((46,0,-38),3.6,'#fff0d2',3.0)
cam((0,-11,8.6),(0,-11+math.cos(math.radians(24)),8.6-math.sin(math.radians(24))),66); render(sys.argv[1],W,H,SPP,-.05)
