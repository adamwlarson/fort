"""Fort 36. Swept profiles, painted bevels and skinning for Blender. Z up, -Y forward."""
import bpy, math, os, sys, random
from mathutils import Vector as V, Matrix
from mathutils.bvhtree import BVHTree
from math import pi, sin, cos, radians
sys.path.insert(0, os.path.join(os.path.dirname(__file__), '..', 'rig26'))
import rigkit
from rigkit import Animator
TAU=2*pi
coal='302a39'; slate='4c4252'; ash='71616a'; ink='1b1726'
ivory='f8dfba'; milk='fff3da'; clay='b47453'; shard='d89a6a'
plum='6d3958'; wine='472441'; lilac='a65870'; hot='!ff6015'; core='!ffcd54'
brass='*cf8840'; gold='*ffc264'; bronze='*865034'; iron='*354154'; steel='*57617a'
teal='!22c5ca'; sky='!9cffff'; garnet='9a2732'; red='d54539'; leather='512e27'
def mix(a,b,t):
    return V(a).lerp(V(b),t)
def tint(col,g):
    m=col[0] if col[0] in '*!' else ''
    return m+''.join('%02x'%min(255,round(c*g)) for c in bytes.fromhex(col[-6:]))
def signpow(q,e):return math.copysign(abs(q)**e,q)
X,Y,Z=V((1,0,0)),V((0,1,0)),V((0,0,1))
class Sculpt:
    def __init__(self):
        self.v=[]; self.f=[]; self.paint=[]; self.groups={}; self.smooth=[]
        self.bone=None; self.scale=1; self.rng=random.Random(940)
    def pt(self,vec,c,g=1):
        i=len(self.v); self.v.append(V(vec)*self.scale)
        self.paint.append((c,g))
        if self.bone:self.groups.setdefault(self.bone,[]).append(i)
        return i
    def face(self,row,s=False):
        self.f.append(row);self.smooth.append(s)
    def link(self,a,b,smooth=True,open=False):
        for i in range(len(a)-int(open)):
            j=(i+1)%len(a)
            self.face([a[i],a[j],b[j],b[i]],smooth)
    def loft(self,profile,col,n=12,axis=Z,ref=None,e=1,angle=0,smooth=True,cap=True):
        # Each row holds a centre, two radii and optional shade. Planes may twist along a path.
        rows=[]
        for i,row in enumerate(profile):
            p,w,h=row[:3]; p=V(p)
            normal=V(axis).normalized() if axis is not None else (V(profile[min(i+1,len(profile)-1)][0])-V(profile[max(0,i-1)][0])).normalized()
            if i==0:u=V(ref) if ref is not None else (X if abs(normal.x)<.9 else Y)
            v=normal.cross(u).normalized();u=v.cross(normal).normalized()
            g=row[3] if len(row)>3 else 1
            base=col if isinstance(col,str) else col[i]
            r=[]
            for j in range(n):
                a=TAU*j/n+angle
                pos=p+u*w*signpow(cos(a),e)+v*h*signpow(sin(a),e)
                r.append(self.pt(pos,base,g*(1+.026*cos(a*3+.4))))
            if rows:self.link(rows[-1],r,smooth)
            rows.append(r)
        if cap:self.face(rows[0][::-1]);self.face(rows[-1])
        return rows
    def lathe(self,p,rows,c,n=16,**kw):
        return self.loft([(V(p)+z*Z,w,w if h is None else h,g) for z,w,h,g in rows],c,n,**kw)
    def pipe(self,path,r,c,n=9,**kw):
        radii=r if isinstance(r,(list,tuple)) else [r]*len(path)
        return self.loft([(p,w,w) for p,w in zip(path,radii)],c,n,axis=None,**kw)
    def orb(self,p,r,c,n=12,k=7,axis=Z,**kw):
        a,b,d=(r,r,r) if isinstance(r,(float,int)) else r
        return self.loft([(V(p)+V(axis).normalized()*(sin(t)*d),a*cos(t),b*cos(t),.92+.11*sin(t)) for t in [-1.50+3*i/k for i in range(k+1)]],c,n,axis,**kw)
    def rod(self,a,b,r,c,n=10,bevel=.12,**kw):
        r1,r2=r if isinstance(r,tuple) else (r,r)
        d=V(b)-V(a); f=min(.32,bevel*min(r1,r2)/d.length)
        return self.loft([(a,r1*(1-bevel),r1*(1-bevel),.78),(mix(a,b,f),r1,r1,.96),(mix(a,b,1-f),r2,r2,1.03),(b,r2*(1-bevel),r2*(1-bevel),1.14)],c,n,d,**kw)
    def block(self,p,size,c,edge=.025,spin=0,tilt=0,lean=0):
        rot=Matrix.Rotation(spin,3,'Z')@Matrix.Rotation(tilt,3,'X')@Matrix.Rotation(lean,3,'Y')
        x,y,z=V(size)*.5; b=min(edge,x*.55,y*.55,z*.55)
        prev=None
        for h,hb,g in [(-z,b*.7,.74),(-z+b,0,.92),(z-b,0,1),(z,b*.7,1.15)]:
            a=x-hb;d=y-hb;cut=b-hb*.8
            ring=[self.pt(V(p)+rot@V((u,v,h)),c,g) for u,v in [(a,-d+cut),(a,d-cut),(a-cut,d),(-a+cut,d),(-a,d-cut),(-a,-d+cut),(-a+cut,-d),(a-cut,-d)]]
            if prev:self.link(prev,ring,False)
            else:self.face(ring[::-1])
            prev=ring
        self.face(ring)
    def gem(self,p,r,d=-Y,jewel=teal,rim=gold):
        d=V(d).normalized();p=V(p)
        for a,b,ra,rb,c in [(0,.18,1,1,bronze),(.18,.31,1,.85,rim),(.31,.34,.76,.69,ink),(.34,.56,.67,.36,jewel),(.56,.63,.36,.03,jewel)]:
            self.loft([(p+d*a*r,ra*r,ra*r,.85),(p+d*b*r,rb*r,rb*r,1.15)],c,4,d,ref=Z if abs(d.z)<.9 else X,smooth=False)
    def mesh(self,name,arm=None,ao=.14):
        mesh=bpy.data.meshes.new(name)
        mesh.from_pydata(self.v,[],self.f); mesh.update()
        obj=bpy.data.objects.new(name,mesh);bpy.context.scene.collection.objects.link(obj)
        for p,s in zip(mesh.polygons,self.smooth):p.use_smooth=s
        if arm:
            for key,ids in self.groups.items():
                obj.vertex_groups.new(name=key).add(ids,1.0,'REPLACE')
            obj.parent=arm;obj.modifiers.new("Armature",'ARMATURE').object=arm
        mat=bpy.data.materials.new('KilnPaint');mat.use_nodes=True
        col=mesh.color_attributes.new(name='Tint',type='FLOAT_COLOR',domain='POINT')
        mesh.color_attributes.active_color=col
        if ao:
            tree=BVHTree.FromPolygons(self.v,self.f)
            rays=[V((cos(i*2.39996)*math.sqrt(1-t*t),sin(i*2.39996)*math.sqrt(1-t*t),t)) for i in range(22) for t in [(i+.5)/11-1]]
        coords=[]
        for i,(c,g) in enumerate(self.paint):
            dye=bytes.fromhex(c[-6:])
            if ao and not c.startswith('!'):
                normal=mesh.vertices[i].normal
                pos=self.v[i]+normal*.006
                shade=0.
                for ray in rays:
                    dot=normal.dot(ray)
                    if dot<.12:continue
                    dist=tree.ray_cast(pos,ray,ao)[3]
                    if dist is not None:shade+=dot*(1-dist/ao)
                g*=max(.48,1-.095*shade)
            col.data[i].color=tuple((min(1.,ch*g/255))**2.2 for ch in dye)+(1.,)
            coords.append((1 if c.startswith('!') else (.5 if c.startswith('*') else 0),.5))
        uv=mesh.uv_layers.new(name='Finish')
        uv.data.foreach_set("uv",[v for loop in mesh.loops for v in coords[loop.vertex_index]])
        nodes=mat.node_tree.nodes; shader=nodes.get('Principled BSDF')
        color=nodes.new('ShaderNodeVertexColor');color.layer_name='Tint'
        mat.node_tree.links.new(color.outputs[0],shader.inputs['Base Color'])
        mesh.materials.append(mat);mesh.update()
        print(name,len(mesh.vertices),'vertices',sum(len(f)-2 for f in self.f),'triangles',flush=True)
        return obj

def publish(key,objs):
    bpy.context.preferences.filepaths.save_version=0
    bpy.context.scene.frame_set(1)
    for ob in objs:
        if ob.type=='ARMATURE':
            for track in ob.animation_data.nla_tracks:track.mute=False
    rigkit.export(objs,key)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(rigkit.ROOT,'art_source','blender',key+'.blend'),compress=True)
