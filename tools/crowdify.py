"""Turns a detailed, dressed figure into what a phone can run a hundred of: one light mesh with a baked picture (colour, light, folds and all),
in three levels of detail, plus its run as positions of every point in every frame.
STYLE=a crowdify.py KIND RANK OUTDIR    -> KIND_RANK_{0,1,2}.vmesh, gun_..., fig_RANK.vmesh, KIND_RANK.webp"""
import sys,os; os.environ.setdefault('STYLE','a'); sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import struct,time
from bleed import bleed
import people
from people import *
FR=16
FOE=Vector((0,math.cos(math.radians(24)),math.sin(math.radians(24))))      # where the player is, for those who face him
def run_pose(h,base,ph,lean=9,amp=1.0,hunch=0):
    """one moment of a run; ph 0..1. The arms stay on the weapon and move with the chest"""
    r=dict(base); a=ph*2*math.pi
    for s_,o in(('L',0),('R',math.pi)):
        t=a+o; th=(12+36*math.sin(t))*amp; kn=(16+74*max(0,math.cos(t))**1.4+8*max(0,-math.sin(t)))*amp; an=(-4+16*math.sin(t+.5))*amp
        r[f'upperleg.{s_}']=H.turn('X',th)@base.get(f'upperleg.{s_}',np.eye(3)); r[f'lowerleg.{s_}']=H.turn('X',-kn); r[f'foot.{s_}']=H.turn('X',an)
    r['root']=H.turn('X',-lean)@H.turn('Z',7*math.sin(a)); r['spine03']=H.turn('Z',-9*math.sin(a))@H.turn('X',-2); r['neck01']=H.turn('X',lean*.8-3)@base.get('neck01',np.eye(3))
    h.pose(r); lo=min(h.at(f'foot.{s_}')[2]-.09+.0*0 for s_ in 'LR'); lo=min(lo,min(h.at(f'foot.{s_}',h.tail[f'foot.{s_}'])[2] for s_ in 'LR')); h.pose(r,(0,0,-lo+.028*abs(math.cos(a)))); return r
def lurch_pose(h,base,ph,lean=20,amp=1.0,hunch=0):
    """a monster's charge: long loping steps, the arms clawing in turn"""
    r=dict(base); a=ph*2*math.pi
    for s_,o,k in(('L',0,1),('R',math.pi,-1)):
        t=a+o; th=(16+34*math.sin(t))*amp; kn=(22+66*max(0,math.cos(t))**1.4+6*max(0,-math.sin(t)))*amp; an=(2+16*math.sin(t+.5))*amp
        r[f'upperleg.{s_}']=H.turn('X',th)@H.turn('Y',-8*k); r[f'lowerleg.{s_}']=H.turn('X',-kn); r[f'foot.{s_}']=H.turn('X',an)
        r[f'clavicle.{s_}']=H.turn('X',-8*math.sin(t)); r[f'upperarm.{s_}']=H.turn('X',-30*math.sin(t))@base[f'upperarm.{s_}']; r[f'lowerarm.{s_}']=base[f'lowerarm.{s_}']@H.turn('X',-16*math.sin(t+.6))
    r['root']=H.turn('X',-6)@H.turn('Z',9*math.sin(a))@H.turn('Y',4*math.sin(a)); r['spine03']=H.turn('Z',-16*math.sin(a)); r['head']=H.turn('Y',5*math.sin(a+.8))@base['head']
    h.pose(r); lo=min(min(h.at(f'foot.{s_}')[2]-.09 for s_ in 'LR'),min(h.at(f'foot.{s_}',h.tail[f'foot.{s_}'])[2] for s_ in 'LR')); h.pose(r,(0,0,-lo+.035*abs(math.cos(a)))); return r
def one_hot(b,n): W=np.zeros((n,len(H.BONES))); W[:,H.IX[b]]=1; return W
def rig(w,o,bone):
    """weights of every point of a finished piece in the bake pose, and where it would be at rest"""
    me=o.data; V=np.array([o.matrix_world@v.co for v in me.vertices]); n=len(V)
    if bone is None: W=w.weights(V)
    elif bone=='gun': W=one_hot('spine01',n)
    elif isinstance(bone,tuple):        # a boot: ankle below, shin above
        k=np.clip((V[:,2]-.1)/.1,0,1)[:,None]; W=one_hot(bone[0],n)*(1-k)+one_hot(bone[1],n)*k
    else: W=one_hot(bone,n)
    G=np.stack([w.h.G[b] for b in H.BONES]); Mx=np.einsum('vb,bij->vij',W,G); R=np.linalg.solve(Mx,np.concatenate([V,np.ones((n,1))],1)[:,:,None])[:,:3,0]; return R,W
def lowered(o,target,cull,cam_=CAMD):
    """a light copy without the faces the player can never see"""
    c=o.copy(); c.data=o.data.copy(); bpy.context.collection.objects.link(c); t=sum(len(p.vertices)-2 for p in c.data.polygons)
    if target<t: d=c.modifiers.new('d','DECIMATE'); d.ratio=target/t; d.use_collapse_triangulate=True
    me,_=evaluated(c); bpy.data.objects.remove(c); b=bmesh.new(); b.from_mesh(me); bmesh.ops.triangulate(b,faces=b.faces[:]); b.normal_update()
    if cull>-1.5: bmesh.ops.delete(b,geom=[f for f in b.faces if f.normal.dot(cam_)<cull],context='FACES')
    for f in b.faces: f.smooth=True
    me=bpy.data.meshes.new('l'); b.to_mesh(me); b.free(); l=bpy.data.objects.new('low',me); bpy.context.collection.objects.link(l); return l
def atlas(lows,share):
    """one picture for all pieces; bigger where the player looks"""
    bpy.ops.object.select_all(action='DESELECT')
    for l in lows: 
        if not l.data.uv_layers: l.data.uv_layers.new(name='u')
        l.select_set(True)
    bpy.context.view_layer.objects.active=lows[0]; bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=1.3,island_margin=0,area_weight=.6); bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.average_islands_scale(); bpy.ops.object.mode_set(mode='OBJECT')
    for l,k in zip(lows,share):
        u=l.data.uv_layers[0].data; a=np.empty(len(u)*2); u.foreach_get('uv',a); u.foreach_set('uv',a*math.sqrt(k))
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.pack_islands(margin=.004,rotate=True); bpy.ops.object.mode_set(mode='OBJECT')
def bake_all(highs,lows,size,spp,expo,path):
    im=bpy.data.images.new('atlas',size,size,float_buffer=True); s=bpy.context.scene; s.render.engine='CYCLES'; s.cycles.device='CPU'; s.cycles.samples=spp; s.cycles.max_bounces=4; s.cycles.use_denoising=False
    b=s.render.bake; b.use_selected_to_active=True; b.cage_extrusion=.05; b.max_ray_distance=.13; b.margin=4; b.use_clear=False; b.target='IMAGE_TEXTURES'
    m=bpy.data.materials.new('bk'); m.use_nodes=True; t=m.node_tree.nodes.new('ShaderNodeTexImage'); t.image=im; m.node_tree.nodes.active=t
    for l in lows: l.data.materials.clear(); l.data.materials.append(m); l.hide_render=True
    for i,(h_,l) in enumerate(zip(highs,lows)):
        for q in highs:            # one weapon at a time in his hands
            if q.name.startswith('gun_'): q.hide_render=not(q==h_ or (q.name=='gun_blaster' and not h_.name.startswith('gun_')))
        l.hide_render=False; bpy.ops.object.select_all(action='DESELECT'); h_.select_set(True); [bpy.data.objects[n].select_set(True) for n in h_.get('with','').split()]; l.select_set(True); bpy.context.view_layer.objects.active=l; bpy.ops.object.bake(type='COMBINED',use_clear=(i==0),margin=4); l.hide_render=True
    a=np.empty(size*size*4,np.float32); im.pixels.foreach_get(a); a=a.reshape(size,size,4)[::-1]; q=np.clip(a[:,:,:3]*expo,0,1); q=np.where(q<.0031308,q*12.92,1.055*np.maximum(q,1e-6)**(1/2.4)-.055)
    from PIL import Image,ImageFilter; Image.fromarray((q*255+.5).astype(np.uint8)).filter(ImageFilter.UnsharpMask(1.6,35,3)).save(path,quality=90); bleed(path); return q
def seen(lows,q,dark=.1):
    """what no light reaches is under something else: leave it out, so it can't poke through in motion"""
    n=q.shape[0]; lum=q.mean(2); gone=0
    for l in lows:
        if l.get('keep'): continue
        b=bmesh.new(); b.from_mesh(l.data); uv=b.loops.layers.uv.active; bad=[]
        for f in b.faces:
            u=[x[uv].uv for x in f.loops]; c=(u[0]+u[1]+u[2])/3; s_=[lum[min(n-1,max(0,int((1-p.y)*n))),min(n-1,max(0,int(p.x*n)))] for p in [c]+[c.lerp(x,.55) for x in u]]
            if max(s_)<dark: bad.append(f)
        gone+=len(bad); bmesh.ops.delete(b,geom=bad,context='FACES'); b.to_mesh(l.data); b.free()
    print('hidden triangles left out',gone,flush=True)
def half(a): return np.asarray(a,np.float32).astype(np.float16).tobytes()
def write(path,parts,w,frames,turned=False):
    """parts: [(low object, bone)]. Points are shared only where place and picture agree. Then every frame: x y z of every point, 16 bits each"""
    P_=[];U=[];I=[];R=[];W=[]
    for l,b in parts:
        me=l.data; r_,w_=rig(w,l,b); uv=me.uv_layers[0].data; mp={}; base=len(U)
        for f in me.polygons:
            t=[]
            for li in f.loop_indices:
                v=me.loops[li].vertex_index; u=uv[li].uv; k=(v,round(u.x*2048),round(u.y*2048))
                if k not in mp: mp[k]=len(U); U.append((u.x,1-u.y)); R.append(r_[v]); W.append(w_[v])
                t.append(mp[k])
            I+=[t[0],t[2],t[1]]
    R=np.array(R); W=np.array(W); F=[]
    for setp in frames: setp(); q=w.h.skin(R,W); q=q*[-1,-1,1] if turned else q; F.append(np.stack([q[:,0],q[:,2],-q[:,1]],1))
    F=np.stack(F); n=len(U)
    with open(path,'wb') as f:
        f.write(b'VMSH'+struct.pack('<III',n,len(I),len(F))); f.write(np.array(U,np.float32).tobytes()); f.write(np.array(I,np.uint32).tobytes()); f.write(half(np.concatenate([F,np.ones((*F.shape[:2],1))],2)))
    print(os.path.basename(path),'points',n,'tris',len(I)//3,os.path.getsize(path)//1024,'KB',flush=True)
def crowd(name,h,w,base,parts,out,budget=(2300,1100,560),size=1024,spp=48,expo=1.35,gait={},gunbudget=300,foe=False,step=run_pose):
    """parts: (detailed object, bone, share of the triangles, share of the picture)"""
    t0=time.time(); fl=P(); fl.box((12,12,.1),(0,0,-.052),mat('fl','#7a7a7c',.9,fog=False),bev=0); fl.obj('floor').location.z=-.015; w.solid.hide_viewport=True
    body=[p for p in parts if p[1]!='gun']; tot=sum(p[2] for p in body); lows=[]
    for o,b,k,_ in parts: lows.append(lowered(o,budget[0]*k/tot*1.5 if b!='gun' else gunbudget,(-2 if isinstance(b,tuple) else -.3),FOE if foe else CAMD))
    for l,p in zip(lows,parts): l['keep']=int(isinstance(p[1],tuple) or p[1]=='gun')
    atlas(lows,[p[3] for p in parts]); seen(lows,bake_all([p[0] for p in parts],lows,size,spp,expo,f'{out}/{name}.webp'),0 if name=='foe_2' else .1); print('baked',round(time.time()-t0),'s',flush=True)
    frames=[(lambda i=i: step(h,base,i/FR,**gait)) for i in range(FR if len(budget)>1 or foe and name[:3]=='foe' else 1)]+[lambda: h.pose(base)]
    have=[sum(len(p.vertices)-2 for p in l.data.polygons) for l,p in zip(lows,parts) if p[1]!='gun']; n0=sum(have)
    for lod in range(len(budget)):
        ls=[]
        for l,p in zip(lows,parts):
            if p[1]=='gun': continue
            h.pose(base); k=min(1,budget[lod]/n0*(1.9 if lod==2 and isinstance(p[1],tuple) and not foe else 1)); c=l
            if k<1: c=l.copy(); c.data=l.data.copy(); bpy.context.collection.objects.link(c); d=c.modifiers.new('d','DECIMATE'); d.ratio=k; me,_=evaluated(c); c.modifiers.clear(); c.data=me
            ls.append((c,p[1]))
        write(f'{out}/{name}_{lod}.vmesh',Reset(ls,h,base),w,frames,foe)
    for l,p in zip(lows,parts):
        if p[1]=='gun':
            h.pose(base); write(f'{out}/{name}_{p[0].name}.vmesh',[(l,'gun')],w,frames,foe); d=l.modifiers.new('d','DECIMATE'); d.ratio=min(1,90/max(1,len(l.data.polygons))); me,_=evaluated(l); l.modifiers.clear(); l.data=me; write(f'{out}/{name}_{p[0].name}_far.vmesh',[(l,'gun')],w,frames,foe)
    print('done',round(time.time()-t0),'s',flush=True)
def Reset(ls,h,base): h.pose(base); return ls
if __name__=='__main__':
    kind,rank,out=sys.argv[1],int(sys.argv[2]),sys.argv[3]; os.makedirs(out,exist_ok=True); light(kind!='man')
    lamps()
    if kind=='foe':
        import brutes
        h,w,parts=brutes.build(rank); crowd(f'foe_{rank}',h,w,dict(h.rot),[(o,b,k,{'face':5.0,'horns':1.2,'skin':1.4}.get(o.name.split('.')[0],.9)) for o,b,k in parts],out,budget=((1700,700,280),(2100,900,380),(7000,))[rank],size=int(os.environ.get('SIZE','1024')),spp=int(os.environ.get('SPP','48')),expo=1.45,foe=True,step=lurch_pose); sys.exit()
    h,w,parts=build(rank); base=dict(h.rot); px={'pack':1.9,'helmet':1.6,'shirt':1.3,'gun':.7,'pants':.9,'skin':.8,'face':1.4}
    if kind=='fig':            # one of them on a barrel, facing the player
        parts=[p for p in parts if not p[0].name.startswith('gun_') or p[0].name=='gun_blaster']; parts=[(o,'spine01' if b=='gun' else b,k) for o,b,k in parts]; px['face']=3.5
        crowd(f'fig_{rank}',h,w,base,[(o,b,k,px.get(o.name.split('.')[0].split('_')[0],1.0)) for o,b,k in parts],out,budget=(3000,),size=512,spp=int(os.environ.get('SPP','48')),expo=1.45,foe=True,step=lambda h,b,p:h.pose(b)); sys.exit()
    crowd(f'{kind}_{rank}',h,w,base,[(o,b,k,px.get(o.name.split('.')[0].split('_')[0],1.0)) for o,b,k in parts],out,size=int(os.environ.get('SIZE','1024')),spp=int(os.environ.get('SPP','48')))
