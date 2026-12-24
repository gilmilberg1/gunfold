import bpy, bmesh, math, random, os
import numpy as np
from mathutils import Vector, Matrix, Euler, noise as mnoise
HERE=os.path.dirname(os.path.abspath(__file__))
FONT=None
FOG=dict(col=(.8,.5,.3),start=20,end=80,mx=.9,p=1.0)

def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
def hexc(h):
    h=h.lstrip('#'); c=[int(h[i:i+2],16)/255 for i in (0,2,4)]
    return tuple((x/12.92 if x<=.04045 else ((x+.055)/1.055)**2.4) for x in c)
def C(c): return hexc(c) if isinstance(c,str) else c
_m={}
def mat(name,col='#888888',rough=.5,metal=0,emit=0,ecol=None,sss=0,coat=0,trans=0,alpha=1,grad=0,gz=(0,1.2),gcol=None,
        var=0,hue=0,noise=None,bump=None,edge=0,sheen=0,front=None,ior=1.45,fog=True,world=False,crev=0):
    """front=(col,lo,hi) mixes a second colour on faces pointing to -Y (belly)."""
    m=bpy.data.materials.new(name); _m[name]=m
    m.use_nodes=True; nt=m.node_tree; N=nt.nodes; L=nt.links
    N.clear(); out=N.new('ShaderNodeOutputMaterial'); p=N.new('ShaderNodeBsdfPrincipled')
    col=C(col)
    def inp(k,v):
        if k in p.inputs: p.inputs[k].default_value=v
    inp('Roughness',rough); inp('Metallic',metal); inp('IOR',ior)
    if sss: inp('Subsurface Weight',sss); inp('Subsurface Radius',(1,.45,.3)); inp('Subsurface Scale',.12)
    if coat: inp('Coat Weight',coat); inp('Coat Roughness',.08)
    if trans: inp('Transmission Weight',trans)
    if sheen: inp('Sheen Weight',sheen)
    if alpha<1: inp('Alpha',alpha)
    if emit: inp('Emission Color',(*C(ecol or col),1)) if False else p.inputs['Emission Color'].__setattr__('default_value',(*(C(ecol) if ecol else col),1)); inp('Emission Strength',emit)
    rgb=N.new('ShaderNodeRGB'); rgb.outputs[0].default_value=(*col,1); cur=rgb.outputs[0]
    tc=N.new('ShaderNodeTexCoord'); geo=N.new('ShaderNodeNewGeometry')
    co=geo.outputs['Position'] if world else tc.outputs['Object']
    def mix(a,b,f,mode='MIX'):
        x=N.new('ShaderNodeMix'); x.data_type='RGBA'; x.blend_type=mode
        if hasattr(f,'node'): L.new(f,x.inputs[0])
        else: x.inputs[0].default_value=f
        for s,i in ((a,6),(b,7)):
            if hasattr(s,'node'): L.new(s,x.inputs[i])
            else: x.inputs[i].default_value=(*s,1)
        return x.outputs[2]
    def rng(v,a,b,c=0,d=1,smooth=True):
        x=N.new('ShaderNodeMapRange'); x.interpolation_type='SMOOTHSTEP' if smooth else 'LINEAR'
        L.new(v,x.inputs[0])
        for i,q in enumerate((a,b,c,d)): x.inputs[i+1].default_value=q
        return x.outputs[0]
    def math_(op,a,b=0):
        x=N.new('ShaderNodeMath'); x.operation=op
        for i,s in enumerate((a,b)):
            if hasattr(s,'node'): L.new(s,x.inputs[i])
            else: x.inputs[i].default_value=s
        return x.outputs[0]
    if front:
        s=N.new('ShaderNodeSeparateXYZ'); L.new(tc.outputs['Normal'],s.inputs[0])
        f=rng(math_('MULTIPLY',s.outputs[1],-1),front[1],front[2]); cur=mix(cur,C(front[0]),f)
    if noise:
        t=N.new('ShaderNodeTexNoise'); t.inputs['Scale'].default_value=noise[0]; t.inputs['Detail'].default_value=5
        L.new(co,t.inputs['Vector']); cur=mix(cur,C(noise[2]),math_('MULTIPLY',rng(t.outputs[0],.42,.62),noise[1]))
    if grad:
        s=N.new('ShaderNodeSeparateXYZ'); L.new(co,s.inputs[0])
        f=rng(s.outputs[2],gz[0],gz[1],grad,0); cur=mix(cur,C(gcol) if gcol else tuple(c*.15 for c in col),f)
    if edge:
        cur=mix(cur,tuple(min(1,c*1.0+.25*edge+.1*c) for c in col),math_('MULTIPLY',rng(geo.outputs['Pointiness'],.52,.6),edge))
    if crev:
        cur=mix(cur,tuple(c*.2 for c in col),math_('MULTIPLY',rng(geo.outputs['Pointiness'],.5,.42),crev))
    if var or hue:
        oi=N.new('ShaderNodeObjectInfo'); h=N.new('ShaderNodeHueSaturation'); L.new(cur,h.inputs['Color'])
        L.new(rng(oi.outputs['Random'],0,1,1-var,1+var,False),h.inputs['Value'])
        r2=math_('FRACT',math_('MULTIPLY',oi.outputs['Random'],7.13))
        L.new(rng(r2,0,1,.5-hue,.5+hue,False),h.inputs['Hue']); cur=h.outputs[0]
    L.new(cur,p.inputs['Base Color'])
    if bump:
        t=N.new('ShaderNodeTexNoise'); t.inputs['Scale'].default_value=bump[0]; t.inputs['Detail'].default_value=6
        L.new(co,t.inputs['Vector']); b=N.new('ShaderNodeBump'); b.inputs['Strength'].default_value=bump[1]; b.inputs['Distance'].default_value=bump[2] if len(bump)>2 else .05
        L.new(t.outputs[0],b.inputs['Height']); L.new(b.outputs[0],p.inputs['Normal'])
    sh=p.outputs[0]
    if fog and FOG:
        cd=N.new('ShaderNodeCameraData'); lp=N.new('ShaderNodeLightPath')
        f=rng(cd.outputs['View Z Depth'],FOG['start'],FOG['end'],0,1,False)
        f=math_('MULTIPLY',math_('POWER',f,FOG['p']),FOG['mx']); f=math_('MULTIPLY',f,lp.outputs['Is Camera Ray'])
        e=N.new('ShaderNodeEmission'); e.inputs[0].default_value=(*C(FOG['col']),1)
        ms=N.new('ShaderNodeMixShader'); L.new(f,ms.inputs[0]); L.new(sh,ms.inputs[1]); L.new(e.outputs[0],ms.inputs[2]); sh=ms.outputs[0]
    L.new(sh,out.inputs[0]); return m
def glow(name,col,s=5,fog=False,camera_only=False):
    m=bpy.data.materials.new(name); m.use_nodes=True; N=m.node_tree.nodes; N.clear()
    o=N.new('ShaderNodeOutputMaterial'); e=N.new('ShaderNodeEmission'); e.inputs[0].default_value=(*C(col),1); e.inputs[1].default_value=s
    m.node_tree.links.new(e.outputs[0],o.inputs[0]); return m
def soft(name,col,s=1,a=.5,power=2.0):
    """soft additive-looking puff: transparent at the rim"""
    m=bpy.data.materials.new(name); m.use_nodes=True; nt=m.node_tree; N=nt.nodes; L=nt.links; N.clear()
    o=N.new('ShaderNodeOutputMaterial'); e=N.new('ShaderNodeEmission'); e.inputs[0].default_value=(*C(col),1); e.inputs[1].default_value=s
    t=N.new('ShaderNodeBsdfTransparent'); lw=N.new('ShaderNodeLayerWeight'); lw.inputs[0].default_value=.5
    x=N.new('ShaderNodeMath'); x.operation='SUBTRACT'; x.inputs[0].default_value=1; L.new(lw.outputs['Facing'],x.inputs[1])
    y=N.new('ShaderNodeMath'); y.operation='POWER'; L.new(x.outputs[0],y.inputs[0]); y.inputs[1].default_value=power
    z=N.new('ShaderNodeMath'); z.operation='MULTIPLY'; L.new(y.outputs[0],z.inputs[0]); z.inputs[1].default_value=a
    ms=N.new('ShaderNodeMixShader'); L.new(z.outputs[0],ms.inputs[0]); L.new(t.outputs[0],ms.inputs[1]); L.new(e.outputs[0],ms.inputs[2]); L.new(ms.outputs[0],o.inputs[0]); return m

def M(loc=(0,0,0),rot=(0,0,0),sc=(1,1,1)):
    if not hasattr(sc,'__len__'): sc=(sc,)*3
    return Matrix.LocRotScale(Vector(loc),Euler([math.radians(a) for a in rot]),Vector(sc))

class P:
    """accumulates parts into one mesh"""
    def __init__(s): s.bm=bmesh.new(); s.mats=[]; s.X=Matrix.Identity(4)
    def _add(s,bm,m,mx,smooth=True):
        if m not in s.mats: s.mats.append(m)
        i=s.mats.index(m); mx=s.X@mx; flip=mx.determinant()<0; vs=[s.bm.verts.new(mx@v.co) for v in bm.verts]
        bm.verts.index_update()
        for f in bm.faces:
            q=[vs[v.index] for v in f.verts]
            if flip: q.reverse()
            try: nf=s.bm.faces.new(q)
            except ValueError: continue
            nf.material_index=i; nf.smooth=smooth
        bm.free(); return s
    def sph(s,r,loc,m,rot=(0,0,0),seg=24):
        b=bmesh.new(); bmesh.ops.create_uvsphere(b,u_segments=seg,v_segments=max(6,seg*2//3),radius=1)
        return s._add(b,m,M(loc,rot,r))
    def dome(s,r,loc,m,rot=(0,0,0),seg=28,cut=0,thick=.06):
        b=bmesh.new(); bmesh.ops.create_uvsphere(b,u_segments=seg,v_segments=20,radius=1)
        bmesh.ops.bisect_plane(b,geom=b.verts[:]+b.edges[:]+b.faces[:],plane_co=(0,0,cut),plane_no=(0,0,1),clear_inner=True)
        e=[x for x in b.edges if x.is_boundary]
        r1=bmesh.ops.extrude_edge_only(b,edges=e)['geom']; vs=[v for v in r1 if isinstance(v,bmesh.types.BMVert)]
        for v in vs: v.co.x*=1-thick; v.co.y*=1-thick
        e=[x for x in r1 if isinstance(x,bmesh.types.BMEdge)]; bmesh.ops.holes_fill(b,edges=[x for x in b.edges if x.is_boundary])
        return s._add(b,m,M(loc,rot,r))
    def box(s,size,loc,m,rot=(0,0,0),bev=.05,seg=3,taper=(1,1),shift=(0,0)):
        b=bmesh.new(); bmesh.ops.create_cube(b,size=1)
        for v in b.verts:
            t=v.co.z>0
            v.co=Vector((v.co.x*size[0]*(taper[0] if t else 1)+(shift[0] if t else 0),v.co.y*size[1]*(taper[1] if t else 1)+(shift[1] if t else 0),v.co.z*size[2]))
        if bev: bmesh.ops.bevel(b,geom=b.edges[:],offset=min(bev,min(size)*.49),segments=seg,profile=.5,affect='EDGES',clamp_overlap=True)
        return s._add(b,m,M(loc,rot),smooth=seg>1)
    def cyl(s,r1,r2,h,loc,m,rot=(0,0,0),bev=.02,seg=24,bs=2):
        b=bmesh.new(); bmesh.ops.create_cone(b,cap_ends=True,segments=seg,radius1=r1,radius2=max(r2,.0005),depth=h)
        if bev: bmesh.ops.bevel(b,geom=[e for e in b.edges if any(len(f.verts)>4 for f in e.link_faces)],offset=min(bev,h*.45),segments=bs,profile=.5,affect='EDGES',clamp_overlap=True)
        return s._add(b,m,M(loc,rot))
    def tor(s,R,r,loc,m,rot=(0,0,0),sc=1,n=36,k=12,arc=360):
        b=bmesh.new(); rings=[]; cl=arc>=360
        for i in range(n+(0 if cl else 1)):
            a=math.radians(arc)*i/n
            rings.append([b.verts.new(((R+r*math.cos(t))*math.cos(a),(R+r*math.cos(t))*math.sin(a),r*math.sin(t))) for t in [2*math.pi*j/k for j in range(k)]])
        for i in range(n):
            A=rings[i]; B=rings[(i+1)%len(rings)]
            for j in range(k): b.faces.new((A[j],B[j],B[(j+1)%k],A[(j+1)%k]))
        if not cl: b.faces.new(rings[0][::-1]) ; b.faces.new(rings[-1])
        bmesh.ops.recalc_face_normals(b,faces=b.faces[:])
        return s._add(b,m,M(loc,rot,sc))
    def tube(s,pts,rad,m,k=14,sub=5,flat=1.0,cap=True):
        """smooth swept tube through pts; rad scalar or list; flat squashes local z"""
        pts=[Vector(p) for p in pts]; n=len(pts); rad=[rad]*n if not hasattr(rad,'__len__') else list(rad)
        Q=[];Rr=[]
        for i in range(n-1):
            p0=pts[max(i-1,0)];p1=pts[i];p2=pts[i+1];p3=pts[min(i+2,n-1)]
            for j in range(sub):
                t=j/sub; Q.append(.5*((2*p1)+(-p0+p2)*t+(2*p0-5*p1+4*p2-p3)*t*t+(-p0+3*p1-3*p2+p3)*t**3)); Rr.append(rad[i]*(1-t)+rad[i+1]*t)
        Q.append(pts[-1]);Rr.append(rad[-1])
        if cap: # rounded ends
            d=(Q[0]-Q[1]).normalized(); r=Rr[0]; Q=[Q[0]+d*r*.95,Q[0]+d*r*.75,Q[0]+d*r*.4]+Q; Rr=[r*.25,r*.65,r*.92]+Rr
            d=(Q[-1]-Q[-2]).normalized(); r=Rr[-1]; e=Q[-1]; Q+= [e+d*r*.4,e+d*r*.75,e+d*r*.95]; Rr+=[r*.92,r*.65,r*.25]
        b=bmesh.new(); rings=[]; up=None
        for i,q in enumerate(Q):
            d=(Q[min(i+1,len(Q)-1)]-Q[max(i-1,0)]).normalized()
            if up is None: up=Vector((0,0,1)) if abs(d.z)<.9 else Vector((0,1,0))
            x=d.cross(up).normalized(); up=x.cross(d).normalized()
            rings.append([b.verts.new(q+x*math.cos(a)*Rr[i]+up*math.sin(a)*Rr[i]*flat) for a in [2*math.pi*j/k for j in range(k)]])
        for A,B in zip(rings,rings[1:]):
            for j in range(k): b.faces.new((A[j],A[(j+1)%k],B[(j+1)%k],B[j]))
        b.faces.new(rings[0][::-1]); b.faces.new(rings[-1]); bmesh.ops.recalc_face_normals(b,faces=b.faces[:])
        return s._add(b,m,Matrix.Identity(4))
    def poly(s,pts2,h,loc,m,rot=(0,0,0),bev=.02,seg=2):
        b=bmesh.new(); f=b.faces.new([b.verts.new((x,y,-h/2)) for x,y in pts2])
        r=bmesh.ops.extrude_face_region(b,geom=[f]); 
        for v in r['geom']:
            if isinstance(v,bmesh.types.BMVert): v.co.z+=h
        bmesh.ops.recalc_face_normals(b,faces=b.faces[:])
        if bev: bmesh.ops.bevel(b,geom=b.edges[:],offset=bev,segments=seg,profile=.5,affect='EDGES',clamp_overlap=True)
        return s._add(b,m,M(loc,rot),smooth=False)
    def text(s,t,size,ext,loc,m,rot=(90,0,0),bev=.02,font='Rubik',sx=1):
        cu=bpy.data.curves.new('t','FONT'); cu.body=t; cu.size=size; cu.extrude=ext; cu.bevel_depth=bev; cu.bevel_resolution=3; cu.align_x='CENTER'; cu.align_y='CENTER'
        cu.font=bpy.data.fonts.load(f'{HERE}/fonts/{font}.ttf',check_existing=True); o=bpy.data.objects.new('t',cu); bpy.context.scene.collection.objects.link(o)
        dg=bpy.context.evaluated_depsgraph_get(); me=bpy.data.meshes.new_from_object(o.evaluated_get(dg)); b=bmesh.new(); b.from_mesh(me)
        bpy.data.objects.remove(o); return s._add(b,m,M(loc,rot,(sx,1,1)),smooth=False)
    def merge(s,other,mx=Matrix.Identity(4)):
        other.bm.verts.index_update(); idx=[]
        for m in other.mats:
            if m not in s.mats: s.mats.append(m)
            idx.append(s.mats.index(m))
        vs=[s.bm.verts.new(mx@v.co) for v in other.bm.verts]; fl=mx.determinant()<0
        for f in other.bm.faces:
            q=[vs[v.index] for v in f.verts]
            if fl:q.reverse()
            nf=s.bm.faces.new(q); nf.material_index=idx[f.material_index]; nf.smooth=f.smooth
        return s
    def mesh(s,name='m'):
        me=bpy.data.meshes.new(name); s.bm.to_mesh(me)
        for m in s.mats: me.materials.append(m)
        return me
    def obj(s,name='o',loc=(0,0,0),rot=(0,0,0),sc=1): return put(s.mesh(name),loc,rot,sc)
def blob(parts,m,voxel=.04,smooth=8,disp=None):
    """melts the parts of a P into one organic skin; returns a P"""
    o=parts.obj('tmp'); r=o.modifiers.new('r','REMESH'); r.mode='VOXEL'; r.voxel_size=voxel; r.use_smooth_shade=True
    sm=o.modifiers.new('s','SMOOTH'); sm.factor=.5; sm.iterations=smooth
    dg=bpy.context.evaluated_depsgraph_get(); me=bpy.data.meshes.new_from_object(o.evaluated_get(dg)); q=P(); b=bmesh.new(); b.from_mesh(me)
    if disp:
        b.normal_update()
        for v in b.verts: v.co+=v.normal*disp[1]*(mnoise.noise(v.co*disp[0]))
    bpy.data.objects.remove(o); q._add(b,m,Matrix.Identity(4)); return q
def fur(src,n,L,W,m,rnd,grav=.6,curl=.3,mask=None,dst=None,k=4,lean=None):
    """scatter tapered, bent mesh tufts over P src"""
    dst=dst or P(); src.bm.normal_update(); fs=src.bm.faces; fs.ensure_lookup_table(); ar=np.array([f.calc_area() for f in fs]); 
    pick=rnd.choices(range(len(fs)),weights=ar.tolist(),k=n); b=bmesh.new()
    for i in pick:
        f=fs[i]; vs=f.verts; w=[rnd.random() for _ in vs]; t=sum(w); q=sum((v.co*x/t for v,x in zip(vs,w)),Vector()); no=f.normal
        if mask and not mask(q,no): continue
        l=L*rnd.uniform(.65,1.25); d=(no+Vector((rnd.uniform(-curl,curl),rnd.uniform(-curl,curl),rnd.uniform(-curl,curl)))).normalized()
        g=Vector(lean) if lean else Vector((0,0,-1)); x=d.cross(Vector((.3,.2,1))).normalized(); y=d.cross(x)
        prev=None; P_=[(-.12,.75),(.25,1),(.62,.62),(1,.04)]
        for tt,ww in P_:
            c=q+d*l*tt+g*grav*l*max(tt,0)**2; ring=[b.verts.new(c+(x*math.cos(a)+y*math.sin(a)*.7)*W*ww) for a in [2*math.pi*j/k for j in range(k)]]
            if prev:
                for j in range(k): b.faces.new((prev[j],prev[(j+1)%k],ring[(j+1)%k],ring[j]))
            prev=ring
        b.faces.new(prev)
    bmesh.ops.recalc_face_normals(b,faces=b.faces[:]); return dst._add(b,m,Matrix.Identity(4))
def rock(r,seed,m,sq=(1,1,1),cuts=9,bev=.06,rough=.1):
    """chunky faceted boulder"""
    rnd=random.Random(seed); b=bmesh.new(); bmesh.ops.create_icosphere(b,subdivisions=3,radius=1)
    for _ in range(cuts):
        n=Vector((rnd.gauss(0,1),rnd.gauss(0,1),rnd.gauss(0,1))).normalized(); d=rnd.uniform(.6,.85)
        for v in b.verts:
            k=v.co.dot(n)-d
            if k>0: v.co-=n*k
    for v in b.verts: v.co+=v.co.normalized()*mnoise.noise(v.co*2.2+Vector((seed,0,0)))*rough; v.co=Vector((v.co.x*r*sq[0],v.co.y*r*sq[1],v.co.z*r*sq[2]))
    q=P(); q._add(b,m,Matrix.Identity(4),smooth=True); return q
def put(me,loc=(0,0,0),rot=(0,0,0),sc=1):
    o=bpy.data.objects.new(me.name,me); o.matrix_world=M(loc,rot,sc); bpy.context.scene.collection.objects.link(o); return o
def grid(x0,x1,y0,y1,nx,ny,h,m,smooth=True,name='ground'):
    b=bmesh.new(); V=[[b.verts.new((x0+(x1-x0)*i/nx,y0+(y1-y0)*j/ny,0)) for i in range(nx+1)] for j in range(ny+1)]
    for r in V:
        for v in r: v.co.z=h(v.co.x,v.co.y)
    for j in range(ny):
        for i in range(nx): b.faces.new((V[j][i],V[j][i+1],V[j+1][i+1],V[j+1][i]))
    q=P(); q._add(b,m,Matrix.Identity(4),smooth); return q.obj(name)
def fbm(x,y,s=1,o=4,z=0): return mnoise.fractal(Vector((x*s,y*s,z)),1.0,2.0,o)
def sun(rot,strength,col,ang=1.5):
    l=bpy.data.lights.new('sun','SUN'); l.energy=strength; l.color=C(col); l.angle=math.radians(ang); o=bpy.data.objects.new('sun',l); o.rotation_euler=[math.radians(a) for a in rot]; bpy.context.scene.collection.objects.link(o); return o
def area(loc,target,size,power,col):
    l=bpy.data.lights.new('a','AREA'); l.energy=power; l.color=C(col); l.size=size; o=bpy.data.objects.new('a',l); o.location=loc; o.rotation_euler=(Vector(target)-Vector(loc)).to_track_quat('-Z','Y').to_euler(); bpy.context.scene.collection.objects.link(o); o.visible_camera=False; return o
def point(loc,power,col,r=.2):
    l=bpy.data.lights.new('p','POINT'); l.energy=power; l.color=C(col); l.shadow_soft_size=r; o=bpy.data.objects.new('p',l); o.location=loc; bpy.context.scene.collection.objects.link(o); return o
def sky(stops,strength=1,light=None,lstr=1):
    """vertical gradient seen by the camera; optional different (light col) ambience for lighting"""
    w=bpy.data.worlds.new('w'); bpy.context.scene.world=w; w.use_nodes=True; nt=w.node_tree; N=nt.nodes; L=nt.links; N.clear()
    o=N.new('ShaderNodeOutputWorld'); tc=N.new('ShaderNodeTexCoord'); s=N.new('ShaderNodeSeparateXYZ'); L.new(tc.outputs['Generated'],s.inputs[0])
    def ramp(st):
        r=N.new('ShaderNodeValToRGB'); mr=N.new('ShaderNodeMapRange'); mr.inputs[1].default_value=-1; mr.inputs[2].default_value=1; L.new(s.outputs[2],mr.inputs[0]); L.new(mr.outputs[0],r.inputs[0])
        e=r.color_ramp.elements
        while len(e)>1: e.remove(e[0])
        for i,(z,c) in enumerate(st):
            x=e[0] if i==0 else e.new((z+1)/2); x.position=(z+1)/2; x.color=(*C(c),1)
        return r.outputs[0]
    b=N.new('ShaderNodeBackground'); L.new(ramp(stops),b.inputs[0]); b.inputs[1].default_value=strength
    if light:
        b2=N.new('ShaderNodeBackground'); L.new(ramp(light),b2.inputs[0]); b2.inputs[1].default_value=lstr
        lp=N.new('ShaderNodeLightPath'); mx=N.new('ShaderNodeMixShader'); L.new(lp.outputs['Is Camera Ray'],mx.inputs[0]); L.new(b2.outputs[0],mx.inputs[1]); L.new(b.outputs[0],mx.inputs[2]); L.new(mx.outputs[0],o.inputs[0])
    else: L.new(b.outputs[0],o.inputs[0])
def cam(loc,target,fov,portrait=True,dof=None):
    c=bpy.data.cameras.new('c'); c.sensor_fit='VERTICAL'; c.angle=math.radians(fov); c.clip_end=2000; o=bpy.data.objects.new('c',c); o.location=loc
    o.rotation_euler=(Vector(target)-Vector(loc)).to_track_quat('-Z','Y').to_euler(); bpy.context.scene.collection.objects.link(o); bpy.context.scene.camera=o
    if dof: c.dof.use_dof=True; c.dof.focus_distance=dof[0]; c.dof.aperture_fstop=dof[1]
    return o
def render(path,w,h,spp,exposure=0,look='Khronos PBR Neutral',sat=None):
    s=bpy.context.scene; s.render.engine='CYCLES'; s.cycles.device='CPU'; s.cycles.samples=spp; s.cycles.use_adaptive_sampling=True; s.cycles.adaptive_threshold=.04
    s.cycles.use_denoising=True; s.cycles.max_bounces=6; s.cycles.transparent_max_bounces=16; s.cycles.sample_clamp_indirect=4; s.cycles.caustics_reflective=False; s.cycles.caustics_refractive=False
    if os.environ.get('LIVE'): s.cycles.max_bounces=1; s.cycles.diffuse_bounces=0; s.cycles.glossy_bounces=1
    s.render.resolution_x=w; s.render.resolution_y=h; s.render.resolution_percentage=100; s.view_settings.view_transform=look; s.view_settings.exposure=exposure
    s.render.use_persistent_data=True; s.render.image_settings.file_format='PNG'; s.render.image_settings.color_depth='16'; s.render.filepath=path
    import time; t=time.time(); bpy.ops.render.render(write_still=True) if not os.environ.get('NOR') else None; print('RENDER',path,round(time.time()-t),'s',flush=True)
def crowd(rnd,x,y0,y1,step,dens=lambda x,y:1):
    pts=[]; y=y0
    while y<y1:
        xx=-x+rnd.uniform(0,step)
        while xx<x:
            if rnd.random()<dens(xx,y): pts.append((xx+rnd.uniform(-.25,.25)*step,y+rnd.uniform(-.35,.35)*step))
            xx+=step*rnd.uniform(.85,1.2)
        y+=step*.95
    return pts
