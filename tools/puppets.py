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
def arms(a,cells):          # the level pair turned down
  o=a.copy()
  for j,k in enumerate(cells):
    y,x=k//4*288,k%4*288; c=a[y:y+288,x:x+288].copy(); s=solid(c); yy,xx=np.mgrid[:288,:288].astype(np.float32); top=np.where(s.sum(1)>3)[0][0]; row=s[top+8:top+20]; mid=np.where(row.any(0))[0]; mid=(mid[len(mid)//2]); cols=np.where(s[top:top+30,mid-22:mid+22].any(0))[0]; mid=mid-22+(cols[0]+cols[-1])/2
    out=c.copy(); L=[]
    for side in(-1,1):
        dx=(xx-mid)*side; ry=yy-top; arm=(dx>46)&(ry>62)&(ry<106)&s&~((dx<58)&(ry>94)); l,n=N.label(arm); q=N.sum(arm,l,range(1,n+1)); arm=l==1+int(np.argmax(q)); out[N.binary_dilation(arm,iterations=2)&(dx>47)]=KEY
        L.append((side,arm))
    for side,arm in L:
        t=np.radians(33+9*np.sin(2*np.pi*j/8+(1.6 if side>0 else 0))); px,py=mid+side*45,top+76.; u,v=(xx-px)*side,yy-py; su=u*np.cos(t)+v*np.sin(t); sv=-u*np.sin(t)+v*np.cos(t); q=[py+sv,px+side*su]
        al=N.map_coordinates(N.gaussian_filter(arm.astype(np.float32),.6),q,order=1); lay=np.stack([N.map_coordinates(c[...,i],q,order=3,mode='nearest') for i in range(3)],-1); al=np.clip((al-.35)/.4,0,1)[...,None]; out=out*(1-al)+lay*al
    o[y:y+288,x:x+288]=out
  return o
save(arms(G('puppet_giant'),range(8)),'puppet_giant')
a=G('puppet_boss'); 
for k in(8,9): y,x=k//4*288,k%4*288; c=a[y:y+288,x:x+288]; yy,xx=np.mgrid[:288,:288]; ghost=(np.abs(xx-144)>(78 if k==9 else 60))&(yy>(150)); c[ghost]=KEY
save(a,'puppet_boss')
# coming apart. What is torn open glows like the cracks: it is light in there, not blood
def lit(a,cells):
    for k in cells:
        y,x=k//4*288,k%4*288; c=a[y:y+288,x:x+288]; r,g,b=c[...,0],c[...,1],c[...,2]; red=np.clip((r-np.maximum(g,b)*1.7-20)/50,0,1)*solid(c); red=N.gaussian_filter(red,.8)[...,None]; yy=np.mgrid[:288,:288][0][...,None]; red=red*np.clip((190-yy)/30,0,1); c[:]=c*(1-red)+np.clip(c*1.25+np.array([70,48,18]),0,255)*red
    return a
save(lit(arms(G('puppet_giant_break'),(1,2,5)),(1,2,3,5,6)),'puppet_giant_break'); save(lit(G('puppet_boss_break'),(1,2,5,6)),'puppet_boss_break'); a=lit(G('puppet_armour_break'),(1,2,3,5,6)); save(a,'puppet_armour_break')
c=G('puppet_armour_break')[:288,200:270]; m=N.binary_erosion(solid(c),iterations=1); l,n=N.label(m); m=l==1+int(np.argmax(N.sum(m,l,range(1,n+1)))); al=N.gaussian_filter(m.astype(np.float32),.7); ys,xs=np.where(m); c=c.copy(); c[...,2]=np.minimum(c[...,2],c[...,1]*1.05+8); c[...,0]=np.minimum(c[...,0],np.maximum(c[...,1]*2.6,c[...,1]+30)); o=np.dstack([c,al*255])[ys.min()-3:ys.max()+4,max(0,xs.min()-3):xs.max()+4]; h,w=o.shape[:2]; q=np.zeros((160,160,4),np.float32); q[(160-h)//2:(160-h)//2+h,(160-w)//2:(160-w)//2+w]=o; q=np.asarray(Image.fromarray(q.clip(0,255).astype('uint8')).resize((128,128),Image.LANCZOS)).copy(); q[:,:47,3]=0; q[:41,:58,3]=0; Image.fromarray(q).save(f'{O}/shield.png')          # it flies off by itself
