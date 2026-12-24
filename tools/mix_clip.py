"""Puts the game's own sounds under a recording. usage: mix_clip.py EVENTS SFX_DIR MUSIC.ogg FIRST_FRAME FRAMES OUT.wav
EVENTS holds the lines the game prints with --sounds: SND frame name pitch decibels"""
import sys, wave, subprocess, numpy as np
ev,sfx,music,first,frames,out=sys.argv[1],sys.argv[2],sys.argv[3],int(sys.argv[4]),int(sys.argv[5]),sys.argv[6]; SR=44100; L=int(frames/60*SR)+SR; mix=np.zeros((L,2)); bank={}
def load(n):
    if n not in bank:
        w=wave.open(f'{sfx}/{n}.wav'); x=np.frombuffer(w.readframes(w.getnframes()),'<i2').astype(float)/32768; r=w.getframerate(); bank[n]=np.interp(np.arange(0,len(x),r/SR),np.arange(len(x)),x)
    return bank[n]
for l in open(ev):
    p=l.split()
    if p[0]!='SND': continue
    a=(int(p[1])-first)/60
    if a<0 or a>=frames/60: continue
    x=load(p[2]); x=np.interp(np.arange(0,len(x),float(p[3])),np.arange(len(x)),x)*10**(float(p[4])/20); i=int(a*SR); x=x[:L-i]; mix[i:i+len(x)]+=x[:,None]
m=np.frombuffer(subprocess.run(['ffmpeg','-loglevel','error','-stream_loop','-1','-i',music,'-t',str(L/SR),'-ar',str(SR),'-ac','2','-f','s16le','-'],capture_output=True,check=True).stdout,'<i2').astype(float).reshape(-1,2)/32768
mix[:len(m)]+=m[:L]*10**(-12/20); mix=mix[:int(frames/60*SR)]; k=int(.5*SR); mix[-k:]*=np.linspace(1,0,k)[:,None]; mix=np.tanh(mix*1.15)*.92
with wave.open(out,'wb') as w: w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((mix*32767).astype('<i2').tobytes())
print('peak',np.abs(mix).max().round(2),'rms',np.sqrt((mix**2).mean()).round(3))
