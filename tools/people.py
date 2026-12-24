"""The squad, dressed on human.py bodies. build(rank) makes the detailed figure as a list of (object, bone or None, share of the triangles).
people.py sheet RANK OUT shows it from behind and from the front."""
import sys,os; os.environ.setdefault('STYLE','a'); sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from dress import *
def hold(h,gun=(.15,.3,1.27),wide=4):
    """standing with a rifle at the ready"""
    r={}; gx,gy,gz=gun; r['upperleg.L']=H.turn('Y',-wide); r['upperleg.R']=H.turn('Y',wide); r['neck01']=H.turn('X',-4)
    h.reach(r,'R',(gx+.05,gy-.2,gz-.09),(1.0,-.12,-.5)); h.reach(r,'L',(gx-.1,gy+.13,gz-.06),(-1.0,.0,-.6)); h.fist(r,'R'); h.fist(r,'L'); h.pose(r); return r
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
def weapon(kind,x,y,z,s=1.0):
    g=P(); B=lambda sz,l,m_,rot=(0,0,0),bev=.004,**k: g.box(tuple(q*s for q in sz),(x+l[0]*s,y+l[1]*s,z+l[2]*s),m_,rot=rot,bev=bev*s,seg=2,**k); Y=lambda r,h,l,m_,seg=16,r2=None: g.cyl(r*s,(r2 or r)*s,h*s,(x+l[0]*s,y+l[1]*s,z+l[2]*s),m_,rot=(90,0,0),bev=0,seg=seg)
    if kind=='blaster': rifle2(g,x,y,z,s*1.12)
    elif kind=='rapid':        # a six barrelled storm gun
        B((.11,.3,.13),(0,-.02,0),gk,bev=.02); B((.12,.14,.05),(0,.0,.075),gt,bev=.01); Y(.075,.05,(0,.16,0),steel_); Y(.068,.04,(0,.44,0),steel_); Y(.068,.03,(0,.66,0),steel_); B((.04,.05,.12),(0,-.1,-.1),gt,(18,0,0)); B((.05,.18,.1),(0,-.25,0),gt); Y(.02,.62,(0,.4,0),black2)
        for i in range(6): a=i*1.047; Y(.0145,.56,(.045*math.cos(a),.42,.045*math.sin(a)),gk,10)
        g.cyl(.085*s,.085*s,.1*s,(x-.0*s,y+.02*s,z-.13*s),gt,rot=(0,90,0),bev=.012,seg=20); [g.cyl(.011*s,.006*s,.05*s,(x-.075*s,y+(-.02+.02*i)*s,z+(-.06+.012*i)*s),brassm,rot=(0,90,0),bev=0,seg=8) for i in range(5)]; B((.02,.16,.025),(0,.02,.13),black2)
    elif kind=='scatter':      # three wide barrels side by side
        B((.15,.26,.09),(0,-.02,0),gk,bev=.014); B((.17,.2,.05),(0,.2,-.035),wood2,bev=.014); B((.05,.2,.1),(0,-.25,-.02),wood2,bev=.012,taper=(1,.8)); B((.04,.05,.11),(0,-.1,-.08),wood2,(18,0,0)); B((.1,.06,.014),(0,.0,.052),steel_)
        for i in(-1,0,1): Y(.027,.46,(i*.052,.34,.012),gk,16); Y(.031,.05,(i*.052,.555,.012),steel_,16); Y(.02,.012,(i*.052,.582,.012),black2,12)
    else:                      # a shoulder cannon with a hot mouth
        Y(.075,.74,(0,.12,.04),gk,24); Y(.088,.1,(0,.44,.04),steel_,24); Y(.098,.05,(0,.51,.04),gk,24,.088); Y(.06,.02,(0,.532,.04),hot,20); Y(.09,.09,(0,-.24,.04),steel_,24); Y(.1,.05,(0,-.3,.04),gk,24); B((.05,.26,.05),(0,.06,.13),gt,bev=.01); B((.045,.05,.13),(0,-.02,-.08),gt,(16,0,0)); B((.05,.12,.08),(0,.22,-.06),gt)
        for i in range(4): g.tor(.078*s,.007*s,(x,y+(.0+.09*i)*s,z+.04*s),steel_,rot=(90,0,0),n=24,k=6)
    return g.obj('gun_'+kind)
KINDS=('blaster','rapid','scatter','plasma')
def pouch(g,c,sz,m_,rz=0,flap=True):
    x,y,z=c; a,b,h=sz; X=M((x,y,z),(0,0,rz)); g.X=X; g.box((a,b,h),(0,0,0),m_,bev=min(a,b)*.22,seg=3,taper=(.94,.9))
    if flap: g.box((a*1.04,b*1.12,h*.34),(0,0,h*.36),m_,bev=min(a,b)*.2,seg=3); g.box((a*.22,.006,h*.3),(0,b*.56*(1 if c[1]>0 else -1),h*.18),web,bev=0)
    g.X=Matrix.Identity(4)
def mats(rank):
    global steel_,wood2,capm,glassm,gk,gt,black2,lens2,web,skin_,shirt,pants,vestm,packm,helmm,bootm,solem,glovem,brassm,platem,suitm,lampm,beretm,cigarm,ashm
    steel_=stuff('steel_',['#7d8389'],.35,metal=.8,edge=.8,ecol='#d5d8db',stain=.4); wood2=stuff('wood2',['#6e4426','#54331c'],.5,14,edge=.5,ecol='#a87848'); glassm=mat('glassm','#0d151c',.06,coat=1,fog=False); capm=stuff('capm',['#1f6b45'],.95,weave=300,wb=.25)
    gk=stuff('gk',['#2b2e33'],.38,edge=.8,metal=.6,ecol='#a9adb2',stain=.2); gt=stuff('gt',['#6f6350'],.55,edge=.6,ecol='#a89a80'); black2=stuff('black2',['#17191c'],.7,edge=.3); lens2=mat('lens2','#173a52',.05,coat=1,fog=False); web=stuff('web',['#4e4a38'],.9,weave=700,wb=.6); solem=stuff('solem',['#4d463b'],.9)
    bootm=stuff('bootm',['#4a3826'],.55,edge=.7,ecol='#a08a68',dz=.24,bump2=(60,.4,.004)); brassm=stuff('brassm',['#c8923a'],.3,metal=.8,edge=.4)
    skin_=stuff('skin_',[{1:'#c48a68',2:'#b98465',3:'#9c6b4e'}[rank]],.5,weave=200,wb=.08,stain=.0)
    if rank==2: suitm=stuff('suitm',['#2a2e35','#23262c'],.8,9,weave=300,wb=.25,dz=.6); shirt=pants=suitm; platem=stuff('platem',['#8e99a3','#7f8b96'],.42,5,edge=.9,ecol='#dfe4e8',stain=.5,bump2=(12,.15,.004)); vestm=stuff('vestm',['#30353d'],.7,edge=.4); packm=stuff('packm',['#3a4048'],.55,edge=.7,ecol='#8d969e'); lampm=bpy.data.materials['hotblue']; bootm=stuff('bootm2',['#22252a'],.5,edge=.6,ecol='#7d7f80',dz=.2)
    if rank==3: shirt=stuff('shirt',['#23261d','#2d3125'],.9,8,weave=300,wb=.25); pants=stuff('pants',['#77704c','#8d835c','#4c4a30','#3a3a28'],.9,4.4,dz=.7,bump2=(24,.12,.004)); vestm=stuff('vestm',['#3b2a1a'],.6,edge=.7,ecol='#8a6a48'); bootm=stuff('bootm3',['#1d1b19'],.42,edge=.7,ecol='#77706a',dz=.22); cigarm=stuff('cigarm',['#5a351d'],.8); ashm=mat('ashm','#d8d3c9',.9,fog=False)
    if rank==1: shirt=stuff('shirt',['#6f7355','#8d8a66','#4d5540','#a39b78'],.9,5,dz=0,bump2=(24,.12,.004)); pants=stuff('pants',['#6f7355','#8d8a66','#4d5540','#a39b78'],.9,5,dz=.75,bump2=(24,.12,.004)); vestm=stuff('vestm',['#5c5638'],.92,weave=300,wb=.3); packm=stuff('packm',['#6b6242','#5a5236'],.92,7,weave=300,wb=.3); helmm=stuff('helmm',['#666b4c','#84825e','#474e3a'],.8,7,edge=.3,weave=500)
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
        for i in range(9): z_=lo+.085+.024*i; c=[v.co.copy() for v in bm.verts if abs(v.co.z-z_)<.012]; f_=max(c,key=lambda q:q.y); k.box((.034,.007,.006),(f_.x,f_.y-.001,z_),black2,rot=(-20 if i<4 else 0,(-1)**i*14,0),bev=0)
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
        nz=h.head['neck01'][2]; c=[p for p,q_ in zip(w.P[:13380],w.R[:13380]) if abs(q_[2]-(nz+.0))<.012 and abs(q_[0])<.1]; c=np.array(c); a_,b_=(c.max(0)-c.min(0))[:2]/2; m0=(c.max(0)+c.min(0))/2; k=P(); k.tor(a_+.016,.019,(0,m0[1],nz-.012),shirt,n=26,k=10,sc=(1,(b_+.016)/(a_+.016),1.3),rot=(-14,0,0)); k.tor(a_+.034,.036,(0,m0[1]+.004,nz-.05),shirt,n=26,k=10,sc=(1,(b_+.034)/(a_+.034),1.0),rot=(-14,0,0)); out.append((k.obj('collar'),'spine01',.6))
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
    if rank==2:
        h=H.Human({**H.male('maxmuscle','averageweight')},1.84); hold(h,(.15,.32,1.28),5); w=Wearer(h); wl,wr=h.head['wrist.L'],h.head['wrist.R']; far=lambda p,b,t: np.linalg.norm(p-b)>t
        out.append((w.garment('pants',lambda p:.24<p[2]<1.06,lambda p:1 if p[2]>.98 or p[2]<.33 else 0,pants,loose=lambda p:.004,grow=.05),None,.7))
        out.append((w.garment('shirt',lambda p:p[2]>.98 and p[2]<1.58 and far(p,wl,.05) and far(p,wr,.05),lambda p:1 if p[2]>1.5 or p[2]<1.03 else 0,shirt,loose=.006,grow=.06),None,.7))
        fc,sk_=split_skin(w,suitm,1.6,lambda p:not(far(p,wl,.16) and far(p,wr,.16))); out.append((sk_,None,.5)); boots(w,out)
        # plates that follow the body underneath
        ax=lambda a,b:(lambda p:(p-h.head[a])@(h.head[b]-h.head[a])/((h.head[b]-h.head[a])@(h.head[b]-h.head[a])))
        for s_,i in(('L',-1),('R',1)):
            t=ax(f'upperarm.{s_}',f'lowerarm.{s_}'); near_=lambda p,a=f'upperarm.{s_}': np.linalg.norm(p-h.head[a])<.34 and p[0]*i>.16
            out.append((shell(w,'shoulder',lambda p:near_(p) and -.12<t(p)<.55 and p[2]>h.head[f'upperarm.{s_}'][2]-.16,platem,.03,.02,1,smooth=5),f'upperarm.{s_}',.9))
            u=ax(f'lowerarm.{s_}',f'wrist.{s_}'); out.append((shell(w,'bracer',lambda p:np.linalg.norm(p-h.head[f'lowerarm.{s_}'])<.3 and p[0]*i>.25 and .28<u(p)<.86,platem,.016,.014,1,smooth=2),f'lowerarm.{s_}',.5))
            kn=h.head[f'lowerleg.{s_}'][2]; out.append((shell(w,'thigh',lambda p:p[0]*i>.03 and kn+.1<p[2]<kn+.33 and p[0]*i>h.head[f'upperleg.{s_}'][0]*i-.045,platem,.022,.016,1,smooth=3),f'upperleg.{s_}',.7))
            out.append((shell(w,'shin',lambda p:p[0]*i>0 and .2<p[2]<kn-.045,platem,.02,.016,1,smooth=3),f'lowerleg.{s_}',.8)); c=h.at(f'lowerleg.{s_}'); k=P(); fy=max(p[1] for p,q_ in zip(w.P[:13380],w.R) if abs(q_[2]-kn)<.02 and q_[0]*i>0); k.box((.12,.05,.13),(c[0],fy+.012,c[2]),packm,bev=.02,seg=3,taper=(.85,.85)); out.append((k.obj('knee'),f'lowerleg.{s_}',.2))
        out.append((shell(w,'cuirass',lambda p:1.13<p[2]<1.53 and abs(p[0])<.19 and not(p[2]>1.47 and abs(p[0])<.07),platem,.028,.02,1,smooth=4),'spine02',1.4)); out.append((shell(w,'belt',lambda p:.98<p[2]<1.09 and abs(p[0])<.25,packm,.022,.014),'root',.6))
        b0,b1=ring(w,1.3); bk=b0[1]-.045; pk=P(); pk.box((.25,.12,.34),(0,bk-.05,1.31),packm,bev=.035,seg=3,taper=(.86,.84))
        for i in(-1,1): pk.cyl(.05,.05,.3,(i*.085,bk-.115,1.29),platem,bev=.018,seg=18); [pk.tor(.0515,.006,(i*.085,bk-.115,1.2+.07*j),packm,n=20,k=6) for j in range(3)]; pk.cyl(.03,.034,.03,(i*.085,bk-.115,1.13),lampm,bev=0,seg=14); pk.tube([(i*.085,bk-.115,1.44),(i*.08,bk-.08,1.52),(i*.03,bk+.0,1.55)],[.016,.016,.016],black2,k=8)
        pk.box((.045,.02,.2),(0,bk-.118,1.33),lampm,bev=.004); pk.box((.075,.03,.24),(0,bk-.105,1.33),black2,bev=.006); k=P()
        for i in(-1,1): pouch(k,(i*.2,(b0[1]+b1[1])/2,1.03),(.06,.11,.14),packm,90)
        for i in(-1,0,1): pouch(k,(i*.085,b1[1]+.055,1.17),(.07,.035,.11),packm)
        out+=[(pk.obj('pack'),'spine01',1.3),(k.obj('kit'),'root',.4)]
        # a closed helmet
        top=h.V[:13380,2].max(); o=shell(w,'hl',lambda p:p[2]>top-.235 and abs(p[0])<.12,platem,.02,.012,0,'body',3); q=P(); q.bm.from_mesh(o.data); q.mats=[platem]; bpy.data.objects.remove(o); q=blob(q,platem,.008,16); c=np.array([v.co for v in q.bm.verts]); a0,a1=c.min(0),c.max(0); cy=(a0[1]+a1[1])/2
        vz=top-.105; hw=max(abs(v.co.x) for v in q.bm.verts if abs(v.co.z-vz)<.012); fy=max(v.co.y for v in q.bm.verts if abs(v.co.z-vz)<.012); by=min(v.co.y for v in q.bm.verts if abs(v.co.z-vz)<.012)
        v_=P(); v_.sph((hw*.98,(fy-cy)*1.02,.05),(0,cy+.012,vz),glassm,seg=28); q.merge(v_); q.box((.03,(fy-by)*.8,.02),(0,cy-.01,top+.03),packm,bev=.006); q.box((.13,.03,.055),(0,by+.002,vz-.02),packm,bev=.01); q.box((.08,.012,.018),(0,by-.014,vz-.02),lampm,bev=0)
        for i in(-1,1): q.cyl(.034,.03,.03,(i*(hw+.004),cy-.012,vz-.02),packm,rot=(0,90,0),bev=.006,seg=18); q.box((.03,.05,.06),(i*hw*.62,fy-.045,vz-.085),packm,bev=.01)
        q.cyl(.004,.003,.16,(hw+.012,cy-.03,vz+.07),black2,rot=(8,0,0),bev=0,seg=6); out.append((q.obj('helmet'),'head',1.4)); gs=1.08; gp=(.15,.32,1.28)
    if rank==3:
        h=H.Human({H.M+'caucasian-male-young':1,H.M+'universal-male-young-maxmuscle-averageweight':1.3,'torso/torso-vshape-incr':.8,'torso/torso-muscle-dorsi-incr':1.2,'torso/torso-muscle-pectoral-incr':1,'chin/chin-width-incr':1,'chin/chin-prominent-incr':.8,'chin/chin-height-incr':.5,'eyebrows/eyebrows-trans-forward':.6},1.8)
        how={'spine01':(1.16,1),'spine02':(1.12,1),'neck01':(1.4,.8),'head':(1.04,1)}
        for s_ in 'LR': how.update({f'clavicle.{s_}':(1.15,1.14),f'upperarm.{s_}':(1.38,1.0),f'lowerarm.{s_}':(1.32,1.0),f'wrist.{s_}':(1.12,1),f'upperleg.{s_}':(1.14,.95),f'lowerleg.{s_}':(1.12,.97)})
        h.bulk(how); hold(h,(.17,.38,1.2),6); w=Wearer(h); wl,wr=h.head['wrist.L'],h.head['wrist.R']; hz=h.head['upperleg.L'][2]; top=h.V[:13380,2].max(); nk=h.head['neck01'][2]
        out.append((w.garment('pants',lambda p:.24<p[2]<hz+.15,lambda p:1 if p[2]>hz+.08 or p[2]<.315 else 0,pants,loose=lambda p:.002 if p[2]<.315 else .014+.012*(p[2]<hz-.05),grow=.1),None,1.0))
        fc,sk_=split_skin(w,skin_,nk+.05,lambda p:p[2]>hz+.1); [o.__setitem__('m',1) for o in(fc,sk_)]; out+=[(fc,None,1.0),(sk_,None,2.0)]; boots(w,out)
        out.append((shell(w,'belt',lambda p:hz+.07<p[2]<hz+.14 and abs(p[0])<.3,vestm,.026,.012),'root',.5))
        # a belt of rounds from the left shoulder to the right hip, all the way round
        side=lambda y0: None; k=P(); pts=[]
        for back in(-1,1):
            row=[]
            for t in np.linspace(0,1,12):
                x_=-.15+.31*t; z_=nk-.02-(nk-hz-.2)*t; c=[p for p,q_ in zip(w.P[:13380],w.R[:13380]) if abs(q_[0]-x_)<.022 and abs(q_[2]-z_)<.022 and abs(q_[0])<.24 and (q_[1]-h.head['spine03'][1]-.02)*back>-.03]; 
                if c: p=max(c,key=lambda p:p[1]*back); row.append((p[0],p[1]+back*.02,p[2]))
            k.tube(row,[.026]*len(row),vestm,k=8,sub=4,flat=.45)
            for a,b in zip(row,row[1:]):
                for u in(.25,.75): c=Vector(a).lerp(Vector(b),u); k.cyl(.0105,.005,.07,(c.x,c.y+back*.014,c.z),brassm,rot=(0,48,0),bev=0,seg=8)
        out.append((k.obj('bando'),'spine02',.9))
        for s_ in 'LR':
            u=lambda p,s_=s_:(p-h.head[f'lowerarm.{s_}'])@(h.head[f'wrist.{s_}']-h.head[f'lowerarm.{s_}'])/((h.head[f'wrist.{s_}']-h.head[f'lowerarm.{s_}'])@(h.head[f'wrist.{s_}']-h.head[f'lowerarm.{s_}'])); i=-1 if s_=='L' else 1
            out.append((shell(w,'cuff',lambda p:np.linalg.norm(p-h.head[f'wrist.{s_}'])<.2 and p[0]*i>.25 and .7<u(p)<1.0,vestm,.006,.008),f'lowerarm.{s_}',.3))
        for i in(-1,1): k=P(); c=h.at(f"upperleg.{'L' if i<0 else 'R'}"); sx=max(abs(p[0]) for p,q_ in zip(w.P[:13380],w.R) if abs(q_[2]-(hz-.12))<.03 and q_[0]*i>0); pouch(k,(i*(sx+.03),c[1],hz-.12),(.05,.13,.16),pants if i<0 else vestm,90 if 0 else 0); out.append((k.obj('hip'),f"upperleg.{'L' if i<0 else 'R'}",.25))
        # the beret, worn to one side; dark glasses; and the cigar
        hb=np.array([p for p,q_ in zip(w.P[:13380],w.R[:13380]) if q_[2]>top-.09 and abs(q_[0])<.12]); cx,cy=0,(hb[:,1].min()+hb[:,1].max())/2; hw=np.abs(hb[:,0]).max(); hl=(hb[:,1].max()-hb[:,1].min())/2; bz=w.P[:13380,2].max()-.062; q=P(); X=M((0,cy,bz),(-6,17,0)); d=P(); d.X=X
        d.cyl(1,.98,.035,(0,0,0),capm,bev=.004,seg=30); [v.co.__setitem__(slice(None),X@Vector(((X.inverted()@v.co).x*(hw+.012),(X.inverted()@v.co).y*(hl+.012),(X.inverted()@v.co).z))) for v in d.bm.verts]
        d.sph((hw*1.42,hl*1.22,.05),(.035,-.008,.045),capm,seg=30); d.sph((.055,.1,.04),(hw*1.42,-.008,.018),capm,seg=18); q.merge(blob(d,capm,.008,5,disp=(16,.008))); q.X=X; q.tor(1,.0,(0,0,-9),capm) if 0 else None
        q.tube([((hw+.0135)*math.cos(i/24*6.2832),(hl+.0135)*math.sin(i/24*6.2832),-.018) for i in range(25)],[.0085]*25,vestm,k=7,sub=1)
        q.cyl(.021,.019,.012,(-.05,hl+.012,.035),brassm,rot=(-78,0,-20),bev=.002,seg=16); q.X=Matrix.Identity(4); out.append((q.obj('beret'),'head',1.2))
        e=(h.at('head',h.V[14598:14670].mean(0)),h.at('head',h.V[14670:14742].mean(0))); q=P()
        for p in e: q.box((.062,.02,.036),(p[0]*1.05,p[1]+.022,p[2]),glassm,rot=(0,0,-16*(1 if p[0]>0 else -1)),bev=.008,seg=3,taper=(1,.9)); q.box((.006,.1,.007),((1 if p[0]>0 else -1)*(hw+.0),p[1]-.045,p[2]+.004),black2,bev=0)
        q.box((.03,.01,.008),(0,e[0][1]+.034,e[0][2]+.008),black2,bev=0); m0=np.array([p for p,q_ in zip(w.P[:13380],w.R[:13380]) if q_[2]>h.head['neck01'][2]]); mz=e[0][2]-.075; my=max(p[1] for p in m0 if abs(p[2]-mz)<.008 and abs(p[0]+.022)<.01)
        c0=Vector((-.018,my-.012,mz)); c1=c0+Vector((-.115,.075,.012)); rt=tuple(math.degrees(v) for v in (c1-c0).to_track_quat('Z','Y').to_euler())
        for a,b,mt,rr in((0,.78,cigarm,.0125),(.78,.94,ashm,.0122),(.94,1,bpy.data.materials['ember2'],.0126)): u,v=c0.lerp(c1,a),c0.lerp(c1,b); q.cyl(rr,rr,(v-u).length,tuple((u+v)/2),mt,rot=rt,bev=0,seg=12)
        h.tip=tuple(c1); out.append((q.obj('smoke'),'head',.5)); gs=1.25; gp=(.17,.38,1.2)
    if rank==1: gs=1.0; gp=(.15,.3,1.27)
    for kd in KINDS: out.append((weapon(kd,*gp,gs),'gun',1.0))
    return h,w,out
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
def lamps():
    for n,c,k in(('hot',(1,.5,.12),1.3),('ember',(1,.62,.08),1.5),('hotblue',(1,.6,.1),1.3),('ember2',(1,.33,.06),1.4)):
        x=bpy.data.materials.get(n) or bpy.data.materials.new(n); x.use_nodes=True; N=x.node_tree.nodes; N.clear(); o=N.new('ShaderNodeOutputMaterial'); e=N.new('ShaderNodeEmission'); e.inputs[0].default_value=(*c,1); e.inputs[1].default_value=k; x.node_tree.links.new(e.outputs[0],o.inputs[0])
    global gt2; gt2=stuff('gt2',['#8a7f5e','#77704f'],.92,6,weave=300,wb=.3,bump2=(40,.5,.006))
if __name__=='__main__':
    lamps(); light(); q=P(); q.box((40,40,.1),(0,0,-.05),mat('fl','#8f9498',.9,fog=False),bev=0); q.obj('f')
    h,w,out=build(int(sys.argv[2])); col=bpy.context.collection; gk_=sys.argv[4] if len(sys.argv)>4 else 'blaster'
    for o,b,_ in out:
        if b=='gun' and o.name!='gun_'+gk_: o.hide_render=True; continue
        c=o.copy(); c.location=(1.15,0,0); c.rotation_euler=(0,0,math.radians(158)); col.objects.link(c)
    cam((.55,-6.2,2.5),(.55,0,.99),20); render(sys.argv[3],1000,860,24,.4)
