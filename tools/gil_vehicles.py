"""Gil's tank and gunship, cut from their magenta. gil_vehicles.py SRC_DIR OUT_DIR"""
import sys; import numpy as np; from PIL import Image; from scipy import ndimage as N
S,O=sys.argv[1:3]
def key(f,red=False):
    a=np.asarray(Image.open(f).convert('RGB'),np.float32)/255; r,g,b=a[...,0],a[...,1],a[...,2]
    m=np.minimum(r,b)-g; al=1-np.clip((m-.10)/.62,0,1); al=np.where(m<.10,1,al)
    c=(a-(1-al[...,None])*np.array([.985,.012,.99]))/np.maximum(al[...,None],.08); lim=np.maximum(c[...,1]*1.12+.03,0); c[...,0]=np.where(red,c[...,0],np.minimum(c[...,0],np.maximum(lim*1.35,c[...,1]*1.6))); c[...,2]=np.minimum(c[...,2],lim); return np.clip(c,0,1),al
def solid(c,al,q=2.5):
    al=N.minimum_filter(al,3)
    ins=(al>.96).astype(np.float32); w=N.gaussian_filter(ins,q)+1e-5; f=np.stack([N.gaussian_filter(c[...,i]*ins,q)/w for i in range(3)],-1); return np.where(al[...,None]>.96,c,f)
def save(c,al,n,w,pad=6,sy=1.):
    al=np.clip((al-.42)/.5,0,1)
    ys,xs=np.where(al>.2); y0,y1,x0,x1=ys.min()-pad,ys.max()+pad,xs.min()-pad,xs.max()+pad; q=np.concatenate([c*al[...,None],al[...,None]],-1)[y0:y1,x0:x1]; h=int((y1-y0)*w/(x1-x0)*sy)
    im=np.stack([np.asarray(Image.fromarray(q[...,k].astype(np.float32)).resize((w,h),Image.LANCZOS)) for k in range(4)],-1); a=np.clip(im[...,3:],0,1); rgb=im[...,:3]/np.maximum(a,1e-2); ins=(a[...,0]>.6).astype(np.float32); wt=N.gaussian_filter(ins,3)+1e-5; fl=np.stack([N.gaussian_filter(rgb[...,k]*ins,3)/wt for k in range(3)],-1); rgb=np.where(a>.4,rgb,fl)
    Image.fromarray((np.clip(np.concatenate([rgb,a],-1),0,1)*255+.5).astype('uint8')).save(f'{O}/{n}.png'); print(n,w,h,'box',x0,y0,x1,y1)
c,al=key(S+'/vehicle_a.jpg'); H,W=al.shape
# the braced panel on the right takes the plain one on the left, turned over and lit like its neighbours
mid=576; y0,y1,x0,x1=452,534,732,830; src=c[:,::-1][:, (W-2*mid):] if W>2*mid else c[:,::-1]
fl=c[:,::-1]; sh=int(round(2*mid-W)); fl=np.roll(fl,sh,1); fa=np.roll(al[:,::-1],sh,1)
yy,xx=np.mgrid[0:H,0:W]; m=np.zeros((H,W),np.float32); m[y0:y1,x0:x1]=1; m=N.gaussian_filter(m,3)*(al>.98)*(fa>.98)
ref=c[545:600,750:820].reshape(-1,3).mean(0); own=fl[545:600,750:820].reshape(-1,3).mean(0); c=c*(1-m[...,None])+np.clip(fl*(ref/own),0,1)*m[...,None]
save(solid(c,al),al,'tank',440)
c,al=key(S+'/vehicle_b.jpg')
al=al.copy()
al[:172,:]=0                                    # what sticks up from the mast
al[172:236,:534]=0; al[172:236,618:]=0          # the hub's bare arms: the game spins a disc there
al[476:706,506:528]*=(yy[476:706,506:528]>678)|((yy[476:706,506:528]>556)&(yy[476:706,506:528]<612)&(xx[476:706,506:528]>521))      # the thin tail rotor: a smear of air instead
# seen from here a long thin boom with a bar across its end is a cross: the tailplane goes and the boom is drawn as short as
# it looks from behind, so that what is left is a broad body, its engines and its weapons
al[668:,:]=0; al[556:616,:541]=0; al[575:640,612:]=0
al*=np.clip((1-np.hypot((xx-576)/47,np.maximum(yy-596,0)/70))/.06,0,1)**(yy>596)      # a rounded end
cut_,end,k=470,668,.42
def short(a):
    ys=np.concatenate([np.arange(0,cut_),np.arange(cut_,end,1/k)]); yy=np.clip(ys,0,a.shape[0]-1); i=yy.astype(int); f=(yy-i).reshape((-1,)+(1,)*(a.ndim-1)); return a[i]*(1-f)+a[np.minimum(i+1,a.shape[0]-1)]*f
c,al=solid(c,al),al; b=N.gaussian_filter1d(c[cut_:],1.6,axis=0); c=c.copy(); c[cut_:]=b; c,al=short(c),short(al)
# the body behind the wings a little broader, as it is in the game's steeper view
save(c,al,'heli',460,sy=.86)
# the missile lies with its nose to the right; both pictures stand it up. On the barrel its fins are down inside the drum,
# so that no bar crosses the body; in the air the whole of it flies, tail first in its own fire
c,al=key(S+'/missile_magenta.jpg',True); c=solid(c,al); up=lambda a:np.rot90(a,1)
save(up(c),up(al),'missile',150)
yy,xx=np.mgrid[0:al.shape[0],0:al.shape[1]]; part=al*np.clip((xx-392+26*np.sqrt(np.clip(1-((yy-379)/84)**2,0,1)))/2,0,1)      # its foot is round, as it stands on the lid
save(up(c),up(part),'missile_top',150)
