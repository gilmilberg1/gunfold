"""The STEEL menus, as Gil picked them: every plate, button and head is modelled, lit and rendered here once, and the game
only lays the finished pictures down and writes the changing words on them. steel.py PIECE [samples] [out dir]"""
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from kit import *
import numpy as np
from PIL import Image
from scipy import ndimage as N
OUT=sys.argv[3] if len(sys.argv)>3 else os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../game/worlds/storm/menu'); SM=int(sys.argv[2]) if len(sys.argv)>2 else 64
B='/tmp/art/cards512/'
def scene():
    global k,gun,dark,steel,haz,bolt,amb,ambs,red,reds,white,grey,dim,gold,orange,cream,redp
    k=Kit()
    gun=k.metal('gun',(.075,.082,.090),worn=.55); dark=k.metal('dark',(.030,.033,.037),rough=.5,worn=.3); steel=k.metal('steel',(.42,.42,.41),wear=(.85,.82,.78),rough=.30,worn=.7); haz=k.metal('haz',(.75,.40,.02),wear=(.4,.39,.37),metal=.1,worn=.75,stripes=((.018,.017,.016),2.6)); bolt=k.metal('bolt',(.22,.22,.22),rough=.35)
    amb=k.light('amb',(1,.36,.04),5); ambs=k.light('ambs',(1,.42,.07),1.25); red=k.light('red',(1,.07,.02),4); reds=k.light('reds',(1,.13,.06),1.3); white=k.flat('white',(.86,.82,.74),glow=.25); grey=k.flat('grey',(.36,.38,.40),glow=.12); dim=k.flat('dim',(.20,.20,.20)); gold=k.metal('gold',(.95,.48,.09),wear=(1,.86,.6),rough=.30,worn=.55,grime=.5)
    orange=k.metal('orange',(.90,.33,.02),wear=(1,.62,.25),metal=.35,rough=.36,worn=.35,grime=.55); cream=k.metal('cream',(.93,.90,.82),wear=(.6,.55,.5),metal=0,rough=.45,worn=.35,grime=.35); redp=k.metal('redp',(.72,.05,.02),wear=(.9,.55,.4),metal=.2,rough=.35,worn=.5,grime=.4)
def save(name,x,y,w,h,shadow=.6):
    """renders that part of the screen and keeps it with its own soft shadow and the glow of its lamps"""
    f=f'/tmp/menu/_{name}.png'; k.render(f,SM,border=(x,y,w,h)); u=np.asarray(Image.open(f).convert('RGBA'),np.float32)/255; al=u[...,3]
    s=np.maximum(N.gaussian_filter(N.shift(al,(9,3),order=0),9),N.gaussian_filter(N.shift(al,(4,1),order=0),4))*shadow; o=al+s*(1-al); c=u[...,:3]*al[...,None]
    br=np.clip(u[...,:3]-.72,0,1)*al[...,None]; g=N.gaussian_filter(br,(14,14,0))+N.gaussian_filter(br,(5,5,0))*.45; c=c+g*(1-c); o=np.maximum(o,np.clip(g.max(-1)*1.0,0,1)*(1-o)+o); rgb=c/np.maximum(o,1e-3)[...,None]
    im=Image.fromarray((np.clip(np.concatenate([rgb,o[...,None]],-1),0,1)*255+.5).astype('uint8')).crop((x,y,x+w,y+h)); os.makedirs(OUT,exist_ok=True); im.save(f'{OUT}/{name}.png'); print(name,im.size)
def panel(x,y,w,h,c=22): k.box(x,y,w,h,18,20,gun,c,5); k.frame(x+9,y+9,w-18,h-18,5,22,7,dark,c*.75,2)
def button(x,y,w,h,t,th,main=True):
    c=h*.21; k.box(x,y,w,h,26,30,gun,c,7); e=h*.3
    if main:
        for sx in(x+c*.45,x+w-c*.45-e): k.box(sx,y+c*1.1,e,h-c*2.2,32,14,haz,8,3)
        i=c*.75+e; k.frame(x+i,y+h*.09,w-2*i,h*.82,h*.07,44,24,steel,h*.13,4); j=h*.15; k.box(x+i+h*.06,y+j,w-2*i-h*.12,h-2*j,34,8,orange,h*.1,3)
        for yy in(y+h*.2,y+h*.8-5): k.box(x+i+h*.14,yy,w-2*i-h*.28,5,37,3,amb,2,1)
        k.text(t,x+w/2,y+h/2+th/2,th,cream,50,16,bev=2.5,space=1.06)
        for bx in(x+c*1.05,x+w-c*1.05):
            for by in(y+c*.5,y+h-c*.5): k.bolt(bx,by,26,h*.04,bolt)
    else: k.frame(x+12,y+12,w-24,h-24,6,32,8,steel,c*.7,2); k.box(x+20,y+20,w-40,h-40,28,5,dark,c*.6,2); k.text(t,x+w/2,y+h/2+th/2,th,cream,34,7,bev=1.5,space=1.06,w=w-70)
def head(t,mat=None,lamps=None,th=50,w=500,x=110,y=118,hz=False):
    k.box(x,y,w,96,20,22,gun,26,5); k.text(t,360,y+48+th/2,th,mat or cream,34,14,bev=2,space=1.06,w=w-130)
    for sx in(x+26,x+w-34):
        if hz: k.box(sx-14,y+22,38,52,26,8,haz,6,2)
        else: k.box(sx,y+28,8,42,24,5,lamps or amb,2,1)
def slots(xs,y,s,frame=None,dark_=True):
    for px in xs: k.box(px+4,y+4,s-8,s-8,18.8,3,dark,8,1); k.frame(px,y,s,s,6,26,10,frame or steel,10,2)
def knob(x,y,r): k.shape([k.disc(x,y,r)],22,24,gun,5); k.shape([k.disc(x,y,r-7),k.disc(x,y,r-14)],26,8,steel,2); k.shape([k.disc(x,y,r-14)],20,4,dark,1)
def sheet(t,x,y,w,h,feet=True):
    k.box(x,y,w,h,18,24,gun,50,8); k.frame(x+16,y+16,w-32,h-32,8,28,12,steel,40,3); k.box(x+34,y+34,w-68,h-68,20,4,dark,30,2)
    k.box(150,y-38,420,104,40,30,gun,28,6); k.text(t,360,y+42,58,cream,52,14,bev=2,space=1.08,w=300); k.box(170,y-10,8,48,44,5,amb,2,1); k.box(542,y-10,8,48,44,5,amb,2,1)
    for sx in(x+2,x+w-22): k.box(sx,y+430,20,150,30,12,haz,4,2)
def card(kind):
    x,y,w,h=30,262,660,344; m={'steel':steel,'gold':gold,'red':k.metal('rededge',(.62,.06,.03),wear=(1,.5,.35),rough=.32,worn=.55,grime=.5)}[kind]
    o=k.cut(x,y,w,h,34); px,py,ps=x+27,y+27,290; hole=k.cut(px,py,ps,ps,12)
    k.shape([o,hole],20,24,gun,6); k.frame(x+12,y+12,w-24,h-24,7,28,12,m,26,3); k.frame(x+22,y+22,300,300,9,40,22,gun,18,3)
    k.box(x+342,y+154,280,74,22,8,dark,12,2)
    for bx in(x+14,x+w-14): k.box(bx-6,y+h/2-46,12,92,30,8,haz,3,1.5)
    save('card_'+kind,14,248,692,376)
P={}
def piece(f): P[f.__name__]=f; return f
@piece
def title():
    k.text('GUNFOLD',360,300,168,steel,46,40,bev=5,w=640,space=1.03); k.text('GUNFOLD',360,300,168,dark,14,26,bev=1,w=664,space=1.03).location.y-=.05
    k.box(70,318,580,40,30,26,gun,12,4); k.box(150,328,420,20,34,6,dark,6,1.5); k.box(160,335,400,6,37,5,amb,2,1)
    for x in(92,122,598,628): k.bolt(x,338,30,6,bolt)
    save('title',0,100,720,300)
@piece
def best(): k.shape([[(196,1040),(524,1040),(550,1066),(550,1096),(524,1122),(196,1122),(170,1096),(170,1066)]],20,20,gun,4); k.frame(188,1050,344,62,6,24,8,dark,14,2); save('best',150,1020,420,130)
@piece
def play(): button(48,1150,624,196,'PLAY',96); save('btn_play',28,1130,664,246)
@piece
def again(): button(48,1156,624,186,'RUN AGAIN',74); save('btn_again',28,1136,664,236)
@piece
def resume(): button(100,620,520,166,'RESUME',66); save('btn_resume',80,600,560,216)
def small(n,t,w,h,th):
    @piece
    def f(): button(100,620,w,h,t,th,False); save(n,84,604,w+32,h+42)
    P[n]=P.pop('f')
small('btn_menu','MENU',300,112,38); small('btn_go','PLAY',300,112,38); small('btn_fusions','FUSIONS',300,112,34); small('btn_over','START OVER',520,118,40); small('btn_menu_wide','MENU',520,118,40); small('btn_blast','BLAST',520,118,40); small('btn_merge','MERGE',520,118,40); small('btn_trial','TEST LEVEL',520,118,40); small('btn_level_1','LEVEL 1',520,118,40); small('btn_back','BACK',520,118,40)
@piece
def fusions():
    panel(48,1376,404,150)
    for i in range(6): px=66+i*62; k.box(px+3,1437,52,68,18.6,3,dark,6,1); k.frame(px,1434,58,74,5,22,8,gun,8,2); k.text('?',px+29,1482,26,dim,20.5,1.5)
    save('panel_fusions',30,1360,440,190)
def knobs(on):
    panel(468,1376,204,150); knob(520,1436,40); k.shape([[(500,1428),(511,1428),(524,1414),(524,1458),(511,1444),(500,1444)]],25,5,white if on else grey,1)
    if on: k.shape([[(531,1424),(536,1420),(542,1436),(536,1452),(531,1448),(535,1436)]],25,5,ambs,1)
    else: k.shape([[(530,1431),(544,1431),(544,1441),(530,1441)]],25,4,dim,1)
    knob(620,1436,40); [k.box(601,1421+i*13,38,6,25,5,white,2,1) for i in range(3)]; k.text('SOUND',520,1508,16,white,21,1.5); k.text('MORE',620,1508,16,white,21,1.5); save('panel_knobs'+('' if on else '_off'),450,1360,240,190)
@piece
def knobs_on(): knobs(True)
@piece
def knobs_off(): knobs(False)
@piece
def card_steel(): card('steel')
@piece
def card_gold(): card('gold')
@piece
def card_red(): card('red')
@piece
def head_choose(): head('CHOOSE ONE'); save('head_choose',90,100,540,140)
@piece
def head_fusion(): head('FUSION READY',gold); save('head_fusion',90,100,540,140)
@piece
def head_new(): head('NEW POWER-UP',gold); save('head_new',90,100,540,140)
@piece
def ribbon(): k.box(460,248,206,44,44,18,orange,10,3); k.text('FUSION READY',563,281,22,cream,48,4,bev=.6); save('ribbon',446,234,236,78)
@piece
def held(): panel(30,1412,660,128); k.text('YOU HOLD',54,1486,22,grey,21,1.5,al='LEFT'); slots([196+i*96 for i in range(5)],1432,80); save('panel_held',12,1396,696,166)
@piece
def minis():
    for i,m in enumerate((gun,gold,steel)): k.frame(100+i*100,300,52,52,5,28,10,m,8,2)
    f='/tmp/menu/_minis.png'; k.render(f,SM,border=(90,290,300,80)); im=Image.open(f)
    for i,n in enumerate(('gun','gold','steel')): im.crop((96+i*100,296,156+i*100,356)).save(f'{OUT}/mini_{n}.png')
@piece
def bits():
    k.box(100,300,42,14,24,6,amb,4,1.5); k.box(200,300,42,14,24,6,dark,4,1.5); k.box(100,340,120,18,24,5,amb,4,1.5); k.box(300,340,120,18,24,5,orange,4,1.5); k.shape([[(500,300),(524,315),(500,330)]],24,3,ambs,1)
    f='/tmp/menu/_bits.png'; k.render(f,SM,border=(90,290,460,90)); im=Image.open(f)
    for n,b in {'pip_on':(98,298,144,316),'pip_off':(198,298,244,316),'fill_hot':(98,338,222,360),'fill':(298,338,422,360),'arrow':(498,298,526,332)}.items(): im.crop(b).save(f'{OUT}/{n}.png')
@piece
def end_head(): head('OVERRUN',redp,th=66,w=580,x=70,y=122,hz=True); save('head_overrun',50,104,620,140)
@piece
def counter():
    k.box(48,270,624,250,22,26,gun,36,7); k.frame(66,288,588,214,10,34,16,steel,28,4); k.box(78,300,564,190,20.5,3,dark,20,1); k.box(210,498,300,50,46,22,gun,14,4); k.text('SEC',590,452,40,grey,25,2); save('counter',28,250,664,324)
@piece
def why(): k.box(48,574,624,150,20,22,gun,24,5); k.box(62,592,10,114,24,6,red,3,1); save('panel_why',30,558,660,190)
@piece
def damage():
    panel(48,748,624,376); k.text('WHO DID THE DAMAGE',76,796,23,grey,21,1.5,al='LEFT')
    for i in range(5): y=816+i*58; k.box(78,y+2,46,46,18.8,3,dark,6,1); k.frame(74,y-2,54,54,5,26,9,steel,8,2); k.box(262,y+12,320,24,21,5,dark,6,1.5)
    save('panel_damage',30,732,660,416)
@piece
def pause(): sheet('PAUSED',60,300,600,980); slots([116+i*100 for i in range(5)],470,88); save('sheet_pause',40,240,640,1070)
@piece
def more(): sheet('MORE',60,300,600,980); save('sheet_more',40,240,640,1070)
@piece
def fuse(): 
    sheet('FUSIONS',60,300,600,980)
    for i in range(6): y=398+i*118; k.box(100,y,520,104,24,8,gun,14,3)
    save('sheet_fusions',40,240,640,1070)
def toggle(on): k.box(224,1118,100,46,24,10,gun,22,3); k.box(232,1126,84,30,22,3,dark,14,1); k.shape([k.disc(300 if on else 248,1141,17)],32,14,orange if on else steel,3); on and k.box(238,1138,36,6,24,3,amb,2,1); save('toggle_on' if on else 'toggle_off',216,1108,118,68)
@piece
def toggle_on(): toggle(True)
@piece
def toggle_off(): toggle(False)
def wave(n,f):
    k.box(20,300,336,132,18,20,gun,20,5); k.frame(28,308,320,116,5,22,7,f,16,2); slots([36],314,104,f); save(n,4,284,368,168)
@piece
def wave_steel(): wave('plate_wave',steel)
@piece
def wave_gold(): wave('plate_wave_gold',gold)
@piece
def held_head(): head('BRIDGE HELD',gold,th=58,w=580,x=70,y=122,hz=True); save('head_held',50,104,620,140)
@piece
def square_head(): head('SQUARE HELD',gold,th=58,w=580,x=70,y=122,hz=True); save('head_held_square',50,104,620,140)
@piece
def btn_next(): button(48,1156,624,186,'NEXT STAGE',70); save('btn_next',28,1136,664,236)
def coin(x,y,r,z):
    """a gold coin with a bullet on it"""
    k.shape([k.disc(x,y,r)],z+r*.18,r*.22,gold,r*.07); k.shape([k.disc(x,y,r),k.disc(x,y,r*.80)],z+r*.30,r*.16,gold,r*.05)
    w=r*.21; k.shape([[(x-w,y+r*.48),(x-w,y-r*.12),(x-w*.72,y-r*.36),(x,y-r*.58),(x+w*.72,y-r*.36),(x+w,y-r*.12),(x+w,y+r*.48)]],z+r*.32,r*.18,cream if r<14 else orange,r*.03)
@piece
def coins():
    coin(140,340,40,20); coin(260,340,21,20); f='/tmp/menu/_coin.png'; k.render(f,SM*2,border=(80,280,240,120)); im=Image.open(f); im.crop((92,292,188,388)).save(f'{OUT}/coin.png'); im.crop((234,314,286,366)).save(f'{OUT}/coin_small.png')
@piece
def road():                      # what opens when: three power-ups and the shop
    panel(48,1376,404,150)
    for i in range(4): px=64+i*96; k.box(px+3,1429,78,60,18.6,3,dark,8,1); k.frame(px,1426,84,66,5,22,8,gold if i==3 else gun,10,2)
    for i in range(3): k.box(150+i*96,1457,10,5,21,3,ambs,1,.5)
    save('panel_road',30,1360,440,190)
@piece
def shop_panel():
    panel(48,1376,404,150); k.frame(62,1390,376,122,6,26,9,gold,16,3); k.box(72,1400,356,102,19,4,dark,12,1.5); coin(126,1451,36,20); k.text('SHOP',290,1450,40,cream,28,8,bev=1.5,space=1.06); save('panel_shop',30,1360,440,190)
@piece
def btn_shop(): button(356+16,1354+16,300,112,'',34,False); coin(420,1426,30,26); save('btn_shop',356,1354,332,154)
@piece
def plate_coins(): panel(372,1370,300,112); k.frame(384,1382,276,88,5,24,8,dark,14,2); coin(424,1426,30,22); save('plate_coins',356,1354,332,154)
@piece
def btn_stages(): button(100,620,520,118,'TRY ANY STAGE',38,False); save('btn_stages',84,604,552,160)
@piece
def btn_lands(): button(100,620,520,118,'COUNTRIES',38,False); save('btn_lands',84,604,552,160)
@piece
def sheet_lands(): sheet('COUNTRIES',60,300,600,980); save('sheet_lands',40,240,640,1070)
@piece
def btn_num(): button(100,620,236,112,'',38,False); save('btn_num',84,604,268,154)
@piece
def sheet_stages(): sheet('STAGES',60,300,600,980); save('sheet_stages',40,240,640,1070)
def cell(x,y,m=None): k.box(x+4,y+4,116,116,19.5,3,dark,10,1); k.frame(x,y,124,124,7,28,11,m or steel,12,2.5); k.box(x-8,y+118,140,34,30,10,gun,8,2.5); k.box(x-2,y+123,128,24,30.6,2,dark,5,1)
@piece
def sheet_shop():
    k.box(30,110,660,1440,18,24,gun,50,8); k.frame(46,126,628,1408,8,28,12,steel,40,3); k.box(64,144,592,1372,20,4,dark,30,2)
    k.box(150,72,420,104,40,30,gun,28,6); k.text('SHOP',360,152,58,cream,52,14,bev=2,space=1.08,w=300); k.box(170,100,8,48,44,5,amb,2,1); k.box(542,100,8,48,44,5,amb,2,1)
    for sx in(32,668): k.box(sx,640,20,150,30,12,haz,4,2)
    k.box(230,192,260,58,24,8,gun,14,3); k.box(238,199,244,44,25,2,dark,10,1); coin(262,221,19,25)
    for r in range(4):
        for c in range(4): cell(98+c*133,274+r*168) if r*4+c<15 else None
    k.box(84,952,552,176,24,8,gun,18,3); k.box(94,962,532,156,25,2,dark,12,1)
    save('sheet_shop',10,52,700,1520)
@piece
def cell_on(): k.frame(100,300,136,136,9,34,13,gold,15,3); save('cell_on',84,284,168,168)
@piece
def btn_buy(): button(100,620,520,140,'BUY',58); save('btn_buy',80,600,560,190)
@piece
def btn_take(): button(100,620,520,140,'PLAY',58); save('btn_take',80,600,560,190)
def padlock(x,y,r,z):
    k.shape([[(x-r*.62,y-r*.05),(x+r*.62,y-r*.05),(x+r*.62,y+r*.72),(x-r*.62,y+r*.72)]],z,r*.3,steel,r*.08); k.shape([k.disc(x,y-r*.12,r*.52),k.disc(x,y-r*.12,r*.32)],z-1,r*.2,steel,r*.05); k.shape([k.disc(x,y+r*.33,r*.14)],z+r*.3,1,dark,.2)
def pin(n,rim,lock=False,lamp=False):
    x,y=140,340; k.shape([k.disc(x,y,46)],20,20,gun,5); k.shape([k.disc(x,y,41),k.disc(x,y,31)],24,12,rim,2.5); k.shape([k.disc(x,y,31)],20,6,dark,1)
    if lamp: k.shape([k.disc(x,y,30),k.disc(x,y,27)],27,3,ambs,.8)
    if lock: padlock(x,y,24,26)
    save(n,80,280,120,130)
@piece
def pin_open(): pin('pin_open',gold,lamp=True)
@piece
def pin_shut(): pin('pin_shut',steel,True)
@piece
def panel_land():
    k.box(30,1000,660,452,18,22,gun,34,6); k.frame(44,1014,632,424,7,26,10,steel,27,3); k.box(60,1030,600,392,20,4,dark,20,2)
    for sx in(32,668): k.box(sx,1180,20,110,30,12,haz,4,2)
    k.box(84,1130,552,4,23,3,ambs,1,.5); save('panel_land',14,984,692,490)
@piece
def btn_fight(): button(100,620,520,140,'FIGHT',62); save('btn_fight',80,600,560,190)
def num(n,rim,face): k.frame(100,300,96,62,6,24,9,rim,12,2.5); k.box(107,307,82,48,20,4,face,8,1.5); save(n,90,290,116,84)
@piece
def num_on(): num('num_on',gold,orange)
@piece
def num_done(): num('num_done',steel,gun)
@piece
def num_shut(): num('num_shut',gun,dark)
@piece
def tag(): k.box(100,300,240,50,22,10,gun,12,3); k.box(106,306,228,38,31,2,dark,8,1); save('tag',88,290,264,74)
@piece
def btn_get(): button(100,620,520,140,'DOWNLOAD',54); save('btn_get',80,600,560,190)
@piece
def btn_try(): button(100,620,520,140,'TRY AGAIN',54); save('btn_try',80,600,560,190)
@piece
def btn_globe(): button(100,620,236,96,'GLOBE',34,False); save('btn_globe',84,604,268,138)
@piece
def btn_menu_s(): button(100,620,236,96,'MENU',34,False); save('btn_menu_s',84,604,268,138)
if __name__=='__main__':
    for n in (list(P) if sys.argv[1]=='all' else sys.argv[1].split(',')): scene(); P[n]()
