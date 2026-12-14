"""Fort 50 | The Living Kingdom. Blender 5 background rebuild. Z up, faces -Y.
Z-up architectural kit with a shared vertex palette and independent machinery pivots.
"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sculpt import *
random.seed(50)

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
    rigkit.export(objects,'kiln_reign_'+key)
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

# Guild roofs use oxblood and vermilion. The world shader dyes these two
# pigments while leaving gold inlays, slate, ivory and windows intact.
roof='*a32c35'; bright='*db4043'; stone='60647a'; basalt='393b51'
birch='cfaa75'; timber='714137'; darkwood='402632'; jade='196269'
def box(x,y,z,w,l,h,c,e=.05,**kw):
    s.block((x,y,z),(w,l,h),c,min(e,min(w,l,h)*.4),**kw)
def shaft(p,h,r):
    p=V(p)
    s.rod(p,p+Z*h,(r,r*.79),stone,8)
    for z,w,a,c in [(.21,1.49,.46,basalt),(.53,1.278,.22,gilt),(.82,1.11,.32,lead),(h-.72,1.19,.16,gilt),(h-.28,1.36,.46,bronze)]:
        band(p+Z*z,r*w,a,c,1.,8)
    pin(p-Y*r+Z*(h*.67),r*.731,core)
def hip(x,y,z,w,l,h):
    for i in range(6):
        q=i/6
        a=w*(1-q*.92);b=l*(1-q*.92)
        hh=h/6.
        box(x,y,z+hh*(i+.46),a,b,hh*1.08,roof if i%2==0 else bright,.106)
        box(x,y,z+hh*i,a+.16,b+.16,.122,gilt if i in [0,5] else night)
    s.rod((x,y,z+h-.43),(x,y,z+h+1.32),(.238,.026),gilt)
    s.orb((x,y,z+h+.66),.156,core)
def gable(x,y,z,w,l,h):
    # Six overlapping bands and a raised toothed bronze verge on each rake.
    for d in [-1,1]:
        a=math.atan2(h,w*.5)
        for j in range(6):
            f=(j+.5)/6
            t=V((x+d*w*(1-f)*.5,y,z+h*f))
            r=math.hypot(h,w*.5)/6
            s.block(t,(r*1.15,l,.366),roof if j%2 else bright,.066,lean=d*a)
            s.block(t+Z*.194,(.055,l,.076),night,.018,lean=d*a)
        for n in [-1,1]:
            t=V((x,y+n*l*.5,z+h))
            end=V((x+d*(w*.5+.34),t.y,z-.26))
            s.rod(t,end,.251,brass,8)
            prong([end,end+X*.35*d+Z*.08,end+X*.626*d+Z*.73],[.317,.209,.01],gilt,7)
    box(x,y,z+h,.5,l+.76,.458,gilt)
    for d in [-1,1]:pin((x,y+l*.5*d,z+h),.479,core,Y*d)
def slit(x,y,z,w=.79,h=1.65):
    box(x,y,z,w+.29,.172,h+.27,night)
    box(x,y-.084,z,w,.073,h,core)
    box(x,y-.14,z,.084,.087,h,bronze)
    box(x,y-.14,z+.18,w,.087,.084,bronze)
    box(x,y-.192,z-h*.5,w+.49,.422,.187,brass)
def medallion(p,r,c=core):
    p=V(p)
    for k in range(8):
        a=TAU*k/8
        s.block(p+(X*sin(a)+Z*cos(a))*r*.95,(r*.344,.23,r*.62),gilt,.03,lean=a)
    ring(p,r,.14*r,bronze)
    pin(p-Y*.12,r*.91,c)
def stack(x,y,h,r=.65):
    box(x,y,h*.5,r*1.55,r*1.55,h,basalt)
    for j in range(4):
        box(x,y,h-j*.43,r*1.88,r*1.88,.29,brass if j%2 else night)
    box(x,y,h+.05,r,r,.18,core)
def door(x,y,w=1.94,h=2.34):
    box(x,y,h*.5,w+.3,.31,h,night)
    for j in range(6):
        box(x+w*(j-2.5)/6,y-.18,h*.461,w/6-.025,.16,.921*h,timber)
    for d in [-1,1]:
        for z in [.46,h-.54]:
            box(x+w*.31*d,y-.29,z,w*.346,.116,.141,brass)
        s.orb((x+d*.191,y-.33,1.25),.087,gilt)
    box(x,y,h+.05,w+.6,.62,.249,gilt)
def festoon(a,b,sag,amount,col):
    a=V(a);b=V(b)
    def knot(q):return a.lerp(b,q)-Z*sag*sin(q*pi)
    pts=[knot(i/amount) for i in range(amount+1)]
    prong(pts,.042,brass,5)
    for i in range(amount):
        q=(i+.5)/amount
        t=knot(q)
        f=[col,ivory,roof,jade][i%4]
        if i%4==1:lamp(t-Z*.217,.138,core)
        else:
            blade(t,-Z*.702+Y*.117,.275,f,.21)
            pin(t-Y*.078-Z*.268,.084,core)
def barrel(p,r=.46):
    p=V(p)
    band(p+Z*r*1.35,r,2.66*r,timber,n=9)
    for z in [.23,1.96,2.41]:band(p+Z*z*r,r*1.04,.24*r,brass if z==1.96 else lead,n=9)
def trunk(p):
    p=V(p)
    s.block(p+Z*.456,(1.43,1.1,.93),timber,.09)
    for d in [-1,1]:
        s.block(p+Z*.474+X*d*.52,(.127,1.184,1.015),bronze,.01)
        s.block(p+Z*(.474+d*.338),(1.521,1.16,.13),brass,.02)
    pin(p+Z*.51-Y*.555,.18,core)
def house(x,y,r,h):
    box(x,y,h*.5,r*2,2*r,h,birch,.168)
    for j in range(2):
        box(x,y,.35+j*(h-.52),2*r+.3,r*2+.22,.416,basalt)
    for d in [-1,1]:
        for q in [-1,1]:box(x+d*r,y+q*r,h*.52,.288,.34,h,timber)
        slit(x+d*r*.695,y-r,1.82,.683,1.25)
        for j in [-1,0,1]:
            box(x+d*(r+.03),y+j*r*.56,1.89,.113,.58,1.39,core)
            box(x+d*(r+.13),y+j*r*.56,1.89,.16,.086,1.49,bronze)
    door(x,y-r,1.61,2.36)
    gable(x,y,h,2*r+1.,r*2+1.,r)
    box(x,y-r,h+.309,r*1.46,.58,.94,darkwood)
    pin((x,y-r-.355,h+.532),.5,core)
    stack(x+r*.66,y+.73,h+r*.96,.51)
def idol(p,scale=1.,finish=gilt):
    p=V(p)
    def q(x,y,z):return p+V((x,y,z))*scale
    for d in [-1,1]:
        s.block(q(d*.71,-.3,.514),(1.12*scale,1.93*scale,1.13*scale),lead,.185*scale)
        s.rod(q(d*.65,0,.86),q(d*.733,0,2.83),.61*scale,bronze)
        band(q(d*.636,0,1.3),.673*scale,.221*scale,finish)
        a=q(d*1.68,0,4.69);b=q(d*1.866,-.861,3.279)
        s.rod(a,b,.676*scale,finish)
        s.orb(a,.927*scale,bronze,10,5)
        pin(a-Y*.78*scale,.481*scale,core)
        s.rod(b,q(d*1.133,-1.606,2.8),.48*scale,lead)
        s.orb(q(d*.98,-1.806,2.83),.531*scale,finish)
    s.rod(q(0,0,1.891),q(0,0,4.859),(1.42*scale,1.86*scale),lead,10)
    band(q(0,0,2.451),1.63*scale,.337*scale,finish)
    s.orb(q(0,0,5.684),(1.43*scale,1.172*scale,1.233*scale),night)
    for i in range(-3,4):
        prong([q(.33*i,-1.22,5.441),q(.453*i,-1.567,4.96),q(.342*i,-1.819,4.044),q(.13*i,-1.874,3.+abs(i)*.37)],[.289*scale,.292*scale,.21*scale,.064*scale],finish,6)
    for d in [-1,1]:
        s.block(q(.58*d,-1.07,5.894),(.562*scale,.223*scale,.135*scale),core,lean=-.166*d)
        curl([q(d*1.16,0,6.16),q(d*1.86,0,6.44),q(d*2.21,0,6.75),q(d*2.45,0,7.18),q(d*2.35,0,7.93)],.46*scale,finish,ivory)
    band(q(0,0,6.34),1.49*scale,.41*scale,finish)
    band(q(0,0,6.65),1.26*scale,.41*scale,bronze)
    pin(q(0,-1.397,6.46),.524*scale,core)
    for j in range(-2,3):blade(q(j*.51,-.16,6.56),V((j*.121,0,1.53-abs(j)*.29))*scale,.311*scale,finish)
    s.rod(q(-1.35,-1.812,2.79),q(1.35,-1.812,2.79),.198*scale,brass)
    s.rod(q(0,-1.779,.56),q(0,-1.779,2.79),.256*scale,finish)
    s.block(q(0,-1.78,1.04),(1.417*scale,1.05*scale,1.07*scale),bronze,.17*scale)
    pin(q(0,-2.3,1.04),.416*scale,core)

# Open banqueting hall. Leave a clear sight line all the way to the gallery.
begin()
for d in [-1,1]:
    for j in [-4,0,4]:shaft((d*5,j,0),6.46,.663)
    box(d*5,0,6.,1.03,12.6,1.06,darkwood)
    box(d*5,0,.449,.82,8.,.894,basalt)
    for j in [-2,2]:
        box(d*5,j,4.3,.154,2.44,3.333,roof)
        box(d*5,j,2.88,.18,2.45,.208,gilt)
        pin((d*5.11,j,4.49),.721,core,X*d)
    for j in range(3):
        box(d*4.01,5.36,1+j*2,2.23,2.73,2.,stone if j%2 else basalt,.136)
    hip(d*4.01,5.36,6.12,3.64,3.48,4.17)
    slit(d*4.01,3.97,4.76,1.32,1.84)
    lamp((d*4.981,-4.863,3.36),.42,core)
    for q in [-1,1]:
        box(d*2.55,1.61*q,.85,1.38,2.7,.27,timber)
        for n in [-.82,.82]:box(d*2.55,1.61*q+n,.375,.84,.36,.762,bronze)
        for n in [-.68,.68]:s.rod((d*2.51,1.61*q+n,.98),(d*2.51,1.61*q+n,1.2),.138,gilt)
box(0,5.64,4.,7.,.53,8.,jade)
for j in range(-3,4):
    box(j,5.237,4.311,.132,.31,7.51,brass)
box(0,0,.029,2.78,10.43,.068,roof)
for d in [-1,1]:box(d*1.267,0,.074,.079,10.33,.045,gilt)
gable(0,0,6.31,13.45,12.22,4.69)
for d in [-1,1]:
    for i in range(6):
        box(0,5.88*d,6.52+.69*i,11.7-1.81*i,.46,.69,jade)
    box(0,d*5.786,6.51,12.3,1.,.66,gilt)
    box(0,d*5.923,6.47,12.56,1.02,.32,night)
medallion((0,-6.166,8.125),1.212)
for d in [-1,1]:
    prong([(1.14*d,-6.22,7.78),(2.62*d,-6.22,7.29),(3.41*d,-6.22,7.41)],[.14,.18,.024],gilt,7)
for j in [-2,2]:
    s.rod((0,j,4.83),(0,j,8.21),.043,brass)
    ring((0,j,4.789),1.38,.095,brass,X,Y)
    for i in range(7):lamp((1.38*sin(TAU*i/7),j+1.38*cos(TAU*i/7),4.718),.195,core)
for d in [-1,1]:
    for q in [-1,1]:
        x=5.08*d
        y=4.56*q
        p=V((x,y,7.3))
        s.rod(p,p+Z*1.73,.144,brass)
        for i in range(3):
            blade(p+Z*.18+Z*.33*i,X*.41*d+Z*.79,.218,gilt)
        pin(p+Z*1.26-Y*.13,.17,core)
    festoon((d*5.02,-5.76,6.06),(d*.31,-5.76,6.32),.89,7,jade)
    for j in range(2):
        x=3.71*d;y=-5.07+j*.17
        box(x,y,2.88,.97,.103,3.611,roof if j else brass)
        pin((x,y-.076,3.24),.472,gilt)
        blade((x,y-.102,2.1),-Z*1.51,.43,roof,.14)
    for j in [-2.,0.,2.]:
        band((d*2.567,j+.446,1.06),.291,.138,ivory,n=9)
        s.orb((d*2.567,j+.446,1.17),(.231,.15,.11),birch,8,4)
finish('hall')

begin()
for x,y,r,h in [(-3.37,.3,2.4,3.57),(2.16,2.02,2.784,4.66),(3.21,-1.94,1.79,3.)]:house(x,y,r,h)
for j in range(3):
    box(-3.3+j*1.36,-3.81,.322,1.27,.67,.63,timber)
    for i in range(6):
        t=V((-3.3+j*1.36+random.uniform(-.46,.46),-3.81+random.uniform(-.23,.23),.659))
        s.orb(t+Z*.15,.28,sea,7,4);s.orb(t+Z*.361,.171,random.choice([rose,core,ivory]),6,3)
barrel((-4.88,-3.79,0));barrel((-5.69,-3.57,0),.375)
for x in [-5.99,5.99]:
    s.rod((x,-4.308,0),(x,-4.308,4.54),.092,bronze)
    lamp((x,-4.308,4.56),.213,core)
festoon((-5.99,-4.308,4.4),(5.99,-4.308,4.4),1.282,17,sea)
finish('row')

begin()
for d in [-1,1]:
    shaft((d*3.71,-2.41,0),4.23,.416)
    stack(d*3.56,2.27,8.13,.89)
    for j in range(3):box(d*3.56,2.27,4.615+j*1.18,1.57,1.57,.21,fire)
    box(d*3.62,0,3.96,.51,7.24,.56,bronze)
    prong([(d*3.48,1.94,4.1),(d*3.37,1.24,5.91),(d*1.73,.67,6.41)],[.36,.344,.267],brass)
box(0,2.79,2.121,7.52,2.42,4.25,basalt)
gable(0,0,4.33,9.04,7.122,2.48)
for i in range(5):box(0,-3.24,4.52+i*.416,7.391-i*1.56,.26,.43,darkwood)
pin((0,-3.45,5.08),.897,fire)
arch((0,1.44,1.62),1.5,stone,gilt,.47)
box(0,1.412,1.01,2.938,.47,2.15,hot)
for i in range(-2,3):box(i*.521,1.11,1.046,.121,.224,2.337,lead)
for d in [-1,1]:
    box(d*1.596,1.334,.842,.913,.611,1.716,lead)
    lamp((d*3.702,-2.907,2.65),.31,hot)
band((0,-1.117,.479),.823,.92,timber)
box(0,-1.117,1.081,1.819,.891,.341,iron)
box(0,-1.117,1.369,2.263,.936,.26,steel)
for d in [-1,1]:
    for j in range(4):
        t=V((d*(4.62+.634*(j%2)),.92+j//2,0))
        barrel(t,.323)
    for j in range(4):
        box(d*2.554,1.66,1.08+j*.446,1.03,.26,.064,brass)
trunk((-5.01,-1.,0))
finish('forge')

begin()
for i,(x,y,r) in enumerate([(-3.23,-1.64,2.047),(2.863,.87,2.328),(-2.827,3.047,1.606)]):
    for d in [-1,1]:
        for j in [-1,1]:s.rod((x+r*d*.879,y+j*r*.769,0),(x+r*d*.879,y+j*r*.769,3.41),.113,timber)
    for j in range(9):
        c=ivory if j%2 else [roof,jade,'683559'][i];xx=x+(j-4)*r*.25
        box(xx,y,3.144,r*.26,2*r,.175,c,.038,tilt=.167)
        t=V((xx,y-r,2.878))
        s.orb(t,(r*.137,.145,.336),c,8,4)
    box(x,y-r*.644,.554,r*1.891,.965,1.098,timber)
    box(x,y-r*.644,1.13,r*2.067,1.071,.12,gilt)
    for j in range(4):
        u=x+(j-1.5)*r*.431
        box(u,y-r*.644,1.317,r*.41,.87,.269,bronze)
        for n in range(6):
            s.orb((u+.221*(n%3-1),y-r*.644+.25*((n//3)-.5),1.519),.191,[red,'fda542','a6c849',wine][j],7,4)
    lamp((x+r*.817,y-r*.913,2.27),.222,core)
for d in [-1,1]:
    s.rod((d*5.88,-4.22,0),(d*5.88,-4.22,5.47),.115,brass)
    lamp((d*5.88,-4.22,5.43),.29,core)
festoon((-5.88,-4.223,5.26),(5.88,-4.223,5.26),1.21,16,jade)
barrel((5.53,-1.,0));barrel((5.64,-2.,0),.37)
trunk((4.21,-2.01,0));trunk((3.76,-2.1,1.02))
finish('market')

# Sanctuary, vault and hydraulic works.
begin()
for j in range(3):
    r=3.412-j*.53;z=j*4.48
    box(0,0,z+2.23,r*2,r*2,4.55,stone)
    for d in [-1,1]:
        for e in [-1,1]:
            shaft((d*r,e*r,z),4.43,.388)
            box(d*r*.641,e*r,z+2.2,.812,.17,2.47,core)
            box(e*r,d*r*.641,z+2.2,.17,.812,2.47,core)
        for k in [-1,1]:
            box(0,d*r,z+4.31,2*r+.84,.57,.49,brass)
            box(d*r,0,z+.35,.47,2*r+.84,.46,lead)
    box(0,0,z+4.36,2*r+.82,2*r+.82,.47,lead)
    box(0,0,z+4.53,2*r+.95,2*r+.95,.161,gilt)
door(0,-3.53,2.016,2.81)
medallion((0,-3.11,6.832),1.673,mint)
hip(0,0,13.56,6.35,6.35,6.29)
for d in [-1,1]:
    for j in [-1,1]:
        hip(d*3.29,j*3.29,4.34,2.1,2.1,3.73)
        hip(d*2.44,j*2.44,13.56,1.21,1.21,3.48)
finish('spire')

begin()
for i in range(4):box(0,.53,i*1.079+.525,9.45-.192*i,7.53-.226*i,1.053,basalt if i%2==0 else stone,.11)
for d in [-1,1]:
    shaft((d*3.832,-3.27,0),4.29,.547)
    lamp((d*3.831,-4.028,2.52),.317,core)
    for j in range(6):box(d*4.56,.69,1.7+.207*(j%2),.293,.297,2.2,bronze,spin=.122*j)
for z,r,h,c in [(4.37,4.21,.41,bronze),(4.73,4.017,.4,brass),(5.04,3.84,.38,night),(5.37,3.21,.33,stone),(5.63,2.19,.24,brass)]:
    band((0,.56,z),r,h,c,.94,12)
for r,c in [(1.938,gilt),(1.538,lead),(1.083,brass),(.73,frost)]:ring((0,-3.46,2.168),r,.197,c)
s.rod((0,-3.41,2.168),(0,-3.092,2.168),1.917,night)
pin((0,-3.538,2.168),.711,frost)
for i in range(12):
    a=i*TAU/12;u=X*sin(a)+Z*cos(a)
    s.block(V((0,-3.636,2.168))+u*1.311,(.264,.226,.81),gilt,lean=a)
finish('vault')

begin()
for i in range(-1,2):arch((5.53*i,0,3.18),2.68,stone,gilt,.489)
for i in range(4):
    q=(i-1.5)*5.53
    shaft((q,0,0),5.56,.643)
    box(q,0,4.652,1.87,2.1,2.239,stone)
    box(q,0,6.31,1.482,1.709,1.085,bronze)
    lamp((q,0,7.15),.328,mint)
for z,l,h,c in [(5.75,1.967,.449,basalt),(6.12,2.16,.266,gilt),(6.323,1.874,.288,stone),(6.464,1.624,.22,teal)]:
    box(0,0,z,19.98,l,h,c)
for d in [-1,1]:
    for j in range(3):
        band((d*5.532,-1.905,.106+j*.176),1.81-.162*j,.212,[basalt,brass,stone][j])
    band((d*5.532,-1.905,.532),1.327,.116,teal)
    box(d*5.532,-1.344,6.25,1.261,1.696,.46,brass)
    box(d*5.532,-1.35,6.474,.95,1.996,.18,teal)
finish('aqueduct')

begin()
# A causeway module meets its neighbours at +/-10. Ramp and deck are one course.
for i in range(20):
    t=i-9.5
    box(t,0,-.234,.986,5.28,.526,stone if i%2 else basalt)
    if i%3==0:
        for d in [-1,1]:
            box(t,d*2.38,.546,.48,.551,1.341,brass)
            lamp((t,d*2.38,1.59),.186,core)
for d in [-1,1]:
    box(0,d*2.38,.847,20,.232,.211,gilt)
    box(0,d*2.38,.341,20,.342,.611,basalt)
    for j in [-1,0,1]:
        box(j*7.51,d*1.942,-3.533,1.21,1.16,6.411,stone)
        box(j*7.51,d*1.942,-1.156,1.75,1.614,.576,brass)
    for j in [-1,1]:arch((j*3.75,d*1.91,-4.31),3.696,stone,gilt,.46)
finish('span')

begin()
for j,r,c in [(0,5.14,basalt),(1,4.72,bronze),(2,4.29,lead),(3,3.96,gilt),(4,3.64,basalt)]:
    band((0,0,.334+j*.663),r,.68,c)
idol((0,0,3.238),2.049)
ring((0,2.035,14.18),6.144,.18,brass)
ring((0,2.035,14.18),5.874,.039,core)
for j in range(24):
    a=j*TAU/24
    blade((6.084*sin(a),2.,14.18+6.084*cos(a)),(1.62*sin(a),0,1.62*cos(a)),.372,gilt)
finish('idol')

begin()
for d in [-1,1]:
    for j in [3.43,-3.43]:
        shaft((d*3.78,j,0),5.616,.583)
    box(d*3.78,0,5.423,.986,8.533,.716,timber)
    box(d*4.06,2.66,2.11,2.35,3.48,4.31,jade)
    slit(d*4.06,.93,2.346,1.459,1.385)
    hip(d*4.06,2.66,4.2,3.746,4.89,3.31)
    box(d*.811,-.461,.104,.18,12.38,.213,iron)
    lamp((d*3.78,-4.128,3.538),.348,core)
for j in range(16):box(0,-6+j*.764,.044,2.78,.441,.12,timber)
box(0,4.043,2.68,5.774,.48,5.38,basalt)
box(0,3.731,1.757,4.484,.19,3.61,night)
arch((0,3.53,2.18),2.412,stone,brass,.41)
gable(0,0,5.77,10.645,8.9,3.406)
box(0,-4.407,5.87,8.7,.66,.777,bronze)
medallion((0,-4.78,6.451),1.412,frost)
finish('station')

# Scaffolding and balanced hoist. The working arm swivels at runtime.
begin()
for d in [-1,1]:
    for x in [-5.94,0,5.94]:
        s.rod((x,d*5.97,0),(x,d*5.97,6.31),.133,timber)
        for j in range(3):band((x,d*5.97,1.96*j+1.74),.191,.27,brass)
    for j in range(3):
        box(0,d*5.97,1.959*j+1.62,12.67,.665,.171,timber)
        box(d*5.97,0,1.959*j+1.62,.691,12.91,.171,timber)
        for u in [-1,1]:
            s.rod((d*5.979,5.979*u,.221+j*1.95),(d*5.979,0,1.851+j*1.95),.093,bronze)
    s.rod((d*5.97,0,0),(d*5.97,0,6.31),.132,timber)
for i in range(4):
    box(4.921,4.91,1.24+i*2.48,.818,.818,2.483,timber)
    box(4.921,4.91,2.36+i*2.48,1.072,1.07,.246,brass)
part('Scaffold')
p=V((4.921,4.91,9.857))
s.block(p-X*2.328,(9.721,.46,.48),bronze)
s.rod(p,p+Z*2.02,.18,brass)
for d in [-7.11,2.29]:s.rod(p+X*d,p+Z*1.98,.059,night)
s.block(p+X*2.056-Z*.71,(1.464,1.489,1.7),stone)
s.rod(p-X*6.53,p-X*6.53-Z*4.51,.053,night)
s.block(p-X*6.53-Z*4.566,(2.55,1.131,.91),timber)
for d in [-1,1]:s.block(p-X*(6.53+d*.812)-Z*4.55,(.175,1.251,1.11),brass)
part("Hoist",p);export("scaffold")

# Trophy plaque, relief skull and the engraved royal charter.
begin()
for k in range(2):
    s.rod((0,.031+k*.11,0),(0,.226+k*.11,0),1.048+k*.149,[timber,brass][k],10)
ring((0,0,0),1.104,.083,gilt)
for d in [-1,1]:
    prong([(d*.445,.14,.289),(d*.87,.041,.584),(d*1.294,-.23,.874),(d*1.397,-.319,1.226),(d*1.25,-.458,1.57)],[.266,.226,.184,.092,.012],pale,7)
    s.orb((d*.42,-.143,.134),(.389,.314,.552),ivory,9,5,smooth=False)
    s.orb((d*.412,-.446,.189),(.213,.108,.174),night,8,4)
    s.orb((d*.412,-.57,.19),(.124,.061,.057),fire,7,4)
    blade((d*.452,-.78,-.488),(d*.051,-.078,-.526),.116,pale,.74)
s.orb((0,-.162,.327),(.516,.538,.433),ivory)
s.orb((0,-.631,-.33),(.507,.762,.393),ivory,10,6,smooth=False)
for d in [-1,1]:
    s.orb((d*.181,-1.318,-.24),(.091,.061,.113),night,6,4)
    for j in range(4):blade((d*(.379-j*.049),-.67-j*.18,-.491),(0,-.081,-.261),.092,pale,.69)
pin((0,-.609,.616),.337,fire)
finish('skull')

begin()
for d in [-1,1]:
    box(.629*d,0,1.,.155,.18,2.037,bronze)
    lamp((d*.629,0,2.132),.161,core)
    box(0,0,1.362+d*.48,1.699,.28,.158,gilt)
box(0,0,1.411,1.398,.191,.921,jade)
pin((0,-.17,1.389),.428,core)
finish('sign')

begin()
s.rod((0,0,0),(0,0,3.27),(.18,.091),lead)
for h,r in [(.29,.278),(.64,.176),(2.436,.19),(2.74,.19),(3.239,.191)]:band((0,0,h),r,.155,gilt)
lamp((0,0,3.61),.288,core)
hip(0,0,4.021,.985,.985,.51)
finish('post')

begin()
for d in [-1,1]:
    for q in [-1,1]:
        t=V((d*1.306,q*1.373,.579))
        s.rod(t-X*.166,t+X*.166,.614,night,12)
        s.rod(t+X*d*.171,t+X*d*.222,.477,brass)
        pin(t+X*d*.248,.311,core,X*d)
        shaft((d*1.417,q*1.662,.961),2.689,.109)
    box(d*1.416,0,1.37,.213,3.71,1.,jade)
    box(d*1.416,0,1.96,.241,3.938,.29,gilt)
box(0,0,.779,3.149,4.034,.451,bronze)
box(0,1.723,1.513,2.64,.292,1.413,lead)
gable(0,0,3.664,3.659,4.195,1.426)
lamp((0,2.08,1.763),.41,core)
finish('tram')

# Inlaid border gardens. Small crowns, spring blossoms and layered stones.
begin()
for q in [-1,1]:
    for x in [-6.64,6.64]:
        y=q*5.014
        box(x,y,.273,1.611,3.09,.57,stone)
        box(x,y,.557,1.777,3.23,.158,brass)
        box(x,y,.638,1.57,3.03,.113,darkwood)
        for j in range(13):
            t=V((x+random.uniform(-.56,.56),y+random.uniform(-1.246,1.246),.65))
            s.orb(t+Z*.194,(.464,.493,.364),random.choice(['195657','13745d','389862','648e42']),7,4)
            for k in range(2):
                f=t+Z*random.uniform(.437,.96)+X*random.uniform(-.22,.22)
                s.rod(t,f,.036,sea,5)
                s.orb(f,.154,random.choice(['e18a55','fc637a','eada88','be63be']),6,3)
        if q==1:
            s.rod((x,y,.64),(x,y,3.07),(.29,.14),timber,7)
            for i in range(4):
                t=V((x,y,1.93+i*.692))
                s.rod(t,t+Z*1.862,(1.33-.22*i,.012),['0f524f','146459','208469','3e9c62'][i],9)
finish('court')

# Mechanical water wheel. Local origin is the axle.
begin()
for a in [-1,1]:
    for r in [1.86,1.39]:ring((0,.304*a,0),r,.124,brass if r>1.5 else gilt)
    s.rod((0,0,0),(0,.589*a,0),.375,night,10)
    pin((0,.6*a,0),.394,frost,Y*a)
for i in range(16):
    a=TAU*i/16
    d=V((sin(a),0,cos(a)))
    s.rod(d*.231,d*1.86,.127,timber,6)
    s.block(d*1.83,(.136,1.128,.574),bronze,.024,lean=a)
    pin(d*1.489-Y*.368,.094,core)
finish('wheel')

begin()
for d in [-1,1]:
    s.rod((d*1.75,0,0),(0,0,2.66),.291,lead,7)
    box(d*1.44,0,.411,1.419,2.25,.823,brass)
    stack(d*1.882,1.42,3.21,.586)
    prong([(d*1.882,1.42,2.92),(d*1.882,1.42,4.07),(d*1.512,1.42,4.57),(0,1.42,4.57)],.166,bronze)
    for j in range(3):
        x=2.13*d
        barrel((x,-1.37+j*.71,0),.34)
box(0,.41,2.121,2.243,2.06,4.242,lead)
trunk((-1.2,-1.7,0));trunk((.33,-1.7,0))
finish('engine')

# Monumental celestial clock for the restored ore exchange.
begin()
for j in range(3):
    band((0,0,.277+j*.455),3.12-j*.585,.561,[basalt,brass,lead][j],n=12)
for j in range(8):
    a=j*TAU/8;d=V((cos(a),sin(a),0))
    t=d*2.61+Z*.55
    s.rod(t,t+Z*1.224,.184,bronze,7)
    lamp(t+Z*1.31,.264,frost)
band((0,0,1.672),1.147,.614,gilt,n=9)
part('Dial')
p=Z*4.327
for j in range(3):
    a=pi*j/3
    r=2.77-.34*j
    u=V((cos(a),sin(a),0))
    ring(p,r,.115,[gilt,bronze,jade][j],u,Z,32)
    for i in range(10):
        b=i*TAU/10
        t=p+r*(u*cos(b)+Z*sin(b))
        s.orb(t,.176,core if j%2 else frost,7,4)
s.rod(p-Z*1.47,p+Z*1.47,(.737,.006),frost,7)
s.rod(p-Z*1.47,p,(.006,.928),mint,7)
part('Orrery',p)
export('dial')
