"""Fort 39 villages. Blender 5 in background mode, Z up, -Y forward.
Each movable part is exported with the pivot used in the game. The houses
have a 1.65 m clear opening with an uninterrupted route to the hearth.
"""
import os, sys
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from sculpt import *

O=V((0,0,0))
timber='6c3826';oak='945435';nut='4d2b2f';larch='bf7741'
porch='513742';stone='73626c';cream='e9c38c';warm='!ffb93c';flame='!ff7234';river='!41d4d3'
sets=[
 ('wick','427e64','78ad63','fff0bd','c13647','ffbb45',warm),
 ('cross','ad462c','ed7437','c29479','29838a','51cfc0','!ff9827'),
 ('fall','304c80','407ea9','b6adce','8e4497','d589d5','!54e7f1')]

def begin():
    rigkit.reset()
    return Sculpt()

def bake(s,title,pos=O,ao=.19):
    obj=s.mesh(title,ao=ao)
    obj.location=pos
    return obj

def output(key,s,parts=()):
    publish('kiln_hamlet_'+key,[bake(s,'Crown_'+key)]+list(parts))

def radial(a):
    return X*cos(a)+Y*sin(a)

def ring(s,p,r,z,h,col,n=10,peak=None):
    r2=peak if peak is not None else r
    s.loft([(V(p)+Z*z,r,r,.82),(V(p)+Z*(z+h),r2,r2,1.08)],col,n,angle=pi/n,smooth=False)

def block(s,p,size,c,spin=0,tilt=0,lean=0):
    # Square edges on furring, roof tiles, bunting. Bevel only the hero trim.
    rot=Matrix.Rotation(spin,3,'Z')@Matrix.Rotation(tilt,3,'X')@Matrix.Rotation(lean,3,'Y')
    x,y,z=V(size)*.5
    rows=[]
    for h,f in [(-z,.76),(z,1.07)]:
        rows.append([s.pt(V(p)+rot@V((a,b,h)),c,f) for a,b in [(x,-y),(x,y),(-x,y),(-x,-y)]])
    s.face(rows[0][::-1]);s.link(*rows,smooth=False);s.face(rows[1])

def timber_beam(s,a,b,width,col,depth=None):
    a,b=V(a),V(b)
    d=b-a
    block(s,mix(a,b,.5),(d.length,depth or width,width),col,spin=math.atan2(d.y,d.x),lean=-math.atan2(d.z,math.hypot(d.x,d.y)))

def wheel(s,p,r,t,c,n=24,axis=Y):
    v=X if abs(axis.x)<.91 else Y
    axis=axis.normalized()
    u=axis.cross(v).normalized();v=u.cross(axis).normalized()
    rings=[]
    for i in range(n):
        d=v*cos(i*TAU/n)+u*sin(i*TAU/n)
        rings.append([s.pt(V(p)+d*(r+t*cos(a))+axis*t*sin(a),c,.91+.2*sin(a)) for a in [TAU*j/5 for j in range(5)]])
    for a,b in zip(rings,rings[1:]+rings[:1]):s.link(a,b,False)

def lamp(s,p,r,col=warm):
    p=V(p)
    for z,w,tip,h,c in [(-1.3,.46,.85,.3,bronze),(-1.,.72,.98,1.82,col),(.82,1.17,.84,.36,brass),(1.18,.84,.1,.7,iron)]:
        ring(s,p,w*r,z*r,h*r,c,6,tip*r)
    for a in [-pi*.5,pi/6,5*pi/6]:
        block(s,p+radial(a)*.7*r,(.13*r,.13*r,1.9*r),bronze)

def star(s,p,r,dye):
    # An eight-pointed compass rose.
    p=V(p)
    for j in range(8):
        a=j*TAU/8
        q=V((cos(a),0,sin(a)))
        u=q.cross(Y)
        base=p+q*r*.15
        for side in [-1,1]:
            s.face([s.pt(q1,dye,v) for q1,v in [(base-Y*r*.12,.92),(p+q*r*(1. if j%2==0 else .67),1.16),(base+u*r*.22*side,.68)]])
    s.gem(p-Y*.02,r*.31,-Y,sky,gold)

def shrub(s,p,r,c1,c2):
    p=V(p)
    for i in range(8):
        a=TAU*i/8
        u=radial(a);v=Z.cross(u)
        q=p+u*r*.62+Z*s.rng.uniform(.2,.38)*r
        leaf=[s.pt(point,c1,light) for point,light in [(p,.57),(q+v*.19*r,.93),(p+u*r+Z*r*.47,1.27),(q-v*.19*r,.9),(q+Z*.12*r,1.)]]
        for j in range(4):s.face([leaf[j],leaf[(j+1)%4],leaf[4]])
    for j in range(3):
        o=p+radial(j*2.4)*r*.36+Z*(.43+j*.14)*r
        s.orb(o,(r*.25,r*.25,r*.2),c2,5,2,smooth=False)
        ring(s,o,r*.11,r*.1,r*.095,'ffd85d',5)

def residence(index):
    name,roof,trim,plaster,cloth,accent,glare=sets[index]
    s=begin()
    ply=Sculpt()
    # Half-timbered shell built around an open front. Sill is set level with terrain.
    block(s,(0,0,-.18),(4.46,4.0,.34),stone)
    for j in range(-5,6):
        block(s,(j*.374,0,-.01),(.366,3.75,.055),tint(oak,s.rng.uniform(.86,1.13)))
    for sign in [-1,1]:
        block(s,(sign*2.04,0,1.58),(.17,3.82,3.24),plaster)
        block(s,(sign*1.48,-1.82,1.6),(1.2,.18,3.2),plaster)
        for y in [-1.82,0,1.82]:
            p=X*sign*2.04+Y*y
            s.block(p+Z*1.57,(.25,.25,3.18),nut)
            block(s,p+Z*.29,(.33,.33,.62),stone)
            for z in [.65,2.86]:block(s,p+Z*z,(.31,.31,.07),brass)
        # Side lantern windows are trimmed on both sides.
        for y in [-.88,.88]:
            p=V((sign*2.04,y,1.7))
            block(s,p,(.205,1.17,1.45),timber)
            block(ply,p,(.22,.92,1.24),glare)
            block(s,p,(.24,.07,1.36),nut)
            for z in [-.63,.07,.63]:block(s,p+Z*z,(.25,1.1,.07),nut)
        for z,h in [(.32,.26),(2.85,.22),(3.18,.13)]:
            block(s,(sign*2.04,0,z),(.22,3.82,h),oak)
        for y in [-1.82,1.82]:
            timber_beam(s,(sign*2.02,y,2.03),(sign*1.17,y,2.88),.17,timber,.26)
            timber_beam(s,(sign*2.03,y,3.0),(sign*.12,y,4.76),.19,oak,.29)
        p=V((sign*.902,-1.82,1.36))
        s.block(p,(.175,.33,2.72),timber)
        for z in [.27,2.17]:
            block(s,(sign*.902,-1.82,z),(.22,.39,.15),brass)
        # Small leadlight, flower box and brackets.
        p=V((sign*1.476,-1.82,1.59))
        block(s,p,(.81,.235,1.37),nut)
        block(ply,p,(.652,.25,1.16),glare)
        block(s,p,(.065,.267,1.23),timber)
        block(s,p+Z*.11,(.75,.269,.072),timber)
        block(s,p-Y*.31-Z*.64,(.858,.435,.278),oak)
        block(s,p-Y*.31-Z*.56,(.925,.46,.071),brass)
        for f in [-1,0,1]:shrub(ply,p+X*f*.259-Y*.306-Z*.46,.222,'4d8b48',cloth if f else 'ffd175')
    block(s,(0,1.82,1.52),(4.1,.16,3.05),plaster)
    block(s,(0,-1.82,2.93),(2.1,.17,.56),plaster)
    block(s,(0,0,3.08),(4.25,3.97,.27),oak)
    # Inglenook, a warm hearth at the back, set between the two side benches.
    block(s,(0,1.60,1.48),(1.69,.48,3.01),stone)
    block(s,(0,1.35,.68),(1.22,.14,1.27),ink)
    # Firebox, arched keystone, smoke-blackened chimney and split logs.
    bricks=['65505a','644b4d','735b5e','52434c','866960']
    for side in [-1,1]:
        for j in range(4):
            s.block((side*.726,1.30,.118+.239*j),(.282,.245,.23),bricks[(j+side)%5],.027)
        for j in range(5):
            a=(j+.433)*pi/9.94
            s.block((side*.711*cos(a),1.27,.868+.423*sin(a)),(.195,.257,.262),bricks[(j+2*side)%5],.027,lean=-a*side+pi*.5)
    for i in range(4):
        for j in range(4):
            block(s,((j-1.5)*.419,1.326,1.677+.351*i),(.407,.115,.342),bricks[(j+2*i)%5])
    block(s,(0,1.263,.11),(1.19,.427,.221),porch)
    for j in range(3):
        dx=j*.04
        s.rod((-.448+dx,1.082+dx,.269+j*.054),(.482-dx,1.293-dx,.324+j*.082),.082,nut,7,smooth=False)
    for j in range(7):
        x=(j-3)*.115
        p=V((x,1.18+(.052 if j%2 else -.036),.357))
        h=.35+.231*(1-abs(x)*2.5)+.111*sin(j*4)
        ply.loft([(p,.134,.097,.79),(p+Z*h*.465+X*.032,.098,.074,1.),(p+Z*h+X*.094,.008,.008,1.)],
                 ['!e3341a',warm,'!ffde56'],6,smooth=False)
    s.block((0,1.4,1.42),(1.89,.67,.185),larch)
    block(s,(0,1.036,1.42),(1.918,.055,.054),brass)
    for side in [-1,1]:
        p=V((side*.676,1.227,1.491))
        ring(s,p,.107,.0,.058,brass,8,.061)
        ring(s,p,.052,.054,.227,cream,8)
        ring(ply,p,.049,.28,.119,warm,6,.009)
        # A pair of brass-trimmed bookcases and a carpet.
        block(s,(side*1.326,1.587,1.848),(.899,.232,1.52),nut)
        for k in range(4):
            block(s,(side*1.326,1.482,1.134+.462*k),(.937,.437,.064),oak)
            if k<3:
                for j in range(6):
                    h=s.rng.uniform(.26,.413)
                    block(s,(side*1.326+(j-2.5)*.116,1.385,1.178+.46*k+h*.5),(.105,.181,h),
                          s.rng.choice([cloth,accent,'b56536','41776a','8c3742','b9954d']))
    block(s,(0,-.477,.025),(1.43,2.17,.018),cloth)
    for side in [-1,1]:
        block(s,(side*.64,-.477,.042),(.054,2.122,.02),accent)
        block(s,(0,-.477+side*.996,.042),(1.318,.053,.02),accent)
    for j in [-1,0,1]:
        block(s,(0,-.477+j*.503,.042),(.315,.315,.02),accent,spin=pi/4)
        block(s,(0,-.477+j*.503,.054),(.218,.218,.013),cloth,spin=pi/4)
    wheel(s,(0,1.168,2.219),.458,.047,brass,19)
    if index==2:star(s,(0,1.156,2.218),.421,gold)
    else:
        s.gem((0,1.131,2.219),.34,-Y,glare,brass)
        for l in range(8):
            theta=TAU*l/8
            p=V((.446*sin(theta),1.117,2.219+.446*cos(theta)))
            block(s,p,(.134,.107,.134),brass,lean=theta)

    for sign in [-1,1]:
        block(s,(sign*1.724,.645,.26),(.415,1.77,.52),oak)
        block(s,(sign*1.715,.645,.528),(.48,1.82,.13),cloth)
    for y in [-1.83,1.83]:
        block(s,(0,y,3.056),(4.636,.33,.24),nut)
        s.face([s.pt(q,plaster,g) for q,g in [((-2.2,y,3.1),.83),((2.2,y,3.1),.96),((0,y,5.12),1.09)]])
        for x in [-1.15,0,1.15]:block(s,(x,y,3.46 if x else 4.),(.15,.28,.76 if x else 1.8),nut)
    # Six courses of deeply overhung shingles plus a copper ridge.
    for sign in [-1,1]:
        for row in range(6):
            x=(row+.5)*.413
            z=5.228-.923*x
            for t in range(6):
                p=V((x*sign,(t-2.5)*.783,z))
                block(s,p,(.67,.8,.149),tint(trim if row==5 else roof,s.rng.uniform(.89,1.14)),lean=.746*sign)
        for y in [-2.34,2.34]:
            timber_beam(s,(0,y,5.24),(sign*2.595,y,2.854),.225,timber)
            timber_beam(s,(0,y,5.24),(sign*2.595,y,2.854),.062,gold,.258)
        block(s,(2.44*sign,0,2.94),(.18,4.86,.22),nut)
        for y in [-2.42,2.42]:
            s.gem((2.438*sign,y,2.933),.157,Y*(1 if y>0 else -1),glare)
    s.block((0,0,5.23),(.36,4.86,.31),bronze,.05)
    block(s,(0,0,5.395),(.193,4.883,.071),brass)
    block(s,(0,-1.851,2.661),(2.38,.448,.23),nut)
    for sign in [-1,1]:
        timber_beam(s,(.89*sign,-1.964,2.24),(.52*sign,-1.964,2.63),.137,timber)
    for j in range(-4,5):
        block(s,(j*.246,-2.28,2.748),(.25,.828,.076),cloth if j%2==0 else cream,tilt=.273)
        block(s,(j*.246,-2.67,2.55),(.251,.064,.17),cloth if j%2==0 else cream)
    s.gem((0,-2.028,3.81),.599,-Y,glare,gold)
    p=V((1.41,1.02,3.44))
    block(s,p+Z*.925,(.58,.65,1.87),stone)
    for z in [.22,.78,1.36,1.78]:block(s,p+Z*z,(.65,.71,.112),nut)
    s.block(p+Z*1.97,(.834,.84,.224),brass)
    output(name+'_house',s,[bake(ply,'HearthWindows')])


def summit(index):
    name,roof,trim,plaster,cloth,accent,glare=sets[index]
    s=begin()
    moving=[]
    for z,w,h,tip,c in [(-.37,2.16,1.03,2.1,stone),(.65,2.12,.28,1.98,bronze),(.91,1.99,4.56,1.488,plaster),
                        (5.465,1.676,.42,1.92,timber),(5.89,1.972,.14,1.93,brass)]:
        ring(s,O,w,z,h,c,12,tip)
    for j in range(12):
        a=TAU*j/12
        u=radial(a)
        timber_beam(s,u*1.936+Z*.88,u*1.476+Z*5.57,.146,nut)
        block(s,u*1.593+Z*5.29,(.47,.18,.69),oak,spin=a,lean=.6)
        if j%2==0:
            p=u*1.756+Z*2.81
            block(s,p,(.3,.756,1.51),nut,spin=a,lean=-.119)
            block(s,p+u*.081,(.185,.485,1.207),glare,spin=a,lean=-.119)
            for k in [-1,0,1]:block(s,p+u*.054+Z*k*.525,(.341,.656,.087),brass,spin=a)
    if index<2:
        # Octagonal lantern room and hip roof.
        ring(s,O,1.677,5.964,2.442,roof,8,1.626)
        ring(s,O,1.924,8.38,.285,brass,8,2.122)
        for k in range(5):
            w=2.25-.382*k
            ring(s,O,w,8.663+k*.361,.408,tint(trim if k==0 else roof,1+k*.08),8,w-.421)
            ring(s,O,w+.054,8.662+k*.361,.068,gold if k==0 else bronze,8)
        for j in range(8):
            a=TAU*(j+.5)/8
            block(s,radial(a)*1.63+Z*7.21,(.228,.214,2.45),timber,a)
        ring(s,O,.159,10.36,.847,brass,8,.04)
        s.orb(Z*10.826,.2,gold,8,4)
    if index==0:
        vane=Sculpt()
        for j in range(4):
            a=j*TAU/4+.41
            q=V((cos(a),0,sin(a)))
            tangent=q.cross(Y)
            timber_beam(vane,q*.22,q*3.06,.145,nut)
            timber_beam(vane,q*.997+tangent*.302,q*3.046+tangent*.81,.091,oak)
            for k in range(5):
                l=1.01+.38*k
                t=.29+.11*k
                vane.face([vane.pt(q*z+tangent*w+Y*.036,cream if k not in [0,4] else cloth,g) for z,w,g in [(l,0,.88),(l+.37,0,1.19),(l+.37,t+.12,.95),(l,t,1.04)]])
                timber_beam(vane,q*l,q*l+tangent*(t+.041),.076,timber)
            timber_beam(vane,q*2.982,q*2.982+tangent*.812,.077,brass)
        s.rod(V((0,-1.28,7.413)),V((0,-2.452,7.413)),.29,bronze,10)
        vane.rod(Y*.268,-Y*.258,.389,brass,10)
        vane.gem(-Y*.27,.253,-Y,teal)
        moving.append(bake(vane,'Sails',V((0,-2.408,7.413))))
    elif index==1:
        center=V((0,-1.932,7.257))
        s.rod(center+Y*.64,center,1.484,bronze,24)
        s.rod(center+Y*.089,center-Y*.071,1.37,ivory,24)
        wheel(s,center-Y*.062,1.321,.084,gold,30)
        wheel(s,center-Y*.092,1.01,.043,nut,30)
        for j in range(12):
            a=TAU*j/12
            q=V((cos(a),0,sin(a)))
            block(s,center+q*1.158-Y*.099,(.201,.063,.148 if j%3==0 else .072),nut,lean=-a)
        for title,length,a,depth in [('Hours',.728,.893,.189),('Minutes',1.011,2.339,.26)]:
            hand=Sculpt()
            q=V((cos(a),0,sin(a)))
            timber_beam(hand,-q*.217,q*length,.108,iron)
            hand.gem(q*(length-.076),.146,-Y,teal,iron)
            moving.append(bake(hand,title,center-Y*depth))
        s.gem(center-Y*.352,.21,-Y,garnet,gold)
        for a in [-1,1]:
            p=V((a*1.912,.074,6.09))
            s.pipe([p-Z*3.,p+Z*.47,p+X*a*.64+Z*.992,p+X*a*.64+Z*1.52],.213,brass,8,smooth=False)
            for z in [1.38,1.61]:ring(s,p+X*a*.64,.29,z,.164,bronze,8)
    else:
        # The lenses float in an open crown, silhouetted against the sky.
        for j in range(8):
            a=j*TAU/8
            p=radial(a)
            block(s,p*1.79+Z*6.45,(.246,.384,1.076),brass,a,lean=.3)
            ring(s,p*1.986,.224,6.79,.76,glare,5,.015)
        for z,w,d,c in [(6.107,1.73,1.321,roof),(6.364,1.45,.785,trim),(6.742,1.03,.28,gold)]:
            ring(s,O,w,z,.39,c,12,d)
        center=V((0,0,8.796))
        s.lathe(center,[(-1.476,.036,None,.6),(-.262,.676,None,.93),(.341,.678,None,1.12),(1.622,.013,None,1.2)],
                ['4d3299','8263f2',glare,'e8fdff'],6,smooth=False)
        for title,r,axis in [('Equator',1.68,V((.73,.3,.54))),('Meridian',2.213,V((.12,.923,.147)))]:
            g=Sculpt()
            wheel(g,O,r,.084,brass if title=='Equator' else gold,40,axis)
            v=axis.cross(X).normalized();u=v.cross(axis).normalized()
            for j in range(6):
                a=TAU*j/6.
                g.orb((u*cos(a)+v*sin(a))*r,.166,glare if j%2 else gold,7,3,smooth=False)
            moving.append(bake(g,title,center))
        for j in [0,1]:
            p=V(((-1)**j*1.87,0,6.784))
            s.loft([(p,.21,.23,.86),(p+Z*1.66,.13,.18,.95),(p+Z*2.237,.01,.01,1.17)],gold,5,smooth=False)
    output(name+'_'+['mill','clock','lens'][index],s,moving)

def milestones():
    s=begin()
    for side in [-1,1]:
        p=V((side*.979,0,0))
        s.block(p+Z*1.15,(.229,.283,2.32),timber)
        for z in [.28,.67,1.96,2.16]:block(s,p+Z*z,(.288,.33,.116),brass)
        block(s,p+Z*.153,(.427,.44,.354),stone)
        timber_beam(s,p+Z*2.197,Z*2.664,.147,oak)
        lamp(s,p-Y*.26+Z*2.226,.128)
        block(s,(0,side*.302,2.446),(2.566,.75,.142),'347260',tilt=-side*.588)
        block(s,(0,side*.599,2.266),(2.616,.09,.09),gold)
    block(s,Z*2.687,(2.63,.12,.126),brass)
    for j in range(6):block(s,(0,0,.855+j*.215),(1.826,.174,.208),tint(oak,.76 if j%2 else .91))
    for z in [.713,2.123]:block(s,Z*z,(2.099,.213,.098),brass)
    for j in range(2):
        # Both sides show die-cut sheets, inked lines and colored wax seals.
        flip=1-2*j
        for x,z,w,h,c in [(-.504,1.466,.458,.783,ivory),(.005,1.335,.441,.604,cream),(.501,1.576,.493,.636,ivory)]:
            q=V((x,-.102*flip,z))
            block(s,q,(w,.048,h),c)
            for k in range(3):
                block(s,q+Z*(.133-k*.085)-Y*flip*.029,(w*(.73-k*.095),.018,.021),nut)
            s.rod(q-Y*flip*.029-Z*.159,q-Y*flip*.072-Z*.159,.075,garnet,7)
        s.gem(-Y*flip*.128+Z*2.389,.22,-Y*flip,teal,gold)
    output('board',s)
    s=begin()
    ring(s,O,.318,-.078,.445,stone,8,.237)
    ring(s,O,.164,.34,2.57,nut,8,.097)
    for z,r in [(.32,.249),(.6,.196),(2.452,.157),(2.66,.288)]:
        ring(s,O,r,z,.115,brass,8,r*.826)
    lamp(s,Z*3.05,.28)
    output('lamp',s)

def fountain():
    s=begin()
    body=Sculpt()
    base='4b6c7c'
    for z,w,h,tip,c in [(-.07,1.421,.19,1.31,base),(.12,1.24,.39,1.32,'6693a1'),(.486,1.391,.08,1.37,brass),(.546,1.224,.014,1.203,river),(.55,.416,.51,.203,base),
                        (1.03,.292,.139,.743,brass),(1.16,.762,.135,.776,'56949e'),(1.282,.804,.086,.796,brass),(1.359,.698,.016,.7,river),(1.363,.218,.36,.128,bronze)]:
        ring(body if z<.546 else s,O,w,z,h,c,16,tip)
    for j in range(8):
        a=j*TAU/8
        u=radial(a)
        s.pipe([u*.67+Z*1.37,u*.842+Z*1.34,u*.96+Z*1.196,u*1.096+Z*.558],[.061,.068,.048,.031],river,6)
        s.gem(u*1.272+Z*.296,.125,u,teal)
    s.lathe(O,[(1.66,.019,None,.67),(2.07,.344,None,.91),(2.265,.346,None,1.153),(2.831,.009,None,1.)],
            ['107897','118cb5',sky,'dbffff'],6,smooth=False)
    wheel(s,Z*2.172,.566,.049,gold,22,V((.248,.6,1)))
    output('fountain',s,[bake(body,'StoneBasin')])


def market():
    s=begin()
    body=Sculpt()
    for side in [-1,1]:
        for y in [-.69,.66]:
            p=V((side*1.76,y,0))
            block(body,p+Z*1.23,(.127,.136,2.52),nut)
            for z in [.15,.95,2.241]:block(body,p+Z*z,(.179,.186,.104),brass)
        block(s,(0,side*.603,2.558),(4.008,1.33,.068),garnet,tilt=-side*.428)
        for j in range(-4,5):
            c=cream if j%2==0 else red
            block(s,(j*.449,side*.612,2.602),(.447,1.368,.087),c,tilt=-side*.428)
            block(s,(j*.449,side*1.23,2.199),(.445,.07,.244),c)
            block(s,(j*.449,side*1.24,2.102),(.404,.09,.062),gold)
        lamp(s,X*side*1.627-Y*.846+Z*1.928,.16)
    block(s,Z*2.924,(4.216,.188,.151),bronze)
    for z in [.113,.86]:body.block((0,-.474,z),(3.656,.983,.164),timber)
    block(body,(0,-.47,.48),(3.368,.804,.67),nut)
    for x in range(-5,6):
        block(body,(x*.301,-.913,.467),(.284,.076,.632),tint(oak,s.rng.uniform(.91,1.13)))
    for i,x in enumerate([-1.13,0,1.13]):
        block(s,(x,-.485,1.048),(1.03,.833,.228),larch)
        block(s,(x,-.48,1.141),(.922,.762,.102),nut)
        for k in range(9):
            p=V((x+(k%3-1)*.26,-.487+(k//3-1)*.204,1.236))
            if i==0:
                s.orb(p,(.146,.107,.147),red,6,3,smooth=False)
                block(s,p+Z*.153,(.139,.067,.044),'81ba53',spin=k)
            if i==1:
                s.orb(p,(.136,.11,.077),'d98d42',6,3,smooth=False)
                block(s,p+Z*.077,(.034,.115,.017),cream,spin=.24)
            if i==2:
                ring(s,p,.084,-.13,.16,'247f7d',6,.047)
                ring(s,p,.039,.024,.178,'63cfd9',6,.032)
                ring(s,p,.049,.202,.058,bronze,6)
        s.gem(V((x,-.983,.50)),.229,-Y,[garnet,warm,teal][i],gold)
    output('market',s,[bake(body,'Counter')])

def party():
    s=begin()
    # Suspended garlands have no collision and are always above mounted dwarves.
    def swag(t):
        return V(((t-.5)*11.6,0,-.726*sin(t*pi)))
    for j in range(20):
        a=swag(j*.05);b=swag((j+1)*.05)
        timber_beam(s,a,b,.039,oak)
        if j in [2,7,12,17]:
            block(s,(a+b)*.5-Z*.1,(.046,.056,.24),brass)
            lamp(s,(a+b)*.5-Z*.303,.15)
        else:
            c=[red,cream,'459979','f4972e','5aa5bb'][j%5]
            tip=(a+b)*.5-Z*(.497 if j%2 else .584)-Y*.112
            s.face([s.pt(q,c,g) for q,g in [(mix(a,b,.121),1.),(mix(a,b,.879),.84),(tip,1.16)]])
            cap=(a+b)*.5-Z*.041
            block(s,cap,(.443,.049,.076),gold)
    output('festoon',s)
    s=begin()
    body=Sculpt()
    for sign in [-1,1]:
        p=V((sign*5.8,6.55,0))
        for z,w,h,c in [(-.13,.361,.52,stone),(.39,.184,4.813,nut),(.39,.245,.137,bronze),(4.614,.289,.183,brass),(5.163,.222,.106,brass)]:
            ring(body,p,w,z,h,c,8)
        lamp(s,p+Z*5.61,.287)
        for j in range(2):
            q=p-Y*(.37+j*.36)
            timber_beam(s,q+Z*3.987,q+Z*4.264,.091,brass)
            lamp(s,q+Z*3.731,.179)
        timber_beam(s,p+Z*4.29,p+Z*4.29-Y*1.11,.132,timber)
        timber_beam(s,p+Z*3.771,p+Z*4.29-Y*.668,.11,bronze)
        for k in range(7):
            q=p+X*sign*(.35+k*.55)
            shrub(s,q,s.rng.uniform(.35,.51),'5d9546',s.rng.choice([red,'ffca55','e272a9','f7f5d6']))
            if k%2==1:
                r=q-X*.285*sign
                block(body,r+Z*.489,(.17,.186,.992),timber)
                block(body,r+Z*.937,(.257,.243,.116),brass)
        for z in [.257,.713]:block(body,p+X*sign*1.768+Z*z,(3.665,.118,.136),oak)
    output('fair',s,[bake(body,'Gateposts')])

def paving():
    s=begin()
    palette=['947873','bba38a','8f7c78','c69d80','998580']
    # Broken paving, large irregular slabs at the margin on the grass.
    for j in range(9):
        r=.59+j*.571
        n=7+j*6
        for i in range(n):
            a=TAU*i/n+j*.331
            q=radial(a)
            if j>6 and s.rng.random()<(j-6)*.24:continue
            block(s,q*r-Z*.048,(.539,.911*TAU*r/n,.133),s.rng.choice(palette),spin=a)
    for row in range(6):
        for k in range(-2,3):
            x=k*.724
            y=5.26+row*.556
            if s.rng.random()>(.86 if row<4 else .6):continue
            block(s,(x,y,-.046),(.692,.536,.132),s.rng.choice(palette),spin=s.rng.uniform(-.055,.055))
    # Inlaid sunburst framing the chest.
    for r in [1.18,1.817]:
        wheel(s,Z*.019,r,.031,brass,36,Z)
    for j in range(12):
        q=radial(j*TAU/12);u=q.cross(Z)
        for side in [-1,1]:
            s.face([s.pt(a+Z*.032,brass,g) for a,g in [(q*1.1,.81),(q*1.486+u*side*.18,.92),(q*(2.179 if j%3==0 else 1.829),1.15)]])
    output('square',s)


def coffer():
    s=begin()
    d=Sculpt()
    block(s,Z*.114,(1.36,.811,.151),nut)
    block(s,Z*.057,(1.316,.757,.096),bronze)
    for hand in [-1,1]:
        for j in range(3):
            z=.251+.129*j
            block(s,(0,hand*.358,z),(1.237,.073,.124),[timber,oak,timber][j])
            block(s,(hand*.596,0,z),(.088,.663,.124),timber)
        block(s,(hand*.63,0,.593),(.082,.739,.065),brass)
        block(s,(0,hand*.362,.592),(1.356,.083,.065),gold)
        for corner in [-1,1]:
            s.block((hand*.614,corner*.351,.117),(.162,.188,.226),bronze)
            block(s,(hand*.604,corner*.348,.396),(.144,.154,.386),brass)
            for z in [.241,.48]:
                s.rod((hand*.598,corner*.42,z),(hand*.598,corner*.44,z),.04,gold,6)
        block(s,(hand*.398,0,.376),(.093,.816,.474),bronze)
        block(s,(hand*.399,0,.366),(.028,.835,.477),gold)
        wheel(s,X*.686*hand+Z*.348,.113,.025,brass,10,X)
    for k in range(63):
        x=s.rng.uniform(-.493,.493)
        y=s.rng.uniform(-.261,.261)
        z=s.rng.uniform(.451,.529)
        ring(s,(x,y,z),.084,.0,.029,s.rng.choice([gold,brass,'!ed9e29']),7)
    s.gem((0,-.398,.411),.231,-Y,teal,gold)
    for x,r,c in [(0,.36,'975227'),(-.624,.41,brass),(.624,.41,brass),(-.395,.389,bronze),(.395,.389,bronze)]:
        for j in range(8):
            a=(j+.5)*pi/8
            p=V((x,-.366+r*cos(a),r*.727*sin(a)))
            block(d,p,(1.31 if not x else .107,.047,.164),tint(c,.81+j*.051),tilt=a)
    for x in [-.594,.594]:
        d.rod((x,-.365,0.),(x*1.108,-.365,0.),.299,bronze,12)
    for x in [-.397,.397]:
        block(d,(x,-.76,.076),(.101,.074,.147),brass)
    block(d,(0,-.365,.009),(1.376,.825,.069),brass)
    block(d,(0,-.764,.113),(.18,.096,.254),gold)
    output('coffer',s,[bake(d,'Lid_Gold',V((0,.366,.631)),.11)])

def gardens():
    s=begin()
    for side in [-1,1]:
        for j in range(7):
            a=(1.65+j*.194)*side
            p=V(((5.3+1.35*abs(math.sin(a)))*side,-5.1*math.cos(a),0))
            if j<3 or j>5:continue
            for k in range(3):
                pos=p+X*s.rng.uniform(-.5,.5)+Y*s.rng.uniform(-.33,.33)
                shrub(s,pos,s.rng.uniform(.19,.44),'3a7143',s.rng.choice(['eff68a','ab4069','f98e30']))
        for j in range(6):
            p=V((side*(5.91+j*.647),5.85,0))
            shrub(s,p,s.rng.uniform(.38,.57),'467b37',s.rng.choice(['9a2753','ffde53','eb9d30']))
        for j in range(9):
            a=.859+j*.141
            p=V((side*(7.76+1.76*math.sin(a)),2.+3.9*math.cos(a),0))
            block(s,p+Z*.184,(.496,.624,.354),'706058',spin=side*a*.21)
            shrub(s,p+Z*.373,s.rng.uniform(.378,.528),'538a4a',s.rng.choice(['ffcd42','f68b73','faf3cc']))
    output('gardens',s)


if __name__=='__main__':
    coffer()
    gardens()
    for region in range(3):
        residence(region)
        summit(region)
    milestones()
    fountain()
    market()
    party()
    paving()
