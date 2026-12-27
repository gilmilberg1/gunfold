"""War music, played by numpy alone: heavy drums, low strings and dark brass, no tune to hum. Three layers a city, all of one length, so that the game
can let them in one after the other: `low` (a drone and a slow heart), `war` (the drums and the bows), `boss` (brass, anvils, double drums). war_music.py OUT"""
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from war_kit import *
N=lambda m:440*2**((m-69)/12)
def tom(f,d=1.,hard=.5,seed=0):
    """a big skin: its tone falls as it rings, over the slap of the stick"""
    r=np.random.default_rng(seed+int(f)); x=T(d); o=0
    for q,v,k in((1.,1.,4.2),(1.59,.50,7),(2.14,.32,9),(2.65,.22,12),(3.5,.12,16)): fr=f*q*(1+.55*np.exp(-x*38)); o=o+v*np.sin(2*np.pi*np.cumsum(fr)/SR+r.uniform(0,.4))*np.exp(-k*x/d)
    o=drive(o*.8,2.4); s=band(r.normal(0,1,int(.05*SR)),350,3800)*env(.05,.0006,6); o[:len(s)]+=hard*1.1*s; o[-400:]*=np.linspace(1,0,400); return o*np.minimum(1,x/.0015)
def snare(d=.2,seed=0): r=np.random.default_rng(seed); n=band(r.normal(0,1,int(d*SR)),900,8500)*env(d,.0008,6); return n+.6*np.sin(sweep(d,230,150))*env(d,.001,8)
def anvil(d=.9,seed=0): r=np.random.default_rng(seed); x=T(d); return sum(v*np.sin(2*np.pi*f*r.uniform(.99,1.01)*x)*np.exp(-k*x) for f,v,k in((417,.5,7),(1130,.8,6),(1987,.6,8),(2930,.45,11),(4210,.25,16)))+.6*band(r.normal(0,1,len(x)),1500)*np.exp(-90*x)
def crash(d=2.6,seed=1): r=np.random.default_rng(seed); x=T(d); return band(r.normal(0,1,len(x)),2500,11000)*np.exp(-2.6*x)*np.minimum(1,x/.002)
def saws(m,d,voices=5,det=.006,seed=0,vib=.003):
    r=np.random.default_rng(seed+int(m*7)); x=T(d); o=0
    for v in range(voices): f=N(m)*(1+det*(v-(voices-1)/2)/max(1,(voices-1)/2))*(1+vib*np.sin(2*np.pi*r.uniform(4.2,5.6)*x+r.uniform(0,6))*np.minimum(1,x/.5)); o=o+S.sawtooth(2*np.pi*np.cumsum(f)/SR+r.uniform(0,6))
    return o/voices
def swell(x,c0,c1,o=2):          # a tone that opens: from dull to bright and back, by mixing three filterings
    a=band(x,None,c0,o); b=band(x,None,c1,o); return a,b
def brass(ms,d,bright=1800,at=.05,seed=0):
    x=T(d); e=np.minimum(1,x/at)*np.clip((d-x)/min(.25,.4*d),0,1); k=np.minimum(1,x/(at*2.5))*(.55+.45*np.exp(-2.2*x/d)); o=0
    for m in ms: a,b=swell(saws(m,d,4,.004,seed),380,bright); o=o+(a*(1-k)+b*k)*(1. if m<50 else .8)
    return drive(o*e/len(ms)*1.6,1.8)
def bow(m,d,bright,seed=0,bite=1.): x=T(d); y=saws(m,d,5,.007,seed); return (band(y,70,bright)+bite*.35*band(y,900,3800)*np.exp(-22*x))*np.minimum(1,x/.012)*np.clip((d-x)/.05,0,1)
def small(x):          # a phone's speaker has no bass: the overtones that a hard-driven low note grows let the ear supply it
    y=np.concatenate([x[-SR//4:],x]); q=band(y,55,340); q=q/(np.abs(q).max()+1e-9); return x+.95*np.abs(x).max()*band(drive(q,7.),380,2600,1)[SR//4:]*.34+.30*band(y,500,4500,1)[SR//4:]
class Song:
    def __init__(s,bpm,bars,seed): s.B=60/bpm; s.bars=bars; s.n=int(round(bars*4*s.B*SR)); s.r=np.random.default_rng(seed); s.new()
    def new(s): s.L=np.zeros(s.n); s.R=np.zeros(s.n)
    def put(s,beat,x,g=1.,pan=0.):
        k=(int(round(beat*s.B*SR))+np.arange(len(x)))%s.n; np.add.at(s.L,k,x*g*np.cos((pan+1)*np.pi/4)*1.3); np.add.at(s.R,k,x*g*np.sin((pan+1)*np.pi/4)*1.3)
    def done(s,wet,d=2.6,hi=2800):
        s.L=small(s.L); s.R=small(s.R)
        o=np.stack([s.L+wet*wrap(s.L,hall(None,d,hi,3)),s.R+wet*wrap(s.R,hall(None,d,hi,4))]); return o
def drone(s,root,fifth,moves,dark):
    """low strings that hold and lean; moves: how far the upper voice shifts, a step for every quarter of the piece"""
    q=s.bars*4/len(moves)
    for i,(a,b) in enumerate(moves):
        d=(q+1.5)*s.B; x=T(d); e=np.minimum(1,x/(1.2*s.B))*np.clip((d-x)/(1.5*s.B),0,1); w=.75+.25*np.sin(2*np.pi*x/(8*s.B)-1.2)
        for m,g,p in((root+a,1.,0.),(root+12+a,.55,-.5),(fifth+12+b,.45,.5),(root+24+b,.16,.2)): s.put(i*q,band(saws(m,d,6,.008,i*9+int(p*9)),45,dark*(1.6 if m>root+20 else 1.))*e*w,g*.55,p)
def heart(s,f,every=8): 
    for b in range(0,s.bars*4,every): s.put(b,tom(f,1.5,.25),.95); s.put(b+.75,tom(f*.94,1.3,.2),.6)
def drums(s,pat,f,g=1.):
    """pat: one string a voice, sixteen steps a bar; capital letters are the strong beats"""
    for v,(p,k,pan) in enumerate(zip(pat,f,(0.,-.45,.45,-.2))):
        for bar in range(s.bars):
            q=p[bar%len(p)]
            for i,c in enumerate(q):
                if c=='.': continue
                hard=c.isupper(); h=s.r.uniform(.88,1.); s.put(bar*4+i*.25+s.r.normal(0,.006),tom(k*s.r.uniform(.985,1.015),1.1 if k<80 else .6,.7 if hard else .4,v),g*h*(1. if hard else .52),pan)
def bows(s,notes,bright,g=.5,moves=(0,)):
    """short bowed notes in eighths; None is a rest"""
    n=len(notes)
    for i in range(s.bars*8):
        m=notes[i%n]
        if m is None: continue
        a=moves[int(i/8/s.bars*len(moves))]; up=(1.25 if i%8 in(0,3,6) else .8)*s.r.uniform(.92,1.)
        for o,p in((0,-.35),(12,.35)): s.put(i*.5+s.r.normal(0,.008),bow(m+a+o,.30 if i%8 not in(0,) else .42,bright,i%5),g*up*(1. if o==0 else .5),p)
CITY={
 # frost: slow, wide, with a cold glass edge high above
 'london':dict(bpm=76,root=26,fifth=33,moves=[(0,0),(0,1),(-4,0),(-2,-1)],dark=640,hf=52,pat=[['S.......s.s.S...','S.......s.....s.'],['....s.....S...s.','....s.s...S.S.s.'],['..............ss','............ssss']],df=[54,88,128],notes=[50,50,53,50,50,51,50,None],bm=(0,0,-4,-2),br=1500,chords=[(38,45,50,53),(38,44,50,53),(34,41,46,53),(36,43,48,51)],stab=[0,3,6],bell=True),
 # living metal: anvils and a machine's step
 'paris':dict(bpm=84,root=25,fifth=32,moves=[(0,0),(1,0),(0,1),(-2,0)],dark=760,hf=56,pat=[['S...s.S...s.S.s.','S...s.S...S.s...'],['..s...s...s...s.','..s.s.s...s.s.s.'],['........S.......','........S.....ss']],df=[57,96,150],notes=[49,None,49,50,49,None,56,55],bm=(0,1,0,-2),br=1900,chords=[(37,44,49,52),(38,45,50,53),(37,44,49,56),(35,42,47,50)],stab=[0,2,3,6],iron=True),
 'prague':dict(bpm=80,root=29,fifth=36,moves=[(0,0),(-1,0),(-1,1),(-4,0)],dark=680,hf=54,pat=[['S....s..S..s....','S....s..S..s..s.'],['..s..S....s..S..','..s..S.s..s..S.s'],['.......s......s.','.......s....s.ss']],df=[52,92,140],notes=[53,None,53,54,53,None,49,48],bm=(0,-1,-1,-4),br=1600,chords=[(41,48,53,56),(40,47,52,56),(40,46,52,55),(37,44,49,53)],stab=[0,3,5],box=True),          # puppets: a limping step, and a music box that has lost its tune
 # lava: skins, close and fast
 'rome':dict(bpm=92,root=28,fifth=35,moves=[(0,0),(0,0),(1,0),(-2,-2)],dark=700,hf=50,pat=[['S..s..S.S..s..s.','S..s..S.S.s.S.ss'],['s.s.S.s.s.s.S.s.','s.s.S.s.s.ssS.s.'],['......s.......S.','..s...s...s.S.S.']],df=[50,82,118],notes=[52,52,53,52,52,None,55,53],bm=(0,0,1,-2),br=1700,chords=[(40,47,52,55),(40,47,52,56),(41,48,53,57),(38,45,50,54)],stab=[0,3,4,6])}
def city(id):
    c=CITY[id]; s=Song(c['bpm'],16,sum(map(ord,id))); o={}
    drone(s,c['root'],c['fifth'],c['moves'],c['dark']); heart(s,c['hf'])
    for b in range(0,64,16): s.put(b+15.,crash(2.2)[::-1][-int(1.0*s.B*SR):]*.16,.6)          # a breath drawn before every fourth bar
    if c.get('bell'):
        for b,m in((6,86),(22,85),(38,81),(54,80)): d=5.; x=T(d); s.put(b,sum(v*np.sin(2*np.pi*N(m)*q*x) for q,v in((1,1.),(2.003,.4),(2.76,.25)))*np.minimum(1,x/.6)*np.exp(-1.1*x),.055,.6)
    if c.get('box'):
        r=np.random.default_rng(3)
        for bar in range(16):
            for q,m in zip((0,.75,1.5,2.5),r.permutation([77,80,84,85,88])[:4]):
                if r.random()<.28: continue
                d=1.6; x=T(d); s.put(bar*4+q+r.normal(0,.012),sum(v*np.sin(2*np.pi*N(m+c['moves'][bar//4][0])*k*x)*np.exp(-e*x) for k,v,e in((1,1.,3.2),(2.76,.32,6),(5.4,.12,11)))*np.minimum(1,x/.002),.060,float(r.uniform(-.6,.6)))
    o['low']=s.done(.55); s.new()
    drums(s,c['pat'],c['df'],.85); bows(s,c['notes'],c['br'],.50,c['bm'])
    if c.get('iron'):
        for bar in range(16): s.put(bar*4+2.,anvil(.9,bar%3),.20,.5); bar%4==3 and s.put(bar*4+3.5,anvil(.6,5),.13,-.5)
    o['war']=s.done(.38,2.2); s.new()
    for bar in range(16):
        ch=c['chords'][bar//4]
        for i in c['stab']: s.put(bar*4+i*.5,brass(ch,.55*s.B if i else 1.3*s.B,1900 if i else 2400,.03,bar),.62 if i==0 else .42,-.15)
        if bar%4==3: s.put(bar*4,brass([m-12 for m in ch[:2]],4.6*s.B,1200,1.2*s.B,3),.8,.2)
        for i in range(16):
            if i%2==0 or s.r.random()<.35: s.put(bar*4+i*.25,tom(c['df'][1]*(1.35 if i%4 else 1.),.4,.8,i%3),.30 if i%4 else .5,.5 if i%4<2 else -.5)
        if bar%8==0: s.put(bar*4,crash(3.,bar),.30)
        if bar%2==1: s.put(bar*4+3.,anvil(1.,bar),.16,-.4)
        if bar%4==3:
            for i in range(8): s.put(bar*4+3+i*.125,snare(.14,i),.10+.03*i,.1)
    o['boss']=s.done(.42,2.4); return o
def menu():          # the same war, far away: a drone, the ship's groan, one drum
    s=Song(66,12,5); drone(s,26,33,[(0,0),(-4,0),(-2,1)],360); heart(s,50,8)
    for b,m,d in((4,38,5.),(20,34,5.),(36,36,6.)): s.put(b,brass([m,m+7],d,700,1.6,int(b)),.5,-.3)
    for b in (14,30,46): s.put(b,tom(44,2.2,.15),.7,.3); s.put(b+.5,tom(44,2.2,.15),.5,-.3)
    return s.done(.75,3.4,2200)
if __name__=='__main__':
    O=sys.argv[1]; os.makedirs(O,exist_ok=True); want=sys.argv[2:] or [*CITY,'menu']
    def keep(n,x,db):          # every layer gets the loudness it needs; together they must stay under the top, too
        x=x*10**((db-loud(x)[0])/20); x=limit(x); ogg(f'{O}/{n}.ogg',x,2); a,b=loud(x); print(f'{n:14} {x.shape[1]/SR:5.1f}s loud {a:6.1f} on a phone {b:6.1f} peak {np.abs(x).max():.2f} seam {np.abs(x[:,0]-x[:,-1]).max():.3f}',flush=True); return x
    for id in want:
        if id=='menu': keep('menu',menu(),-21.); continue
        o=city(id); y=[keep(f'{id}_{k}',o[k],v) for k,v in(('low',-23.),('war',-20.5),('boss',-19.))]; print('  all three together: peak %.2f'%np.abs(sum(y)).max())
