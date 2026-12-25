"""A real explosion for the effects sheet: a ball of hot gas let go in a box of air (incompressible flow on a grid, solved with
FFTs), burning, cooling, rising and turning to smoke, then looked at through its own glow and shade. blast_sim.py OUT.npy [N] [seed]"""
import numpy as np,sys,time
import scipy.fft as F, scipy.ndimage as ND
N=int(sys.argv[2]) if len(sys.argv)>2 else 112; seed=int(sys.argv[3]) if len(sys.argv)>3 else 3
R=np.random.default_rng(seed); f32=np.float32; W=4
g=((np.arange(N)+.5)/N*2-1).astype(f32); Z,Y,X=np.meshgrid(g,g,g,indexing='ij')       # Y up, Z towards the eye
kx=(np.fft.fftfreq(N)*N).astype(f32); kz=kx[:,None,None]; ky=kx[None,:,None]; kr=(np.fft.rfftfreq(N)*N).astype(f32)[None,None,:]; K2=kz**2+ky**2+kr**2; K2[0,0,0]=1
def noise(lo,hi,p=1.7):
    a=F.rfftn(R.standard_normal((N,N,N)).astype(f32),workers=W); k=np.sqrt(K2); a*=(k>=lo)*(k<=hi)/k**p; o=F.irfftn(a,s=(N,)*3,workers=W); return (o/o.std()).astype(f32)
def project(v,div):
    h=[F.rfftn(c,workers=W) for c in v]; d=(h[0]*kr+h[1]*ky+h[2]*kz)*1j*np.pi-F.rfftn(div,workers=W); p=-d/(K2*np.pi**2)
    return [F.irfftn(h[i]-1j*np.pi*k*p,s=(N,)*3,workers=W).astype(f32) for i,k in enumerate((kr,ky,kz))]
idx=np.stack(np.meshgrid(*(np.arange(N,dtype=f32),)*3,indexing='ij'))
def move(fs,v,dt):
    s=dt*N/2; back=np.stack([idx[0]-v[2]*s,idx[1]-v[1]*s,idx[2]-v[0]*s]); return [ND.map_coordinates(f,back,order=1,mode='nearest') for f in fs]
n1,n2,n3=noise(4,9,.8),noise(8,20,.8),noise(12,40)
r=np.sqrt(X**2+(Y+.12)**2+Z**2); ball=r+.030*n1+.018*n2
T=np.clip((.29-ball)/.05,0,1).astype(f32); S=T*.35; fuel=T.copy()
v=[X*0,X*0,X*0]; dirs=[noise(5,16,.8) for _ in range(3)]
frames=[]; steps=84; dt=.016; t0=time.time(); shots=set(np.round(np.linspace(2,steps-1,32)**1.0).astype(int))
grade_=lambda q:np.gradient(q,2/N)
for s in range(steps):
    push=44*np.exp(-s/4.5)*fuel*np.clip(1+.55*n1+.4*n2,0,3)
    v=project(v,push.astype(f32))
    if s<9:
        for i in range(3): v[i]+=dirs[i]*.55*T
    wz,wy,wx=[None]*3; dv=[np.gradient(c,2/N) for c in v]       # d/dz, d/dy, d/dx
    w=[dv[2][1]-dv[1][0],dv[0][0]-dv[2][2],dv[1][2]-dv[0][1]]; m=np.sqrt(w[0]**2+w[1]**2+w[2]**2)+1e-5; gz,gy,gx=np.gradient(m,2/N); l=np.sqrt(gx**2+gy**2+gz**2)+1e-3; gx/=l; gy/=l; gz/=l; e=.034
    v[0]+=e*(gy*w[2]-gz*w[1])*dt*18; v[1]+=e*(gz*w[0]-gx*w[2])*dt*18+(T*2.6+S*.25)*dt; v[2]+=e*(gx*w[1]-gy*w[0])*dt*18
    drag=np.exp(-dt*2.0); v=[c*drag for c in v]
    T,S,fuel,n3=move([T,S,fuel,n3],v,dt); v=move(v,v,dt)
    cool=.42+1.15*s/steps; T=np.clip(T-dt*cool*(.5+T*T*1.6)*(1+.25*n3),0,1.2).astype(f32); S=np.clip(S+dt*2.6*np.clip(T,0,1)*(T>.05)*1.4,0,2)*np.exp(-dt*(.3+4.2*(s/steps)**1.5)); fuel*=.86
    if s in shots: frames.append((T.copy(),S.copy()))
    if s%20==0: print(s,round(time.time()-t0),float(np.abs(v[0]).max()),flush=True)
def look(T,S,k):
    den=(S*26+np.clip(T,0,1)*16)*(1+.35*np.clip(n3,-1.5,1.5)); step=2/N
    shade=np.exp(-np.clip(np.cumsum(den[:,::-1,:],1)[:,::-1,:]*step*.8,0,6))*.75+.18        # light from above
    heat=np.clip(T,0,1.1); C=np.stack([np.interp(heat,[0,.12,.3,.5,.75,1],c) for c in ([0,.35,1.5,2.6,3.6,4.2],[0,.03,.30,.95,2.0,3.2],[0,.004,.03,.12,.55,1.7])],-1)*2.0
    smoke=np.array([.115,.098,.088])*1.0; col=C*(np.clip(T,0,1)**.5)[...,None]+smoke*shade[...,None]*2.2+np.array([.5,.12,.02])*ND.gaussian_filter(T,3)[...,None]*1.6
    al=1-np.exp(-den*step); ahead=np.cumprod(1-al[::-1],0)[::-1]; vis=np.concatenate([ahead[1:],np.ones_like(ahead[:1])],0)*al
    rgb=(col*vis[...,None]).sum(0); a=vis.sum(0); return np.concatenate([rgb,a[...,None]],-1)[::-1]
o=np.stack([look(T,S,i/23) for i,(T,S) in enumerate(frames)]).astype(f32); np.save(sys.argv[1],o); print('done',o.shape,round(time.time()-t0))
