"""Kiln Thieves. Broken porcelain over burnt basalt, with four separate motion sets."""
from sculpt import *

def mask(s,at,w,tilt=0,hound=False):
    rot=Matrix.Rotation(tilt,3,'Y')@Matrix.Rotation(.16 if not hound else -.12,3,'X')
    def pt(x,d,z):return V(at)+rot@V((x*(.84+.22*z) if hound else x,-d+(.73*z-.17 if hound else 0),z))*w
    s.orb(pt(0,-.47,.03),(w*.88,w*.63,w*.78),coal,12,7)
    # Chipped square frame. The opening is sunk into the face, never a floating marker.
    outer=[(.0,1.08),(.39,1.23),(.86,.94),(.88,.62),(1.05,.54),(.91,-.04),(.99,-.59),(.61,-.53),(.42,-.86),(.17,-.83),(.02,-1.09),(-.45,-.7),(-.88,-.62),(-.78,-.39),(-1.04,-.22),(-.91,.42),(-.98,.82),(-.48,1.06),(-.27,.88)]
    for i,(x,z) in enumerate(outer):
        j=(i+1)%len(outer)
        def section(a,side):
            u,v=outer[a]; rin=.51/(abs(u)+abs(v))
            q=.028 if a in (0,3,7,12,15,18) else 0
            def vtx(k,depth,c,g):
                f=.55+.62*k if hound else 1
                return s.pt(pt(u*k+v*side*q,depth*f,v*k-u*side*q),c,g)
            return [vtx(rin*.78,.31,ink,.85),vtx(rin,.63,clay,.82),vtx(rin+.055,.67,milk,1),vtx(.93,.41-.12*abs(u),ivory,.87+v*.1),vtx(1,.28-.11*abs(u),ivory,.89),vtx(.98,-.22,clay,.9)]
        a=section(i,1);b=section(j,-1)
        for k in range(5):s.face([a[k],b[k],b[k+1],a[k+1]])
        s.face(a);s.face(b[::-1])
    s.loft([(pt(0,.24,0),.46*w,.46*w),(pt(0,.41,0),.38*w,.38*w),(pt(0,.52,0),.12*w,.12*w)],[hot,hot,core],4,rot@(-Y),rot@X,smooth=False)
    for x,z in ((-.48,.96),(.94,-.18),(-.93,-.2),(.35,-.9)):
        s.pipe([pt(x,.37,z),pt(x*.88+.025,.5,z*.78),pt(x*.61,.62,z*.65)],[w*.027,w*.014,.001],leather,4)
    if hound:
        for i in (-1,1):
            for j in range(3):
                s.loft([(pt(i*.68,-.16,.72-j*.42),w*.35,w*.27),(pt(i*.79,-.92,.95-j*.43),w*.26,w*.25),(pt(i*(1.12-j*.11),-2.34+.28*j,1.65-j*.55),.004,.004)],[ivory,ivory,shard],7,None,X,smooth=False)
def bone(bones,key,a,b,parent=None):
    vec=V(b)-V(a)
    bones.append(dict(name=key,head=a,tail=b,parent=parent,roll=Y if abs(vec.normalized().y)<.8 else Z))
def limb(s,a,b,r,c=coal):
    d=V(b)-V(a)
    s.loft([(V(a)-d*.16,r*.51,r*.55,.8),(mix(a,b,.06),r*.96,r,.95),(mix(a,b,.34),r*1.05,r,1.1),(mix(a,b,.85),r*.78,r*.75),(V(b)+d*.1,r*.58,r*.64,.74)],c,10,d,e=.87)
def paws(s,p,r):
    s.orb(p,(r,r*1.25,r*.62),slate,10,5,e=.75)
    for k in [-1,0,1]:
        toe=V(p)+V((k*.52,-.92+.1*abs(k),-.21))*r
        s.loft([(toe+Y*.36*r,r*.36,r*.41),(toe-Y*.33*r,r*.31,r*.3),(toe-Y*.7*r-Z*.28*r,.008,.006)],[coal,slate,ash],6,-Y,smooth=False)
def hearth_pot(s,brute):
    p=V((0,.17 if brute else .12,1.08 if brute else .878))
    r=.598 if brute else .486
    s.lathe(p,[(-.31,.32,None,.55),(-.135,r*.92,None,.85),(-.021,r*.98,None,1),(.094,r*.91,None,1),(.26,r*.67,None,1)],hot)
    s.lathe(p,[(.09,r*.90,None,1),(.254,r*.716,None,.9),(.328,r*.501,None,1)],clay)
    s.lathe(p,[(-.37,.32,None,.68),(-.29,r*.85,None,.9),(-.15,r,None,1),(-.09,r*1.04,None,1.12)],['39222a',bronze,'704043',brass],20)
    for i in range(12):
        a=i*TAU/12
        def wedge(h,radius,d,c):
            return s.pt(p+V((cos(a+d)*radius,sin(a+d)*radius,h)),c)
        last=None
        for j,(h,rad,c) in enumerate([(-.047,r*1.01,clay),(-.014,r*1.055,shard),(.134,r,ivory),(.274,r*.76,ivory),(.343,r*.51,milk)]):
            edge=[wedge(h+(.016 if i%2==1 else 0),rad,k*.254+.03*sin(j+i),c) for k in (-1,1)]
            if last:s.link(last,edge,False,True)
            last=edge
    s.rod(p+Z*.31,p+Z*.39,.321 if brute else .345,bronze,14)
    s.rod(p+Z*.36,p+Z*.42,.293,brass,14)
    if brute:
        for i in [-1,1]:
            a=p+V((.24*i,0,.21));b=a+V((.119*i,.08,.452+i*.067))
            s.rod(a,b,(.148,.125),iron,12)
            for f,c in [(.32,bronze),(.86,brass)]:
                s.rod(mix(a,b,f),mix(a,b,f+.14),.154,c,12)
            s.rod(b,b+(b-a).normalized()*.019,.105,hot,10)
    else:
        s.rod(p+Z*.41,p+Z*.54,(.11,.17),iron)
        s.rod(p+Z*.54,p+Z*.562,.125,core)
        for i in [-1,1]:
            s.pipe([p+V((i*x,0,z)) for x,z in [(.36,.255),(.59,.24),(.62,.1),(.49,-.04)]],.038,brass)

def biped(role):
    brute=role=='brute';pot=role=='sapper'
    s=Sculpt();bones=[]
    root=(0,0,.55);chest=(0,0,.84);head=(0,-.29,1.07 if not pot else .85)
    bone(bones,'root',root,chest);bone(bones,'mantle',chest,(0,-.1,1.18),'root')
    bone(bones,'mask',head,V(head)+Z*.25,'mantle')
    s.bone='root'
    s.orb((0,.065,.55),(.31,.29,.27) if brute else (.245,.215,.21),coal)
    s.lathe((0,0,0),[(.43,.305,.25,.68),(.52,.31,.28,1),(.59,.27,.24,.73),(.66,.25,.21,.98)],plum,13)
    s.bone='mantle'
    s.loft([((0,.04,.51),.225,.2),((0,.04,.78),.29,.26),((0,0,.95),.45 if brute else .365,.34),((0,.015,1.13),.39,.33),((0,.06,1.29),.18,.16)],coal)
    for i in (-1,1):
        for j in range(3):
            s.loft([((.14*i,.12,1.09),.17,.125),((i*(.31+j*.046),.08,1.185-j*.086),.11,.105),((i*(.48+j*.06),.21,1.28-j*.076),.001,.001)],slate,6,None,Y,smooth=False)
            s.pipe([(i*.06,-.222,.645+.048*j),(i*.15,-.207-.026*j,.67+.052*j),(i*.2,-.137,.734+.064*j)],[.003,.017,.005],hot,5)
    for j in range(3):
        s.loft([((0,-.082, .809+j*.075),.315+j*.051,.321),((0,-.064,.861+j*.08),.378+j*.04,.36),((0,-.04,.932+j*.085),.336+j*.04,.328)], [plum,lilac,plum] if j==2 else [wine,plum,plum],14,V((.17*(j-1),-.36,1)))
    for side in [-1,1]:
        for k in range(3):
            a=V((side*(.28+.058*k),-.10,1.04))
            s.loft([(a,.12,.05),(a+V((side*.11,.07,-.074)),.127,.044),(a+V((side*(.19+.075*k),.3+.083*k,-.35+.088*k)),.006,.003)],[plum,plum,wine],6,None,Y,smooth=False)
    if pot or brute:hearth_pot(s,brute)
    if brute:
        for side in [-1,1]:
            v=V((side*.494,-.01,.928))
            s.orb(v,(.23,.24,.195),slate,11,6,e=.74)
            for j in range(3):
                s.pipe([v+V((side*(.085+.051*j),-.185,.118)),v+V((side*(.04+.066*j),-.231,.035)),v+V((side*(.071+.047*j),-.218,-.061))],[.002,.013,.003],hot,5)
    s.bone='mask'
    mask(s,(0,-.616 if pot else -.457,head[2]+(.057 if pot else .012)),.196 if pot else .246 if brute else .269, .22 if not pot else -.17)
    for side in [-1,1]:
        d='L' if side<0 else 'R'
        hip=(side*.16,.04,.54);knee=(side*.318,-.11,.315);ankle=(side*.33,.055,.119)
        shoulder=(side*(.446 if brute else .362),0,.93)
        elbow=(side*(.624 if brute else .543),-.089,.61)
        wrist=(side*(.6 if brute else .496),-.376,.29 if brute else .43)
        fist=(side*.55,-.458,.135 if brute else .264)
        bone(bones,'hip'+d,hip,knee,'root');bone(bones,'leg'+d,knee,ankle,'hip'+d)
        bone(bones,'foot'+d,ankle,V(ankle)-Y*.19,'leg'+d)
        bone(bones,'arm'+d,shoulder,elbow,'mantle');bone(bones,'low'+d,elbow,wrist,'arm'+d)
        bone(bones,'fist'+d,wrist,fist,'low'+d)
        s.bone='hip'+d;limb(s,hip,knee,.167 if brute else .126)
        s.bone='leg'+d;limb(s,knee,ankle,.116 if brute else .084,slate)
        s.bone='foot'+d;paws(s,(ankle[0],-.03,.081),.15 if brute else .118)
        s.bone='arm'+d;limb(s,shoulder,elbow,.213 if brute else .122,coal)
        s.bone='low'+d;r=.222 if brute else .131
        limb(s,elbow,wrist,r,slate)
        for j in range(2):
            a=mix(elbow,wrist,.25+j*.29)+X*side*r*.7
            s.loft([(a,r*.52,r*.65),(a+X*side*r*.43,r*.48,r*.53),(a+V((side*r*.86,r*1.1,r*1.14)),.002,.002)],coal,7,None,Y,smooth=False)
        s.pipe([mix(elbow,wrist,k)-Y*r*.72+X*side*r*offset for k,offset in [(.1,.12),(.35,.7),(.41,.38),(.68,.55)]],[.002,.019,.011,.001],hot,5)
        s.rod(mix(elbow,wrist,.74),mix(elbow,wrist,.925),r,plum if brute else coal)
        s.bone='fist'+d
        for j in [-1,1]:
            q=mix(wrist,fist,.57)-Y*r*.804
            s.pipe([q+V((j*r*.15,0,.083)),q+V((j*r*.37,0,.013)),q+V((j*r*.18,0,-.017)),q+V((j*r*.36,0,-.057))],[.001,.008,.011,.001],hot,5)
        s.orb(mix(wrist,fist,.57),(r*.96,r*.85,r*1.16),slate,10,5,e=.72)
        for j in range(3):
            base=V(fist)+X*r*(j-1)*.59
            s.loft([(base+Z*r*.76,r*.31,r*.43),(base-Z*r*.02-Y*r*.13,r*.365,r*.54),(base-Z*r*.51,r*.33,r*.37),(base-Z*r*.66+Y*.049,.016,.016)],[coal,slate,coal,ash],7,-Z)
        limb(s,V(wrist)-X*side*r*.57,V(fist)-X*side*r*1.02-Y*r*.51,r*.37)
    return s,bones


def hound():
    s=Sculpt();bones=[]
    pelvis=(0,.35,.675);chest=(0,-.295,.66);neck=(0,-.52,.71)
    bone(bones,'root',pelvis,chest);bone(bones,'mantle',chest,neck,'root')
    bone(bones,'mask',neck,(0,-.9,.51),'mantle')
    s.bone='root';s.orb((0,.24,.679),(.231,.39,.209),coal)
    s.bone='mantle'
    s.loft([((0,.26,.662),.159,.135),((0,-.056,.686),.21,.228),((0,-.335,.68),.303,.308),((0,-.57,.67),.165,.204)],slate,14,-Y)
    for i in [-1,1]:
        for j in range(3):
            p=V((i*.191,-.36+.12*j,.73+.03*j))
            s.loft([(p,.092,.21),(p+V((i*.05,.13,.054)),.083,.14),(p+V((i*.06,.36,.14)),.002,.003)], [coal,slate,coal],7,Y,smooth=False)
            s.pipe([(i*.21,-.345+j*.145,.58),(i*.19,-.28+j*.14,.56),(i*.15,-.25+j*.15,.636)],[.004,.019,.003],hot,6)
        s.loft([((i*.17,-.47,.79),.13,.077),((i*.31,-.185,.72),.123,.05),((i*.313,.396,.63+i*.053),.005,.005)],[wine,plum,lilac],8,Y)
    s.bone='mask'
    mask(s,(0,-.794,.625),.242,0,True)
    s.pipe([(0,-.667,.501),(0,-.931,.404),(0,-1.068,.353)],[.136,.088,.013],coal)
    for i in [-1,1]:
        for fore in [True,False]:
            suf=('F' if fore else 'B')+('L' if i<0 else 'R')
            hip=(i*.21,-.334 if fore else .345,.666)
            knee=(i*.228,-.235 if fore else .146,.406)
            hock=(i*.235,-.445 if fore else .455,.205)
            foot=(i*.246,-.499 if fore else .392,.067)
            for name,parent,a,b,r in [('up','mantle' if fore else 'root',hip,knee,.14),('leg','up'+suf,knee,hock,.094),('paw','leg'+suf,hock,foot,.06)]:
                s.bone=name+suf;bone(bones,s.bone,a,b,parent);limb(s,a,b,r,coal if name!='leg' else slate)
                if name=='up':
                    s.pipe([mix(a,b,.21)+X*i*.122,mix(a,b,.39)+X*i*.137,mix(a,b,.66)+X*i*.118],[.003,.017,.001],hot,5)
            paws(s,V(foot)-Y*.043,.095)
    tail=[(0,.459,.749),(0,.68,.896),(.052,.925,.925),(.128,1.177,.969),(.171,1.32,1.125),(.135,1.237,1.24),(.076,1.03,1.252)]
    for j in range(3):
        k=2*j;name='tail'+str(j);s.bone=name
        bone(bones,name,tail[k],tail[k+2],'root' if j==0 else 'tail'+str(j-1))
        radius=[.119,.095,.082,.081,.061,.046,.002][k:k+3]
        if j==2:
            s.pipe([V(tail[4])-Z*.028,V(tail[5])+Y*.089,V(tail[6])+Y*.08+Z*.123],[.061,.034,.001],hot,7)
        s.pipe(tail[k:k+3],radius,[coal,slate,hot] if j==0 else [hot,'!ff982b',hot],10)
        if j<2:
            s.pipe([V(tail[k+1])-Z*.037,V(tail[k+2])-Z*.057,V(tail[k+2])+Y*.235+Z*.01],[.066,.043,.001],['!ff4b0d',core,hot],6)
    return s,bones

def loop(n,values):return [(round(i*n/(len(values)-1)),v) for i,v in enumerate(values)]
def track(*rows):return [(f,tuple(v)) for f,*v in rows]
def falls(an,back=86,face=85,low=.17,nose=.17,hold=(),spin=True):
    """Three ways down: thrown on the back, pitched on the face, spun off the feet.
    back/face: how far the body turns. low/nose: height the hips come to rest at. hold: arms that keep hold of something."""
    lift=an.arm.data.bones['root'].head_local.z
    limp={}
    for d,k in [('L',1),('R',-1)]:
        g=.1 if d in hold else 1
        limp['arm'+d]=track((0,0,0,0),(6,-70*g,k*30*g,0),(15,-120*g,k*52*g,0),(22,-112*g,k*58*g,0))
        limp['hip'+d]=track((0,0,0,0),(8,-38,0,0),(16,-14-8*k,0,k*7),(22,-5-7*k,0,k*9))
        limp['leg'+d]=track((0,0,0,0),(8,34,0,0),(16,22+12*k,0,0),(22,9+13*k,0,0))
    head={'mask':track((0,0,0,0),(5,-24,0,0),(14,12,0,14),(17,-9,0,17),(22,0,0,18))}
    an.clip('Death',22,{'root':track((0,0,0,0),(6,-24,15,0),(14,-back-2,10,12),(17,5-back,8,14),(22,-back,7,14)),**head,**limp},False,
            {'root':track((0,0,0,0),(6,0,.16,.05),(14,0,.40,low+.01-lift),(17,0,.42,low+.04-lift),(22,0,.42,low-lift))})
    front={k:[(f,(-a*.5,b,c)) for f,(a,b,c) in v] for k,v in limp.items() if not k.startswith('arm')}
    # Hands go out to break the fall and end up flat on the ground beside the mask.
    for d,k in [('L',1),('R',-1)]:
        g=.35 if d in hold else 1
        front['arm'+d]=track((0,0,0,0),(6,-52*g,k*20*g,0),(12,-96*g,k*24*g,0),(17,-face*.62*g-54*g,k*34*g,0),(24,-face*.62*g-46*g,k*38*g,0))
    an.clip('Death_B',24,{'root':track((0,0,0,0),(5,14,0,0),(9,20,-7,0),(17,face+1,-6,-9),(20,face-5,-5,-11),(24,face,-5,-12)),
            'mask':track((0,0,0,0),(8,26,0,0),(17,-24,0,-20),(24,-14,0,-28)),**front},False,
            {'root':track((0,0,0,0),(5,0,-.05,-.03),(9,0,-.13,-.36*lift),(17,0,-.42,nose+.02-lift),(20,0,-.44,nose+.045-lift),(24,0,-.44,nose-lift))})
    if spin:
        an.clip('Death_C',24,{'root':track((0,0,0,0),(5,-18,0,58),(10,-38,22,150),(17,2-back,16,232),(20,8-back,12,240),(24,2-back,12,242)),**head,
            **{k:[(f,(a*.8,b*1.4,c)) for f,(a,b,c) in v] for k,v in limp.items()}},False,
            {'root':track((0,0,0,0),(5,0,.12,.17),(10,0,.30,.10),(17,0,.46,low+.01-lift),(20,0,.48,low+.04-lift),(24,0,.48,low-lift))})

def animate(arm,role):
    h=role=='emberrunner';b=role=='brute';p=role=='sapper'
    an=Animator(arm)
    idle={'mantle':loop(56,[(0,0,0),(-4,0,0),(0,0,0)]),'mask':loop(56,[(0,-4,0),(0,-4,0),(6,8,-18),(-3,5,-11),(0,-4,0)])}
    if h:
        for j in range(3):idle['tail'+str(j)]=loop(56,[(0,0,0),(8,0,-12),(0,0,0),(-7,0,11),(0,0,0)])
    an.clip('Idle',56,idle)
    n=12 if h else 26 if b else 10 if p else 16
    walk={}; bounce=.062 if not b else .032
    if h:
        # Asymmetric gallop. The hind pair gathers under the ribs, then extends.
        for end in ['F','B']:
            for side in ['L','R']:
                for joint,vals in [('up',[-47,-36,21,46,48,11,-47]),('leg',[13,6,5,-25,14,23,13]),('paw',[-7,17,-14,-9,-34,-29,-7])]:
                    if end=='B':vals=[-x for x in vals]
                    q=1 if side=='L' else 0
                    walk[joint+end+side]=loop(n,[(vals[(j+q)%6],0,0) for j in range(7)])
        for j in range(3):walk['tail'+str(j)]=loop(n,[(d,0,0) for d in [0,-10,0,8,0]])
        walk['root']=loop(n,[(-6,0,0),(4,0,0),(-6,0,0)])
        walk['mantle']=loop(n,[(12,0,0),(-13,0,0),(12,0,0)])
        walk['mask']=loop(n,[(-8,0,0),(7,0,0),(-8,0,0)])
    else:
        for i,d in [(1,'L'),(-1,'R')]:
            for k,vals in [('hip',[-33,2,33,13]),('leg',[9,4,0,36]),('foot',[19,0,-27,-26]),('arm',[25,1,-28,0]),('low',[-8,-30,-22,-5]),('fist',[9,7,-13,1])]:
                g=.56 if b else 1
                walk[k+d]=loop(n,[(g*vals[(j+(2 if i==1 else 0))%4],0,0) for j in range(5)])
        walk['mantle']=loop(n,[(2,7,-11),(-3,0,0),(2,-7,11),(-3,0,0),(2,7,-11)])
        walk['mask']=loop(n,[(-9,1,8),(5,7,0),(-8,-4,-8),(5,7,0),(-9,1,8)])
    an.clip('Walk',n,walk,moves={'root':loop(n,[(0,0,z) for z in [0,bounce,0,bounce,0]])})
    a={'mantle':[(0,(0,0,0)),(5,(-22,3,12)),(8,(24,0,-6)),(12,(16,0,-4)),(19,(0,0,0))],
       'mask':[(0,(0,0,0)),(5,(-12,-15,-9)),(8,(9,0,9)),(19,(0,0,0))]}
    if not h:
        for d,f in [('L',1),('R',1 if b or p else .17)]:
            a['arm'+d]=[(0,(0,0,0)),(5,(-127*f,17,0)),(8,(-64*f,-14,7)),(12,(-32*f,-5,6)),(19,(0,0,0))]
            a['low'+d]=[(0,(0,0,0)),(5,(-36*f,0,0)),(9,(22*f,0,0)),(19,(0,0,0))]
    else:
        for side in ['L','R']:
            a['upF'+side]=[(0,(0,0,0)),(5,(22,0,0)),(8,(-62,0,0)),(19,(0,0,0))]
        a['tail0']=[(0,(0,0,0)),(5,(21,0,0)),(8,(-24,0,0)),(19,(0,0,0))]
    an.clip('Attack',19,a,False,{'root':[(0,(0,0,0)),(5,(0,.086,-.085)),(8,(0,-.207,.024)),(12,(0,-.135,0)),(19,(0,0,0))]})
    an.clip('Hit',7,{'mantle':[(0,(0,0,0)),(2,(-19,7,-10)),(7,(0,0,0))]},False)
    if h:hound_extras(an);return
    if not p:
        # The other fist, thrown across from the opposite shoulder.
        an.clip('Attack_B',19,{'mantle':track((0,0,0,0),(5,-12,-4,34),(8,22,0,-30),(12,16,0,-22),(19,0,0,0)),'mask':track((0,0,0,0),(5,-6,10,-24),(8,4,0,22),(19,0,0,0)),
            'armR':track((0,0,0,0),(5,-34,-52,20),(8,-78,-6,-16),(12,-56,4,-18),(19,0,0,0)),'lowR':track((0,0,0,0),(5,-58,0,0),(8,16,0,0),(12,10,0,0),(19,0,0,0)),
            'armL':track((0,0,0,0),(5,-30,-14,0),(8,34,0,0),(19,0,0,0)),'hipL':track((0,0,0,0),(5,-16,0,0),(8,16,0,0),(19,0,0,0)),'hipR':track((0,0,0,0),(8,-20,0,0),(19,0,0,0))},False,
            {'root':track((0,0,0,0),(5,0,.07,-.05),(8,0,-.20,-.03),(12,0,-.14,0),(19,0,0,0))})
        # Up on the toes, then both fists straight down.
        an.clip('Attack_C',19,{'mantle':track((0,0,0,0),(5,-28,0,0),(8,38,0,0),(12,30,0,0),(19,0,0,0)),'mask':track((0,0,0,0),(5,14,0,0),(8,-26,0,0),(19,0,0,0)),
            **{'arm'+d:track((0,0,0,0),(5,-150,k*16,0),(8,-70,-k*10,0),(12,-38,-k*8,0),(19,0,0,0)) for d,k in (('L',1),('R',-1))},
            **{'low'+d:track((0,0,0,0),(5,-46,0,0),(8,24,0,0),(12,14,0,0),(19,0,0,0)) for d in 'LR'},
            **{'hip'+d:track((0,0,0,0),(5,10,0,0),(8,-26,0,0),(12,-20,0,0),(19,0,0,0)) for d in 'LR'},**{'leg'+d:track((0,0,0,0),(5,4,0,0),(8,34,0,0),(12,26,0,0),(19,0,0,0)) for d in 'LR'}},False,
            {'root':track((0,0,0,0),(5,0,.03,.10 if not b else .05),(8,0,-.13,-.12),(12,0,-.10,-.08),(19,0,0,0))})
    # Anyone carrying a pot comes to rest on it. The Blackthorn ranks are the same bodies, larger.
    size=an.arm.data.bones['root'].head_local.z/(.726 if b else .55 if p else .583)
    falls(an,**({'back':80,'low':.88*size,'face':58,'nose':.60*size,'spin':False} if b else {'back':78,'low':.52*size,'face':62,'nose':.44*size} if p else {'low':.24*size,'face':60,'nose':.40*size}))

def hound_extras(an):
    lift=an.arm.data.bones['root'].head_local.z
    # Snaps sideways instead of pouncing.
    an.clip('Attack_B',19,{'mantle':track((0,0,0,0),(5,-10,0,24),(8,8,0,-26),(12,4,0,-18),(19,0,0,0)),'mask':track((0,0,0,0),(5,-20,-30,34),(8,10,26,-38),(12,4,16,-24),(19,0,0,0)),
        'root':track((0,0,0,0),(5,0,0,8),(8,0,0,-9),(19,0,0,0)),'upFL':track((0,0,0,0),(5,14,0,0),(8,-30,0,0),(19,0,0,0)),'upFR':track((0,0,0,0),(5,24,0,0),(8,-12,0,0),(19,0,0,0)),
        'tail0':track((0,0,0,0),(5,10,0,-34),(9,0,0,38),(19,0,0,0))},False,{'root':track((0,0,0,0),(5,.05,.08,-.06),(8,-.04,-.20,-.02),(12,-.03,-.13,0),(19,0,0,0))})
    curl=lambda g:{**{n+e+s:track((0,0,0,0),(6,a*g,0,0),(15,b*g,0,0),(22,b*g*.9,0,0)) for e in 'FB' for s in 'LR' for n,a,b in [('up',-24 if e=='F' else 24,38 if e=='F' else -34),('leg',20,-46 if e=='F' else 44)]},
        'tail0':track((0,0,0,0),(8,40,0,0),(16,-16,0,20),(22,-24,0,24)),'tail1':track((0,0,0,0),(9,30,0,0),(17,-20,0,22),(22,-18,0,26))}
    # Bowled over sideways, or its forelegs go and it ploughs in on its chin.
    an.clip('Death',22,{'root':track((0,0,0,0),(5,-16,20,0),(13,-6,98,10),(16,-4,84,12),(22,-4,91,12)),'mask':track((0,0,0,0),(6,-26,0,0),(15,14,0,18),(22,8,0,22)),**curl(1)},False,
        {'root':track((0,0,0,0),(5,-.04,.10,.16),(13,-.16,.22,.25-lift),(16,-.18,.24,.29-lift),(22,-.18,.24,.25-lift))})
    an.clip('Death_B',24,{'root':track((0,0,0,0),(5,20,0,0),(11,15,-10,8),(18,8,-86,26),(21,8,-76,28),(24,8,-82,28)),'mask':track((0,0,0,0),(5,-30,0,0),(11,-8,0,-10),(24,4,0,-26)),**curl(-.8)},False,
        {'root':track((0,0,0,0),(5,0,-.12,-.10),(11,0,-.46,-.15),(18,.08,-.66,.27-lift),(21,.09,-.67,.31-lift),(24,.09,-.67,.27-lift))})
    an.clip('Death_C',24,{'root':track((0,0,0,0),(5,-44,0,10),(10,-150,20,30),(17,-184,16,44),(20,-176,10,46),(24,-181,10,46)),'mask':track((0,0,0,0),(8,-30,0,0),(17,20,0,10),(24,12,0,14)),**curl(1.1)},False,
        {'root':track((0,0,0,0),(5,0,.12,.26),(10,0,.30,.24),(17,0,.46,.30-lift),(20,0,.47,.34-lift),(24,0,.47,.30-lift))})
def build(role):
    rigkit.reset()
    s,bones=hound() if role=='emberrunner' else biped(role)
    scale={'brute':1.32,'raider':1.06}.get(role,1.)
    if scale!=1:
        s.v=[v*scale for v in s.v]
        for b in bones:
            for k in ('head','tail'):b[k]=V(b[k])*scale
    arm=rigkit.build_armature('Kiln_'+role,bones)
    model=s.mesh('FiredClay',arm,.21*scale)
    animate(arm,role)
    publish('kiln_'+role,[arm,model])
