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
def broke(src,name,*o): run(f'{T}/break_sheet.py',f'{F}/{src}.jpg',f'{O}/{name}.png',f'{O}/{name}_break.png',*o,f'json={O}/world.json:{name}_break',f'like={name}')          # the same one coming apart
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
    shutil.copy(f'{B}/light.webp',f'{O}/light.webp'); run(f'{T}/city_sky.py',f'{F}/london_winter.jpg',f'{O}/sky.webp','.085','.125','598'); run(f'{T}/ship_london.py',f'{F}/london_alien.jpg',f'{O}/sky.webp',f'{O}/crystals.png')
    for c in w['crew']['cards']: c.update(COLD,rim='#9dbbd6',grade=[.95,.99,1.04])
    for m in w['monsters'].values(): m.update(color='#7fb0d8',stain='#c9d8e4')
    k.update(palette=['#a9c4da','#d5e4ef','#8fb0cc','#e9f2f8','#7d9cb8','#bcd2e2'],deck=at+'road.webp',bay=at+'mesh/bay.gmesh',bay_far=at+'mesh/bay_far.gmesh',bay_picture=at+'bay.webp',light=at+'light.webp',deep='#1c3a48',sky_low='#b9c0c2',sky_high='#56707f',horizon='#b4c0c6',sun_color='#ffe2ba',sun_much=.8,rough=.7,floes=at+'floes.png',gain=[1.32,1.36,1.44])
    for s,n in zip(k['spans'],('span','props')): s.update(mesh=at+f'mesh/{n}.gmesh',picture=at+f'{n}.webp',**({'far':at+'mesh/span_far.gmesh'} if n=='span' else {}))
    k['afloat']=dict(picture=at+'crystals.png',cells=2,at=[[1,-92,-420,26],[0,96,-440,28],[0,-55,-250,20],[1,52,-232,19]])          # crystals standing in the river: which, x, z, how tall
    w['chips']=dict(hide='#bfeaff',glow='#8fe6ff'); w['prize_grade']=[.90,.93,.98]; w['creatures']=dict(light=dict(rim='#2f7f9c',grade=[.84,.83,.83],lift=1.35,edge_glow='#a9f0ff',brittle=1,warm=[1.08,1.04,.98],cool=[.80,.88,1.0]),run={},giant=dict(grade=[.72,.76,.86]),armour=dict(grade=[.52,.55,.62]),boss=dict(grade=[.60,.60,.74]),fall={})
    have=lambda n: os.path.exists(f'{F}/{n}.jpg'); mine=dict(boss=dict(grade=[1,1,1],lift=1.1,sway=.05,under=[-.9,6.2]),armour=dict(grade=[1,1,1],lift=1.15),giant=dict(grade=[1,1,1],lift=1.12,sway=.035))
    for n,l in mine.items():
        if have('alien_ice_'+n): w['creatures'][n].update(l)
    json.dump(w,open(f'{O}/world.json','w'),indent=1)
    for n in('run','fall','giant','armour','boss','giant_break','armour_break','boss_break'):
        for x in('.png','.png.import'):
            if os.path.exists(f'{O}/{n}{x}'): os.remove(f'{O}/{n}{x}')
    sheet('alien_ice_run','run','8,4,9,5,10,6','tall=288'); P=os.environ.get('POSES','8,4,9,5,10,6')          # the others as they come
    if have('alien_ice_fall'): sheet('alien_ice_fall','fall','1,2,3,6,8,9,10,11','fall')
    for n,*o in(('giant','10,3,11,9,0,m1','tall=320','stomp','head'),('armour','m2,0,4,3,10,9','tall=320','head'),('boss','11,3,4,10,6,0','tall=384','crab','head')):
        if have('alien_ice_'+n): sheet('alien_ice_'+n,n,*o)
    broke('alien_ice_armour_break','armour','2,4','5,6,7,8,8,11,12,12','tall=224','legs'); broke('alien_ice_giant_break','giant','2,4','5,6,8,9,10,11,12,12','stomp'); broke('alien_ice_boss_break','boss','2,4','5,6,7,8,9,10,11,12','tall=320','crab')
    col=([8,20,30],[40,120,150]); pick=lambda n: n if os.path.exists(f'{O}/{n}.png') else 'run'
    face('swarm','run',(2,3,1),*col); face('iron',pick('armour'),(1,),*col); face('giant',pick('giant'),(0,),*col); face('boss',pick('boss'),(1,),*col,zoom=.92)
if who=='paris':
    w['fog_color']='#b7a68c'; w['fog_max']=.86; GOLD=dict(warm=[1.10,1.02,.88],cool=[.84,.88,.92]); run(f'{T}/ship_paris.py','clean',f'{F}/paris_alien.jpg','/tmp/paris_clean.png'); run(f'{T}/city_sky.py','/tmp/paris_clean.png',f'{O}/sky.webp','.045','.10','634','lamps'); run(f'{T}/ship_paris.py','ship',f'{F}/paris_alien.jpg',f'{O}/sky.webp','.045'); w['skybeam']=dict(hit=[366,433],eye=[900,391],color='#4dff7a',hot='#e6ffe9',chunk='#4a3a2c')
    for n in('bay','span'):                    # the same iron, painted the green of the bridges over the Seine
        a=np.asarray(Image.open(f'{G}/storm/{n}.webp').convert('RGB')).astype(np.float32)/255; v=a.mean(-1,keepdims=True); sat=(a.max(-1,keepdims=True)-a.min(-1,keepdims=True)); steel=np.clip(1-sat/np.maximum(v,.04)*1.3,0,1)*np.clip(1.25-v*1.7,0,1); steel=N.gaussian_filter(steel[...,0],1.2)[...,None]
        a=a*(1-steel*.85)+np.clip(v*np.array([.86,1.10,.90])*1.12+.012,0,1)*steel*.85; Image.fromarray((a.clip(0,1)*255+.5).astype('uint8')).save(f'{O}/{n}.webp',quality=92)
    for c in w['crew']['cards']: c.update(GOLD,rim='#c79a55')
    for m in w['monsters'].values(): m.update(color='#9a9a8c',stain='#a8a294')
    k.update(palette=['#8f9084','#a7a89b','#74766c','#b9b9ac','#66685f','#9b9c90'],bay_picture=at+'bay.webp',deep='#2f3a30',sky_low='#c2ab86',sky_high='#6c6a5c',horizon='#c8b590',sun_color='#ffd99a',sun_much=1.2,rough=1.5,gain=[1.72,1.60,1.44]); k['spans'][0]['picture']=at+'span.webp'
    w['chips']=dict(hide='#a08a4e',glow='#58ff8a'); w['prize_grade']=[.95,.88,.76]; METAL=dict(brittle=0,edge_glow='#7dff9a')
    w['creatures']=dict(light=dict(rim='#d0a45c',grade=[1.04,1.02,.98],lift=1.2,set_low=[.17,.15,.12],set_high=[1.0,.86,.60],**GOLD,**METAL),run={},fall={},armour=dict(grade=[1.15,1.15,1.15]),giant=dict(sway=.03),boss=dict(sway=.03,hover=.55,under=[.1,3.6]))
    for n in('run','fall','giant','armour','boss','giant_break','armour_break','boss_break'):
        for x in('.png','.png.import'):
            if os.path.exists(f'{O}/{n}{x}'): os.remove(f'{O}/{n}{x}')
    json.dump(w,open(f'{O}/world.json','w'),indent=1); col=([20,20,14],[70,110,60])
    sheet('metal_run','run','1,0,8,m9,6,7','tall=288','head','bronze'); sheet('metal_fall','fall','1,2,3,6,7,9,10,11','fall','bronze'); sheet('metal_armour','armour','1,0,8,10,9,2','tall=320','head','bronze','stride'); sheet('metal_giant','giant','0,10,1,3,11,5','tall=320','head','bronze'); sheet('metal_boss','boss','1,0,3,4,m4,m3','tall=384','head','bronze')
    broke('metal_armour_break','armour','2,3','5,6,7,8,9,10,11,12','tall=224','bronze','legs'); broke('metal_giant_break','giant','2,2','5,6,7,8,9,10,11,12','bronze','legs'); broke('metal_boss_break','boss','2,3','5,6,7,8,9,10,11,12','tall=320','bronze')
    face('swarm','run',(2,3,1),*col); face('iron','armour',(0,),*col); face('giant','giant',(2,),*col); face('boss','boss',(3,),*col,zoom=.92)
if who=='rome':            # night, a mountain that burns, lava for a river; the lava insects live here. Pictures that aren't there yet are stood in for
    have=lambda n: os.path.exists(f'{F}/{n}.jpg'); storm=json.load(open(f'{G}/storm/world.json')); LIT=dict(warm=[1.16,.96,.80],cool=[.80,.76,.90],rim='#ff7a2c')
    w['fog_color']='#5b2f28'; w['fog_max']=.86; w['lava']=at+'lava.png'; run(f'{T}/lava.py',f'{O}/lava.png')
    for n in('bay','span','props'): shutil.copy(f'{B}/{n}.webp',f'{O}/{n}.webp')
    shutil.copy(f'{B}/light.webp',f'{O}/light.webp')
    if have('italy_alien'): run(f'{T}/ship_italy.py','clean',f'{F}/italy_alien.jpg','/tmp/italy_clean.png'); run(f'{T}/city_sky.py','/tmp/italy_clean.png',f'{O}/sky.webp','.02','.06','545','haze'); run(f'{T}/ship_italy.py','ship',f'{F}/italy_alien.jpg',f'{O}/sky.webp')
    else: a=np.asarray(Image.open(f'{G}/storm/sky.webp').convert('RGB')).astype(np.float32)/255; v=a.mean(-1,keepdims=True); a=(a*.45+v*.55)*np.array([.95,.42,.36]); Image.fromarray((a.clip(0,1)*255).astype('uint8')).save(f'{O}/sky.webp',quality=92)
    if have('burnt_road'): run(f'{T}/burnt_road.py',f'{F}/burnt_road.jpg',f'{O}/road.webp')
    else: a=np.asarray(Image.open(f'{G}/storm/road.webp').convert('RGB')).astype(np.float32)/255; a=a.mean(-1,keepdims=True)*.35+a*.65; Image.fromarray(((a*np.array([.80,.72,.70])).clip(0,1)*255).astype('uint8')).save(f'{O}/road.webp',quality=92)
    for c in w['crew']['cards']: c.update(LIT,grade=[.94,.92,.95])
    for m in w['monsters'].values(): m.update(color='#d0452a',stain='#5a2a20')
    k.update(palette=['#6b4a40','#584a48','#7a4030','#4c4442','#8a4a28','#5a4e4a'],deck=at+'road.webp',bay_picture=at+'bay.webp',light=at+'light.webp',horizon='#7a3826',gain=[1.5,1.42,1.4]); k['spans'][0]['picture']=at+'span.webp'; k['spans'][1].update(picture=at+'props.webp',mesh=at+'mesh/props.gmesh'); shutil.copy(f'{B}/props.gmesh',f'{O}/mesh/props.gmesh')
    w['prize_grade']=[.92,.78,.70]
    w['chips']=dict(hide='#5a3a30',glow='#ff8a24')
    w['creatures']=dict(light=dict(edge_glow='#ff8c24',lift=1.5,grade=[1.12,.99,.84],warm=[1.10,1.0,.92],cool=[.92,.90,.94],rim='#a8441a'),run={},fall={},armour=dict(grade=[1.36,1.28,1.10]),giant=dict(sway=.04),boss=dict(sway=.05,under=[-.7,5.6]))
    for n in('run','fall','giant','armour','boss','giant_break','armour_break','boss_break'):
        for x in('.png','.png.import'):
            if os.path.exists(f'{O}/{n}{x}'): os.remove(f'{O}/{n}{x}')
    json.dump(w,open(f'{O}/world.json','w'),indent=1); col=([26,10,6],[120,50,20]); P='0,1,6,7,3,4'
    sheet('lava_bug_run','run',P,'tall=224','bug','head','warm','size=.85'); sheet('lava_bug_fall','fall','1,5,6,7,8,9,10,11','tall=224','fall','warm','size=.85'); sheet('lava_bug_armour','armour',P,'tall=256','bug','head','warm'); sheet('lava_giant','giant','7,6,10,3,2,0','tall=320','head','warm'); sheet('lava_boss','boss','8,5,6,10,0,11','tall=384','emperor','head','solid','warm')
    broke('lava_armour_break','armour','2,4','5,6,7,8,9,10,11,12','tall=224','warm','bug'); broke('lava_giant_break','giant','2,4','5,6,7,8,9,10,11,12','warm','stomp'); broke('lava_boss_break','boss','2,4','5,6,7,8,9,10,11,12','tall=320','warm','solid','emperor')
    face('swarm','run',(2,3,1),*col,box=.95); face('iron','armour',(0,),*col,box=.95); face('giant','giant',(2,),*col,box=.95); face('boss','boss',(3,),*col,zoom=.92)

if who=='prague':          # not a bridge: a street that is one picture; whole and lit, with a battle over the roofs. The puppets of the ships above live here
    have=lambda n: os.path.exists(f'{F}/{n}.jpg'); LIT=dict(warm=[1.14,1.0,.84],cool=[.80,.84,.98],rim='#ffb066'); run(f'{T}/prague.py',F); P='/tmp/puppets'; os.makedirs(P,exist_ok=True); run(f'{T}/puppets.py',F,P)
    w['backdrop']='res://worlds/storm/sky.webp'; w['fog_color']='#8c7066'; w['fog_max']=.45; w['camera']=dict(w['camera'],down=17.0,fov=64.0); w['square']=dict(picture=at+'square.webp',sky=at+'skywar.png',wide=8.6,far=95.0)
    for c in w['crew']['cards']: c.update(LIT,grade=[.97,.93,.92])
    for m in w['monsters'].values(): m.update(color='#c8b9a0',stain='#8a6f62')
    for x in('still','spans','tail'): k.pop(x,None)
    k.update(fires=[],palette=['#d8ccb4','#bfb196','#8a7c68','#e6dcc8','#6b2a2a','#a3947c']); w['prize_grade']=[.94,.86,.80]; w['chips']=dict(hide='#d8ccb4',glow='#ff3b30')
    w['creatures']=dict(light=dict(rim='#ff9a58',grade=[.98,.93,.88],lift=1.2,edge_glow='#ff4a3a',brittle=1,warm=[1.10,1.0,.88],cool=[.82,.84,.96]),run={},fall={},armour={},giant=dict(sway=.02),boss=dict(sway=.05,under=[-.7,5.6])); w['threads']='#ff3a30'
    for n in('run','fall','giant','armour','boss','giant_break','armour_break','boss_break'):
        for x in('.png','.png.import'):
            if os.path.exists(f'{O}/{n}{x}'): os.remove(f'{O}/{n}{x}')
    json.dump(w,open(f'{O}/world.json','w'),indent=1); col=([20,18,30],[130,70,60]); SRC,F=F,P
    sheet0=sheet
    def sheet(src,name,poses,*o): run(f'{T}/creature_sheet.py',f'{P}/{src}.png',f'{O}/{name}.png',poses,f'json={O}/world.json:{name}',*o)
    sheet('puppet_run','run','0,2,11,8,m0,m2,m11,m8','tall=288','head','stride','warm','ivory'); sheet('puppet_fall','fall','1,3,4,5,6,8,9,10','fall','warm','ivory')
    if have('puppet_armour') or os.path.exists(f'{SRC}/puppet_armour.jpg'): Image.open(f'{SRC}/puppet_armour.jpg').save(f'{P}/puppet_armour.png'); sheet('puppet_armour','armour','0,2,11,5,6,8','tall=320','head','stride','warm','ivory')
    sheet('puppet_giant','giant','0,1,2,3,4,5,6,7','tall=384','head','stride','warm','ivory'); sheet('puppet_boss','boss','0,1,2,3,4,5','tall=384','stomp','warm','ivory')
    def broke(src,name,*o): run(f'{T}/break_sheet.py',f'{P}/{src}.png',f'{O}/{name}.png',f'{O}/{name}_break.png',*o,f'json={O}/world.json:{name}_break',f'like={name}')
    broke('puppet_armour_break','armour','2,3','4,6,7,8,9,10,11,12','tall=224','warm','ivory','legs'); broke('puppet_giant_break','giant','2,3','6,7,8,9,10,11,12,12','warm','ivory','legs'); broke('puppet_boss_break','boss','2,3','6,7,8,9,10,11,12,12','tall=320','warm','ivory','stomp'); shutil.copy(f'{P}/shield.png',f'{O}/shield.png')          # not the fifth picture of each: its flash is a star
    Image.open(f'{SRC}/golem_first.jpg').save(f'{P}/golem_first.png'); sheet('golem_first','golem','6,4,5,8,9,10,11,11','cells=4x3','centre','tall=320','warm','ivory','size=1.9')          # ours: three of a run (the game turns them over for the other foot), fists up, smash, sweep, standing
    a=np.asarray(Image.open(f'{O}/golem.png')).astype(np.float32)/255; al=a[...,3]; top=np.clip(al-np.roll(N.gaussian_filter(al,1.5),5,0),0,1)[...,None]*al[...,None]; a[...,:3]=np.clip(a[...,:3]*1.30+top*np.array([.95,.66,.26])*.75,0,1); Image.fromarray((a*255+.5).astype('uint8')).save(f'{O}/golem.png',optimize=True)          # lit by the lamps, in gold and not in the aliens' red
    face('swarm','run',(2,3,1),*col); face('iron','armour',(0,),*col); face('giant','giant',(0,),*col); face('boss','boss',(1,),*col,zoom=.92); sys.exit()

import subprocess; subprocess.run([sys.executable,os.path.join(os.path.dirname(os.path.abspath(__file__)),'still.py'),sys.argv[1]],check=True)          # the bridge in one piece, as the squad sees it
