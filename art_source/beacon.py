# Generate the reusable keep kit from an empty Blender background session.
# Run from the project root with blender -b --factory-startup -P art_source/beacon.py
import bpy,math,random,collections,bmesh
from mathutils import Vector,Matrix
from math import cos,sin,pi,tau
from pathlib import Path
folder=Path('assets/models/fort').resolve()
assert bpy.data.filepath=='' and bpy.app.background
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
scene.name="Hearthhold • Beacon kit"
bpy.context.window.scene=scene
scene.unit_settings.system='METRIC'
scene.world=bpy.data.worlds.new('Studio')
scene.world.color=(.10,.12,.18)
random.seed(40)
def mat(n,c,metal=0,rough=.7,glow=0):
    m=bpy.data.materials.new(n);m.use_nodes=True
    c=tuple((v/255)**2.2 for v in bytes.fromhex(c))+(1,)
    m.diffuse_color=c
    bs=m.node_tree.nodes.get('Principled BSDF')
    bs.inputs['Base Color'].default_value=c;bs.inputs['Roughness'].default_value=rough;bs.inputs['Metallic'].default_value=metal
    if glow:bs.inputs['Emission Color'].default_value=c;bs.inputs['Emission Strength'].default_value=glow
    return m
base=mat('Basalt','384354')
shade=mat('Night iron','1f2733',.23)
slate=mat('Blue slate','57677b')
bronze=mat('Hammered copper','b56132',.37,.45)
gold=mat('Gilt edge','f4b456',.38,.36)
dark=mat('Soot','111c26')
green=mat('Verdigris','1b6467',.15)
green2=mat('Oxidised edge','459592')
fire=mat('Furnace','ff6314',glow=2)
lemon=mat('Sunlight','ffbc42',glow=2.1)
teal=mat('Ward stone','4cdcca',glow=.7)
cloth=mat('Hearth banner','174c57')
raw=collections.defaultdict(lambda:[[],[],[]])
def mesh(verts,faces,m):
    a,b,c=raw[group];i=len(a)
    a.extend(verts);b.extend([[i+j for j in f]for f in faces]);c.extend([m]*len(faces))
def pos(x,y,z,ang=0):
    return (x*cos(ang)-y*sin(ang),y*cos(ang)+x*sin(ang),z)
def stitch(rings,m,cap=True):
    n=len(rings[0]);N=len(rings)
    faces=[[j+i*n,(j+1)%n+i*n,(j+1)%n+(i+1)*n,j+(i+1)*n] for i in range(N-1) for j in range(n)]
    if cap:faces+=[list(reversed(range(n))),list(range((N-1)*n,N*n))]
    mesh(sum(rings,[]),faces,m)
def block(layers,m,ang=0):
    stitch([[pos(x+sx*w/2,y+sy*d/2,z,ang) for sx,sy in [(-1,-1),(1,-1),(1,1),(-1,1)]]for x,y,z,w,d in layers],m)
def cube(x,y,z,w,d,h,m,ang=0):
    block([(x,y,z-h/2,w,d),(x,y,z+h/2,w,d)],m,ang)
def cyl(x,y,profile,m,n=8,ang=0):
    stitch([[pos(x+r*cos((i+.5)*tau/n),y+r*sin((i+.5)*tau/n),z,ang)for i in range(n)]for r,z in profile],m)
def arc(ri,ro,z,h,a,b,m,n=1):
    stitch([[(r*sin(t),-r*cos(t),l)for r,l in [(ri,z),(ro,z),(ro,z+h),(ri,z+h)]]for t in [a+(b-a)*i/n for i in range(n+1)]],m)
def panel(xs,y,d,m,a=0):
    stitch([[pos(x,y+dy,z,a) for x,z in xs]for dy in [0,d]],m)
def stripe(pts,z,h,m,a):
    stitch([[pos(x,y,z+dz,a)for x,y in pts]for dz in [0,h]],m)
def kite(x,y,z,w,h,m,a):
    panel([(x-w,z),(x,z+h),(x+w,z),(x,z-h)],y,.024,m,a)
def band(r,w,h,m,n=12):
    cyl(0,0,[(r,h),(r,h+w)],m,n)
group='01 • Foundation'
cyl(0,0,[(1.32,0),(1.32,.09),(1.19,.21),(1.18,.27)],shade,12)
band(1.224,.06,.16,bronze)
cyl(0,0,[(1.12,.16),(.93,.46),(.95,.6)],base,12)
band(.971,.065,.41,fire)
band(1.03,.08,.51,gold)
cyl(0,0,[(1,.57),(.87,.74),(.9,.78)],shade,12)
band(.86,.04,.78,fire)
for i in range(12):
    a=i*tau/12
    arc(.87,1.215,.23,.14,a-.248,a+.248,slate if i%3 else base)
    arc(.78,1.02,.59,.18,a-.243,a+.243,bronze)
    arc(.78,1.05,.76,.065,a-.248,a+.248,gold)
    if i%3!=0:
        kite(0,-1.02,.68,.071,.097,dark,a)
        kite(0,-1.04,.68,.038,.05,lemon,a)
for i in range(36):
    a=tau*i/36;r=.69*random.random()**.5
    x,y=r*cos(a),r*sin(a)
    cyl(x,y,[(.14,.8),(.105,.88+random.random()*.08)],random.choice([fire,bronze,shade,dark]),5)
group='02 • Four keystones'
for i in range(4):
    a=i*pi/2
    block([(0,-1.028,.14,.48,.52),(0,-1,.36,.58,.5),(0,-1,.9,.55,.47),(0,-1,1.02,.70,.47)],base,a)
    cube(0,-1,.29,.62,.57,.09,bronze,a)
    cube(0,-1,1.03,.78,.53,.095,gold,a)
    cube(0,-1,1.1,.64,.43,.095,green,a)
    panel([(-.32,.94),(-.24,.50),(0,.29),(.24,.50),(.32,.94)],-1.274,.045,bronze,a)
    panel([(-.26,.89),(-.2,.53),(0,.365),(.2,.53),(.26,.89)],-1.302,.042,shade,a)
    kite(0,-1.337,.68,.17,.213,gold,a)
    kite(0,-1.353,.68,.115,.16,dark,a)
    kite(0,-1.374,.68,.067,.112,lemon,a)
    for s in [-1,1]:
        cube(s*.23,-1.294,1.028,.07,.035,.066,shade,a)
        aa=a+s*pi/4
        if s==1:
            block([(0,-.918,.41,.31,.24),(0,-1.02,.97,.38,.33),(0,-1.14,1.32,.21,.25),(0,-1.15,1.52,.10,.12)],shade,aa)
            block([(0,-1.07,1.04,.38,.36),(0,-1.1,1.18,.31,.335)],bronze,aa)
            block([(0,-1.1,1.18,.32,.33),(0,-1.16,1.5,.17,.175),(0,-1.08,1.7,.035,.04)],gold,aa)
            kite(0,-1.23,1.0,.116,.18,gold,aa)
            kite(0,-1.26,1.0,.064,.10,fire,aa)
group='03 • Inlaid compass'
for i in range(36):
    a=i*tau/36
    arc(1.31,2.03,.006,.038,a-.084,a+.084,[base,slate,base,shade][i%4],2)
    arc(2.12,2.42,.006,.045,a-.084,a+.084,shade,2)
    arc(2.135,2.36,.046,.013,a-.014,a+.014,gold if i%3==0 else bronze)
    if i%9!=0:
        arc(1.86,1.93,.046,.012,a-.058,a+.058,green2 if i%3 else bronze)
for r,w,col in [(1.35,.065,bronze),(1.47,.021,gold),(2.02,.073,bronze),(2.08,.034,gold),(2.42,.04,gold),(2.46,.09,shade)]:
    arc(r,r+w,.03,.036,0,tau,col,72)
for i in range(4):
    a=i*pi/2
    for s in (-1,1):
        cube(s*.25,-6.18,.014,.042,7.1,.02,bronze,a)
        cube(s*.28,-6.18,.012,.03,7.1,.015,dark,a)
    stripe([(-.45,-2.06),(0,-2.93),(.45,-2.06),(0,-1.49)],.063,.035,bronze,a)
    stripe([(-.35,-2.05),(0,-2.78),(.35,-2.05),(0,-1.62)],.097,.018,shade,a)
    stripe([(-.19,-2.08),(0,-2.58),(.19,-2.08),(0,-1.87)],.116,.018,gold,a)
    for k in range(7):
        y=-3.28-k*.935
        cube(0,y,.011,.448,.88,.011,shade,a)
        cube(0,y,.018,.074,.8,.01,green2,a)
    a+=pi/4
    stripe([(-.32,-2.52),(0,-3.45),(.32,-2.52)],.012,.025,bronze,a)
    stripe([(-.25,-2.52),(0,-3.25),(.25,-2.52)],.035,.013,shade,a)
    stripe([(-.1,-2.55),(0,-2.97),(.1,-2.55)],.047,.012,green2,a)
for i in range(4):
    group=['Signal_S','Signal_E','Signal_N','Signal_W'][i]
    a=i*pi/2
    arc(2.2,2.29,.062,.02,a-.66,a+.66,lemon,17)
    cube(0,-6.18,.035,.105,7.10,.015,fire,a)
    for j in range(7):
        y=-3.34-j*.96
        for s in (-1,1):
            stripe([(0,y-.2),(s*.20,y-.04),(s*.20,y+.1),(0,y-.06)],.049,.019,lemon,a)
    stripe([(-.14,-2.1),(0,-2.48),(.14,-2.1),(0,-1.96)],.135,.025,lemon,a)
group='05 • Bound ember'
for i in range(4):
    a=pi*.5*i
    for s in [-1,1]:
        panel([(0,3.07),(s*.31,3.57),(0,4.12),(0,4.0),(s*.23,3.57),(0,3.2)],-.17,.045,gold,a)
cyl(0,0,[(.012,3.22),(.209,3.57),(.014,3.93)],lemon,5)
cyl(0,0,[(.005,4.11),(.069,4.23),(.006,4.35)],fire,5)

# Four 4 m edge kits. Trim and roof are separate so every piece remains destructible.
group='Lintel'
for sign in [-1,1]:
    x=sign*1.77
    block([(x,0,0,.50,.66),(x,0,.42,.47,.57),(x,0,.59,.40,.46)],base)
    block([(x,0,.54,.41,.55),(x,0,3.39,.32,.5),(x,0,4.96,.48,.65)],shade)
    for z in [.54,3.2,4.39,4.8]:cube(x,0,z,.49,.68,.096,bronze)
    for a in [0,pi]:
        cube(x,-.35,3.03,.27,.15,.54,bronze,a)
        cube(x,-.41,3.03,.19,.12,.42,lemon,a)
        kite(x,-.38,1.32,.15,.26,gold,a)
for z,h,col in [(.28,.23,base),(.5,.11,bronze),(4.25,.79,green),(4.65,.26,shade),(4.85,.1,gold)]:
    cube(0,0,z,3.63,.57,h,col)
for a in [0,pi]:
    for w,h,col,y in [(.66,.72,shade,-.39),(.51,.56,gold,-.43),(.35,.39,green,-.47),(.16,.22,lemon,-.5)]:
        kite(0,y,4.26,w,h,col,a)
group='Roof'
for z,l,h,col in [(0,4.4,.16,shade),(.12,4.46,.1,bronze)]:
    cube(0,0,z,l,l,h,col)
for i in range(5):
    z=.16+i*.42;l=4.42-i*.74
    block([(0,0,z,l,l),(0,0,z+.072,l,l),(0,0,z+.52,l-.97,l-.97)],green if i%2==0 else green2)
    cube(0,0,z,l+.025,l+.025,.064,shade if i%2 else bronze)
cube(0,0,2.28,.78,.78,.15,bronze)
block([(0,0,2.31,.6,.6),(0,0,2.54,.46,.46),(0,0,3.08,.04,.04)],gold)
for i in range(4):
    a=i*pi/2
    cube(0,-2.01,-.21,4.12,.32,.56,shade,a)
    cube(0,-2.01,-.47,4.14,.33,.11,bronze,a)
    kite(0,-2.25,-.17,.54,.57,shade,a)
    kite(0,-2.29,-.17,.39,.42,gold,a)
    kite(0,-2.32,-.17,.27,.3,green,a)
    kite(0,-2.35,-.17,.13,.16,lemon,a)
    block([(1.96,-1.96,.1,.34,.34),(2.05,-2.05,.39,.31,.31),(2.17,-2.17,.86,.05,.05)],gold,a)
group='Standard'
cyl(0,0,[(.24,0),(.23,.2),(.135,.47),(.106,4.12)],shade)
for z in [.39,.55,1,3.45,3.94,4.1]:cyl(0,0,[(.16,z),(.16,z+.08)],bronze)
cyl(0,0,[(.16,4.12),(.29,4.38),(.01,4.95)],gold)
cube(0,0,3.86,1.72,.14,.13,bronze)
for a in [0,pi]:
    panel([(-.66,3.82),(.66,3.82),(.66,1.65),(0,1.06),(-.66,1.65)],-.074,.07,cloth,a)
    for x in [-.58,.58]:cube(x,-.085,2.8,.046,.02,1.95,gold,a)
    for l in [1.23,1.51]:
        panel([(-.61,l+.48),(0,l),(.61,l+.48),(.61,l+.57),(0,l+.09),(-.61,l+.57)],-.11,.025,gold,a)
    kite(0,-.12,2.77,.48,.64,gold,a)
    kite(0,-.14,2.77,.35,.48,cloth,a)
    kite(0,-.17,2.77,.17,.25,lemon,a)
group='Tower'
for i in range(4):
    a=i*pi/2
    block([(.72,.72,0,.53,.53),(.72,.72,.3,.47,.47),(.68,.68,.62,.36,.36)],base,a)
    block([(.68,.68,.52,.32,.32),(.63,.63,1.69,.27,.27),(.79,.79,2.36,.41,.41)],shade,a)
    for z,d in [(.48,.73),(1.64,.64),(2.23,.78)]:cube(d,d,z,.4,.4,.14,bronze,a)
    panel([(-.7,.48),(-.7,.77),(.68,2.02),(.68,1.75)],-.73,.15,bronze,a)
    panel([(-.7,2.04),(-.7,1.78),(.68,.49),(.68,.76)],-.75,.10,green,a)
    cube(0,-.79,1.17,.60,.09,.74,shade,a)
    kite(0,-.88,1.17,.38,.49,bronze,a)
    kite(0,-.92,1.17,.25,.33,lemon,a)
    cube(0,-.89,2.22,2,.23,.4,green,a)
for z,w,h,m in [(2.03,1.99,.12,bronze),(2.35,2.12,.21,shade),(2.49,2.16,.08,gold)]:
    cube(0,0,z,w,w,h,m)
cyl(0,0,[(.73,2.51),(.63,2.64),(.38,2.74)],bronze,12)
group='Turret'
cyl(0,0,[(.42,0),(.48,.18),(.32,.41)],shade,12)
cube(0,.3,.37,.33,2.03,.28,bronze)
cube(0,.3,.54,.17,2.5,.09,gold)
for side in [-1,1]:
    stripe([(0,.89),(side*.68,.77),(side*1.16,.14),(side*.68,.56),(0,.65)],.22,.28,green,0)
    stripe([(0,.89),(side*.68,.77),(side*1.16,.14),(side*.68,.56),(0,.65)],.5,.034,gold,0)
    stripe([(0,-.58),(side*1.16,.14),(side*1.16,.17),(0,-.55)],.39,.03,bronze,0)
stripe([(-.2,1.25),(.2,1.25),(0,1.81)],.5,.14,lemon,0)
for stage in [2,3]:
    group='Up'+str(stage)
    for i in range(4):
        a=i*pi/2
        if stage==2:
            cube(0,-1.02,2.49,1.4,.12,.36,green,a)
            cube(0,-1.02,2.69,1.42,.12,.07,gold,a)
        else:
            block([(.9,.9,2.51,.25,.25),(.9,.9,2.94,.24,.24),(.9,.9,3.36,.02,.02)],lemon,a)
group='BellFrame'
for x in [-.66,.66]:
    cube(x,0,1.16,.22,.28,2.32,shade)
    cube(x,0,.19,.42,.44,.38,base)
    for z in [.42,1.7,2.12]:cube(x,0,z,.27,.32,.1,bronze)
cube(0,0,2.19,1.83,.46,.19,green)
cube(0,0,2.31,2.01,.55,.09,gold)
group='Cracked'
cyl(0,0,[(.51,.91),(.46,.99),(.31,1.34),(.28,1.74),(.13,1.9),(.11,2.13)],bronze,12)
for a in [0,pi]:
    panel([(-.17,.91),(.005,1.36),(-.086,1.46),(.14,1.69),(0,1.46),(.1,1.35),(.04,.91)],-.407,.35,dark,a)
group='Restored'
for z,r,h,col in [(.89,.53,.12,gold),(1.04,.445,.04,lemon),(1.63,.33,.07,gold)]:
    cyl(0,0,[(r,z),(r,z+h)],col,12)
cyl(0,0,[(.06,.62),(.12,.72),(.05,.9)],gold)
for a in [0,pi]:
    kite(0,-.46,1.36,.19,.28,shade,a)
    kite(0,-.5,1.36,.115,.19,lemon,a)
group='Runner'
for x in [-.23,.23]:
    block([(x,-.09,1.21,.14,.11),(x,-.35,1.66,.19,.21),(x*1.6,-.69,1.94,.01,.01)],fire)
    block([(x,-.21,1.35,.09,.12),(x,-.48,1.72,.12,.13),(x*1.5,-.64,1.9,.01,.01)],lemon)
group='Stores'
for j in range(3):
    for x in range(4-j):
        cyl((x-(3-j)*.5)*.36,.0,[(.17,.18+j*.27),(.17,.39+j*.27)],bronze)

# A single vertex-colour surface per opaque part plus the small emissive inlays.
paint=mat('Enamel','ffffff',.14,.60)
objects=[]
for label,(verts,faces,colors) in raw.items():
    name=label.split(' • ')[-1].replace(' ','')
    data=bpy.data.meshes.new(name);data.from_pydata(verts,[],faces);data.update()
    mats=[paint]+[c for c in (lemon,fire,teal) if c in colors]
    for material in mats:data.materials.append(material)
    vc=data.color_attributes.new(name="Color",type="BYTE_COLOR",domain="CORNER")
    for f,m in zip(data.polygons,colors):
        f.material_index=mats.index(m) if m in mats else 0
        for j in f.loop_indices:vc.data[j].color=paint.diffuse_color if f.material_index else m.diffuse_color
    bm=bmesh.new();bm.from_mesh(data);bmesh.ops.recalc_face_normals(bm,faces=bm.faces[:]);bm.to_mesh(data);bm.free()
    ob=bpy.data.objects.new(name,data);scene.collection.objects.link(ob);objects.append(ob)
    if name in ('Foundation','Fourkeystones','Tower','Turret','BellFrame'):
        md=ob.modifiers.new('Chiselled edges','BEVEL');md.width=.009;md.segments=1;md.use_clamp_overlap=True
        md.harden_normals=True
    if name=='Turret':ob.location.z=2.71
bpy.context.view_layer.objects.active=objects[0];bpy.context.view_layer.update()
kits={'hearth':['Foundation','Fourkeystones','Inlaidcompass','Boundember','Signal_S','Signal_E','Signal_N','Signal_W'],
    'watch':['Tower','Turret','Up2','Up3'],'bell':['BellFrame','Cracked','Restored']}
for key in ['Roof','Lintel','Standard','Runner','Stores']:kits[key.lower()]=[key]
for key,names in kits.items():
    for o in objects:o.select_set(o.name in names)
    assert len(bpy.context.selected_objects)==len(names),names
    bpy.ops.export_scene.gltf(filepath=str(folder/('beacon_'+key+'.glb')),export_format='GLB',use_selection=True,
        use_active_scene=True,export_apply=True,export_animations=False,export_yup=True,export_vertex_color='ACTIVE',export_all_vertex_colors=True)
# Lay out a source sheet without changing the exported origins.
for i,(key,names) in enumerate(kits.items()):
    for name in names:
        o=bpy.data.objects[name]
        if i:o.location.x+=14+(i-1)%3*5;o.location.y+=((i-1)//3-1)*6
        if name in ('Signal_S','Signal_W','Signal_N'):o.hide_set(True)
        o.select_set(False)
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(Path('art_source/blender/beacon.blend').resolve()),compress=True)
