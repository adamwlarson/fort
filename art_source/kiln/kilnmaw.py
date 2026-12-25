"""Fort 56. Kilnmaw, the first boss: a raider so greedy it swallowed the oven.
blender -b --factory-startup -P art_source/kiln/kilnmaw.py
Contact frames at 24 a second, which scripts/fort_kilnmaw.gd counts on: Slam 32, Lob 22, Charge_Up 26.
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sculpt import *
from thieves import bone, limb, mask, track, loop
from raidband import Body, plate, cracks, rag, gait, sway, strike, terracotta, pale, rust, night, ember, soot, velvet
SCALE=1.92
C=V((0,.05,0))

def sculpt():
    b=Body(root=(0,.06,.62),chest=(0,.03,1.0),neck=(0,-.24,1.40),head=(0,-.40,1.36),
        hip=(.25,.06,.60),knee=(.36,-.11,.37),ankle=(.37,.05,.14),toe=(.38,-.07,.095),
        shoulder=(.585,-.03,1.25),elbow=(.86,.03,.86),wrist=(.80,-.30,.50),fist=(.78,-.40,.30))
    s=b.s
    s.bone='root'
    s.orb((0,.05,.60),(.42,.38,.27),coal,14)
    s.lathe((0,.05,0),[(.46,.43,.39,.7),(.52,.465,.425,1),(.59,.45,.41,1.05),(.63,.42,.38,.8)],leather,16)
    s.gem((0,-.405,.545),.10,jewel=ember,rim=brass)
    for k in range(-3,4):
        if k:rag(s,(k*.115,-.37+.02*abs(k),.53),(k*.012,-.05,-.05),(k*.012,.02,-.27-.03*(k%2)),.085,[velvet,wine,plum,wine])
        rag(s,(k*.12,.40-.025*abs(k),.54),(k*.012,.07,-.05),(k*.015,.07,-.30-.04*(k%2)),.09,[wine,velvet,wine,wine])
    # ---------------------------------------------------------- the oven it swallowed
    s.bone='mantle'
    rows=[(.58,.43),(.70,.535),(.84,.60),(.98,.62),(1.12,.60),(1.26,.53),(1.38,.42),(1.46,.30)]
    s.lathe(C,[(z,r*.955,r*.90,1) for z,r in rows],hot,18)
    # A sooty hearth plate closes the underside, which shows whenever it rears back or bows.
    s.lathe(C,[(.535,.30,.285,.75),(.555,.41,.39,.9),(.60,.435,.41,1)],iron,18)
    for i in range(len(rows)-1):
        (z0,r0),(z1,r1)=rows[i],rows[i+1]
        n=14
        for k in range(n):
            a=TAU*(k+.5*(i%2))/n;half=TAU/n*.44
            front=abs(math.remainder(a+TAU/4,TAU))
            if 1<=i<4 and front<.42:continue            # the furnace mouth
            tone=[terracotta,rust,terracotta,clay,rust,pale][(k*5+i*2)%6]
            base=[];face=[]
            g=(z1-z0)*.055
            for da,z,r in [(-half,z0+g,r0),(half,z0+g,r0),(half,z1-g,r1),(-half,z1-g,r1)]:
                base.append(s.pt(C+V((cos(a+da)*r*.95,sin(a+da)*r*.90,z)),tone,.7))
            puff=1.015+.018*((k*7+i*3)%4)/3
            for da,z,r in [(-half*.93,z0+g*1.7,r0),(half*.93,z0+g*1.7,r0),(half*.93,z1-g*1.7,r1),(-half*.93,z1-g*1.7,r1)]:
                face.append(s.pt(C+V((cos(a+da)*r*puff,sin(a+da)*r*puff*.945,z)),tone,1.03))
            s.link(base,face,False);s.face(face)
    for z,r in [(.655,.52),(1.19,.595)]:
        s.lathe(C,[(z-.035,r*.99,r*.935,.8),(z-.02,r*1.055,r*.995,1),(z+.02,r*1.055,r*.995,1.1),(z+.035,r*.985,r*.93,.9)],iron,22)
        for k in range(11):
            a=TAU*k/11+.2
            if abs(math.remainder(a+TAU/4,TAU))<.55 and z<1.1:continue
            s.orb(C+V((cos(a)*r*1.06,sin(a)*r*1.0,z)),.024,gold,6,4)
    # Arched furnace mouth, standing proud of the belly.
    F=V((0,-.555,.885))
    def arch(w,h,n=9):
        return [(-w,-h),(w,-h)]+[(w*cos(t),h*.25+w*sin(t)) for t in [pi*j/(n-1) for j in range(n)]]
    prev=None
    for k,d,c,g in [(1.30,.16,iron,.6),(1.34,-.02,iron,.95),(1.26,-.075,bronze,1.05),(1.08,-.08,brass,1.1),(1.0,-.04,night,.8),(.96,.05,ink,.8),(.90,.10,hot,1)]:
        ring=[s.pt(F+V((x*k,d,z*k)),c,g) for x,z in arch(.215,.20)]
        if prev:s.link(ring,prev,False)
        prev=ring
    s.face(prev[::-1])
    for x,z,r in [(-.11,-.13,.075),(.02,-.145,.085),(.13,-.12,.07),(-.04,-.06,.062),(.075,-.05,.055)]:
        s.orb(F+V((x,.045,z)),(r,r*.7,r*.8),[soot,hot,core][int(abs(x*100))%3],7,4)
    for x,h in [(-.09,.13),(.0,.20),(.085,.12)]:
        s.pipe([F+V((x,.05,-.07)),F+V((x+.02,.02,h*.4)),F+V((x-.01,.03,h))],[.055,.04,.002],[hot,ember,core],6,smooth=False)
    # Teeth: broken porcelain set round the arch.
    for j in range(7):
        t=pi*(j+.5)/7;p=F+V((.232*cos(t),-.085,.05+.232*sin(t)));d=V((-cos(t),-.12,-sin(t)))
        s.loft([(p-d*.03,.040,.03),(p+d*.045,.030,.022),(p+d*(.105+.03*(j%2)),.003,.003)],[clay,ivory,milk],5,d,smooth=False)
    # The grate, on a hinge of its own.
    b.bones.append(dict(name='grate',head=F+V((-.235,-.09,-.02)),tail=F+V((.0,-.09,-.02)),parent='mantle',roll=Z))
    s.bone='grate'
    for x in (-.15,-.05,.05,.15):
        s.rod(F+V((x,-.115,-.20)),F+V((x,-.115,.05+math.sqrt(max(0,.215**2-x*x)))),.020,iron,7)
    for z in (-.14,.03):s.rod(F+V((-.235,-.125,z)),F+V((.215,-.125,z)),.024,steel,7)
    for z in (-.14,.03):s.orb(F+V((-.235,-.10,z)),.040,brass,8,4)
    s.gem(F+V((.0,-.14,-.055)),.075,-Y,ember,brass)
    # Three crooked chimneys and a cracked cap.
    s.bone='mantle'
    s.lathe(C,[(1.42,.33,.31,.8),(1.47,.36,.34,1),(1.515,.31,.29,1.05),(1.54,.18,.17,1)],bronze,14,smooth=False)
    for x,y,h,r,lean in STACKS:
        a=V((x,y,1.42));t=V((x+lean,y+.05,1.42+h))
        s.rod(a,t,(r*1.15,r),iron,11)
        for f,c in [(.35,bronze),(.90,brass)]:s.rod(mix(a,t,f),mix(a,t,f+.10),r*1.19,c,11)
        s.rod(t,t+(t-a).normalized()*.02,r*.78,hot,9)
    # Pauldrons of roof tile, chained across the back.
    for side in (-1,1):
        q=V((side*.60,-.02,1.31));s.orb(V((side*.585,-.03,1.24)),(.235,.24,.215),coal,12,7,e=.8)
        for j in range(4):
            out=V((side*.80,0,.60-.24*j)).normalized();p=q+V((side*.062*j,0,-.088*j))
            s.loft([(p-out*.03,.225-.012*j,.155),(p+out*.055,.24-.012*j,.165),(p+out*.115,.205-.012*j,.13),(p+out*.135,.12,.07)],[rust,terracotta,pale if j==1 else terracotta,rust],8,out,Y,e=.7,smooth=False)
        for j in range(3):
            p=q+V((side*(-.02+.085*j),-.09+.10*j,.12-.05*j))
            s.loft([(p,.058,.045),(p+V((side*.05,.03,.13)),.042,.03),(p+V((side*.13,.11,.27-.04*j)),.003,.003)],[clay,ivory,milk],6,None,X,smooth=False)
    # ------------------------------------------------------------------ the face
    s.bone='mask'
    s.loft([((0,-.22,1.40),.25,.22),((0,-.36,1.42),.25,.23),((0,-.50,1.42),.20,.20)],coal,12,-Y)
    mask(s,(0,-.60,1.42),.262,-.10)
    for side in (-1,1):
        for j in range(3):
            p=V((side*(.13+.085*j),-.42+.03*j,1.60-.045*j))
            s.pipe([p,p+V((side*(.06+.05*j),-.01,.12)),p+V((side*(.13+.075*j),-.06,.23-.045*j)),p+V((side*(.12+.09*j),-.16,.32-.06*j))],[.062-.010*j,.050-.008*j,.030,.002],[bronze,ivory,ivory,milk],7,smooth=False)
        # Jaw of hooked shards.
        for j in range(2):
            p=V((side*(.07+.10*j),-.63+.04*j,1.19+.025*j))
            s.pipe([p,p+V((side*.03,-.06,-.07)),p+V((side*.02,-.13,-.02))],[.036,.026,.002],[clay,ivory,milk],6,smooth=False)
    s.pipe([(-.24,-.44,1.21),(0,-.55,1.155),(.24,-.44,1.21)],[.05,.065,.05],iron,7)
    # ------------------------------------------------------------------ limbs
    b.legs(.205,.165,.185)
    b.arms(.195,.185,.225,cuff=iron)
    for side in (-1,1):
        d='L' if side<0 else 'R'
        e,w,f=[b.at(k,side) for k in ('elbow','wrist','fist')]
        s.bone='low'+d
        for k in (.60,.90):s.rod(mix(e,w,k),mix(e,w,k+.07),.225,brass,11)
        s.pipe([mix(e,w,.1)-Y*.16,mix(e,w,.25)-Y*.185+X*side*.05,mix(e,w,.38)-Y*.185-X*side*.02,mix(e,w,.5)-Y*.175+X*side*.03],[.004,.022,.018,.003],hot,5)
        for j in range(3):
            p=mix(e,w,.08+.20*j)+X*side*.13+Y*.06
            s.loft([(p,.075,.085),(p+V((side*.10,.05,.05)),.055,.06),(p+V((side*.21,.15,.15)),.003,.003)],[slate,coal,ash],6,None,Y,smooth=False)
        s.bone='fist'+d
        # Bricks bound to the knuckles.
        for j in (-1,0,1):s.block(f+V((j*.135,-.155,.03)),(.125,.13,.20),[terracotta,pale,rust][(j+1+(side>0))%3],.022,tilt=.15)
        s.rod(f+V((-.23,-.16,.03)),f+V((.23,-.16,.03)),.03,iron,7)
        s.bone='leg'+d
        k,a=b.at('knee',side),b.at('ankle',side)
        s.loft([(mix(k,a,-.10)-Y*.06,.165,.16),(mix(k,a,.45)-Y*.07,.185,.185),(mix(k,a,.95)-Y*.04,.17,.185)],[steel,iron,night],9,None,X,smooth=False)
        s.gem(k+V((0,-.185,0)),.095,jewel=ember,rim=brass)
    return s,b.bones

STACKS=[(-.20,.13,.34,.098,-.07),(.18,.17,.45,.108,.06),(.0,.32,.24,.080,.0)]

def move(an):
    both=lambda **kw:{k+d:v for k,v in kw.items() for d in 'LR'}
    def pair(name,rows):
        """rows: frame,x,y,z for the right side; y and z mirror on the left."""
        return {name+'R':rows,name+'L':[(f,x,-y,-z) for f,x,y,z in rows]}
    an.clip('Idle',60,{'mantle':sway(60,[(0,0,0),(-4,0,2),(0,0,0),(-4,0,-2)]),'mask':sway(60,[(0,0,0),(6,7,14),(0,0,0),(6,-7,-14)]),
        'armL':sway(60,[(0,0,0),(-7,0,0)]),'armR':sway(60,[(0,0,0),(-7,0,0)]),'grate':sway(60,[(0,0,0),(0,0,-7),(0,0,0),(0,0,-4)])})
    # A rolling stamp. The belly swings a beat behind the hips.
    n=30;w=gait(n,.62,arm=(26,2,-26,0),low=(-34,-34,-46,-30))
    w['mantle']=loop(n,[(9,9,-9),(3,0,-2),(9,-9,9),(3,0,2),(9,9,-9)]);w['mask']=loop(n,[(-9,-7,7),(2,0,0),(-9,7,-7),(2,0,0),(-9,-7,7)])
    w['grate']=loop(n,[(0,0,0),(0,0,-12),(0,0,0),(0,0,-12),(0,0,0)])
    an.clip('Walk',n,w,moves={'root':loop(n,[(.05,0,-.04),(.02,0,.05),(-.05,0,-.04),(-.02,0,.05),(.05,0,-.04)])})
    # Ordinary blows land on frame 8 like everyone else's.
    strike(an,'Attack',22,{'mantle':[(0,0,0,0),(5,-10,-4,34),(8,24,0,-32),(13,17,0,-24),(22,0,0,0)],'mask':[(0,0,0,0),(5,-4,8,-24),(8,2,0,24),(22,0,0,0)],
        'armR':[(0,0,0,0),(5,-40,-46,18),(8,-80,-4,-18),(13,-54,4,-14),(22,0,0,0)],'lowR':[(0,0,0,0),(5,-52,0,0),(8,12,0,0),(22,0,0,0)],
        'hipL':[(0,0,0,0),(8,14,0,0),(22,0,0,0)],'hipR':[(0,0,0,0),(8,-18,0,0),(22,0,0,0)]},{'root':[(0,0,0,0),(5,0,.12,-.05),(8,0,-.30,-.05),(13,0,-.2,0),(22,0,0,0)]})
    strike(an,'Attack_B',22,{'mantle':[(0,0,0,0),(5,-10,4,-34),(8,24,0,32),(13,17,0,24),(22,0,0,0)],'mask':[(0,0,0,0),(5,-4,-8,24),(8,2,0,-24),(22,0,0,0)],
        'armL':[(0,0,0,0),(5,-40,46,-18),(8,-80,4,18),(13,-54,-4,14),(22,0,0,0)],'lowL':[(0,0,0,0),(5,-52,0,0),(8,12,0,0),(22,0,0,0)],
        'hipR':[(0,0,0,0),(8,14,0,0),(22,0,0,0)],'hipL':[(0,0,0,0),(8,-18,0,0),(22,0,0,0)]},{'root':[(0,0,0,0),(5,0,.12,-.05),(8,0,-.30,-.05),(13,0,-.2,0),(22,0,0,0)]})
    # Both fists go up, hang there long enough to run from, and come down on 32.
    strike(an,'Slam',58,{'mantle':[(0,0,0,0),(12,-18,0,0),(20,-32,0,0),(27,-36,0,0),(32,38,0,0),(38,33,0,0),(46,30,0,0),(58,0,0,0)],
        'mask':[(0,0,0,0),(12,-8,0,0),(24,16,0,0),(28,20,0,0),(32,-34,0,0),(40,-22,0,10),(46,-22,0,-10),(58,0,0,0)],
        **pair('arm',[(0,0,0,0),(12,-92,-14,0),(20,-158,-16,0),(27,-168,-16,0),(32,-65,8,0),(38,-59,8,0),(46,-54,6,0),(58,0,0,0)]),
        **both(low=[(0,0,0,0),(12,-30,0,0),(20,-34,0,0),(27,-44,0,0),(32,-6,0,0),(46,-8,0,0),(58,0,0,0)],
               hip=[(0,0,0,0),(12,-8,0,0),(22,8,0,0),(27,10,0,0),(32,-36,0,0),(46,-30,0,0),(58,0,0,0)],leg=[(0,0,0,0),(12,14,0,0),(27,0,0,0),(32,46,0,0),(46,40,0,0),(58,0,0,0)]),
        'grate':[(0,0,0,0),(27,0,0,-10),(32,0,0,-58),(36,0,0,-10),(40,0,0,-30),(46,0,0,0),(58,0,0,0)]},
        {'root':[(0,0,0,0),(12,0,.05,-.06),(22,0,.10,.10),(27,0,.12,.13),(32,0,-.24,-.16),(35,0,-.22,-.11),(46,0,-.18,-.11),(58,0,0,0)]})
    # Sucks in a breath, then heaves coals out of its own belly.
    strike(an,'Lob',46,{'mantle':[(0,0,0,0),(9,22,0,0),(16,28,0,0),(22,-34,0,0),(28,-26,0,0),(46,0,0,0)],'mask':[(0,0,0,0),(9,-10,0,0),(16,-18,0,0),(22,28,0,0),(28,18,0,0),(46,0,0,0)],
        **pair('arm',[(0,0,0,0),(9,-34,10,0),(16,-44,22,0),(22,22,-52,0),(28,16,-44,0),(46,0,0,0)]),
        **both(low=[(0,0,0,0),(9,-46,0,0),(16,-66,0,0),(22,-8,0,0),(46,0,0,0)],hip=[(0,0,0,0),(16,-26,0,0),(22,4,0,0),(46,0,0,0)],leg=[(0,0,0,0),(16,36,0,0),(22,4,0,0),(46,0,0,0)]),
        'grate':[(0,0,0,0),(10,0,0,-8),(18,0,0,-14),(21,0,0,-128),(34,0,0,-120),(40,0,0,-20),(43,0,0,-34),(46,0,0,0)]},
        {'root':[(0,0,0,0),(16,0,.04,-.14),(22,0,-.08,.09),(28,0,-.03,.02),(46,0,0,0)]})
    # Head down, one foot raking the ground twice.
    strike(an,'Charge_Up',26,{'mantle':[(0,0,0,0),(7,30,0,8),(26,38,0,0)],'mask':[(0,0,0,0),(7,-26,0,-8),(26,-30,0,0)],
        **pair('arm',[(0,0,0,0),(8,34,-20,0),(26,48,-26,0)]),**both(low=[(0,0,0,0),(8,-40,0,0),(26,-52,0,0)]),
        'hipR':[(0,0,0,0),(5,-34,0,0),(10,36,0,0),(15,-34,0,0),(20,36,0,0),(26,16,0,0)],'legR':[(0,0,0,0),(5,42,0,0),(10,10,0,0),(15,42,0,0),(20,10,0,0),(26,16,0,0)],
        'hipL':[(0,0,0,0),(7,-22,0,0),(26,-28,0,0)],'legL':[(0,0,0,0),(7,30,0,0),(26,38,0,0)]},{'root':[(0,0,0,0),(8,0,.10,-.12),(26,0,.16,-.15)]})
    n=12;w=gait(n,1.05,arm=None,low=None)
    for k in ('mantle','mask'):w[k]=loop(n,[(38 if k=='mantle' else -30,z*.5,z) for z in (-9,0,9,0,-9)])
    for d,q in (('L',-1),('R',1)):
        w['arm'+d]=loop(n,[(48,-26*q,0),(40,-24*q,0),(48,-26*q,0)]);w['low'+d]=loop(n,[(-52,0,0),(-44,0,0),(-52,0,0)])
    w['grate']=loop(n,[(0,0,0),(0,0,-26),(0,0,-4),(0,0,-26),(0,0,0)])
    an.clip('Charge',n,w,moves={'root':loop(n,[(0,0,z) for z in (-.15,.02,-.15,.02,-.15)])})
    # Rings its own bell on whatever it hit. The grate hangs open for as long as it sits there.
    strike(an,'Stagger',84,{'mantle':[(0,38,0,0),(4,-34,0,12),(10,-14,0,-8),(17,-22,0,6),(30,-16,8,-8),(44,-16,-8,8),(58,-16,8,-8),(70,-14,0,0),(84,0,0,0)],
        'mask':[(0,-30,0,0),(4,34,0,0),(11,8,0,-26),(20,14,16,20),(32,10,-16,-20),(46,12,16,20),(60,10,-14,-16),(70,-8,0,0),(84,0,0,0)],
        **pair('arm',[(0,48,-26,0),(4,-46,-50,0),(12,-6,-26,0),(30,0,-20,0),(58,0,-22,0),(72,-14,-6,0),(84,0,0,0)]),
        **both(low=[(0,-52,0,0),(6,-10,0,0),(30,-4,0,0),(84,0,0,0)],hip=[(0,0,0,0),(8,-64,0,0),(16,-74,0,0),(64,-74,0,0),(84,0,0,0)],leg=[(0,0,0,0),(8,40,0,0),(16,28,0,0),(64,28,0,0),(84,0,0,0)]),
        'grate':[(0,0,0,0),(5,0,0,-150),(10,0,0,-126),(16,0,0,-140),(66,0,0,-136),(74,0,0,-10),(77,0,0,-26),(80,0,0,0),(84,0,0,0)]},
        {'root':[(0,0,0,-.1),(4,0,.18,.04),(12,0,.24,-.30),(16,0,.24,-.27),(64,0,.24,-.29),(84,0,0,0)]})
    strike(an,'Roar',54,{'mantle':[(0,0,0,0),(10,26,0,0),(18,-30,0,0),(24,-34,4,4),(30,-32,-4,-4),(36,-34,4,4),(42,-28,0,0),(54,0,0,0)],
        'mask':[(0,0,0,0),(10,-6,0,0),(18,-24,0,0),(24,-28,0,10),(30,-26,0,-10),(36,-28,0,10),(42,-20,0,0),(54,0,0,0)],
        **pair('arm',[(0,0,0,0),(10,-40,16,0),(18,-34,-72,0),(26,-40,-78,0),(34,-34,-74,0),(42,-30,-66,0),(54,0,0,0)]),
        **both(low=[(0,0,0,0),(10,-60,0,0),(18,-34,0,0),(42,-30,0,0),(54,0,0,0)],hip=[(0,0,0,0),(10,-24,0,0),(18,-4,0,0),(54,0,0,0)],leg=[(0,0,0,0),(10,34,0,0),(18,8,0,0),(54,0,0,0)]),
        'grate':[(0,0,0,0),(12,0,0,0),(18,0,0,-120),(24,0,0,-96),(30,0,0,-122),(36,0,0,-98),(44,0,0,-8),(54,0,0,0)]},
        {'root':[(0,0,0,0),(10,0,.03,-.12),(18,0,-.04,.05),(42,0,-.02,.03),(54,0,0,0)]})
    an.clip('Hit',7,{'mantle':[(0,(0,0,0)),(2,(-9,4,-6)),(7,(0,0,0))],'mask':[(0,(0,0,0)),(3,(-16,0,9)),(7,(0,0,0))]},False)
    # Clutches the oven, drops to its knees, and goes over on its face. The mouth bursts on frame 30.
    strike(an,'Death',64,{'root':[(0,0,0,0),(30,-4,0,0),(38,-14,0,0),(52,62,0,-6),(56,58,0,-7),(64,61,0,-7)],
        'mantle':[(0,0,0,0),(6,-24,0,14),(14,30,0,-6),(24,34,0,6),(30,-36,0,0),(38,-24,0,0),(52,12,0,0),(64,10,0,0)],'mask':[(0,0,0,0),(6,-30,0,20),(14,24,0,-10),(24,30,0,10),(30,-34,0,0),(38,-10,0,16),(52,-24,0,24),(64,-18,0,26)],
        **pair('arm',[(0,0,0,0),(6,-30,-50,0),(14,-52,26,0),(24,-56,28,0),(30,-30,-78,0),(38,-20,-60,0),(52,-104,-34,0),(64,-98,-38,0)]),
        **both(low=[(0,0,0,0),(14,-74,0,0),(24,-78,0,0),(30,-10,0,0),(64,-6,0,0)],hip=[(0,0,0,0),(14,-20,0,0),(24,-8,0,0),(38,-6,0,0),(52,-30,0,0),(64,-28,0,0)],leg=[(0,0,0,0),(14,44,0,0),(24,82,0,0),(38,84,0,0),(52,52,0,0),(64,50,0,0)]),
        'grate':[(0,0,0,0),(12,0,0,-20),(18,0,0,-4),(24,0,0,-30),(30,0,0,-160),(64,0,0,-150)]},
        {'root':[(0,0,0,0),(6,0,.10,0),(14,0,.05,-.10),(24,0,.0,-.27),(38,0,.06,-.27),(52,0,-.34,-.17),(55,0,-.35,-.13),(64,0,-.35,-.17)]})

def build():
    rigkit.reset()
    s,bones=sculpt()
    s.v=[v*SCALE for v in s.v]
    for b in bones:
        for k in ('head','tail'):b[k]=V(b[k])*SCALE
    arm=rigkit.build_armature('Kiln_kilnmaw',bones)
    model=s.mesh('FiredClay',arm,.19*SCALE)
    an=Animator(arm);clip=an.clip
    # Offsets are written at sculpt size.
    an.clip=lambda name,n,keys,loop=True,moves=None,scales=None:clip(name,n,keys,loop,{k:[(f,tuple(c*SCALE for c in o)) for f,o in v] for k,v in (moves or {}).items()},scales)
    move(an)
    publish('kiln_kilnmaw',[arm,model])

if __name__=='__main__':build()
