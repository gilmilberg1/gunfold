"""What the sounds and the music share: filters, rooms, drums, brass and strings, all in numpy. Everything is written round a loop, so that its end meets its beginning."""
import numpy as np, subprocess, os, wave
from scipy import signal as S
SR=44100; SRC='/mnt/project-files/gunfold-build/sound-sources/'
rng=np.random.default_rng(11)
def T(d): return np.arange(int(d*SR))/SR
def noise(d): return rng.uniform(-1,1,int(d*SR))
def env(d,a=.002,k=6.): x=T(d); return np.minimum(1,x/a)*np.exp(-k*x/d)
def sweep(d,f0,f1,shape=1.): x=T(d); return 2*np.pi*np.cumsum(f0*(f1/f0)**((x/d)**shape))/SR
def band(x,lo=None,hi=None,o=2):
    if lo: x=S.sosfilt(S.butter(o,lo,'high',fs=SR,output='sos'),x)
    if hi: x=S.sosfilt(S.butter(o,hi,'low',fs=SR,output='sos'),x)
    return x
def drive(x,k): return np.tanh(x*k)/np.tanh(k)
def fit(x,n): return x[:n] if len(x)>=n else np.concatenate([x,np.zeros(n-len(x))])
def add(*p):
    L=max(int(a*SR)+len(x) for a,x in p); y=np.zeros(L)
    for a,x in p: i=int(a*SR); y[i:i+len(x)]+=x
    return y
def src(f):
    b=subprocess.run(['ffmpeg','-v','error','-i',SRC+f,'-ac','1','-ar',str(SR),'-f','f32le','-'],capture_output=True).stdout; x=np.frombuffer(b,np.float32).astype(float); assert len(x),f; return x/np.abs(x).max()
def pitch(x,k): n=int(len(x)/k); return np.interp(np.arange(n)*k,np.arange(len(x)),x)
def cut(x,d,f=.02): x=x[:int(d*SR)].copy(); n=min(len(x),int(f*SR)); x[-n:]*=np.linspace(1,0,n)**2; return x
def decay(x,k): return x*np.exp(-k*np.arange(len(x))/SR)
def bridge(x,mix=.35,far=1.0,seed=1,ring=.5):
    """the echo of the open bridge: three slaps off the towers and a short dark tail"""
    r=np.random.default_rng(seed); n=int(ring*SR); ir=np.zeros(n)
    for t,g in ((.061,.50),(.113,.36),(.187,.26),(.274,.15)): ir[int(t*far*SR)%n]+=g
    tail=r.normal(0,1,n)*np.exp(-6.5*np.arange(n)/n); tail*=np.minimum(1,np.arange(n)/(.03*SR)); ir+=tail*.020
    return add((0,x),(0,mix*band(S.fftconvolve(x,ir),160,3000,1)))
def hall(x,d=2.4,hi=2600,seed=3,lo=110):
    r=np.random.default_rng(seed); n=int(d*SR); ir=r.normal(0,1,n)*np.exp(-6.9*np.arange(n)/n)*np.minimum(1,np.arange(n)/(.012*SR)); ir=band(ir,lo,hi,1); ir/=np.sqrt((ir**2).sum()); return ir
def wrap(x,ir):          # a room round a loop
    n=len(x); k=np.zeros(n); 
    for i in range(0,len(ir),n): p=ir[i:i+n]; k[:len(p)]+=p
    return np.fft.irfft(np.fft.rfft(x)*np.fft.rfft(k),n)
def norm(x,peak=.89): return x/np.abs(x).max()*peak
def limit(x,db=0.,ceil=.89):
    """a little louder and never over: a look-ahead limiter"""
    x=x*10**(db/20); n=int(.004*SR); m=np.abs(x) if x.ndim==1 else np.abs(x).max(0); from scipy.ndimage import maximum_filter1d,gaussian_filter1d
    g=np.minimum(1,ceil/np.maximum(maximum_filter1d(m,2*n+1,mode='wrap'),1e-9)); g=np.minimum(g,gaussian_filter1d(g,n*.7,mode='wrap')); y=x*g; return np.clip(y,-ceil,ceil)
def wav(p,x):
    with wave.open(p,'wb') as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((np.clip(x,-1,1)*32767).astype('<i2').tobytes())
def ogg(p,x,q=2,sr=32000):
    x=np.atleast_2d(x); subprocess.run(['ffmpeg','-v','error','-y','-f','f32le','-ar',str(SR),'-ac',str(len(x)),'-i','-','-ar',str(sr),'-c:a','libvorbis','-q:a',str(q),p],input=x.T.astype(np.float32).tobytes(),check=True)
def loud(x):
    """roughly as loud as the ear takes it (K-weighted), in dB; and what is left of it on a phone's speaker, which has little below 400 Hz"""
    x=np.atleast_2d(x); o=[]
    for lo in(None,400):
        e=0
        for c in x: y=band(c,60,None,2); y=y+.6*band(y,1500,None,1); y=band(y,lo) if lo else y; e+=(y**2).mean()
        o.append(10*np.log10(e/len(x)+1e-12))
    return o
