"""still.py WORLD ... : the bridge of HOLD THE LINE never moves, and is always seen from the same place.
So all its pieces are put together once, and whatever can't be seen from there is left out: what lies behind the eye or beside the picture, and all sides that face away."""
import sys,os,struct,json,numpy as np
G=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','game'); at=lambda p:p.replace('res://',G+'/')
EYE=np.array([0,9.0,9.2]); HALF=30.0; WIDEST=0.8        # as in hold.gd and main.gd; the widest screen it is made for (width / height)
def load(p):
    d=open(at(p),'rb').read(); nv,ni=struct.unpack_from('<II',d,4)
    return np.frombuffer(d,np.float32,nv*12,12).reshape(nv,12).copy(),np.frombuffer(d,np.uint32,ni,12+nv*48).reshape(-1,3).astype(np.int64)
def join(parts):
    V=[];I=[];n=0
    for (v,i),z,s in parts: v=v.copy(); v[:,2]=v[:,2]*s+z; V.append(v); I.append(i+n); n+=len(v)
    return np.concatenate(V),np.concatenate(I)
def seen(V,I,down):
    a=np.radians(down); fwd=np.array([0,-np.sin(a),-np.cos(a)]); up=np.array([0,np.cos(a),-np.sin(a)]); p=V[:,:3].astype(float)-EYE
    d=p@fwd; y=p@up; x=p[:,0]; ty=np.tan(np.radians(HALF+2.5)); tx=np.tan(np.radians(HALF))*WIDEST*1.08
    out=np.zeros(len(I),bool)
    for far in (d<0.3,y>d*ty,y<-d*ty,x>d*tx,x<-d*tx): out|=far[I].all(1)
    A,B,C=(p[I[:,k]] for k in range(3)); n=np.cross(B-A,C-A); w=(n*A).sum(1)/(np.linalg.norm(n,axis=1)*np.linalg.norm(A,axis=1)+1e-12)
    return ~out&(w>-1e-3)           # clockwise is the front here
def small(V,I,down,px):        # loose pieces that would cover less than px points of a 1600 high screen
    from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components
    a=np.radians(down); fwd=np.array([0,-np.sin(a),-np.cos(a)]); up=np.array([0,np.cos(a),-np.sin(a)]); p=V[:,:3].astype(float)-EYE; d=np.maximum(p@fwd,.3); s=np.stack([p[:,0]/d,(p@up)/d],1)*800/np.tan(np.radians(HALF))
    _,w=np.unique(np.round(V[:,:3],3),axis=0,return_inverse=True); w=w.ravel(); e=np.concatenate([w[I[:,[0,1]]],w[I[:,[1,2]]]]); _,c=connected_components(coo_matrix((np.ones(len(e)),(e[:,0],e[:,1])),shape=(w.max()+1,)*2),directed=False); c=c[w]
    lo=np.full((c.max()+1,2),9e9); hi=-lo; np.minimum.at(lo,c,s); np.maximum.at(hi,c,s); z=hi-lo
    return ~((z.min(1)<px)&(z.max(1)<px*6))[c[I[:,0]]]
def weld(V,I):
    _,f,k=np.unique(np.round(V[:,[0,1,2,6,7]]*[2000,2000,2000,8192,8192]),axis=0,return_index=True,return_inverse=True); I=k.ravel()[I]; ok=(I[:,0]!=I[:,1])&(I[:,1]!=I[:,2])&(I[:,0]!=I[:,2]); return V[f],I[ok]
def save(V,I,p):          # nearest first, so that what is hidden is never painted; places, then where in the picture, then the corners, each in one block
    I=I[np.argsort(np.round(-V[:,2][I].max(1)/3),kind='stable')]; u,k=np.unique(I,return_index=True); u=u[np.argsort(k)]; back=np.zeros(len(V),np.uint32); back[u]=np.arange(len(u)); V=V[u]; I=back[I]
    open(at(p),'wb').write(b'FLAT'+struct.pack('<II',len(V),I.size)+V[:,:3].astype(np.float32).tobytes()+V[:,6:8].astype(np.float32).tobytes()+I.astype(np.uint32).tobytes()); return len(V),len(I)
for w in sys.argv[1:]:
    P=at(f'res://worlds/{w}/world.json'); t=open(P).read(); W=json.loads(t); b=W['baked']; near=[1,2] if 'bay_far' in b else range(12); one=load(b['bay']); two=load(b.get('bay_far',b['bay'])); os.makedirs(at(f'res://worlds/{w}/mesh'),exist_ok=True)
    jobs=[(b['bay'],[(one if i in near else two,20.0-10*i,1) for i in range(12)]+([(two,-234.0,26)] if 'tail' in b else []))]
    for s in b['spans']:
        a,c=load(s['mesh']),load(s.get('far',s['mesh'])); jobs.append((s['mesh'],[(c if i>1 else a,float(s.get('shift',0))+60-60*i,1) for i in range(int(s['count']))]))
    out=[]
    for n,parts in jobs:
        down=(W.get('camera') or W['cam'])['down']; V,I=join(parts); was=len(V),len(I); I=I[seen(V,I,down)]; I=I[small(V,I,down,1.6)]; V,I=weld(V,I); k=slice(None); p=os.path.dirname(n)+'/still_'+os.path.basename(n); r=save(V,I[k],p); out.append(p); print(w,os.path.basename(n),'points',was[0],'->',r[0],'tris',was[1],'->',r[1])
    b['still']=out; i=t.index('"'); open(P,'w').write(json.dumps(W,indent=len(t[2:i]))+('\n' if t.endswith('\n') else ''))
