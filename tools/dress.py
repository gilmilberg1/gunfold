"""Clothes for human.py bodies: cut from the body's own smooth outer layer, made a little too big, and left to crumple in a cloth simulation."""
from grit import *
import human as H
from mathutils.kdtree import KDTree
def mesh_obj(V,F,name='o',m_=None,smooth=True):
    used=sorted({i for f in F for i in f}); ix={v:i for i,v in enumerate(used)}; me=bpy.data.meshes.new(name); me.from_pydata([tuple(map(float,V[i])) for i in used],[],[[ix[i] for i in f] for f in F]); me.update()
    if m_: me.materials.append(m_)
    if smooth: me.polygons.foreach_set('use_smooth',[True]*len(me.polygons))
    o=bpy.data.objects.new(name,me); bpy.context.collection.objects.link(o); return o,used
def evaluated(o):
    me=bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); V=np.empty(len(me.vertices)*3); me.vertices.foreach_get('co',V); return me,V.reshape(-1,3)
class Wearer:
    """a posed body that clothes are fitted to"""
    def __init__(s,h):
        s.h=h; n=18002; s.R=h.V[:n]; s.P=h.skin(h.V,h.W); t=KDTree(n)
        for i in range(n): t.insert(s.P[i],i)
        t.balance(); s.kd=t; s.solid,_=mesh_obj(s.P,H.FACES['body'],'solid'); s.solid.hide_render=True; s.solid.modifiers.new('c','COLLISION'); s.solid.collision.thickness_outer=.004; s.solid.collision.cloth_friction=12
    def weights(s,pts,k=5):
        W=np.zeros((len(pts),len(H.BONES)))
        for i,p in enumerate(pts):
            for _,j,d in s.kd.find_n(Vector(p),k): W[i]+=s.h.W[j]/(d*d+1e-6)
        return W/W.sum(1,keepdims=True)
    def garment(s,name,keep,pinned,m_,loose=.012,grow=.1,sub=2,frames=22,stiff=8,extra=None,seed=0):
        """keep(rest point) chooses the cloth; pinned(rest point) holds it (0..1)"""
        F=[f for f in H.FACES['helper-tights'] if all(keep(s.h.V[i]) for i in f)]; o,used=mesh_obj(s.P,F,name,m_); me=o.data
        g=o.vertex_groups.new(name='pin')
        for i,v in enumerate(used): g.add([i],float(pinned(s.h.V[v])),'REPLACE')
        no=np.array([v.normal for v in me.vertices]); rnd=np.random.RandomState(seed)
        for i,v in enumerate(me.vertices): q=s.h.V[used[i]]; v.co=Vector(s.P[used[i]]+no[i]*((loose(q) if callable(loose) else loose)+.0015*rnd.randn()))
        x=o.modifiers.new('s','SUBSURF'); x.levels=x.render_levels=sub; bpy.context.view_layer.objects.active=o; bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.ops.object.modifier_apply(modifier='s')
        c=o.modifiers.new('cl','CLOTH'); q=c.settings; q.quality=6; q.mass=.25; q.tension_stiffness=q.compression_stiffness=stiff; q.shear_stiffness=stiff*.6; q.bending_stiffness=.25; q.vertex_group_mass='pin'; q.shrink_min=-grow; q.air_damping=2.5; q.effector_weights.gravity=.6
        c.collision_settings.collision_quality=3; c.collision_settings.distance_min=.004; c.collision_settings.use_self_collision=False; c.point_cache.frame_end=frames
        sc=bpy.context.scene; sc.frame_start=1; sc.frame_end=frames
        for f in range(1,frames+1): sc.frame_set(f)
        me2,V=evaluated(o); bpy.data.objects.remove(o); sc.frame_set(1); me2.polygons.foreach_set('use_smooth',[True]*len(me2.polygons)); o=bpy.data.objects.new(name,me2); bpy.context.collection.objects.link(o)
        if extra: extra(o)
        return o

# --- materials that hold up close: a pattern, a weave, dust from the ground up, wear on the edges
def stuff(name,cols,rough=.85,scale=6,weave=420,wb=.35,dust='#8a7d66',dz=.0,edge=0,ecol='#b9b4a8',metal=0,coat=0,bump2=None,stain=.35):
    """cols: base colour and up to three camouflage colours"""
    m=bpy.data.materials.new(name); m.use_nodes=True; nt=m.node_tree; N=nt.nodes; L=nt.links; N.clear(); out=N.new('ShaderNodeOutputMaterial'); p=N.new('ShaderNodeBsdfPrincipled'); L.new(p.outputs[0],out.inputs[0]); tc=N.new('ShaderNodeTexCoord').outputs['Object']; geo=N.new('ShaderNodeNewGeometry')
    def noise(sc,det=3,off=0,st=None):
        x=N.new('ShaderNodeTexNoise'); x.inputs['Scale'].default_value=sc; x.inputs['Detail'].default_value=det; mp=N.new('ShaderNodeMapping'); mp.inputs['Location'].default_value=(off,off*1.7,off*.6); mp.inputs['Scale'].default_value=st or (1,1,1); L.new(tc,mp.inputs[0]); L.new(mp.outputs[0],x.inputs['Vector']); return x.outputs[0]
    def ramp(v,a,b,c=0,d=1):
        x=N.new('ShaderNodeMapRange'); L.new(v,x.inputs[0]); [x.inputs[i+1].__setattr__('default_value',q) for i,q in enumerate((a,b,c,d))]; return x.outputs[0]
    def mix(a,b,f,mode='MIX'):
        x=N.new('ShaderNodeMix'); x.data_type='RGBA'; x.blend_type=mode; (L.new(f,x.inputs[0]) if hasattr(f,'node') else x.inputs[0].__setattr__('default_value',f))
        for s_,i in((a,6),(b,7)): (L.new(s_,x.inputs[i]) if hasattr(s_,'node') else x.inputs[i].__setattr__('default_value',(*C(s_),1)))
        return x.outputs[2]
    def mul(a,b):
        x=N.new('ShaderNodeMath'); x.operation='MULTIPLY'; [(L.new(q,x.inputs[i]) if hasattr(q,'node') else x.inputs[i].__setattr__('default_value',q)) for i,q in enumerate((a,b))]; return x.outputs[0]
    cur=mix(cols[0],cols[0],0)
    for i,c in enumerate(cols[1:]): cur=mix(cur,c,ramp(noise(scale*(1+.35*i),4,7.3*(i+1),(1,1,1.5)),.53+.02*i,.55+.02*i))
    cur=mix(cur,'#1b1712',mul(ramp(noise(3.1,6,31),.5,.72),stain))                       # sweat and grime
    if dz: z=N.new('ShaderNodeSeparateXYZ'); L.new(geo.outputs['Position'],z.inputs[0]); cur=mix(cur,dust,mul(ramp(z.outputs[2],dz,0.02,0,.85),ramp(noise(9,5,12),.3,.6)))
    if edge: cur=mix(cur,ecol,mul(ramp(geo.outputs['Pointiness'],.515,.56),mul(ramp(noise(26,4,3),.4,.6),edge)))
    cur=mix(cur,'#000000',ramp(geo.outputs['Pointiness'],.49,.42,0,.55)); L.new(cur,p.inputs['Base Color'])
    p.inputs['Roughness'].default_value=rough; p.inputs['Metallic'].default_value=metal; p.inputs['Coat Weight'].default_value=coat
    b=N.new('ShaderNodeBump'); b.inputs['Strength'].default_value=wb; b.inputs['Distance'].default_value=.002; L.new(noise(weave,2),b.inputs['Height']); last=b
    if bump2: b2=N.new('ShaderNodeBump'); b2.inputs['Strength'].default_value=bump2[1]; b2.inputs['Distance'].default_value=bump2[2]; L.new(noise(bump2[0],4,5),b2.inputs['Height']); L.new(b.outputs[0],b2.inputs['Normal']); last=b2
    L.new(last.outputs[0],p.inputs['Normal']); return m
def split_skin(w,m_,neck,keep=lambda p:True,sub=1,finish=None):
    """the head on its own, so that faces keep their detail; both pieces reach past the join"""
    out=[]
    for nm,ok in(('face',lambda p:p[2]>neck-.05 and abs(p[0])<.16),('skin',lambda p:(p[2]<neck+.03 or abs(p[0])>.16) and keep(p))):
        F=[f for f in H.FACES['body'] if all(ok(w.h.V[i]) for i in f)]; o,_=mesh_obj(w.P,F,nm,m_); x=o.modifiers.new('s','SUBSURF'); x.levels=x.render_levels=sub
        if finish: finish(o)
        out.append(o)
    return out
def skinmat(name,c,dark,beard=None):
    """living skin: redder where blood is near, pores, stubble"""
    return stuff(name,[c],.48,weave=260,wb=.25,stain=.0,bump2=(38,.35,.003)) if not beard else stuff(name,[c],.5,weave=260,wb=.25,stain=0)
class Kit(P):
    """hard pieces belonging to one bone, placed where the posed body is"""
    def __init__(s,bone): P.__init__(s); s.bone=bone
def shell(w,name,keep,m_,off,thick=.012,sub=1,src='helper-tights',smooth=0,hard=None):
    """a stiff layer that follows the body: vests, helmets, boots"""
    F=[f for f in H.FACES[src] if all(keep(w.h.V[i]) for i in f)]; o,used=mesh_obj(w.P,F,name,m_); me=o.data; no=np.array([v.normal for v in me.vertices])
    for i,v in enumerate(me.vertices): v.co=Vector(w.P[used[i]]+no[i]*(off(w.h.V[used[i]]) if callable(off) else off))
    if smooth: x=o.modifiers.new('sm','SMOOTH'); x.factor=.5; x.iterations=smooth
    x=o.modifiers.new('so','SOLIDIFY'); x.thickness=thick; x.offset=1
    if sub: x=o.modifiers.new('s','SUBSURF'); x.levels=x.render_levels=sub
    me2,_=evaluated(o); bpy.data.objects.remove(o); me2.polygons.foreach_set('use_smooth',[True]*len(me2.polygons)); o=bpy.data.objects.new(name,me2); bpy.context.collection.objects.link(o); return o
