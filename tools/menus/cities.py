"""The two paintings behind the menus for a city other than London (paint.py): its bridge under its ship, its boss, its aliens, the commando. cities.py OUT_WORLDS"""
import sys,os; WORLDS=sys.argv[1]; sys.argv[1]='/tmp/paint_unused'; os.makedirs('/tmp/paint_unused',exist_ok=True)
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
src=open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'paint.py')).read().split('\na=london(')[0]; exec(src.replace("G+'london_alien.jpg'","G+PIC"))
def city(id,pic,kin,rim,haze,dim,light,ember,tint):
    global PIC,T,ICE,HAZE
    PIC=pic; T=os.path.join(WORLDS,id,''); ICE=rim; HAZE=haze; d=np.array(dim)
    def out(a,n): Image.fromarray((np.clip(a,0,1)*255+.5).astype('uint8')).save(f'{T}{n}.webp',quality=90,method=6)
    a=london(1.0,.5,0); a=CLEAN.get(id,lambda q:q)(a)*d; b=a/d*(d*.55)
    a=glow(a,360,640,330,320,light,.45); a=smoke(a,360,900,tuple(np.array(haze)*.5),.5,3)
    a=figure(a,cut(kin+'_boss',0),360,1010,640,shade=.95,rim=[(-5,4,rim,1.0),(5,3,rim,.6)],low=(930,1015),sharp=60)
    a=smoke(a,800,990,tuple(np.array(haze)*.55),.6,7,1.3); a=host(a,[(950,150,8,260,.30),(1000,190,7,300,.15),(1065,240,5,330,.05)]); a=smoke(a,960,1110,tuple(np.array(haze)*.3),.6,11,1.5)
    a=figure(a,A(80),205,1560,800,shade=.90,rim=[(-5,5,(1,.62,.30),1.2),(4,3,rim,.9)],sharp=110)
    yy=np.mgrid[0:H,0:W][0]; a*=(1-.80*np.clip((yy-1080)/330,0,1))[...,None]; out(grade(embers(a,40,5,col=ember),tint=tint),'back')
    b=glow(b,360,420,420,300,tuple(np.array(light)*.5),.45); b=host(b,[(620,150,8,200,.3),(760,230,6,260,.15),(930,330,4,300,.05)],5); b=figure(b,cut(kin+'_giant',0),330,1560,640,shade=.66,rim=[(4,3,rim,.8)],sharp=50); b=N.gaussian_filter(b,(2.5,2.5,0)); out(grade(embers(b*.62,40,9,col=ember),1.1,tint=tint),'back_end')
def no_pole(q):          # nothing flies from the leaning tower
    x0,x1,y0,y1=38,72,55,122; l=q[y0:y1,x0-6:x0-2].mean(1,keepdims=True); r=q[y0:y1,x1+2:x1+6].mean(1,keepdims=True); t=np.linspace(0,1,x1-x0)[None,:,None]; q=q.copy(); m=np.clip((np.arange(y1-y0)[::-1])/8.,0,1)[:,None,None]; q[y0:y1,x0:x1]=q[y0:y1,x0:x1]*(1-m)+N.gaussian_filter(l*(1-t)+r*t,(3,0,0))*m; return q
CLEAN={'rome':no_pole}
ONE=sys.argv[2:]          # only these, when named
if not ONE or 'paris' in ONE: city('paris','paris_alien.jpg','metal',(.45,1.,.35),(.55,.52,.40),(.72,.72,.66),(.30,.60,.15),(.7,1.,.35),(1.02,1.01,.95))
if not ONE or 'rome' in ONE: city('rome','italy_alien.jpg','lava',(1.,.50,.12),(.60,.38,.26),(.74,.68,.64),(.85,.30,.06),(1.,.5,.12),(1.04,.99,.94))

if not ONE or 'prague' in ONE: city('prague','prague_target.jpg','puppet',(1.,.30,.22),(.62,.50,.46),(.92,.86,.84),(.55,.16,.08),(1.,.62,.25),(1.03,1.,.96))
