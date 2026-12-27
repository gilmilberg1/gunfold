"""The Golem on the cards that show what did the damage: his lifted fists before the light of the lamps. golem_card.py (from worlds/prague/golem.png)"""
import os,numpy as np
from PIL import Image,ImageFilter
from scipy import ndimage as N
G=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','game','worlds'); S=288; a=Image.open(f'{G}/prague/golem.png'); w,h=a.width//4,a.height//2; c=a.crop((3*w,0,4*w,h)); c=c.crop(c.getchannel('A').point(lambda v:255*(v>40)).getbbox()); k=300/c.width; c=c.resize((300,int(c.height*k)),Image.LANCZOS)
y,x=np.mgrid[:S,:S]/S; r=np.random.default_rng(5); g=np.exp(-(((x-.5)/.42)**2+((y-.42)/.40)**2))[...,None]; sm=N.gaussian_filter(r.normal(size=(S,S)),18); sm=sm/np.abs(sm).max(); b=np.array([16,13,14])+g*np.array([176,104,38])*(1+.35*sm[...,None]); b=Image.fromarray(b.clip(0,255).astype('uint8')).convert('RGBA')
for _ in range(16): e=Image.new('RGBA',(9,9)); e.putpixel((4,4),(255,190,90,255)); e=e.filter(ImageFilter.GaussianBlur(1.1)); e=Image.fromarray((np.asarray(e).astype(float)*np.array([1,1,1,9])).clip(0,255).astype('uint8')); b.alpha_composite(e,(int(r.uniform(0,S-9)),int(r.uniform(0,S-9))))
b.alpha_composite(c,((S-300)//2+6,8) if (S-300)//2+6>=0 else (0,8)); b.convert('RGB').save(f'{G}/storm/cards/golem.webp',quality=92)
