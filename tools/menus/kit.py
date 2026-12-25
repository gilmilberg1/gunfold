"""Menu pieces as real things: plates, bolts, lamps and letters modelled in the picture's own pixels and lit like the bridge.
x to the right and y down, in pixels of a 720 x 1600 screen; z is how far a thing stands out of the screen."""
import bpy,math,random
import os; F=os.path.join(os.path.dirname(os.path.abspath(__file__)),'fonts','')
def X(x): return x/100-3.6
def Y(y): return 8-y/100
class Kit:
    def __init__(s,key=(1,.72,.45),fill=(.35,.55,.8),strength=1.0):
        bpy.ops.wm.read_factory_settings(use_empty=True); s.sc=bpy.context.scene; s.mats={}; s.fonts={}; s.r=random.Random(4)
        c=bpy.data.cameras.new('c'); c.type='ORTHO'; c.ortho_scale=16; o=bpy.data.objects.new('c',c); s.sc.collection.objects.link(o); o.location=(0,0,20); s.sc.camera=o
        def area(p,size,e,col,to=(0,0,0)):
            l=bpy.data.lights.new('l','AREA'); l.size=size; l.energy=e*strength; l.color=col; q=bpy.data.objects.new('l',l); s.sc.collection.objects.link(q); q.location=p
            from mathutils import Vector; q.rotation_euler=(Vector(to)-Vector(p)).to_track_quat('-Z','Y').to_euler()
        area((-7,11,9),5,1500,key,(0,1,0)); area((8,-3,7),6,520,fill,(0,-1,0)); area((0,-12,6),5,380,key,(0,-4,0)); area((0,0,18),14,420,(1,.95,.9))
        w=bpy.data.worlds.new('w'); s.sc.world=w; w.use_nodes=True; n=w.node_tree; tc=n.nodes.new('ShaderNodeTexCoord'); sp=n.nodes.new('ShaderNodeSeparateXYZ'); ra=n.nodes.new('ShaderNodeValToRGB'); n.links.new(tc.outputs['Generated'],sp.inputs[0]); n.links.new(sp.outputs['Y'],ra.inputs[0])
        e=ra.color_ramp.elements; e[0].position=.0; e[0].color=(.02,.02,.025,1); e[1].position=1; e[1].color=(.10,.13,.17,1); a=e.new(.45); a.color=(.05,.045,.04,1); a=e.new(.62); a.color=(.95,.55,.25,1); a=e.new(.72); a.color=(.28,.24,.25,1)
        n.links.new(ra.outputs[0],n.nodes['Background'].inputs[0]); n.nodes['Background'].inputs[1].default_value=.75*strength
    # ---- what things are made of
    def metal(s,name,base,wear=(.55,.53,.50),rough=.42,metal=1.,worn=.5,grime=.7,rust=0.,scale=1.,stripes=None):
        if name in s.mats: return s.mats[name]
        m=bpy.data.materials.new(name); m.use_nodes=True; n=m.node_tree; N=n.nodes; L=n.links; b=N['Principled BSDF']
        def nd(t,**k):
            q=N.new(t)
            for a,v in k.items(): setattr(q,a,v)
            return q
        def mth(op,a,c=None,cl=False):
            q=nd('ShaderNodeMath',operation=op,use_clamp=cl)
            for i,v in enumerate((a,c)):
                if v is None: continue
                if isinstance(v,(int,float)): q.inputs[i].default_value=v
                else: L.new(v,q.inputs[i])
            return q.outputs[0]
        def rng(v,a,c,d=0,e=1): q=nd('ShaderNodeMapRange'); L.new(v,q.inputs[0]); q.inputs[1].default_value=a; q.inputs[2].default_value=c; q.inputs[3].default_value=d; q.inputs[4].default_value=e; return q.outputs[0]
        def mix(f,a,c):
            q=nd('ShaderNodeMix',data_type='RGBA'); 
            if isinstance(f,(int,float)): q.inputs[0].default_value=f
            else: L.new(f,q.inputs[0])
            for i,v in((6,a),(7,c)):
                if isinstance(v,tuple): q.inputs[i].default_value=(*v,1)
                else: L.new(v,q.inputs[i])
            return q.outputs[2]
        g=nd('ShaderNodeNewGeometry'); pos=g.outputs['Position']
        def noise(sc,det=6,st=(1,1,1),ro=.6):
            mp=nd('ShaderNodeMapping'); L.new(pos,mp.inputs[0]); mp.inputs['Scale'].default_value=st; q=nd('ShaderNodeTexNoise'); L.new(mp.outputs[0],q.inputs['Vector']); q.inputs['Scale'].default_value=sc*scale; q.inputs['Detail'].default_value=det; q.inputs['Roughness'].default_value=ro; return q.outputs[0]
        big=noise(1.1); mid=noise(5,8); fine=noise(38,4); scr=noise(6,5,(1,14,1),.7); scr2=noise(5,5,(9,1.4,1),.7)
        col=mix(rng(big,.35,.65),tuple(v*.78 for v in base),tuple(min(1,v*1.2) for v in base))
        if stripes:
            sp=nd('ShaderNodeSeparateXYZ'); L.new(pos,sp.inputs[0]); q=mth('FRACT',mth('MULTIPLY',mth('ADD',sp.outputs[0],sp.outputs[1]),stripes[1])); col=mix(rng(q,.49,.51),col,stripes[0])
        be=nd('ShaderNodeBevel',samples=6); be.inputs[0].default_value=.045; dp=nd('ShaderNodeVectorMath',operation='DOT_PRODUCT'); L.new(be.outputs[0],dp.inputs[0]); L.new(g.outputs['Normal'],dp.inputs[1]); edge=rng(dp.outputs['Value'],.995,.90)
        chip=rng(mth('ADD',mth('MULTIPLY',edge,.42*worn+.12),mth('MULTIPLY',mid,1.)),.66,.74); scm=mth('MULTIPLY',rng(scr,.66,.72),rng(big,.45,.6)); scm=mth('MAXIMUM',scm,mth('MULTIPLY',rng(scr2,.68,.73),rng(mid,.5,.62)))
        bare=mth('MAXIMUM',chip,mth('MULTIPLY',scm,.75*worn),True)
        if rust>0: ru=mth('MULTIPLY',rng(mth('ADD',mid,mth('MULTIPLY',big,.5)),.80-.12*rust,.90-.10*rust),rust,True); 
        ao=nd('ShaderNodeAmbientOcclusion',samples=6); ao.inputs['Distance'].default_value=.35; dirt=mth('MULTIPLY',rng(ao.outputs['AO'],.92,.45),grime,True)
        wearc=mix(rng(fine,.3,.7),tuple(v*.75 for v in wear),wear); col=mix(bare,col,wearc)
        if rust>0: col=mix(ru,col,mix(rng(fine,.35,.65),(.10,.035,.012),(.30,.11,.03)))
        col=mix(dirt,col,(.018,.014,.011)); st=mth('MULTIPLY',rng(noise(3,6,(5,.5,1)),.56,.74),.35*grime,True); col=mix(st,col,(.03,.024,.018))
        L.new(col,b.inputs['Base Color'])
        me=mth('ADD',mth('MULTIPLY',bare,1.-metal),metal,True); L.new(me,b.inputs['Metallic'])
        ro=mth('ADD',mth('ADD',rough-.12,mth('MULTIPLY',mid,.26)),mth('MULTIPLY',dirt,.3),True); L.new(ro,b.inputs['Roughness'])
        bu=nd('ShaderNodeBump'); bu.inputs['Strength'].default_value=.22; bu.inputs['Distance'].default_value=.03; h=mth('SUBTRACT',mth('ADD',mth('MULTIPLY',fine,.35),mth('MULTIPLY',mid,.6)),mth('MULTIPLY',bare,.55)); L.new(h,bu.inputs['Height']); L.new(bu.outputs[0],b.inputs['Normal'])
        s.mats[name]=m; return m
    def light(s,name,col,e):
        if name in s.mats: return s.mats[name]
        m=bpy.data.materials.new(name); m.use_nodes=True; b=m.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value=(*[c*.2 for c in col],1); b.inputs['Emission Color'].default_value=(*col,1); b.inputs['Emission Strength'].default_value=e; s.mats[name]=m; return m
    def flat(s,name,col,rough=.6,metal=0.,glow=0.):
        if name in s.mats: return s.mats[name]
        m=bpy.data.materials.new(name); m.use_nodes=True; b=m.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value=(*col,1); b.inputs['Roughness'].default_value=rough; b.inputs['Metallic'].default_value=metal; b.inputs['Emission Color'].default_value=(*col,1); b.inputs['Emission Strength'].default_value=glow; s.mats[name]=m; return m
    def picture(s,f,glow=.62,dark=.5):
        m=bpy.data.materials.new(f); m.use_nodes=True; n=m.node_tree; b=n.nodes['Principled BSDF']; t=n.nodes.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(f); n.links.new(t.outputs[0],b.inputs['Base Color']); n.links.new(t.outputs[0],b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value=glow; b.inputs['Roughness'].default_value=.55; b.inputs['Specular IOR Level'].default_value=.25; return m
    # ---- shapes
    def shape(s,loops,z,d,mat,bev=4,res=3):
        """flat outlines in pixels (the first the outside, the rest holes), d pixels thick, its face at height z"""
        c=bpy.data.curves.new('s','CURVE'); c.dimensions='2D'; c.fill_mode='BOTH'; c.extrude=max(0,d/200-bev/100); c.bevel_depth=bev/100; c.bevel_resolution=res; c.offset=-bev/100
        for lp in loops:
            sp=c.splines.new('POLY'); sp.points.add(len(lp)-1); sp.use_cyclic_u=True
            for i,(x,y) in enumerate(lp): sp.points[i].co=(X(x),Y(y),0,1)
        o=bpy.data.objects.new('s',c); s.sc.collection.objects.link(o); o.location.z=(z-d/2)/100; c.materials.append(mat); return o
    @staticmethod
    def cut(x,y,w,h,c=18,corners=(1,1,1,1)):
        a,b,e,f=[c*k for k in corners]; o=[]
        for k,p,q in((a,(x,y+a),(x+a,y)),(b,(x+w-b,y),(x+w,y+b)),(e,(x+w,y+h-e),(x+w-e,y+h)),(f,(x+f,y+h),(x,y+h-f))): o+= [p,q] if k else [p]
        return o
    @staticmethod
    def round(x,y,w,h,r,n=8):
        o=[]
        for cx,cy,a in((x+r,y+r,180),(x+w-r,y+r,270),(x+w-r,y+h-r,0),(x+r,y+h-r,90)):
            for i in range(n+1): t=math.radians(a+90*i/n); o.append((cx+r*math.cos(t),cy+r*math.sin(t)))
        return o
    @staticmethod
    def disc(x,y,r,n=40): return [(x+r*math.cos(2*math.pi*i/n),y+r*math.sin(2*math.pi*i/n)) for i in range(n)]
    def box(s,x,y,w,h,z,d,mat,c=18,bev=4,corners=(1,1,1,1)): return s.shape([s.cut(x,y,w,h,c,corners)],z,d,mat,bev)
    def frame(s,x,y,w,h,t,z,d,mat,c=18,bev=4,ci=None): ci=max(2,c-t*.45) if ci is None else ci; return s.shape([s.cut(x,y,w,h,c),s.cut(x+t,y+t,w-2*t,h-2*t,ci)],z,d,mat,bev)
    def pic(s,f,x,y,w,h,z,part=(0,0,1,1),glow=.62):
        me=bpy.data.meshes.new('p'); a,b=X(x),Y(y+h); e,g=X(x+w),Y(y); me.from_pydata([(a,b,z/100),(e,b,z/100),(e,g,z/100),(a,g,z/100)],[],[(0,1,2,3)]); u=me.uv_layers.new(); p=part
        for i,q in enumerate(((p[0],1-p[3]),(p[2],1-p[3]),(p[2],1-p[1]),(p[0],1-p[1]))): u.data[i].uv=q
        o=bpy.data.objects.new('p',me); s.sc.collection.objects.link(o); me.materials.append(s.picture(f,glow)); return o
    def bolt(s,x,y,z,r,mat,hexa=True):
        s.shape([s.disc(x,y,r*1.45)],z+1.5,3,mat,1.2,2)
        if hexa: t=s.r.random()*60; s.shape([[(x+r*math.cos(math.radians(60*i+t)),y+r*math.sin(math.radians(60*i+t))) for i in range(6)]],z+1.5+r*.75,r*.75,mat,r*.16,2)
        else:
            me=bpy.data.meshes.new('b'); import bmesh; bm=bmesh.new(); bmesh.ops.create_uvsphere(bm,u_segments=20,v_segments=12,radius=r/100); bm.to_mesh(me); bm.free()
            for p in me.polygons: p.use_smooth=True
            o=bpy.data.objects.new('b',me); s.sc.collection.objects.link(o); o.location=(X(x),Y(y),(z+1)/100); o.scale.z=.55; me.materials.append(mat)
    def text(s,t,x,y,h,mat,z,d=2,font='anton',al='CENTER',bev=0.,w=None,space=1.,line=None):
        """capital letters h pixels tall, standing on y; w: squeezed to at most this wide"""
        if font not in s.fonts: s.fonts[font]=bpy.data.fonts.load(F+font+'.ttf')
        c=bpy.data.curves.new('t','FONT'); c.font=s.fonts[font]; c.body=t; c.align_x=al; c.space_character=space
        if line: c.space_line=line
        c.size=1; o=bpy.data.objects.new('t',c); s.sc.collection.objects.link(o)
        ref=bpy.data.curves.new('r','FONT'); ref.font=c.font; ref.body='H'; ro=bpy.data.objects.new('r',ref); s.sc.collection.objects.link(ro); bpy.context.view_layer.update(); k=h/100/ro.dimensions.y; bpy.data.objects.remove(ro)
        c.size=k; bpy.context.view_layer.update()
        if w and o.dimensions.x>w/100: o.scale.x=w/100/o.dimensions.x
        c.extrude=max(0,d/200-bev/100); c.bevel_depth=bev/100; c.bevel_resolution=2; c.offset=-bev/100*.6; o.location=(X(x),Y(y),(z-d/2)/100); c.materials.append(mat); return o
    def render(s,out,samples=48,scale=100,border=None):
        r=s.sc.render; r.engine='CYCLES'; r.resolution_x=720; r.resolution_y=1600; r.resolution_percentage=scale; r.film_transparent=True; r.image_settings.color_mode='RGBA'; r.filepath=out; s.sc.view_settings.view_transform='Standard'; s.sc.view_settings.look='None'
        c=s.sc.cycles; c.samples=samples; c.use_denoising=True; c.max_bounces=5; c.device='CPU'; r.threads_mode='FIXED'; r.threads=4
        if border: x,y,w,h=border; r.use_border=True; r.use_crop_to_border=False; r.border_min_x=x/720; r.border_max_x=(x+w)/720; r.border_min_y=1-(y+h)/1600; r.border_max_y=1-y/1600
        bpy.ops.render.render(write_still=True)
