"""offer_icons.py [offer_icons.jpg]: one clear object for everything the bridge sells: worlds/storm/offer/{laser,shield,sentry}.png, 256 x 256, nothing behind them.
Without gil's sheet the laser and the shield are painted here, and the sentry is his own from the road."""
import os,numpy as np
from PIL import Image,ImageFilter
G=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','game/worlds/storm'); O=G+'/offer'; os.makedirs(O,exist_ok=True)
N=768; y,x=np.mgrid[0:N,0:N].astype(float)/N; S=lambda a,b,t:np.clip((t-a)/(b-a),0,1)**2*(3-2*np.clip((t-a)/(b-a),0,1))
def out(c,a,n): Image.fromarray((np.dstack([np.clip(c,0,1),np.clip(a,0,1)])*255).astype('uint8'),'RGBA').resize((256,256),Image.LANCZOS).save(f'{O}/{n}.png')
def mix(a,b,t): return a*(1-t[...,None])+np.array(b)*t[...,None]
# the shield: a plate that comes to a point, steel rim, blue light within
u=(x-.5)*2; top=.12+.05*np.abs(u)**2; low=.95-.62*np.abs(u*1.12)**1.9; w=.80
d=np.minimum(np.minimum((y-top),(low-y))*1.0,(w-np.abs(u))*.5); a=S(0,.008,d); rim=1-S(.052,.062,d)
steel=.52+.34*(1-y)+.16*np.sin(np.pi*S(0,.055,d)); c=np.dstack([steel*.92,steel*.97,steel*1.04])
g=np.exp(-((u*1.3)**2+((y-.44)*2.1)**2)*1.1); blue=np.dstack([.06+.42*g,.30+.62*g,.72+.36*g])*(1+.10*np.sign(-u))[...,None]*(.86+.14*S(.0,.5,1-y))[...,None]
c=np.where(rim[...,None]>.5,c,blue); c=mix(c,(.02,.05,.10),(1-S(.0,.006,np.abs(d-.058)))*.9); c=mix(c,(1,1,1),S(.03,.0,np.abs(u+.30+.5*(y-.4)))*(d>.075)*(y<.62)*.35); c=mix(c,(.02,.04,.07),(1-S(.004,.014,d))); out(c,a,'shield')
# the laser: a beam that comes from below and burns at its end
p=np.array([.30,1.02]); q=np.array([.62,.34]); t=q-p; L=np.hypot(*t); t/=L; s=(x-p[0])*t[0]+(y-p[1])*t[1]; e=np.abs((x-p[0])*-t[1]+(y-p[1])*t[0]); on=S(L+.02,L-.02,s)
r=np.hypot(x-q[0],y-q[1]); th=np.arctan2(y-q[1],x-q[0]); ray=np.abs(np.cos(th*3.5+.4))**9*S(.36,.06,r)
beam=np.maximum(S(.048,.022,e)*on,S(.13,.06,r)); glow=np.maximum(np.exp(-(e/.075)**2)*on,np.exp(-(r/.17)**2)); hot=np.maximum(ray*1.2,np.exp(-(r/.23)**2)*.5)
al=np.clip(np.maximum(np.maximum(beam,glow*.95),hot),0,1); c=mix(np.dstack([np.full_like(x,.08),np.full_like(x,.62),np.full_like(x,1.)]),(1,.62,.18),np.clip(ray*1.1,0,1)*S(.10,.2,r)); c=mix(c,(1,1,1),beam); out(c,al,'laser')
i=Image.open(G+'/prize/sentry.png').convert('RGBA'); i=i.crop((i.width//3,0,2*i.width//3,i.height)); i=i.crop(i.getbbox()); i.thumbnail((250,250),Image.LANCZOS); o=Image.new('RGBA',(256,256)); o.paste(i,((256-i.width)//2,(256-i.height)//2)); o.save(O+'/sentry.png')
