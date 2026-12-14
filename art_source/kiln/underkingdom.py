"""Fort 49 | The Underkingdom. Blender 5 background rebuild. Z up, faces -Y.
Rigid articulated parts have local pivots for telegraph-driven posing at runtime.
Each character uses one shared painted shader, including its emissive inlays.
"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sculpt import *
random.seed(49)

night='*1d2339'; lead='*374059'; brass='*b36827'; gilt='*ffce68'; fire='!ff5b12'
pearl='!fff4a8'; mint='!78ffca'; dusk='*492a62'; pale='*e9ebcf'; bark='*372445'
sea='*157468'; rose='!ff6289'; pulse='!9b5bff'; frost='!64eaff'; ice='*699bb9'
objects=[]
def begin():
    global s,objects
    rigkit.reset();s=Sculpt();objects=[]
def part(name,p=(0,0,0)):
    global s
    obj=s.mesh(name,ao=.19)
    obj.data.transform(Matrix.Translation(-V(p)))
    obj.location=p
    objects.append(obj);s=Sculpt()
def export(key):
    rigkit.export(objects,'kiln_deep_'+key)
def band(p,r,h,col,b=1,n=14):
    s.lathe(p,[(-h*.5,r*.97,r*b*.97,.77),(-h*.31,r,r*b,.98),(h*.24,r,r*b,1),(h*.5,.95*r,.95*r*b,1.2)],col,n,smooth=False)
def pin(p,r,c,axis=-Y,trim=gilt):
    s.gem(p,r,axis,jewel=c,rim=trim)
def prong(path,r,col,n=8):
    s.pipe(path,r,col,n,smooth=False)
def ring(p,r,w,col,u=X,v=Z,n=24):
    path=[V(p)+r*(u*cos(TAU*i/n)+v*sin(TAU*i/n)) for i in range(n+1)]
    s.pipe(path,w,col,7)
def blade(p,d,r,col,width=.32):
    p=V(p);d=V(d)
    s.loft([(p,.45*r,width*r),(p+d*.33,r,width*r),(p+d*.61,.88*r,width*r*.82),(p+d,.003,.003)],col,6,axis=d.normalized(),ref=Y,smooth=False)
def curl(path,r,c,tip):
    prong(path,[v*r for v in [1,.82,.56,.33,.02]],c,9)
    prong(path[-3:],[r*.612,r*.36,.008],tip,9)
def torch(p,r,glow):
    p=V(p)
    for i in range(3):
        a=TAU*i/3
        q=p+r*.17*(X*cos(a)+Y*sin(a))
        prong([q,q+Z*r*.42,q+Z*r*.73+X*r*.15,q+Z*r*(.88+.48*(i==1))-.17*r*X],[r*.18,r*.2,r*.12,.002],glow if i!=1 else pearl,7)

def finish(key):
    part(key.capitalize())
    export(key)
def arch(p,r,c,trim,w=.2):
    p=V(p)
    for j in range(11):
        a=pi*(j-5)/11
        s.block(p+r*(X*sin(a)+Z*cos(a)),(r*.282,w*2,w*2.4 if j!=5 else w*3.7),c if j!=5 else trim,w*.21,lean=a)
def lamp(p,r,c):
    p=V(p)
    s.orb(p,(r,r,1.6*r),c,8,4)
    for d in [-1,1]:band(p+d*r*Z*1.33,r*.86,r*.6,brass,n=8)
    for i in range(4):
        u=X*sin(i*pi/2)+Y*cos(i*pi/2)
        prong([p-1.4*Z*r+u*.68*r,p+u*r,p+1.4*Z*r+u*.68*r],.084*r,gilt,5)
# Lift house. An iron-toothed winch, open grate and a pair of working lamps.
begin()
for i in range(9):
    s.block((0,-1.91+i*.39,.036),(3.72,.37,.14),leather if i%2 else bronze)
for d in [-1,1]:
    s.block((d*.83,-.34,.17),(.133,4.22,.18),steel)
    for j in range(4):
        s.block((2.18*d,.35,.51+j*1.02),(1,1.65,1.),lead if j%2 else iron,.1)
        s.block((2.18*d,-.51,.84+j*1.02),(1.04,.32,.21),brass,.05)
    s.block((d*1.69,-.45,3.81),(1.79,.46,.29),brass,.07,lean=-d*.7)
    s.rod((d*2.2,-.59,3.35),(d*2.2,-1.43,3.35),.074,brass)
    lamp((d*2.2,-1.36,2.76),.302,core)
    for j in range(4):
        s.block((d*(1.71-j*.4),.1,1.92),(.1,.18,3.48),bronze)
    s.block((d*1.65,-.74,.6),(.18,.18,1.16),brass)
    s.rod((d*1.65,-.74,1.13),(d*1.65,-1.95,.23),.09,gilt)
s.block((0,.38,4.21),(5.82,1.99,.68),bronze,.12)
s.block((0,.38,4.68),(6.32,2.23,.32),night,.08)
for j in range(4):s.block((0,.55,j+.48),(3.6,.52,1),night)
arch((0,-.14,1.88),1.75,lead,gilt,.23)
for r,c in [(1.05,brass),(.77,gilt),(.61,mint)]:ring((0,-.69,4.41),r,.09,c)
for i in range(12):
    a=TAU*i/12
    s.block((1.1*sin(a),-.69,4.41+1.1*cos(a)),(.27,.36,.4),brass,.048,lean=a)
pin((0,-.63,4.42),.59,mint)
finish('lift')

begin()
s.block((0,0,.36),(1.78,2.06,.34),iron,.068)
for d in [-1,1]:
    for j in [-1,1]:
        q=V((d*.75,j*.679,.317))
        s.rod(q-X*.124,q+X*.124,.34,night,12)
        s.rod(q+X*.126*d,q+X*.18*d,.26,brass)
        pin(q+X*.19*d,.121,core,X*d)
        s.block((d*.809,j*.9,.899),(.16,.181,1.03),brass,lean=d*.11)
    for j in range(3):
        s.block((d*(.768+.03*j),0,.677+.27*j),(.17,1.87,.25),bronze if j!=1 else leather,lean=d*.11)
        s.block((0,d*.93,.677+.27*j),(1.59,.16,.25),bronze if j!=1 else leather)
    s.block((d*.85,0,1.39),(.2,2.13,.15),gilt)
    s.block((0,d*.947,1.39),(1.59,.18,.15),gilt)
    pin((0,d*1.02,1),.34,core,Y*d)
finish('cart')

# Hoard with an articulated casket lid, cut gems and coin rolls.
begin()
s.block((0,0,.496),(2.01,1.27,.982),leather,.098)
for j in [-1,1]:
    s.block((.786*j,0,.55),(.219,1.389,1.011),brass)
    s.block((0,0,.58+j*.39),(2.13,1.38,.146),gilt)
for n in range(26):
    x=random.uniform(-.86,.86);y=random.uniform(-.48,.48)
    s.rod((x,y,.95),(x,y,1.15+random.random()*.19),.174,random.choice([gilt,gold,core,teal]),7)
part('Strongbox')
for i in range(8):
    a=(i-3.5)*pi/8
    s.block((0,.67*sin(a),1.058+.67*cos(a)),(2.148,.263,.14),plum,.029,tilt=-a)
for d in [-1,1]:
    s.rod((d*.71,0,1.033),(d*.942,0,1.033),.718,brass,14)
pin((0,-.703,1.014),.374,mint)
part('Lid',(0,.636,1.01));export('hoard')

def fungus(p,h,c,g):
    p=V(p)
    q=p+Z*h+X*.14*h
    path=[p-Z*.07*h,p+Z*.24*h,p+Z*.55*h+X*.08*h,q]
    prong(path,[h*.156,h*.088,h*.064,h*.051],'497481',10)
    s.lathe(q,[(-.097*h,.08*h,None,.71),(-.045*h,.324*h,None,1.),(-.015*h,.39*h,None,1.)],g,16)
    s.lathe(q,[(-.019*h,.41*h,None,.74),(.033*h,.395*h,None,.82),(.136*h,.308*h,None,1),(.21*h,.166*h,None,1.2),(.239*h,.019*h,None,1.3)],c,16)
    for i in range(11):
        a=TAU*i/11;u=X*sin(a)+Y*cos(a)
        s.orb(q+h*(.343*u+.087*Z),(.034*h,.034*h,.032*h),g,6,3)
        if i%2:
            t=q+.307*h*u;end=t-Z*h*(.14+.2*random.random())
            s.rod(t,end,.004*h,'279698',5)
            s.orb(end,(.009*h,.009*h,.022*h),g,6,3)
        prong([q-Z*h*.097+u*h*.07,q+u*h*.315-Z*h*.042,q+u*h*.395-Z*h*.021],.011*h,'8d6a93',5)

begin()
for i,(p,h,c,g) in enumerate([((0,0,0),17,'216998',mint),((-4,1,0),10,'5565aa',frost),((4,-3,0),6,'a64d91',rose),((-1,-3,0),4,'ca605b',core)]):
    fungus(p,h,c,g)
for i in range(7):
    a=TAU*i/7;t=V((3*sin(a),3*cos(a),0))
    prong([t-Z*8,t,t+Z*1.3,t*1.57+Z*3.2],[2,1.5,1.1,.013],'194054',7)
finish('spire0')
begin()
for i in range(4):
    fungus((sin(i*1.55)*.78,cos(i*1.55)*.7,0),2.27-.421*i,['754396','214b97','963969','457bab'][i],[mint,teal,rose,sky][i])
finish('garden0')

# Dwarven cliff tenements, suspended orange windows and peaked copper roofs.
def tower(p,r,h):
    p=V(p)
    s.block(p+Z*h*.37,(r*2,r*2,h*1.27),lead,.16*r)
    for d in [-1,1]:
        for k in [-1,1]:
            s.block(p+r*(X*d+Y*k)+Z*h*.39,(.32*r,.32*r,h*1.26),iron,r*.064)
    for n in range(3):
        z=(1.-.32*n)*h
        s.block(p+Z*z,(2.56*r,2.56*r,.27*r),bronze,.066*r)
        for i in range(4):
            a=pi*i/2
            for d in [-1,0,1]:
                t=p+r*(X*(1.01*sin(a)+d*.54*cos(a))-Y*(1.01*cos(a)-d*.54*sin(a)))+Z*(z-.157*h)
                s.block(t,(r*.233,r*.08,h*.161),random.choice([core,hot,night]),.022,spin=a)
    for i in range(4):
        r1=r*(2.9-i*.67)
        s.block(p+Z*(h+r*(.23+.429*i)),(r1,r1,r*.45),sea,.07*r)
        s.block(p+Z*(h+r*(.044+.429*i)),(r1,r1,r*.097),gilt)
    s.rod(p+Z*(h+r*1.66),p+Z*(h+r*2.56),(r*.21,.015),gilt)
begin()
tower((0,1,0),3.46,21)
tower((-5,-1,0),1.86,14)
tower((4,-2,0),2.17,9)
arch((0,-2.79,4),3.87,steel,gilt,.51)
finish('spire1')
begin()
for i in range(4):
    s.block((0,0,.26+.466*i),(1.28,1.28,.44),iron if i%2 else lead,.08,spin=i*.093)
s.block((0,0,2.),(1.62,1.62,.23),brass)
lamp((0,0,2.57),.36,core)
finish('garden1')

def prism(p,h,r,c,g,tilt=0.):
    p=V(p);u=Z*cos(tilt)+X*sin(tilt)
    s.loft([(p-.19*h*u,r,r,.54),(p+.59*h*u,r,r,1.),(p+.79*h*u,.883*r,.883*r,1.22),(p+h*u,.01,.01,1.32)],c,6,axis=u,smooth=False)
    prong([p+.628*h*u,p+.68*h*u],[r*1.034,r],g,6)
    for d in [-1,1]:
        prong([p+.8*h*u+X*d*r*.6,p+h*u],[.112*r,.001],g,5)
begin()
for i in range(9):
    x=(i-4)*2.
    prism((x,abs(x)*.361,0),27-abs(x)*1.24-3*(i%2),1.358,'9168c9' if i%2 else '3695b9',pulse if i%2 else frost,x*.046)
for j in [0,1]:
    ring((0,-1.88,12),5.66-j*.55,.21 if not j else .066,gilt if not j else frost)
for d in [-1,1]:
    s.rod((d*5,-2,0),(d*5,-2,12),(.98,.52),pale)
    for i in range(4):band((d*5,-2,i*3),1.03,.33,gilt)
    arch((0,-2,12),5,pale,gilt,.5)
for i in range(12):
    a=i*TAU/12;u=X*sin(a)+Z*cos(a)
    blade(V((0,-2.41,12))+u*1.21,u*3.42,.711,'c99fff' if i%2 else sky,.213)
pin((0,-2.42,12),1.298,pearl)
finish('spire2')
begin()
for j in range(5):prism((j*.387-.75,sin(j*2.1)*.4,0),3.-abs(j-2)*.74,.42,'636ec2' if j%2 else '5290ca',frost if j%2 else pulse,(j-2)*.38)
finish('garden2')

def stack(p,h,r):
    p=V(p)
    s.rod(p-Z*8,p+Z*h,(r*1.36,r),iron,9)
    for n in range(5):
        q=p+Z*h*(1.-.17*n)
        band(q,r*(1.21+.066*n),r*.491,brass,1.,10)
        band(q-Z*r*.38,r*(1.11+.066*n),r*.21,hot,1.,10)
    torch(p+Z*h,r*1.79,hot)
    for d in [-1,1]:
        a=p+X*r*d*.81-Z*.18*h
        prong([a,a+X*d*r*.75,a+X*d*r*.75+Z*h*.72,a+Z*h*.84],[.21*r]*4,bronze,9)
begin()
for x,h,r in [(-6,15,1.75),(-3,22,1.66),(1,12,2.7),(6,17,1.23)]:stack((x,2,0),h,r)
s.block((0,-.8,1.41),(13.2,5.,13.2),night,.69)
for d in [-1,1]:
    for i in range(3):s.block((d*(3.4+i),-3.39,3.21),(.61,.14,6.81),hot,.06)
    prong([(d*3,-3.45,7),(d*3,-4.66,5),(d*3,-4.66,-12)],[.56,.62,.46],hot)
ring((0,-3.66,4),2.96,.371,bronze)
ring((0,-3.66,4),2.29,.18,fire)
pin((0,-3.5,4),1.91,fire)
finish('spire3')
begin()
for x,h in [(-.69,1.4),(.01,2.11),(.67,.7)]:stack((x,0,0),h,.32)
finish('garden3')

# Scuttling reliquary. The large warden uses the same articulated carapace.
begin()
s.orb((0,0,.94),(1.148,1.02,.84),night)
for i in range(3):
    band((0,0,1.05+i*.236),1.19-i*.139,.251,[brass,sea,bronze][i])
pin((0,-1.023,1.04),.49,mint)
prism((0,0,1.58),.916,.34,'46a393',mint)
part('Shell')
for i,d in enumerate((-1,1)):
    for j in range(3):
        t=V((d*.86,.571*(j-1),.96))
        u=t+V((d*(.78-.11*abs(j-1)),.343*(j-1),.283))
        prong([t,u,u+V((d*.45,.342*(j-1),-1.218))],[.236,.22,.021],bronze,7)
        s.orb(u,.278,sea,8,4)
        pin(u-Y*.185,.137,core)
    part('Foot'+str(i),(d*.78,0,.91))
    t=V((d*.918,-.63,1.04));u=t+V((d*.351,-.91,.012))
    s.rod(t,u,(.139,.227),gilt)
    s.orb(u,(.394,.45,.37),sea)
    for e in [-1,1]:prong([u+Z*e*.089,u-Y*.326+Z*e*.227,u-Y*.723+Z*.074*e],[.22,.203,.01],gilt)
    part('Arm'+str(i),t)
export('keeper')

# Ivara. Funeral veil of spectral ribbons, reliquary wings and a clockwork halo.
begin()
s.lathe((0,0,0),[(.09,1.67,1.34,.5),(2.2,1.,.93,.7),(3.29,.68,.62,1),(4.29,1.236,.882,1.1),(5.136,1.618,.941,1),(5.69,.5,.67,1.)],dusk,12)
for n in range(14):
    a=TAU*n/14;u=X*sin(a)-Y*cos(a)
    prong([Z*3.71+u*.72,Z*2.13+u*1.11,Z*1.38+u*1.45,Z*(.06+.67*(n%2))+u*2.22+X*.31],[.151,.31,.21,.007],['3d5597',teal,'126075'][n%3],6)
for h,r in [(2.97,.91),(3.316,.759),(4.944,1.62),(5.227,1.66)]:band((0,0,h),r,.149,gilt,.62)
for i in range(5):
    for d in [-1,1]:
        prong([(d*.08,-.901,3.66+i*.293),(d*.63,-.869,3.91+i*.272),(d*(.81+i*.15),0,4.23+i*.273)],[.085,.171,.066],pale,7)
pin((0,-.998,4.58),.65,mint)
part('Bodice',(0,0,3.21))
for i,d in enumerate((-1,1)):
    q=V((d*1.673,0,5.019));elbow=q+V((d*.736,.11,-1.666));wrist=elbow+V((d*.382,-1.33,-.68))
    s.rod(q,elbow,(.4,.246),dusk)
    s.rod(elbow,wrist,(.504,.371),sea)
    s.orb(elbow,.411,gilt)
    s.orb(q,(.771,.859,.711),sea)
    band(q,.847,.16,gilt)
    blade(q,(d*1.246,0,1.38),.53,gilt)
    pin(q-Y*.73,.37,mint)
    s.orb(wrist,.382,pale)
    for j in range(4):
        t=wrist+X*(j-1.5)*.195
        prong([t,t-Y*.55-Z*.17,t-Y*.83+Z*.16],[.106,.098,.028],pale)
    if i:
        a=wrist-Y*.39
        s.rod(a-Z*1.819,a+Z*2.989,.127,gilt)
        ring(a+Z*3.65,.738,.085,gilt)
        pin(a+Z*3.65,.411,mint)
        for k in [-1,0,1]:blade(a+Z*4.275+X*.337*k,(k*.26,0,.91-.311*abs(k)),.211,pale)
    part('Arm'+str(i),q)
    base=V((d*1.,.86,5.14))
    for j in range(9):
        a=.71-j*.227
        u=V((d*cos(a),.18,sin(a)))
        q=base+X*d*1.25+Z*(1.69-.366*j)
        tip=q+u*(4.49-j*.234)
        prong([base,q,tip],[.114,.307,.017],['347cad','45b4c4','827fc9'][j%3],6)
        s.rod(q+Z*.26,tip,(.079,.01),gilt if j%3==0 else frost,5)
        pin(q-Y*.295,.169,pearl)
    part('Wing'+str(i),base)
q=V((0,0,6.376))
s.orb(q,(.997,.894,1.12),night)
for d in [-1,1]:
    s.block(q+V((d*.348,-.851,.076)),(.514,.131,.136),mint,.035,lean=-d*.224)
    s.block(q+V((d*.569,-.639,.404)),(.981,.32,.295),gilt,.068,lean=-d*.402)
    prong([q+X*d*.91,q+V((d*1.12,-.28,-.61)),q+V((d*.645,-.72,-1.626))],[.351,.372,.022],brass)
    prong([q+X*d*.72,q+X*d*1.35+Z*.738,q+X*d*1.88+Z*2.17],[.333,.183,.011],gilt)
for j in range(7):
    blade(q+V(((j-3)*.283,-.39,.681)),((j-3)*.129,0,1.755-.281*abs(j-3)),.237,gilt if j%2==0 else mint)
pin(q-Y*.84+Z*.51,.369,mint)
part('Head',q)
for r,c in [(2.29,gilt),(2.51,teal),(2.79,brass)]:ring(q+Y*1.32,r,.071,c)
for j in range(18):
    a=j*TAU/18;t=q+Y*1.32+2.539*(X*sin(a)+Z*cos(a))
    s.block(t,(.316,.214,.637),brass,.04,lean=a)
    pin(t-Y*.111,.147,mint)
part('Moon',q+Y*1.32)
export('ivara')

# Orrox. A living smelter, six ram horns, hinged mandible and a trail of cinder.
begin()
s.orb((0,.38,3.55),(2.329,2.14,2.72),night,16,9)
for j in range(6):
    t=V((0,-1.406+.114*abs(3-j),1.866+.575*j))
    s.orb(t,(1.623-.114*abs(3-j),.522,.557),['77302b','893c24'][j%2])
    for d in [-1,1]:
        prong([t-Y*.5,t+X*d*1.38+Z*.23,t+X*d*1.91+Y*.73+Z*.4],[.061,.158,.026],hot,7)
for i in range(6):
    t=V((0,1.79+i*.993,3.37-.466*i));end=t+V((0,1.37,-.512))
    s.rod(t,end,(1.22-i*.159,1.-i*.158),iron)
    blade(t+Z*(.938-i*.113),(0,.8,1.22-i*.121),.398,hot)
pin((0,-1.96,3.55),1.18,hot)
part('Kiln',(0,0,2.36))
for i,d in enumerate((-1,1)):
    q=V((d*1.673,.58,.656))
    s.orb(q+Z*.68,(.967,1.15,1.436),iron)
    s.orb(q-Y*.761,(1.22,1.57,.73),night)
    for j in range(-1,2):
        t=q+X*j*.596-Y*1.95
        prong([t,t-Y*.41,t-Y*.834-Z*.49],[.334,.287,.009],pale)
    band(q+Z*.53,1.26,.306,brass)
    part('Foot'+str(i),q+Z*1.51)
    q=V((2.08*d,0,4.116));u=q+X*d*1.05-Z*1.53;w=u-Y*2.25-Z*.91
    s.rod(q,u,.792,night)
    s.rod(u,w,(.925,.78),iron)
    s.orb(q+Z*.139,1.191,lead,10,6,smooth=False)
    for j in range(4):
        a=j*.46;t=q+X*d*sin(a)*.76+Z*cos(a)*.86
        blade(t,(d*sin(a)*1.51,.24,cos(a)*1.71),.41,brass if j%2 else fire)
    s.orb(w,(.986,1.,.822),night)
    for j in [-1,0,1]:
        t=w+X*.549*j-Y*.53
        prong([t,t-Y*.657-Z*.146,t-Y*1.03-Z*.95],[.346,.237,.021],pale)
    pin(w+Z*.69-Y*.39,.469,core)
    part('Arm'+str(i),q)
    q=V((d*1.23,1.23,4.376))
    joint=q+V((d*2.43,.52,3.62))
    prong([q,joint,joint+V((d*1.06,0,1.66))],[.493,.33,.013],iron)
    tips=[joint+V((d*x,y,z)) for x,y,z in [(5.031,.5,-.66),(4.16,1.99,-2.36),(3.14,3.,-3.86),(1.636,3.75,-4.61),(-.04,4.4,-5.18),(-1.99,4.23,-5.72)]]
    for j,t in enumerate(tips):
        prong([joint,mix(t,joint,.55)+Z*.389,t],[.339,.241,.013],night)
        if j==0:continue
        a=tips[j-1]
        mid=mix(t,a,.5).lerp(joint,.22)
        for x,y in [(a,mid),(mid,t)]:
            s.loft([(joint,.05,.02),(mix(joint,mix(x,y,.5),.5)+Z*.19,(x-y).length*.29,.094),(mix(x,y,.5),(x-y).length*.53,.013)],['942630','c74021'][j%2],5,axis=(mix(x,y,.5)-joint).normalized(),ref=(x-y).normalized(),smooth=False)
            s.rod(x,y,.052,hot,5)
    part('Wing'+str(i),q)
q=V((0,-1.63,5.918))
s.orb(q,(1.695,1.434,1.319),iron,12,7,smooth=False)
s.orb(q-Y*1.53-Z*.151,(1.138,1.273,.636),night,10,5,smooth=False)
for d in [-1,1]:
    for j in range(3):
        t=q+X*d*(1.077+.243*j)+Y*.246+Z*(.73-.484*j)
        curl([t,t+X*d*.791,t+V((d*1.283,.677,.499)),t+V((d*1.519,1.26,1.416)),t+V((d*1.205,1.483,2.396-j*.437))],.48-.037*j,bronze,gilt if j!=1 else fire)
    s.orb(q+V((d*.53,-2.611,.128)),(.217,.143,.118),core)
    s.block(q+V((d*.956,-1.13,.259)),(.744,.317,.237),core,.061,lean=-d*.411)
    prong([q+V((d*.326,-1.246,.412)),q+V((d*1.23,-1.01,.831)),q+V((d*2.06,-.321,1.39))],[.212,.432,.008],brass)
    for j in range(5):
        t=q+V((d*(.942-.051*j),-.995-.353*j,-.43))
        prong([t,t-Z*(.51+.207*(j%2))],[.179,.004],pale,6)
pin(q+V((0,-1.192,.871)),.633,fire)
part('Head',q)
s.orb(q-Y*1.125-Z*1.163,(1.079,1.491,.327),iron,10,5)
s.orb(q-Y*1.26-Z*.976,(.936,1.221,.218),hot)
for d in [-1,1]:
    for j in range(4):
        t=q+V((d*(.957-j*.084),-1.1-j*.418,-1.11))
        prong([t,t+Z*.423],[.129,.008],pale,6)
part('Jaw',q-Z*.848)
export('orrox')

# Uneven volcanic columns. Invert and hang them in clusters to form the roof.
begin()
for i in range(8):
    a=TAU*i/7
    p=V((3.3*sin(a),3.3*cos(a),0)) if i<7 else V((0,0,0))
    r=random.uniform(1.54,2.7) if i<7 else 3.58
    h=random.uniform(6.,17.) if i<7 else 21.
    u=V((random.uniform(-.12,.12),random.uniform(-.11,.11),1))
    s.loft([(p-Z*12,r*1.49,r*1.51,.57),(p+u*h*.42,r*1.17,r,.82),(p+u*h*.86,r*.69,r*.819,1.),(p+u*h,r*.091,r*.16,1.17)],random.choice(['222139','312d48','263451','333659']),7,smooth=False)
finish('teeth')

# Thick carved platform skirting. A span can arrive anywhere along the centre.
for i in range(4):
    begin()
    for d in [-1,1]:
        t=V((d*5.15,0,0))
        for j in range(5):
            u=t+X*d*(j-2)*1.15
            r=random.uniform(.76,1.42)
            s.rod(u-Z*12-Y*.19,u-Z*.47,(r*.48,r),['1e4751','3b354d','3a3a63','3d2a3b'][i],7,smooth=False)
        if i==0:
            for j in range(5):
                t1=t+X*(j-2)*.81-Y*.69
                prong([t1-Z*.11,t1-Y*.7-Z*1.6,t1+X*.38-Z*3.41-Y*.73,t1-Z*(4+j*.769)],[.196,.231,.119,.016],'11635d',6)
                for k in range(3):
                    q=t1-Y*1.39-Z*(1.28+.77*k)
                    blade(q,((1 if k%2 else -1)*.69,-.12,-.67),.264,'248879')
                    s.orb(q,(.105,.116,.211),mint,6,3)
            for j in range(7):
                t1=t+X*(j-3)*.51-Y*.39
                s.orb(t1-Z*.139,(.679,.583,.449),'236761',8,4)
                for n in range(3):
                    blade(t1,(.27*(n-1),-.44,random.uniform(.34,.93)),.18,'319872' if n%2 else '49a97f')
        elif i==1:
            for j in range(4):
                t1=t+X*(j-1.5)*1.23
                s.block(t1-Y*.53-Z*2.71,(1.29,1.32,5.12),lead,.139)
                s.block(t1-Y*1.191-Z*1.82,(.36,.09,1.5),core)
            arch(t-Y*1.24-Z*3.09,2.49,bronze,gilt,.243)
        elif i==2:
            for j in range(4):
                t1=t+X*(j-1.5)*.96-Y*.96-Z*5
                prism(t1,4.41+random.random()*1.59,.67,'4263a1' if j%2 else '8a56ab',frost,.12*(j-1))
        else:
            for j in range(3):
                t1=t+X*(j-1)*1.24-Y*.63
                s.rod(t1-Z*7,t1-Z*.31,.57,bronze)
                for k in range(4):band(t1-Z*(.44+k*1.21),.66,.223,fire if k%2 else brass)
            for j in range(2):
                t1=t+X*(j-.5)*1.26-Y*1.04
                prong([t1-Z*.71,t1-Y*.56-Z*1.42,t1-Y*.7-Z*11.],[.166,.221,.171],fire,6)
    finish('skirt%d'%i)
