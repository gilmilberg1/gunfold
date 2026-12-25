"""Puts a country's folder together: worlds/<id>/ with its sky, bridge, light, creatures and world.json, starting from the storm bridge.
worlds.py london ART BAKED FROM_GIL | worlds.py paris - - FROM_GIL"""
import sys,os,json,shutil,subprocess,numpy as np
from PIL import Image
from scipy import ndimage as N
T=os.path.dirname(os.path.abspath(__file__)); G=f'{T}/../game/worlds'; who,A,B,F=sys.argv[1:5]; O=f'{G}/{who}'; at=f'res://worlds/{who}/'; os.makedirs(f'{O}/cards',exist_ok=True); os.makedirs(f'{O}/mesh',exist_ok=True)
w=json.load(open(f'{G}/storm/world.json')); k=w['baked']; w['id']=who; w['words']=who; w['backdrop']=at+'sky.webp'
for x in('monster_cards','monster_fall'): w.pop(x)
run=lambda *a: subprocess.run([sys.executable,*a],check=True)
def sheet(src,name,poses,*o): run(f'{T}/creature_sheet.py',f'{F}/{src}.jpg',f'{O}/{name}.png',poses,f'json={O}/world.json:{name}',*o)
def face(name,src,poses,back,front,box=.62,zoom=.86):
    """the picture on a wave's plate: one, or three of them close together, before their own colour"""
    s=Image.open(f'{O}/{src}.png').convert('RGBA'); c=json.load(open(f'{O}/world.json'))['creatures'][src]['grid']; cw,ch=s.width//c[0],s.height//c[1]; W=H=208; y,x=np.mgrid[0:H,0:W]/W; g=np.exp(-(((x-.5)/.45)**2+((y-.45)/.5)**2))[...,None]; im=Image.fromarray((np.array(back)+g*np.array(front)).clip(0,255).astype('uint8')).convert('RGBA')
    for (p,cx,cy,h,dark) in ([(poses[0],.18,.42,.64,.6),(poses[1],.82,.42,.64,.6),(poses[2],.5,.60,zoom,1.15)] if len(poses)>2 else [(poses[0],.5,.56,zoom,1.15)]):
        q=s.crop((p%c[0]*cw,p//c[0]*ch,p%c[0]*cw+cw,p//c[0]*ch+ch)); q=q.crop(q.getbbox()); q=q.crop((0,0,q.width,int(q.height*box))); z=h*H/q.height; q=q.resize((int(q.width*z),int(q.height*z)),Image.LANCZOS); a=np.asarray(q).astype(float); a[...,:3]*=dark; q=Image.fromarray(a.clip(0,255).astype('uint8'),'RGBA'); im.paste(q,(int(cx*W-q.width/2),int(cy*H-q.height/2)),q)
    im.convert('RGB').save(f'{O}/cards/foe_{name}.webp',quality=92)
if who=='london':
    w['fog_color']='#a3adb3'; w['fog_max']=.86; COLD=dict(warm=[1.10,1.03,.95],cool=[.80,.90,1.04])
    for a,b in(('road.webp','road.webp'),('floes.png','floes.png')): shutil.copy(f'{A}/{a}',f'{O}/{b}')
    for n in('bay','span','props'): shutil.copy(f'{B}/{n}.webp',f'{O}/{n}.webp'); shutil.copy(f'{B}/{n}.gmesh',f'{O}/mesh/{n}.gmesh')
    for n in('bay','span'): subprocess.run([sys.executable,f'{T}/far_bay.py',f'{O}/mesh/{n}.gmesh',f'{O}/mesh/{n}_far.gmesh'],check=True)
    shutil.copy(f'{B}/light.webp',f'{O}/light.webp'); run(f'{T}/city_sky.py',f'{F}/london_winter.jpg',f'{O}/sky.webp','.085','.125','598')
    for c in w['crew']['cards']: c.update(COLD,rim='#9dbbd6',grade=[.95,.99,1.04])
    for m in w['monsters'].values(): m.update(color='#7fb0d8',stain='#c9d8e4')
    k.update(palette=['#a9c4da','#d5e4ef','#8fb0cc','#e9f2f8','#7d9cb8','#bcd2e2'],deck=at+'road.webp',bay=at+'mesh/bay.gmesh',bay_far=at+'mesh/bay_far.gmesh',bay_picture=at+'bay.webp',light=at+'light.webp',deep='#1c3a48',sky_low='#b9c0c2',sky_high='#56707f',horizon='#b4c0c6',sun_color='#ffe2ba',sun_much=.8,rough=.7,floes=at+'floes.png',gain=[1.32,1.36,1.44])
    for s,n in zip(k['spans'],('span','props')): s.update(mesh=at+f'mesh/{n}.gmesh',picture=at+f'{n}.webp',**({'far':at+'mesh/span_far.gmesh'} if n=='span' else {}))
    w['prize_grade']=[.90,.93,.98]; w['creatures']=dict(light=dict(rim='#7fb6e6',grade=[.80,.87,.96],lift=1.18,edge_glow='#a9cde6',**COLD),run=dict(brittle=1),giant=dict(brittle=1),armour=dict(brittle=1,grade=[1.12,1.15,1.2]),boss=dict(brittle=1),fall={})
    json.dump(w,open(f'{O}/world.json','w'),indent=1); P='5,9,8,6,7,3'
    sheet('ice_b','run',P); sheet('ice_fall','fall','0,1,2,3,8,9,10,11','fall'); sheet('ice_giant','giant',P,'tall=320'); sheet('ice_armour','armour',P,'tall=320'); sheet('ice_boss','boss',P,'tall=384','core=blue'); col=([10,18,30],[60,110,150])
    face('swarm','run',(2,3,1),*col); face('iron','armour',(1,),*col); face('giant','giant',(0,),*col); face('boss','boss',(1,),*col,zoom=.92)
if who=='paris':
    w['fog_color']='#b7a68c'; w['fog_max']=.86; GOLD=dict(warm=[1.10,1.02,.88],cool=[.84,.88,.92]); run(f'{T}/city_sky.py',f'{F}/paris.jpg',f'{O}/sky.webp','.085','.12','634','lamps')
    for n in('bay','span'):                    # the same iron, painted the green of the bridges over the Seine
        a=np.asarray(Image.open(f'{G}/storm/{n}.webp').convert('RGB')).astype(np.float32)/255; v=a.mean(-1,keepdims=True); sat=(a.max(-1,keepdims=True)-a.min(-1,keepdims=True)); steel=np.clip(1-sat/np.maximum(v,.04)*1.3,0,1)*np.clip(1.25-v*1.7,0,1); steel=N.gaussian_filter(steel[...,0],1.2)[...,None]
        a=a*(1-steel*.85)+np.clip(v*np.array([.86,1.10,.90])*1.12+.012,0,1)*steel*.85; Image.fromarray((a.clip(0,1)*255+.5).astype('uint8')).save(f'{O}/{n}.webp',quality=92)
    for c in w['crew']['cards']: c.update(GOLD,rim='#c79a55')
    for m in w['monsters'].values(): m.update(color='#9a9a8c',stain='#a8a294')
    k.update(palette=['#8f9084','#a7a89b','#74766c','#b9b9ac','#66685f','#9b9c90'],bay_picture=at+'bay.webp',deep='#2f3a30',sky_low='#c2ab86',sky_high='#6c6a5c',horizon='#c8b590',sun_color='#ffd99a',sun_much=1.2,rough=1.5,gain=[1.72,1.60,1.44]); k['spans'][0]['picture']=at+'span.webp'
    w['prize_grade']=[.95,.88,.76]; w['creatures']=dict(light=dict(rim='#d0a45c',grade=[1.02,1.06,.94],lift=1.15,edge_glow='#efe6cf',**GOLD),run=dict(brittle=1),fall={},armour=dict(brittle=1),boss=dict(brittle=1))
    json.dump(w,open(f'{O}/world.json','w'),indent=1); P='9,7,10,m5'
    sheet('gargoyle_run','run',P); sheet('gargoyle_fall','fall','0,1,2,3,8,9,10,11','fall'); sheet('gargoyle_armour','armour',P,'tall=320'); sheet('gargoyle_boss','boss',P,'tall=384','core=green'); col=([26,24,18],[130,112,72])
    face('swarm','run',(0,2,1),*col,box=.7); face('iron','armour',(1,),*col,box=.7); face('giant','run',(3,),*col,box=.7,zoom=.95); face('boss','boss',(1,),*col,box=.7,zoom=.95)
if who=='rome':            # night, a mountain that burns, lava for a river; the red demons live here. Pictures that aren't there yet are stood in for
    have=lambda n: os.path.exists(f'{F}/{n}.jpg'); storm=json.load(open(f'{G}/storm/world.json')); LIT=dict(warm=[1.16,.96,.80],cool=[.80,.76,.90],rim='#ff7a2c')
    w['fog_color']='#5b2f28'; w['fog_max']=.86; w['lava']=at+'lava.png'; run(f'{T}/lava.py',f'{O}/lava.png')
    for n in('bay','span','props'): shutil.copy(f'{B}/{n}.webp',f'{O}/{n}.webp')
    shutil.copy(f'{B}/light.webp',f'{O}/light.webp')
    if have('italy'): run(f'{T}/city_sky.py',f'{F}/italy.jpg',f'{O}/sky.webp','.085','.12',os.environ.get('QUAY','620'))
    else: a=np.asarray(Image.open(f'{G}/storm/sky.webp').convert('RGB')).astype(np.float32)/255; v=a.mean(-1,keepdims=True); a=(a*.45+v*.55)*np.array([.95,.42,.36]); Image.fromarray((a.clip(0,1)*255).astype('uint8')).save(f'{O}/sky.webp',quality=92)
    if have('burnt_road'): run(f'{T}/burnt_road.py',f'{F}/burnt_road.jpg',f'{O}/road.webp')
    else: a=np.asarray(Image.open(f'{G}/storm/road.webp').convert('RGB')).astype(np.float32)/255; a=a.mean(-1,keepdims=True)*.35+a*.65; Image.fromarray(((a*np.array([.80,.72,.70])).clip(0,1)*255).astype('uint8')).save(f'{O}/road.webp',quality=92)
    for c in w['crew']['cards']: c.update(LIT,grade=[.94,.92,.95])
    for m in w['monsters'].values(): m.update(color='#d0452a',stain='#5a2a20')
    k.update(palette=['#6b4a40','#584a48','#7a4030','#4c4442','#8a4a28','#5a4e4a'],deck=at+'road.webp',bay_picture=at+'bay.webp',light=at+'light.webp',horizon='#7a3826',gain=[1.5,1.42,1.4]); k['spans'][0]['picture']=at+'span.webp'; k['spans'][1].update(picture=at+'props.webp',mesh=at+'mesh/props.gmesh'); shutil.copy(f'{B}/props.gmesh',f'{O}/mesh/props.gmesh')
    w['prize_grade']=[.92,.78,.70]; keep=lambda d,**o: {**{q:v for q,v in d.items() if q not in('sheet','beast','once')},**LIT,**o}
    w['creatures']=dict(light=dict(edge_glow='#ff8c24',lift=1.15,**LIT),run=keep(storm['monster_cards']),fall=keep(storm['monster_fall']),armour=keep(storm['trial']['brute']),giant=dict(grade=[1.0,.93,.9]),boss=dict(grade=[1.0,.93,.9]))
    json.dump(w,open(f'{O}/world.json','w'),indent=1); P='5,9,8,6,7,3'
    for a,b in(('filmed/demon','run'),('filmed/fall','fall'),('storm/armoured','armour')): shutil.copy(f'{G}/{a}.png',f'{O}/{b}.png')
    if have('demon_giant'): sheet('demon_giant','giant',P,'tall=320')
    if have('demon_boss'): sheet('demon_boss','boss',P,'tall=384')          # add core=orange if the light in his chest is drawn as a spark
    for n in('swarm','iron','giant','boss'): shutil.copy(f'{G}/storm/cards/foe_{n}.webp',f'{O}/cards/foe_{n}.webp')
    col=([30,10,8],[150,60,24])
    if have('demon_giant'): face('giant','giant',(0,),*col)
    if have('demon_boss'): face('boss','boss',(1,),*col,zoom=.92)
