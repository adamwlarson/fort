"""Fort 54. The rest of the raid, in the same broken porcelain and burnt basalt as the Kiln Thieves.
blender -b --factory-startup -P art_source/kiln/raidband.py -- [prowler shieldguard hexer cinderlobber firearcher ashwing bombwing]
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sculpt import *
from thieves import bone, limb, paws, loop, mask, track, falls

moss='3c5a50'; jade='!5dffc4'; mint='!d6fff0'; ember='!ff8a2a'; night='*202639'; velvet='7d1c33'; rust='8f4226'
terracotta='b8593a'; pale='e9c7a0'; orange='d96a24'; soot='241f2c'

def edge(c,g):return tint(c,g)

class Body:
    """A two-legged raider from a handful of joints. +X joints are mirrored unless a side is given."""
    def __init__(self,**joints):
        self.s=Sculpt();self.bones=[];self.j=joints
        for name,a,b,parent in [('root','root','chest',None),('mantle','chest','neck','root'),('mask','head',None,'mantle')]:
            bone(self.bones,name,joints[a],joints[b] if b else V(joints[a])+Z*.25,parent)
    def at(self,name,side):
        own=self.j.get(name+('L' if side<0 else 'R'))
        if own is not None:return V(own)
        p=V(self.j[name]);return V((p.x*side,p.y,p.z))
    def legs(self,thigh,shin,foot,upper=coal,lower=slate):
        s=self.s
        for side in (-1,1):
            d='L' if side<0 else 'R'
            hip,knee,ankle,toe=[self.at(k,side) for k in ('hip','knee','ankle','toe')]
            bone(self.bones,'hip'+d,hip,knee,'root');bone(self.bones,'leg'+d,knee,ankle,'hip'+d);bone(self.bones,'foot'+d,ankle,toe,'leg'+d)
            s.bone='hip'+d;limb(s,hip,knee,thigh,upper)
            s.bone='leg'+d;limb(s,knee,ankle,shin,lower)
            s.bone='foot'+d
            if (ankle-toe).length>.16:limb(s,ankle,toe+Z*.02,shin*.72,lower)
            paws(s,toe,foot)
    def arms(self,upper,low,hand,up=coal,lo=slate,cuff=None):
        s=self.s
        for side in (-1,1):
            d='L' if side<0 else 'R'
            shoulder,elbow,wrist,fist=[self.at(k,side) for k in ('shoulder','elbow','wrist','fist')]
            bone(self.bones,'arm'+d,shoulder,elbow,'mantle');bone(self.bones,'low'+d,elbow,wrist,'arm'+d);bone(self.bones,'fist'+d,wrist,fist,'low'+d)
            s.bone='arm'+d;limb(s,shoulder,elbow,upper,up)
            s.bone='low'+d;limb(s,elbow,wrist,low,lo)
            if cuff:
                s.rod(mix(elbow,wrist,.52),mix(elbow,wrist,.98),(low*.94,low*1.16),cuff,9)
            s.bone='fist'+d
            s.orb(fist,(hand,hand*1.08,hand*.96),slate,9,5,e=.76)
            out=(fist-wrist).normalized()
            for k in (-1,0,1):
                p=fist+X*k*hand*.58+out*hand*.3
                s.loft([(p,hand*.33,hand*.36),(p+out*hand*.5-Z*hand*.25,hand*.29,hand*.3),(p+out*hand*.36-Z*hand*.72,hand*.17,hand*.17)],[slate,coal,ash],6,None,X)

def plate(s,pt,outline,rows,back=clay):
    """Fired plate from an outline. rows: (scale, depth, colour, shade), centre first."""
    prev=None
    for k,depth,c,g in rows:
        ring=[s.pt(pt(x*k,depth,z*k),c,g*(.95+.1*((i*7)%3)/2)) for i,(x,z) in enumerate(outline)]
        if prev:s.link(prev,ring,False)
        else:s.face(ring)
        prev=ring
    s.face(prev[::-1])

def slit(s,a,b,r,front,glow=hot,socket=ink):
    """A slanted eye: a dark socket with a lit wedge sitting in it."""
    a,b=V(a),V(b);m=mix(a,b,.55)
    s.pipe([mix(m,a,1.22),m,mix(m,b,1.18)],[.004,r*1.62,.004],socket,7)
    f=V(front)*r*.95
    s.pipe([a+f,m+f*1.1,b+f],[.003,r,.003],glow,6)

def cracks(s,pt,lines,r=.011,c=hot):
    for line in lines:
        s.pipe([pt(*p) for p in line],[r*.25]+[r]*(len(line)-2)+[r*.1],c,4)

def rag(s,a,out,drop,width,c,twist=.0,n=6):
    """Torn cloth: a flat tapering tail."""
    a=V(a);b=a+V(out);t=b+V(drop)
    s.loft([(a,width*.8,width*.34),(b,width,width*.25),(mix(b,t,.55),width*.72,width*.17),(t,.006,.004)],c,n,None,X,angle=twist,smooth=False)

def split(s,start,choose):
    """Re-bind everything sculpted since `start`, one bone per vertex, chosen by position."""
    fresh=range(start,len(s.v))
    for key in list(s.groups):s.groups[key]=[i for i in s.groups[key] if i<start]
    for i in fresh:s.groups.setdefault(choose(s.v[i]),[]).append(i)
    for key in [k for k in s.groups if not s.groups[k]]:del s.groups[key]

# ------------------------------------------------------------------ the seven

def prowler():
    """Lean, bent-backed knife hand that comes round the open flank."""
    b=Body(root=(0,.10,.80),chest=(0,-.02,1.04),neck=(0,-.18,1.27),head=(0,-.27,1.27),
        hip=(.115,.10,.79),knee=(.215,-.19,.56),ankle=(.215,.17,.31),toe=(.225,-.045,.075),
        shoulder=(.262,-.08,1.13),elbow=(.45,.12,.90),wrist=(.425,-.21,.74),fist=(.405,-.31,.70))
    s=b.s
    s.bone='root'
    s.orb((0,.10,.79),(.185,.175,.165),coal)
    s.lathe((0,.09,.0),[(.70,.205,.19,.7),(.755,.222,.205,1),(.80,.20,.19,.8)],leather,12)
    s.gem((0,-.115,.755),.062,jewel=ember,rim=brass)
    for side in (-1,1):
        rag(s,(side*.10,-.06,.76),(side*.03,-.08,-.06),(side*.03,.03,-.29),.085,[plum,plum,wine,wine])
        rag(s,(side*.13,.20,.77),(side*.03,.10,-.05),(side*.02,.14,-.33),.095,[wine,plum,wine,wine])
    s.bone='mantle'
    s.loft([((0,.09,.76),.155,.15),((0,.05,.90),.165,.155),((0,-.03,1.05),.235,.195),((0,-.09,1.18),.225,.18),((0,-.13,1.28),.11,.11)],coal,12)
    for side in (-1,1):
        s.orb((side*.262,-.075,1.14),(.115,.12,.10),slate,9,5)
        # Three shards of broken pot tied along each shoulder.
        for k in range(3):
            p=V((side*(.235+.055*k),-.045+.02*k,1.215-.045*k))
            s.loft([(p,.085,.05),(p+V((side*.075,.09,.055)),.055,.03),(p+V((side*.10,.23,.13-.02*k)),.003,.003)],[clay,ivory,milk],6,None,X,smooth=False)
        for k in range(3):
            s.pipe([(side*.05,-.145+.03*k,.93-.065*k),(side*.115,-.13+.03*k,.955-.065*k),(side*.165,-.05+.03*k,.985-.065*k)],[.003,.012,.003],hot,5)
    # Scarf and its two long tails, streaming behind.
    for z,w,c in [(1.18,.215,wine),(1.235,.195,plum),(1.285,.155,lilac)]:
        s.loft([((0,-.115,z-.04),w*.92,w*.86),((0,-.13,z),w,w*.96),((0,-.145,z+.035),w*.88,w*.82)],c,12,V((0,-.36,1)))
    b.bones.append(dict(name='scarf',head=(0,.05,1.22),tail=(0,.52,1.10),parent='mantle',roll=Z))
    s.bone='scarf'
    for side in (-1,1):
        s.loft([((side*.05,.02,1.225),.075,.045),((side*.085,.26,1.245),.088,.03),((side*.13,.50,1.13+.03*side),.082,.026),((side*.15,.70,1.10+.06*side),.062,.02),((side*.17,.86,1.15+.06*side),.004,.004)],[plum,plum,lilac,wine,wine],6,None,X,smooth=False)
    s.bone='mask'
    # Hood: one swept cowl with a drooping point.
    s.loft([((0,-.405,1.335),.150,.185),((0,-.36,1.35),.192,.225),((0,-.25,1.375),.205,.22),((0,-.12,1.40),.165,.165),((0,.04,1.45),.085,.085),((0,.19,1.43),.045,.045),((0,.29,1.36),.004,.004)],[ink,velvet,wine,plum,wine,wine,wine],11,None,X,smooth=False)
    rot=Matrix.Rotation(.20,3,'X')
    pt=lambda x,d,z:V((0,-.405,1.325))+rot@V((x,-d,z))
    face=[(0,.175),(.085,.155),(.125,.06),(.112,-.035),(.066,-.115),(.0,-.215),(-.062,-.12),(-.105,-.04),(-.128,.055),(-.09,.15)]
    plate(s,pt,face,[(.30,.082,milk,1.04),(.68,.066,ivory,1),(.93,.022,ivory,.92),(1.,-.012,clay,.9)])
    for side in (-1,1):slit(s,pt(side*.024,.072,.022),pt(side*.105,.032,.062),.021,(0,-1,.2))
    cracks(s,pt,[[(.03,.066,.15),(.012,.082,.10),(.03,.086,.07)],[(-.045,.062,-.055),(-.02,.075,-.09),(-.028,.05,-.15)]],.008,ink)
    for side in (-1,1):
        s.loft([((side*.15,-.27,1.40),.055,.04),((side*.27,-.20,1.45),.045,.026),((side*.40,-.10,1.52),.003,.003)],[coal,slate,ash],6,None,Z,smooth=False)
    b.legs(.098,.066,.092)
    b.arms(.078,.066,.062,cuff=plum)
    # Porcelain crescents held low and forward. The back of each blade is still hot from the kiln.
    for side in (-1,1):
        d='L' if side<0 else 'R';f=b.at('fist',side);s.bone='fist'+d
        s.rod(f+V((0,.13,-.035)),f+V((0,-.10,.02)),.026,leather,7)
        s.rod(f+V((0,-.085,.017)),f+V((0,-.115,.024)),.05,brass,8)
        path=[f+V((side*q[0],q[1],q[2])) for q in [(0,-.11,.02),(.015,-.25,.0),(.035,-.40,.045),(.05,-.52,.15),(.055,-.57,.30)]]
        s.loft([(path[0],.017,.035),(path[1],.019,.062),(path[2],.016,.066),(path[3],.012,.046),(path[4],.002,.002)],[shard,ivory,ivory,milk,milk],6,None,X,smooth=False)
        s.pipe([p+V((0,-.012,-.052+.012*i)) if i<4 else p for i,p in enumerate(path)],[.006,.012,.012,.009,.001],ember,4)
    return b.s,b.bones,1.07

def shieldguard():
    """A kiln door with legs. The tiles have to be cracked before the raider can be."""
    b=Body(root=(0,.05,.56),chest=(0,.02,.84),neck=(0,-.02,1.18),head=(0,-.06,1.19),
        hip=(.165,.05,.55),knee=(.235,-.09,.335),ankle=(.24,.04,.13),toe=(.245,-.055,.085),
        shoulder=(.375,.0,1.02),elbow=(.52,.03,.74),wrist=(.50,-.24,.62),fist=(.49,-.33,.60),
        elbowR=(.49,-.05,.76),wristR=(.33,-.30,.72),fistR=(.27,-.38,.72))
    s=b.s
    s.bone='root'
    s.orb((0,.05,.56),(.275,.24,.21),coal)
    s.lathe((0,.04,0),[(.40,.33,.29,.7),(.47,.35,.31,1),(.585,.305,.265,.95),(.62,.285,.245,.8)],[rust,terracotta,terracotta,rust],10,smooth=False)
    s.lathe((0,.04,0),[(.60,.30,.26,.8),(.635,.315,.275,1.1),(.675,.295,.255,.9)],brass,12)
    s.bone='mantle'
    # Barrel cuirass: burnt iron staves under two hoops, heat showing between them.
    s.lathe((0,.02,0),[(.66,.285,.25,.7),(.80,.355,.315,1),(1.0,.375,.33,1.05),(1.12,.30,.27,1),(1.17,.19,.18,.8)],hot,10)
    for i in range(10):
        a=TAU*(i+.5)/10
        prev=None
        for z,w,h,c in [(.655,.30,.265,night),(.80,.372,.332,iron),(1.0,.392,.347,iron),(1.125,.315,.285,steel),(1.18,.205,.195,night)]:
            row=[s.pt((cos(a+k)*w,.02+sin(a+k)*h,z),c,.96+.1*(i%2)) for k in (-.285,0,.285)]
            if prev:s.link(prev,row,False,True)
            prev=row
    for z,w,h in [(.735,.352,.312),(1.045,.392,.350)]:
        s.lathe((0,.02,0),[(z-.026,w*.97,h*.97,.7),(z-.014,w*1.03,h*1.03,1),(z+.014,w*1.03,h*1.03,1.1),(z+.026,w*.97,h*.97,.9)],brass,14)
    for side in (-1,1):
        # Roof tiles for pauldrons.
        for j in range(3):
            q=V((side*(.352+.040*j),.01,1.075-.075*j));out=V((side*.86,0,.5)).normalized()
            s.loft([(q-out*.02,.165-.012*j,.10),(q+out*.045,.175-.012*j,.115),(q+out*.085,.150-.012*j,.09),(q+out*.10,.09,.05)],[rust,terracotta,pale if j==0 else terracotta,rust],8,out,Y,e=.7,smooth=False)
        s.loft([((side*.13,.27,1.02),.075,.06),((side*.17,.40,1.0),.065,.05),((side*.20,.46,.90),.004,.004)],[coal,slate,ash],6,None,X,smooth=False)
    s.bone='mask'
    # Flue-pot helm with a burning vent.
    s.lathe((0,-.06,0),[(1.10,.165,.165,.7),(1.17,.205,.205,1),(1.36,.20,.20,1.02),(1.45,.165,.165,1.05),(1.49,.09,.09,1.1)],[clay,ivory,ivory,milk,milk],10,smooth=False)
    for z,r in [(1.165,.215),(1.40,.198)]:s.lathe((0,-.06,0),[(z-.02,r,r,.8),(z,r*1.03,r*1.03,1.1),(z+.02,r*.98,r*.98,1)],brass,12)
    s.loft([((0,-.235,1.272),.165,.055),((0,-.268,1.272),.15,.042)],[night,ink],10,-Y,Z,e=.5,angle=0)
    for side in (-1,1):
        slit(s,(side*.018,-.272,1.262),(side*.125,-.235,1.292),.026,(0,-1,.05))
        s.pipe([(side*.10,-.235,1.20),(side*.15,-.31,1.185),(side*.165,-.36,1.27)],[.038,.026,.002],ivory,6,smooth=False)
    s.block((0,-.272,1.215),(.052,.05,.19),brass,.012)
    s.rod((0,-.05,1.47),(0,-.03,1.60),(.062,.078),iron,8)
    s.rod((0,-.03,1.585),(0,-.028,1.615),.086,bronze,9)
    s.pipe([(0,-.028,1.60),(.012,0,1.70),(-.018,.05,1.80),(.02,.13,1.875)],[.056,.05,.028,.001],[hot,ember,core,core],6,smooth=False)
    b.legs(.142,.105,.125)
    b.arms(.125,.112,.10,cuff=iron)
    for side in (-1,1):
        s.bone='leg'+('L' if side<0 else 'R')
        k,a=b.at('knee',side),b.at('ankle',side)
        s.loft([(mix(k,a,-.05)-Y*.035,.10,.10),(mix(k,a,.45)-Y*.045,.118,.115),(mix(k,a,.92)-Y*.03,.108,.12)],[steel,iron,night],8,None,X,smooth=False)
        s.gem(k+V((0,-.105,-.005)),.06,jewel=ember,rim=brass)
    # The door: a curved arch of glazed tiles over a glowing seam, hung from the right forearm.
    s.bone='lowR'
    c=V((.10,-.535,.70));wide=.46;low=-.50;top=.40
    def sh(x,z,d):return c+V((x,.52*x*x-d,z))
    def arch(k):
        pts=[(-wide,low+.05),(-wide+.05,low),(0,low-.03),(wide-.05,low),(wide,low+.05),(wide,0.),(wide,top-.12)]
        pts+=[(wide*cos(a),top-.12+.25*sin(a)) for a in (.55,1.05,TAU/4,TAU/2-1.05,TAU/2-.55)]
        pts+=[(-wide,top-.12),(-wide,0.)]
        return [(x*k,z*k) for x,z in pts]
    front=arch(1.)
    prev=None
    for k,d,col,g in [(1.,-.035,bronze,.7),(1.035,.0,bronze,1),(1.03,.055,brass,1.05),(.965,.062,gold,1.1),(.93,.03,night,.8),(.9,.022,hot,1)]:
        ring=[s.pt(sh(x*k,z*k,d),col,g) for x,z in front]
        if prev:s.link(prev,ring,False)
        prev=ring
    s.face(prev)
    back=[s.pt(sh(x,z,-.035),rust,.8) for x,z in front];s.face(back[::-1])
    rows=[(-.47,-.27),(-.245,-.055),(-.03,.155),(.18,.33)]
    for r,(z0,z1) in enumerate(rows):
        for q in range(3):
            x0=-.405+q*.275;x1=x0+.255
            if r==3 and q!=1:
                corners=[(x0,z0),(x1,z0),(x1,z1+(.045 if q==0 else -.03)),(x0,z1-(.10 if q==0 else -.045))] if q==0 else [(x0,z0),(x1,z0),(x1,z1-.10),(x0,z1+.045)]
            elif r==3:corners=[(x0,z0),(x1,z0),(x1,z1+.085),((x0+x1)/2,z1+.12),(x0,z1+.085)]
            else:corners=[(x0,z0),(x1,z0),(x1,z1),(x0,z1)]
            mx=sum(p[0] for p in corners)/len(corners);mz=sum(p[1] for p in corners)/len(corners)
            tone=[ivory,ivory,pale,ivory,pale,ivory][(r*2+q)%6]
            base=[s.pt(sh(x,z,.026),clay,.85) for x,z in corners]
            mid=[s.pt(sh(mx+(x-mx)*.985,mz+(z-mz)*.985,.066),tone,.98) for x,z in corners]
            cap=[s.pt(sh(mx+(x-mx)*.84,mz+(z-mz)*.82,.084),milk if tone==ivory else ivory,1.) for x,z in corners]
            s.link(base,mid,False);s.link(mid,cap,False);s.face(cap)
    # A wedge of three broken tiles where someone's axe has already been.
    cracks(s,lambda x,d,z:sh(x,z,d),[[(-.31,.09,.12),(-.22,.094,.05),(-.26,.094,-.02),(-.17,.094,-.12),(-.20,.09,-.20)],[(-.22,.094,.05),(-.12,.094,.02),(-.09,.09,.06)],[(.24,.09,-.30),(.30,.094,-.36),(.27,.09,-.44)]],.013,hot)
    s.gem(sh(.0,.045,.075),.135,-Y,ember,brass)
    for x in (-1,1):
        for z in (-.36,.10):s.orb(sh(x*(wide+.004),z,.055),(.034,.034,.034),gold,7,4)
    s.rod(b.at('elbow',1)+V((0,-.06,0)),sh(.1,.02,-.03),.045,leather,7)
    # Fire-poker mace.
    f=b.at('fist',-1);s.bone='fistL'
    s.rod(f+V((0,.20,-.10)),f+V((0,-.36,.20)),.029,iron,7)
    h=f+V((0,-.40,.222));ax=V((0,-.36,.20)).normalized()
    s.loft([(h-ax*.11,.05,.05),(h-ax*.05,.105,.105),(h+ax*.05,.105,.105),(h+ax*.12,.045,.045)],[bronze,iron,steel,iron],8,ax,X,smooth=False)
    for i in range(4):
        r=(X*cos(TAU*i/4+.4)+ax.cross(X)*sin(TAU*i/4+.4))
        s.loft([(h+r*.08,.045,.05),(h+r*.21,.002,.002)],[steel,ivory],5,r,smooth=False)
    s.rod(h+ax*.10,h+ax*.19,(.04,.005),ember,6)
    return b.s,b.bones,1.06

def hexer():
    """A tall mask over an empty robe, carrying the one cold flame in the raid. It mends the others."""
    b=Body(root=(0,.04,.74),chest=(0,.02,1.06),neck=(0,-.05,1.36),head=(0,-.12,1.36),
        hip=(.12,.03,.72),knee=(.15,-.05,.44),ankle=(.15,.03,.16),toe=(.155,-.06,.075),
        shoulder=(.285,-.01,1.20),elbow=(.43,-.02,.93),wrist=(.35,-.27,.86),fist=(.31,-.36,.86),
        elbowR=(.47,-.05,.97),wristR=(.455,-.32,1.02),fistR=(.45,-.41,1.03))
    s=b.s
    b.legs(.09,.07,.09)
    # The skirt hangs from the hips but its hem swings with either leg.
    start=len(s.v);s.bone='root'
    n=16
    rows=[(1.0,.215,.195,plum,1),(.84,.25,.23,plum,.95),(.66,.295,.285,wine,1),(.44,.345,.345,plum,1.02),(.24,.385,.395,plum,1),(.19,.40,.41,gold,1),(.155,.395,.405,wine,.8)]
    prev=None
    for r,(z,w,h,c,g) in enumerate(rows):
        ring=[]
        for i in range(n):
            a=TAU*i/n;f=1+(.075 if i%2 else -.05)*r/6
            jag=(.05 if i%2 else -.045) if r>=4 else 0
            ring.append(s.pt((cos(a)*w*f,.04+sin(a)*h*f,z+jag),c,g*(1.05 if i%2 else .86)))
        if prev:s.link(ring,prev,False)
        prev=ring
    s.face([s.pt(s.v[i]+Z*.02,ink,.8) for i in prev][::-1])
    # Runes stitched up the front in the cold colour, and a lantern belt.
    split(s,start,lambda p:'root' if p.z>.60 else ('hipR' if p.x>0 else 'hipL'))
    s.bone='root'
    s.lathe((0,.04,0),[(.915,.255,.235,.7),(.945,.27,.25,1),(.985,.25,.23,.9)],brass,12)
    s.gem((0,-.215,.945),.082,jewel=jade)
    s.loft([((0,-.235,.90),.075,.02),((0,-.285,.68),.088,.018),((0,-.315,.56),.082,.016),((0,-.325,.50),.005,.005)],[lilac,plum,lilac,gold],6,None,X,smooth=False)
    for k in range(3):
        z=.85-.10*k;y=-.262-.022*k
        s.pipe([(-.035,y,z),(0,y-.014,z-.035),(.035,y,z)],[.004,.011,.004],jade,4)
    s.bone='mantle'
    s.loft([((0,.04,.94),.20,.18),((0,.02,1.08),.235,.20),((0,0,1.22),.25,.20),((0,-.03,1.34),.13,.13)],wine,12)
    # Shawl of layered points with porcelain charms.
    for tier,(z,r,l,c1,c2) in enumerate([(1.19,.30,.30,plum,wine),(1.275,.245,.24,lilac,plum)]):
        for i in range(10):
            a=TAU*(i+.5*tier)/10
            d=V((cos(a),sin(a)*.86,0));p=V((0,-.01,z))+d*r*.62
            s.loft([(p+Z*.05,.095,.04),(p+d*r*.55-Z*.05,.115,.035),(p+d*r*.80-Z*l,.004,.004)],[c1,c1,c2],6,None,d.cross(Z),smooth=False)
    for i in range(-3,4):
        a=-TAU/4+i*.30
        p=V((cos(a)*.235,-.03+sin(a)*.23,1.225-.028*(3-abs(i))))
        s.loft([(p,.026,.02),(p-Z*.055,.030,.022),(p-Z*.125,.003,.003)],[clay,ivory,milk],5,None,X,smooth=False)
    s.bone='mask'
    # Long cracked mask and a crescent of kiln brass behind it.
    s.loft([((0,-.235,1.52),.155,.215),((0,-.17,1.53),.20,.26),((0,-.05,1.53),.20,.25),((0,.08,1.50),.13,.17),((0,.16,1.44),.03,.05)],[ink,wine,plum,plum,wine],11,None,X,smooth=False)
    rot=Matrix.Rotation(.08,3,'X')
    pt=lambda x,d,z:V((0,-.262,1.50))+rot@V((x,-d,z))
    face=[(0,.275),(.075,.235),(.125,.12),(.122,.01),(.095,-.10),(.055,-.21),(0,-.33),(-.055,-.21),(-.095,-.10),(-.122,.01),(-.125,.12),(-.075,.235)]
    plate(s,pt,face,[(.22,.098,milk,1.04),(.62,.074,ivory,1),(.92,.024,ivory,.94),(1.,-.014,clay,.9)])
    for side in (-1,1):
        slit(s,pt(side*.026,.088,.058),pt(side*.102,.040,.10),.024,(0,-1,.05),jade)
        s.pipe([pt(side*.066,.076,.015),pt(side*.06,.074,-.05),pt(side*.045,.064,-.12)],[.009,.007,.001],jade,4)
    s.pipe([pt(0,.10,.21),pt(.016,.106,.16),pt(-.012,.108,.115),pt(.008,.104,.08)],[.002,.007,.007,.001],ink,4)
    s.gem(pt(0,.062,.232),.052,jewel=jade)
    horns=[V((cos(a)*.285,0,sin(a)*.285)) for a in [TAU*(.5-.085)+TAU*.67*k/12 for k in range(13)]]
    s.pipe([V((0,.02,1.745))+V((h.x,0,h.z)) for h in horns],[.004]+[.012+.028*sin(pi*k/12) for k in range(1,12)]+[.004],[gold if 3<k<9 else brass for k in range(13)],7,smooth=False)
    b.arms(.075,.07,.062,up=plum,lo=plum)
    for side in (-1,1):
        s.bone='low'+('L' if side<0 else 'R');e,w=b.at('elbow',side),b.at('wrist',side)
        s.loft([(mix(e,w,.05),.07,.075),(mix(e,w,.62)-Z*.03,.105,.13),(mix(e,w,.86)-Z*.055,.115,.17),(mix(e,w,.9)-Z*.05,.09,.135)],[plum,plum,lilac,ink],8,None,X,smooth=False)
    # Staff: burnt briar, a crook, and the green flame caged in it.
    s.bone='fistR';f=b.at('fist',1)
    s.pipe([f+V((0,.02,-.86)),f+V((.012,0,-.4)),f+V((-.008,0,.02)),f+V((.012,-.01,.42)),f+V((0,0,.72)),f+V((-.05,-.02,.90)),f+V((-.03,-.16,1.02)),f+V((.01,-.29,.96)),f+V((.0,-.31,.84))],[.020,.025,.028,.027,.034,.032,.028,.020,.004],[bronze,leather,leather,leather,leather,bronze,bronze,brass,gold],7)
    for k in (.10,-.10,.62):s.rod(f+Z*(k-.018),f+Z*(k+.018),.038,brass,8)
    lamp=f+V((-.005,-.175,.79))
    s.pipe([f+V((-.02,-.17,1.0)),lamp+Z*.11],[.006,.006],brass,4)
    s.loft([(lamp-Z*.105,.004,.004),(lamp-Z*.05,.062,.062),(lamp+Z*.01,.074,.074),(lamp+Z*.075,.042,.042),(lamp+Z*.13,.003,.003)],[jade,jade,mint,jade,jade],7,Z,smooth=False)
    for i in range(4):
        a=TAU*i/4+.5;d=V((cos(a),sin(a),0))
        s.pipe([lamp+Z*.12,lamp+d*.088+Z*.03,lamp+d*.082-Z*.04,lamp-Z*.125],[.007,.010,.010,.006],brass,4)
    for side in (-1,1):
        s.pipe([f+V((side*.02,0,.66)),f+V((side*.095,.01,.60)),f+V((side*.11,.015,.46))],[.008,.005,.004],leather,4)
        s.loft([(f+V((side*.11,.015,.47)),.022,.015),(f+V((side*.112,.015,.415)),.028,.018),(f+V((side*.114,.015,.33)),.003,.003)],[clay,ivory,milk],5,None,X,smooth=False)
    return b.s,b.bones,1.0

def cinderlobber():
    """A walking mortar: the pot on its back throws the coals, the raider only aims it."""
    b=Body(root=(0,.08,.56),chest=(0,.05,.86),neck=(0,-.08,1.14),head=(0,-.24,1.10),
        hip=(.18,.07,.54),knee=(.265,-.08,.33),ankle=(.275,.07,.125),toe=(.28,-.03,.085),
        shoulder=(.38,-.02,1.0),elbow=(.545,-.01,.70),wrist=(.50,-.27,.52),fist=(.475,-.36,.47))
    s=b.s
    s.bone='root'
    s.orb((0,.07,.57),(.315,.30,.23),coal)
    s.lathe((0,.05,0),[(.47,.33,.32,.7),(.53,.35,.34,1),(.60,.335,.325,.9)],leather,12)
    s.bone='mantle'
    s.loft([((0,.06,.55),.30,.285),((0,.0,.74),.355,.345),((0,.0,.92),.36,.325),((0,.0,1.06),.31,.27),((0,-.04,1.16),.17,.17)],slate,13)
    # Scorched apron with a glowing pocket of coals.
    s.loft([((0,-.29,1.03),.17,.03),((0,-.352,.84),.235,.028),((0,-.365,.66),.265,.028),((0,-.33,.48),.25,.024),((0,-.31,.40),.21,.018)],[rust,terracotta,rust,rust,leather],8,None,X,e=.6,smooth=False)
    s.block((0,-.395,.70),(.27,.07,.13),leather,.018)
    for i in range(5):s.orb((-.10+.05*i,-.402,.768+.012*(i%2)),(.034,.03,.03),[hot,soot,ember,soot,hot][i],6,4)
    for side in (-1,1):
        s.pipe([(side*.16,-.30,1.02),(side*.245,-.16,1.13),(side*.26,.05,1.13),(side*.22,.24,1.0)],.028,leather,6)
        s.orb((side*.385,-.02,1.01),(.155,.16,.145),coal,10,6)
        s.loft([(V((side*.37,-.01,1.115)),.13,.14),(V((side*.45,.0,1.09)),.14,.15),(V((side*.52,.0,.99)),.11,.13)],[clay,terracotta,rust],8,None,Y,smooth=False)
    # Mortar: a fat stoneware barrel in iron hoops, canted over the shoulders.
    a=V((0,.36,.78));axis=V((0,-.20,.98)).normalized();r=.285
    def ring(rows,c,n=14,**kw):s.loft([(a+axis*h,w,w,g) for h,w,g in rows],c,n,axis,X,**kw)
    ring([(-.12,.12,.6),(-.08,r*.86,.8),(.02,r*1.02,1),(.16,r*1.0,1.02),(.36,r*.93,1),(.60,r*.90,1),(.72,r*1.06,1.05),(.77,r*1.08,1.1),(.79,r*.98,1.1),(.775,r*.80,.6)],[rust,clay,ivory,ivory,ivory,ivory,milk,milk,shard,clay],smooth=False,cap=False)
    ring([(.735,r*.82,1),(.745,.02,1)],hot,12,cap=False)
    for h,w in [(.03,1.05),(.30,.985),(.60,.945)]:ring([(h-.03,r*w,.8),(h-.018,r*(w+.05),1),(h+.018,r*(w+.05),1.1),(h+.03,r*w,.9)],iron if h<.5 else brass)
    for i in range(6):
        q=TAU*i/6+.3;d=X*cos(q)+axis.cross(X)*sin(q)
        s.pipe([a+axis*.10+d*r*1.0,a+axis*.17+d*r*1.035+axis.cross(d)*.03,a+axis*.25+d*r*1.0-axis.cross(d)*.02],[.003,.013,.002],hot,4)
    for i in range(9):
        q=TAU*i*.382;rad=.055+.022*i**.5*2.2;d=X*cos(q)+axis.cross(X)*sin(q)
        s.orb(a+axis*(.775+.035*((i*5)%3)/2)+d*min(rad,.175),(.062,.058,.055),[hot,soot,core,ash,ember,soot,hot,soot,ember][i],6,4,smooth=False)
    s.bone='mask'
    s.orb((0,-.30,1.13),(.20,.20,.20),coal,11,6)
    mask(s,(0,-.40,1.145),.205,.0)
    # Iron grille across the jaw and a stub of chain.
    for k in range(-2,3):s.pipe([(k*.055,-.505,1.055),(k*.057,-.515,1.005),(k*.052,-.47,.955)],[.010,.013,.008],iron,5)
    s.pipe([(-.15,-.46,1.05),(0,-.525,1.045),(.15,-.46,1.05)],.016,brass,6)
    b.legs(.155,.112,.135)
    b.arms(.142,.135,.125,cuff=leather)
    for side in (-1,1):
        s.bone='low'+('L' if side<0 else 'R');e,w=b.at('elbow',side),b.at('wrist',side)
        s.rod(mix(e,w,.84),mix(e,w,1.02),.165,brass,9)
        s.bone='arm'+('L' if side<0 else 'R')
    # Coal tongs for the next load.
    s.bone='fistR';f=b.at('fist',1)
    for k in (-1,1):
        s.pipe([f+V((k*.02,.16,.05)),f+V((k*.025,-.12,-.02)),f+V((k*.075,-.27,-.05)),f+V((k*.03,-.40,-.07))],[.016,.018,.016,.012],iron,5)
    s.orb(f+V((0,-.40,-.07)),(.062,.06,.056),ember,7,4,smooth=False)
    return b.s,b.bones,1.02

def firearcher():
    """Thin hooded shot with a horn bow. The nocked arrow is a splinter of live kiln-brick."""
    b=Body(root=(0,.04,.68),chest=(0,.02,.96),neck=(0,-.03,1.20),head=(0,-.06,1.20),
        hip=(.11,.04,.67),knee=(.155,-.07,.41),ankle=(.16,.06,.14),toe=(.165,-.04,.078),
        shoulder=(.235,.0,1.09),elbow=(.36,.03,.84),wrist=(.27,-.22,.80),fist=(.22,-.30,.80),
        elbowL=(-.34,-.19,.92),wristL=(-.29,-.44,.94),fistL=(-.27,-.53,.945),
        elbowR=(.40,.05,.90),wristR=(.16,-.20,.93),fistR=(.08,-.27,.945))
    s=b.s
    s.bone='root'
    s.orb((0,.04,.68),(.17,.16,.15),coal)
    start=len(s.v)
    for i in range(10):
        a=TAU*(i+.5)/10;d=V((cos(a),sin(a),0));p=V((0,.035,.80))+d*V((.185,.0,0)).length
        s.loft([(p,.075,.03),(p+d*.05-Z*.14,.088,.024),(p+d*.075-Z*(.30 if i%2 else .24),.005,.005)],[velvet,garnet,velvet] if i%2 else [garnet,velvet,wine],5,None,d.cross(Z),smooth=False)
    s.lathe((0,.03,0),[(.775,.20,.18,.7),(.805,.212,.192,1),(.84,.198,.178,.9)],leather,12)
    s.gem((0,-.17,.805),.06,jewel=ember,rim=brass)
    s.bone='mantle'
    s.loft([((0,.03,.80),.165,.15),((0,.02,.95),.185,.16),((0,.0,1.09),.225,.165),((0,-.015,1.19),.12,.12)],coal,12)
    s.pipe([(-.20,-.055,1.13),(-.05,-.175,1.02),(.13,-.165,.90),(.20,-.03,.84)],[.02,.027,.027,.02],leather,6)
    for z,w,c in [(1.10,.235,velvet),(1.165,.205,garnet),(1.215,.16,red)]:
        s.loft([((0,-.02,z-.04),w*.95,w*.80),((0,-.025,z),w,w*.86),((0,-.03,z+.035),w*.86,w*.76)],c,12,V((0,-.2,1)))
    # Quiver of live splinters across the back.
    q=V((-.13,.20,.86));t=V((.20,.235,1.27));d=(t-q).normalized()
    s.loft([(q-d*.02,.055,.055,.7),(q,.082,.082),(mix(q,t,.85),.092,.092),(t,.10,.10,1.1),(t+d*.005,.075,.075,.6)],[bronze,leather,rust,brass,ink],9,d,X)
    for k in range(5):
        o=V((.045*cos(TAU*k/5),.045*sin(TAU*k/5),0));e=t+d*(.15+.035*(k%3))+o*1.5
        s.pipe([t+o-d*.05,e],[.010,.010],leather,4)
        s.loft([(e-d*.02,.020,.020),(e+d*.035,.030,.030),(e+d*.10,.002,.002)],[hot,ember,core],5,d,X,smooth=False)
    s.bone='mask'
    # A tall cowl whose tip has caught fire more than once.
    s.loft([((0,-.225,1.325),.140,.175),((0,-.18,1.34),.18,.215),((0,-.06,1.36),.19,.215),((0,.06,1.42),.145,.155),((0,.13,1.56),.085,.09),((0,.17,1.70),.045,.048),((0,.26,1.80),.004,.004)],[ink,red,garnet,garnet,garnet,velvet,soot],11,None,X,smooth=False)
    rot=Matrix.Rotation(.06,3,'X')
    pt=lambda x,dd,z:V((0,-.225,1.315))+rot@V((x,-dd,z))
    face=[(0,.13),(.07,.135),(.118,.07),(.115,-.02),(.085,-.09),(.04,-.115),(0,-.17),(-.04,-.115),(-.085,-.09),(-.115,-.02),(-.118,.07),(-.07,.135)]
    plate(s,pt,face,[(.30,.078,milk,1.04),(.68,.062,ivory,1),(.93,.022,ivory,.93),(1.,-.012,clay,.9)])
    # One eye open, one closed to aim.
    slit(s,pt(.02,.072,.018),pt(.10,.034,.052),.024,(0,-1,.05))
    s.pipe([pt(-.022,.076,.022),pt(-.06,.07,.008),pt(-.10,.042,.026)],[.004,.010,.004],ink,5)
    cracks(s,pt,[[(-.05,.066,.12),(-.062,.074,.075),(-.05,.078,.04)]],.007,ink)
    for side in (-1,1):
        s.loft([((side*.155,-.10,1.36),.05,.034),((side*.27,-.05,1.37),.042,.024),((side*.40,.03,1.42),.003,.003)],[coal,slate,ash],6,None,Z,smooth=False)
    b.legs(.088,.068,.092)
    b.arms(.068,.062,.056,cuff=leather)
    # Horn bow across the body, tips kiln-lit, with an ember string.
    s.bone='fistL';f=b.at('fist',-1)
    lean=V((-.30,0,1)).normalized();away=-Y
    def bow(u,v):return f+lean*u+away*v
    for k in (-1,1):
        s.pipe([bow(0,0),bow(k*.16,.055),bow(k*.36,.03),bow(k*.52,-.10),bow(k*.60,-.10),bow(k*.655,-.04)],[.030,.034,.027,.019,.014,.003],[leather,bronze,brass,ivory,ember,ember],6,smooth=False)
        s.rod(bow(k*.045,.012),bow(k*.075,.02),.036,brass,7)
    nock=b.at('fist',1)+V((-.045,.0,.0))
    s.pipe([bow(.56,-.115),nock],[.005,.005],ember,3);s.pipe([nock,bow(-.56,-.115)],[.005,.005],ember,3)
    bone(b.bones,'arrow',nock,f,'fistR');s.bone='arrow'
    dd=(f-nock).normalized();tip=f+dd*.20
    s.pipe([nock-dd*.02,tip],[.011,.011],leather,5)
    s.loft([(tip-dd*.05,.024,.024),(tip+dd*.02,.040,.040),(tip+dd*.15,.002,.002)],[hot,ember,core],6,dd,X,smooth=False)
    for k in range(3):
        w=X*cos(TAU*k/3)+dd.cross(X)*sin(TAU*k/3)
        s.loft([(nock+w*.022,.035,.003),(nock+dd*.09+w*.022,.028,.003)],red,4,None,w,smooth=False)
    return b.s,b.bones,1.05

def wing(s,side,shoulder,wrist,tips,body,name,colours,rim,depth=.05,r=.034):
    """A clay-boned wing. The leaf between two fingers sags, and its torn edge is still burning."""
    d='L' if side<0 else 'R';m=lambda p:V((side*p[0],p[1],p[2]))
    S,W=m(shoulder),m(wrist);pts=[m(p) for p in tips]
    s.bone='wing'+d
    s.pipe([S,mix(S,W,.5)+Z*.03,W],[r*1.5,r*1.15,r*1.25],coal,8)
    s.orb(W,(r*1.5,r*1.4,r*1.5),slate,8,4)
    s.bone='tip'+d
    s.loft([(W,r*.9,r*.9),(W+V((side*.02,-.05,.10)),r*.7,r*.7),(W+V((side*.05,-.09,.17)),.002,.002)],[slate,ivory,milk],6,None,X,smooth=False)
    for p in pts:
        s.pipe([W,mix(W,p,.5)-Y*depth*.3,p],[r*.95,r*.62,r*.18],[coal,coal,slate],6)
        s.loft([(mix(W,p,.94),r*.55,r*.55),(p+(p-W).normalized()*r*2.2,.002,.002)],[ivory,milk],5,None,X,smooth=False)
    anchor=[m(p) for p in body]
    fans=[(W,W,pts[i],pts[i+1],'tip'+d) for i in range(len(pts)-1)]+[(W,S,pts[-1],anchor[0],'wing'+d)]
    steps=[(.02,colours[0],.8),(.35,colours[0],1),(.66,colours[1],1),(.86,colours[2],1.05),(.955,rim[0],1),(1.,rim[1],1)]
    for a0,b0,a1,b1,key in fans:
        prev=None;n=4
        for t,c,g in steps:
            row=[]
            for k in range(n+1):
                u=k/n;q=mix(a0,b0,u);e=mix(a1,b1,u);bow=sin(pi*u)
                e=mix(e,q,.17*bow+(.05 if k%2 and t>.9 else 0))
                p=mix(q,e,t)+Y*depth*bow*t
                s.bone=key if key.startswith('wing') is False else ('tip'+d if u<.18 and t>.3 else 'wing'+d)
                row.append(s.pt(p,c,g*(1.06-.16*bow)))
            if prev:s.link(prev,row,True,True)
            prev=row

def ashwing():
    """All rib and wing. It drops out of the smoke claws first."""
    s=Sculpt();bones=[]
    bone(bones,'body',(0,.06,.62),(0,-.04,.90))
    bone(bones,'mask',(0,-.12,.94),(0,-.20,1.18),'body')
    bone(bones,'tail0',(0,.14,.56),(0,.34,.36),'body');bone(bones,'tail1',(0,.34,.36),(0,.46,.08),'tail0')
    s.bone='body'
    s.loft([((0,.10,.52),.085,.085),((0,.08,.62),.13,.12),((0,.02,.76),.165,.15),((0,-.04,.88),.185,.15),((0,-.08,.98),.10,.10)],coal,11)
    # Ember heart behind burnt ribs.
    s.orb((0,-.09,.77),(.115,.075,.135),hot,9,6)
    for side in (-1,1):
        for k in range(4):
            z=.665+.068*k;w=.13+.012*k
            s.pipe([(side*.15,.0,z+.03),(side*w,-.10,z+.012),(side*.055,-.172,z-.012),(side*.012,-.178,z-.03)],[.022,.024,.017,.004],[coal,slate,ash,ash],5)
        for k in range(2):
            p=V((side*(.12+.04*k),.03,.99-.03*k))
            s.loft([(p,.06,.05),(p+V((side*.06,.08,.07)),.045,.03),(p+V((side*.09,.21,.12)),.002,.002)],[slate,coal,ash],6,None,X,smooth=False)
    for k in range(4):
        z=.62+.10*k;y=.17-.055*k
        s.loft([((0,y,z),.03,.05),((0,y+.075,z+.045),.02,.03),((0,y+.15,z+.10),.002,.002)],[slate,ash,shard],5,None,X,smooth=False)
    s.bone='mask'
    s.orb((0,-.19,1.05),(.135,.15,.13),coal,10,6)
    rot=Matrix.Rotation(-.12,3,'X')
    pt=lambda x,d,z:V((0,-.27,1.055))+rot@V((x,-d,z))
    face=[(0,.10),(.07,.135),(.14,.11),(.13,.02),(.085,-.05),(.06,-.12),(.022,-.17),(-.022,-.17),(-.06,-.12),(-.085,-.05),(-.13,.02),(-.14,.11),(-.07,.135)]
    plate(s,pt,face,[(.30,.098,milk,1.04),(.66,.078,ivory,1),(.93,.022,ivory,.93),(1.,-.012,clay,.9)])
    for side in (-1,1):
        slit(s,pt(side*.022,.086,.005),pt(side*.108,.034,.058),.029,(0,-1,.0))
        s.pipe([pt(side*.032,.06,-.125),pt(side*.036,.07,-.17),pt(side*.028,.06,-.215)],[.014,.011,.001],milk,5,smooth=False)
        # Swept horns, lit at the ends so the flock can be counted at night.
        s.pipe([(side*.085,-.20,1.14),(side*.17,-.16,1.24),(side*.215,-.03,1.31),(side*.20,.10,1.40)],[.045,.036,.024,.002],[bronze,brass,ember,core],7,smooth=False)
        s.loft([(V((side*.12,-.13,1.08)),.05,.03),(V((side*.23,-.07,1.12)),.05,.022),(V((side*.34,.02,1.20)),.002,.002)],[coal,velvet,garnet],6,None,Z,smooth=False)
    for side in (-1,1):
        d='L' if side<0 else 'R'
        sh=(.13,.05,.93);wr=(.52,.12,1.27)
        bone(bones,'wing'+d,V((side*sh[0],sh[1],sh[2])),V((side*wr[0],wr[1],wr[2])),'body')
        bone(bones,'tip'+d,V((side*wr[0],wr[1],wr[2])),V((side*.98,.16,1.12)),'wing'+d)
        wing(s,side,sh,wr,[(1.0,.14,1.34),(1.02,.18,.98),(.80,.20,.66)],[(.10,.14,.56)],'wing',[velvet,garnet,red],[hot,core],.07)
        hip=V((side*.09,.10,.56));knee=V((side*.15,-.05,.40));claw=V((side*.145,.02,.20))
        bone(bones,'leg'+d,hip,knee,'body');bone(bones,'claw'+d,knee,claw,'leg'+d)
        s.bone='leg'+d;limb(s,hip,knee,.058)
        s.bone='claw'+d;limb(s,knee,claw,.040,slate)
        for k in (-1,0,1):
            s.pipe([claw+V((k*.02,0,.01)),claw+V((k*.045,-.055,-.025)),claw+V((k*.05,-.085,-.09))],[.022,.017,.001],[slate,ivory,milk],5,smooth=False)
        arm=V((side*.17,-.05,.90));el=V((side*.26,-.10,.74));ha=V((side*.22,-.24,.70))
        bone(bones,'arm'+d,arm,el,'body');bone(bones,'fist'+d,el,ha,'arm'+d)
        s.bone='arm'+d;limb(s,arm,el,.042)
        s.bone='fist'+d;limb(s,el,ha,.036,slate)
        for k in (-1,0,1):
            s.pipe([ha+V((k*.018,0,0)),ha+V((k*.04,-.07,.0)),ha+V((k*.045,-.11,-.05))],[.019,.014,.001],[slate,ivory,milk],5,smooth=False)
    s.bone='tail0';s.pipe([(0,.13,.56),(0,.25,.44),(0,.35,.34)],[.050,.034,.026],coal,7)
    s.bone='tail1';s.pipe([(0,.34,.35),(0,.43,.20),(0,.45,.07)],[.026,.020,.014],slate,6)
    s.loft([((0,.45,.09),.018,.014),((0,.46,.03),.075,.022),((0,.47,-.08),.002,.002)],[hot,ember,core],4,None,X,smooth=False)
    return s,bones,1.02

def bombwing():
    """Too fat to fly and delighted about it. Hugs a lit pot until it is over your roof."""
    s=Sculpt();bones=[]
    bone(bones,'body',(0,.05,.56),(0,.02,.86))
    bone(bones,'mask',(0,-.06,.92),(0,-.12,1.20),'body')
    bone(bones,'bomb',(0,-.40,.30),(0,-.40,.52),'body')
    s.bone='body'
    s.lathe((0,.05,0),[(.20,.12,.12,.7),(.27,.30,.28,.85),(.42,.405,.37,1),(.60,.43,.385,1),(.78,.375,.335,1),(.92,.27,.25,1),(1.0,.15,.15,.9)],[wine,plum,plum,plum,plum,plum,plum],14)
    # Glazed belly plates, seams glowing.
    for k in range(4):
        z=.36+.125*k;w=[.20,.255,.25,.19][k];y=[-.27,-.325,-.318,-.262][k]
        s.loft([((0,y+.05,z-.065),w*.93,.075),((0,y,z-.045),w,.075),((0,y-.012,z+.03),w*.98,.075),((0,y+.02,z+.056),w*.9,.075)],[clay,ivory,ivory if k%2 else pale,shard],10,None,X,smooth=False)
        if k:s.pipe([(-w*.9,y+.045,z-.068),(0,y-.052,z-.066),(w*.9,y+.045,z-.068)],[.004,.013,.004],hot,4)
    for side in (-1,1):
        s.orb((side*.20,.30,.36),(.12,.12,.12),plum,8,5)
        for k in range(3):
            p=V((side*(.17+.10*k),.24-.05*k,.93-.09*k))
            s.loft([(p,.07,.055),(p+V((side*.04,.08,.055)),.045,.035),(p+V((side*.07,.18,.09)),.002,.002)],[wine,plum,lilac],6,None,X,smooth=False)
    s.pipe([(0,.38,.34),(0,.52,.33),(.05,.62,.42),(.03,.62,.52)],[.055,.036,.025,.004],[plum,wine,lilac,ember],7)
    s.bone='mask'
    s.orb((0,-.07,1.06),(.245,.225,.20),plum,12,7)
    # Porcelain snout and a grin.
    pt=lambda x,d,z:V((0,-.245,1.02))+V((x,-d,z))
    face=[(0,.055),(.09,.075),(.175,.045),(.205,-.03),(.17,-.10),(.09,-.135),(0,-.145),(-.09,-.135),(-.17,-.10),(-.205,-.03),(-.175,.045),(-.09,.075)]
    plate(s,pt,face,[(.30,.085,milk,1.03),(.70,.064,ivory,1),(.94,.02,ivory,.93),(1.,-.02,clay,.9)])
    s.loft([(pt(0,.06,.028),.062,.045),(pt(0,.115,.034),.058,.042),(pt(0,.12,.034),.045,.03)],[shard,lilac,plum],9,None,X)
    for side in (-1,1):
        s.orb(pt(side*.024,.125,.034),(.013,.02,.008),ink,6,3)
        for k in range(3):
            x=side*(.03+.048*k)
            s.loft([(pt(x,.075-.012*k,-.072),.016,.014),(pt(x,.082-.012*k,-.112),.002,.002)],milk,4,None,X,smooth=False)
        # Goggles, one lens cracked.
        o=V((side*.105,-.262,1.128))
        s.rod(o+Y*.05,o-Y*.045,.088,brass,11);s.rod(o-Y*.03,o-Y*.052,.070,ink,10)
        s.loft([(o-Y*.045,.060,.060),(o-Y*.066,.042,.042),(o-Y*.074,.006,.006)],[ember,hot,core] if side>0 else [hot,ember,core],9,-Y,X)
        s.pipe([(side*.185,-.20,1.13),(side*.25,-.08,1.12),(side*.225,.08,1.10)],.026,leather,6)
        # Ears like broken roof tiles.
        s.loft([((side*.13,-.05,1.20),.075,.045),((side*.20,-.03,1.36),.092,.034),((side*.25,.0,1.50),.050,.022),((side*.255,.02,1.58),.002,.002)],[plum,plum,wine,wine],7,None,X,smooth=False)
        s.loft([((side*.135,-.088,1.22),.045,.012),((side*.20,-.062,1.36),.058,.010),((side*.245,-.024,1.48),.004,.004)],[orange,red,garnet],6,None,X,smooth=False)
    s.pipe([(-.03,-.27,1.135),(0,-.285,1.145),(.03,-.27,1.135)],.022,brass,5)
    for k in range(3):s.loft([((0,-.02+.06*k,1.24),.03,.035),((0,.03+.07*k,1.33-.03*k),.002,.002)],lilac,5,None,X,smooth=False)
    for side in (-1,1):
        d='L' if side<0 else 'R'
        sh=(.27,.12,.86);wr=(.60,.17,1.16)
        bone(bones,'wing'+d,V((side*sh[0],sh[1],sh[2])),V((side*wr[0],wr[1],wr[2])),'body')
        bone(bones,'tip'+d,V((side*wr[0],wr[1],wr[2])),V((side*1.05,.2,1.0)),'wing'+d)
        wing(s,side,sh,wr,[(1.10,.18,1.18),(1.08,.22,.84),(.84,.24,.58)],[(.33,.18,.52)],'wing',[rust,orange,ember[1:]],[hot,core],.06,.040)
        hip=V((side*.20,-.13,.34));knee=V((side*.255,-.32,.30));foot=V((side*.175,-.41,.30))
        bone(bones,'leg'+d,hip,knee,'body');bone(bones,'claw'+d,knee,foot,'leg'+d)
        s.bone='leg'+d;limb(s,hip,knee,.095,plum)
        s.bone='claw'+d;s.orb(foot+V((side*.02,.0,.0)),(.075,.075,.085),wine,8,5)
        for k in (-1,0,1):s.pipe([foot+V((0,-.03,.05*k)),foot+V((-side*.05,-.095,.055*k)),foot+V((-side*.09,-.105,.06*k))],[.024,.018,.001],[wine,ivory,milk],5,smooth=False)
        arm=V((side*.31,-.12,.78));el=V((side*.42,-.26,.64));ha=V((side*.235,-.42,.52))
        bone(bones,'arm'+d,arm,el,'body');bone(bones,'fist'+d,el,ha,'arm'+d)
        s.bone='arm'+d;limb(s,arm,el,.065,plum)
        s.bone='fist'+d;limb(s,el,ha,.055,wine)
        for k in (-1,0,1):s.pipe([ha+V((0,-.01,.035*k)),ha+V((-side*.05,-.05,.04*k-.01)),ha+V((-side*.10,-.05,.045*k-.03))],[.022,.017,.001],[wine,ivory,milk],5,smooth=False)
    # The pot: iron belly, brass collar, a fuse already spitting.
    s.bone='bomb';o=V((0,-.47,.335))
    s.lathe(o,[(-.185,.07,None,.7),(-.13,.155,None,.85),(0,.20,None,1),(.10,.175,None,1.05),(.165,.10,None,1.05)],[night,iron,iron,steel,steel],12)
    s.lathe(o,[(-.028,.199,None,.8),(-.014,.209,None,1),(.014,.209,None,1.1),(.028,.198,None,.9)],brass,12)
    s.lathe(o,[(.15,.088,None,.8),(.165,.095,None,1),(.205,.095,None,1.1),(.215,.06,None,.8)],bronze,10)
    s.pipe([o+Z*.20,o+V((.03,-.02,.27)),o+V((-.01,-.05,.32)),o+V((.03,-.06,.36))],[.016,.014,.013,.012],leather,5)
    p=o+V((.03,-.06,.37))
    for k in range(6):
        a=TAU*k/6;dv=V((cos(a),sin(a)*.6,.5+.4*(k%2)))
        s.loft([(p,.020,.020),(p+dv*.075,.002,.002)],[core,ember],4,dv,smooth=False)
    for k in range(3):
        a=-TAU/4+(k-1)*.7;w=V((cos(a),sin(a),0))
        s.pipe([o+w*.196+Z*.075,o+w*.204+Z*.04+X*.015,o+w*.205-Z*.035-X*.01,o+w*.19-Z*.09],[.002,.011,.011,.002],hot,4)
    return s,bones,1.0

# ------------------------------------------------------------------ motion

def gait(n,g=1.,hip=(-33,2,33,13),leg=(9,4,0,36),foot=(19,0,-27,-26),arm=(25,1,-28,0),low=(-8,-30,-22,-5)):
    """One stride. The right side leads, the left follows half a cycle later."""
    keys={}
    for lag,d in [(2,'L'),(0,'R')]:
        for k,vals in [('hip',hip),('leg',leg),('foot',foot),('arm',arm),('low',low)]:
            if vals:keys[k+d]=loop(n,[(g*vals[(j+lag)%4],0,0) for j in range(5)])
    return keys

def sway(n,rows):return loop(n,rows+[rows[0]])

def strike(an,name,n,keys,moves=None,scales=None):an.clip(name,n,{k:track(*v) for k,v in keys.items()},False,{k:track(*v) for k,v in (moves or {}).items()},scales)

def move_prowler(an):
    an.clip('Idle',44,{'mantle':sway(44,[(0,0,0),(5,0,3),(0,0,0),(4,0,-3)]),'mask':sway(44,[(0,0,0),(-5,9,20),(-4,0,4),(-5,-8,-18)]),
        'armL':sway(44,[(0,0,0),(-9,0,0),(0,0,0),(4,0,0)]),'armR':sway(44,[(0,0,0),(5,0,0),(0,0,0),(-10,0,0)]),
        'scarf':sway(44,[(0,0,0),(-7,0,9),(2,0,-3),(-8,0,-9)])})
    # A loping run: long reach, folded recovery, blades carried back.
    n=12;w=gait(n,1.,(-52,-6,44,-6),(6,16,10,66),(16,-8,-34,-30),(34,14,-20,4),(-26,-38,-30,-12))
    w['mantle']=loop(n,[(18,5,-13),(13,0,0),(18,-5,13),(13,0,0),(18,5,-13)]);w['mask']=loop(n,[(-17,0,10),(-12,0,0),(-17,0,-10),(-12,0,0),(-17,0,10)])
    w['scarf']=loop(n,[(9,0,-8),(24,0,0),(9,0,8),(24,0,0),(9,0,-8)])
    an.clip('Walk',n,w,moves={'root':loop(n,[(0,0,z) for z in (-.05,.06,-.05,.06,-.05)])})
    lunge={'root':[(0,0,0,0),(5,0,.09,-.09),(8,0,-.27,-.10),(12,0,-.20,-.06),(19,0,0,0)]}
    legs={'hipR':[(0,0,0,0),(5,-14,0,0),(8,-42,0,0),(13,-30,0,0),(19,0,0,0)],'legR':[(0,0,0,0),(5,18,0,0),(8,14,0,0),(19,0,0,0)],
          'hipL':[(0,0,0,0),(5,-8,0,0),(8,34,0,0),(13,24,0,0),(19,0,0,0)],'legL':[(0,0,0,0),(5,20,0,0),(8,6,0,0),(19,0,0,0)]}
    # Right crescent rakes across, then the pair scissor shut.
    strike(an,'Attack',19,{**legs,'mantle':[(0,0,0,0),(5,-4,0,40),(8,20,0,-34),(12,16,0,-28),(19,0,0,0)],'mask':[(0,0,0,0),(5,0,0,-30),(8,-12,0,24),(19,0,0,0)],
        'armR':[(0,0,0,0),(5,-46,-44,30),(8,-74,8,-20),(12,-52,16,-22),(19,0,0,0)],'lowR':[(0,0,0,0),(5,-30,0,0),(8,18,0,0),(19,0,0,0)],
        'armL':[(0,0,0,0),(5,26,0,0),(8,40,0,0),(19,0,0,0)],'scarf':[(0,0,0,0),(5,0,0,-20),(9,14,0,34),(19,0,0,0)]},lunge)
    strike(an,'Attack_B',19,{**legs,'mantle':[(0,0,0,0),(5,-20,0,0),(8,34,0,0),(12,26,0,0),(19,0,0,0)],'mask':[(0,0,0,0),(5,10,0,0),(8,-26,0,0),(19,0,0,0)],
        **{'arm'+d:[(0,0,0,0),(5,-126,-k*30,0),(8,-48,k*16,k*10),(12,-28,k*20,k*12),(19,0,0,0)] for d,k in (('L',-1),('R',1))},
        **{'low'+d:[(0,0,0,0),(5,-44,0,0),(8,14,0,0),(19,0,0,0)] for d in 'LR'},'scarf':[(0,0,0,0),(5,-22,0,0),(9,34,0,0),(19,0,0,0)]},lunge)

def move_shieldguard(an):
    an.clip('Idle',56,{'mantle':sway(56,[(0,0,0),(-3,0,0)]),'mask':sway(56,[(0,0,0),(2,0,20),(0,0,0),(2,0,-20)]),'armL':sway(56,[(0,0,0),(-6,0,0)]),'lowR':sway(56,[(0,0,0),(-3,0,0)])})
    n=20;w=gait(n,.72,arm=None,low=None)
    w['mantle']=loop(n,[(5,6,-6),(2,0,0),(5,-6,6),(2,0,0),(5,6,-6)]);w['mask']=loop(n,[(-4,-5,5),(0,0,0),(-4,5,-5),(0,0,0),(-4,-5,5)])
    w['armL']=loop(n,[(14,0,0),(-4,0,0),(-20,0,0),(-4,0,0),(14,0,0)]);w['armR']=loop(n,[(-5,0,0),(0,0,0),(-5,0,0),(0,0,0),(-5,0,0)])
    an.clip('Walk',n,w,moves={'root':loop(n,[(0,0,z) for z in (-.01,.04,-.01,.04,-.01)])})
    # Shove with the whole door.
    strike(an,'Attack',19,{'mantle':[(0,0,0,0),(5,-12,0,26),(8,22,0,-20),(12,15,0,-14),(19,0,0,0)],'armR':[(0,0,0,0),(5,30,0,0),(8,-44,0,0),(12,-30,0,0),(19,0,0,0)],
        'lowR':[(0,0,0,0),(5,-14,0,0),(8,34,0,0),(12,24,0,0),(19,0,0,0)],'mask':[(0,0,0,0),(5,6,0,-20),(8,-12,0,16),(19,0,0,0)],
        'hipL':[(0,0,0,0),(8,22,0,0),(19,0,0,0)],'hipR':[(0,0,0,0),(5,-20,0,0),(8,-24,0,0),(19,0,0,0)],'legR':[(0,0,0,0),(5,26,0,0),(8,4,0,0),(19,0,0,0)]},
        {'root':[(0,0,0,0),(5,0,.09,-.03),(8,0,-.24,-.02),(12,0,-.17,0),(19,0,0,0)]})
    # Swing the door aside and bring the poker over the top.
    strike(an,'Attack_B',19,{'mantle':[(0,0,0,0),(5,-18,0,-30),(8,26,0,28),(12,20,0,20),(19,0,0,0)],'armR':[(0,0,0,0),(5,-4,30,0),(8,6,38,0),(13,4,26,0),(19,0,0,0)],
        'armL':[(0,0,0,0),(5,-138,14,0),(8,-58,-8,0),(12,-26,-6,0),(19,0,0,0)],'lowL':[(0,0,0,0),(5,-52,0,0),(8,30,0,0),(12,26,0,0),(19,0,0,0)],'mask':[(0,0,0,0),(5,10,0,16),(8,-14,0,-18),(19,0,0,0)]},
        {'root':[(0,0,0,0),(5,0,.06,-.02),(8,0,-.16,-.03),(12,0,-.10,0),(19,0,0,0)]})

def move_hexer(an):
    float_=lambda n:{'root':loop(n,[(0,0,z) for z in (0,.045,0)])}
    an.clip('Idle',60,{'mantle':sway(60,[(0,0,0),(-4,0,3)]),'mask':sway(60,[(0,0,0),(5,6,10),(0,0,0),(5,-6,-10)]),'armR':sway(60,[(0,0,0),(-8,0,0)]),'armL':sway(60,[(0,0,0),(-14,0,0),(-4,0,0),(-18,0,0)]),
        'hipL':sway(60,[(0,0,0),(4,0,0)]),'hipR':sway(60,[(0,0,0),(-4,0,0)])},moves=float_(60))
    n=22;w=gait(n,.50,arm=None,low=None)
    w['mantle']=loop(n,[(6,4,-5),(4,0,0),(6,-4,5),(4,0,0),(6,4,-5)]);w['mask']=loop(n,[(-5,-4,5),(-2,0,0),(-5,4,-5),(-2,0,0),(-5,-4,5)])
    w['armR']=loop(n,[(4,0,0),(-10,0,0),(-20,0,0),(-6,0,0),(4,0,0)]);w['armL']=loop(n,[(-10,0,0),(0,0,0),(8,0,0),(0,0,0),(-10,0,0)])
    an.clip('Walk',n,w,moves={'root':loop(n,[(0,0,z) for z in (0,.03,0,.03,0)])})
    strike(an,'Attack',26,{'mantle':[(0,0,0,0),(6,-14,0,12),(9,18,0,-14),(17,10,0,-8),(26,0,0,0)],'mask':[(0,0,0,0),(6,-10,0,-8),(9,8,0,10),(26,0,0,0)],
        'armR':[(0,0,0,0),(6,-58,-12,0),(9,-30,6,0),(17,-24,4,0),(26,0,0,0)],'lowR':[(0,0,0,0),(6,-36,0,0),(9,26,0,0),(17,16,0,0),(26,0,0,0)],
        'armL':[(0,0,0,0),(6,-96,30,0),(14,-104,34,0),(26,0,0,0)],'lowL':[(0,0,0,0),(6,-30,0,0),(26,0,0,0)]},{'root':[(0,0,0,0),(6,0,.03,.10),(9,0,-.10,-.02),(26,0,0,0)]})
    # Mending: staff raised in both hands' reach, the whole robe lifting off the ground.
    strike(an,'Attack_B',26,{'mantle':[(0,0,0,0),(9,-20,0,0),(17,-16,0,0),(26,0,0,0)],'mask':[(0,0,0,0),(9,-16,0,0),(26,0,0,0)],
        'armR':[(0,0,0,0),(9,-88,-10,0),(17,-80,-14,0),(26,0,0,0)],'lowR':[(0,0,0,0),(9,12,0,0),(26,0,0,0)],
        'armL':[(0,0,0,0),(9,-128,34,0),(17,-118,40,0),(26,0,0,0)],'hipL':[(0,0,0,0),(10,12,0,0),(26,0,0,0)],'hipR':[(0,0,0,0),(10,14,0,0),(26,0,0,0)]},{'root':[(0,0,0,0),(9,0,0,.17),(17,0,0,.13),(26,0,0,0)]})

def move_cinderlobber(an):
    an.clip('Idle',52,{'mantle':sway(52,[(0,0,0),(-4,0,0)]),'mask':sway(52,[(0,0,0),(4,8,12),(0,0,0),(4,-8,-12)]),'armR':sway(52,[(0,0,0),(-10,0,0)]),'armL':sway(52,[(0,0,0),(5,0,0)])})
    n=22;w=gait(n,.66)
    w['mantle']=loop(n,[(7,8,-6),(4,0,0),(7,-8,6),(4,0,0),(7,8,-6)]);w['mask']=loop(n,[(-6,-6,4),(-2,0,0),(-6,6,-4),(-2,0,0),(-6,-6,4)])
    an.clip('Walk',n,w,moves={'root':loop(n,[(0,0,z) for z in (-.015,.04,-.015,.04,-.015)])})
    # The coals leave on the first frames, so the clip opens on the recoil and ends on the reload.
    brace={'hipL':[(0,0,0,0),(3,-26,0,0),(9,-20,0,0),(30,0,0,0)],'hipR':[(0,0,0,0),(3,-26,0,0),(9,-20,0,0),(30,0,0,0)],'legL':[(0,0,0,0),(3,42,0,0),(9,32,0,0),(30,0,0,0)],'legR':[(0,0,0,0),(3,42,0,0),(9,32,0,0),(30,0,0,0)]}
    strike(an,'Attack',30,{**brace,'mantle':[(0,0,0,0),(2,30,0,0),(5,-16,0,0),(9,6,0,0),(15,-6,0,-14),(21,-10,0,-18),(30,0,0,0)],'mask':[(0,0,0,0),(2,-22,0,0),(5,16,0,0),(15,-10,0,-22),(30,0,0,0)],
        'armL':[(0,0,0,0),(2,-44,0,0),(6,-60,18,0),(12,-30,8,0),(30,0,0,0)],'armR':[(0,0,0,0),(2,-40,0,0),(6,-40,-10,0),(14,-120,-26,0),(19,-150,-14,0),(23,-120,-20,0),(30,0,0,0)],'lowR':[(0,0,0,0),(14,-30,0,0),(19,-64,0,0),(30,0,0,0)]},
        {'root':[(0,0,0,0),(3,0,.05,-.13),(6,0,.07,-.08),(12,0,0,-.02),(30,0,0,0)]})
    strike(an,'Attack_B',30,{**brace,'mantle':[(0,0,0,0),(2,34,0,10),(5,-20,0,-6),(10,8,0,0),(18,2,0,0),(30,0,0,0)],'mask':[(0,0,0,0),(2,-26,0,0),(5,20,0,0),(12,-16,0,0),(20,-12,0,0),(30,0,0,0)],
        'armL':[(0,0,0,0),(2,-20,0,0),(6,-84,30,0),(13,-134,24,0),(17,-112,24,0),(21,-134,24,0),(30,0,0,0)],'armR':[(0,0,0,0),(2,-20,0,0),(6,-84,-30,0),(13,-134,-24,0),(17,-112,-24,0),(21,-134,-24,0),(30,0,0,0)]},
        {'root':[(0,0,0,0),(3,0,.05,-.14),(6,0,.08,-.08),(13,0,0,0),(17,0,0,.05),(21,0,0,0),(30,0,0,0)]})

def move_firearcher(an):
    an.clip('Idle',48,{'mantle':sway(48,[(0,0,0),(-3,0,4)]),'mask':sway(48,[(0,0,0),(0,0,14),(0,0,0),(2,0,-14)])})
    n=16;w=gait(n,.92,arm=None,low=None)
    w['mantle']=loop(n,[(9,4,-6),(6,0,0),(9,-4,6),(6,0,0),(9,4,-6)]);w['mask']=loop(n,[(-8,0,5),(-5,0,0),(-8,0,-5),(-5,0,0),(-8,0,5)])
    an.clip('Walk',n,w,moves={'root':loop(n,[(0,0,z) for z in (-.02,.045,-.02,.045,-.02)])})
    # Loosed on the first frame. The hand flies back, finds the quiver, and nocks again.
    arrow={'arrow':[(0,1),(1,.001),(14,1),(28,1)]}
    strike(an,'Attack',28,{'mantle':[(0,0,0,0),(2,-7,0,26),(6,-4,0,18),(12,-8,0,30),(20,0,0,10),(28,0,0,0)],'mask':[(0,0,0,0),(2,2,0,-24),(12,4,0,-24),(28,0,0,0)],
        'armR':[(0,0,0,0),(2,14,-58,-24),(5,4,-52,-20),(11,-126,-46,0),(14,-136,-30,0),(20,-40,-10,0),(28,0,0,0)],'lowR':[(0,0,0,0),(2,18,0,0),(5,10,0,0),(11,-64,0,0),(14,-72,0,0),(20,-16,0,0),(28,0,0,0)],
        'armL':[(0,0,0,0),(2,-16,0,0),(6,6,0,0),(14,16,0,0),(28,0,0,0)],'fistL':[(0,0,0,0),(2,16,0,0),(5,-10,0,0),(9,0,0,0)]},{'root':[(0,0,0,0),(2,0,.05,.0),(8,0,.02,-.02),(28,0,0,0)]},arrow)
    strike(an,'Attack_B',28,{'mantle':[(0,0,0,0),(2,-16,0,20),(7,-12,0,14),(13,14,0,10),(20,6,0,4),(28,0,0,0)],'mask':[(0,0,0,0),(2,12,0,-18),(13,-8,0,-10),(28,0,0,0)],
        'armR':[(0,0,0,0),(2,10,-66,-30),(6,0,-50,-20),(12,-118,-40,0),(15,-130,-26,0),(21,-34,-8,0),(28,0,0,0)],'lowR':[(0,0,0,0),(2,22,0,0),(12,-70,0,0),(21,-14,0,0),(28,0,0,0)],
        'armL':[(0,0,0,0),(2,-34,0,0),(7,-22,0,0),(14,20,0,0),(28,0,0,0)],'hipR':[(0,0,0,0),(3,-24,0,0),(14,-16,0,0),(28,0,0,0)],'legR':[(0,0,0,0),(3,30,0,0),(14,20,0,0),(28,0,0,0)]},{'root':[(0,0,0,0),(3,0,.04,-.05),(28,0,0,0)]},arrow)

def flap(n,amp,lag=.75,bias=0.,beats=1):
    """Shoulder leads, wrist follows, so the leaf cups the air on the way down."""
    keys={};m=8*beats
    for side,d in [(-1,'L'),(1,'R')]:
        for part,a,shift in [('wing',amp,0.),('tip',amp*.72,lag)]:
            keys[part+d]=loop(n,[(0,-side*(bias+a*cos(TAU*beats*j/m-shift)),0) for j in range(m+1)])
    return keys

def flyer(an,idle,walk,amp,bob,trail):
    for name,n,a,lean in [('Idle',idle,amp*.82,0),('Walk',walk,amp,14)]:
        w=flap(n,a);w['body']=loop(n,[(lean-3,0,0),(lean+4,0,0),(lean-3,0,0)]);w['mask']=loop(n,[(-lean*.8+2,0,4),(-lean*.8-3,0,0),(-lean*.8+2,0,4)])
        for key,a0 in trail:w[key]=loop(n,[(a0-lean*.4,0,0),(a0*1.5+6-lean*.4,0,0),(a0-lean*.4,0,0)])
        an.clip(name,n,w,moves={'body':loop(n,[(0,0,-bob),(0,0,bob*.4),(0,0,bob),(0,0,0),(0,0,-bob)])})

def drops(an,legs,rest=.16):
    """Out of the air: wings fold, then the body lands and settles."""
    lift=an.arm.data.bones['body'].head_local.z
    def shut(f0,f1,a,b):return {k+d:track((0,0,0,0),(f0,0,-s*a,0),(f1,0,s*b,s*18),(22,0,s*(b+6),s*20)) for s,d in ((-1,'L'),(1,'R')) for k in ('wing','tip')}
    limp={k:track((0,0,0,0),(6,30,0,0),(17,-26,0,0),(22,-18,0,0)) for k in legs}
    an.clip('Death',22,{'body':track((0,0,0,0),(5,-30,0,0),(13,-74,14,30),(17,-86,8,44),(22,-82,8,46)),'mask':track((0,0,0,0),(5,-22,0,0),(17,16,0,20),(22,8,0,24)),**shut(5,15,46,40),**limp},False,
            {'body':track((0,0,0,0),(5,0,.05,.10),(16,0,.10,-lift+rest+.01),(19,0,.10,-lift+rest+.04),(22,0,.10,-lift+rest))})
    an.clip('Death_B',22,{'body':track((0,0,0,0),(4,18,0,0),(10,70,40,-20),(16,92,22,-60),(19,84,16,-64),(22,88,16,-66)),'mask':track((0,0,0,0),(5,20,0,0),(16,-30,0,-16),(22,-20,0,-20)),**shut(4,13,56,52),**limp},False,
            {'body':track((0,0,0,0),(4,0,-.05,.05),(16,0,-.16,-lift+rest+.04),(19,0,-.16,-lift+rest+.07),(22,0,-.16,-lift+rest+.03))})
    an.clip('Death_C',24,{'body':track((0,0,0,0),(5,-20,30,80),(11,-50,20,200),(18,-88,12,300),(21,-80,8,306),(24,-85,8,308)),'mask':track((0,0,0,0),(6,-26,0,0),(18,14,0,16),(24,6,0,18)),**shut(6,17,20,46),**limp},False,
            {'body':track((0,0,0,0),(5,0,.05,.12),(18,0,.18,-lift+rest+.01),(21,0,.18,-lift+rest+.04),(24,0,.18,-lift+rest))})

def move_ashwing(an):
    flyer(an,22,14,40,.05,[('legL',10),('legR',14),('tail0',12),('tail1',16)])
    # The hit lands as the clip begins: rake, then beat hard to climb out.
    beat=flap(26,56,beats=2)
    for d,s in (('L',-1),('R',1)):
        for k in ('wing','tip'):beat[k+d]=[(0,(0,s*34,0)),(3,(0,s*52,0))]+[p for p in beat[k+d] if p[0]>=7]
    strike_=lambda name,keys,moves:an.clip(name,26,{**beat,**{k:track(*v) for k,v in keys.items()}},False,{k:track(*v) for k,v in moves.items()})
    rake={'fistL':[(0,-30,0,0),(4,24,0,0),(26,0,0,0)],'fistR':[(0,-30,0,0),(4,24,0,0),(26,0,0,0)],'tail0':[(0,30,0,0),(6,-24,0,0),(14,14,0,0),(26,0,0,0)]}
    strike_('Attack',{'body':[(0,30,0,0),(3,42,0,0),(9,-26,0,0),(18,-12,0,0),(26,0,0,0)],'mask':[(0,-26,0,0),(3,-34,0,0),(9,18,0,0),(26,0,0,0)],'armL':[(0,-96,0,0),(4,-28,0,0),(26,0,0,0)],'armR':[(0,-104,0,0),(4,-20,0,0),(26,0,0,0)],**rake},
        {'body':[(0,0,-.10,-.08),(3,0,-.24,-.12),(10,0,.08,.10),(26,0,0,0)]})
    strike_('Attack_B',{'body':[(0,-30,0,0),(3,-44,0,0),(9,-12,0,0),(26,0,0,0)],'mask':[(0,24,0,0),(9,6,0,0),(26,0,0,0)],'legL':[(0,-84,0,0),(3,-96,0,0),(9,20,0,0),(26,0,0,0)],'legR':[(0,-76,0,0),(3,-100,0,0),(9,26,0,0),(26,0,0,0)],
        'clawL':[(0,20,0,0),(4,-30,0,0),(26,0,0,0)],'clawR':[(0,20,0,0),(4,-30,0,0),(26,0,0,0)],**rake},{'body':[(0,0,-.12,.0),(3,0,-.24,-.06),(10,0,.10,.12),(26,0,0,0)]})
    drops(an,['legL','legR','tail0','armL','armR'])

def move_bombwing(an):
    flyer(an,16,11,34,.035,[])
    beat=flap(30,46,beats=3)
    # Let go, bounce upward with the lost weight, then drag the next pot out from under a wing.
    hidden=(0,.42,.24)
    pot=[(0,0,0,0),(1,*hidden),(15,*hidden),(21,0,0,0),(30,0,0,0)]
    legs={**{'leg'+d:[(0,0,0,0),(2,34,-k*26,0),(8,22,-k*14,0),(18,14,-k*20,0),(23,0,0,0),(30,0,0,0)] for d,k in (('L',-1),('R',1))},**{'arm'+d:[(0,0,0,0),(2,-40,-k*46,0),(8,-70,-k*50,0),(17,10,-k*20,0),(23,0,0,0),(30,0,0,0)] for d,k in (('L',-1),('R',1))}}
    for name,body,head in [('Attack',[(0,0,0,0),(3,-16,0,0),(9,12,0,0),(18,6,0,0),(30,0,0,0)],[(0,0,0,0),(3,22,0,0),(12,26,0,0),(20,14,0,0),(30,0,0,0)]),
                           ('Attack_B',[(0,0,0,0),(3,-10,14,0),(8,8,-14,0),(13,8,14,0),(18,6,-8,0),(30,0,0,0)],[(0,0,0,0),(4,-14,12,0),(9,-14,-12,0),(14,-14,12,0),(20,10,0,0),(30,0,0,0)])]:
        an.clip(name,30,{**beat,**{k:track(*v) for k,v in {**legs,'body':body,'mask':head}.items()}},False,{'body':track((0,0,0,0),(5,0,0,.20),(14,0,0,.06),(30,0,0,0)),'bomb':track(*pot)})
    drops(an,['legL','legR','armL','armR'],.36)

MOVES={'prowler':move_prowler,'shieldguard':move_shieldguard,'hexer':move_hexer,'cinderlobber':move_cinderlobber,'firearcher':move_firearcher,'ashwing':move_ashwing,'bombwing':move_bombwing}
SHAPES={'prowler':prowler,'shieldguard':shieldguard,'hexer':hexer,'cinderlobber':cinderlobber,'firearcher':firearcher,'ashwing':ashwing,'bombwing':bombwing}

# A bent back needs turning further to lie flat; a pot or a door needs room underneath.
FALL={'prowler':dict(back=108,face=62,low=.16,nose=.34),'shieldguard':dict(back=84,low=.29,nose=.30,hold='R',spin=False),'hexer':dict(back=86,low=.24,nose=.26,hold='R'),
      'cinderlobber':dict(back=72,face=70,low=.62,nose=.42,spin=False),'firearcher':dict(back=82,low=.24,nose=.20)}
def build(name):
    rigkit.reset()
    s,bones,scale=SHAPES[name]()
    s.v=[v*scale for v in s.v]
    for b in bones:
        for k in ('head','tail'):b[k]=V(b[k])*scale
    arm=rigkit.build_armature('Kiln_'+name,bones)
    model=s.mesh('FiredClay',arm,.19*scale)
    an=Animator(arm)
    MOVES[name](an)
    flying='body' in an.rest
    an.clip('Hit',7,{('body' if flying else 'mantle'):[(0,(0,0,0)),(2,(-19,7,-10)),(7,(0,0,0))],'mask':[(0,(0,0,0)),(3,(-14,0,8)),(7,(0,0,0))]},False)
    if not flying:falls(an,**FALL.get(name,{}))
    publish('kiln_'+name,[arm,model])

if __name__=='__main__':
    for name in (sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else SHAPES):build(name)
