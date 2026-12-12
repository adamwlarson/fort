"""Fort 38 regional monuments, ground scatter and harvests.
Run blender -b --factory-startup -P art_source/kiln/realms.py [-- resin ...].
Blender -Y points to game +Z. UV.x is the kiln metallic / glow channel.
"""
import os,sys
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from sculpt import *

O=V((0.,0.,0.))
honey='!ff9e1b'; butter='!ffda62'; maple='703420'; honeycomb='*b35c1b'
lava='!ff4809'; magma='!ff920f'; basalt='25243a'; plumrock='433449'
blue='!1abdef'; indigo='322950'; violet='955cd2'; velvet='533489'; orchid='!ff56b2'
silver='*c1f3ff'; glacier='4281bb'; navy='1b417d'; royal='!3180fc'
jade='178576'; moss='497e42'; lilypad='91cd48'; rose='eb4e82'; blush='ffafd0'; marble='f2e2c8'
rand=None

def direction(a):
    return X*sin(a)-Y*cos(a)

def origin_angle(i,n):
    u=direction(TAU*i/n)
    return u,Z.cross(u)

def body(p,profile,cols,n=9,rot=0,round=False):
    """Upright silhouette, rows of height / radius / relative value."""
    s.loft([(p+Z*z,w,w,b) for z,w,b in profile],cols,n,angle=rot,smooth=round)

def rod(a,b,r1,r2,c,n=6):
    axis=b-a
    s.loft([(a,r1,r1,.78),(b,r2,r2,1.12)],c,n,axis,smooth=False)

def ring(p,axis,r,w,c,n=12,depth=0,angle=0):
    # Thick polygon bezel with painted outer facets.
    u=Z if abs(axis.z)<.7 else X
    v=axis.cross(u).normalized()
    depth=depth or w*.55
    outer=[];inner=[];back=[]
    for i in range(n):
        a=TAU*i/n+angle
        d=u*cos(a)+v*sin(a)
        outer.append(s.pt(p+d*r,c,1.1))
        inner.append(s.pt(p+d*(r-w)+axis*depth,c,1.03))
        back.append(s.pt(p+d*r-axis*depth,c,.67))
    s.link(outer,inner,False)
    s.link(back,outer,False)
    s.link(inner,back,False)

def blade(p,mid,end,side,col,crease=.3):
    b=s.pt(p,col,.59)
    l=s.pt(mid-side,col,.95)
    r=s.pt(mid+side,col,.88)
    t=s.pt(end,col,1.17)
    m=s.pt(mid+Z*side.length*crease,col,1.04)
    for i,j in ((b,r),(r,t),(t,l),(l,b)):
        s.face([i,j,m])

def fan(p,scale,palette,num=9):
    for i in range(num):
        d=direction(i*2.39996+.25);side=Z.cross(d)
        v=d*rand(.25,.75)+Z*rand(.4,1.)
        blade(p,p+scale*(v*.49+Z*.21),p+scale*v,side*scale*rand(.069,.164),palette[i%len(palette)])

def crystal(p,h,w,v,cols,n=5,angle=0):
    # Crystal spire. Split the crown plane into facets of unequal heights.
    axis=v.normalized()
    across=V((axis.z,0,-axis.x)).normalized()
    d=axis.cross(across).normalized()
    skirt=[];waist=[];crest=[]
    for i in range(n):
        t=angle+i*TAU/n
        u=across*cos(t)+d*sin(t)
        g=.92+.15*sin(i*10.79)
        skirt.append(s.pt(p+u*w*.67,cols[0],g*.72))
        waist.append(s.pt(p+u*w+axis*h*.19,cols[0],g))
        crest.append(s.pt(p+u*w*.81+axis*h*(.73+.1*sin(t+.32)),cols[1],g))
    s.link(skirt,waist,False);s.link(waist,crest,False)
    top=s.pt(p+axis*h+d*w*.23,cols[2],1.12)
    for j in range(n):s.face([crest[j-1],crest[j],top])
    s.face(skirt[::-1])

def drop(p,axis,r,c,n=5):
    s.loft([(p-axis*r*1.5,.018,.018,.63),(p-axis*r*.54,r,r,1.1),
            (p,r*.91,r*.91,.93),(p+axis*r*1.72,.01,.01,1.18)],c,n,axis,smooth=False)

def pebble(p,r,c,n=6):
    s.loft([(p-Z*r*.29,r*.82,r*.86,.57),(p+Z*r*.28,r,r*.84,.86),
            (p+X*.15*r+Z*r*.69,r*.55,r*.59,1.2)],c,n,smooth=False)

def crown(p,w,h,color,n=9):
    # Slightly irregular alternating tips, warm plane on top.
    prev=[]
    phase=rand(0,TAU)
    for r,z,v in ((.31,-.88,.55),(.94,-.27,.89),(1,.04,1.02),(.57,.67,1.11),(.2,.81,1.2)):
        row=[]
        for j in range(n):
            a=phase+j*TAU/n+z*.26
            pt=p+direction(a)*w*r*rand(.84,1.17)+Z*h*(z+rand(-.19,.19))
            row.append(s.pt(pt,color,v*rand(.89,1.11)))
        if prev:s.link(prev,row,False)
        else:s.face(row[::-1])
        prev=row
    s.face(prev)

def blossom(p,r,normal,col,center=butter,petals=6):
    v=(X if abs(normal.x)<.84 else Y)
    u=normal.cross(v).normalized(); v=u.cross(normal)
    for i in range(petals):
        a=TAU*i/petals
        d=u*cos(a)+v*sin(a)
        blade(p,p+(d*.58+normal*.3)*r,p+(d+normal*.42)*r,normal.cross(d)*r*.31,col)
    rod(p,p+normal*r*.47,r*.19,r*.205,center,5)

def fluted(p,r,h,c,tip):
    body(p,[(-.42,r*1.1,.73),(.18,r*1.11,.94),(.51,r,.88),
            (h*.31,r*.76,.84),(h*.87,r*.66,1.04),(h,r*.87,1.1)],c,12)
    for i in range(12):
        u,t=origin_angle(i,12)
        rod(p+u*r*.746+Z*h*.29,p+u*r*.646+Z*h*.87,r*.125,r*.111,tip,5)

def draw(key,fn):
    global s,rand
    s=Sculpt()
    rand=s.rng.uniform
    fn()
    height=max(v.z for v in s.v)
    width=2*max((v.xy).length for v in s.v)
    reach=max((v.xy).length for v in s.v if v.z<5)
    print('%s w%.2f h%.2f base radius %.2f'%(key,width,height,reach),flush=True)
    if key.endswith('_wonder'):
        assert reach<2.78 and 14<height<22 and width<16.7
    rigkit.reset()
    obj=s.mesh('Crown_'+key,ao=.41 if key.endswith('_wonder') else .086)
    if '--stage' in sys.argv:
        rigkit.export([obj],'kiln_'+key,'build/sculpt38')
    else:publish('kiln_'+key,[obj])

# AMBERWOOD  |  Apiary of the Sun
def wax_cell(p,r,d,inside):
    s.loft([(p-d*r*.59,r*.96,r*.96,.63),(p,r,r,1.01),(p+d*.17*r,r*.71,r*.71,.71)],
           [maple,brass,inside],6,d,ref=Z,smooth=False)
    ring(p+d*r*.075,d,r*1.006,.204*r,gold,6)

def amber_lamp(p,r,n=6):
    body(p,[(-1.38*r,.018,.82),(-.59*r,.87*r,1.),(.07*r,r,1.),
            (.51*r,.69*r,.96),(.94*r,.01,1.1)],['d96010',honey,butter,honey,brass],n)
    ring(p+Z*r*.05,Z,r*1.08,r*.17,brass,n)

def resin_wonder():
    trunk=[O-Z*.76,Z*.17,Z*3.4-X*.34,Z*6.3,Z*8+X*.51]
    s.pipe(trunk,[2.17,1.88,1.31,1.8,1.18],maple,12,smooth=False)
    for i in range(10):
        d,t=origin_angle(i,10)
        s.pipe([d*2.23-Z*.22,d*1.64+Z*.95,d*1.23-X*.36+Z*3.41,
                d*1.45+Z*5.21,d*1.74+Z*6.2],[.34,.58,.184,.43,.31],
               ['713327','97441e','653222'][i%3],6,smooth=False)
    for h,r1,r2,c in [(1.35,1.94,1.90,bronze),(1.53,1.91,1.85,gold),(4.66,1.95,2.03,bronze),
                      (4.82,2.03,2.07,brass),(5.16,2.13,2.34,gold)]:
        rod(Z*h,Z*(h+.17),r1,r2,c,12)
    for i in range(5):
        d,t=origin_angle(i,5)
        wax_cell(d*1.55+Z*3.22,.7,d,leather)
        s.gem(d*1.69+Z*3.23,.345,d,honey,brass)
    # Widely divided roots and boughs support the shrine.
    for j in range(6):
        u,t=origin_angle(j,6); ht=12.65+sin(j*3.63)*1.35
        a=Z*5+u*1.53
        b=u*3.48+Z*6.83
        mid=u*4.22+t*.39+Z*(ht-2.5)
        end=u*4.56+t*.46+Z*ht
        s.pipe([a,b,mid,end],[.69,.55,.38,.19],maple,7,smooth=False)
        s.pipe([a+u*.57,b+u*.49,mid+u*.32,end+u*.09],[.131,.136,.125,.01],brass,5)
        for k in [-1,1]:
            tip=mid+u*1.26+t*1.49*k+Z*(.61+k*.43)
            s.pipe([mix(b,mid,.7),mid+u*.65+t*k*.91,tip],[.32,.265,.072],maple,6,smooth=False)
            crown(tip,1.56,.83,'e78724' if k==1 else 'ac4620',8)
            crown(tip+Z*.47+t*.31,1.27,.6,'ffbd29',8)
            lamp=tip-Z*rand(1.71,2.92)
            rod(tip,lamp,.034,.034,brass,4)
            amber_lamp(lamp,.31 if k==1 else .24)
        crown(end,2.1,1.15,'ee8f11')
        crown(end+Z*.57,1.87,.69,'ffbd21')
        crown(end+u*.24+Z*1.03,1.24,.59,'ffc643')
    # The beehive's exposed amber cells, beneath a tiered temple roof.
    body(O,[(5.13,2.31,.8),(5.89,2.84,.9),(6.18,3.19,1.),(6.67,2.96,1.1),
            (8.34,2.72,.96),(10.21,2.94,1.),(11.31,2.73,1.)],['8e4421',brass,gold,honeycomb,leather,honeycomb,brass],12)
    for i in range(12):
        d,t=origin_angle(i,12)
        for j in range(3):
            a=d if j==1 else direction((i+.5)*TAU/12)
            wax_cell(a*2.95+Z*(7.37+j*1.25),.84,a,[honey,butter,'d97416','f89415',honey,'622d22'][(i*3+j*7+i//3)%6])
    for j in range(5):
        r=3.46-j*.478
        p=Z*(10.63+j*.72)
        body(p,[(0,r*.88,.6),(.15,r,1.),(.28,r,1.),(.82,r-.57,1.)],[bronze,gold,'be6122','fc9b1c'],12)
    rod(Z*14.18,Z*14.88,1.18,.67,brass,12)
    ring(Z*16.14,-Y,1.74,.22,brass,12)
    amber_lamp(Z*16.34,.89)
    for i in range(8):
        u=X*cos(i*pi/4)+Z*sin(i*pi/4)
        rod(u*1.67+Z*16.14,u*(2.37-.39*(i%2))+Z*16.14,.19,.019,gold,4)

def resin_tuft():
    fan(O,.84,[jade,'548e32','acc447'],7)
    for i in range(3):
        d,t=origin_angle(i,3)
        p=Z*(.95+.27*sin(i*2.4))+d*.42
        rod(-Z*.05,p,.045,.023,'749034',4)
        blossom(p,.28,(d+Z).normalized(),'ffad1b',honeycomb,7)

def resin_shard():
    rod(-Z*.29,Z*1.17,.55,.39,maple,6)
    for j in range(3):
        d,t=origin_angle(j,3)
        a=d*.46+Z*1.78
        rod(Z*.61,a,.28,.16,'8f4224',5)
        crown(a,.74,.49,['f5941c','bf6813','ffc43c'][j],5)

def resin_ore():
    pebble(O,.84,maple)
    for i in range(5):
        d,t=origin_angle(i,5)
        wax_cell(d*.53+Z*.57,.39,d,honey if i%2 else butter)
    amber_lamp(Z*1.18,.56)
    fan(O,.99,[jade,'b0b533'],6)

# MYCELIUM HOLLOW  |  The singing bell
def fungus(p,r,h,dye,detail=0):
    # Scalloped edges roll up to a speckled dome. Deep gills radiate below.
    n=[8,14,32][detail]
    origin=p+Z*h
    last=None
    for k,(w,z,c,g) in enumerate([
            (.12,-.20,velvet,.68),(.52,-.13,blue,.93),(.96,-.11,dye[2],.82),
            (1,-.039,dye[1],1.14),(.94,.089,dye[0],.88),(.66,.35,dye[0],1.03),(.28,.523,dye[1],.89),(.06,.54,dye[1],.86)]):
        row=[]
        if detail==0 and k in (1,2,6):continue
        for j in range(n):
            u,t=origin_angle(j,n)
            v=origin+u*r*w*(1+.033*sin(j*1.42)) +Z*r*(z+.048*w*sin(TAU*j/n*3.0+1))
            row.append(s.pt(v,c,g*(1-.065*(j%2))))
        if last:s.link(last,row,detail>0 and k in (5,6,7))
        last=row
    s.face(last)
    if detail:
        for i in range(n):
            d,t=origin_angle(i,n)
            end=origin+d*r*.915+Z*r*(-.117+.044*sin(TAU*i/n*3.0+1.))
            s.pipe([origin+(d*.13-Z*.176)*r,origin+(d*.44-Z*.20)*r,end],
                   [.063*r,.041*r,.008*r],dye[2] if i%2==0 else 'ceb6f5',4)
            if detail==2 and i%2==0:
                tip=end+Z*rand(-4.91,-2.07)+t*rand(-.51,.65)
                s.pipe([end,mix(end,tip,.57)+d*.31,tip],[.064,.037,.015],dye[0],4)
                drop(tip,-Z,rand(.12,.235),sky if i%4==0 else orchid)
            if i%2==0 or detail==2:
                w=rand(.38,.85)
                pos=origin+(d*w+Z*(.823-.751*w+.025*sin(i*TAU/n*3+1)))*r
                u=(d*.64+Z*.85).normalized()
                wspot=r*rand(.029,.103)
                rod(pos-u*r*.16,pos+u*r*.022,wspot,wspot*.86,dye[2] if i%3 else dye[1],6)
    if detail==2:
        for j in range(10):
            d,t=origin_angle(j,10)
            a=origin+Z*2.73+d*.8
            c=a+d*1.46+Z*rand(.61,2.57)
            s.pipe([a,a+Z*1.34+d*.45,c],[.153,.081,.018],violet,5)
            drop(c,Z,.27,orchid if j%3 else sky)

def spore_wonder():
    cap=V((-.43,.29,12.8))
    s.pipe([Z*-.72,Z*.3,X*.41+Z*3,-X*.43+Z*6.2,-X*1.16+Z*8,cap-Z*1,cap],
           [2.13,2.15,1.23,1.27,1.45,2.36,2.85],[indigo,velvet,'ad86da','7ee8e7',violet,orchid,velvet],14)
    for j in range(9):
        u,t=origin_angle(j,9)
        root=direction((j-.46)*TAU/9)
        toe=root*2.21-Z*.32
        s.pipe([toe,root*1.73+Z*.81,u*1.04+Z*2.74+X*.39,u*1.11-X*.37+Z*5.69,u*1.39-X*1.13+Z*8.67],
               [.36,.39,.32,.23,.21],['39205f','8349cd','bf7be6','6ebfff','6532b1'],6)
        s.pipe([root*2.23+Z*.24,root*2.05+Z*.82,u*1.34+X*.39+Z*2.81,u*1.29-X*.35+Z*5.71],
               [.032,.112,.051,.014],sky if j%3==0 else blue,5)
    for j in range(7):
        u,t=origin_angle(j,7)
        foot=u*.8+Z*4.14
        neck=u*2+Z*5.68
        tip=u*(4+1.51*(j%2))+t*.33+Z*(7.33+sin(j*4.32)*.89)
        s.pipe([foot,neck,mix(neck,tip,.65)-Z*.34,tip],[.78,.78,.43,.67],
               [velvet,'6f3eba','81caee',blue],7)
        fungus(tip,1.42+rand(.4,.81),0,[('792397',orchid,'!ff87db'),('4733c4','!6383fa','!5ee8ff')][j%2],1)
    fungus(cap,7.22,0,('5421aa','!8865f1','!20e8ff'),2)

def spore_tuft():
    fan(O,.72,['256ba3',violet,'31bcd4'],6)
    for j in range(3):
        d,t=origin_angle(j,3)
        tip=d*.31+Z*(.67+j*.19)
        rod(d*.13-Z*.1,tip,.046,.026,'56cbbd',5)
        drop(tip,Z,.133,[sky,orchid,teal][j])

def spore_shard():
    for j in range(2):
        d,t=origin_angle(j,2)
        tip=d*.61+Z*(1.89-j*.86)
        rod(d*.21-Z*.14,tip,.18,.12,'7d6dbc',5)
        fungus(tip,.95-j*.28,0,('542bbd','!7765fb','!77ebff') if not j else ('ae438a',orchid,sky))

def spore_ore():
    pebble(O,.72,indigo,7)
    for j in range(4):
        d,t=origin_angle(j,4)
        tip=d*.57+Z*(.6+.135*j)
        rod(d*.27+Z*.1,tip,.119,.084,'7dbbea',6)
        fungus(tip,.4,0,('57218d',orchid,sky))
    s.pipe([O,Z*.61,Z*1.43],[.26,.2,.245],[indigo,blue,'!60dfed'],7)
    fungus(O,.79,1.42,('5932c8','!46c7fe',sky),1)

# CINDER WASTES  |  The black sun
def column(p,h,r,tip,burning=False,detail=0):
    if detail==0:
        s.loft([(p,r,r,.71),(p+tip+Z*h*.92,r*.88,r*.88,1.),
                (p+tip+Z*h,r*.69,r*.69,1.13)],
               [basalt,plumrock if not burning else '883342','654555' if not burning else magma],
               6,angle=pi/6,smooth=False)
        return
    for i in range(detail):
        a=i/detail
        b=(i+1)/detail
        p1=p+Z*h*a+tip*a
        p2=p+Z*h*b+tip*b
        body(p1,[(0,r*.89,.87),(.12,r*.95,.86)],lava if burning else plumrock,6)
        s.loft([(p1+Z*.08,r*.99,r*.99,.66),(p1+Z*.16,r,r,1.13),
                (p2-Z*.12,r,r,.91),(p2,r*.924,r*.924,1.13)],
               [basalt,plumrock,basalt,'684558' if not burning else 'a43e30'],6,smooth=False)
        if i==detail-1 and burning:rod(p2,p2+Z*.051,r*.74,r*.67,magma,6)

def cinder_wonder():
    # Split basalt stack with an orange core pouring into branching fissures.
    body(O,[(-.61,1.91,.85),(1.42,1.76,1.),(4.32,1.68,.82),(5.77,2.61,1.),
            (7.71,4.72,1.),(8.14,4.8,1.)],[basalt,lava,'af3026',plumrock,'8d2920',lava],12)
    for j in range(10):
        d,t=origin_angle(j,10)
        p=d*1.69-Z*.53
        column(p,rand(6.3,7.41),.665,d*.14,True,3)
        s.pipe([p+d*.59,p+d*.684+t*.09+Z*1.5,p+d*.69-t*.08+Z*2.7,p+d*.7+t*.11+Z*3.4,p+d*.87-t*.09+Z*5.41],
               [.06,.068,.041,.084,.01],lava,4)
        if j%2:
            crystal(d*1.95-Z*.26,1.7,.448,Z+d*.11,[basalt,'774239','ce5327'],5)
    for i in range(16):
        d,t=origin_angle(i,16)
        a=Z*5.7+d*1.73
        b=Z*7.1+d*4.76
        edge=Z*(8.87+1.1*cos(i*4.8))+d*5.47
        s.pipe([a,b,edge,edge+Z*.415+d*.51],[.59,1.36,.94,.36],
               [plumrock,basalt,'4a3143','904435'],6,smooth=False)
        h=(i%3)*.55+1.22
        column(b,1.55+h,.75,d*.73,i%2,2)
        if i%2==0:
            s.pipe([b+d*.66+Z*.9,b+d*1.32+Z*.63,b+d*1.45-Z*.26,b+d*1.48-Z*1.61],
                   [.4,.245,.153,.029],lava,5)
        for k in range(3):
            st=b+d*rand(.14,1.69)+t*rand(-.61,.91)+Z*rand(3.,9.8)
            r=rand(.09,.47)
            column(st,r*1.72,r,-d*.18,k==2)
    # Molten wheel lodged in a crown of enormous prongs.
    sun=Z*14.24
    for side in (-1,1):
        d=X*side
        s.pipe([Z*7+d*3.1,Z*11+d*5.2,Z*15+d*5.75,Z*18.41+d*4.39],[1.71,1.07,.83,.048],
               [basalt,plumrock,basalt,lava],6,smooth=False)
        for j in range(3):
            u=d*cos(j*.57)+Z*sin(j*.57)
            crystal(Z*(9.9+j*1.81)+d*4.89,2.3,.72,u+Z*.74,[basalt,'4f3a4f',lava],6)
    ring(sun,-Y,4.56,.48,basalt,18,.34)
    ring(sun,-Y,4.21,.13,magma,18,.072)
    for i in range(12):
        d=X*cos(i*pi/6)+Z*sin(i*pi/6)
        drop(sun+d*4.48-Y*.19,d,.37 if i%3 else .69,[bronze,basalt,lava][i%3])
    s.orb(sun,2.36,lava,n=13,k=8,smooth=False)
    # A cracked shell, floating a little above an incandescent star.
    for k in range(5):
        a=-1.54+k*.62
        for j in range(9):
            b=j*TAU/9+.32*k
            patch=[]
            back=[]
            for h,w in ((a+.061,b+.06),(a+.064,b+.632),(a+.57,b+.91),(a+.562,b+.36)):
                h+=.087*sin(9*w+7*h)
                w+=.079*cos(5*h+6*w)
                d=direction(w)*cos(h)+Z*sin(h)
                patch.append(s.pt(sun+d*rand(2.52,2.77),['422d40','382638','5d3440'][j%3],rand(.64,1.1)))
                back.append(s.pt(sun+d*2.19,'d13e17',1.2))
            s.link(back,patch,False)
            s.face(patch)
    for i in range(4):
        d,t=origin_angle(i,4)
        s.pipe([Z*8.08+d*2.51,Z*9.66+d*1.016,Z*12.11+Z.cross(d)],
               [.81,.33,.034],magma,5)

def cinder_tuft():
    for i in range(9):
        d,t=origin_angle(i,9)
        root=d*rand(.04,.43)
        mid=root+d*.17+Z*rand(.22,.55)
        end=mid+d*.13+Z*rand(.18,.45)
        rod(root-Z*.13,mid,.056,.036,plumrock,4)
        rod(mid,end,.042,.006,[lava,magma,'a0302a'][i%3],4)

def cinder_shard():
    for i in range(4):
        d,t=origin_angle(i,4)
        column(d*.43-Z*.19,[1.22,2.59,1.71,1.16][i],.437,d*.32,i==1)

def cinder_ore():
    for i in range(6):
        d,t=origin_angle(i,6)
        column(d*.42-Z*.24,rand(.78,1.46),.302,d*.12,i%2,2)
    s.orb(Z*1.11,.552,magma,n=7,k=4,smooth=False)
    for i in range(6):
        d,t=origin_angle(i,6)
        crystal(d*.19+Z*1.09,rand(.52,.94),.238,d*.42+Z,[basalt,'942338',lava],5)


# GLACIER REACH  |  The winter diadem
def snowstar(p,r,dir=-Y):
    v=(Z if abs(dir.z)<.83 else X)
    u=dir.cross(v)
    for j in range(6):
        t=j*TAU/6
        a=(v*cos(t)+u*sin(t))
        b=dir.cross(a)
        rod(p,p+a*r,.068*r,.036*r,silver,4)
        for i in [-1,1]:
            rod(p+a*.48*r,p+(a*.735+b*.25*i)*r,.057*r,.037*r,sky,4)
    drop(p,dir,.22*r,blue)

def ice_pinnacle(p,r,h):
    body(p,[(0,r*.8,.74),(.32*h,r,1.),(.61*h,r*.81,.79),(.66*h,r*.83,1.1),(.72*h,r*.66,.94)],
         [navy,glacier,'4ba6c2','c6ecf3','aff4ff'],8)
    for i in range(4):
        u,t=origin_angle(i,4)
        rod(p+u*.94*r+Z*h*.31,p+u*.79*r+Z*h*.63,.096*r,.057*r,silver,4)
    for v,k in [(.39,1.04),(.561,.91),(.686,.88)]:
        ring(p+Z*h*v,Z,k*r,.16*r,silver,8)
    crystal(p+Z*h*.658,h*.342,r*.78,Z,['3972b6','479cdf','!e3fdff'],6)
    drop(p+Z*h,Z,.144*r,sky)

def frost_wonder():
    body(O,[(-.5,2.05,.65),(.6,1.83,.87),(3.76,1.49,1.),
            (4.23,1.98,.83),(5.36,2.03,.91),(7.68,5.13,1.14),(8.55,4.81,1.)],
         [navy,glacier,'6dc5df','3978b2',navy,'519fbd','8ec6d5'],12)
    for j in range(9):
        d,t=origin_angle(j,9)
        crystal(d*1.51-Z*.37,rand(2.7,4.3),rand(.48,.89),Z-d*.033,[navy,'53cfea',silver])
    for z,r in [(3.86,2.12),(4.16,2.06),(5.47,2.52),(8.02,5.35),(8.41,5.47),(8.74,5.56)]:
        rod(Z*z,Z*(z+.16),r*.938,r,silver,12)
    for i in range(12):
        d,t=origin_angle(i,12)
        s.pipe([Z*4.13+d*1.76,Z*5.7+d*2.05,Z*7.52+d*4.97,Z*8.37+d*5.01],
               [.27,.44,.32,.46],silver,6,smooth=False)
        drop(d*5.08+Z*7.69,-Z,rand(.31,.56),['70edff','3990bc',silver][i%3])
        crystal(d*5.03+Z*8.3,rand(1.2,2.67),.65,Z+d*.65,['276fb1','65b9e7',sky],6)
        crystal(d*4.95+t*.74+Z*7.91,rand(1.09,2.88),.43,-Z+d*.13,['7aabd8','66ddf9','beedff'])
        ring(Z*5.04+d*1.99,d,.63,.133,silver,4)
        drop(Z*5.04+d*2.14,Z,.241,blue)
    # A hollow crown, open to the south. A pearl of dark blue ice floats
    # between two suspended bands above the central rosette.
    for j in range(8):
        d,t=origin_angle(j,8)
        pos=d*3.98+Z*7.59
        h=[2.9,5.88,9.44,6.54,8.03,6.54,9.44,5.88][j]
        ice_pinnacle(pos,.97,h)
        if j in [2,6]:
            for sign in [-1,1]:
                crystal(pos+t*sign*.47+Z*3.56,4.1,.746,d*.23+t*.31*sign+Z,[navy,'51d9f3',sky],6)
    crystal(Z*8.51,2.78,2.8,Z,[navy,'4cc1da',sky],8)
    ring(Z*8.8,Z,3.61,.64,'!33a8db',8)
    for j in range(6):
        d,t=origin_angle(j,6)
        crystal(d*1.87+Z*8.69,2.3,.78,d*.55+Z,[glacier,'83ceff','d5f5ff'])
    crystal(Z*10.87,8.3,2.52,Z,['2663b1','2391cd','!cefcff'],8)
    crystal(Z*16.87,6.12,2.09,-Z,[glacier,'416abb',royal],8)
    ring(Z*12.74,Z,2.92,.28,sky,8)
    ring(Z*13.03,Z,3.12,.26,silver,8)
    for j in range(8):
        d,t=origin_angle(j,8)
        crystal(d*2.66+Z*12.33,1.48,.41,Z,[navy,glacier,'c7fefa'],4)
    for sign in [-1,1]:
        snowstar(Z*15.13+Y*2.4*sign,1.43,Y*sign)
    drop(Z*19.74,Z,.296,sky)

def frost_tuft():
    for j in range(6):
        d,t=origin_angle(j,6)
        a=d*.69
        b=a+Z*(.39+.34*sin(j*2.7))
        blade(-Z*.035,b*.58+Z*.16,b,t*.18,['7cbbdd','b1fcff',glacier][j%3])
        blade(b*.51,b*.74+Z*.16,b+t*.14+Z*.077,t*.123,'c4edf8')
    for i in range(3):
        d,t=origin_angle(i,3)
        crystal(d*.066-Z*.11,1.067-i*.16,.115,Z+d*.45,[glacier,'69dfff',sky],4)

def frost_shard():
    for j in range(4):
        d,t=origin_angle(j,4)
        crystal(d*.41-Z*.34,rand(1.03,2.77),.42,Z+d*.31,[navy,'63c8e3','dbefff'],5)
    crystal(-Z*.19,2.7,.43,Z+X*.11,[glacier,'377cc6',sky],6)
    pebble(Z*.18,.71,'91cde9')

def frost_ore():
    pebble(Z*.15,.92,'6897bf',8)
    for i in range(6):
        d,t=origin_angle(i,6)
        crystal(.49*d+Z*.09,rand(.76,1.47),.24,Z+d*.4,[glacier,'83e2fe','d7fbff'],5)
    crystal(Z*.29,1.51,.681,Z,[navy,royal,sky],7)
    for j in range(3):
        d,t=origin_angle(j,3)
        snowstar(d*.62+Z*1.05,.39,d)

# ANCIENT GARDENS  |  The suspended cloister
def vine(p,length,v,fruit=False):
    # Curled sprays go from shadowed jade to soft new green.
    points=[]
    u=Z.cross(v)
    for j in range(9):
        h=j/8
        a=p-Z*length*h+u*(sin(j*.822)*.233)+v*(sin(h*pi)*.213)
        points.append(a)
        if j==0:continue
        b=a+u*(-1 if j%2 else 1)*rand(.22,.48)+v*.13
        blade(a,(a+b)*.5+Z*.05,b-Z*.3,v*.22+Z*.11,[lilypad,'75b447',jade,moss][j%4])
        if fruit and j in (2,4,6):
            drop(a+v*.13,-Z,.18,[rose,blush,orchid][j//2-1])
    s.pipe(points,[.1-j*.009 for j in range(9)],'255a4a',4)

def arc_rail(p,r,c,thick,width,spin):
    u=direction(spin)
    shaft=Z.cross(u)
    path=[p+r*(u*cos(i*pi/10)+Z*sin(i*pi/10)) for i in range(11)]
    s.loft([(pos,thick,width,.97 if i%2 else 1.06) for i,pos in enumerate(path)],
           c,6,None,ref=shaft,smooth=False)

def bloom_wonder():
    fluted(O,1.92,5.17,'a6a3a2',marble)
    for h,r,w,k,dye in [(.24,2.29,2.28,.33,'d6bc91'),(.63,2.25,2.04,.14,gold),
                       (4.1,1.94,1.97,.17,brass),(4.38,2.12,2.23,.44,'d5c190'),
                       (4.89,2.22,2.45,.26,gold),(5.13,2.16,4.56,1.87,marble),
                       (6.99,4.55,5.32,.48,'ac875e'),(7.46,5.34,5.21,.18,gold),
                       (7.61,5.12,5.21,.44,marble),(8,5.24,5.33,.26,moss)]:
        rod(Z*h,Z*(h+k),r,w,dye,12)
    for i in range(12):
        d,t=origin_angle(i,12)
        blade(d*2.12+Z*5.15, d*3.22+Z*5.71, d*4.71+Z*7.1,t*.77,gold,.73)
        if i%2==0:
            vine(d*1.91+Z*4.31,3.1,d,True)
            blossom(d*2.18+Z*3.75,.53,d,rose if i%4 else blush)
        a=d*4.97+Z*8.11
        crown(a,.924,.487,moss,6)
        blossom(a+d*.73,.51,(d+Z*.39).normalized(),rose if i%2 else blush)
        vine(d*5.52+Z*8.03,rand(1.37,2.94),d,i%2)
    # Restored marble arcade around a canopy breaking through its roof.
    for j in range(6):
        a=(j+.5)*pi/3
        u=direction(a)
        p=u*4.37+Z*8.18
        fluted(p,.395,3.34,'d2bea9',ivory)
        rod(p+Z*3.3,p+Z*3.6,.54,.57,brass,6)
        rod(p+Z*3.58,p+Z*3.72,.66,.565,marble,6)
        centre=direction(j*pi/3)*3.784+Z*11.83
        for r,c,w in [(2.16,marble,.387),(1.89,brass,.125)]:
            arc_rail(centre,r,c,w,w,j*pi/3+pi*.5)
        s.gem(centre+Z*2.14+direction(j*pi/3)*.31,.56,direction(j*pi/3),orchid,gold)
        if j%2:vine(p+Z*3.75+u*.53,rand(2.43,4.37),u,False)
    # Old tree and a streak of aerial roots inside the rotunda.
    s.pipe([Z*7.89,Z*9.4-X*.33,Z*11.76+X*.95,Z*13.8+X*.72,Z*15.7-X*1.07],
           [1.54,1.21,.68,.72,.63],'643143',10,smooth=False)
    for j in range(8):
        d,t=origin_angle(j,8)
        s.pipe([d*2.84+Z*8.21,d*1.36-X*.17+Z*8.94,d*.49+X*1.12+Z*11.79],
               [.152,.56,.26],'472936',6,smooth=False)
        h=15.33+rand(-.77,.78)
        tip=d*rand(3.9,5.04)+t*.51+Z*h
        s.pipe([X*.86+Z*11.51,Z*13.35+d*1.8,tip-Z*.51,tip+d*.5],
               [.53,.47,.34,.23],'562c3c',6,smooth=False)
        for sign in [-1,1]:
            head=tip+t*sign*1.17
            crown(head,rand(1.32,1.94),1.2,'9d2b55',7)
            crown(head+Z*.69,rand(1.57,2.13),.94,rose,8)
            crown(head+Z*1.17-d*.12,rand(1.03,1.61),.65,'ff789d',7)
            if sign==1:
                vine(head+d*1.22,rand(1.13,3.47),d,True)
                blossom(head+d*1.18,.778,(d+Z*.16).normalized(),blush)
        crown(tip*.53+Z*9,2.19,1.29,rose,7)
        crown(tip*.51+Z*9.98,1.98,1.13,'ff7da4',8)
    crown(Z*18.33,2.26,1.26,'ff94b5',8)

def bloom_tuft():
    fan(O,.72,[jade,moss,lilypad],8)
    for j in range(3):
        d,t=origin_angle(j,3)
        p=d*.38+Z*(.61+.17*j)
        rod(d*.17-Z*.094,p,.057,.021,'589947',4)
        blossom(p,.444,(d*.61+Z).normalized(),[blush,rose,'ff8dae'][j])

def bloom_shard():
    body(O,[(-.38,.47,.87),(.36,.54,1.),(.49,.37,.83),(1.71,.32,.96),(1.87,.49,.81),
            (2.02,.47,1.07)],['9c948e',marble,marble,'e4d5b4',gold,'ffcbae'],6)
    crown(Z*2.05,.75,.446,rose,6)
    crown(Z*2.28,.55,.31,blush,6)
    for j in range(3):
        u,t=origin_angle(j,3)
        for k in range(3):
            p=u*.43+Z*(1.98-.21*k)
            blade(p,p+t*.17+u*.06,p+t*.33-Z*.26,u*.15+Z*.059,jade if k%2 else lilypad)

def bloom_ore():
    pebble(O,.76,'77796a')
    fan(Z*.23,1.08,[jade,moss,lilypad],11)
    rod(O,Z*1.15,.21,.13,jade)
    for i in range(12):
        d,t=origin_angle(i,12)
        a=Z*.56
        v=(1-.36*(i%2))
        b=a+d*.84*v+Z*(.82+.17*(i%2))
        blade(a,a+d*.48*v+Z*.49,b,t*.41,[rose,blush,'e9437f','!ff77b6'][i%4],.43)
    for i in range(6):
        d,t=origin_angle(i,6)
        rod(Z*.93,Z*1.51+d*.29,.027,.016,butter,4)
        drop(Z*1.53+d*.29,Z,.084,honey)
    drop(Z*1.37,Z,.189,butter)

if __name__=='__main__':
    args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
    for rare in ('resin','spore','cinder','frost','bloom'):
        if args and rare not in args:continue
        for role in ('wonder','tuft','shard','ore'):
            key=rare+'_'+role
            draw(key,globals()[key])
