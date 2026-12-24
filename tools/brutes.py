"""The monsters, on the same real anatomy pushed far past human: 0 the red horde, 1 the grey heavies, 2 the boss.
brutes.py sheet KIND OUT"""
import sys,os; os.environ.setdefault('STYLE','a'); sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from dress import *
SHAPE={**{H.M+'caucasian-male-young':1,H.M+'universal-male-young-maxmuscle-averageweight':1.35},'torso/torso-vshape-incr':1,'torso/torso-muscle-dorsi-incr':1.3,'torso/torso-muscle-pectoral-incr':1.2,'chin/chin-width-incr':1,'chin/chin-prognathism-incr':1,'chin/chin-height-incr':.6,'forehead/forehead-nubian-decr':.9,'eyebrows/eyebrows-trans-forward':1.4,'eyebrows/eyebrows-angle-down':1.2,'eyebrows/eyebrows-trans-down':.8,'nose/nose-flaring-incr':1,'nose/nose-scale-depth-decr':1,'nose/nose-base-up':1,'nose/nose-point-up':1,'mouth/mouth-scale-horiz-incr':1.6,'ears/l-ear-shape-pointed':1,'ears/r-ear-shape-pointed':1,'ears/l-ear-scale-incr':1,'ears/r-ear-scale-incr':1}
def build(kind=0):
    out=[]; big=kind>0
    hide={0:['#8a2f28','#5f1b1e','#a5553d','#6d2a24'],1:['#565a66','#3c3f4e','#74777c','#4b4650'],2:['#4a4757','#35323f','#6a5f6a']}[kind]
    hd=stuff('hide',hide,.5,3.4,weave=120,wb=.12,stain=.35,bump2=(9,.5,.012)); bone=stuff('bone',['#d9c6a0','#b89c70'],.45,9,weave=90,wb=.3,edge=.3,stain=.6); claw=stuff('claw',['#2b241f'],.35,edge=.7,ecol='#8c7a62'); rag=stuff('rag',['#5a4632','#48382a'],.95,5,weave=300,wb=.3); strap=stuff('strapm',['#3d2a1c'],.6,edge=.7,ecol='#8a6a48'); iron=stuff('iron',['#5a5d61'],.42,metal=.7,edge=.9,ecol='#b9bcc0',stain=.7,bump2=(24,.6,.006)); gum=stuff('gum',['#5d1f22'],.35,stain=0); eye=bpy.data.materials['ember']
    h=H.Human({k:v for k,v in SHAPE.items() if os.path.exists(f'{H.DATA}/targets/{k}.target')},1.72); f=1.12 if big else 1.0
    arm={}
    for s_ in 'LR': arm.update({f'upperarm.{s_}':(1.32*f,1.1),f'lowerarm.{s_}':(1.5*f,1.16),f'wrist.{s_}':(1.45,1.35),f'clavicle.{s_}':(1.15*f,1.18),f'upperleg.{s_}':(1.18*f,.86),f'lowerleg.{s_}':(1.2*f,.9),f'foot.{s_}':(1.3,1.2)}); arm.update({f'finger{i}-{j}.{s_}':(1.35,1.15) for i in range(1,6) for j in(1,2,3)})
    arm.update({'spine01':(1.3*f,1.04),'spine02':(1.24*f,1),'spine03':(1.14*f,1),'neck01':(1.45,.7),'head':(1.12,1.04)}); h.bulk(arm); h.gape(24)
    r={'spine04':H.turn('X',-12),'spine02':H.turn('X',-16),'spine01':H.turn('X',-18),'neck01':H.turn('X',18),'head':H.turn('X',32),'upperleg.L':H.turn('X',22)@H.turn('Y',-8),'upperleg.R':H.turn('X',22)@H.turn('Y',8),'lowerleg.L':H.turn('X',-34),'lowerleg.R':H.turn('X',-34),'foot.L':H.turn('X',12),'foot.R':H.turn('X',12)}
    for s_,k in(('L',1),('R',-1)):
        r[f'upperarm.{s_}']=H.turn('Z',-14*k)@H.turn('X',46)@H.turn('Y',22*k); r[f'lowerarm.{s_}']=H.turn('Z',-34*k)@H.turn('X',40)
        h.pose({}); 
        for i in range(2,6):
            for j in(1,2,3): b=f'finger{i}-{j}.{s_}'; d=h.tail[b]-h.head[b]; w_=h.head[f'finger5-1.{s_}']-h.head[f'finger2-1.{s_}']; ax=np.cross(d,np.cross(w_,d)); ax/=np.linalg.norm(ax); r[b]=np.array(Matrix.Rotation(math.radians(24*(-k)),3,Vector(ax)))
    h.pose(r); lo=h.skin(h.V,h.W)[:13380,2].min(); h.pose(r,(0,0,-lo)); w=Wearer(h)
    tex=bpy.data.textures.new('t','CLOUDS'); tex.noise_scale=.16; tex.noise_depth=3
    def rough(o): x=o.modifiers.new('d','DISPLACE'); x.texture=tex; x.strength=.012 if o.name.startswith('skin') else .005; x.mid_level=.5
    fc,sk_=split_skin(w,hd,h.head['neck01'][2]+.02,finish=rough); out+=[(fc,None,1.0),(sk_,None,1.9)]
    hp=lambda p:h.at('head',p); top=h.V[:13380,2].max(); hb=h.V[[i for i in range(13380) if h.V[i][2]>top-.2]]; hx=np.abs(hb[:,0]).max()*.8; hy=(hb[:,1].min()+hb[:,1].max())/2
    q=P(); R=Matrix(h.G['head'][:3,:3].tolist()).to_4x4(); R.translation=Vector(h.G['head'][:3,3]); q.X=R      # everything on the head, in the head's own upright place
    rg=P(); rg.X=R
    for i in(-1,1):
        z=top-.055
        if kind==0: q.tube([(i*.055,hy+.03,z+.0),(i*.105,hy+.04,z+.07),(i*.12,hy+.085,z+.15)],[.03,.022,.004],bone,k=10)
        else: q.tube([(i*.06,hy+.01,z),(i*.17,hy+.0,z+.05),(i*.24,hy+.07,z+.15),(i*.2,hy+.17,z+.25)],[.055,.05,.034,.006],bone,k=12); [rg.tor(.043-.004*j,.006,(i*(.1+.045*j),hy+.0,z+.025+.018*j),strap if kind==2 else bone,rot=(0,70*i,0),n=16,k=6) for j in range(3)]
    horns=P(); horns.merge(q); horns_=horns.obj('horns'); horns_['with']='rings' if big else ''; w.extra=[rg.obj('rings')] if big else []; out.append((horns_,'head',.5 if big else .3)); X_=q.X; q=P(); q.X=X_
    e=[h.V[14598:14670].mean(0),h.V[14670:14742].mean(0)]
    for c in e: q.sph((.024,.014,.015),(c[0],c[1]+.016,c[2]+.002),eye,seg=12)
    ut=h.V[15060:15128]; lt=h.V[14992:15060]; 
    for T,sg,m_ in((ut,-1,bone),(lt,1,bone)):
        fy=T[:,1].max(); zc=T[:,2].mean(); wd=np.abs(T[:,0]).max()
        for i in range(8): x_=(i-3.5)/3.5*wd*1.05; L_=.03+(.028 if i in((1,6) if sg>0 else (2,5)) else 0); q.cyl(.0085,.0015,L_,(x_,fy-.012-.35*abs(x_)*abs(x_)/wd,zc+sg*L_*.35),m_,rot=(0 if sg>0 else 180,0,0),bev=0,seg=7)
    q.sph((wd*.95,.03,.022),(0,fy-.035,(ut[:,2].mean()+lt[:,2].mean())/2),gum,seg=14); q.X=Matrix.Identity(4); bits=q.obj('bits'); fc['with']='bits'; w.extra.append(bits)
    # spikes along the spine, grown out of the skin
    q=P(); bk=[i for i in range(13380) if abs(h.V[i][0])<.03 and h.V[i][1]<h.head['spine02'][1]+.0 and 1.0<h.V[i][2]<h.head['neck01'][2]]
    for t in np.linspace(.12,.98,5 if not big else 6):
        z0=1.0+(h.head['neck01'][2]-1.0)*t; c=min(bk,key=lambda i:abs(h.V[i][2]-z0)); p_=w.P[c]; L_=(.1+.09*math.sin(t*3.1))*(1.25 if big else 1); q.cyl(.032,.002,L_,(0,p_[1]-L_*.3,p_[2]+L_*.3),bone,rot=(48,0,0),bev=0,seg=8)
    out.append((q.obj('spikes'),'spine01',.5))
    # claws
    for s_ in 'LR':
        q=P()
        for i in range(1,6): a=h.at(f'finger{i}-3.{s_}'); b=h.at(f'finger{i}-3.{s_}',h.tail[f'finger{i}-3.{s_}']); d=Vector(b-a).normalized(); L_=.075; q.cyl(.013,.001,L_,tuple(Vector(b)+d*L_*.35),claw,rot=tuple(math.degrees(v) for v in d.to_track_quat('Z','Y').to_euler()),bev=0,seg=6)
        out.append((q.obj('claws'),f'wrist.{s_}',.35))
    # rags round the hips, torn at the hem
    hz=h.head['upperleg.L'][2]; rnd=random.Random(4)
    out.append((w.garment('rag',lambda p:hz-.24-.1*math.sin(math.atan2(p[1],p[0])*5+1)<p[2]<hz+.13 and abs(p[0])<.33,lambda p:1 if p[2]>hz+.07 else 0,rag,loose=.02,grow=.12),None,.8)); out.append((shell(w,'belt',lambda p:hz+.05<p[2]<hz+.12 and abs(p[0])<.3,strap,.03,.012),'root',.3))
    if kind:
        for s_,i in(('R',1),('L',-1)) if kind==2 else (('R',1),):
            c=h.at(f'upperarm.{s_}'); q=P(); q.dome((.2,.2,.17),(c[0]+i*.02,c[1],c[2]+.0),iron,rot=(0,i*28,0),cut=-.05,thick=.12,seg=22); [q.cyl(.03,.002,.13,(c[0]+i*(.05+.09*j),c[1],c[2]+.19-.05*j),bone if kind==1 else iron,rot=(0,i*(12+30*j),0),bev=0,seg=8) for j in range(2 if kind==1 else 3)]; q.tor(.185,.014,(c[0]+i*.02,c[1],c[2]+.015),strap,rot=(0,i*28,0),n=26,k=6); out.append((q.obj('pad'),f'clavicle.{s_}',.6))
        for s_ in 'LR':
            a=h.at(f'lowerarm.{s_}'); b=h.at(f'wrist.{s_}'); d=Vector(b-a); q=P(); rt=tuple(math.degrees(v) for v in d.to_track_quat('Z','Y').to_euler()); c=Vector(a).lerp(Vector(b),.62); q.cyl(.105,.088,d.length*.42,tuple(c),iron if kind==2 else strap,rot=rt,bev=.012,seg=18); out.append((q.obj('brace'),f'lowerarm.{s_}',.35))
    if kind==2:               # a chain across the chest and a plate on the belly
        out.append((shell(w,'plate',lambda p:hz+.1<p[2]<hz+.42 and p[1]>h.head['spine03'][1]+.05 and abs(p[0])<.2,iron,.03,.02,smooth=3),'spine03',.7))
    return h,w,out
if __name__=='__main__':
    light(); q=P(); q.box((40,40,.1),(0,0,-.05),mat('fl','#8f9498',.9,fog=False),bev=0); q.obj('f'); m_=bpy.data.materials['ember']; m_.use_nodes=True; N=m_.node_tree.nodes; N.clear(); o_=N.new('ShaderNodeOutputMaterial'); e_=N.new('ShaderNodeEmission'); e_.inputs[0].default_value=(1,.62,.08,1); e_.inputs[1].default_value=1.6; m_.node_tree.links.new(e_.outputs[0],o_.inputs[0])
    h,w,out=build(int(sys.argv[2])); col=bpy.context.collection
    out+=[(x,'head',1) for x in w.extra]
    for o,_,_ in out: c=o.copy(); c.location=(1.5,0,0); c.rotation_euler=(0,0,math.radians(168)); col.objects.link(c)
    for o,_,_ in out: o.rotation_euler=(0,0,math.radians(215))
    cam((.75,-6.2,2.5),(.75,0,.8),23); render(sys.argv[3],1100,760,36,.4)
