"""puppets.py FROM_GIL OUT : gil's Prague sheets made ready for creature_sheet.py.
run: the ring over every head goes (it read as a halo). giant: the level middle arms are turned down, each step a little differently,
as if they pull at strings (stretched out level they read as a cross from afar). boss: only the poses used are kept, without the faint second arms."""
import sys,numpy as np
from PIL import Image
from scipy import ndimage as N
F,O=sys.argv[1:3]; KEY=np.array([255,0,255],np.float32); G=lambda n:np.asarray(Image.open(f'{F}/{n}.jpg').convert('RGB')).astype(np.float32)
def save(a,n): Image.fromarray(a.clip(0,255).astype('uint8')).save(f'{O}/{n}.png')
solid=lambda a:(np.minimum(a[...,0],a[...,2])-a[...,1])<150
a=G('puppet_run'); 
for k in range(12):
    y,x=k//4*288,k%4*288; c=a[y:y+288,x:x+288]; l,n=N.label(solid(c)); s=N.sum(l>0,l,range(1,n+1)); keep=N.binary_dilation(l==1+int(np.argmax(s)),iterations=2); c[~keep]=KEY
save(a,'puppet_run')
save(G('puppet_fall'),'puppet_fall')          # its first pose, with a painted spark on the chest, isn't used
a=G('puppet_giant'); o=a.copy()
for j,k in enumerate(range(8)):
    y,x=k//4*288,k%4*288; c=a[y:y+288,x:x+288].copy(); s=solid(c); yy,xx=np.mgrid[:288,:288].astype(np.float32); top=np.where(s.sum(1)>3)[0][0]; row=s[top+8:top+20]; mid=np.where(row.any(0))[0]; mid=(mid[len(mid)//2]); cols=np.where(s[top:top+30,mid-22:mid+22].any(0))[0]; mid=mid-22+(cols[0]+cols[-1])/2
    out=c.copy(); L=[]
    for side in(-1,1):
        dx=(xx-mid)*side; ry=yy-top; arm=(dx>46)&(ry>62)&(ry<106)&s&~((dx<58)&(ry>94)); l,n=N.label(arm); q=N.sum(arm,l,range(1,n+1)); arm=l==1+int(np.argmax(q)); print(k,side,int(q.max()),end=' '); out[N.binary_dilation(arm,iterations=2)&(dx>47)]=KEY
        L.append((side,arm))
    for side,arm in L:
        t=np.radians(33+9*np.sin(2*np.pi*j/8+(1.6 if side>0 else 0))); px,py=mid+side*45,top+76.; u,v=(xx-px)*side,yy-py; su=u*np.cos(t)+v*np.sin(t); sv=-u*np.sin(t)+v*np.cos(t); q=[py+sv,px+side*su]
        al=N.map_coordinates(N.gaussian_filter(arm.astype(np.float32),.6),q,order=1); lay=np.stack([N.map_coordinates(c[...,i],q,order=3,mode='nearest') for i in range(3)],-1); al=np.clip((al-.35)/.4,0,1)[...,None]; out=out*(1-al)+lay*al
    o[y:y+288,x:x+288]=out
save(o,'puppet_giant')
a=G('puppet_boss'); 
for k in(8,9): y,x=k//4*288,k%4*288; c=a[y:y+288,x:x+288]; yy,xx=np.mgrid[:288,:288]; ghost=(np.abs(xx-144)>(78 if k==9 else 60))&(yy>(150)); c[ghost]=KEY
save(a,'puppet_boss')
