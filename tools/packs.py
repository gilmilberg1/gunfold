"""packs.py : takes the countries that are fetched out of an exported game. Used by pack_apk.py.
split(GODOT, FILES {path: bytes}, OUT) puts OUT/<world>-<fingerprint>.pck.gz there for every country but the first, takes their files out of FILES
and adds packs.json, which names each file, its sizes and fingerprints. A country that hasn't changed gives the same file, so nobody fetches it twice."""
import json,re,os,hashlib,gzip,subprocess,tempfile
FROM=os.environ.get('PACKS_FROM','https://github.com/gilmilberg1/gunfold/releases/download/packs/')
# what only one country uses, though it lies elsewhere
ALSO=dict(paris=['worlds/storm/road.webp','worlds/storm/props.webp'])
RACE=dict(london='ice',paris='metal',rome='lava',prague='shell')
PCK='''extends SceneTree
func _init():
	var a := OS.get_cmdline_user_args(); var p := PCKPacker.new(); p.pck_start(a[0], 32)
	for l in FileAccess.get_file_as_string(a[1]).split("\\n", false): var q := l.split("\\t"); p.add_file(q[0], q[1])
	p.flush(); quit()
'''
def split(godot,files,out):
    lands=[c['world'] for k in json.loads(files['campaign.json'])['continents'] for c in k['countries'] if 'world' in c]; os.makedirs(out,exist_ok=True); packs={}
    for w in lands[1:]:
        mine=lambda p: p.startswith(f'worlds/{w}/') or any(p.startswith(q) for q in ALSO.get(w,[])) or re.match(rf'sfx/({w}_|(die|hit|break|growl|roar)_{RACE[w]}[_.])',p)
        own=[p for p in files if mine(p)]
        for p in list(own):
            if p.endswith('.import'): own+=[m for m in re.findall(r'path(?:\.\w+)?="res://([^"]+)"',files[p].decode()) if m in files]
        own=sorted(set(own)); t=tempfile.mkdtemp(); rows=[]
        for i,p in enumerate(own): open(f'{t}/{i}','wb').write(files.pop(p)); rows.append(f'res://{p}\t{t}/{i}')
        os.makedirs(f'{t}/p'); open(f'{t}/p/project.godot','w').write('config_version=5\n'); open(f'{t}/p/p.gd','w').write(PCK); open(f'{t}/list','w').write('\n'.join(rows))
        r=subprocess.run([godot,'--headless','--path',f'{t}/p','-s','p.gd','--',f'{t}/out.pck',f'{t}/list'],capture_output=True,text=True)
        d=open(f'{t}/out.pck','rb').read(); h=hashlib.sha256(d).hexdigest(); z=gzip.compress(d,9,mtime=0); n=f'{w}-{h[:10]}.pck'; open(f'{out}/{n}.gz','wb').write(z)
        packs[w]=dict(file=n,size=len(z),sha256=hashlib.sha256(z).hexdigest(),full=len(d),full256=h); print('pack',n,len(own),'files',round(len(z)/1e6,2),'MB, on the phone',round(len(d)/1e6,2))
    files['packs.json']=json.dumps({'from':FROM,'packs':packs}).encode()
if __name__=='__main__':          # packs.py GODOT OUT : the game without its countries as OUT/base.zip, and the countries, to try both on this computer
    import sys,zipfile
    godot,out=sys.argv[1:3]; os.makedirs(out,exist_ok=True); root=os.path.dirname(os.path.dirname(os.path.abspath(__file__))); g=f'{out}/game.zip'
    subprocess.run([godot,'--headless','--path',f'{root}/game','--export-pack','Android',g],capture_output=True)
    z=zipfile.ZipFile(g); files={i.filename:z.read(i) for i in z.infolist() if not i.is_dir()}; split(godot,files,out)
    with zipfile.ZipFile(f'{out}/base.zip','w') as b: [b.writestr(zipfile.ZipInfo(n),d) for n,d in files.items()]
