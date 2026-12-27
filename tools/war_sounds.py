"""Every sound of the fight, built from recordings that anyone may use (game/sfx/SOURCES.md) and a little arithmetic. war_sounds.py OUT [name ...]"""
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from war_kit import *
OUT=sys.argv[1]; ONLY=sys.argv[2:]; os.makedirs(OUT,exist_ok=True)
def save(n,x,peak=.89):
    if ONLY and not any(n.startswith(o) for o in ONLY): return
    x=norm(np.asarray(x),peak); f=min(len(x),300); x[-f:]*=np.linspace(1,0,f); wav(f'{OUT}/{n}.wav',x); a,b=loud(x); print(f'{n:14} {len(x)/SR:5.2f}s  loud {a:6.1f}  on a phone {b:6.1f}')
def loop(n,x,db=0):
    if ONLY and not any(n.startswith(o) for o in ONLY): return
    x=limit(norm(x),db); ogg(f'{OUT}/{n}.ogg',x,3,44100); a,b=loud(x); print(f'{n:14} {len(x)/SR:5.2f}s  loud {a:6.1f}  on a phone {b:6.1f}  seam {abs(x[0]-x[-1]):.3f}')
RIFLE=src('rifle_163460.ogg'); SPAS=src('spas12_156904.ogg'); CANNON=[src(f'cannon_186951_{i}.ogg') for i in range(9)]; HUGE=src('huge_259300.ogg'); RICO=[src(f'ricochet_187533_{i}.ogg') for i in range(6)]
K=lambda n,i: src(f'{n}_{i:03d}.mp3')
def thump(f0,f1,d,k=5,dr=2.5): return drive(np.sin(sweep(d,f0,f1,.55))*env(d,.001,k),dr)
def shot(p,body,low,crack,seed,length=.26,top=9000):
    """one shot: the sharp crack, the body of the gun, the push in the chest. p: its pitch"""
    r=np.random.default_rng(seed); q=p*r.uniform(.955,1.045)
    a=cut(decay(pitch(RIFLE,q),5+4*r.random()),length); a=a+crack*.5*fit(band(pitch(RIFLE,q*1.7),1800)*np.exp(-55*np.arange(int(len(RIFLE)/(q*1.7)))/SR),len(a))
    b=cut(decay(band(pitch(SPAS,q*r.uniform(.9,1.1)),90,1900),13),length); c=thump(190*p*r.uniform(.94,1.06),58*p,.12)
    x=add((0,band(a,170*p,top)),(0,body*b),(0,low*.8*c)); return drive(x/np.abs(x).max(),1.8+r.random()*.5)
GUNS={1:dict(p=1.22,body=.30,low=.35,crack=1.0,rate=9.5),2:dict(p=.98,body=.60,low=.70,crack=.8,rate=11.),3:dict(p=.78,body=.95,low=1.1,crack=.75,rate=12.)}
def fire(rank,many):
    """a squad's fire as one endless stream: an even beat that breathes a little, no two shots alike"""
    g=GUNS[rank]; r=np.random.default_rng(rank*10+many); D=5.6; n=int(D*SR); x=np.zeros(n); far=np.zeros(n); pool=[shot(g['p'],g['body'],g['low'],g['crack'],rank*100+i) for i in range(12)]
    def lay(to,rate,vol,jit,off):
        m=round(D*rate); last=-1
        for i in range(m):
            j=int(r.integers(len(pool))); j=(j+1)%len(pool) if j==last else j; last=j; at=((i+off)/m*D+r.normal(0,jit/rate))%D; s=pool[j]*vol*10**(r.uniform(-3.5,0)/20)*(1.15 if i%4==0 else 1.); k=(int(at*SR)+np.arange(len(s)))%n; np.add.at(to,k,s)
    lay(x,g['rate'],1.,.05,0)
    if many: lay(x,g['rate']*1.13,.62,.13,.5); lay(far,g['rate']*1.6,.55,.25,.3); x+=S.sosfilt(S.butter(2,2600,'low',fs=SR,output='sos'),np.concatenate([far,far]))[n:]
    r2=np.random.default_rng(5); m=int(.6*SR); ir=np.zeros(m)
    for t,v in ((.061,.42),(.113,.30),(.187,.20),(.274,.12)): ir[int(t*SR)]=v
    ir+=r2.normal(0,1,m)*np.exp(-7*np.arange(m)/m)*.012; wet=wrap(x,ir); wet=S.sosfilt(S.butter(1,2600,'low',fs=SR,output='sos'),np.concatenate([wet,wet]))[n:]; return x+wet*(.45 if rank<3 else .6)
for r_ in GUNS:
    for m_ in (0,1): loop(f'fire{r_}_{"many" if m_ else "few"}',fire(r_,m_),.5)
    g=GUNS[r_]; save(f'fire{r_}_end',bridge(shot(g['p'],g['body'],g['low'],g['crack'],r_*7),1.0,1.1,r_,.9))
for i in range(3): save(f'sentry_{i}',bridge(add((0,shot(1.42,.35,.35,.9,300+i,.16)),(.004,.18*cut(band(K('impactMetal_medium',i),900),.09))),.22,.8,i,.35))
for i in range(3): save(f'heligun_{i}',bridge(add((0,shot(.90,.8,.8,.7,320+i,.2)),(.052,.8*shot(.93,.8,.7,.7,330+i,.2))),.3,1.2,i,.45))
def blast(i,p,d,low,crunch,sharp,hi=7000):
    c=cut(pitch(CANNON[i],p),d,.35*d); x=add((0,c),(0,low*thump(120*p,34,min(.6,d),4.5,3)),(0,sharp*.7*decay(band(SPAS,300),14)),(.03,crunch*cut(K('explosionCrunch',i%4),min(d,.9),.3)))
    return bridge(drive(band(x/np.abs(x).max(),38,hi),2.2),.30,1.3,i,.8)
for i in range(4): save(f'boom_s_{i}',blast(i,1.7+.12*i,.55,.5,.35,.8)); 
for i in range(4): save(f'boom_m_{i}',blast(i+2,1.2+.07*i,1.0,.9,.5,.8))
for i in range(3): save(f'boom_l_{i}',add((0,blast(i+5,.82+.05*i,1.9,1.3,.6,1.,6000)),(.0,.45*norm(cut(pitch(HUGE,.62),.85,.4))),(.10,.35*norm(K('lowFrequency_explosion',i%2)))))
save('tank_shot',add((0,1.0*norm(blast(1,1.05,.9,1.3,.2,1.3))),(0,.5*band(pitch(SPAS,.6),60,1500)),(.22,.12*norm(K('impactPlate_heavy',2)))))
for i in range(4): save(f'clank_{i}',add((0,.8*norm(K('impactMetal_heavy',i))),(0,.55*norm(band(K('impactMetal_medium',i),500))),(.006,.30*cut(band(RICO[i],900),.16)),(0,.25*noise(.012)*env(.012,.0005,4))))
for i in range(3): save(f'crumple_{i}',bridge(add((0,norm(K('impactPlate_heavy',i))),(.045,.7*norm(K('impactMetal_heavy',i+1))),(.10,.55*norm(K('impactPlate_medium',i+1))),(.17,.35*norm(K('impactMetal_medium',i))),(0,.5*thump(150,50,.22))),.3,1.,i,.5))
save('burst',add((0,norm(blast(3,1.15,1.1,1.2,.7,1.1))),(.05,.55*norm(K('impactPlate_heavy',3))),(.14,.35*norm(K('impactMetal_heavy',2))),(.27,.25*norm(K('impactMetal_medium',4))),(.42,.16*norm(K('impactMetal_medium',1)))))
# ---- what each kind of alien is made of
def shards(n,seed,lo=2200,hi=7800,d=.5):          # splinters of ice ringing as they fall
    r=np.random.default_rng(seed); p=[]
    for _ in range(n): f=r.uniform(lo,hi); L=r.uniform(.05,.16); p.append((r.beta(1.2,3)*d,r.uniform(.15,.6)*np.sin(2*np.pi*f*T(L))*env(L,.0008,6)+.2*np.sin(2*np.pi*f*1.51*T(L))*env(L,.0008,9)))
    return add(*p)
def fizz(d,seed,lo=1500,hi=6500): r=np.random.default_rng(seed); x=r.normal(0,1,int(d*SR))*(r.uniform(0,1,int(d*SR))>.965); return band(S.fftconvolve(x,np.exp(-np.arange(300)/60.))[:int(d*SR)],lo,hi)*env(d,.01,4)
def knock(f,d): x=T(d); return sum(v*np.sin(2*np.pi*f*q*x) for q,v in((1,1.),(2.41,.55),(4.3,.25)))*env(d,.0006,7)
def stuff(kind,i,big):
    if kind=='ice': return add((0,.9*norm(K('impactGlass_heavy' if big else 'impactGlass_medium',i))),(.004,.5*norm(K('impactGlass_light',i))),(.01,.45*norm(shards(26 if big else 9,i+40*big,d=.6 if big else .25))),(0,.4*band(noise(.05),2500)*env(.05,.0005,6)))
    if kind=='metal': return add((0,.9*norm(K('impactPlate_heavy' if big else 'impactMetal_medium',i))),(.012,.45*norm(K('impactMetal_light',i))),(.0,.4*norm(band(K('impactMetal_heavy',i),200))),(.05,(.5 if big else .22)*cut(band(RICO[i],700),.3)))
    if kind=='shell':          # hollow bone: a dry knock with air behind it, and thin plates that clatter
        r=np.random.default_rng(i+90*big); o=[(0,.7*norm(band(pitch(K('impactGlass_heavy',i),.62),350,5200))),(0,.8*norm(band(pitch(K('impactPlate_medium',i),1.35),300,3600))),(0,.9*knock((410 if big else 620)*r.uniform(.94,1.06),.16 if big else .10))]
        for _ in range(9 if big else 4): t=r.uniform(.03,.55 if big else .22); o.append((t,(.55-.6*t)*knock(r.uniform(700,1700),.06)))
        return add(*o)
    return add((0,.8*norm(K('impactMining',i)*1.)),(0,.7*norm(cut(band(K('explosionCrunch',i%4),250),.5 if big else .22,.1))),(.01,.5*norm(fizz(.6 if big else .28,i+7))),(0,.5*norm(band(K('impactPunch_heavy',i),90))))
for kind in('ice','metal','lava','shell'):
    for i in range(4):
        save(f'die_{kind}_{i}',cut(add((0,stuff(kind,i,False)),(0,.35*thump(210,80,.1))),.42,.12))
    for i in range(3): save(f'break_{kind}_{i}',bridge(add((0,.55*norm(stuff(kind,i,True))),(.17,norm(stuff(kind,i+1,True))),(.17,.7*thump(110,38,.4,4,3)),(.24,.8*norm(stuff(kind,(i+2)%5,True))),(.40,.6*norm(pitch(stuff(kind,i,True),.8))),(.17,.45*norm(cut(CANNON[i+3],.8,.4)))),.35,1.1,i,.7))
# ---- a bullet that hits and does not kill: each target has a voice of its own, short, with most of it between 700 and 4000 Hz, where a phone speaks and the rifles leave room
def ring(d,modes,k,seed=0):          # the body of the thing answering: a few tones that belong to it
    r=np.random.default_rng(seed); return sum(v*np.sin(2*np.pi*f*r.uniform(.97,1.03)*T(d)+r.uniform(0,6))*env(d,.0006,k*q) for f,v,q in modes)
def snap(d=.012,lo=1800): return band(noise(d),lo)*env(d,.0003,5)
for i in range(5):
    j=i%5; q=[1.,1.09,.93,1.17,.87][i]
    save(f'hit_ice_{i}',cut(add((0,norm(band(pitch(K('impactGlass_medium',j),1.12*q),900))),(0,.7*norm(snap())),(.004,.5*norm(shards(7,60+i,2300,5200,.10))),(0,.35*ring(.09,[(1650*q,1,1),(2710*q,.6,1.4)],5,i))),.17,.08))
    save(f'hit_metal_{i}',cut(add((0,norm(band(pitch(K('impactMetal_light',j),.92*q),700))),(0,.6*norm(snap())),(0,.65*ring(.15,[(1240*q,1,1),(2380*q,.7,1.3),(3570*q,.35,1.8)],5,10+i))),.19,.08))
    save(f'hit_lava_{i}',cut(add((0,norm(band(pitch(K('impactMining',j),1.25*q),500))),(0,.6*norm(snap(.012,1400))),(.006,.75*norm(fizz(.17,90+i,1400,5200))),(0,.4*ring(.07,[(820*q,1,1),(1390*q,.6,1.4)],6,20+i))),.20,.09))
    save(f'hit_shell_{i}',cut(add((0,norm(band(pitch(K('impactGlass_light',j),.70*q),600,5000))),(0,.6*norm(snap(.011,1500))),(0,.9*ring(.085,[(930*q,1,1),(2230*q,.6,1.4),(3900*q,.25,2)],6,40+i)),(.035,.30*ring(.05,[(1480*q,1,1)],6,50+i))),.17,.08))
    save(f'hit_plate_{i}',cut(add((0,norm(band(pitch(K('impactPlate_medium',j),1.05*q),350))),(0,.6*norm(snap(.010,1500))),(0,.55*ring(.22,[(690*q,1,1),(1130*q,.8,1.2),(1870*q,.5,1.6),(2960*q,.25,2)],4.5,30+i)),(.012,.45*norm(cut(band(RICO[i],1200),.16,.08)))),.27,.12))
for i in range(4):
    q=[1.,.92,1.08,.86][i]
    save(f'hit_giant_{i}',cut(add((0,norm(drive(norm(pitch(K('impactPunch_heavy',i),.82*q)),2.5))),(0,.8*thump(170*q,58,.18,5,3)),(0,1.5*norm(cut(band(pitch(K('impactMining',i),.80*q),700),.16,.08))),(0,.9*norm(snap(.018,900))),(0,1.1*ring(.16,[(640*q,1,1),(1010*q,1,1.2),(1730*q,.6,1.5)],4.5,40+i))),.30,.14))
    save(f'hit_boss_{i}',cut(add((0,norm(pitch(K('impactMetal_heavy',i),.56*q))),(0,.8*thump(120*q,42,.26,4,3)),(0,1.3*ring(.34,[(312*q,.7,1),(547*q,.9,1.1),(961*q,1,1.2),(1420*q,.8,1.4),(2230*q,.4,1.8)],4,50+i)),(.004,1.2*norm(cut(band(K('impactPlate_heavy',i),800),.2,.1))),(0,.6*norm(snap(.014,1200)))),.42,.2))
for i in range(3): save(f'plate_break_{i}',bridge(add((0,norm(pitch(K('impactPlate_heavy',i),.80))),(0,.7*thump(150,48,.25)),(.03,.6*norm(cut(K('explosionCrunch',i),.35,.2))),(.07,.55*norm(pitch(K('impactMetal_heavy',i+1),.8))),(.15,.35*norm(K('impactMetal_medium',i)))),.3,1.,i,.5))
POT=[src(f'metalPot{k}.mp3') for k in(1,2,3)]
for t in range(3):          # the barrel: hollow at first, then with something loose in it, at last torn sheet
    for i in range(4):
        q=[1.,1.07,.93,1.13][i]*(1-.07*t); x=add((0,norm(band(cut(pitch(POT[i%3],.9*q),.26,.12),200))),(0,.8*ring(.26,[(430*q,1,1),(870*q,.9,1.1),(1390*q,.7,1.4),(2150*q,.4,2)],4+2*t,70+i)),(0,.5*norm(snap(.010,1500))))
        if t: x=add((0,x),*[(.018+.03*n+.008*i,.5*t*norm(cut(band(K('impactMetal_light',(i+n)%5),900),.09,.05))*(.8**n)) for n in range(1+2*t)])
        if t==2: x=drive(norm(x),3.); x=add((0,x),(.01,.7*norm(cut(band(K('impactPlate_medium',i),500),.2,.1))))
        save(f'tin{t}_{i}',cut(x,.24+.04*t,.12))
for i in range(3): save(f'tear_{i}',bridge(add((0,norm(K('impactPlate_heavy',i+1))),(.03,.8*norm(cut(pitch(K('explosionCrunch',i+1),1.4),.3,.15))),(.05,.6*norm(POT[i])),(.13,.5*norm(K('impactMetal_medium',i)))),.25,1.,i,.4))
# ---- creatures: a throat of noise and a torn low tone
def roar(d,f0,f1,form,rough,seed,ring=0):
    r=np.random.default_rng(seed); x=T(d); u=x/d; f=f0*(f1/f0)**u*(1+.05*np.interp(x,np.linspace(0,d,int(d*14)),r.normal(0,1,int(d*14)))); ph=2*np.pi*np.cumsum(f)/SR; am=.5+.5*np.sin(2*np.pi*np.cumsum(rough*(1+.4*np.sin(5*x)))/SR); g=(S.sawtooth(ph)+.7*S.sawtooth(ph*1.503+1)+.9*r.normal(0,.6,len(x)))*(.35+.65*am); o=0
    for c,w,v in form: k=c*(1+.35*np.sin(np.pi*u)); o=o+v*sum_band(g,k,w)
    o=drive(norm(o),3.2)*np.minimum(1,x/.09)*np.clip((d-x)/(.45*d),0,1)**1.3
    if ring: o=o*(1+.5*np.sin(2*np.pi*ring*x))
    return bridge(o+.5*np.sin(ph*.5)*np.minimum(1,x/.1)*np.clip((d-x)/(.5*d),0,1),.45,1.5,seed,1.1)
def sum_band(g,c,w):          # a formant that moves
    n=len(g); o=np.zeros(n); B=2048; W=np.hanning(B)
    for a in range(0,n,B//2):
        s=fit(g[a:a+B],B)*W; f=np.fft.rfftfreq(B,1/SR); m=np.exp(-((f-c[min(a,n-1)])/w)**2); y=np.fft.irfft(np.fft.rfft(s)*m,B); e=min(n,a+B); o[a:e]+=y[:e-a]
    return o
save('roar_ice',roar(1.7,92,58,[(520,130,1.),(1150,200,.7),(2600,380,.45)],31,1,ring=0)); save('roar_metal',roar(1.7,78,50,[(420,90,1.),(980,120,.9),(1900,160,.6)],44,2,ring=173)); save('roar_shell',roar(1.8,104,46,[(610,90,1.),(1420,140,.9),(2300,220,.6)],17,4,ring=61)); save('roar_lava',roar(1.9,70,40,[(330,120,1.),(760,180,.8),(1500,300,.35)],24,3))
for i in range(2):          # a giant that is wounded: shorter and higher than the one at the end
    save(f'growl_ice_{i}',roar(.62,150-14*i,92,[(760,150,1.),(1650,240,.8),(3000,380,.4)],37,11+i)); save(f'growl_metal_{i}',roar(.62,128-12*i,84,[(620,110,1.),(1350,160,.9),(2400,220,.5)],52,13+i,ring=211)); save(f'growl_shell_{i}',roar(.64,168-14*i,80,[(840,110,1.),(1750,180,.9),(2700,260,.5)],23,17+i,ring=83)); save(f'growl_lava_{i}',roar(.7,112-10*i,66,[(520,140,1.),(1150,220,.9),(2100,350,.5)],29,15+i))
for i in range(2): save(f'stomp_{i}',bridge(add((0,norm(K('impactSoft_heavy',i))),(0,.9*thump(95,36,.35,5,3)),(.0,.4*norm(cut(band(CANNON[4+i],60,1400),.6,.3))),(.03,.22*norm(K('impactMining',i)))),.35,1.2,i,.6))
# ---- machines
def whoosh(d,f0,f1,w=.5,at=.45): x=T(d); u=x/d; n=rng.normal(0,1,len(x)); c=f0*(f1/f0)**u; o=sum_band(n,c,np.mean(c)*w); return norm(o)*np.minimum(u/at,(1-u)/(1-at))**1.4
save('launch',add((0,.9*norm(band(cut(src('thrusterFire_000.mp3')[int(.9*SR):],1.1,.7),120)*np.exp(-2.2*T(1.1)[:int(1.1*SR)]))),(0,.8*whoosh(1.0,900,3200,.5,.12)),(0,.7*decay(pitch(SPAS,.8),18)),(0,.5*thump(140,45,.25))))
def jet(D=3.4,at=.92):          # comes from behind, tears past overhead and is gone
    x=T(D); n=np.random.default_rng(21).normal(0,1,len(x)); g=np.where(x<at,np.exp((x-at)*4.2),np.exp(-(x-at)*1.5)); f=np.where(x<at,2300.,2300*np.exp(-(x-at)*1.1)+500); o=norm(sum_band(n,f,900.))+.8*norm(sum_band(np.roll(n,999),f*.33,260.)); o=o*(1+.35*band(np.random.default_rng(5).normal(0,1,len(x)),None,38)*8)
    t=np.tile(norm(src('thrusterFire_000.mp3')),3)[:len(x)]; return drive(norm(norm(o)+.5*fit(t,len(x)))*1.0,2.4)*g*np.minimum(1,x/.05)*np.clip((D-x)/.5,0,1)
save('jet',jet())
for i in range(3):          # one of its bombs: the crack first, then the body, then what comes down again; bright enough for a phone's speaker
    q=[1.,.93,1.08][i]; save(f'bomb_{i}',drive(norm(add((0,norm(blast(i+4,.92*q,1.5,1.2,.6,1.,7000))),(0,.9*norm(band(decay(pitch(CANNON[i],1.25*q),9),700))),(.02,.7*norm(band(pitch(K('explosionCrunch',i),.9*q),500))),(.22,.35*norm(band(K('impactMining',i),900))),(.34,.25*norm(band(K('impactMining',i+1),900))))),2.6))
def whistle(D=1.5):          # a bomb on its way down: air torn by its fins, sinking, with a thin tone inside it
    x=T(D); u=x/D; n=np.random.default_rng(33).normal(0,1,len(x)); f=1900*(760/1900)**(u**1.25); w=np.random.default_rng(34).normal(0,1,len(x)//900+2); f=f*(1+.012*np.interp(np.arange(len(x)),np.arange(len(w))*900,w)); ph=2*np.pi*np.cumsum(f)/SR
    o=norm(sum_band(n,f,95.))+.55*norm(sum_band(np.roll(n,777),f*1.98,260.))+.20*(np.sin(ph)+.5*np.sin(ph*1.006+1))+.35*norm(sum_band(np.roll(n,1555),f*.45,300.)); return norm(o)*np.minimum(1,x/.35)**1.5*np.clip((D-x)/.05,0,1)
save('whistle',whistle())
save('throw',add((0,whoosh(.42,350,1500,.6,.5)),(0,.25*thump(120,60,.2))))
save('flyby',add((0,whoosh(1.5,1800,420,.45,.55)),(.0,.4*norm(band(cut(src('thrusterFire_000.mp3')[SR:],1.4,.7),100,2500)))))
def rotor(D=2.4):          # five blades: a heavy flutter over the engine
    n=int(D*SR); x=np.zeros(n); r=np.random.default_rng(4); m=round(D*15)
    for i in range(m): L=.075; s=(np.sin(sweep(L,150,62,.6))+.55*band(r.normal(0,1,int(L*SR)),250,1700))*np.hanning(int(L*SR)); k=(int(i/m*n)+np.arange(len(s)))%n; np.add.at(x,k,s*(1.15 if i%5==0 else .92))
    f=np.round(np.array([210,420,633,1266])*D)/D; e=sum(np.sin(2*np.pi*a*T(D)+j)*.10/(j+1) for j,a in enumerate(f)); w=r.normal(0,1,n); W=np.fft.rfft(w); q=np.fft.rfftfreq(n,1/SR); w=np.fft.irfft(W*np.exp(-((q-900)/600)**2),n); return x+e+.35*norm(w)
loop('rotor',rotor(),2.)
def beam(D=1.6):          # the laser burning: a low torn hum with a hiss on top, round a loop
    n=int(D*SR); f=lambda a:round(a*D)/D; x=T(D); r=np.random.default_rng(9); q=np.fft.rfftfreq(n,1/SR); w=np.fft.irfft(np.fft.rfft(r.normal(0,1,n))*np.exp(-((q-3600)/1800)**2),n); h=sum(np.sin(2*np.pi*f(a)*x+2.2*np.sin(2*np.pi*f(b)*x)) *v for a,b,v in((88,44,1.),(176,132,.6),(353,88,.5),(707,176,.30))); return drive(norm(h),2.)*(1+.18*np.sin(2*np.pi*f(27)*x))+.55*norm(w)*(.7+.3*np.sin(2*np.pi*f(40)*x))
loop('beam',beam(),2.)
save('beam_on',add((0,.8*np.sin(sweep(.35,60,420,1.6))*np.linspace(0,1,int(.35*SR))**2),(.0,.6*whoosh(.36,500,5200,.5,.9)),(.33,.9*thump(170,48,.35,5,3)),(.33,.5*decay(band(SPAS,500),16))))
b=band(noise(.7),700,7500)*(np.repeat(rng.uniform(0,1,int(.7*SR)//140+1),140)[:int(.7*SR)]>.5); save('zap',bridge(add((0,b*env(.7,.001,5)),(0,.9*thump(260,40,.5,5,3)),(0,.5*decay(band(RIFLE,900),12))),.4,1.,3,.6))
save('shield_hit',bridge(add((0,.8*sum(v*np.sin(2*np.pi*f*T(.55))*env(.55,.002,k) for f,v,k in((196,1.,5),(311,.7,6),(523,.45,8),(987,.25,11)))),(0,.7*norm(cut(K('impactMetal_heavy',1),.15))),(0,.6*thump(180,60,.2)),(0,.25*whoosh(.4,3000,700,.5,.05))),.35,1.,2,.6))
save('shield_up',add((0,whoosh(.7,250,2200,.45,.75)),(.30,.8*sum(v*np.sin(2*np.pi*f*T(.7))*env(.7,.06,4) for f,v in((147,1.),(220,.7),(294,.5),(440,.25))))))
# ---- the squad and the menus: metal, leather and drums, nothing that chirps
from war_music import tom,brass,snare
save('weapon',bridge(add((0,.7*norm(src('metalLatch.mp3'))),(.10,.9*norm(src('metalClick.mp3'))),(.20,norm(K('impactMetal_heavy',3))),(.20,.8*norm(tom(70,.7))),(.20,.55*norm(brass([38,45,50],.75,1500,.03)))),.3,1.,4,.7))
save('join',bridge(add((0,.7*norm(tom(82,.5))),(.11,.8*norm(tom(82,.5))),(.22,norm(tom(62,.8))),(0,.6*norm(brass([50,57],.20,1700,.02))),(.22,.8*norm(brass([50,57,62],.75,2100,.02)))),.3,1.,5,.7))
save('man_down',bridge(add((0,norm(K('impactPunch_heavy',2))),(.05,.6*norm(K('impactSoft_heavy',3))),(0,.5*thump(130,46,.3)),(.09,.25*norm(src('dropLeather.mp3')) if os.path.exists(SRC+'dropLeather.mp3') else np.zeros(9))),.25,1.,6,.4))
save('ready',bridge(add((0,.8*norm(tom(74,.45))),(.13,norm(tom(60,.7))),(.13,.35*norm(snare(.16)))),.3,1.,7,.6))
save('tap',add((0,norm(src('switch_002.mp3'))),(0,.35*thump(240,110,.05)))); save('coin',add((0,.8*norm(cut(src('handleCoins.mp3'),.30,.15))),(0,.25*sum(v*np.sin(2*np.pi*f*T(.16))*env(.16,.001,7) for f,v in((2093,1.),(3136,.5),(5274,.25)))))); save('coins',norm(src('handleCoins2.mp3')))
for i in range(3): save(f'gem_{i}',sum(v*np.sin(2*np.pi*f*(1+.03*i)*T(.13))*env(.13,.0015,7) for f,v in((740,1.),(1187,.55),(1864,.3)))+.25*fit(band(K('impactGlass_light',i),1500),int(.13*SR)))
save('win',bridge(add(*[(t,.9*norm(tom(f,.8))) for t,f in((0,62),(.30,62),(.45,62),(.60,55),(1.2,50))],*[(t,.45*norm(snare(.2))) for t in(.0,.15,.30,.45,.60,1.2)],(0,.75*norm(brass([38,45,50],.5,1500,.03))),(.60,.8*norm(brass([41,48,53,57],.6,1900,.03))),(1.2,norm(brass([38,45,50,57,62],2.0,2500,.03)))),.35,1.3,8,1.2))
save('lose',bridge(add((0,norm(tom(52,1.))),(.7,.9*norm(tom(48,1.))),(1.4,norm(tom(42,1.4))),(0,.7*norm(brass([45,52,57],.65,1300,.04))),(.7,.7*norm(brass([43,50,55],.65,1100,.04))),(1.4,.9*norm(brass([38,45,53],2.1,900,.06)))),.4,1.4,9,1.3))
