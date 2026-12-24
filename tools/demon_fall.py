"""Gil's sheet of a demon thrown on his back: 12 poses on green, each cut by its own outline and stood on the same point. demon_fall.py SRC OUT"""
import sys; import numpy as np; from PIL import Image; from scipy import ndimage as N
a=np.asarray(Image.open(sys.argv[1]).convert('RGB'),np.float32)/255; r,g,b=a[...,0],a[...,1],a[...,2]
m=g-np.maximum(r,b); al=1-np.clip((m-.06)/.5,0,1); c=(a-(1-al[...,None])*np.array([.01,.97,.01]))/np.maximum(al[...,None],.08); c[...,1]=np.minimum(c[...,1],np.maximum(c[...,0],c[...,2])*.98); c=np.clip(c,0,1)
al=np.clip((al-.35)/.55,0,1); ins=(N.minimum_filter(al,3)>.96).astype(np.float32); w=N.gaussian_filter(ins,2.2)+1e-5; f=np.stack([N.gaussian_filter(c[...,i]*ins,2.2)/w for i in range(3)],-1); c=np.where(ins[...,None]>.5,c,f)
l,n=N.label(N.binary_dilation(al>.5,iterations=4)); s=N.sum(al,l,range(1,n+1)); big=[i+1 for i in np.argsort(-s)[:12]]; bx={i:N.find_objects(l)[i-1] for i in big}
row=lambda i:sum((bx[i][0].start+bx[i][0].stop)/2>q for q in(410,860)); order=sorted(big,key=lambda i:(row(i),bx[i][1].start)); CW,CH=315,420; tw,th=192,256
sheet=np.zeros((th*2,tw*6,4),np.float32); run=np.asarray(Image.open('../game/worlds/filmed/demon.png').convert('RGBA'),np.float32)/255; rm=run[run[...,3]>.9][:,:3].mean(0)
H0=None
for k,i in enumerate(order):
    q=(l==i)*al; ys,xs=np.where(q>.4); y1=ys.max()+1; mid=int(round((q.sum(0)*np.arange(q.shape[1])).sum()/q.sum())); H0=H0 or y1-ys.min()
    foot=int(CH*.945); y0=y1-foot; x0=mid-CW//2; o=np.zeros((CH,CW,4),np.float32)
    ya,yb,xa,xb=max(y0,0),min(y0+CH,q.shape[0]),max(x0,0),min(x0+CW,q.shape[1]); o[ya-y0:yb-y0,xa-x0:xb-x0]=np.concatenate([c[ya:yb,xa:xb]*q[ya:yb,xa:xb,None],q[ya:yb,xa:xb,None]],-1)
    print(k,'box',xs.min(),ys.min(),xs.max(),ys.max(),'lost',round(1-o[...,3].sum()/q.sum(),3))
    im=np.stack([np.asarray(Image.fromarray(o[...,j]).resize((tw,th),Image.LANCZOS)) for j in range(4)],-1); sheet[k//6*th:(k//6+1)*th,k%6*tw:(k%6+1)*tw]=im
A=np.clip(sheet[...,3:],0,1); rgb=sheet[...,:3]/np.maximum(A,1e-2); own=rgb[A[...,0]>.9].mean(0); print('gain',rm/own,'height px',H0,'metres',1.72*CH/H0,1.72*CW/H0); rgb=np.clip(rgb*np.clip(rm/own,.6,1.3),0,1)
i_=(A[...,0]>.6).astype(np.float32); wt=N.gaussian_filter(i_,3)+1e-5; fl=np.stack([N.gaussian_filter(rgb[...,j]*i_,3)/wt for j in range(3)],-1); rgb=np.where(A>.4,rgb,fl)
Image.fromarray((np.clip(np.concatenate([rgb,A],-1),0,1)*255+.5).astype('uint8')).save(sys.argv[2])
