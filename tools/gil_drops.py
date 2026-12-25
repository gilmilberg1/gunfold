"""Gil's coin (8 steps of a turn) and sentry gun (left, ahead, right), cut from magenta: sheets for the road, coins for the menus and the counter.
gil_drops.py COIN.jpg SENTRY.jpg"""
import sys,os,numpy as np
from PIL import Image,ImageFilter
from scipy import ndimage as N
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','game','worlds','storm')
def cut(f):
    a=np.asarray(Image.open(f).convert('RGB')).astype(np.float32)/255; m=np.minimum(a[...,0],a[...,2])-a[...,1]; key=np.array([.99,.02,.98])
    al=np.clip(1-(m-.06)/.62,0,1); c=np.clip((a-(1-al[...,None])*key)/np.maximum(al[...,None],.12),0,1)
    lim=np.maximum(c[...,1],c[...,0]*.0)*1.05+.02; c[...,2]=np.minimum(c[...,2],lim)                 # nothing here is blue or pink
    al=np.clip((al-.35)/.5,0,1); ins=(N.minimum_filter(al,3)>.97).astype(np.float32); w=N.gaussian_filter(ins,1.6)+1e-5; g=np.stack([N.gaussian_filter(c[...,i]*ins,1.6)/w for i in range(3)],-1)
    c=np.where((ins>.5)[...,None],c,g); far=w<1e-3; ix=N.distance_transform_edt(ins<.5,return_distances=False,return_indices=True); c=np.where(far[...,None],c[ix[0],ix[1]],c); return np.dstack([c,al])
def pic(q): return Image.fromarray((np.clip(q,0,1)*255+.5).astype('uint8'),'RGBA')
def small(q,w,h):
    """scaled by area, colour weighted by cover"""
    p=q.copy(); p[...,:3]*=p[...,3:]; s=np.dstack([np.asarray(Image.fromarray(p[...,i]).resize((w,h),Image.LANCZOS)) for i in range(4)]); s=np.clip(s,0,1); col=np.asarray([np.asarray(Image.fromarray(q[...,i]).resize((w,h),Image.BOX)) for i in range(3)]).transpose(1,2,0)
    s[...,:3]=np.where(s[...,3:]>.06,s[...,:3]/np.maximum(s[...,3:],.06),col); return s
if __name__=='__main__':
    C=cut(sys.argv[1]); l,n=N.label(C[...,3]>.5); o=[s for s in N.find_objects(l) if (s[0].stop-s[0].start)>200]; o.sort(key=lambda s:(s[0].start>380,s[1].start)); assert len(o)==8
    S=np.zeros((256,512,4),np.float32); W=[]
    for i,s in enumerate(o):
        cy,cx=(s[0].start+s[0].stop)/2,(s[1].start+s[1].stop)/2; y,x=int(cy)-142,int(cx)-142; q=np.zeros((284,284,4),np.float32); y0,x0=max(y,0),max(x,0); p=C[y0:y+284,x0:x+284]; q[y0-y:y0-y+p.shape[0],x0-x:x0-x+p.shape[1]]=p; k=np.zeros_like(q[...,3]); k[s[0].start-y:s[0].stop-y,s[1].start-x:s[1].stop-x]=1; q[...,3]*=k
        S[i//4*128:i//4*128+128,i%4*128:i%4*128+128]=small(q,128,128); W.append((s[1].stop-s[1].start)/284)
        if i==0: face=q
    pic(S).save(f'{R}/prize/coin.png'); print('widths',np.round(W,3))
    bright=face.copy(); bright[...,:3]=np.clip(bright[...,:3]*1.22,0,1); b=pic(bright)
    from PIL import Image as I
    def lay(name,x,y,r,X,Y,Wd):
        """a coin over the place where a plain one was painted; the picture shows the screen from (X,Y), Wd wide"""
        f=f'{R}/menu/{name}.png'; im=I.open(f).convert('RGBA'); k=im.width/Wd; d=int(round(2*r*k*284/270)); c=b.resize((d,d),I.LANCZOS); at=(int(round((x-X)*k-d/2)),int(round((y-Y)*k-d/2)))
        sh=I.new('RGBA',im.size); a=I.new('L',im.size); a.paste(c.getchannel('A'),(at[0]+int(k*2),at[1]+int(k*4))); a=a.filter(ImageFilter.GaussianBlur(3*k)); sh.putalpha(a.point(lambda v:int(v*.75))); im=I.alpha_composite(im,sh); t=I.new('RGBA',im.size); t.paste(c,at); I.alpha_composite(im,t).save(f)
    lay('panel_shop',126,1451,39,30,1360,440); lay('btn_shop',429,1426,33,356,1354,332); lay('plate_coins',428,1426,33,356,1354,332); lay('sheet_shop',262,221,22,10,52,700)
    for n,size in(('coin',None),('coin_small',None)):
        f=f'{R}/menu/{n}.png'; w=I.open(f).size[0]; b.resize((w,w),I.LANCZOS).save(f)
    im=I.open(f'{R}/ui/coin.png').convert('RGBA'); c=b.resize((88,88),I.LANCZOS); im.alpha_composite(c,(38,26)); im.save(f'{R}/ui/coin.png')
    f=f'{R}/ui/coin_only.png'; w=I.open(f).size[0]; b.resize((w,w),I.LANCZOS).save(f)
    G=cut(sys.argv[2]); T=np.zeros((352,768,4),np.float32); T0,T1=80,696
    for i in range(3): T[:,i*256:i*256+256]=small(G[T0:T1,i*448:i*448+448],256,352)
    pic(T).save(f'{R}/prize/sentry.png'); print('gun cell 448 x',T1-T0)
