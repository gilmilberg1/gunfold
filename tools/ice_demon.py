"""Gil's sheet of an ice demon on magenta: in all twelve poses the same leg leads, so half a stride is taken from them and the
other half is the same six turned over. ice_demon.py SRC OUT"""
import sys; import numpy as np; from PIL import Image; from scipy import ndimage as N
K=3; im=Image.open(sys.argv[1]).convert('RGB'); a=np.asarray(im.resize((im.width*K,im.height*K),Image.LANCZOS),np.float32)/255; r,g,b=a[...,0],a[...,1],a[...,2]
m=np.minimum(r,b)-g; al=np.clip(1-(m-.16)/.5,0,1); key=np.array([.99,.02,.98]); c=(a-(1-al[...,None])*key)/np.maximum(al[...,None],.1); c[...,0]=np.minimum(c[...,0],c[...,1]*1.03+.02); c=np.clip(c,0,1); al=np.clip((al-.4)/.5,0,1)
ins=(N.minimum_filter(al,5)>.96).astype(np.float32); w=N.gaussian_filter(ins,3)+1e-5; f=np.stack([N.gaussian_filter(c[...,i]*ins,3)/w for i in range(3)],-1); c=np.where(ins[...,None]>.5,c,f)
l,n=N.label(N.binary_dilation(al>.5,iterations=3)); s=N.sum(al,l,range(1,n+1)); big=[i+1 for i in np.argsort(-s)[:12]]; bx={i:N.find_objects(l)[i-1] for i in big}; H=a.shape[0]/3; order=sorted(big,key=lambda i:(int((bx[i][0].start+bx[i][0].stop)/2//H),bx[i][1].start))
CW,CH=int(222*K),int(296*K); tw,th=192,256; cells={}
for k,i in enumerate(order):
    q=(l==i)*al; ys,xs=np.where(q>.4); y1=ys.max()+1; y0=ys.min(); tr=np.where(q[y0+95*K:y0+125*K].min(0)>.5)[0]; mid=(tr[0]+tr[-1])/2; foot=int(CH*.93); T=y1-foot; L=int(mid-CW/2); o=np.zeros((CH,CW,4),np.float32)
    a0,a1=max(T,0),min(T+CH,q.shape[0]); b0,b1=max(L,0),min(L+CW,q.shape[1]); o[a0-T:a1-T,b0-L:b1-L]=np.concatenate([c[a0:a1,b0:b1]*q[a0:a1,b0:b1,None],q[a0:a1,b0:b1,None]],-1); cells[k]=o; print(k,(y1-y0)/K,'lost',round(1-o[...,3].sum()/q.sum(),3))
half=[5,9,8,6,7,3]; sheet=np.zeros((th*2,tw*6,4),np.float32)
for j in range(12):
    o=cells[half[j%6]]; o=o[:,::-1] if j>5 else o; o=np.stack([np.asarray(Image.fromarray(np.ascontiguousarray(o[...,q])).resize((tw,th),Image.LANCZOS)) for q in range(4)],-1); sheet[j//6*th:(j//6+1)*th,j%6*tw:(j%6+1)*tw]=o
A=np.clip(sheet[...,3:],0,1); rgb=np.clip(sheet[...,:3]/np.maximum(A,1e-2),0,1); i_=(A[...,0]>.6).astype(np.float32); wt=N.gaussian_filter(i_,3)+1e-5; fl=np.stack([N.gaussian_filter(rgb[...,j]*i_,3)/wt for j in range(3)],-1); rgb=np.where(A>.4,rgb,fl)
Image.fromarray((np.clip(np.concatenate([rgb,A],-1),0,1)*255+.5).astype('uint8')).save(sys.argv[2])
