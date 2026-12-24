"""Turns kit.py models into small real-time meshes and writes them as .gmesh files for the game.
File: b'GMSH', uint32 verts, uint32 indices, then float32 pos*3, normal*3, uv*2 (material tile, body part), colour*4, uint32 index."""
import kit, bmesh, math, random, struct, os
from kit import *
from mathutils.bvhtree import BVHTree
Q=1.0
SHARP=.55     # corners flatter than this are shaded round
_s,_c,_t,_tu,_b,_d,_po=P.sph,P.cyl,P.tor,P.tube,P.box,P.dome,P.poly
def _n(v,lo): return max(lo,int(round(v*Q)))
P.sph=lambda s,r,loc,m,rot=(0,0,0),seg=24:_s(s,r,loc,m,rot,_n(seg,6))
P.cyl=lambda s,a,b,h,loc,m,rot=(0,0,0),bev=.02,seg=24,bs=2:_c(s,a,b,h,loc,m,rot,bev if Q>.45 else 0,_n(seg,5),max(1,int(bs*Q)))
P.tor=lambda s,R,r,loc,m,rot=(0,0,0),sc=1,n=36,k=12,arc=360:_t(s,R,r,loc,m,rot,sc,_n(n,8),_n(k*.8,3),arc)
P.tube=lambda s,pts,rad,m,k=14,sub=5,flat=1.0,cap=True:_tu(s,pts,rad,m,_n(k,5),max(1,int(sub*Q)),flat,cap)
P.box=lambda s,size,loc,m,rot=(0,0,0),bev=.05,seg=3,taper=(1,1),shift=(0,0):_b(s,size,loc,m,rot,bev if Q>=.1 and (Q>.45 or min(size)>.1) and min(size)>.035 else 0,max(1,min(seg,int(seg*Q))),taper,shift)
def setq(q,sharp=.55):
    global Q,SHARP; Q=q; SHARP=sharp
def tris(bm): return sum(len(f.verts)-2 for f in bm.faces)
def decimated(p,target):
    """collapse a smooth skin to about target triangles, keeping the smooth skin's surface directions"""
    hi=BVHTree.FromBMesh(p.bm); p.bm.normal_update(); p.bm.faces.ensure_lookup_table(); p.bm.verts.ensure_lookup_table()
    o=p.obj('d'); me=o.data; md=o.modifiers.new('d','DECIMATE'); md.ratio=min(1,target/max(1,tris(p.bm)))
    dg=bpy.context.evaluated_depsgraph_get(); m2=bpy.data.meshes.new_from_object(o.evaluated_get(dg)); q=P(); q.mats=list(p.mats); q.bm.from_mesh(m2); bpy.data.objects.remove(o)
    N={}
    for v in q.bm.verts:
        co,no,i,d=hi.find_nearest(v.co); f=p.bm.faces[i]; w=[1/((x.co-co).length+1e-5) for x in f.verts]
        n=Vector((0,0,0))
        for x,k in zip(f.verts,w): n+=x.normal*k
        N[v.index]=n.normalized()
    q.N=N; return q
class Out:
    def __init__(s): s.v=[]; s.i=[]; s.map={}
    def add(s,p,tile,part=0,cull=None,pre=None):
        """tile(material)->(tile, (r,g,b), lit 0..1)"""
        if pre: bmesh.ops.transform(p.bm,matrix=pre,verts=p.bm.verts[:])
        p.bm.normal_update(); p.bm.verts.index_update(); base=len(s.v); mp={}
        N=getattr(p,'N',None)
        for f in p.bm.faces:
            if cull and f.normal.dot(cull[0])<cull[1]: continue
            t=tile(p.mats[f.material_index].name.split('.')[0]); idx=[]
            # smooth faces share their corner direction with every neighbour of the same material unless the edge is sharp
            for l in f.loops:
                v=l.vert
                if N: n=N[v.index]
                elif not f.smooth: n=f.normal
                else:
                    n=Vector((0,0,0))
                    for g in v.link_faces:
                        if g.material_index==f.material_index and g.normal.dot(f.normal)>SHARP: n+=g.normal*g.calc_area()
                    n=n.normalized() if n.length>0 else f.normal
                k=(v.index,t[0],round(n.x,2),round(n.y,2),round(n.z,2))
                if k not in mp: mp[k]=len(s.v); s.v.append([v.co.copy(),n.copy(),t[0],part,t[1],t[2]])
                idx.append(mp[k])
            for j in range(1,len(idx)-1): s.i+= [idx[0],idx[j+1],idx[j]]   # flipped: Godot winds clockwise
        return s
    def ao(s,dist=.55,rays=40,strength=.75,floor=None):
        T=[tuple(s.i[k:k+3]) for k in range(0,len(s.i),3)]; bv=BVHTree.FromPolygons([v[0] for v in s.v],T); rn=random.Random(3)
        dirs=[Vector((rn.gauss(0,1),rn.gauss(0,1),rn.gauss(0,1))).normalized() for _ in range(rays)]
        for v in s.v:
            if v[5]<.5: v.append(1.0); continue
            hit=tot=0
            for d in dirs:
                k=d.dot(v[1])
                if k<=.05: continue
                tot+=k; h=bv.ray_cast(v[0]+v[1]*.012+d*.004,d,dist)
                if h[0] is not None: hit+=k*(1-h[3]/dist*.6)
                elif floor is not None and d.z<0 and (v[0].z-floor)/-d.z<dist: hit+=k*.6
            v.append(1-strength*hit/max(tot,1e-4))
        return s
    def write(s,path):
        V=np.zeros((len(s.v),12),np.float32)
        for i,(c,n,t,p,col,lit,a) in enumerate(s.v): V[i]=(c.x,c.z,-c.y, n.x,n.z,-n.y, t,p, col[0]*a,col[1]*a,col[2]*a,lit)
        os.makedirs(os.path.dirname(path),exist_ok=True)
        with open(path,'wb') as f:
            f.write(b'GMSH'+struct.pack('<II',len(V),len(s.i))); f.write(V.tobytes()); f.write(np.array(s.i,np.uint32).tobytes())
        print(os.path.basename(path),'verts',len(V),'tris',len(s.i)//3)
