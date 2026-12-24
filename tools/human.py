"""Real human bodies for the game's people and monsters.
The body shape, its shape variations, skeleton and skin weights are data of the MakeHuman project, released by it as CC0
(github.com/makehumancommunity/makehuman, LICENSE.ASSETS.md). Only its data files are read here; none of its code is used.
Space: metres, z up, everybody faces +Y (away from the player), so the left hand is on the -x side."""
import json,os,math
import numpy as np
from mathutils import Matrix, Vector
DATA=os.environ.get('MH','/home/claude/makehumancommunity/makehuman/makehuman/data')
MAJOR=['root','pelvis','upperleg','lowerleg','foot','spine05','spine04','spine03','spine02','spine01','neck01','head','clavicle','upperarm','lowerarm','wrist']+[f'finger{i}-{j}' for i in range(1,6) for j in(1,2,3)]
def _load():
    V=[];F={};UV=[];FT={};g=None
    for l in open(f'{DATA}/3dobjs/base.obj'):
        if l.startswith('v '): V.append([float(x) for x in l.split()[1:4]])
        elif l.startswith('vt '): UV.append([float(x) for x in l.split()[1:3]])
        elif l.startswith('g '): g=l.split()[1]
        elif l.startswith('f '): F.setdefault(g,[]).append([int(x.split('/')[0])-1 for x in l.split()[1:]])
    return np.array(V),F
_V,FACES=_load(); _S=json.load(open(f'{DATA}/rigs/default.mhskel')); _W=json.load(open(f'{DATA}/rigs/default_weights.mhw'))['weights']
def _major(b):
    """the part of the simplified skeleton a bone belongs to: name and side"""
    while b:
        n,_,s=b.partition('.'); m=None
        if n.startswith('upperleg'): m='upperleg'
        elif n.startswith('lowerleg'): m='lowerleg'
        elif n.startswith(('foot','toe')): m='foot'
        elif n.startswith('upperarm'): m='upperarm'
        elif n.startswith('lowerarm'): m='lowerarm'
        elif n.startswith(('clavicle','shoulder')): m='clavicle'
        elif n.startswith(('wrist','metacarpal')): m='wrist'
        elif n.startswith('finger'): m=n
        elif n in('neck01','neck02','neck03'): return 'neck01'
        elif n in('head','jaw') or n.startswith(('eye','oculi','oris','special','levator','risorius','temporalis','orbicularis','tongue')): return 'head'
        elif n.startswith('breast'): return 'spine01'
        elif n.startswith('spine'): m=n
        elif n.startswith('pelvis') or n=='root': return 'root'
        if m: return m+('.'+s if s else '')
        b=_S['bones'][b]['parent']
HEADS={'upperleg':'upperleg02','lowerleg':'lowerleg01','foot':'foot','upperarm':'upperarm01','lowerarm':'lowerarm01','clavicle':'clavicle','wrist':'wrist','neck01':'neck01','head':'head','root':'root'}
PARENT={'root':None,'spine05':'root','spine04':'spine05','spine03':'spine04','spine02':'spine03','spine01':'spine02','neck01':'spine01','head':'neck01'}
for s in 'LR':
    PARENT.update({f'upperleg.{s}':'root',f'lowerleg.{s}':f'upperleg.{s}',f'foot.{s}':f'lowerleg.{s}',f'clavicle.{s}':'spine01',f'upperarm.{s}':f'clavicle.{s}',f'lowerarm.{s}':f'upperarm.{s}',f'wrist.{s}':f'lowerarm.{s}'})
    for i in range(1,6):
        for j in(1,2,3): PARENT[f'finger{i}-{j}.{s}']=f'wrist.{s}' if j==1 else f'finger{i}-{j-1}.{s}'
BONES=list(PARENT); IX={b:i for i,b in enumerate(BONES)}
def turn(axis,deg): return np.array(Matrix.Rotation(math.radians(deg),3,axis))
def align(a,b):
    """smallest turn that brings direction a to b"""
    return np.array(Vector(a).rotation_difference(Vector(b)).to_matrix())
class Human:
    def __init__(s,shape,height=1.8):
        """shape: {target file under data/targets, without .target: amount}"""
        V=_V.copy()
        for name,k in shape.items():
            for l in open(f'{DATA}/targets/{name}.target'):
                if l[0]=='#' or not l.strip(): continue
                p=l.split(); V[int(p[0])]+=np.array([float(x) for x in p[1:4]])*k
        body=V[:13380]; lo=body[:,1].min(); k=height/(body[:,1].max()-lo); s.k=k
        V=(V-[0,lo,0])*k; s.V=np.stack([-V[:,0],V[:,2],V[:,1]],1); s.V[:,1]-=s.V[:13380,1].mean()-.1
        J=lambda n:s.V[_S['joints'][n]].mean(0)
        s.head={}; s.tail={}
        for b in BONES:
            n,_,sd=b.partition('.'); q=HEADS.get(n,n); q=q+('.'+sd if sd else ''); s.head[b]=J(_S['bones'][q]['head'])
            t=[x for x in _S['bones'] if x.partition('.')[2]==sd and _major(x)==b]; s.tail[b]=J(_S['bones'][t[-1]]['tail']) if t else s.head[b]
        W=np.zeros((len(V),len(BONES))); s.open_=np.zeros(len(V))
        for b in('jaw','oris05','oris07.L','oris07.R'):
            for v,x in _W[b]: s.open_[v]+=x
        for b,l in _W.items():
            i=IX[_major(b)]
            for v,x in l: W[v,i]+=x
        W[W.sum(1)<.01,0]=1; s.W=W/W.sum(1,keepdims=True); s.pose({})
    def pose(s,rot,shift=(0,0,0)):
        """rot: {bone: 3x3 turn about its own joint, in world axes before its parents move}"""
        s.G={}
        for b in BONES:
            h=s.head[b]; R=np.eye(4); r=rot.get(b)
            if r is not None: R[:3,:3]=r; R[:3,3]=h-r@h
            if PARENT[b]: s.G[b]=s.G[PARENT[b]]@R
            else: R[:3,3]+=shift; s.G[b]=R
        s.rot=rot; return s
    def skin(s,V,W):
        G=np.stack([s.G[b] for b in BONES]); M=np.einsum('vb,bij->vij',W,G); return np.einsum('vij,vj->vi',M[:,:3,:3],V)+M[:,:3,3]
    def at(s,b,p=None): p=s.head[b] if p is None else np.asarray(p,float); return (s.G[b]@np.append(p,1))[:3]
    def reach(s,rot,side,goal,pole):
        """bends one arm so that its wrist lands on goal, the elbow pointing towards pole; returns the two turns"""
        s.pose(rot); A=s.at(f'upperarm.{side}'); u=np.linalg.norm(s.head[f'lowerarm.{side}']-s.head[f'upperarm.{side}']); l=np.linalg.norm(s.head[f'wrist.{side}']-s.head[f'lowerarm.{side}'])
        d=np.asarray(goal,float)-A; n=min(np.linalg.norm(d),(u+l)*.995); d/=np.linalg.norm(d); a=(u*u-l*l+n*n)/(2*n); h=math.sqrt(max(0,u*u-a*a)); p=np.asarray(pole,float); p=p-d*(p@d); p/=np.linalg.norm(p); E=A+d*a+p*h; T=A+d*n
        P=s.G[f'clavicle.{side}'][:3,:3]; r=align(P@(s.head[f'lowerarm.{side}']-s.head[f'upperarm.{side}']),E-A); rot[f'upperarm.{side}']=P.T@r@P
        s.pose(rot); P=s.G[f'upperarm.{side}'][:3,:3]; r=align(P@(s.head[f'wrist.{side}']-s.head[f'lowerarm.{side}']),T-E); rot[f'lowerarm.{side}']=P.T@r@P; s.pose(rot); return rot
    def fist(s,rot,side,deg=62,thumb=28):
        """curls the fingers towards the palm"""
        for i in range(2,6):
            for j in(1,2,3):
                b=f'finger{i}-{j}.{side}'; d=s.tail[b]-s.head[b]; w=s.head[f'finger5-1.{side}']-s.head[f'finger2-1.{side}']; ax=np.cross(d,np.cross(w,d)); ax/=np.linalg.norm(ax); rot[b]=np.array(Matrix.Rotation(math.radians(deg*(1 if side=='R' else -1)*(1 if j<3 else .7)),3,Vector(ax)))
        return rot
    def bulk(s,how):
        """{bone: (thicker, longer)}: changes limbs beyond what any real body has, keeping them joined"""
        V=s.V; new=V.copy(); shift={b:np.zeros(3) for b in BONES}
        for b in BONES:
            p=PARENT[b]
            if p: shift[b]=shift[p]+((s.head[b]-s.head[p])*(how[p][1]-1) if p in how else 0)
        D=np.zeros_like(V)
        for b in BONES:
            w=s.W[:,IX[b]][:,None]; r=V-s.head[b]; d=np.array(shift[b])[None].repeat(len(V),0)
            if b in how:
                ax=s.tail[b]-s.head[b]; n=np.linalg.norm(ax); ax=ax/n if n>1e-6 else np.array([0,0,1.]); a=(r@ax)[:,None]*ax; d=d+a*(how[b][1]-1)+(r-a)*(how[b][0]-1)
            D+=w*d
        s.V=V+D
        for b in BONES: s.head[b]=s.head[b]+shift[b]; s.tail[b]=s.tail[b]+shift[b]+((s.tail[b]-s.head[b]+shift[b])*(how[b][1]-1) if b in how else 0)
        lo=s.V[:13380,2].min(); s.V[:,2]-=lo
        for b in BONES: s.head[b][2]-=lo; s.tail[b][2]-=lo
        s.pose({}); return s
    def gape(s,deg):
        """opens the mouth"""
        h=s.head['head']+np.array([0,.02,-.005]); R=turn('X',-deg); k=np.clip(s.open_,0,1)[:,None]; s.V=s.V*(1-k)+((s.V-h)@R.T+h)*k; return s
"""shapes"""
M='macrodetails/'
def male(muscle='averagemuscle',weight='averageweight'): return {M+'caucasian-male-young':1,M+f'universal-male-young-{muscle}-{weight}':1}
