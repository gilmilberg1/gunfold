"""break_sheet.py SRC.jpg WHOLE.png OUT.png A,B DEATH json=FILE:key like=KEY [skip=dx] [any option of creature_sheet]
gil's sheet of a strong one coming apart (4 x 3 on magenta) made into the sheet the game plays: six steps of it badly hurt (pose A), six of it
nearly done for (pose B), whose legs are made to step as in creature_sheet.py, and then the eight pictures of its fall (DEATH, eight poses; poses count from 1).
WHOLE.png is its walking sheet, laid out under `like` in FILE: the hurt one is made as tall as the whole one."""
import sys,json,subprocess,os,numpy as np
from PIL import Image
from scipy import ndimage as N
src,whole,out,hurt,death=sys.argv[1:6]; rest=sys.argv[6:]; like=[a for a in rest if a.startswith('like=')][0][5:]; rest=[a for a in rest if not a.startswith('like=')]; f=[a for a in rest if a.startswith('json=')][0][5:].split(':')[0]
im=Image.open(src).convert('RGB'); W,H=im.width//4,im.height//3; hurt=[int(x)-1 for x in hurt.split(',')]; death=[int(x)-1 for x in death.split(',')]; assert len(hurt)==2 and len(death)==8
o=Image.new('RGB',(W*4,H*5),(255,0,255))
def hotter(i):          # no worse standing picture of it: the same one with its cracks burning brighter
    a=np.asarray(i).astype(np.float32); g=np.clip((a[...,1]-np.maximum(a[...,0],a[...,2]))/60,0,1); g=N.gaussian_filter(g,2.2)*(np.minimum(a[...,0],a[...,2])-a[...,1]<40); return Image.fromarray((a+g[...,None]*np.array([110,190,120])).clip(0,255).astype('uint8'))
for j,k in enumerate([hurt[0]]*6+[hurt[1]]*6+death): c=im.crop((k%4*W,k//4*H,k%4*W+W,k//4*H+H)); o.paste(hotter(c) if hurt[0]==hurt[1] and 6<=j<12 else c,(j%4*W,j//4*H))
tmp='/tmp/break_'+os.path.basename(src)[:-4]+'.png'; o.save(tmp)
def tall(rgba): m=(rgba[...,3]>128).any(1); y=np.where(m)[0]; return y[-1]-y[0]
d=json.load(open(f))['creatures'][like]; s=np.asarray(Image.open(whole).convert('RGBA')); ch=s.shape[0]//d['grid'][1]; cw=s.shape[1]//d['grid'][0]; metres=np.median([tall(s[i//d['grid'][0]*ch:(i//d['grid'][0]+1)*ch,i%d['grid'][0]*cw:(i%d['grid'][0]+1)*cw])/ch*d['extent'][1] for i in range(d['count'])])
a=np.asarray(im).astype(int)[:H,:W]; m=(np.minimum(a[...,0],a[...,2])-a[...,1]<90); y=np.where(m.sum(1)>2)[0]; px=y[-1]-y[0]          # the first pose is the whole one
size=metres/(px/(296/1.79)); print(os.path.basename(src),'whole stands',round(float(metres),2),'m, size',round(float(size),3))
size=[a for a in rest if a.startswith('by=')] and float([a for a in rest if a.startswith('by=')][0][3:])*size or size
subprocess.run([sys.executable,os.path.join(os.path.dirname(os.path.abspath(__file__)),'creature_sheet.py'),tmp,out,','.join(map(str,range(20))),'cells=4x5','centre','walk=12',f'size={size}',*[a for a in rest if not a.startswith('by=')]],check=True)
