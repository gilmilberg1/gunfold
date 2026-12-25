"""The two paintings behind the STEEL menus: gil's bridge with the horde, one of them grown over the bridge, and the commando. paint.py OUT"""
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from back import *
O=sys.argv[1]
def keep(a,n): Image.fromarray((np.clip(a,0,1)*255+.5).astype('uint8')).save(f'{O}/{n}.webp',quality=92,method=6); print(n)
a=bridge(1.12,.5,.02); a=a*np.array([.80,.74,.76]); a=glow(a,360,600,330,300,(1,.38,.10),.72); a=smoke(a,330,900,(.16,.09,.07),.7,3)
a=figure(a,D(174),372,1170,830,shade=.86,rim=[(-5,4,(1,.50,.16),1.7),(5,3,(1,.35,.10),1.0)],low=(720,950),sharp=90)
a=glow(a,360,840,420,130,(1,.42,.12),.5); a=smoke(a,720,970,(.30,.15,.09),.8,7,1.3); a=horde(a,[(880,150,9,250,.35),(925,190,8,290,.18),(985,240,6,330,.06)]); a=smoke(a,900,1070,(.13,.08,.06),.7,11,1.5)
a=figure(a,A(80),215,1540,830,shade=.92,rim=[(-5,5,(1,.58,.24),1.5),(4,3,(.45,.65,1.),.7)],sharp=110)
yy=np.mgrid[0:H,0:W][0]; a*=(1-.80*np.clip((yy-1080)/330,0,1))[...,None]; keep(grade(embers(a,40,5)),'back')
b=bridge(1.05,.5,.0)*np.array([.60,.50,.50]); b=glow(b,360,420,420,300,(.8,.10,.02),.55); b=horde(b,[(560,150,8,200,.3),(700,230,6,260,.15),(900,350,4,300,.05)]); b=figure(b,D(170),120,1500,640,shade=.8,rim=[(4,3,(1,.4,.1),1.4)],sharp=60); b=figure(b,D(186),600,1560,680,shade=.8,rim=[(-4,3,(1,.4,.1),1.4)],sharp=60); b=N.gaussian_filter(b,(2.5,2.5,0)); keep(grade(embers(b*.62,40,9),1.1),'back_end')
