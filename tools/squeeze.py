"""squeeze.py : how tightly every picture is packed for the graphics chip. Run it after new pictures have come in, then import again.
8x8 points to a block (a quarter of the size) for what is soft or far away, 6x6 (under a half) for what is painted and moves, 4x4 only for the men,
who stand nearest to the eye. Compared at twice the size on the picture itself, 6x6 can't be told from 4x4 on these paintings."""
import glob,re,os
os.chdir(os.path.dirname(os.path.abspath(__file__))+'/../game')
SOFT=('sky','light','clouds','back_end','earth','europe','bay','props_far'); SHARP=('storm/recruit','storm/trooper','storm/gunner','storm/fx','lands')
n=[0,0,0]
for f in glob.glob('worlds/**/*.import',recursive=True):
    s=open(f).read(); p=f[7:-7]
    if 'importer="texture"' not in s: continue
    name=os.path.basename(p).rsplit('.',1)[0]
    if re.search(r'^compress/mode=2',s,re.M):
        k=1 if any(q in p for q in SHARP) else 3 if name in SOFT else 2
        t=re.sub(r'^compress/high_quality=.*',f'compress/high_quality=true',s,flags=re.M); t=re.sub(r'^compress/high_quality_mode=.*',f'compress/high_quality_mode={k}',t,flags=re.M); n[k-1]+=1
        if t!=s: open(f,'w').write(t)
print('4x4, 6x6, 8x8:',n)
