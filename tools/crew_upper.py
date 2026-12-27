"""crew_upper.py FROM_GIL RUN OUT : our three soldiers put together from two sources: gil's upper bodies (crew_upper.jpg: ahead, left, right,
leaning right into the shot) on the legs of the filmed runs (RUN/recruit.png ..., 10x2 frames of 336).
OUT/<name>.png: the four upper bodies in the top row, under them the twenty steps from the belt down. OUT/crew.json: where the belt sits in every step,
the box, belt and barrel of every upper body, in metres and in parts of the sheet."""
import sys,json,numpy as np
from PIL import Image,ImageDraw
from scipy import ndimage as N
F,R,O=sys.argv[1:4]; S=np.asarray(Image.open(F+'/crew_upper.jpg').convert('RGB')).astype(np.float32)
Z=[440/150,440/155,440/155]; X0=(85,350,665,950); Y0=(20,305,590)          # the numbers below were read off enlarged cut-outs
XX=[[0,386.3,801,1187],[0,374,776,1150],[0,374,776,1150]]
#            seam under the belt, per pose            muzzle, per pose                               scale to the legs, their belt row in step 0
WHO=dict(recruit=dict(seam=(398,398,404,408),tip=((173,25),(433,60),(1117,57),(1492,68)),scale=1.08,belt=138.,extent=(.828,1.932),foot=.889),
         trooper=dict(seam=(842,842,846,844),tip=((165,480),(393,515),(1085,512),(1448,522)),scale=1.11,belt=None,extent=(1.0177,1.932),foot=.889),
         gunner=dict(seam=(1299,1299,1306,1306),tip=((168,925),(403,960),(1105,957),(1450,967)),scale=1.06,belt=None,extent=(.787,1.836),foot=.93))
def key(c):          # off the pink: how much of it is mixed in, and out again
    k=np.array([255,0,255],np.float32); m=np.minimum(c[...,0],c[...,2])-c[...,1]; a=1-np.clip((m-40)/185,0,1); a=np.clip((a-.34)/.56,0,1)
    f=(c-k*(1-a[...,None]))/np.maximum(a[...,None],.15); f=f.clip(0,255); pink=np.clip(np.minimum(f[...,0],f[...,2])-f[...,1]-6,0,None); f[...,0]-=pink; f[...,2]-=pink          # what still leans to pink is spill
    l,n=N.label(a>.3); s=N.sum(a>.3,l,range(1,n+1)); keep=N.binary_dilation(l==1+int(np.argmax(s)),iterations=2); a=a*keep
    # the photo format smears colour some points wide: near the edge only the light is his own, its tint is taken from further in
    d=N.distance_transform_edt(a>.5); i=N.distance_transform_edt(d<3.6,return_distances=False,return_indices=True); L=f@np.array([.3,.59,.11],np.float32); q=f[tuple(i)]; lq=np.maximum(L[tuple(i)],24)
    w=np.clip((3.6-d)/1.5,0,1)[...,None]; return (f*(1-w)+(q*(L/lq).clip(0,1.7)[...,None]).clip(0,255)*w),a
def spread(f,a,lo=.6):          # colour under the clear edge, so that nothing dark or pink bleeds in
    i=N.distance_transform_edt(a<lo,return_distances=False,return_indices=True); return np.where(a[...,None]<lo,f[tuple(i)],f)
# aiming ahead, the picture hides the rifle behind the head: only its end sticks out, like a spike on a helmet. So the rifle of the third picture, with
# the hand under it, is laid beside his head, behind the shoulder. In enlarged numbers: its outline, its butt there and here, the head's top
RIFLE=[([(1003,185),(1018,140),(1035,103),(1095,42),(1125,46),(1125,75),(1094,110),(1092,145),(1070,166),(1068,205),(1046,205),(1043,180),(1030,175),(1015,200)],(1006,185),(214,186),54),
       ([(985,640),(980,612),(998,572),(1045,520),(1058,498),(1094,503),(1090,527),(1064,550),(1062,595),(1042,625),(1010,632),(995,645)],(990,632),(219,628),514),
       ([(985,1100),(988,1052),(1030,1008),(1068,960),(1088,946),(1112,953),(1107,985),(1082,1020),(1080,1060),(1086,1080),(1080,1132),(1045,1127),(1035,1080),(1010,1100)],(1000,1090),(208,1082),966)]
def ahead(f,a,row,z,oy,g,ga,goy):          # g: the third cut-out
    line,butt,here,crown=RIFLE[row]; to=lambda q,p,o:((q[0]-XX[row][p])/z+6,(q[1]-row*450)/z+o); h,w=a.shape; yy,xx=np.mgrid[:h,:w].astype(np.float32)
    m=Image.new('L',(g.shape[1]*4,g.shape[0]*4)); ImageDraw.Draw(m).polygon([tuple(4*v for v in to(q,2,goy)) for q in line],fill=255); m=np.asarray(m.resize((g.shape[1],g.shape[0]),Image.BOX))/255.*ga
    t=np.radians(TILT); bx,by=to(butt,2,goy); hx,hy=to(here,0,oy); dx,dy=xx-hx,yy-hy; X=bx+dx*np.cos(t)-dy*np.sin(t); Y=by+dx*np.sin(t)+dy*np.cos(t)          # turned to the left by TILT
    s=lambda q,o:N.map_coordinates(q,[Y,X],order=o,mode='constant'); G=np.stack([s(g[...,i],1) for i in range(3)],-1); A=s(m,1).clip(0,1)
    top=(crown-row*450)/z+oy; a=a*np.clip((yy-top)/1.2+.5,0,1); mix=a+A*(1-a); f=(f*a[...,None]+G*(A*(1-a))[...,None])/np.maximum(mix,.01)[...,None]
    tx,ty=to(WHO[list(WHO)[row]]['tip'][2],2,goy); tx-=bx; ty-=by; return f,mix,np.array((hx+tx*np.cos(t)+ty*np.sin(t),hy-tx*np.sin(t)+ty*np.cos(t)))
TILT=34
def hug(a,rows):          # how far the figure reaches to either side at every row of the mesh, in parts of its box
    h,w=a.shape; o=[]
    for r in range(rows+1):
        y0,y1=int(max(0,(r-1)/rows*h-1)),int(min(h,(r+1)/rows*h+2)); x=np.where((a[y0:y1]>.06).any(0))[0]; o.append([round(max(0,x.min()-1.5)/w,3),round(min(w,x.max()+2.5)/w,3)] if len(x) else [.5,.5])
    return o
INFO={}
for row,(name,w) in enumerate(WHO.items()):
    run=np.asarray(Image.open(f'{R}/{name}.png').convert('RGBA')).astype(np.float32); FW=run.shape[1]//10; fr=[run[k//10*336:k//10*336+336,k%10*FW:k%10*FW+FW] for k in range(20)]
    z=Z[row]; tops=[]
    # the belt in step 0, and where the same piece of cloth is in the others
    head=np.where((fr[0][...,3]>128).sum(1)>14)[0][0]
    belt=w['belt'] or dict(trooper=(486-333)*336/330,gunner=(838-666)*336/330)[name]; belt=int(round(belt*(336/330 if name=='recruit' else 1)))
    g=[f[...,:3].mean(-1)*f[...,3]/255 for f in fr]; al=[f[...,3]/255 for f in fr]
    A,B=(belt-52,belt+4); hips=[]
    cx0=(np.where(al[0][belt]>.5)[0]).mean()
    for k in range(20):
        best=(1e18,0,0)
        T=g[0][A:B]; 
        for dy in range(-12,46):
            for dx in range(-14,15):
                q=g[k][A+dy:B+dy]
                if q.shape!=T.shape: continue
                a,b=max(0,dx),min(FW,FW+dx); e=np.abs(q[:,a:b]-T[:,a-dx:b-dx]).mean()+.05*abs(dx)
                if e<best[0]: best=(e,dx,dy)
        hips.append((cx0+best[1],belt+best[2]))
    hx=np.array(hips); print(name,'head',head,'belt',belt,'centre',round(cx0,1),'dy',(hx[:,1]-belt).astype(int).tolist(),'dx',(hx[:,0]-cx0).round().astype(int).tolist())
    # legs: from a little above the seam, fading in
    top=int(hx[:,1].min())-10; LH=336-top; legs=np.zeros((2*LH,10*FW,4),np.float32); yy=np.arange(336,dtype=np.float32)[:,None]
    for k in range(20):
        f=fr[k].copy(); f[...,3]*=np.clip((yy-(hx[k,1]-8))/4,0,1); 
        legs[k//10*LH:k//10*LH+LH,k%10*FW:k%10*FW+FW]=f[top:]
    # upper bodies
    s=w['scale']; cells=[]
    for p in range(4):
        x0,y0=X0[p],Y0[row]; H=int(170); c=S[max(0,y0-14):y0+H,x0-6:x0+(150 if p!=1 else 146)]; oy=y0-max(0,y0-14); f,a=key(c); f=spread(f,a,.97)
        seam=(w['seam'][p]-row*450)/z+oy; tip=np.array(((w['tip'][p][0]-XX[row][p])/z+6,(w['tip'][p][1]-row*450)/z+oy))
        if p==0:
            pad=20; f=np.pad(f,((pad,0),(0,0),(0,0)),mode='edge'); a=np.pad(a,((pad,0),(0,0))); y3=max(0,y0-14); g,ga=key(S[y3:y0+H,X0[2]-6:X0[2]+150]); g=spread(g,ga,.97); f,a,tip=ahead(f,a,row,z,oy+pad,g,ga,oy); f=spread(f,a,.5); seam+=pad
        if p==1:
            # the rifle held to the left lies almost level in the picture. Turned up about its butt, with the forearm giving way, it shows where the bullets go
            pad=16; f=np.pad(f,((pad,0),(0,0),(0,0)),mode='edge'); a=np.pad(a,((pad,0),(0,0))); at=lambda q:((q[0]-XX[row][1])/z+6,(q[1]-row*450)/z+oy+pad)
            px,py=at([(590,150),(560,600),(575,1055)][row]); el=at((0,[205,660,1130][row]))[1]; h,wd=a.shape; Yg,Xg=np.mgrid[:h,:wd].astype(np.float32); t=np.radians(21); X,Y=Xg.copy(),Yg.copy()
            for _ in range(14):
                k=np.clip((el-Y)/(el-py+3),0,1); k=k*k*(3-2*k)*np.clip((px+4-X)/14,0,1); q=t*k; dx,dy=Xg-px,Yg-py; nx=px+dx*np.cos(q)+dy*np.sin(q); ny=py-dx*np.sin(q)+dy*np.cos(q); X=X*.4+nx*.6; Y=Y*.4+ny*.6
            m=lambda im:N.map_coordinates(im,[Y,X],order=1,mode='nearest'); f=np.stack([m(f[...,i]) for i in range(3)],-1); a=m(a).clip(0,1)
            tx,ty=tip[0]-px,tip[1]+pad-py; tip=np.array((px+tx*np.cos(t)-ty*np.sin(t),py+tx*np.sin(t)+ty*np.cos(t))); seam+=pad
        n=lambda im,o:N.zoom(im,(s,s),order=o); f=np.stack([n(f[...,i],3) for i in range(3)],-1).clip(0,255); a=n(a,1).clip(0,1); seam*=s; tip=tip*s
        blur=np.stack([N.gaussian_filter(f[...,i],1.1) for i in range(3)],-1); f=(f+.55*(f-blur)).clip(0,255)
        sr=int(round(seam)); line=np.where(a[sr-5]>.5)[0]; bx=(line.min()+line.max())/2; yy2=np.arange(a.shape[0],dtype=np.float32)[:,None]; a=a*np.clip((seam-yy2)/4+.5,0,1)
        ys,xs=np.where(a>.04); y1,y2,x1,x2=max(0,ys.min()-2),ys.max()+3,max(0,xs.min()-2),xs.max()+3
        cells.append((np.dstack([f,a*255])[y1:y2,x1:x2],(bx-x1,seam-y1),(tip[0]-x1,tip[1]-y1)))
    UH=max(c[0].shape[0] for c in cells)+2; W=max(10*FW,sum(c[0].shape[1]+2 for c in cells)); out=np.zeros((UH+2*LH,W,4),np.float32); out[UH:,:10*FW]=legs; x=0; U=[]
    m=336/w['extent'][1]          # picture points in a metre
    for c,b,t in cells:
        h,wd=c.shape[:2]; out[:h,x:x+wd]=c
        U.append(dict(uv=[x/W,0,wd/W,h/out.shape[0]],box=[-b[0]/m,(b[1]-h)/m,(wd-b[0])/m,b[1]/m],hug=hug(c[...,3]/255,7),tip=[round((t[0]-b[0])/m,3),round((b[1]-t[1])/m,3)])); x+=wd+2
    A=out[...,3]/255; out[...,:3]=spread(out[...,:3],A); Image.fromarray(out.clip(0,255).round().astype('uint8')).save(f'{O}/{name}.png')
    INFO[name]=dict(upper=U,legs=[0,UH/out.shape[0],FW/W,LH/out.shape[0]],legs_hug=hug(np.max([legs[k//10*LH:k//10*LH+LH,k%10*FW:k%10*FW+FW,3] for k in range(20)],0)/255,4),legs_box=[-.5*FW/m,(w['foot']*336-336)/m,.5*FW/m,(w['foot']*336-top)/m],
        belt=[[round((h[0]-FW/2)/m,4),round((w['foot']*336-h[1]+1.5)/m,4)] for h in hx])
    print(name,out.shape,[c[0].shape[:2] for c in cells],[u['tip'] for u in U],INFO[name]['belt'][0])
r=lambda q:[r(i) for i in q] if isinstance(q,list) else {k:r(v) for k,v in q.items()} if isinstance(q,dict) else round(q,4) if isinstance(q,float) else q
json.dump(r({k:v for k,v in INFO.items()}),open(O+'/crew.json','w'))
