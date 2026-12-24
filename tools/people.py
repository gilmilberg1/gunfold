"""The squad, dressed on human.py bodies. build(rank) makes the detailed figure as a list of (object, bone or None, share of the triangles).
people.py sheet RANK OUT shows it from behind and from the front."""
import sys,os; os.environ.setdefault('STYLE','a'); sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from dress import *
def hold(h,gun=(.12,.3,1.27),wide=4):
    """standing with a rifle at the ready"""
    r={}; gx,gy,gz=gun; r['upperleg.L']=H.turn('Y',-wide); r['upperleg.R']=H.turn('Y',wide); r['neck01']=H.turn('X',-4)
    h.reach(r,'R',(gx+.05,gy-.2,gz-.09),(.75,-.55,-.75)); h.reach(r,'L',(gx-.1,gy+.13,gz-.06),(-.75,.1,-1)); h.fist(r,'R'); h.fist(r,'L'); h.pose(r); return r
def ring(w,z,part=lambda p:True,dz=.02):
    q=np.array([p for p,r in zip(w.P[15328:18002],w.R[15328:18002]) if abs(r[2]-z)<dz and abs(r[0])<.24 and part(r)]); return q.min(0),q.max(0)
def rifle2(g,x,y,z,s=1.0):
    """a compact carbine of our own; y is the middle of the receiver"""
    B=lambda sz,l,m_,rot=(0,0,0),bev=.004,**k: g.box(tuple(q*s for q in sz),(x+l[0]*s,y+l[1]*s,z+l[2]*s),m_,rot=rot,bev=bev*s,seg=2,**k)
    Y=lambda r,h,l,m_,seg=16,r2=None: g.cyl(r*s,(r2 or r)*s,h*s,(x+l[0]*s,y+l[1]*s,z+l[2]*s),m_,rot=(90,0,0),bev=0,seg=seg)
    B((.046,.24,.06),(0,0,0),gk); B((.05,.22,.045),(0,.01,.048),gk); B((.05,.24,.06),(0,.24,.03),gt,taper=(.9,1)); Y(.011,.24,(0,.47,.035),gk); Y(.018,.075,(0,.6,.035),gk); Y(.02,.012,(0,.565,.035),gk)
    for i in range(9): B((.03,.012,.012),(0,-.08+i*.052,.078),gk,bev=.001)
    for i in(-1,1):
        for j in range(4): B((.004,.03,.014),(i*.0255,.17+j*.045,.035),black2,bev=0)
    B((.036,.062,.15),(0,.07,-.095),gt,(-14,0,0)); B((.038,.058,.012),(0,.052,-.168),black2,(-14,0,0)); B((.034,.045,.1),(0,-.09,-.07),gt,(20,0,0)); B((.012,.07,.012),(0,-.035,-.05),gk); Y(.014,.12,(0,-.17,.03),gk); B((.036,.13,.09),(0,-.27,.005),gt,taper=(1,.8)); B((.04,.018,.105),(0,-.342,.0),black2)
    B((.034,.09,.03),(0,.03,.1),gk); Y(.024,.1,(0,.03,.128),gk); Y(.021,.004,(0,-.022,.128),lens2,r2=.021); B((.03,.05,.03),(0,.3,-.02),black2); Y(.012,.07,(.034,.33,.035),gk)
def pouch(g,c,sz,m_,rz=0,flap=True):
    x,y,z=c; a,b,h=sz; X=M((x,y,z),(0,0,rz)); g.X=X; g.box((a,b,h),(0,0,0),m_,bev=min(a,b)*.22,seg=3,taper=(.94,.9))
    if flap: g.box((a*1.04,b*1.12,h*.34),(0,0,h*.36),m_,bev=min(a,b)*.2,seg=3); g.box((a*.22,.006,h*.3),(0,b*.56*(1 if c[1]>0 else -1),h*.18),web,bev=0)
    g.X=Matrix.Identity(4)
def mats(rank):
    global gk,gt,black2,lens2,web,skin_,shirt,pants,vestm,packm,helmm,bootm,solem,glovem,brassm,platem,suitm,lampm,beretm,cigarm,ashm
    gk=stuff('gk',['#2b2e33'],.38,edge=.8,metal=.6,ecol='#a9adb2',stain=.2); gt=stuff('gt',['#6f6350'],.55,edge=.6,ecol='#a89a80'); black2=stuff('black2',['#17191c'],.7,edge=.3); lens2=mat('lens2','#173a52',.05,coat=1,fog=False); web=stuff('web',['#4e4a38'],.9,weave=700,wb=.6); solem=stuff('solem',['#14130f'],.9,dz=.12)
    bootm=stuff('bootm',['#4a3826'],.55,edge=.7,ecol='#a08a68',dz=.24,bump2=(60,.4,.004)); brassm=stuff('brassm',['#c8923a'],.3,metal=.8,edge=.4)
    skin_=stuff('skin_',[{1:'#c48a68',2:'#c48a68',3:'#b9785a'}[rank]],.45,weave=300,wb=.2,stain=.0,bump2=(45,.25,.003))
    if rank==1: shirt=stuff('shirt',['#6f7355','#8d8a66','#4d5540','#a39b78'],.9,5,dz=0,bump2=(70,.2,.003)); pants=stuff('pants',['#6f7355','#8d8a66','#4d5540','#a39b78'],.9,5,dz=.75,bump2=(70,.2,.003)); vestm=stuff('vestm',['#5c5638'],.92,weave=600,wb=.7); packm=stuff('packm',['#6b6242','#5a5236'],.92,7,weave=600,wb=.7); helmm=stuff('helmm',['#666b4c','#84825e','#474e3a'],.8,7,edge=.3,weave=500)
def boots(w,out,high=.33):
    for s_ in 'LR':
        sg=-1 if s_=='L' else 1; q=P(); src=[f for f in H.FACES['body'] if all(w.h.V[i][2]<high and w.h.V[i][0]*sg>0 for i in f)]; o,_=mesh_obj(w.P,src,'bt',bootm); q.bm.from_mesh(o.data); q.mats=[bootm]; bpy.data.objects.remove(o)
        bm=q.bm; bmesh.ops.holes_fill(bm,edges=[e for e in bm.edges if e.is_boundary]); bm.normal_update()
        for v in bm.verts: v.co+=v.normal*(.013+.01*min(1,max(0,v.co.z-.1)/.12))
        k=blob(q,bootm,.007,12); bm=k.bm; lo=min(v.co.z for v in bm.verts); k.mats.append(solem); top=np.array([v.co for v in bm.verts if v.co.z>high-.03]); t=top.mean(0)
        for v in bm.verts:           # a flat sole with a heel, a little proud of the leather
            d=v.co.z-lo
            if d<.03: v.co.z=lo+max(0,d-.012); 
        bm.normal_update()
        for f in bm.faces:
            if f.calc_center_median().z<lo+.022: f.material_index=1
        for v in bm.verts:
            if v.co.z<lo+.022: v.co+=Vector((v.normal.x,v.normal.y,0))*.006
        rx=(top[:,0].max()-top[:,0].min())/2; k.tor(rx+.002,.009,(t[0],t[1],high-.004),web,n=24,k=8,sc=(1,(top[:,1].max()-top[:,1].min())/2/rx,1))
        for i in range(9): z_=lo+.085+.024*i; c=[v.co.y for v in bm.verts if abs(v.co.z-z_)<.012 and abs(v.co.x-t[0])<.05]; k.box((.05,.008,.006),(t[0]+sg*.012*max(0,4-i)/4,max(c)+.001,z_),black2,rot=(-20 if i<4 else 0,(-1)**i*14,0),bev=0) if c else None
        out.append((k.obj('boot'+s_),(f'foot.{s_}',f'lowerleg.{s_}'),1.0))
def build(rank=1):
    mats(rank); out=[]
    if rank==1:
        h=H.Human({**H.male('averagemuscle','averageweight'),'head/head-scale-vert-decr':.2},1.78); hold(h); w=Wearer(h); wl,wr=h.head['wrist.L'],h.head['wrist.R']; el,er=h.head['lowerarm.L'],h.head['lowerarm.R']
        out.append((w.garment('pants',lambda p:.24<p[2]<1.04,lambda p:1 if p[2]>.96 or p[2]<.315 else 0,pants,loose=lambda p:.002 if p[2]<.315 else .012+.01*(p[2]<.85),grow=.1),None,1.0))
        far=lambda p,a,b,t:(p-a)@(b-a)/((b-a)@(b-a))<t
        out.append((w.garment('shirt',lambda p:p[2]>.95 and p[2]<1.52 and far(p,el,wl,.22) and far(p,er,wr,.22),lambda p:1 if p[2]>1.47 or p[2]<1.0 or not(far(p,el,wl,.1) and far(p,er,wr,.1)) else 0,shirt,loose=.014,grow=.12),None,1.0))
        fc,sk_=split_skin(w,skin_,1.555,lambda p:not(far(p,el,wl,.05) and far(p,er,wr,.05))); out+=[(fc,None,.7),(sk_,None,.7)]
        boots(w,out)
        # rolled cuffs
        # load-bearing harness, belt, pack
        k=Kit('spine02'); a0,a1=ring(w,1.03); cy=(a0[1]+a1[1])/2; k.tor(1,.0,(0,0,-5),web) if 0 else None
        out.append((shell(w,'belt',lambda p:.985<p[2]<1.06 and abs(p[0])<.24,web,.022,.008),'root',.5))
        out.append((shell(w,'vest',lambda p:1.1<p[2]<1.5 and abs(p[0])<.17+.0*(p[2]>1.3) and not(p[2]>1.42 and abs(p[0])<.075) and not (abs(p[0])<.05 and p[2]>1.36),vestm,.02,.014,smooth=2),'spine02',1.0))
        b0,b1=ring(w,1.25); f_=b1[1]+.03; bk=b0[1]-.03
        for i in(-1,0,1): pouch(k,(i*.085,f_+.012,1.17),(.07,.04,.13),vestm)
        for i in(-1,1): pouch(k,(i*.17,cy+.0,1.05),(.07,.1,.13),vestm,90)
        # the pack is what the player looks at
        pk=P(); pk.box((.27,.15,.36),(0,bk-.075,1.27),packm,bev=.05,seg=4,taper=(.9,.88)); pk=blob(pk,packm,.011,3,disp=(14,.008)); pk.box((.21,.055,.17),(0,bk-.165,1.19),packm,bev=.022,seg=3,taper=(.92,.85)); pk.box((.225,.07,.05),(0,bk-.16,1.29),packm,bev=.018,seg=3); pk.cyl(.056,.056,.31,(0,bk-.07,1.49),gt2,rot=(0,90,0),bev=.012,seg=18)
        for i in(-1,1): pk.box((.024,.165,.008),(i*.075,bk-.078,1.455),web,bev=0); pk.box((.024,.008,.3),(i*.075,bk-.154,1.3),web,bev=0); pk.tor(.06,.007,(i*.09,bk-.07,1.49),web,n=20,k=6,rot=(0,90,0)); pk.box((.03,.012,.03),(i*.075,bk-.2,1.255),black2,bev=.003); pouch(pk,(i*.165,bk-.07,1.2),(.05,.1,.17),packm)
        pk.box((.07,.006,.035),(0,bk-.1955,1.2),gt,bev=0)
        out+=[(k.obj('kit'),'spine02',.8),(pk.obj('pack'),'spine01',1.2)]
        out.append((helmet(w,helmm),'head',1.2)); hk=P(); hc=w.P[[i for i in range(13380) if w.R[i][2]>1.68]].mean(0); 
        out.append((hk_strap(w),'head',.5))
    g=P(); rifle2(g,.12,.3,1.27); out.append((g.obj('gun'),'gun',1.0)); return h,w,out
def helmet(w,m_,low=0):
    hd=w.h; top=hd.V[:13380,2].max(); brow=top-.098
    keep=lambda p:p[2]>brow-.035*max(0,min(1,(.06-(p[1]-(.045)))/.12))-.02*(p[1]<-.0) 
    q=P(); o=shell(w,'hl',keep,m_,.016,.012,0,'body',2); q.bm.from_mesh(o.data); q.mats=[m_]; bpy.data.objects.remove(o); k=blob(q,m_,.007,14)
    c=np.array([v.co for v in k.bm.verts]); a0,a1=c.min(0),c.max(0); cx,cy=0,(a0[1]+a1[1])/2; lo=a0[2]
    for i in(-1,1):
        x=max(abs(v.co.x) for v in k.bm.verts if abs(v.co.z-(brow+.012))<.01); k.box((.014,.13,.024),(i*(x-.0),cy-.01,brow+.012),black2,bev=.004); k.box((.012,.03,.04),(i*x,cy+.055,brow+.012),black2,bev=.003)
    fy=max(v.co.y for v in k.bm.verts if abs(v.co.z-(brow+.05))<.01); k.box((.045,.014,.05),(0,fy,brow+.05),black2,rot=(18,0,0),bev=.004); by=min(v.co.y for v in k.bm.verts if abs(v.co.z-(brow+.02))<.01); k.box((.075,.01,.045),(0,by-.002,brow+.025),web,rot=(-12,0,0),bev=.002); k.box((.05,.006,.02),(0,by-.009,brow+.027),gt,rot=(-12,0,0),bev=0)
    # elastic band round the cover
    pts=[]; 
    for i in range(28):
        t=i/28*2*math.pi; d=Vector((math.cos(t),math.sin(t),0)); r=max((Vector((v.co.x,v.co.y-cy,0)).dot(d) for v in k.bm.verts if abs(v.co.z-(brow+.038))<.008),default=.1); pts.append((d.x*(r+.001),cy+d.y*(r+.001),brow+.038))
    k.tube(pts+pts[:1],[.006]*29,web,k=6,sub=1); return k.obj('helmet')
def hk_strap(w):
    q=P(); top=w.h.V[:13380,2].max(); P_=w.P[:13380]
    for i in(-1,1):
        s_=[]
        for z in(top-.12,top-.155,top-.19,top-.215): c=[p for p in P_ if abs(p[2]-z)<.012 and p[0]*i>0 and abs(p[0])<.12]; m_=max(c,key=lambda p:p[0]*i-abs(p[1]-.05-.12*(top-.1-z))*.7); s_.append((m_[0]+i*.004,m_[1],z))
        q.tube(s_,[.008]*4,web,k=6,sub=4,flat=.4)
    return q.obj('strap')
gt2=None
if __name__=='__main__':
    gt2=stuff('gt2',['#8a7f5e','#77704f'],.92,6,weave=600,wb=.7,bump2=(40,.5,.006))
    light(); q=P(); q.box((40,40,.1),(0,0,-.05),mat('fl','#8f9498',.9,fog=False),bev=0); q.obj('f')
    h,w,out=build(int(sys.argv[2])); col=bpy.context.collection
    for o,_,_ in out: c=o.copy(); c.location=(1.05,0,0); c.rotation_euler=(0,0,math.radians(158)); col.objects.link(c)
    cam((.52,-6.2,2.5),(.52,0,.97),19.5); render(sys.argv[3],1100,860,40,.4)
