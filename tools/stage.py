from kit import *
R=random.Random(4)
SQ=[(0,1.05),(-.98,.5),(.98,.5),(-.48,-.4),(.52,-.45),(-1.5,-.7),(1.52,-.65),(0,-1.5),(-1.0,-1.7),(1.03,-1.65)]
def star(p,loc,r,m,n=5,rot=(90,0,0)):
    pts=[]; k=R.random()*6
    for i in range(n*2): a=k+math.pi*i/n; q=r*(1 if i%2==0 else .42)*R.uniform(.8,1.1); pts.append((q*math.cos(a),q*math.sin(a)))
    p.poly(pts,.03,loc,m,rot=rot,bev=0)
def puff(loc,r,m,n=6):
    p=P()
    for _ in range(n): q=r*R.uniform(.4,.9); p.sph((q,q,q),(R.uniform(-r,r)*.7,R.uniform(-r,r)*.7,R.uniform(-.2,r)),m,seg=14)
    p.obj('puff',loc)
def squad(meshes,muzzle,tracer,flash,z=.05,sc=1,length=1.1,th=.055,fl_r=.24,every=2):
    pp=P(); fl=P(); pts=[]
    for i,(x,y) in enumerate(SQ):
        a=R.uniform(-5,5); put(meshes[i%len(meshes)],(x,y,z),(0,0,a),sc)
        mz=Vector((x,y,z))+Euler((0,0,math.radians(a))).to_matrix()@(Vector(muzzle)*sc); tx=Vector((x*1.45+R.uniform(-.5,.5),R.uniform(12,17),.8))
        for k in range(2):
            d=tx-mz; u=d.normalized(); c=mz+d*(R.uniform(.08,.4) if k==0 else R.uniform(.45,.85))
            if (c.x<0 and 4.6<c.y<8.6) or (c.x>1 and 4.2<c.y<8.2): continue
            pp.tube([c,c+u*length],[th*.3,th],tracer,k=8,sub=2)
        if i%every==0: star(fl,mz+Vector((0,.12,0)),fl_r,flash,6); star(fl,mz+Vector((0,.2,0)),fl_r*.55,flash,5,(20,0,0))
        pts.append(mz)
    pp.obj('tracers'); fl.obj('flashes'); return pts
def horde(meshes,seed=12,x=3.3,y0=9.8,y1=50,step=1.06,boss=(22.4,1.9,2.3),z=.05,sc=(.86,1.12),lean=6,hop=.12):
    rn=random.Random(seed); n=0
    def dens(a,y): return .3 if y<11 else .55 if y<13.5 else .97
    for a,y in crowd(rn,x,y0,y1,step,dens):
        if (a>0 and y<11.8) or (boss and abs(a)<boss[1] and boss[0]-boss[2]-.6<y<boss[0]+boss[2]*.7): continue
        put(rn.choice(meshes),(a,y,z+rn.choice((0,0,0,hop))),(rn.uniform(-lean,lean),0,rn.uniform(-16,16)+a*3),rn.uniform(*sc)); n+=1
    print('monsters',n); return n
def gamecam(): return cam((0,-9.9,8.1),(0,8.0,.55),54)
GATE=(-1.78,8.3); WPN=(2.0,7.6)
