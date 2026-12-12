"""Restyle both editions of the four keepers, keeping the original faces, hands, actions and socket."""
from sculpt import *
import stride

def equip(arm,pivot,role):
    bpy.context.view_layer.objects.active=arm
    bpy.ops.object.mode_set(mode='EDIT')
    bone=arm.data.edit_bones.new('trailing')
    bone.head=pivot;bone.tail=V(pivot)-Z*.37
    bone.parent=arm.data.edit_bones['head' if role=='ranger' else 'chest']
    bpy.ops.object.mode_set(mode='OBJECT')
    an=Animator(arm); pb=arm.pose.bones['trailing']
    pb.rotation_mode='QUATERNION'
    for track in arm.animation_data.nla_tracks:
        act=track.strips[0].action
        arm.animation_data.action=act
        start,end=act.frame_range
        running=track.name in ['Run','March','Walk','Ride_Rush']
        wind=20 if track.name in ['Run','Air','Ride_Rush'] else 11 if running else 4
        if role=='warden':wind=5 if track.name!='Cast' else 24
        if role=='engineer':wind=14
        for j in range(9):
            phase=j*pi/4
            swing=wind*(.79+.20*sin(phase*2-1.)) if running else wind*sin(phase)
            angles=(-swing*.1,swing*.28,swing*.06) if role=='ranger' else (swing,wind*.32*sin(phase),0)
            if role=='engineer':angles=(0,swing,0)
            pb.rotation_quaternion=an._basis('trailing',rigkit.Euler(tuple(map(radians,angles))).to_quaternion())
            pb.keyframe_insert('rotation_quaternion',frame=start+(end-start)*j/8)
        arm.animation_data.action=None
        pb.rotation_quaternion.identity()
    return an

def cloak(s,scout=False,ward=False):
    c='576631' if scout else '214980' if ward else garnet
    base=.971 if scout else 1.012
    h=.595 if scout else .745 if ward else .688
    def cloth(u,t):
        edge=.225+.113*t if not scout else .246+.155*t
        x=u*edge
        if scout:x+=.174*t*t
        z=base-h*t+.071*u*u*t-.035*abs(u)*(1-t)
        z+=.065*abs(u)*t if not ward else 0
        if scout:z+=u*t*.108+abs(sin(3*pi*u))**5*.083*t**5
        y=.235+.112*t+.019*sin(14*u+.53*t)*(.55+t)+.017*cos(u*7)-u*u*(.113+.05*t)
        if scout:y+=.061+.066*t*t
        if ward:y+=.047
        return V((x,y,z))
    s.bone='chest' if scout else 'trailing'
    for sign in [-1,1]:
        rows=[]
        for j,t in enumerate([0,.03,.11,.22,.37,.52,.68,.8,.89,.917,.954,.98,1.]):
            row=[]
            for i in range(17):
                u=sign*(i/16+(.13*t*t*(1-i/16) if not scout and not ward else 0.))
                p=cloth(u,t)
                color=c if j not in [9,10] else ('cc914d' if not scout else 'a4974e')
                g=.76+.18*cos(u*14-.76)+t*.23
                row.append(s.pt(p,color,g))
            if sign<0:row.reverse()
            if rows:s.link(rows[-1],row,True,True)
            rows.append(row)
        if not scout:
            for u0,r in [(.63,.166),(.29,.087)]:
                path=[cloth(sign*(u0+du*r),.8+dv*r*.56)+Y*.01 for du,dv in [(0,1),(1,0),(0,-1),(-1,0),(0,1)]]
                s.pipe(path,.009,'e6a052',5)
        if not ward:
            s.pipe([cloth(sign,j*.125) for j in range(9)],.008,'d5a04c',5)
    s.bone='chest'
    for i in [0,1]:
        path=[cloth(u,.085+i*.068+.08*cos(pi*u)) for u in [1-j*.1 for j in range(21)]]
        s.pipe(path,[.022+.027*sin(pi*j/20) for j in range(21)],tint(c,1.02+.12*i),8)
def vanguard(s):
    cloak(s)
    s.bone='chest'
    s.gem((0,.304,.92),.137,Y)
    # One deep bellied pauldron, carried by the shoulder.
    s.bone='chest'
    for i in range(3):
        p=V((-.289-i*.028,0,1.027-i*.062))
        axis=V((-.345,0,.939))
        s.loft([(p-axis*.058,.199,.208,.75),(p-axis*.036,.214,.22,1),(p-axis*.017,.216,.226,1),(p+axis*.062,.167,.181,1),(p+axis*.113,.089,.11,1)], [iron,brass,steel,iron,steel],14,axis,Y)
    s.gem((-.366,-.15,1.04),.086,(-.42,-.84,.41))
    for j in range(3):
        s.orb((-.46-.017*j,-.083,.98-.061*j),.015,brass,8,4)
    s.bone='chest'
    for j in range(3):
        s.pipe([(.06,.239,.943-j*.032),(.246,.154,1.018-j*.056),(.339,.012,1.002-j*.043),(.282,-.139,1.039-j*.041),(.151,-.146,.94-j*.032)],[.063,.069,.076,.061,.022],[garnet,'ae3441','842331'][j],10)

def warden(s):
    cloak(s,ward=True)
    s.bone='chest'
    arc=[(.283*cos(a),.128,1.092+.406*sin(a)) for a in [-.42+j*(pi+.84)/24 for j in range(25)]]
    s.pipe(arc,.035,brass,8)
    s.pipe([V(p)+Y*.031 for p in arc],.013,gold,6)
    for p in (arc[0],arc[12],arc[-1]):
        s.orb(p,.063,bronze,10,5);s.gem(V(p)+Y*.033,.064,Y)
    for side in [-1,1]:
        s.pipe([(.27*side,.146,.97),(.175*side,.252,1.02),(0,.358,.955)],.017,brass)
        for k in range(4):
            s.orb((side*(.153+.016*(-1)**k),.182+.021*k,1.152-.045*k),(.049,.049,.072),milk,9,5)
    s.bone='trailing'
    p=(0,.412,.864)
    s.lathe(p,[(-.181,.146,None,.62),(-.162,.15,None,.9),(-.145,.15,None,1.1),(-.115,.122,None,1),(-.025,.096,None,.9),(.034,.091,None,1.1),(.066,.074,None,1.12),(.081,.039,None,.86)],[bronze,brass,gold,brass,brass,gold,brass,bronze],22)
    s.orb((0,.41,.668),.046,brass)
    s.gem((0,.509,.796),.062,Y)
def engineer(s):
    s.bone='chest'
    s.block((0,.256,.864),(.52,.337,.57),'*5c3831',.069)
    for h in [.618,.889,1.098]:
        s.block((0,.27,h),(.535,.343,.041),brass,.012)
        for x in [-.203,-.133,.133,.203]:
            s.orb((x,.445,h),.014,gold,7,4)
    for j in range(3):
        p=((j-1)*.086,.439,.752)
        s.block(p,(.07,.04,.151),bronze,.016)
        s.block(V(p)+Y*.018,(.041,.026,.11),core,.012)
    s.gem((0,.434,.986),.092,Y)
    p=V((.159,.256,1.102))
    s.rod(p,p+Z*.315,(.105,.078),bronze)
    for j in range(8):
        a=TAU*j/8
        s.block(p+V((cos(a)*.088,sin(a)*.088,.223)),(.037,.039,.111),hot,.01,a)
    for h in [.014,.129,.3]:
        s.rod(p+Z*h,p+Z*(h+.047),.112,brass)
    s.pipe([(-.198,.45,.67),(-.247,.465,.66),(-.29,.429,.72),(-.294,.404,.872)],.029,brass)
    p=V((-.266,.424,.964))
    s.rod(p-Y*.133,p,.105,brass,18);s.rod(p,p+Y*.009,.089,ivory,18)
    for i in range(9):
        a=(i-4)*.53
        s.pipe([p+Y*.012+V((sin(a),0,cos(a)))*r for r in [.064,.078]],.004,leather,5)
    s.bone='trailing';s.pipe([p+Y*.018,p+V((-.036,.018,.049))],[.011,.004],garnet,6)
def scout(s):
    cloak(s,scout=True)
    s.bone='chest';s.gem((-.138,.359,.874),.069,Y)
    for i in [-1,1]:
        for j in range(5):
            p=V((.135*i+.019*(-1)**j,.199+.024*j,1.139-.039*j))
            s.orb(p,(.043,.048,.064),'dd9340',9,5)
        s.rod(p-Z*.041,p-Z*.012,.048,brass)
    s.bone='trailing'
    def point(t,u):
        return (.085+.485*t-u*.23,.088+.072*t,1.263+.756*t-.557*t*t+u)
    for i in [-1,1]:
        for j in range(9):
            t0=j/10.;t1=t0+.094;rows=[]
            for x in [t0,t1]:
                row=[s.pt(point(x,0),'fdcc8b'),s.pt(point(x+.087,i*.062*(sin(x*pi)+.17)),'aa4928' if i==-1 else 'dd7736')]
                if rows:s.link(rows[-1],row,False,True)
                rows.append(row)
    s.pipe([point(j/12,0) for j in range(13)],[.013-j*.00095 for j in range(13)],ivory,6)

def build(key):
    for role,fn,pivot in [('vanguard',vanguard,(0,.21,.99)),('warden',warden,(0,.38,.962)),('ranger',scout,(.11,.102,1.276)),('engineer',engineer,(-.266,.424,.964))]:
        for variant in ('','_b'):
            name='dwarf_'+role+variant
            if key not in ['keepers',name]:continue
            bpy.ops.wm.open_mainfile(filepath=os.path.join(rigkit.ROOT,'art_source','blender',name+'26.blend'))
            arm=next(o for o in bpy.context.scene.objects if o.type=='ARMATURE')
            body=next(o for o in bpy.context.scene.objects if o.type=='MESH')
            body.name='Dwarf_Mesh';body.data.name='Dwarf_Mesh'
            # Compress the old metal tanks under the new backpack and strengthen the stance.
            for v in body.data.vertices:
                x,y,z=v.co
                if role=='engineer' and y>.12 and z>.62 and .099<abs(x)<.38:
                    v.co.z=min(z,1.083+(z-1.083)*.14) if z>1.083 else z
                    v.co.x*=.78
                if z<.2:v.co.x*=1+.041*(1-z/.2)
            stride.restyle(arm,name)
            equip(arm,pivot,role)
            s=Sculpt();fn(s)
            obj=s.mesh('Regalia',arm,.099)
            publish('kiln_'+name,[arm,body,obj])
