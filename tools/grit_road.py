"""The bridge: one 10 metre bay, lit by the real sun, as a road picture seen from above, a mesh with its own picture, and a soldier's shadow.
usage: STYLE=a|b grit_road.py OUTDIR deck|bay|shadow"""
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from grit import *
import struct
from PIL import Image
OUT,WHAT=sys.argv[1],sys.argv[2]; EXPO=1.35 if A else 1.45; os.makedirs(OUT,exist_ok=True); light(); rn=random.Random(9); BAY=10.
conc=m('conc','#c2c0b8','#a09c92',.85,na=.15,nb=.75,dirt='#5d584e',scale=1.3,world=True,bump=(14,.25,.02)); steel=m('steel','#6f8a94','#66756f',.5,.6,na=.1,nb=.8,dirt='#6b3d26',scale=1.7,world=True); rail_=m('rail_','#dfe3e4','#9b9d9a',.4,.5,metal=.3,nb=.6,dirt='#6b4a33',scale=2.2,world=True); bolt=m('bolt','#8d9aa0','#6d6a62',.5,nb=.4)
def bay(y0,sides=(-1,1)):
    p=P()
    for sx in sides:
        X=lambda pts:[(sx*(3.62+a),b) for a,b in pts]
        for k in(0,1):          # two lengths of concrete barrier with a gap between them
            q=[(-.26,0),(-.26,.08),(-.1,.3),(-.07,.86),(.07,.86),(.1,.3),(.26,.08),(.26,0)]; b=bmesh.new(); L_=4.94; n=6
            R_=[[b.verts.new((sx*(3.62+a),y0+k*5+.03+L_*j/n,z)) for a,z in q] for j in range(n+1)]
            for j in range(n):
                for i in range(len(q)-1): b.faces.new((R_[j][i],R_[j][i+1],R_[j+1][i+1],R_[j+1][i]))
            b.faces.new(R_[0]); b.faces.new(R_[-1][::-1]); bmesh.ops.recalc_face_normals(b,faces=b.faces[:]); p._add(b,conc,Matrix.Identity(4),smooth=False)
        for k in range(4): p.box((.09,.09,.42),(sx*3.62,y0+1.25+2.5*k,1.06),rail_,bev=0)
        for z in(1.04,1.24): p.cyl(.05,.05,BAY,(sx*3.62,y0+BAY/2,z),rail_,rot=(90,0,0),bev=0,seg=7)
        p.box((1.1,BAY,.34),(sx*4.35,y0+BAY/2,-.2),conc,bev=0)
        for z in(.05,3.3):      # truss chords with flanges
            p.box((.1,BAY,.36),(sx*4.75,y0+BAY/2,z),steel,bev=0); p.box((.34,BAY,.05),(sx*4.75,y0+BAY/2,z+.18),steel,bev=0); p.box((.34,BAY,.05),(sx*4.75,y0+BAY/2,z-.18),steel,bev=0)
        for k in range(2):
            for d in(0,1):
                a=y0+k*5+d*2.5; b_=a+2.5; z0,z1=(.05,3.3) if d==0 else (3.3,.05); c=((a+b_)/2,(z0+z1)/2); ln=math.hypot(2.5,3.25); an=math.degrees(math.atan2(z1-z0,2.5))
                p.box((.22,ln,.05),(sx*4.75,c[0],c[1]+.09),steel,rot=(an,0,0),bev=0); p.box((.22,ln,.05),(sx*4.75,c[0],c[1]-.09),steel,rot=(an,0,0),bev=0); p.box((.06,ln,.18),(sx*4.75,c[0],c[1]),steel,rot=(an,0,0),bev=0)
            for y,z in((k*5,.12),(k*5+2.5,3.2)): p.box((.16,.85,.62),(sx*4.75,y0+y,z),steel,bev=0)
            for i in range(4): p.cyl(.03,.03,.18,(sx*4.75,y0+k*5+2.5-.3+.2*i,3.2),bolt,rot=(0,90,0),bev=0,seg=6)
    return p
def deck():
    """asphalt on the crowd's side, pale concrete slabs on the prize side"""
    mt=bpy.data.materials.new('deck'); mt.use_nodes=True; nt=mt.node_tree; N=nt.nodes; L=nt.links; p=[n for n in N if n.type=='BSDF_PRINCIPLED'][0]; p.inputs['Roughness'].default_value=.8
    g=N.new('ShaderNodeNewGeometry'); s=N.new('ShaderNodeSeparateXYZ'); L.new(g.outputs['Position'],s.inputs[0])
    # everything repeats after one bay: noise is read on a circle along y
    def mt_(op,a,b=0.,c=None):
        x=N.new('ShaderNodeMath'); x.operation=op
        for k,v in enumerate((a,b) if c is None else (a,b,c)):
            if hasattr(v,'node'): L.new(v,x.inputs[k])
            else: x.inputs[k].default_value=v
        return x.outputs[0]
    ang=mt_('MULTIPLY',s.outputs[1],2*math.pi/BAY); co=N.new('ShaderNodeCombineXYZ'); r_=BAY/(2*math.pi); L.new(mt_('MULTIPLY',mt_('COSINE',ang),r_),co.inputs[0]); L.new(mt_('MULTIPLY',mt_('SINE',ang),r_),co.inputs[1]); L.new(s.outputs[0],co.inputs[2])
    def nz(sc,det=5,ro=.55,st=(1,1,1)):
        t=N.new('ShaderNodeTexNoise'); t.inputs['Scale'].default_value=sc; t.inputs['Detail'].default_value=det; t.inputs['Roughness'].default_value=ro; mp=N.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value=st; L.new(co.outputs[0],mp.inputs[0]); L.new(mp.outputs[0],t.inputs['Vector']); return t.outputs[0]
    def ss(v,a,b): x=N.new('ShaderNodeMapRange'); x.interpolation_type='SMOOTHSTEP'; L.new(v,x.inputs[0]); x.inputs[1].default_value=a; x.inputs[2].default_value=b; return x.outputs[0]
    def mx(a,b,f):
        x=N.new('ShaderNodeMix'); x.data_type='RGBA'
        for k,v in((0,f),(6,a),(7,b)):
            if hasattr(v,'node'): L.new(v,x.inputs[k])
            else: x.inputs[k].default_value=v if k==0 else (*C(v),1)
        return x.outputs[2]
    W=.35 if A else 1.; asp=mx('#5a5f66' if A else '#55565a','#474b52' if A else '#3f4043',mt_('MULTIPLY',ss(nz(.5),.4,.65),.8)); asp=mx(asp,'#8a8b8c',mt_('MULTIPLY',ss(nz(26,2),.6,.75),.35*W)); asp=mx(asp,'#2b2b2e',mt_('MULTIPLY',ss(nz(1.6,6),.6,.68),.6*W))
    con=mx('#a5a8a8' if A else '#a3a099','#92979a' if A else '#8b877e',ss(nz(.7),.4,.62)); con=mx(con,'#6b675f',mt_('MULTIPLY',ss(nz(2.2,7,.65),.58,.72),.55*W)); con=mx(con,'#d0cdc4',mt_('MULTIPLY',ss(nz(30,2),.6,.72),.3*W))
    X=s.outputs[0]; right=mt_('GREATER_THAN',X,0.); c=mx(asp,con,right)
    # tyre darkening, cracks, joints
    for x0 in(-2.4,-1.1): c=mx(c,'#2d2e31',mt_('MULTIPLY',ss(mt_('ABSOLUTE',mt_('SUBTRACT',X,x0)),.34,.05),.3*W+.08))
    v=N.new('ShaderNodeTexVoronoi'); v.feature='DISTANCE_TO_EDGE'; v.inputs['Scale'].default_value=.55; wob=N.new('ShaderNodeVectorMath'); wob.operation='ADD'; nn=N.new('ShaderNodeTexNoise'); nn.inputs['Scale'].default_value=1.8; nn.inputs['Detail'].default_value=6; L.new(co.outputs[0],nn.inputs['Vector']); L.new(co.outputs[0],wob.inputs[0]); L.new(nn.outputs[1],wob.inputs[1]); L.new(wob.outputs[0],v.inputs['Vector'])
    c=mx(c,'#1c1b1b',mt_('MULTIPLY',mt_('MULTIPLY',ss(v.outputs[0],.016,.004),ss(nz(.45),.5,.6)),.85*W))
    yy=mt_('MODULO',mt_('ADD',s.outputs[1],100.),5.); c=mx(c,'#26241f',mt_('MULTIPLY',mt_('MULTIPLY',ss(mt_('ABSOLUTE',mt_('SUBTRACT',yy,2.5)),.045,.02),right),.8)); y2=mt_('MODULO',mt_('ADD',s.outputs[1],100.),BAY); c=mx(c,'#1d1c1b',mt_('MULTIPLY',ss(mt_('ABSOLUTE',mt_('SUBTRACT',y2,.6)),.1,.07),.85))
    wear=ss(nz(4.5,6,.7),.36 if A else .42,.48 if A else .56); worn=mt_('ADD',.0 if not A else .35,mt_('MULTIPLY',wear,1. if not A else .65))
    for x0,w,col in((-.13,.055,'#e8b52a'),(.13,.055,'#e8b52a'),(-3.12,.06,'#e6e6e0'),(3.12,.06,'#e6e6e0')): c=mx(c,col,mt_('MULTIPLY',ss(mt_('ABSOLUTE',mt_('SUBTRACT',X,x0)),w+.012,w-.012),worn))
    # one worn arrow per bay on the prize side
    ax=mt_('ABSOLUTE',mt_('SUBTRACT',X,1.72)); ay=mt_('SUBTRACT',y2,5.2); shaft=mt_('MULTIPLY',mt_('LESS_THAN',ax,.09),mt_('MULTIPLY',mt_('GREATER_THAN',ay,-1.3),mt_('LESS_THAN',ay,.35))); head=mt_('MULTIPLY',mt_('GREATER_THAN',ay,.3),mt_('LESS_THAN',mt_('ADD',ay,mt_('MULTIPLY',ax,2.3)),1.3)); c=mx(c,'#e6e6e0',mt_('MULTIPLY',mt_('MAXIMUM',shaft,head),mt_('MAXIMUM',worn,.5)))
    L.new(c,p.inputs['Base Color']); b=N.new('ShaderNodeBump'); b.inputs['Strength'].default_value=.25 if A else .5; b.inputs['Distance'].default_value=.02; L.new(nz(38,3),b.inputs['Height']); L.new(b.outputs[0],p.inputs['Normal']); q=P(); q.box((7.4,60,.1),(0,5,-.05),mt,bev=0); return q
def ortho(w,h,loc,W_,H_,f,spp):
    c=bpy.data.cameras.new('o'); c.type='ORTHO'; c.ortho_scale=max(w,h); o=bpy.data.objects.new('o',c); o.location=loc; s=bpy.context.scene; s.collection.objects.link(o); s.camera=o; render(f,W_,H_,spp,math.log2(EXPO),look='Standard')
if WHAT=='deck':
    deck().obj('deck')
    for k in range(-2,3): o=bay(k*BAY).obj('bay'); o.visible_camera=False
    ortho(7.2,10,(0,5,30),736,1024,f'{OUT}/deck.png',28); Image.open(f'{OUT}/deck.png').convert('RGB').save(f'{OUT}/deck.webp',quality=92)
if WHAT=='shadow':
    q=P(); q.box((20,20,.1),(0,0,-.05),mat('w','#ffffff',1,fog=False),bev=0); q.obj('f'); p=P(); [p.merge(v) for v in soldier()[0].values()]; o=p.obj('s'); o.visible_camera=False; ortho(1.9,1.9,(.45,.55,30),96,96,f'{OUT}/shadow.png',64)
    a=np.asarray(Image.open(f'{OUT}/shadow.png').convert('L')).astype(float); a=a/np.percentile(a,97); al=np.clip((1-a)*1.25,0,.8)*255; from PIL import ImageFilter; al=np.asarray(Image.fromarray(al.astype('uint8')).filter(ImageFilter.GaussianBlur(1.8))).astype(float); al[:3]=al[-3:]=0; al[:,:3]=al[:,-3:]=0; Image.fromarray(np.stack([al*0,al*0,al*0,al],-1).astype('uint8'),'RGBA').save(f'{OUT}/shadow.png')
if WHAT=='bay':
    deck().obj('deck')
    for k in(-2,-1,1,2): bay(k*BAY).obj('bay')
    o=bay(0).obj('main'); me=o.data; b=bmesh.new(); b.from_mesh(me); b.normal_update(); bad=[f for f in b.faces if f.normal.dot(CAMD)<-.2 or (f.normal.z<-.5)]; bmesh.ops.delete(b,geom=bad,context='FACES'); b.to_mesh(me); b.free()
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active=o; bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=1.15,island_margin=.003); bpy.ops.object.mode_set(mode='OBJECT')
    img=bpy.data.images.new('bay',1024,1024,float_buffer=True)
    for mt in me.materials: n=mt.node_tree.nodes.new('ShaderNodeTexImage'); n.image=img; mt.node_tree.nodes.active=n
    s=bpy.context.scene; s.render.engine='CYCLES'; s.cycles.samples=40; s.cycles.max_bounces=4; s.render.bake.margin=4; bpy.ops.object.bake(type='COMBINED')
    a=np.array(img.pixels[:],np.float32).reshape(1024,1024,4)[::-1,:,:3]*EXPO; a=np.clip(a,0,1); a=np.where(a<.0031308,a*12.92,1.055*a**(1/2.4)-.055); Image.fromarray((a*255).astype('uint8')).save(f'{OUT}/bay.webp',quality=93)
    me.calc_loop_triangles(); uv=me.uv_layers.active.data; V=[]; I=[]; mp={}
    for t in me.loop_triangles:
        tri=[]
        for li in t.loops:
            v=me.loops[li].vertex_index; u=uv[li].uv; k=(v,round(u.x,4),round(u.y,4))
            if k not in mp: mp[k]=len(V); co=me.vertices[v].co; V.append((co.x,co.z,-co.y,0,1,0,u.x,1-u.y,1,1,1,0))
            tri.append(mp[k])
        I+=[tri[0],tri[2],tri[1]]
    with open(f'{OUT}/bay.gmesh','wb') as f: f.write(b'GMSH'+struct.pack('<II',len(V),len(I))); f.write(np.array(V,np.float32).tobytes()); f.write(np.array(I,np.uint32).tobytes())
    print('bay verts',len(V),'tris',len(I)//3)
