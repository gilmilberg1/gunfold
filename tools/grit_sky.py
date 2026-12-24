"""Sky, haze and a mountain coast for the grown-up daylight look, plus the repeating wave picture the water uses.
usage: STYLE=a|b grit_sky.py OUTDIR WIDTH HEIGHT ; painted by numbers: layers of ridges fading into the air"""
import sys,os,math,numpy as np
from PIL import Image, ImageFilter
OUT,W,H=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]); A=os.environ.get('STYLE','b')=='a'; rng=np.random.default_rng(12); FOV=66
f=H/2/math.tan(math.radians(FOV/2)); hor=H/2-math.tan(math.radians(24))*f
h2=lambda h:(np.array([int(h[i:i+2],16) for i in(1,3,5)])/255)**2.2
def fbm(w,h,sx,sy,oct=6,pers=.55,seed=0):
    """smooth noise by blowing up small random pictures"""
    r=np.random.default_rng(seed); o=np.zeros((h,w)); a=1.; t=0
    for i in range(oct):
        nx,ny=max(2,int(sx*2**i)+2),max(2,int(sy*2**i)+2); q=Image.fromarray(r.random((ny,nx)).astype(np.float32)); o+=a*np.asarray(q.resize((w,h),Image.BICUBIC)); t+=a; a*=pers
    return o/t
y=np.arange(H)[:,None]; x=np.arange(W)[None]; t=(hor-y)/H          # height over the horizon
top,mid,low=(h2('#2f7fd0'),h2('#8cc4ec'),h2('#e3eef2')) if A else (h2('#4d7ca8'),h2('#9db9cc'),h2('#d9dcd8'))
k=np.clip(t/.2,0,1)[...,None]; im=np.where(k<.35,low+(mid-low)*(k/.35),mid+(top-mid)*((k-.35)/.65))*np.ones((1,W,1))
# clouds get flatter towards the horizon
sky=int(hor)+2; v=np.clip((hor-np.arange(sky))/H,.004,1); u=(np.arange(W)-W/2)/W; big=fbm(1400,900,9,7,7,.56,3); d=.045/(v[:,None]+.02); cx=(700+u[None]*d*1500)%1399; cy=(d*560+40)%899
c=big[cy.astype(int),cx.astype(int)]; c2=big[np.clip(cy-14,0,899).astype(int),np.clip(cx-16,0,1399).astype(int)]; cov=np.clip((c-.5)/.09,0,1)**.8*np.clip(v[:,None]/.02,0,1); lit=np.clip(.72+(c-c2)*5,.45,1.05)
cc=(h2('#ffffff') if A else h2('#f1ece2'))[None,None]*lit[...,None]+h2('#8fa6ba')*(1-np.clip(lit,0,1))[...,None]*.6; q=(cov*(.9 if A else .8))[...,None]; im[:sky]=im[:sky]*(1-q)+cc*q
# ridges
for i,(base,amp,col,seed) in enumerate(((.004,.05,'#a9c1d2' if A else '#aebac0',5),(.002,.038,'#7ea2ae' if A else '#8d9fa3',8),(-.001,.024,'#4f7f74' if A else '#69797a',11))):
    r=fbm(W,1,3+i*2,1,7,.52,seed)[0]; r=(r-r.min())/(r.max()-r.min()); valley=np.clip(abs(np.linspace(-1,1,W))*1.5+.12,0,1); hh=(base+amp*r*valley)*H; m=np.clip(hor-y-0+hh*0,None,None); inside=np.clip((hh[None]-(hor-y)),0,1)*(y<=hor+2)
    tex=fbm(W,H//8,40,14,5,.6,seed+30); tex=np.asarray(Image.fromarray(tex.astype(np.float32)).resize((W,int(H*.12)),Image.BICUBIC)); T=np.ones((H,W)); y0=max(0,int(hor)-tex.shape[0]); T[y0:y0+tex.shape[0]]=.82+.42*(tex-.3); hz=np.clip(1-(hor-y)/(amp*H*.4),0,1)[...,None]*(.42,.3,.16)[i]
    col_=h2(col)[None,None]*T[...,None]; col_=col_*(1-hz)+low*hz; im=im*(1-inside[...,None])+col_*inside[...,None]
far=h2('#a9c6d4' if A else '#a3b0b3'); near=h2('#8fb6c8' if A else '#8f9fa4'); g_=np.clip((y-hor)/(H*.03),0,1)[...,None]; sea=far*(1-g_)+near*g_; s=np.clip((y-hor)/2,0,1)[...,None]; im=im*(1-s)+sea*s
im=np.clip(im,0,1)**(1/2.2)*255+rng.normal(0,.7,im.shape); Image.fromarray(np.clip(im,0,255).astype('uint8')).save(f'{OUT}/sky.webp',quality=94)
# waves: a patch of sea that repeats, kept as slopes
n=256; kx=np.fft.fftfreq(n)*n; KX,KY=np.meshgrid(kx,kx); K=np.hypot(KX,KY); K[0,0]=1; wd=(KX*.55+KY*.83)/K; P=np.exp(-(3.2/K)**2)/K**3.4*(np.abs(wd)**2.2+.12); P[0,0]=0; hgt=np.fft.ifft2(np.sqrt(P)*(rng.normal(size=(n,n))+1j*rng.normal(size=(n,n)))).real; gx=np.roll(hgt,-1,1)-np.roll(hgt,1,1); gy=np.roll(hgt,-1,0)-np.roll(hgt,1,0); g=max(gx.std(),gy.std()); hn=(hgt-hgt.min())/(hgt.max()-hgt.min())
Image.fromarray(np.clip(np.stack([gx/g*.16+.5,gy/g*.16+.5,hn],-1)*255,0,255).astype('uint8')).save(f'{OUT}/waves.png')
