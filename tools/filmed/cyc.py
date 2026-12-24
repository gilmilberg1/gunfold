import sys,numpy as np; sys.path.insert(0,'/tmp/vid'); from mat import *
from concurrent.futures import ProcessPoolExecutor
def one(p):
    k,i=p; A=np.load(f'/tmp/vid/{k}.npy',mmap_mode='r')[i]; al,a=matte(A,k); ys,xs=np.where(al>.5); s=(a*al[...,None]).mean(-1); w=np.concatenate([s,al],0).reshape(2,90,8,160,8).mean((2,4)); return w.ravel(),ys.min(),ys.max(),xs.min(),xs.max(),(al[-3:]>.5).sum(),xs.mean()
if __name__=='__main__':
    for k in 'ab':
        with ProcessPoolExecutor(4) as e: R=list(e.map(one,[(k,i) for i in range(240)],chunksize=10))
        F=np.stack([r[0] for r in R]); np.save(f'{k}_box.npy',np.array([r[1:] for r in R],float)); D=np.sqrt(((F[:,None]-F[None])**2).mean(-1)); np.save(f'{k}_d.npy',D)
        B=np.array([r[1:] for r in R]); print(k,'top',B[:,0].min(),B[:,0].max(),'bottom',B[:,1].min(),B[:,1].max(),'touching frames',(B[:,4]>0).sum(),'left',B[:,2].min(),B[:,2].max(),'right',B[:,3].min(),B[:,3].max())
        sc=sorted((D[i,i+L],i,L) for L in range(14,60) for i in range(0,240-L)); med=[ (L,round(float(np.median(np.diagonal(D,L))),4)) for L in range(10,60)]; print(sorted(med,key=lambda x:x[1])[:8]); print([(round(float(d),4),i,L) for d,i,L in sc[:14]])
