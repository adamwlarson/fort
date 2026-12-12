"""Fort 38. A hand-built mountain hall from 4 m bays. Run in Blender with -b -P wright.py.

Z points up. Doors swing about a real hinge and stair flights run from y=-2 to +6.
Each piece, including its paint, contact shadows and inlay, has one render surface.
"""
import os,sys
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from sculpt import *

G = '*edaa4a'; B='*a96b3a'; BR='*82512b'
dark='292437'; iron='*343549'; ash='56556b'; stone='6c6e83'; light='858899'; lime='b2afaa'
jade='216376'; wave='238691'; sky='!4ad8e2'; sun='!ffd169'
bark='4a2c2c'; oak='72422f'; pine='ad6a3a'; warm='905032'; cream='d5b583'
colours=['646375','746f80','767587','65667b','5d6177']
wood=['995835','ae6941','945235','9e653e','a2603a']
both=(-1,1)
def finish(s,key,leaf=None):
    key=key.lower()
    if '--' in sys.argv and key not in sys.argv[sys.argv.index('--')+1:]:return
    objs=[s.mesh('Crown_'+key,ao=.27)]
    if leaf:
        door=leaf.mesh('Door',ao=.18)
        door.location=(-1.182,0,.036)
        objs.append(door)
    publish('kiln_wright_'+key,objs)
    rigkit.reset()

def panel(s,outline,y,depth,c,along=False):
    # Extrude a vertical silhouette, with a cooler shaded return edge.
    rows=[]
    for d in [1,-1]:
        ring=[]
        for row in outline:
            x,z=row[:2]
            xyz=V((x,y+d*.5*depth,z))
            if along:xyz=V((xyz.y,xyz.x,xyz.z))
            ring.append(s.pt(xyz,c,row[2] if len(row)>2 else 1.))
        rows.append(ring)
    if along:rows.reverse()
    s.face(rows[0][::-1]);s.link(rows[0],rows[1],False);s.face(rows[1])

def rail(s,a,b,w,d,c):
    x,y,z=a
    dx,dy,dz=V(b)-V(a)
    s.block(mix(a,b,.5),(w,d,math.hypot(dx,dz)),c,.029,lean=math.atan2(dx,dz))

def pillars(s,x,z0,z1,size,masonry=False):
    d=z1-z0
    s.block((x,0,z0+d*.5),(size,size,d),stone if masonry else oak,.061)
    for z,w,h,c in [(.17,1.28,.34,ash),(.41,1.12,.17,B),(.58,1.06,.18,iron),(d-.5,1.08,.27,iron),(d-.35,1.18,.101,B),(d-.16,1.25,.29,light if masonry else bark)]:
        s.block((x,0,z0+z),(w*size,w*size,h),c,.03)

def floors():
    for kind in ['Foundation','StoneFloor','WoodFloor']:
        wood_floor=kind=='WoodFloor'
        s=Sculpt()
        if kind=='Foundation':
            # Square plinth with a walking skirt, exactly as wide as the convex collider.
            s.loft([((0,0,z),r*2**.5,r*2**.5,v) for z,r,v in [(-1.60,2.696,.54),(-.65,2.696,.72),(-.595,2.676,.88),(-.08,2.068,1.)]],ash,4,angle=pi/4,smooth=False)
            for j in range(4):
                a=j*pi/2;n=V((sin(a),-cos(a),0));u=Z.cross(n)
                for i in range(6):
                    prev=None
                    for radius,z,g in [(2.697,-.62,.67),(2.72,-.589,.83),(2.121,-.071,1.03),(2.055,-.051,1.08)]:
                        row=[s.pt(radius*n+((i+k)/3-1)*radius*u+Z*z,colours[(j+i)%5],g) for k in [.012,.988]]
                        if prev:s.link(prev,row,False,True)
                        prev=row
        else:
            # A coffered underside reads as a ceiling when the player walks below.
            s.block((0,0,-.238),(3.999,3.999,.169),oak if wood_floor else ash,.03)
            for x in [-1.887,0,1.887]:
                s.block((x,0,-.341),(.214,3.995,.115),bark if wood_floor else stone,.014)
            for y in [-1.841,1.841]:
                s.block((0,y,-.343),(3.994,.285,.113),pine if wood_floor else light,.015)
                for x in [-1.812,0,1.812]:
                    s.block((x,y,-.386),(.343,.316,.048),B,.01)
            for sign in both:
                s.block((.947*sign,0,-.321),(1.565,3.392,.037),warm if wood_floor else stone,.011)
        s.block((0,0,-.136),(3.99,3.99,.125),bark if wood_floor else dark)
        if wood_floor:
            for i in range(8):
                x=-1.771+(i+.5)*.44275
                s.block((x,0,-.056),(.437,3.55,.112),wood[i%5],.012)
                for y in [-1.64,1.64]:
                    s.rod((x,y,-.012),(x,y,.002),.034,iron,6)
        else:
            for j in range(4):
                N=4 if j%2 else 3
                for i in range(N):
                    w=3.562/N
                    s.block(((i+.5)*w-1.781,(j-1.5)*.889,-.071),(w-.004,.881,.142),s.rng.choice(colours),.024)
        for j in range(4):
            a=j*pi/2;n=V((sin(a),-cos(a),0));u=Z.cross(n)
            s.block(n*1.89-Z*.079,(3.994,.213,.159),oak if wood_floor else ash,.017,a)
            s.block(n*1.769-Z*.016,(3.51,.039,.032),B,.006,a)
            s.block((u+n)*1.765-Z*.017,(.212,.212,.037),G,.01,a+pi/4)
        finish(s,kind)

def posts():
    for masonry in [False,True]:
        s=Sculpt()
        pillars(s,0,0,4.995,.595,masonry)
        for j in range(4):
            a=j*pi/2;n=V((sin(a),-cos(a),0))
            s.block(n*.295+Z*2.527,(.226,.048,3.31),jade if masonry else bark,.014,a)
            for z in [.85,4.21]:
                s.gem(n*.301+Z*z,.163,n,sky if masonry else G,B)
        if masonry:
            for z in [1.27,2.59,3.91]:
                s.block((0,0,z),(.68,.68,.135),light,.018)
        else:
            for z in [1.11,3.96]:
                s.block((0,0,z),(.647,.647,.111),B,.02)
        finish(s,"StoneColumn" if masonry else "WoodPost")

def stairs():
    for masonry in [False,True]:
        s=Sculpt()
        # A single tapered mass below the treads gives the stair its carved stringers.
        panel(s,[(-2,0,.56),(6,0,.52),(6,4.932,1.03)],0,3.436,ash if masonry else bark,True)
        for j in range(20):
            y=-2+(j+.5)*.4;z=(j+1)*.25
            s.block((0,y,z-.165),(3.568,.398,.328),colours[(2*j)%5] if masonry else wood[j%5],.023)
            s.block((0,y-.195,z-.048),(3.583,.057,.091),B if j%5==4 else (light if masonry else pine),.018)
        for sign in both:
            x=sign*1.718
            # Inset the skirt in the existing collision wedge. Brace each bay.
            s.block((x,2,.134),(.094,7.238,.24),ash if masonry else pine,.017)
            for bay in range(4):
                y=-.66+bay*1.875;h=.57+bay*1.172
                s.block((x,y,h*.5),(.117,.206,h),light if masonry else oak,.025)
                dy=.491 if bay==3 else .938
                s.block((x,y+dy,h*.49),(.064,dy*2-.23,h*.746),stone if masonry else warm,.023)
                if bay:
                    s.gem((x,y+dy,h*.5),.231,X*sign,jade,B)
            s.block((x,5.923,2.36),(.111,.142,4.69),light if masonry else oak,.017)
            s.block((x,2.09,2.36),(.111,8.978,.182),B,.014,tilt=math.atan2(5,8))
            for j in range(5):
                z=1.25*j;y=-1.88+j*1.948
                s.block((x,y,z+.52),(.223,.228,1.139),stone if masonry else oak)
                s.block((x,y,z+1.078),(.294,.308,.124),B)
                s.gem((x,y-.171,z+1.072),.111,-Y,sky,G)
            for z,w,tint in [(.16,.145,ash if masonry else bark),(.4,.074,iron),(.947,.137,light if masonry else oak),(1.018,.061,G if masonry else pine)]:
                s.block((x,2,2.5+z),(.189,9.32,w),tint,.018,tilt=math.atan2(5,8))
        finish(s,"StoneStairs" if masonry else "WoodStairs")
def fan(s,x,z,w,y,d,rim,opening):
    # Cusped window, framed by three inset silhouettes.
    for n,(wid,h,c) in enumerate([(1,1,dark),(.859,.90,rim),(.712,.821,opening)]):
        v=w*wid
        panel(s,[(x-v,z-.795*h,.84),(x+v,z-.795*h,.84),(x+v,z+.387*h),(x,z+1.06*h,1.18),(x-v,z+.387*h)],y+d*n*.035,.102,c)
    s.block((x,y+d*.125,z),(.056,.075,1.68),iron,.012)
    s.block((x,y+d*.13,z+.185),(w*1.57,.079,.063),iron,.012)

def walls():
    for masonry in [False,True]:
        for window in [False,True]:
            s=Sculpt()
            s.block((0,0,2.5),(3.993,.354,4.986),dark)
            for j in range(9):
                count=3+j%2
                w=3.72/count
                for i in range(count):
                    if j>1 and not masonry:continue
                    s.block(((i+.5)*w-1.86,0,.33+.518*j),(w-.012,.441,.509),s.rng.choice(colours),.033)
            if not masonry:
                for j in range(9):
                    s.block(((j-4)*.389,0,2.849),(.384,.413,3.564),wood[j%5],.034)
            for x in [-1.725,1.725]:
                pillars(s,x,0,4.987,.423,masonry)
            for z,h,c in [(.159,.285,ash),(1.097,.186,stone if masonry else bark),(4.546,.137,B),(4.794,.39,ash if masonry else bark)]:
                s.block((0,0,z),(3.995,.536,h),c,.028)
            for d in both:
                # A broad gusset at each eave and a low recessed sill.
                for u in both:
                    rail(s,(1.731*u,d*.27,3.72),(1.021*u,d*.27,4.549),.207,.153,stone if masonry else oak)
                if window:
                    if masonry:
                        fan(s,0,2.814,.45,.236*d,d,light,sun)
                        for u in both:
                            rail(s,(u*.872,.239*d,1.158),(u*.872,.239*d,4.496),.226,.152,light)
                            for z in [1.68,4.047]:s.gem((u*.871,.309*d,z),.16,Y*d,sky,B)
                    else:
                        for u in both:
                            fan(s,u*.707,2.698,.506,.232*d,d,B,sun)
                            rail(s,(u*.744,.274*d,1.113),(u*1.335,.274*d,1.859),.156,.151,oak)
                        s.block((0,.241*d,2.863),(.225,.14,3.388),oak)
                    s.block((0,.262*d,1.832 if not masonry else 1.969),(2.87 if not masonry else 1.46,.323,.141),light if masonry else pine)
                    s.gem((0,d*.304,4.143),.225,Y*d,sky,G)
                elif masonry:
                    # Cut-stone pier with an oxidized bronze buckle.
                    s.block((0,.231*d,2.77),(.455,.141,3.396),light,.044)
                    for z in [1.38,4.241]:s.block((0,.282*d,z),(.61,.184,.182),ash,.022)
                    s.gem((0,.303*d,2.825),.476,Y*d,jade,B)
                    s.gem((0,.574*d,2.825),.185,Y*d,sky,G)
                else:
                    for u in both:rail(s,(u*1.63,d*.246,1.215),(-u*1.62,d*.246,4.494),.278,.148,bark)
                    s.gem((0,.33*d,2.837),.313,Y*d,jade,B)
            finish(s,("StoneSlit" if window else "StoneWall") if masonry else ("WoodWindow" if window else "WoodWall"))

def doorways():
    for masonry in [False,True]:
        s=Sculpt()
        for x in [-1.598,1.598]:
            pillars(s,x,0,4.995,.626,masonry)
            for z in [.763,1.738,2.715,3.647]:
                s.block((x,0,z),(.773,.767,.109),iron if not masonry else ash,.022)
            for d in both:
                s.block((x,d*.318,2.175),(.215,.105,2.871),jade if masonry else bark)
                for z in [1.194,3.216]:s.gem((x,d*.362,z),.174,d*Y,sky if masonry else G,B)
        s.block((0,0,4.329),(3.97,.559,1.301),ash if masonry else bark,.034)
        for i in range(5):
            s.block(((i-2)*.755,0,4.697),(.741,.724,.549),colours[i] if masonry else wood[i],.032)
        for side in both:
            for sign in both:
                rail(s,(sign*1.36,side*.344,3.663),(sign*.318,side*.344,4.323),.289,.16,light if masonry else pine)
                rail(s,(sign*1.36,side*.341,3.53),(sign*.318,side*.341,4.19),.073,.2,B)
            s.block((0,side*.386,4.616),(3.994,.149,.103),G,.019)
            s.gem((0,side*.422,4.293),.544,Y*side,jade,G)
            s.gem((0,side*.713,4.293),.279,Y*side,sky,G)
        s.block((0,0,3.695),(2.47,.591,.197),oak if not masonry else stone,.027)
        finish(s,"StoneArch" if masonry else "WoodDoorway")
        leaf=Sculpt()
        leaf.block((1.185,0,1.768),(2.366,.177,3.507),dark)
        for j in range(7):
            leaf.block(((j+.5)*.338,0,1.764),(.33,.235,3.501),[jade,'24536a','21536b'][j%3] if masonry else wood[j%5],.018)
        for z in [.179,.645,2.712,3.389]:
            leaf.block((1.179,0,z),(2.377,.318,.175),iron if masonry else bark,.027)
            for d in both:
                for x in [.241,.839,1.571,2.139]:
                    leaf.rod((x,d*.139,z),(x,d*.196,z),.055,B,6)
        for d in both:
            y=d*.141
            # Four brass returns meet at the door's central device.
            for sign in both:
                for direction in both:
                    rail(leaf,(1.18,y,1.707+direction*.958),(1.18+sign*.784,y,1.707),.096,.081,B)
            inset=len(leaf.v)
            leaf.gem((1.18,d*.183,1.708),.481,Y*d,jade if not masonry else '7a3531',G)
            leaf.gem((1.18,d*.47,1.708),.211,Y*d,sky if not masonry else sun,G)
            for p in leaf.v[inset:]:p.y=d*.151+(p.y-d*.151)*.283
            leaf.rod((2.078,d*.116,1.345),(2.078,d*.23,1.345),.084,G,8)
        finish(s,"StoneGate" if masonry else "WoodDoor",leaf)

def balustrades():
    for masonry in [False,True]:
        s=Sculpt()
        if masonry:
            s.block((0,0,.368),(3.994,.501,.719),ash)
            for j in range(5):
                x=(j-2)*.79
                s.block((x,0,.442),(.779,.534,.561),colours[j],.045)
                if j%2==0:
                    s.block((x,0,1.012),(.776,.495,.542),light,.051)
                    s.block((x,0,1.258),(.798,.584,.124),ash)
            s.block((0,0,.753),(3.994,.618,.149),stone)
            s.block((0,0,.671),(3.994,.571,.069),B,.014)
            for d in both:s.gem((0,.272*d,1.003),.167,Y*d,sky,G)
        else:
            for x in [-1.827,0,1.827]:
                s.block((x,0,.649),(.266,.291,1.296),oak)
                for z in [.291,1.128]:s.block((x,0,z),(.318,.329,.092),B)
            for z in [.193,1.211]:s.block((0,0,z),(3.99,.284,.205),pine)
            for sign in both:
                for j in both:rail(s,(.057*sign,0,.651+.507*j),(1.751*sign,0,.652-.507*j),.128,.155,oak)
                for d in both:s.gem((sign*.911,.091*d,.684),.159,Y*d,sky,B)
        finish(s,"Battlement" if masonry else "WoodRailing")
def gables():
    for masonry in [False,True]:
        for shape in ['tri','half','pent','rect']:
            s=Sculpt()
            base=3 if shape in ['pent','rect'] else 0
            major=light if masonry else pine;minor=ash if masonry else bark
            if base:
                s.block((0,0,1.515),(3.984,.296,2.968),ash if masonry else oak)
                for x in [-1.833,1.833]:
                    s.block((x,0,1.51),(.228,.386,2.966),major)
                for d in both:
                    fan(s,0,1.338,.482,d*.19,d,major,sun)
                    for j in both:
                        rail(s,(1.668*j,d*.16,.446),(.39*j,d*.16,2.838),.152,.083,minor)
                        rail(s,(1.668*j,d*.16,2.79),(.99*j,d*.16,2.02),.128,.086,major)
            if shape!='rect':
                top=3. if shape=='half' else 1.5
                tx=2. if shape=='half' else 0.
                panel(s,[(-2.,base,.79),(2.,base,.79),(tx,base+top,1.14)],0,.281,stone if masonry else warm)
                for d in both:
                    for x in [-1.934,1.934]:
                        rail(s,(x,.175*d,base+.039),(tx,.175*d,base+top-.053),.151,.134,major)
                    for x in [-1.44,-.88,-.4,0,.4,.88,1.44]:
                        height=((x+2)*.75 if tx else (2-abs(x))*.75)-.16
                        if height>.16:s.block((x,.146*d,base+height/2),(.088,.1,height),minor)
                    s.gem((tx*.59,d*.223,base+top*.365),.332 if tx==0 else .477,Y*d,sky if masonry else sun,G)
            for z,h,c in [(.13,.242,minor),(.273,.064,B)]:s.block((0,0,z),(3.989,.452,h),c,.015)
            if base:s.block((0,0,2.88),(3.989,.391,.21),minor)
            finish(s,("StoneGable_" if masonry else "WoodGable_")+shape)

def roof_side(s,masonry,side,base,slope):
    # Individual overlapping shingles and a solid timber soffit. Pitch 3 in 4.
    rows=8 if slope else 4
    top=2. if slope else 0.
    def pt(y):return (y if side==1 else -y,base+(y+2)*.75)
    lo=-2.26 if not base else -2.05
    length=(top-lo)*1.25
    ang=math.atan(.75)*side
    mid=pt((lo+top)*.5)
    s.block((0,mid[0],mid[1]-.087),(3.987,length,.173),bark,.022,tilt=ang)
    for x in [-1.806,0,1.806]:
        s.block((x,mid[0],mid[1]-.127),(.176,length,.239),oak,.024,tilt=ang)
    tint_set=['285a79','235071','2c6687','296888','205477','256985'] if masonry else ['bf6431','c37332','bd5b2c','dd8c3e','ce7234','ce783a']
    for j in range(rows):
        low=lo+j*(top-lo)/rows;high=low+(top-lo)/rows
        # Stagger the vertical seams on successive courses.
        xs=[-2.002]+[i*.57-2.+(.285 if j%2 else .571) for i in range(7 if j%2 else 6)]+[2.002]
        for i in range(len(xs)-1):
            w=xs[i+1]-xs[i]-.009
            c=tint_set[s.rng.randrange(len(tint_set))]
            x=(xs[i+1]+xs[i])*.5
            outline=[]
            for y,d,g in [(low,.006,.62),(low-.018,.063,.89),(low,.137,1.19),(low+.062,.138,1.03),(high+.015,.067,.86),(high+.014,-.082,.58)]:
                v,z=pt(y)
                outline.append((v,z+d,g))
            if side==1:outline.reverse()
            panel(s,outline,x,w,c,True)
        y,z=pt(low)
        if j==0:
            s.block((0,y,z-.061),(3.993,.243,.245),iron if masonry else oak,.032)
            s.block((0,y-side*.118,z-.037),(3.998,.073,.089),G,.012)
            for x in [-1.17,1.17]:
                s.gem((x,y-side*.153,z-.065),.138,-Y*side,sky if masonry else sun,B)
    for sign in both:
        s.block((1.953*sign,mid[0],mid[1]+.097),(.092,length,.162),B,.013,tilt=ang)
    if not slope or side==1:
        y,z=pt(top)
        s.block((0,y,z+.092),(3.993,.321,.159),B,.021)
        s.block((0,y,z+.194),(3.995,.091,.072),G,.013)
        for x in [-1.775,1.775]:
            s.block((x,y,z+.127),(.146,.365,.265),iron,.031)

def finial(s,z,scale=1.):
    for low,r1,high,r2,c in [(0,.295,.132,.289,B),(.132,.217,.287,.192,G),(.27,.191,.479,.259,jade),(.476,.266,.546,.247,G),(.55,.231,.981,.013,G)]:
        s.loft([((0,0,h*scale+z),r*scale,r*scale,g) for h,r,g in [(low,r1,.741),(high,r2,1.12)]],c,8,angle=pi/8,smooth=False)

def turret(s,masonry):
    s.block((0,0,-.003),(4.274,4.274,.219),bark,.044)
    for i in range(4):
        a=i*pi/2;n=V((sin(a),-cos(a),0))
        s.block(n*2.147+Z*.042,(4.302,.108,.155),B,.022,a)
    def eaves(z,w,h,count,top):
        for i in range(count):
            low=w-(w-top)*i/count
            high=w-(w-top)*(i+1)/count
            base=z+i*h/count
            crown=z+(i+1)*h/count
            c=(['226687','225877','254f75','265a82'] if masonry else ['c76b31','cf7837','b9592d','c46536'])[i%4]
            s.loft([((0,0,k),r*2**.5,r*2**.5,g) for k,r,g in [(base-.05,low-.063,.63),(base,low+.039,.74),(base+.07,low+.039,1.19),(crown+.071,high-.055,.89)]],c,4,angle=pi/4,smooth=False)
            for m in range(4):
                a=m*pi/2;n=V((sin(a),-cos(a),0));u=Z.cross(n)
                s.rod((n+u)*(low+.049)+Z*(base+.049),(n+u)*(high-.011)+Z*(crown+.037),(.067,.06),G if i in [0,count-1] else B,6)
                if i==0:s.block(n*(low+.069)+Z*base,(low*2,.061,.083),G,.011,a)
    if masonry:
        eaves(.093,2.3,1.585,4,.988)
        s.block((0,0,2.219),(2.06,2.06,1.201),iron,.072)
        for i in range(4):
            a=i*pi/2;n=V((sin(a),-cos(a),0));u=Z.cross(n)
            for x in [-.57,-.19,.19,.57]:
                s.block(n*1.028+u*x+Z*2.174,(.243,.081,.918),sun,.021,a)
            for z in [1.712,2.713]:s.block(n*1.072+Z*z,(2.196,.117,.119),B,.025,a)
        eaves(2.72,1.44,2.464,6,.212)
        finial(s,5.241,.902)
    else:
        eaves(.129,2.281,2.28,6,.233)
        finial(s,2.456,.697)

def roofs():
    for masonry in [False,True]:
        for shape in ['Slope','Ridge','Peak',('Spire' if masonry else 'Cap')]:
            s=Sculpt()
            if shape in ['Spire','Cap']:turret(s,masonry)
            else:
                roof_side(s,masonry,1,3 if shape=="Peak" else 0,shape=="Slope")
                if shape!="Slope":roof_side(s,masonry,-1,3 if shape=="Peak" else 0,False)
                if shape=="Peak":
                    for i in both:
                        first=len(s.v)
                        for j in both:
                            pillars(s,j*1.692,0,3.11,.353,masonry)
                        for p in s.v[first:]:p.y+=i*1.789
                        s.block((0,i*1.841,2.802),(3.997,.272,.422),jade if masonry else oak,.028)
                        s.block((0,i*1.978,2.812),(3.991,.119,.108),G,.017)
                        s.gem((0,i*2.01,2.853),.323,Y*i,sky if masonry else sun,B)
            finish(s,("Slate" if masonry else "Thatch")+shape)

def fittings():
    s=Sculpt()
    for z,w,h,c in [(0,.617,.2,ash),(.191,.493,.094,B),(.281,.383,.481,iron),(.712,.389,.108,G)]:
        s.loft([((0,0,z),w,w,.82),((0,0,z+h),w,w,1.09)],c,8,angle=pi/8,smooth=False)
    for z,w,h,u,c in [(.78,.39,.407,.689,iron),(1.149,.704,.108,.721,B),(1.26,.634,.077,.544,'!ec5019')]:
        s.loft([((0,0,z),w,w,.75),((0,0,z+h),u,u,1.08)],c,10,smooth=False)
    for i in range(6):
        a=i*pi/3;n=V((sin(a),-cos(a),0))
        s.rod(n*.431+Z*.766,n*.685+Z*1.386,(.087,.035),G,6)
        s.gem(n*.369+Z*.488,.168,n,sun,B)
    finish(s,'Brazier')
    s=Sculpt()
    for z,w,h,c in [(0,.322,.239,ash),(.214,.189,4.475,oak),(.344,.211,.119,B),(3.228,.212,.17,B),(4.566,.211,.208,G)]:
        s.rod((0,0,z),(0,0,z+h),w,c,8)
    s.block((0,0,4.253),(1.948,.136,.144),B)
    for x in [-.928,.928]:s.gem((x,0,4.255),.153,-Y,sky,G)
    finial(s,4.591,.558)
    finish(s,'BannerPole')

def quarry():
    # Three luminous samples with cut corners and a stack of basalt blanks.
    # Leave the operator's line of sight on the right clear.
    s=Sculpt()
    for z,w,d,h,c in [(.091,3.417,.991,.178,ash),(.192,3.328,.932,.083,B),(.555,3.191,.891,.663,dark),(.884,3.364,.93,.135,iron),(.996,3.475,1.03,.112,light)]:
        s.block((0,-.51,z),(w,d,h),c,.025)
    for j in [-1,1]:
        x=j*.758
        s.block((x,-.979,.548),(1.357,.114,.566),jade,.039)
        for i in [-1,1]:
            s.block((x+i*.399,-1.025,.532),(.127,.107,.127),G,.013,lean=pi/4)
        s.gem((x,-1.038,.542),.195,-Y,sky,B)
    for x in [-1.52,0,1.52]:
        s.block((x,-.932,.54),(.196,.213,.791),stone,.029)
        s.gem((x,-1.051,.548),.133,-Y,G,B)
    for j in range(3):
        for i in range(2):
            s.block((-1.147+.056*(j%2),-.272-.403*i,1.153+.19*j),(.756,.379,.184),colours[j+i],.027)
    s.block((1.11,-.494,1.157),(.646,.603,.202),ash,.028)
    s.block((1.17,-.477,1.361),(.641,.607,.19),light,.038,spin=.174)
    for j in range(3):
        x=-.552+.284*j
        p=V((x,-.512,1.086))
        s.rod(p-Z*.039,p+Z*.034,.143,B,8)
        s.loft([(p+Z*h,r,r,g) for h,r,g in [(.027,.083,.68),(.115,.12,.83),(.318-j*.058,.097,1.),(.454-j*.068,.011,1.19)]],[sky,'!639ddd','!c699ff'][j],6,smooth=False)
    finish(s,'Quarry')

if __name__=='__main__':
    rigkit.reset()
    for make in [floors,posts,stairs,walls,doorways,balustrades,gables,roofs,fittings,quarry]:
        make()
