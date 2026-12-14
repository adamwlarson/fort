"""Fort 48 | The Three Oaths. Blender 5 background rebuild. Z up, faces -Y.
Rigid articulated parts have local pivots for telegraph-driven posing at runtime.
Each character uses one shared painted shader, including its emissive inlays.
"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sculpt import *
random.seed(48)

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
    rigkit.export(objects,'kiln_oath_'+key)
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

# Bront, the last bell founder. A cathedral bell in place of a breastplate,
# cast beard, suspended furnace core, cracked basalt boots and a double striker.
begin()
for i,d in enumerate((-1,1)):
    foot=(d*.986,0,0)
    s.block((d*.986,-.26,.413),(1.43,1.96,.78),night,.176)
    for j in (-1,0,1):s.block((d*.986+j*.431,-.82,.534),(.39,.888,.656),lead,.083)
    for h,r,c in [(.87,.66,gilt),(1.03,.61,fire),(1.29,.737,iron),(1.63,.76,bronze),(1.756,.78,gilt),(1.93,.569,night)]:
        band((d*.986,0,h),r,.367 if c in [night,iron] else .167,c)
    s.block((d*.986,-.618,1.393),(.784,.33,.761),brass,lean=pi/4)
    pin((d*.986,-.8,1.397),.352,fire)
    part('Foot'+str(i),(d*.986,0,1.91))
s.lathe((0,0,0),[(1.96,1.87,1.31,.7),(2.22,1.918,1.446,.86),(2.44,1.513,1.22,.86),(2.91,1.175,1.03,1),(3.65,1.448,1.221,1.1),(4.34,1.77,1.303,1.13),(4.75,1.228,1.,1.14)],iron,16,smooth=False)
for h,r,b,w,c in [(2.04,1.96,.76,.15,gilt),(2.23,1.9,.8,.107,fire),(2.406,1.71,.8,.16,brass),(2.84,1.319,.91,.226,bronze),(3.08,1.38,.86,.14,brass),(4.347,1.833,.76,.212,brass),(4.59,1.63,.76,.105,gilt)]:band((0,0,h),r,w,c,b,16)
for i in range(16):
    a=i*TAU/16;u=V((sin(a),-cos(a),0))
    s.block((1.486*u.x,1.16*u.y,2.54),(.227,.131,.562),brass,.036,spin=a,tilt=-.63)
    s.orb((1.845*u.x,1.381*u.y,2.094),.075,gilt,7,4)
for d in [-1,1]:
    for i in range(4):
        u=d*(.768+i*.185)
        s.block((u,-1.123+i*.113,3.741),(.16,.161,.847-i*.071),brass,.037,lean=d*.31)
        s.block((u,-1.22+i*.113,3.741),(.056,.061,.624-i*.071),fire,.012,lean=d*.31)
s.rod((0,-1.,3.76),(0,-1.546,3.76),.762,bronze,12)
ring((0,-1.551,3.76),.659,.091,gilt)
pin((0,-1.6,3.76),.536,fire)
s.block((0,-1.756,3.76),(.414,.101,.414),pearl,.034,lean=.785)
part('Heart',(0,0,2.3))
for i,d in enumerate((-1,1)):
    x=d*2.
    s.orb((x,0,4.077),(.735,.761,.774),night)
    s.rod((x,0,4.04),(x*1.37,-.58,2.361),.561,bronze)
    for h,r,c in [(2.61,.8,brass),(2.87,.863,iron),(3.117,.82,gilt),(3.282,.689,fire),(3.441,.653,night)]:
        band((x*1.32,-.38,h),r,.24 if c!=fire else .11,c)
    for h,r,c in [(4.05,1.044,gilt),(4.261,1.,bronze),(4.495,.918,iron),(4.729,.844,brass),(4.956,.653,gold),(5.082,.484,night)]:
        band((x,0,h),r,.246,c,1.14)
    pin((x,-1.017,4.544),.304,core)
    for k in (-1,0,1):torch((x+k*.26,0,5.16),.64 if k else 1.,fire)
    s.block((x*1.37,-.612,2.048),(1.128,1.198,1.05),lead,.157)
    for j in range(4):
        s.block((x*1.37+(j-1.5)*.286,-1.083,1.938),(.282,.598,.863),brass,.071)
    if i:
        s.rod((2.75,1.48,2.),(2.75,-2.38,2.),.179,bronze)
        for h,r,c in [(-2.77,.554,brass),(-2.55,.62,night),(-2.33,.64,fire),(-2.18,.733,iron),(-1.85,.583,gold)]:
            s.rod((2.75,h,2.),(2.75,h+.242,2.),r,c)
        s.block((2.75,-2.335,2.),(2.396,1.107,1.334),iron,.148)
        for dx in (-1,1):
            s.block((2.75+dx*.92,-2.335,2.),(.32,1.23,1.454),brass,.078)
            s.block((2.75+dx*1.166,-2.335,2.),(.167,1.173,1.317),fire,.043)
        pin((2.75,-2.933,2.),.391,fire)
    part('Arm'+str(i),(x,0,4.28))
s.orb((0,-.315,5.12),(1.138,1.018,1.187),night,14,8,smooth=False)
for d in (-1,1):
    s.block((d*.427,-1.249,5.353),(.799,.298,.162),core,.051,lean=-d*.245)
    s.block((d*.508,-1.25,5.627),(1.134,.436,.319),gilt,.058,lean=-d*.217)
    prong([(d*.845,-.957,5.262),(d*.769,-1.18,4.946),(d*.688,-1.157,4.31)],[.296,.311,.045],brass)
    curl([(d*.854,-.15,5.469),(d*1.36,-.12,5.61),(d*1.646,-.138,6.02),(d*1.733,-.032,6.461),(d*1.579,.131,6.968)],.343,bronze,gilt)
    for j in range(3):
        x=d*(.102+j*.179)
        prong([(x,-1.227,4.958),(x*1.08,-1.373,4.759),(x*.62,-1.376,4.113+j*.139)],[.143,.171,.014],brass if j%2 else gold)
s.block((0,-1.363,5.231),(.269,.432,.686),gold,.048)
band((0,-.301,5.943),1.108,.314,brass)
for i in range(9):
    a=i*TAU/9
    blade((.968*sin(a),-.301-.968*cos(a),5.954),(.21*sin(a),-.21*cos(a),.65+.218*cos(a*3)),.301,gilt,.47)
pin((0,-1.44,5.985),.243,hot)
part('Head',(0,0,4.69))
export('bell')


# The Briar Court. A mantis in a ball gown of green thorns and orchid petals.
def petal(a,b,w,c,vein):
    a,b=V(a),V(b);d=b-a
    s.loft([(a,w*.08,.083),(a+d*.42,w*.84,.188),(a+d*.67,w,.175),(a+d*.85,w*.62,.105),(b,.005,.005)],c,9,axis=d.normalized(),ref=Y,smooth=False)
    prong([a-Y*.09,a+d*.5-Y*.18,a+d*.72-Y*.152,b],[.031,.06,.037,.005],vein,5)
begin()
for i,d in enumerate((-1,1)):
    for j in range(3):
        q=.815-j*.867
        a=V((d*.43,q*.35,2.24));b=V((d*(2.36+j*.39),q,2.86-j*.29));c=V((b.x+d*.88,q*1.8,.045))
        prong([a,b,b.lerp(c,.42)-X*d*.18,c],[.27,.31,.24,.012],sea)
        s.orb(b,.364,bark);pin(b-Y*.31,.151,mint)
        blade(b,d*X*.49+Z*.84,.174,gold)
        prong([b,b.lerp(c,.4)-X*d*.18,c],[.199,.143,.007],gilt)
    part('Foot'+str(i),(d*.43,0,2.24))
    a=V((d*.45,.36,3.61))
    for j in range(7):
        b=V((d*(4.96-j*.19+.31*cos(j*2.)),.78+j*.136,7.21-j*.859))
        petal(a,b,.591 if j<4 else .41,['*199c80','*20656c',dusk,'*643958','*984265','*21605a',sea][j],mint if j%2==0 else rose)
        if j in (0,2,4):
            q=a.lerp(b,.728)-Y*.206
            pin(q,.32 if j==0 else .22,rose if j==2 else mint)
    part('Wing'+str(i),a)
s.lathe((0,0,0),[(1.34,.18,None,.55),(1.79,1.22,.974,.8),(2.35,1.29,1.,1),(2.99,.53,.51,.93),(3.56,.705,.626,1),(4.05,1.045,.636,1),(4.36,.926,.583,1),(4.59,.337,None,1)],bark,12)
for j in range(13):
    a=TAU*j/13;u=V((sin(a),-cos(a),0))
    petal(u*.45+Z*2.94,u*(2.14+.23*cos(5*a))+Z*(1.01+.42*sin(a*4)),.54,sea if j%2 else '*376f83',gilt)
    petal(u*.64+Z*2.98,u*2.05+Z*(2.22+.31*cos(a*3)),.481,'*ad3668' if j%2 else '*ee6383',rose)
for z in (3.,3.27,3.61,3.926):
    for d in (-1,1):
        s.block((d*.349,-.576,z),(.89,.227,.191),gilt if z==3. else sea,.054,lean=-d*.34)
pin((0,-.727,3.956),.411,rose)
part('Heart',(0,0,2.41))
for i,d in enumerate((-1,1)):
    a=V((d,0,4.172));b=V((d*2.21,-.427,3.237));c=V((d*2.848,-1.11,4.203))
    s.rod(a,b,(.313,.172),bark);s.orb(a,.443,sea)
    s.rod(b,c,(.227,.346),sea);pin(c-Y*.31,.186,mint)
    for j in range(4):
        petal(a,a+X*d*(.595+j*.213)+Z*(1.29-.295*j)-Y*.363,.323,'*d64179' if j%2 else '*872760',rose)
    curl([c,c+Z*.797+X*.31*d,c+Z*1.345+X*.191*d,c+Z*1.78-X*.171*d,c+Z*2.24-X*.78*d],.3,pale,gold)
    for j in range(3):blade(c+Z*.376*j,X*d*.664+Z*.427,.124,mint)
    part('Arm'+str(i),a)
s.orb((0,-.176,5.044),(.714,.597,.888),pale,12,8,smooth=False)
for d in (-1,1):
    s.block((d*.274,-.724,5.094),(.451,.195,.237),bark,.068,lean=-d*.292)
    s.block((d*.269,-.824,5.094),(.321,.065,.11),mint,.025,lean=-d*.292)
    curl([(d*.387,.062,5.41),(d*1.112,.012,5.96),(d*1.389,.017,6.636),(d*1.183,.045,7.114),(d*.758,-.02,7.47)],.269,sea,gilt)
    for j in range(4):
        x=d*(.48+j*.15)
        petal((x*.48,-.563,5.422),(x*1.647,-.52,6.761-j*.415),.313,'*bd3569',rose)
        blade((x*.69,-.576,5.135),(x*.34,.14,-1.31-j*.131),.22,sea)
blade((0,-.57,5.314),(0,.16,1.872),.382,gilt)
pin((0,-.804,5.616),.271,rose)
part('Head',(0,0,4.524))
export('thorn')

# Star-eater. A leviathan swimming through a fractured astrolabe.
begin()
for j in range(12):
    a=TAU*j/12
    q=V((3.722*sin(a),1.813,4.+3.722*cos(a)))
    s.rod(q,q+V((cos(a),0,-sin(a)))*1.74,.087,gilt,7)
    pin(q,.29,pulse if j%2 else frost)
    blade(q,(sin(a)*.861,0,cos(a)*.861),.253,gilt)
ring((0,1.88,4.),3.38,.061,frost)
part('Moon',(0,1.88,4.))
for j in range(13):
    a=j*.466-.67
    r=1.395-.092*j
    q=V((-sin(a)*(1.32+.193*j),.21+cos(a)*1.127,3.894-j*.249+.031*max(0,j-6)**2))
    s.orb(q,(r,r*.91,r*.932),night if j%2 else dusk,12,7,smooth=False)
    band(q,r*1.018,.146,brass)
    for d in (-1,1):
        blade(q+X*d*.78*r,(d*.397*r,.11,1.286*r),.286*r,ice if j%2 else gilt)
    pin(q-Y*r*.881,.34*r,frost)
    part('Coil'+str(j),q)
for i,d in enumerate((-1,1)):
    a=V((d*.831,.693,4.108));b=V((d*3.59,-.104,6.61));c=V((d*6.604,.268,6.982))
    prong([a,b,c],[.562,.294,.016],gilt)
    for j in range(6):
        p=a.lerp(b,j*.182)
        dest=V((d*(3.45+j*.589),.711,1.2+j*.94+.43*cos(2.1*j)))
        petal(p,dest,.752,["*332860","*533785","*5436ab"][j%3],pulse if j%2 else frost)
        blade(p,(d*.766,.148,1.424-j*.057),.272,ice)
    pin(b-Y*.24,.33,frost)
    part('Wing'+str(i),a)
    a=V((d*1.22,-.124,3.614))
    b=V((d*2.29,-.984,2.884));c=V((d*2.59,-2.239,3.383))
    s.rod(a,b,(.514,.382),dusk);s.rod(b,c,(.459,.563),ice)
    s.orb(c,.616,lead);pin(c-Y*.566,.267,pulse)
    for j in (-1,0,1):
        x=c+X*.351*j
        prong([x,x-Y*.37-Z*.617,x-Y*.144-Z*1.074],[.184,.19,.004],gilt)
    part('Arm'+str(i),a)
s.orb((0,-.717,5.139),(1.406,1.447,1.232),dusk,14,8,smooth=False)
s.block((0,-2.011,4.9),(1.71,1.882,.873),lead,.26)
s.block((0,-2.701,4.923),(1.881,.67,.623),ice,.17)
for d in (-1,1):
    s.orb((d*.551,-3.,5.067),(.219,.1,.143),frost)
    s.block((d*.717,-1.896,5.478),(.948,.421,.31),frost,.098,lean=-d*.278)
    s.block((d*.84,-1.777,5.777),(1.342,.661,.411),gilt,.079,lean=-d*.386)
    for j in range(5):
        q=V((d*(1.+.07*j),-1.157+j*.207,5.31-.25*j))
        blade(q,(d*(1.374-j*.091),.72,.949-j*.491),.381,ice if j%2 else brass)
        blade((d*.721,-2.716+j*.269,4.716),(d*.038,0,-.694 if not j else -.426),.151,pale)
    curl([(d*.727,-.14,5.823),(d*1.673,.44,6.453),(d*1.889,.683,7.133),(d*1.634,.611,7.894),(d*.941,.472,8.537)],.544,ice,frost)
    curl([(d*.781,-2.718,4.827),(d*1.631,-2.794,4.606),(d*2.01,-2.425,4.794),(d*2.435,-2.248,5.122),(d*2.414,-2.121,5.783)],.123,gilt,pulse)
blade((0,-1.36,5.427),(0,.611,2.059),.527,gilt)
pin((0,-1.982,5.969),.392,pulse)
part('Head',(0,0,4.713))
s.block((0,-1.922,4.116),(1.647,2.14,.476),ice,.128)
s.block((0,-2.,4.328),(1.395,1.642,.14),pulse,.069)
for d in (-1,1):
    for j in range(4):blade((d*.656,-2.56+.337*j,4.27),(d*.04,0,.41),.127,pale)
    blade((d*.419,-2.341,4.114),(d*.295,.63,-1.468),.343,brass)
part('Jaw',(0,-.794,4.261))
export('star')

# The waygate and shared trial pieces.
begin()
for h,r,t,c in [(-.34,3.88,.73,night),(.033,3.64,.148,brass),(.18,3.48,.19,lead)]:band((0,0,h),r,t,c,.47,20)
for d in (-1,1):
    for z,r,h,c in [(-.21,.813,1.21,lead),(.446,.783,.378,bronze),(.738,.624,.22,gilt),(1.341,.492,1.051,iron),(1.934,.572,.228,brass),(2.136,.499,.152,night)]:
        band((3.136*d,0,z),r,h,c)
    torch((d*3.136,0,2.267),1.2,core)
    blade((d*2.439,0,2.491),(d*.857,0,2.543),.386,brass)
for j in range(24):
    a=TAU*j/24
    u=V((sin(a),0,cos(a)));q=Z*2.378+u*2.325
    s.block(q,(.59,.774,.663),lead if j%2 else iron,.072,lean=a)
    for d in (-1,1):
        s.block(q+Y*d*.385,(.364,.088,.421),brass,.029,lean=a)
        s.block(q+Y*d*.433,(.17,.057,.17),pearl,.021,lean=a+.785)
for r,w,c in [(1.976,.081,gilt),(2.678,.071,bronze),(1.902,.032,pearl)]:ring((0,0,2.378),r,w,c,n=40)
for i in range(-3,4):
    a=.195*i;u=V((sin(a),0,cos(a)))
    blade(Z*2.378+u*2.6,u*(.673+.783*(1-abs(i)/3)),.245,gilt)
for d in (-1,1):pin((0,d*.431,4.881),.443,pearl,Y*d)
part('Oathgate');export('gate')
begin()
for z,r,h,c in [(.076,.986,.15,night),(.19,.788,.09,gilt),(.34,.663,.19,brass),(.51,.492,.126,gilt)]:band((0,0,z),r,h,c)
for j in range(6):
    u=V((sin(j*pi/3),cos(j*pi/3),0))
    blade(u*.492+Z*.23,Z*.941+u*.223,.174,brass)
prong([Z*.411,Z*1.342,Z*1.743,Z*2.849],[.01,.57,.616,.001],mint,6)
ring(Z*1.387,1.102,.039,gilt);pin((0,-.563,1.489),.237,pearl)
part('Ward');export('ward')
begin()
s.orb(Z*1.43,.83,lead,10,6,smooth=False)
band(Z*1.481,.856,.189,brass)
pin((0,-.782,1.457),.45,rose)
for d in (-1,1):
    for i in range(3):blade((d*.52,0,1.821-i*.273),(d*.878,.36,.673-i*.18),.237,brass)
    blade((d*.578,-.287,1.324),(.327*d,-.33,-1.264),.199,gilt)
torch(Z*2.12,.814,fire)
part('Watcher');export('guard')
begin()
band((0,0,.039),1.61,.104,night)
for r in (1.,1.49):ring(Z*.115,r,.044,gilt,X,Y)
for i in range(8):
    a=TAU*i/8
    s.block((1.26*sin(a),1.26*cos(a),.123),(.231,.231,.068),gilt,.015,spin=.785-a)
pin(Z*.147,.87,core,Z)
part('Star');export('rune')

# Silhouettes beyond the rim. Three separate landmarks repeated around each hall.
begin()
for z,r,h,c in [(-1,2.2,18,iron),(8.1,2.54,1.,bronze),(8.7,2.64,.2,fire),(9.3,2.48,1.,brass),(10,2.24,.44,lead),(10.55,1.61,.61,gold)]:
    band((0,0,z),r,h,c,n=8)
for j in range(8):
    a=j*TAU/8;u=V((sin(a),cos(a),0))
    s.rod(u*2.008-Z*4,u*2.008+Z*8,.248,bronze,6)
    s.rod(u*2.23+Z*.27,u*2.23+Z*7.61,.116,fire,5)
    blade(u*1.994+Z*9.86,u*.57+Z*3.137,.532,iron)
torch(Z*10.69,4.37,fire)
for d in (-1,1):
    prong([(d*1.119,0,7.5),(d*3.437,0,4.541),(d*6.375,0,3.67)],[.275,.341,.264],bronze,7)
    for j in range(6):
        a=j/6
        s.block((d*(1.46+a*4.81),0,6.662-3.15*sin(a*1.57)),(.312,.239,.741),brass,.05)
part('Tower');export('pillar0')
begin()
prong([Z*-8,X*-.83,X*1.764+Z*4,X*-.31+Z*8.6,Z*13],[3.89,2.486,1.969,1.26,.282],bark)
for i in range(9):
    a=i*2.399;u=V((sin(a),cos(a),0))
    b=u*(3.195+i%3)+Z*(6.4+i*.714)
    prong([Z*(i*.751+1),u*2+Z*(3+i*.64),b],[1.38,.814,.402],bark)
    s.orb(b,(3.01,2.21,1.57),[sea,'*287a78','*375777'][i%3],8,5,smooth=False)
    for j in range(4):
        q=b+u*2.+X*(j-1.5)*.69
        end=q-Z*(1.3+random.random()*4.1)
        s.rod(q,end,.071,'*44a688',5)
        s.orb(end,(.162,.163,.31),mint if j%3 else rose,6,4)
    q=V((2.24*cos(a),-1.871,i*.421+.144))
    s.orb(q,(1.38,1.031,.397),'*c44a8d',9,5,smooth=False)
    s.orb(q-Z*.117,(1.35,.999,.337),rose,9,4)
part('Arbor');export('pillar1')
begin()
for j in range(5):
    q=V(((j-2)*1.619,abs(j-2)*1.24,-1.27));h=[5,8,11,8,5][j]
    prong([q-Z*8,q+Z*(h-2),q+Z*(h+2)],[1.54,1.07,.01],dusk,6)
    for i in range(3):band(q+Z*(h-3+i*.436),1.188,.187,frost if i==1 else gilt,n=6)
    blade(q+Z*(h-.36),(0,0,4.508),.386,pulse)
for j in range(3):
    ring(Z*16.343,4.35-j*.798,.117 if j%2 else .083,gilt if j else frost)
for j in range(8):
    a=j*pi*.25;u=V((sin(a),0,cos(a)))
    blade(Z*16.343+u*4,u*2.64,.51,gilt)
    pin(Z*16.343+u*3.54,.448,frost)
s.orb(Z*16.342,1.871,pulse,12,8,smooth=False)
part('Spire');export('pillar2')
