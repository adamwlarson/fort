"""Fort 37. The Briarhart and Gloamwing. Build with blender -b -P art_source/kiln/vale_creatures.py"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sculpt import *
from thieves import bone, loop

moss = '294848'
sea = '409387'
reed = '8bb55e'
peel = 'df8232'
honey = '!ffb02e'
ivory = 'ffeabb'
violet = '45315b'
indigo = '251e43'
jade = '!6affcb'
bloom = 'aa5da8'

def tuft(s, p, q, tip, width, color, ref=Y):
    s.loft([(p,width*.75,width*.63,.65),(q,width,width*.61,1),
            (mix(q,tip,.55),width*.58,width*.32,1.12),(tip,.003,.004,1.2)],
           color,6,None,ref,smooth=False)

def briarhart():
    s=Sculpt()
    bones=[]
    bone(bones,'body',(0,.18,1.06),(0,-.33,1.14))
    bone(bones,'mane',(0,-.33,1.14),(0,-.53,1.65),'body')
    bone(bones,'skull',(0,-.53,1.65),(0,-.98,1.49),'mane')
    bone(bones,'tail',(0,.66,1.16),(0,1.03,1.43),'body')
    s.bone='body'
    s.loft([((0,-.73,1.06),.15,.23),((0,-.49,1.10),.396,.47),
            ((0,-.13,1.13),.39,.396),((0,.25,1.14),.306,.28),
            ((0,.54,1.10),.365,.33),((0,.79,1.14),.245,.25),((0,.86,1.14),.078,.09)],
           [coal,moss,moss,moss,moss,sea,moss],12,Y)
    for side in [-1,1]:
        for j in range(5):
            y=.01+.135*j
            s.orb((side*(.368-.011*j),y,1.216+.07*sin(j*1.7)),(.023,.045,.044),reed if j%2 else honey,7,4)
        for j in range(3):
            y=j*.22-.402
            tuft(s,(side*.14,y,1.38),(side*.25,y+.06,1.474),(side*.38,y+.39,1.38),.135,[sea,moss,sea][j])
    s.bone='tail'
    for i in [-1,0,1]:
        tuft(s,(0,.68,1.17),(i*.088,.91,1.326),(i*.24,1.06,1.55-abs(i)*.15),.121,peel if i else ivory,X)
    s.bone='mane'
    s.loft([((0,-.39,.77),.19,.24),((0,-.44,1.14),.4,.41),
            ((0,-.457,1.47),.334,.33),((0,-.56,1.79),.2,.17)],moss,12)
    for side in [-1,1]:
        for i in range(4):
            p=V((side*.18,-.57,1.56-i*.139))
            tuft(s,p,p+V((side*.11,-.027,.04)),p+V((side*(.29-.033*i),.27,.24)),.155,
                 ['cc5929','e69137','c74a33','893536'][i])
            tuft(s,p,p+V((side*.101,-.119,-.06)),p+V((side*(.298-.035*i),-.038,-.31)),.154,
                 ['e9913b','b8442a','ec7c27','a42d2f'][i],X)
    for j in range(4):
        tuft(s,(0,-.35,1.64-j*.088),(0,-.16+j*.107,1.79-j*.076),
             (0,.08+j*.115,1.98-j*.122),.14,peel if j%2 else 'ac482b',X)
    for sign in [-1,1]:
        s.pipe([(sign*.334,-.38,1.30),(sign*.366,-.62,1.18),
                (sign*.236,-.80,1.056),(0,-.863,.989)],.046,brass,7)
    s.gem((0,-.859,1.001),.169,jewel=honey)
    tuft(s,(0,-.67,1.09),(0,-.716,.88),(0,-.772,.655),.154,ivory,X)
    s.bone='skull'
    s.orb((0,-.712,1.654),(.317,.323,.267),coal)
    # Bone-white split skull, a dark nose and two bright tear-shaped eyes.
    s.loft([((0,-.625,1.75),.241,.133),((0,-.78,1.746),.322,.185),
            ((0,-.912,1.677),.279,.201),((0,-1.011,1.562),.15,.129),
            ((0,-1.111,1.416),.118,.103),((0,-1.125,1.369),.112,.066)],
           [shard,ivory,ivory,ivory,'edc994',clay],10,-Y,smooth=False)
    s.orb((0,-1.16,1.41),(.125,.076,.071),ink,9,4)
    s.gem((0,-.956,1.771),.09,jewel=jade)
    for sign in [-1,1]:
        s.bone='skull'
        def p(x,y,z):return V((sign*x,y,z))
        tuft(s,p(.168,-.6,1.724),p(.35,-.573,1.797),p(.615,-.511,1.885),.099,sea,Z)
        tuft(s,p(.196,-.64,1.724),p(.35,-.621,1.797),p(.552,-.578,1.851),.059,'f98a47',Z)
        for r,c,depth in [(.11,ink,.0),(.06,honey,.081)]:
            s.loft([(p(.072,-1.018-depth,1.601),.006,.001),
                    (p(.168,-.966-depth,1.619),r*.78,r,1.08),
                    (p(.238,-.922-depth,1.684),r*.59,r*.69),
                    (p(.314,-.841-depth,1.759),.005,.004)],c,7,None,Z)
        tuft(s,p(.08,-.943,1.715),p(.197,-.967,1.738),p(.371,-.842,1.861),.075,ivory,Z)
        tuft(s,p(.23,-.82,1.589),p(.208,-.883,1.539),p(.191,-.951,1.33),.071,ivory,X)
        # Sweeping forked crown with ember-coloured tips and a contrasting rear tine.
        def branch(pts,widths):
            s.pipe([p(*pt) for pt in pts],widths,[bronze]+[peel]*(len(pts)-3)+[gold,honey],8,smooth=False)
        branch([(.165,-.57,1.807),(.252,-.526,2.014),(.46,-.521,2.149),(.721,-.515,2.174),
                (.912,-.606,2.333),(.969,-.715,2.526)],[.113,.088,.07,.062,.042,.008])
        branch([(.349,-.544,2.055),(.361,-.642,2.243),(.294,-.696,2.403),(.328,-.762,2.486)],
               [.064,.055,.036,.004])
        branch([(.657,-.511,2.157),(.671,-.62,2.327),(.6,-.684,2.526),(.679,-.72,2.729)],
               [.074,.062,.042,.005])
        branch([(.442,-.554,2.111),(.522,-.316,2.148),(.699,-.124,2.145),(.79,.07,2.289)],
               [.073,.061,.037,.005])
        for front in (True,False):
            f=('F' if front else 'B')+('L' if sign<0 else 'R')
            hip=p(.239,-.44 if front else .493,1.123)
            knee=p(.262,-.331 if front else .226,.669)
            ankle=p(.255,-.443 if front else .569,.275)
            hoof=p(.248,-.447 if front else .524,.102)
            for key,parent,a,b,r in [('shoulder','mane' if front else 'body',hip,knee,.171),
                                      ('shin','shoulder'+f,knee,ankle,.082),('pastern','shin'+f,ankle,hoof,.064)]:
                s.bone=key+f;bone(bones,s.bone,a,b,parent)
                s.loft([(a,r*.85,r*.89),(mix(a,b,.24),r,r*1.16),(mix(a,b,.72),r*.72,r*.77),
                        (b,r*.54,r*.62)],moss if key=='shoulder' else coal,8,None,X)
                if key=='shin':
                    s.rod(mix(a,b,.21),mix(a,b,.31),.086,brass,8)
                    s.rod(mix(a,b,.37),mix(a,b,.431),.079,honey,8)
                    tuft(s,mix(a,b,.06),mix(a,b,.35)+Y*.059,mix(a,b,.67)+Y*.145,.067,sea,X)
            s.orb(ankle,(.067,.072,.072),coal,8,4)
            s.bone='hoof'+f;bone(bones,s.bone,hoof,hoof-Y*.138,'pastern'+f)
            s.loft([(hoof-Y*.063-Z*.1,.103,.128), (hoof-Y*.054-Z*.059,.114,.136),
                    (hoof+Z*.036,.076,.078)],[bronze,peel,ink],8,smooth=False)
    return s,bones

def hart_moves(arm):
    an=Animator(arm)
    an.clip('Idle',50,{'mane':loop(50,[(0,0,0),(-3,0,0),(0,0,0)]),
                       'skull':loop(50,[(0,0,0),(0,0,0),(-6,6,14),(0,0,0)]),
                       'tail':loop(50,[(0,0,0),(-9,0,14),(0,0,-12),(0,0,0)])})
    # Diagonal pairs step together in a trot. The foreleg folds at the knee on recovery.
    n=16
    walk={}
    for end in ['F','B']:
        for side in ['L','R']:
            f=end+side
            shift=0 if f in ['FL','BR'] else 4
            def angles(steps):return loop(n,[(steps[(i+shift)%8],0,0) for i in range(9)])
            walk['shoulder'+f]=angles([-36,-19,0,19,31,41,10,-29] if end=='F' else [-24,-13,1,19,32,24,-21,-38])
            walk['shin'+f]=angles([0,0,0,0,3,18,39,7] if end=='F' else [-7,-5,0,2,0,-41,-14,12])
            walk['pastern'+f]=angles([1,0,-1,-5,0,10,-19,-22] if end=='F' else [-6,-4,-4,-6,-5,21,34,23])
            walk['hoof'+f]=angles([21,18,0,-12,-22,-22,-33,13])
    walk['mane']=loop(n,[(3,0,0),(-4,0,0),(3,0,0),(-4,0,0),(3,0,0)])
    walk['skull']=loop(n,[(-7,0,0),(2,0,0),(-7,0,0),(2,0,0),(-7,0,0)])
    walk['tail']=loop(n,[(0,0,8),(7,0,0),(0,0,-8),(-7,0,0),(0,0,8)])
    an.clip('Walk',n,walk,moves={'body':loop(n,[(0,0,z) for z in [-.028,.086,-.028,.086,-.028]])})
    an.clip('Attack',24,{'mane':[(0,(0,0,0)),(5,(-13,0,0)),(9,(39,0,0)),(19,(30,0,0)),(24,(0,0,0))],
                         'skull':[(0,(0,0,0)),(7,(15,0,0)),(18,(23,0,0)),(24,(0,0,0))]},False)
    an.clip('Hit',8,{'skull':[(0,(0,0,0)),(2,(-22,3,7)),(8,(0,0,0))]},False)
    an.clip('Death',21,{'body':[(0,(0,0,0)),(6,(-16,0,0)),(18,(0,83,0)),(21,(0,74,0))]},
            False,{'body':[(0,(0,0,0)),(6,(0,0,.092)),(18,(0,0,-.69)),(21,(0,0,-.63))]})

def gloamwing():
    s=Sculpt()
    bones=[]
    root=V((0,.02,1.207))
    bone(bones,'body',root,root+Z*.27)
    bone(bones,'mask',(0,-.12,1.34),(0,-.26,1.63),'body')
    bone(bones,'veil',(0,.096,1.076),(0,.35,.643),'body')
    s.bone='body'
    s.orb(root,(.257,.25,.316),indigo)
    for i in range(12):
        d=V((cos(TAU*i/12),sin(TAU*i/12),0))
        start=root+d*.181+Z*.12
        tuft(s,start,start+d*.105+Z*.012,start+d*.246+Z*(.15 if i%2 else -.046),.13,
             'bbd9cc' if i%2 else 'fff3cf',Z)
    s.gem((0,-.261,1.183),.147,jewel=jade)
    s.bone='veil'
    s.loft([((0,.043,1.142),.14,.12),((0,.13,.98),.23,.21),
            ((0,.288,.732),.2,.15),((0,.49,.519),.109,.089),
            ((0,.527,.462),.01,.017)],[violet,bloom,violet,teal,jade],10,-Z)
    for j in range(3):
        y=.167+j*.086
        h=.964-j*.12
        for i in [-1,1]:
            a=V((0,y-.207,h))
            s.pipe([a,a+V((i*.14,.04,.06)),a+V((i*.21,.187,.115))],
                   [.009,.027,.004],gold if j==0 else '889ecb',6)
    s.bone='mask'
    s.orb((0,-.156,1.548),(.258,.237,.214),indigo)
    s.gem((0,-.38,1.629),.076,jewel=jade)
    for sign in [-1,1]:
        def p(x,y,z):return V((sign*x,y,z))
        s.bone='mask'
        for r,col,y in [(.112,bronze,-.317),(.102,teal,-.34),(.069,jade,-.381),(.036,indigo,-.416)]:
            s.orb(p(.149,y,1.536),(r,r*.624,r*1.27),col,10,5,e=.71)
        s.orb(p(.128,-.442,1.579),.022,milk,7,4)
        tuft(s,p(.025,-.315,1.67),p(.18,-.343,1.679),p(.342,-.197,1.801),.069,milk,Z)
        tuft(s,p(.139,-.24,1.424),p(.234,-.234,1.402),p(.362,-.156,1.506),.059,brass,Z)
        points=[p(.103,-.141,1.707),p(.18,-.121,1.89),p(.271,-.159,2.019),
                p(.446,-.202,2.039),p(.52,-.223,1.938)]
        s.pipe(points,[.038,.028,.023,.02,.011],gold,7)
        s.orb(points[-1],(.047,.041,.066),jade,7,4)
        for j in range(4):
            a=mix(points[1],points[2],j*.31)
            tuft(s,a,a+p(.007,.0,.045),a+p(-.024,.013,.128-j*.011),.017,teal,X)
        # Short, tucked forelegs hold the luminous jewel.
        s.bone='body'
        for j in range(3):
            s.pipe([p(.147,-.113,1.22-j*.089),p(.318+j*.018,-.21,1.173-.143*j),
                    p(.157,-.28,1.052-j*.093),p(.071,-.316,1.059-.11*j)],
                   [.049,.06,.029,.009],[indigo,violet,gold,milk],7)
        for upper in [True,False]:
            key=('fan' if upper else 'ribbon')+('L' if sign<0 else 'R')
            origin=p(.185,.058,1.305 if upper else 1.136)
            bone(bones,key,origin,origin+p(.71,.0,.09 if upper else -.327),'body')
            s.bone=key
            # The eyespots and scalloped rims live in the wing topology. Both sides are painted.
            if upper:
                edge=[(.114,1.26),(.3,1.635),(.632,1.976),(1.028,2.162),
                      (1.426,2.19),(1.323,2.03),(1.307,1.898),(1.368,1.82),
                      (1.26,1.734),(1.219,1.642),(1.257,1.546),(1.138,1.497),
                      (1.075,1.424),(1.086,1.336),(.907,1.295),(.819,1.224),(.52,1.169),(.31,1.177)]
                cx,cz=.884,1.717
            else:
                edge=[(.142,1.183),(.481,1.375),(.795,1.363),(.988,1.292),
                      (1.112,1.08),(.994,.979),(.978,.835),(.85,.84),
                      (.752,.77),(.623,.467),(.559,.793),(.4,.747),(.315,.943),(.171,1.013)]
                cx,cz=.713,1.112
            def wing(x,z,y=0.):return p(x,(.063 if upper else .15)+.141*x+y,z)
            layers=[(.057,jade),(.169,teal),(.209,indigo),(.269,indigo),(.329,gold),
                    (.355,indigo),(.462,'5a2d74'),(.754,'5482bc' if upper else '925dac'),
                    (.806,'99f7d2'),(.842,sea),(.91,indigo),(.966,indigo),(1.,'dcb365')]
            prev=[]
            for k,(r,c) in enumerate(layers):
                row=[]
                for i,(x,z) in enumerate(edge):
                    sdepth=-.097*(1-r)
                    xx=cx+(x-cx)*r
                    zz=cz+(z-cz)*r
                    if k<5:
                        # A round eye even where the leading edge runs to a long point.
                        off=V((x-cx,z-cz)).normalized()*r*(.474 if upper else .347)
                        xx,zz=cx+off.x,cz+off.y
                    base=c
                    if i%3==2 and k in [6,7,8]:base=tint(c,.66)
                    row.append(s.pt(wing(xx,zz,sdepth),base))
                if prev:s.link(prev,row,False)
                else:s.face(row)
                prev=row
            for x,z in edge[3:-1:3]:
                q=wing(cx+(x-cx)*.818,cz+(z-cz)*.818,-.027)
                s.orb(q,.024,jade,6,3)
            s.pipe([wing(x,z,-.016) for x,z in edge[:5]],[.036,.048,.041,.022,.005],brass,6)
            if not upper:
                s.pipe([wing(.793,.958),wing(.671,.637),wing(.732,.313),wing(.931,.184)],
                       [.076,.068,.047,.009],[indigo,bloom,sea,jade],8)
                tuft(s,wing(.72,.383),wing(.766,.243),wing(1.028,.143),.07,teal,Z)
    return s,bones

def moth_moves(arm):
    an=Animator(arm)
    for name,n,amp in [('Idle',32,17),('Walk',16,27),('Attack',32,35)]:
        keys={}
        for sign,side in [(1,'R'),(-1,'L')]:
            for i,part in enumerate(['fan','ribbon']):
                if name=='Attack':
                    values=[(0,0,0),(.16,-19,31),(.42,-24,37),(.76,-30,42),(.89,8,-32),(1.,0,0)]
                    keys[part+side]=[(round(t*n),(0,sign*(pitch+i*11 if pitch else 0),sign*fold)) for t,pitch,fold in values]
                else:
                    def angle(j):
                        a=TAU*j/4-.63*i
                        return (0,sign*amp*.46*sin(a),sign*(14+amp*cos(a)))
                    keys[part+side]=loop(n,[angle(j) for j in range(9)])
        keys['body']=loop(n,[(5,0,0),(-7,0,-4),(5,0,0),(-7,0,4),(5,0,0)])
        keys['veil']=loop(n,[(-7,4,0),(16,-8,0),(-7,4,0),(16,8,0),(-7,4,0)])
        keys['mask']=loop(n,[(0,0,0),(6,5,9),(0,0,0),(6,-5,-9),(0,0,0)])
        zvals=[0,.182,.292,.321,0] if name=='Attack' else [0,.077,0,.077,0]
        an.clip(name,n,keys,name!='Attack',{'body':loop(n,[(0,0,z) for z in zvals])})
    an.clip('Hit',7,{'body':[(0,(0,0,0)),(3,(-19,2,0)),(7,(0,0,0))]},False)
    an.clip('Death',22,{'body':[(0,(0,0,0)),(6,(10,-18,4)),(22,(21,73,86))],
                       'fanL':[(0,(0,0,0)),(14,(0,42,-74))],
                       'fanR':[(0,(0,0,0)),(14,(0,-42,74))]},False,
                       {'body':[(0,(0,0,0)),(4,(0,0,.06)),(19,(0,0,-.92)),(22,(0,0,-.88))]})

def build(name):
    rigkit.reset()
    s,bones=briarhart() if name=='briarhart' else gloamwing()
    arm=rigkit.build_armature('Vale_'+name,bones)
    mesh=s.mesh('FiredClay',arm,.196)
    (hart_moves if name=='briarhart' else moth_moves)(arm)
    publish('kiln_'+name,[arm,mesh])

if __name__=='__main__':
    for name in (sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else ['briarhart','gloamwing']):
        build(name)
