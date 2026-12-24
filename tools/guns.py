"""The weapons, shared by every world. Materials go by name, so each world paints them its own way."""
from kit import *
from neon_lib import white,dark,grey,orange,cy,mg,am
def hold(g,gun,rx,rz):
    """puts a weapon into the hands of a character whose gun line runs through x=rx, z=rz"""
    if gun=='blaster':
        g.box((.12,.5,.17),(rx,.34,rz),white,bev=.045,seg=4,taper=(.75,.95)); g.box((.09,.34,.1),(rx,.72,rz),dark,bev=.03); g.box((.13,.4,.03),(rx,.38,rz),cy,bev=0); g.cyl(.05,.05,.14,(rx,.94,rz),grey,rot=(90,0,0),bev=.012); g.cyl(.036,.036,.02,(rx,1.015,rz),cy,rot=(90,0,0),bev=0)
        for y in(.62,.7,.78): g.tor(.06,.014,(rx,y,rz),cy,rot=(90,0,0),n=18,k=8)
        g.box((.05,.18,.05),(rx,.34,rz+.12),dark,bev=.02); g.box((.07,.09,.17),(rx,.34,rz-.15),orange,rot=(10,0,0),bev=.025)
    elif gun=='rapid':                               # three short barrels
        g.box((.2,.46,.2),(rx,.34,rz),white,bev=.06,seg=4,taper=(.8,.95)); g.box((.21,.3,.04),(rx,.36,rz+.02),orange,bev=0); g.cyl(.12,.12,.12,(rx,.62,rz),dark,rot=(90,0,0),bev=.02,seg=14)
        for a in range(3):
            t=a*2.094+.52; g.cyl(.04,.04,.42,(rx+.07*math.cos(t),.86,rz+.07*math.sin(t)),grey,rot=(90,0,0),bev=.0,seg=10); g.cyl(.03,.03,.02,(rx+.07*math.cos(t),1.08,rz+.07*math.sin(t)),mg,rot=(90,0,0),bev=0,seg=8)
        g.tor(.13,.018,(rx,.72,rz),mg,rot=(90,0,0),n=18,k=8); g.cyl(.1,.1,.16,(rx,.3,rz+.17),orange,rot=(90,0,0),bev=.02,seg=14)
    elif gun=='scatter': g.merge(scatter_gun(),M((rx,.46,rz+.02),(0,0,0),(.56,.56,.56)))
    else: g.merge(cannon(),M((rx+.02,.5,rz+.06),(0,0,0),(.52,.52,.52)))
def cannon():
    wq=P(); wq.box((.34,1.0,.38),(0,0,0),white,bev=.12,seg=5,taper=(.75,.95)); wq.box((.36,.6,.08),(0,-.02,.0),orange,bev=.03); wq.box((.26,.4,.26),(0,-.62,-.02),dark,bev=.08,seg=4); wq.box((.12,.14,.34),(0,-.35,-.3),dark,rot=(15,0,0),bev=.04)
    for sz in(-1,1): wq.box((.1,.95,.09),(0,.85,sz*.13),grey,bev=.03); wq.box((.12,.8,.036),(0,.85,sz*.08),am,bev=0)
    wq.sph((.1,.3,.1),(0,.72,0),am,seg=14)
    for yy in(.5,.8,1.1): wq.tor(.2,.035,(0,yy,0),dark,rot=(90,0,0),n=24,k=8)
    wq.cyl(.14,.14,.3,(0,.0,.28),grey,rot=(90,0,0),bev=.04); wq.cyl(.1,.1,.31,(0,.0,.28),am,rot=(90,0,0),bev=.0); return wq
def rapid_gun():
    g=P(); g.box((.4,.95,.42),(0,0,0),white,bev=.12,seg=5,taper=(.8,.95)); g.box((.42,.6,.09),(0,.02,.04),orange,bev=0); g.box((.26,.4,.26),(0,-.6,-.03),dark,bev=.08,seg=4); g.cyl(.25,.25,.24,(0,.58,0),dark,rot=(90,0,0),bev=.04,seg=20); g.box((.12,.14,.34),(0,-.3,-.32),dark,rot=(15,0,0),bev=.04)
    for a in range(3):
        t=a*2.094+.52; x,z=.145*math.cos(t),.145*math.sin(t); g.cyl(.085,.085,.9,(x,1.08,z),grey,rot=(90,0,0),bev=.02,seg=14); g.cyl(.06,.06,.03,(x,1.55,z),mg,rot=(90,0,0),bev=0,seg=12)
    g.tor(.27,.04,(0,.8,0),mg,rot=(90,0,0),n=24,k=8); g.tor(.26,.035,(0,1.25,0),dark,rot=(90,0,0),n=24,k=8); g.cyl(.2,.2,.34,(0,-.05,.34),orange,rot=(90,0,0),bev=.05,seg=20); return g
def scatter_gun():
    """three wide mouths side by side"""
    g=P(); g.box((.62,.8,.34),(0,0,0),white,bev=.12,seg=5,taper=(.85,.95)); g.box((.64,.5,.08),(0,0,.03),orange,bev=0); g.box((.26,.4,.24),(0,-.55,-.03),dark,bev=.08,seg=4); g.box((.12,.14,.32),(0,-.28,-.3),dark,rot=(15,0,0),bev=.04)
    for i in(-1,0,1):
        t=math.radians(-i*13); x=i*.2+math.sin(-t)*.55; y=.4+math.cos(t)*.45
        g.cyl(.1,.15,.8,(x,y,0),grey,rot=(-90,0,-i*13),bev=.02,seg=16); g.tor(.15,.035,(i*.2+math.sin(-t)*.95,.4+math.cos(t)*.83,0),am,rot=(90,0,-i*13),n=18,k=8); g.cyl(.11,.11,.03,(i*.2+math.sin(-t)*.94,.4+math.cos(t)*.84,0),am,rot=(90,0,-i*13),bev=0,seg=14)
    g.cyl(.17,.17,.3,(0,-.02,.26),orange,rot=(0,90,0),bev=.05,seg=18); return g
