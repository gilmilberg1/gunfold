"""The lower part of the storm sky's sea was the upper part mirrored, and it showed. This lays the waves there again:
larger, slid sideways and slanted, with the colours that were there. sky_sea.py IN OUT"""
import sys,numpy as np
from PIL import Image
import scipy.ndimage as N
a=np.asarray(Image.open(sys.argv[1]).convert('RGB')).astype(np.float32)/255; H,W,_=a.shape
k=W/1500; Y=lambda c: int(H*.6+c*k)
top,axis=Y(55),Y(243)
low=N.gaussian_filter(a,(26,60,0),mode='nearest'); hi=np.clip(a/np.maximum(low,.03),.45,2.2)
yy,xx=np.mgrid[axis-int(60*k):H,0:W].astype(np.float32); t=yy-yy[0,0]
sy=np.clip(axis-8-(H-axis+60*k-t)*.0-(yy.shape[0]-t)/1.45*.62,top,axis-6)
sx=((xx*.80+W*.30+t*.9+14*np.sin(t*.05))%(2*W)); sx=np.where(sx>W-1,2*W-2-sx,sx)
new=np.stack([N.map_coordinates(hi[...,c],[sy,sx],order=1,mode='nearest') for c in range(3)],-1)*low[yy.shape[0]*-1:]
m=np.clip(t/(44*k),0,1)[...,None]; m=m*m*(3-2*m); s=axis-int(60*k)
a[s:]=a[s:]*(1-m)+new*m
Image.fromarray((np.clip(a,0,1)*255+.5).astype('uint8')).save(sys.argv[2],quality=95,method=6)
