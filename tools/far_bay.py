"""far_bay.py IN.gmesh OUT.gmesh: the same piece of bridge without its icicles, for where it is too far away to show them.
An icicle is a small loose piece: thin across, taller than it is wide, ending in a point."""
import sys,struct,numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
d=open(sys.argv[1],'rb').read(); nv,ni=struct.unpack_from('<II',d,4); V=np.frombuffer(d,np.float32,nv*12,12).reshape(nv,12); I=np.frombuffer(d,np.uint32,ni,12+nv*48).reshape(-1,3)
_,w=np.unique(np.round(V[:,:3],4),axis=0,return_inverse=True); w=w.ravel(); e=np.concatenate([w[I[:,[0,1]]],w[I[:,[1,2]]]]); _,c=connected_components(coo_matrix((np.ones(len(e)),(e[:,0],e[:,1])),shape=(w.max()+1,)*2),directed=False); c=c[w]
drop=np.zeros(c.max()+1,bool); lo=np.full((c.max()+1,3),9e9); hi=-lo
np.minimum.at(lo,c,V[:,:3]); np.maximum.at(hi,c,V[:,:3]); s=hi-lo; drop=(s[:,0]<.2)&(s[:,2]<.2)&(s[:,1]>.04)&(s[:,1]<1.6)
low=V[:,1]<lo[c,1]+.25*s[c,1]; a=np.full((c.max()+1,3),9e9); b=-a; np.minimum.at(a,c[low],V[low,:3]); np.maximum.at(b,c[low],V[low,:3]); drop&=((b-a)[:,[0,2]].max(1)<.012)
keep=~drop[c[I[:,0]]]; I=I[keep]; u,k=np.unique(I,return_inverse=True); V=V[u]; I=k.reshape(-1,3).astype(np.uint32)
open(sys.argv[2],'wb').write(b'GMSH'+struct.pack('<II',len(V),I.size)+V.tobytes()+I.tobytes()); print('pieces dropped',int(drop.sum()),'points',nv,'->',len(V),'tris',ni//3,'->',len(I))
