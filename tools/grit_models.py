"""Exports the grown-up characters with all their light baked in. usage: STYLE=a|b grit_models.py OUTDIR name,..."""
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from grit import *
from ranks import *
import struct, time
OUT=sys.argv[1]; names=sys.argv[2].split(','); EXPO=1.35 if A else 1.45
os.makedirs(OUT,exist_ok=True); light(); t0=time.time()
fl=P(); fl.box((12,12,.1),(0,0,-.052),mat('fl','#7a7a7c',.9,fog=False),bev=0); fl.obj('floor')
GL={'ember2':(1.0,.33,.06),'hot':(1.0,.55,.12),'ember':(1.0,.62,.08),'hotblue':(1.,.62,.12)}
for n in GL:
    mm=bpy.data.materials[n]; mm.use_nodes=True; N=mm.node_tree.nodes; N.clear(); o=N.new('ShaderNodeOutputMaterial'); e=N.new('ShaderNodeEmission'); e.inputs[0].default_value=(*GL[n],1); e.inputs[1].default_value=1.2; mm.node_tree.links.new(e.outputs[0],o.inputs[0])
def low(p,target,total,cull):
    """reduce one part to its share of the budget and drop what the camera never sees"""
    o=p.obj('part'); r=target/max(1,total)
    if r<1:
        md=o.modifiers.new('d','DECIMATE'); md.ratio=r; me=bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); o.modifiers.clear(); o.data=me
    b=bmesh.new(); b.from_mesh(o.data); b.normal_update()
    bmesh.ops.triangulate(b,faces=b.faces[:]); b.normal_update()
    bad=[f for f in b.faces if f.normal.dot(CAMD)<cull]; bmesh.ops.delete(b,geom=bad,context='FACES')
    for f in b.faces: f.smooth=True
    b.to_mesh(o.data); b.free(); return o
def export(name,parts,target,cull=-.35,spp=40,detail=None,keep=1,puffs=None):
    w={k:tris(p.bm)*(1.9 if detail and k==5 else 1) for k,p in parts.items()}; total=sum(w.values()); obs=[(k,low(p,target*w[k]/total,tris(p.bm),cull)) for k,p in parts.items() if len(p.bm.faces)]
    if detail: obs+=[(k,low(p,keep,1,cull)) for k,p in detail.items()]
    V=[]; I=[]
    for k,o in obs:
        c=np.clip(bake(o,spp)*EXPO,0,1); me=o.data; mp={}; pm=[i for i,x in enumerate(me.materials) if x.name.startswith('paint')]
        for poly in me.polygons:
            tri=[]; pt=float(poly.material_index in pm)
            for li in poly.loop_indices:
                v=me.loops[li].vertex_index; q=c[li]; hit=None
                for idx,col,pp in mp.setdefault(v,[]):
                    if pp==pt and abs(np.sqrt(col)-np.sqrt(q)).max()<.09: hit=idx; break
                if hit is None: hit=len(V); mp[v].append((hit,q,pt)); co=me.vertices[v].co; no=me.vertices[v].normal; V.append((co.x,co.z,-co.y,no.x,no.z,-no.y,0,k,*(np.where(q<.0031308,q*12.92,1.055*np.maximum(q,1e-6)**(1/2.4)-.055)),pt))
                tri.append(hit)
            I+=[tri[0],tri[2],tri[1]]
    for k,o in obs: bpy.data.objects.remove(o)
    if puffs:                  # cigar smoke: small balls the shader lets rise from the ember; u tells them apart
        for i in range(puffs):
            b=bmesh.new(); bmesh.ops.create_icosphere(b,subdivisions=1,radius=1); b0=len(V)
            for v in b.verts: g_=.8+.14*v.co.z; V.append((v.co.x,v.co.z,-v.co.y,v.co.x,v.co.z,-v.co.y,i/puffs,7,g_,g_,g_,0))
            for f in b.faces: j=[v.index for v in f.verts]; I+=[b0+j[0],b0+j[2],b0+j[1]]
            b.free()
    V=np.array(V,np.float32)
    with open(f'{OUT}/{name}.gmesh','wb') as f: f.write(b'GMSH'+struct.pack('<II',len(V),len(I))); f.write(V.tobytes()); f.write(np.array(I,np.uint32).tobytes())
    print(name,'verts',len(V),'tris',len(I)//3,round(time.time()-t0),'s',flush=True)
gmesh.setq(.8)
for n in names:
    k=n.split('_')
    some=lambda D:{a:b for a,b in D.items() if len(b.bm.faces)}
    if k[0]=='body':           # body_RANK_LOD_VARIANT, its weapon only there to cast its shade
        r,l=int(k[1]),int(k[2]); G,D,W=man(r,'blaster',int(k[3])); w=W.obj('w'); export(n,G,(3400,1400,560)[l],detail=some(D),keep=(1,.8,.4)[l],puffs=(4,3,2)[l] if r==3 else None); bpy.data.objects.remove(w)
    elif k[0]=='arm':          # arm_RANK_GUN_LOD, held by a body that is left out
        G,D,W=man(int(k[1]),k[2]); b=P(); [b.merge(x) for x in (*G.values(),*D.values())]; o=b.obj('b'); export(n,{6:W},(900,330)[int(k[3])]); bpy.data.objects.remove(o)
    elif k[0]=='fig':          # fig_RANK: whole, and facing the player, for the barrels
        G,D,W=man(int(k[1])); D[6].merge(W); T=Matrix.Rotation(math.pi-.35,4,'Z')
        for q in (*G.values(),*D.values()): q.bm.transform(T)
        export(n,G,3000,detail=some(D),keep=.9)
    elif k[0]=='beast': export(n,beast(int(k[1])),(2000,620,230)[int(k[2])])
    elif k[0]=='boss': export(n,beast(1),7000,-.5)
    elif k[0]=='gun': p=P(); rifle(p,0,0,0,k[1],2.1); export(n,{0:p},1500,-2)
    elif k[0]=='drum':
        am_=m('am','#f5a800','#d99a12',.4,.5,na=.05,nb=.75,dirt='#6b4a1a',scale=5,metal=0); dk=m('dk','#23272d','#25272a',.5,nb=.3); stl=m('stl','#c9ced2','#84857f',.35,.5,metal=.4,nb=.5); p=P(); R_=.78
        for i in range(12): p.cyl(R_,R_,.12,(0,0,.06+.12*i),am_ if not 3<i<8 else dk,bev=0,seg=40)
        for z in(.03,.47,.97,1.42): p.tor(R_+.005,.035,(0,0,z),am_ if .1<z<1.3 else dk,n=40,k=8)
        for r_ in(.72,.5,.25): p.cyl(r_,r_,.02,(0,0,1.44+.002/r_),stl,bev=0,seg=32)
        p.cyl(.07,.07,.05,(.42,-.2,1.46),dk,bev=.01,seg=14); export(n,{0:p},2600,-.3)
