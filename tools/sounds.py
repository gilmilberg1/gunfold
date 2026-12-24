"""Synthesises every sound and the music loop from scratch (numpy only), so nothing needs a licence. usage: sounds.py OUTDIR"""
import sys,os,wave,subprocess
import numpy as np
from numpy import pi
OUT=sys.argv[1]; SR=32000; rng=np.random.default_rng(7)
def t(d): return np.arange(int(d*SR))/SR
def noise(d): return rng.uniform(-1,1,int(d*SR))
def env(d,a=.002,k=6.): x=t(d); return np.minimum(1,x/a)*np.exp(-k*x/d)
def sweep(d,f0,f1,shape=1.): x=t(d); f=f0*(f1/f0)**((x/d)**shape); return 2*pi*np.cumsum(f)/SR
def lp(x,fc,res=0.):
    y=np.empty_like(x); a=0.; b=0.; fc=np.broadcast_to(fc,x.shape); g=1-np.exp(-2*pi*fc/SR)
    for i in range(len(x)): a+=g[i]*(x[i]-a+res*(a-b)); b+=g[i]*(a-b); y[i]=b
    return y
def saw(ph): return 2*((ph/(2*pi))%1)-1
def sq(ph): return np.sign(np.sin(ph))
def tail(x,d=.25,mix=.25):
    """small room"""
    n=int(d*SR); ir=rng.normal(0,1,n)*np.exp(-6*np.arange(n)/n); ir/=np.sqrt((ir**2).sum()); L=len(x)+n; y=np.fft.irfft(np.fft.rfft(x,L)*np.fft.rfft(ir,L),L); y[:len(x)]+=0; o=np.concatenate([x,np.zeros(n)]); return o+mix*y
def add(*p):
    L=max(int(a*SR)+len(x) for a,x in p); y=np.zeros(L)
    for a,x in p: i=int(a*SR); y[i:i+len(x)]+=x
    return y
def save(n,x,peak=.85):
    x=np.asarray(x); x=x/np.abs(x).max()*peak; f=min(len(x),200); x[-f:]*=np.linspace(1,0,f)
    with wave.open(f'{OUT}/{n}.wav','wb') as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x*32767).astype('<i2').tobytes())
os.makedirs(OUT,exist_ok=True)
save('shot',np.sin(sweep(.13,1900,260,.6))*env(.13,k=6)+.35*lp(noise(.13),5200)*env(.13,k=16))
save('shot_rapid',(.7*sq(sweep(.075,1300,320,.7))+.6*np.sin(sweep(.075,2300,500)))*env(.075,k=5))
save('shot_plasma',np.sin(sweep(.32,620,70,.5))*env(.32,k=5)+.4*lp(saw(sweep(.32,310,60,.5)),1400)*env(.32,k=5)+.3*lp(noise(.32),2400)*env(.32,k=14))
save('pop',np.sin(sweep(.13,260,980,.55))*env(.13,k=5)+.5*lp(noise(.13),1800)*env(.13,k=11))
save('squish',lp(noise(.17),1300+900*np.sin(2*pi*13*t(.17)),.6)*env(.17,.012,5)+.5*np.sin(sweep(.17,210,95))*env(.17,k=5))
save('tick',(np.sin(2*pi*1320*t(.09))+.5*np.sin(2*pi*2640*t(.09)))*env(.09,k=7))
save('clank',sum(a*np.sin(2*pi*f*t(.14)) for f,a in((740,1),(1190,.7),(1830,.5),(2710,.3)))*env(.14,k=8)+.3*noise(.14)*env(.14,k=30))
def bell(f,d,k=5): x=t(d); return (np.sin(2*pi*f*x)+.45*np.sin(2*pi*2*f*x)*np.exp(-6*x)+.2*np.sin(2*pi*3.01*f*x)*np.exp(-12*x))*env(d,.003,k)
N=lambda m:440*2**((m-69)/12)
save('double',tail(add(*[(i*.055,bell(N(m),.5)) for i,m in enumerate((69,73,76,81,85,88))],(0,.4*lp(noise(.6),np.linspace(400,7000,int(.6*SR)))*env(.6,.3,2))),.5,.4))
save('crate_open',tail(add((0,1.0*np.sin(sweep(.3,190,45))*env(.3,k=5)),(0,.7*lp(noise(.3),3500)*env(.3,k=9)),(.06,.4*bell(N(76),.3)),(.13,.4*bell(N(83),.35))),.3,.3))
save('weapon',tail(add((0,.8*np.sin(sweep(.16,140,520))*env(.16,.02,3)),(.13,.7*sum(np.sin(2*pi*f*t(.2)) for f in(620,990,1500))*env(.2,k=9)*.5),(.24,.7*lp(saw(sweep(.45,110,440,.7)),np.linspace(500,5000,int(.45*SR)))*env(.45,.05,3)),(.24,.5*bell(N(81),.6))),.4,.3))
x=t(1.3); g=sweep(1.3,95,52)+6*np.sin(2*pi*(17-5*x)*x)*.3
save('roar',tail(lp(saw(g)+.7*saw(g*1.505)+.6*noise(1.3),500+700*np.sin(pi*x/1.3)**2,.8)*np.minimum(1,x/.12)*np.exp(-1.2*x)*np.clip((1.3-x)/.25,0,1),.6,.35))
save('throw',lp(noise(.4),np.concatenate([np.linspace(300,2600,int(.2*SR)),np.linspace(2600,500,int(.4*SR)-int(.2*SR))]),.7)*np.sin(pi*t(.4)/.4)**1.5+.3*np.sin(sweep(.4,180,520))*np.sin(pi*t(.4)/.4))
save('splat',tail(np.sin(sweep(.4,150,38))*env(.4,k=5)+.9*lp(noise(.4),np.linspace(3200,350,int(.4*SR)),.5)*env(.4,k=6),.25,.25))
save('crew_down',np.sin(sweep(.35,900,130,.8))*sq(2*pi*31*t(.35))*.5*env(.35,k=3)+.6*lp(noise(.35),2600)*env(.35,k=10)+.5*np.sin(sweep(.35,160,50))*env(.35,k=6))
b=lp(noise(.8),6000)*(rng.uniform(0,1,int(.8*SR)//160+1).repeat(160)[:int(.8*SR)]>.45); save('zap',tail(b*env(.8,k=4)+1.0*np.sin(sweep(.8,240,34,.5))*env(.8,k=4)+.4*saw(sweep(.8,1600,110,.5))*env(.8,k=6),.6,.4))
def chord(ms,d,k=2.5): return sum(lp(saw(2*pi*N(m)*t(d))+saw(2*pi*N(m)*1.006*t(d)),2600)*.25+.5*bell(N(m),d,k) for m in ms)*np.minimum(1,t(d)/.01)*np.exp(-k*t(d)/d)
save('win',tail(add((0,chord((69,73,76),.22)),(.17,chord((69,73,76),.18)),(.32,chord((74,78,81),.3)),(.6,chord((76,80,83,88),1.4))),.7,.35))
save('lose',tail(add((0,chord((69,72,76),.35)),(.32,chord((67,70,74),.35)),(.64,chord((64,67,71),.4)),(1.0,chord((57,60,64),1.3))),.7,.35))
save('tap',bell(N(84),.12)); save('ready',add((0,bell(N(76),.2)),(.09,bell(N(83),.3))))
# ---- synthwave loop: 112 bpm, 16 bars, A minor feel, own melody
B=60/112; S=B/4; bars=16; L=int(bars*4*B*SR); mixL=np.zeros(L); mixR=np.zeros(L); side=np.ones(L)
def put(at,x,g=1,pan=0.):
    i=int(at*SR)%L; idx=(i+np.arange(len(x)))%L
    np.add.at(mixL,idx,x*g*np.cos((pan+1)*pi/4)*1.2); np.add.at(mixR,idx,x*g*np.sin((pan+1)*pi/4)*1.2)
prog=[(45,(57,60,64,67)),(41,(57,60,65,69)),(48,(55,60,64,67)),(43,(55,59,62,67))]*4
kick=np.sin(sweep(.32,165,44,.35))*env(.32,.001,4.5)*1.1; sn=(lp(noise(.26),6500)*env(.26,k=6)+.6*np.sin(sweep(.26,260,160))*env(.26,k=8)); hat=np.diff(noise(.06),prepend=0)*env(.06,k=7)*.5
duck=1-.55*np.exp(-t(B)*9)
pads=np.zeros(L); 
for b,(r,ch) in enumerate(prog):
    at=b*4*B; d=4*B
    pad=sum(saw(2*pi*N(m)*(1+q)*t(d)+rng.uniform(0,6)) for m in ch for q in(-.004,.004)); pad=lp(pad,900+600*np.sin(2*pi*(b+t(d)/d)/8),.3)*np.minimum(1,t(d)/.08)*np.clip((d-t(d))/.08,0,1)
    dk=np.tile(duck,5)[:len(pad)]; put(at,pad*dk,.05,-.25 if b%2 else .25)
    for s in range(16):
        n=r-12*(0)+(12 if s%4==2 else 0)+(7 if s==14 else 0); x=lp(saw(2*pi*N(n)*t(S*.92))+.5*sq(2*pi*N(n-12)*t(S*.92)),350+1500*np.exp(-t(S*.92)*22),.75)*env(S*.92,.004,1.5); put(at+s*S,x,.24 if s%4 else .13)
        if b>=4 or s%2==0: put(at+s*S,hat,.16 if s%4==2 else .07,.35)
    for q in range(4): put(at+q*B,kick,.62)
    for q in(1,3): put(at+q*B,tail(sn,.2,.3),.3)
    if b>=4:
        for s in range(16):
            m=ch[(s*3+b)%4]+12*(1+((s//4+b)%2)); x=(sq(2*pi*N(m)*t(S*.9))*.5+np.sin(2*pi*N(m)*t(S*.9)))*env(S*.9,.003,4); 
            for e,g in((0,1),(3,.45),(6,.2)): put(at+(s+e)*S,x,.05*g,.6*(-1)**(s+e))
mel=[(0,76,3),(3,74,1),(4,72,4),(8,69,3),(11,72,1),(12,74,4), (16,77,3),(19,76,1),(20,74,4),(24,71,4),(28,74,4)]
for rep in(8,12):
    for s,m,l in mel:
        d=l*S*1.9; x=t(d); v=1+.006*np.sin(2*pi*5.5*x)*np.minimum(1,x/.25); x=lp(saw(2*pi*np.cumsum(N(m)*v)/SR)+saw(2*pi*np.cumsum(N(m)*1.007*v)/SR),3200)*env(d,.012,2.2); put((rep*4)*B+s*2*S,x,.13,-.1); put((rep*4)*B+(s*2+3)*S,x,.045,.7)
m=np.stack([mixL,mixR]); m=np.tanh(m*1.25/np.percentile(np.abs(m),99.7)*.8); m=m/np.abs(m).max()*.89
with wave.open('/tmp/loop.wav','wb') as w: w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((m.T*32767).astype('<i2').tobytes())
subprocess.run(['ffmpeg','-y','-loglevel','error','-i','/tmp/loop.wav','-ar','44100','-c:a','libvorbis','-q:a','2',f'{OUT}/neon_loop.ogg'],check=True)
print('ok')
save('boom',tail(1.1*np.sin(sweep(.42,170,34,.5))*env(.42,k=5)+.8*lp(noise(.42),np.linspace(4200,300,int(.42*SR)),.3)*env(.42,k=8),.3,.3))
save('shot_scatter',.8*np.sin(sweep(.17,900,150,.5))*env(.17,k=6)+.9*lp(noise(.17),3600)*env(.17,k=12)+.3*np.sin(sweep(.17,1400,300))*env(.17,k=9))
# ---- daylight loop: 124 bpm, 8 bars, bright mallets, own melody
B=60/124; S=B/4; bars=8; L=int(bars*4*B*SR); mixL=np.zeros(L); mixR=np.zeros(L)
def mallet(m,d=.42): x=t(d); f=N(m); return (np.sin(2*pi*f*x)+.5*np.sin(2*pi*4*f*x)*np.exp(-22*x)+.18*np.sin(2*pi*9.2*f*x)*np.exp(-45*x))*env(d,.002,6)
kick=np.sin(sweep(.25,150,48,.35))*env(.25,.001,5); clap=lp(noise(.18),5200)*env(.18,k=9)*(1+.6*np.sign(np.sin(2*pi*75*t(.18)))*np.exp(-60*t(.18))); shk=np.diff(noise(.05),prepend=0)*env(.05,.01,5)
tune=[(0,79),(3,76),(6,79),(8,84),(11,83),(14,79),(16,81),(19,77),(22,81),(24,86),(27,84),(30,81),(32,79),(35,76),(38,72),(40,74),(43,76),(46,77),(48,79),(51,83),(54,86),(56,84),(60,84)]
for b,(r,ch) in enumerate([(48,(64,67,72)),(53,(65,69,72)),(45,(64,69,72)),(43,(62,67,71))]*2):
    at=b*4*B
    for q in range(4): put(at+q*B,kick,.55)
    for q in(1,3): put(at+q*B,tail(clap,.15,.3),.26)
    for s in range(16): put(at+s*S,shk,.12 if s%4==2 else .05,.4)
    for s in(0,3,6,8,11,14): put(at+s*S,lp(saw(2*pi*N(r-12+(12 if s in(3,11) else 0))*t(.22)),900)*env(.22,.004,3),.34)
    for s in(2,6,10,14):
        for k,m in enumerate(ch): put(at+s*S,lp(sq(2*pi*N(m)*t(.12)),2600)*env(.12,.003,5),.06,(-.5,0,.5)[k])
for rep in range(2):
    for s,m in tune: put((rep*4*4*B)+s*S,mallet(m),.3,-.15); put((rep*4*4*B)+(s+3)*S,mallet(m),.08,.6)
m=np.stack([mixL,mixR]); m=np.tanh(m*1.2/np.percentile(np.abs(m),99.7)*.8); m=m/np.abs(m).max()*.89
with wave.open('/tmp/loop2.wav','wb') as w: w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((m.T*32767).astype('<i2').tobytes())
subprocess.run(['ffmpeg','-y','-loglevel','error','-i','/tmp/loop2.wav','-ar','44100','-c:a','libvorbis','-q:a','2',f'{OUT}/day_loop.ogg'],check=True)
