"""Gil's sheet of an armoured soldier, 12 poses on magenta: cut out, the rifle turned from pointing left to pointing ahead,
and ten poses put in the order in which the legs really take turns. trooper_sheet.py SRC OUT [debug]"""
import sys; import numpy as np; from PIL import Image; from scipy import ndimage as N
K=3; im=Image.open(sys.argv[1]).convert('RGB'); a=np.asarray(im.resize((im.width*K,im.height*K),Image.LANCZOS),np.float32)/255; r,g,b=a[...,0],a[...,1],a[...,2]
m=np.minimum(r,b)-g; al=np.clip(1-(m-.10)/.55,0,1); key=np.array([.99,.02,.98]); c=(a-(1-al[...,None])*key)/np.maximum(al[...,None],.1)
lim=c[...,1]*1.12+.015; c[...,0]=np.minimum(c[...,0],np.maximum(lim,c[...,1]*1.35)); c[...,2]=np.minimum(c[...,2],lim); c=np.clip(c,0,1); al=np.clip((al-.4)/.5,0,1)
ins=(N.minimum_filter(al,5)>.96).astype(np.float32); w=N.gaussian_filter(ins,3)+1e-5; f=np.stack([N.gaussian_filter(c[...,i]*ins,3)/w for i in range(3)],-1); c=np.where(ins[...,None]>.5,c,f)
l,n=N.label(N.binary_dilation(al>.5,iterations=3)); s=N.sum(al,l,range(1,n+1)); big=[i+1 for i in np.argsort(-s)[:12]]; bx={i:N.find_objects(l)[i-1] for i in big}
H=a.shape[0]/3; order=sorted(big,key=lambda i:(int((bx[i][0].start+bx[i][0].stop)/2//H),bx[i][1].start))
CW,CH=int(160*K),int(303*K)        # the cell in metres is 1.020 x 1.932
out=[]
for k,i in enumerate(order):
    q=(l==i)*al; ys,xs=np.where(q>.4); y0,y1=ys.min(),ys.max()+1; hs=int(12*K)
    row=q[y0+hs:y0+hs+4*K]; xx=np.where(row.max(0)>.5)[0]; seg=np.split(xx,np.where(np.diff(xx)>3)[0]+1); h=max(seg,key=len); cx=(h[0]+h[-1])/2
    # the rifle: whatever is left of the helmet and above the shoulder plate
    Y,X=np.mgrid[0:q.shape[0],0:q.shape[1]]; dx=(X-cx)/K; dy=(Y-y0)/K
    edge=np.where(dx<-40,60,np.clip(33.5+(-dx-20)*-.06,31,36)); gun=(dx<-16.5)&(dy<np.where(dx<-38,36.5,33.5))&(q>0)
    body=q*(~gun)
    # what stands: back foot on the ground line
    foot=int(CH*.889); T=y1-foot; tr=np.where(q[y0+75*K:y0+110*K].max(0)>.5)[0]; mid=(tr[0]+tr[-1])/2; L=int(.35*cx+.65*mid-CW/2)
    def cell(ch):
        o=np.zeros((CH,CW),np.float32); a0,a1=max(T,0),min(T+CH,q.shape[0]); b0,b1=max(L,0),min(L+CW,q.shape[1]); o[a0-T:a1-T,b0-L:b1-L]=ch[a0:a1,b0:b1]; return o
    B=np.stack([cell(c[...,j]*body) for j in range(3)]+[cell(body)],-1); G=np.stack([cell(c[...,j]*q*gun) for j in range(3)]+[cell(q*gun)],-1)
    out.append((B,G,cx-L,y0-T,(y1-y0)/K)); print(k,'height',(y1-y0)/K,'cx',round((cx-L)/K,1),'top',round((y0-T)/K,1))
if len(sys.argv)>3:
    o=np.concatenate([np.concatenate([out[r*6+k][0]*np.array([1,1,1,1])+out[r*6+k][1]*np.array([1.5,.4,.4,1]) for k in range(6)],1) for r in range(2)],0); bg=np.array([.45,.5,.45]); Image.fromarray((np.clip(o[...,:3]+bg*(1-o[...,3:]),0,1)*255).astype('uint8')).resize((CW*6//2,CH*2//2)).save('/tmp/tr/d.png'); sys.exit()

# the rifle seen from behind and above, aimed ahead: receiver, handguard, barrel and muzzle, lit from the left like the man
YY,XX=np.mgrid[0:CH,0:CW].astype(np.float32); grain=N.gaussian_filter(np.random.default_rng(3).standard_normal((CH,CW)),1.2)*.05
def gun(cx1,y1):
    B0,B1=np.array([cx1-19*K,y1+44*K]),np.array([cx1-24.5*K,y1-15*K]); v=(B1-B0); Lb=np.hypot(*v); v/=Lb; t=((XX-B0[0])*v[0]+(YY-B0[1])*v[1])/Lb; n=(-(XX-B0[0])*v[1]+(YY-B0[1])*v[0])/K
    o=np.zeros((CH,CW,4),np.float32)
    for t0,t1,w0,w1,base in ((.62,.95,1.75,1.55,.17),(.93,1.0,2.35,2.35,.13),(.24,.66,4.3,3.5,.20),(.0,.30,4.9,4.7,.16)):
        w=w0+(w1-w0)*np.clip((t-t0)/(t1-t0),0,1); a_=np.clip((w-np.abs(n))*K/1.5+.5,0,1)*np.clip((t-t0)*Lb/2+.5,0,1)*np.clip((t1-t)*Lb/2+.5,0,1); q=np.clip(n/w,-1,1)
        lit=base*(.55+.9*np.sqrt(np.clip(1-q*q,0,1)))+.20*np.exp(-((q-.38)/.22)**2)+grain*.6
        if t0==.24: lit=lit*(1-.45*(np.abs(((t-t0)*Lb/K/4.6)%1-.5)<.16)*(np.abs(q)<.62))
        c_=lit[...,None]*np.array([1.,1.02,1.06]); o[...,:3]=o[...,:3]*(1-a_[...,None])+np.clip(c_,0,1)*a_[...,None]; o[...,3]=o[...,3]*(1-a_)+a_
    return o
ORDER=[11,0,3,6,5,7,4,8,1,2]; tw,th_=177,336; sheet=np.zeros((th_*2,tw*10,4),np.float32)
for n in range(20):
    B_,_,cx1,y1,_=out[ORDER[n%10]]; g_=gun(cx1,y1); o=g_*(1-B_[...,3:])+B_
    o=np.stack([np.asarray(Image.fromarray(o[...,j]).resize((tw,th_),Image.LANCZOS)) for j in range(4)],-1); r=n//10; sheet[r*th_:(r+1)*th_,(n%10)*tw:(n%10+1)*tw]=o
A=np.clip(sheet[...,3:],0,1); rgb=np.clip(sheet[...,:3]/np.maximum(A,1e-2),0,1); i_=(A[...,0]>.6).astype(np.float32); wt=N.gaussian_filter(i_,3)+1e-5; fl=np.stack([N.gaussian_filter(rgb[...,j]*i_,3)/wt for j in range(3)],-1); rgb=np.where(A>.4,rgb,fl)
Image.fromarray((np.clip(np.concatenate([rgb,A],-1),0,1)*255+.5).astype('uint8')).save(sys.argv[2])
al_=A[...,0].reshape(2,th_,10,tw).max((0,2)); ys,xs=np.where(al_>.1); from scipy.spatial import ConvexHull as CH_; pt=np.stack([xs/tw,ys/th_],1); print('hull',[[round(float(q),4) for q in pt[v]] for v in CH_(pt).vertices][::3])
