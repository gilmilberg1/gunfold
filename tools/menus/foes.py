"""The little portraits on the wave plates: the horde, an ironhide, a giant, Ironhorn; and the things for sale. foes.py OUT"""
import sys,numpy as np; from PIL import Image; import scipy.ndimage as N
O=sys.argv[1]; S=208
def ground(a,b,cx=.5,cy=.42):
    y,x=np.mgrid[0:S,0:S]/S; d=np.clip(np.hypot(x-cx,(y-cy)*1.1)/.72,0,1)[...,None]; return np.array(a)*(1-d)+np.array(b)*d
def key(p):
    a=np.asarray(Image.open(p).convert('RGB')).astype(np.float32)/255; g=a[...,1]-np.maximum(a[...,0],a[...,2]); al=np.clip(1-(g-.06)/.22,0,1); a[...,1]=np.minimum(a[...,1],np.maximum(a[...,0],a[...,2])+.03); return Image.fromarray((np.concatenate([a,al[...,None]],-1)*255).astype('uint8'))
def put(bg,im,cx,top,h,shade=1.,rim=(1,.5,.16),flip=False):
    im=im.crop(im.getbbox()); im=im.resize((max(1,int(im.width*h/im.height)),int(h)),Image.LANCZOS); im=im.transpose(0) if flip else im
    lay=Image.new('RGBA',(S,S)); lay.alpha_composite(Image.new('RGBA',(S,S))); lay.paste(im,(int(cx-im.width/2),int(top)),im); a=np.asarray(lay).astype(np.float32)/255; al=a[...,3:]
    edge=np.clip(al-N.shift(al,(3,-3,0),order=1),0,1)+np.clip(al-N.shift(al,(3,3,0),order=1),0,1); c=a[...,:3]*shade+np.array(rim)*N.gaussian_filter(edge,(1.2,1.2,0))*.9; return bg*(1-al)+c*al
def out(n,a): a=np.clip(a,0,1); a=a*(1.06)-.02; Image.fromarray((np.clip(a,0,1)*255).astype('uint8')).save(f'{O}/{n}.webp',quality=93)
D=lambda i:Image.open(f'/tmp/art/cut_b{i}.png'); I=key('/mnt/project-files/gunfold-build/unreleased/from-gil/armoured_green.jpg')
hot=([.62,.24,.07],[.07,.035,.03]); steel_=([.30,.36,.44],[.03,.035,.045])
b=ground([.70,.28,.08],[.09,.04,.03])
for i,(x,t,h,q,w) in enumerate([(24,34,230,.62,.25),(184,34,230,.62,.25),(104,62,280,1.05,.7)]): b=put(b,D(170+[2,8,4][i]),x,t,h,q,(w,w*.45,w*.14))
out('foe_swarm',b)
out('foe_giant',put(ground([.75,.20,.05],[.06,.02,.02]),D(174),104,14,330,1.1,(.7,.32,.08)))
out('foe_iron',put(ground(*steel_),I,104,10,250,1.12,(.4,.5,.68)))
out('foe_boss',put(ground([.85,.32,.05],[.05,.02,.02],cy=.5),I,104,4,420,1.15,(1,.5,.1)))
print('ok')
