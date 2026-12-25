"""A saw blade seen flat from above: teeth, brushed steel, seven slots, a dark hub. saw_pic.py OUT.png"""
import sys,numpy as np; from PIL import Image; from scipy import ndimage as N
S=768; y,x=(np.mgrid[0:S,0:S]-S/2+.5)/(S/2); r=np.hypot(x,y); a=np.arctan2(y,x); T=22
f=(a*T/(2*np.pi))%1; edge=.80+.17*f**1.6                              # every tooth climbs slowly and drops at once
al=np.clip((edge-r)*S/3.2,0,1); rn=np.random.default_rng(3)
ring=N.map_coordinates(N.gaussian_filter1d(rn.standard_normal((900,)),1.2),[np.clip(r*880,0,899)],order=1)*.05
shine=.5+.5*np.cos(2*(a-.9)); shine=shine**3*.55+.5*np.clip(np.cos(3*(a+.4)),0,1)**6*.35
c=np.array([.36,.38,.40])*(1+ring[...,None])*(.62+shine[...,None]*1.1); c=c*np.array([1.05,1.,.95])
rim=np.clip((r-.70)/.05,0,1); c=c*(1-.12*rim[...,None])+rim[...,None]*.16*shine[...,None]
hot=np.clip((r-(edge-.075))/.07,0,1)[...,None]; c=c*(1-hot*.75)+hot*.75*np.array([1.,.62,.26])
slot=np.zeros_like(r)
for k in range(7):
    t=((a-r*1.5-k*2*np.pi/7+np.pi)%(2*np.pi))-np.pi; slot=np.maximum(slot,np.clip((.022-np.abs(t*r))/.008,0,1)*np.clip((r-.38)/.02,0,1)*np.clip((.60-r)/.02,0,1))
c=c*(1-.88*slot[...,None])
hub=np.clip((.24-r)*90,0,1)[...,None]; c=c*(1-hub)+hub*np.array([.10,.10,.11])*(.8+shine[...,None]*.8); lip=np.exp(-((r-.24)/.012)**2)[...,None]; c=c+lip*.25; cen=np.clip((.09-r)*120,0,1)[...,None]; c=c*(1-cen)+cen*np.array([.85,.42,.10])
o=np.concatenate([np.clip(c,0,1),al[...,None]],-1); Image.fromarray((o*255).astype('uint8')).resize((256,256),Image.LANCZOS).save(sys.argv[1])
