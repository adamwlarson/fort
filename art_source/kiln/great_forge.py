"""Rebuild the Great Forge library with Blender -b -t 4 -P art_source/kiln/great_forge.py."""
import os, sys
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from sculpt import *

# Saturated vermilion is the dyer's mask. The kiln's incandescent channel
# supplies the cut stones, incandescent coals and rune inlays.
cloth='e31522'; enamel='*f5171f'; inlay='!24ffef'
wood='8a4932'; timber='643522'; honey='bb6b38'; coalstone='3b394b'
def save(s,key):
    obj=s.mesh('Forge_'+key,ao=.10)
    rigkit.export([obj],'kiln_forge_'+key)

def start():
    rigkit.reset()
    return Sculpt()

def band(s,p,a,b,h,c,n=16):
    x,y,z=p
    s.lathe(p,[(-h/2,a*.97,b*.97,.74),(-h*.3,a,b,.9),(h*.3,a,b,1),(h/2,a*.97,b*.97,1.2)],c,n)

def jewel(s,p,r,c=inlay,d=-Y):
    s.gem(p,r,d,jewel=c,rim=gold)

def crystal(s,p,r,h,c,axis=Z):
    p=V(p)
    s.pipe([p,p+axis*h*.24,p+axis*h*.62,p+axis*h],[r*.68,r,r*.93,.002],c,6,smooth=False)

def crest(s,f,x,y,z,d,t):
    p=V((x,y,z))
    def branch(positions,widths,color,n=8):
        s.pipe([p+V((d*a,b,h))*t for a,b,h in positions],[w*t for w in widths],color,n,smooth=False)
    if f==0: # layered, swept brass feathers
        for i in range(3):
            branch([(0,0,-.042*i),(.065,.03,.038-.054*i),(.11,.065+i*.036,.175-.071*i)],[.048,.056,.003],gold if i!=1 else brass)
    if f==1: # riveted ore drill
        s.rod(p,p+d*X*.076*t,.115*t,bronze)
        for i in range(7):
            a=i*TAU/7
            s.orb(p+V((d*.068,.092*cos(a),.092*sin(a)))*t,.024*t,gold,6,4)
        jewel(s,p+X*d*.082*t,.073*t,d=d*X)
    if f==2: # split fork of sheet lightning
        for i in range(2):
            branch([(0,0,0),(.13,.035*i,.065-i*.06),(.066,.08,.13-.076*i),(.209,.14,.297-.136*i)],[.065,.055,.042,.002],gold if i else enamel,5)
    if f==3:
        for i in range(3):
            branch([(.015,.05*i,.012),(.07,.032*i,.09),(.120-i*.048,.095*i,.32-i*.064)],[.048,.072,.001],inlay if i==1 else enamel,6)
    if f==4:
        branch([(0,0,0),(.136,.01,.015),(.202,.08,.123),(.19,.15,.224),(.118,.2,.33)],[.104,.087,.06,.034,.002],bronze)
        branch([(.156,.032,.05),(.202,.08,.123),(.19,.15,.224),(.118,.2,.33)],[.082,.068,.038,.002],ivory)
        branch([(-.02,.06,0),(.08,.196,.11),(.069,.308,.178)],[.07,.05,.001],enamel)
    if f==5:
        branch([(0,0,0),(.105,.027,.14),(.146,.08,.28),(.131,.11,.39)],[.052,.046,.03,.002],shard)
        branch([(.09,.021,.13),(.204,-.001,.195),(.25,-.014,.27)],[.04,.029,.002],ivory)
        branch([(.114,.07,.22),(.04,.032,.303),(.031,.016,.405)],[.038,.028,.002],gold)
        for i in range(3):
            branch([(0,0,0),(.07,.048*i,-.02*i),(.157,.105*i,.067-i*.082)],[.03,.054,.002],cloth,5)
for f in range(6):
    s=start()
    s.lathe((0,0,0),[(.158,.32,.293,.75),(.204,.354,.32,.91),(.33,.329,.316,.97),(.445,.248,.232,1),(.495,.125,.11,1.18),(.505,.025,.028,1.1)],enamel,20,smooth=False)
    band(s,(0,0,.198),.362,.34,.063,iron,20)
    for h in [.163,.233]:band(s,(0,0,h),.362,.34,.024,gold,20)
    for i in range(16):
        a=i*TAU/16
        s.orb((.356*sin(a),-.334*cos(a),.197),.015,gold,6,4)
    for d in (-1,1):
        s.pipe([(d*.105,-.32,.21),(d*.10,-.267,.38),(d*.06,-.147,.476),(0,.028,.51)],[.015,.022,.022,.018],brass)
        s.block((.305*d,-.113,.125),(.072,.137,.22),iron,.025,spin=d*.39,lean=-d*.14)
        crest(s,f,d*.303,-.003,.269,d,1.)
    if f==0:
        s.pipe([(0,-.22,.407),(0,-.056,.555),(0,.138,.62),(0,.365,.507),(0,.44,.29)],[.042,.091,.106,.065,.003],cloth)
    if f==1:
        s.rod((0,-.3,.26),(0,-.42,.26),.137,iron)
        jewel(s,(0,-.421,.26),.108)
    else:
        s.block((0,-.337,.245),(.142,.038,.142),gold,.01,lean=pi/4)
        jewel(s,(0,-.359,.246),.063)
    save(s,'helm'+str(f))
    s=start()
    for h,r,c in [(0,.207,iron),(.052,.21,gold),(.071,.199,enamel),(.089,.17,brass)]:
        s.orb((.022,0,h),(r,r*1.12,r*.62),c,12,5,smooth=False)
    crest(s,f,.125,0,.105,1,.48)
    jewel(s,(.063,-.217,.064),.046)
    save(s,'mantle'+str(f))

s=start()
s.lathe((0,0,0),[(-.242,.314,.282,.64),(-.08,.344,.303,.83),(.054,.359,.284,1),(.139,.287,.209,1)],enamel,14)
band(s,(0,0,-.178),.346,.307,.083,leather)
for h in (-.211,-.142):band(s,(0,0,h),.355,.313,.018,gold)
for d in (-1,1):
    s.pipe([(d*.255,-.14,.14),(d*.192,-.293,-.09),(0,-.319,-.166)],[.035,.03,.016],gold)
jewel(s,(0,-.322,-.179),.067)
save(s,'coat')

s=start()
s.orb((0,-.078,-.009),(.149,.242,.114),iron,12,5)
s.orb((0,-.16,.003),(.15,.179,.092),enamel,12,5,smooth=False)
band(s,(0,-.083,-.074),.157,.25,.047,brass)
band(s,(0,0,.096),.162,.171,.123,enamel)
band(s,(0,0,.158),.17,.176,.032,gold)
jewel(s,(0,-.182,.106),.038)
save(s,'boots')
s=start()
s.orb((0,0,.043),(.129,.132,.148),enamel,10,6,smooth=False)
for h,c in [(.115,iron),(.158,gold)]:band(s,(0,0,h),.134,.139,.044,c)
jewel(s,(.084,-.098,.063),.044)
save(s,'gloves')
s=start()
band(s,(0,0,-.027),.136,.14,.037,gold,12)
jewel(s,(.102,-.1,-.028),.052,d=V((1,-1,0)))
save(s,'ring')
s=start()
for d in (-1,1):
    for i in range(8):
        t=i/8
        s.orb((d*.232*(1-t),-.231-.207*t,.17-.217*t),.019,gold,6,4)
s.block((0,-.433,-.055),(.14,.042,.14),brass,.012,lean=pi/4)
jewel(s,(0,-.46,-.047),.064)
save(s,'amulet')

s=start()
s.block((0,.391,-.021),(.5,.27,.505),leather,.058)
s.block((0,.502,.098),(.52,.094,.237),cloth,.04)
for d in (-1,1):
    s.block((.155*d,.545,-.02),(.064,.033,.39),wood)
    s.block((.155*d,.57,-.005),(.08,.04,.068),gold)
    s.block((.26*d,.391,-.091),(.111,.226,.26),cloth)
s.rod((-.335,.388,.288),(.335,.388,.288),.105,cloth)
for x in (-.19,.19):s.rod((x-.027,.388,.288),(x+.027,.388,.288),.11,brass)
jewel(s,(0,.562,.071),.073,d=Y)
save(s,'pack')
s=start()
s.rod((-.314,.157,-.166),(-.504,.121,.259),.034,wood)
s.block((-.48,.129,.19),(.341,.121,.14),iron,.022,lean=-.417)
for d in (-1,1):
    s.block((-.48+d*.147,.129,.19+d*.065),(.04,.145,.163),gold,.014,lean=-.417)
jewel(s,(-.493,.06,.205),.052)
save(s,'tool')
s=start()
for d in (-1,1):
    s.block((d*.457,.36,-.264),(.201,.521,.408),leather,.062)
    s.block((d*.535,.347,-.228),(.091,.55,.278),cloth,.045)
    for i in (-1,1):
        s.block((d*.568,.36+.161*i,-.241),(.049,.042,.378),brass,.01)
    jewel(s,(d*.595,.36,-.226),.096,d=d*X)
save(s,'tack')

def table(s,depth=.98,width=2.06):
    for d in (-1,1):
        for e in (-1,1):
            x,y=.41*width*d,.366*depth*e
            s.block((x,y,.41),(.166,.164,.82),timber)
            s.block((x,y,.112),(.211,.207,.131),bronze)
            s.block((x,y,.70),(.201,.192,.18),brass)
        s.block((0,.366*depth*d,.39),(width*.87,.125,.16),wood,.019)
        s.block((d*.415*width,0,.42),(.141,depth*.875,.145),wood)
    for i in range(4):
        s.block((0,depth*(i-1.5)*.25,.853),(width,.248*depth,.137),[honey,wood][i%2])
    for x in (-.843,.843):s.block((x,0,.844),(.117,depth+.032,.158),bronze)
    s.block((0,-depth*.5,.702),(width*.8,.05,.154),cloth)
    for x in (-.7,-.36,.36,.7):s.orb((x,-depth*.5-.044,.71),.031,gold,7,4)
    jewel(s,(0,-depth*.5-.049,.7),.108,core)

def rack(s,h=1.88):
    for d in (-1,1):
        s.block((d*.9,.388,h*.5),(.146,.146,h),timber)
        s.block((d*.9,.388,h-.086),(.209,.2,.134),brass)
    s.block((0,.394,h-.187),(2.06,.172,.122),honey)
    s.block((0,.398,h-.33),(1.784,.074,.214),cloth)

def bottle(s,x,y,z,h,c):
    s.lathe((x,y,z),[(a*h,b*h,None,t) for a,b,t in [(0,.233,.68),(.08,.299,.86),(.35,.319,1),(.545,.23,1),(.604,.116,1),(.844,.116,1)]],c,9,smooth=False)
    s.rod((x,y,z+h*.77),(x,y,z+h*.88),h*.16,brass)
    s.rod((x,y,z+h*.88),(x,y,z+h),h*.101,timber)
    s.orb((x-.102*h,y-.256*h,z+.403*h),(.035*h,.026*h,.077*h),milk,6,4)

def coalpit(s,x,y,z,r):
    for i in range(9):
        a=i*TAU/9
        p=V((x+r*.68*cos(a),y+r*.68*sin(a),z))
        s.orb(p,(r*.31,r*.28,.089),hot if i%2 else coal,7,4)
        if i%2:
            s.pipe([p,p+Z*.16,p+Z*.28-X*.06,p+Z*(.4+.06*sin(i))+X*.042],[.084,.095,.055,.001],core if i==3 else hot,7)

s=start()
table(s);rack(s)
for i in range(6):
    x=(i-2.5)*.272
    s.rod((x,.238,1.097-.13*(i%2)),(x,.238,1.636),.038,wood)
    if i%2:
        s.block((x,.238,1.58),(.217,.149,.145),steel)
        s.block((x,.238,1.581),(.072,.154,.156),brass)
    else:
        s.block((x,.238,1.53),(.083,.056,.168),gold)
        s.rod((x,.238,1.235),(x,.238,1.051),(.036,.008),steel)
s.block((-.338,-.141,.935),(.921,.434,.026),'376789',spin=.12)
for x in (-.747,.072):s.rod((x,-.36,.993),(x,.12,.993),.06,ivory)
for i in range(4):s.block((-.404+.066*i,-.142,.952),(.014,.218,.011),sky,.004,spin=.12)
s.block((.663,-.404,1.074),(.421,.244,.281),iron)
s.rod((.663,-.574,.851),(.663,-.574,1.239),.024,gold)
jewel(s,(.663,-.581,1.049),.066,hot)
save(s,'bench')

s=start()
for h,c in [(.102,coalstone),(.309,ash),(.516,coalstone),(.723,slate)]:
    s.block((-.537,0,h),(1.095,1.141,.207),c,.053)
for y in (-.482,.482):s.block((-.53,y,.871),(1.155,.208,.158),iron)
for x in (-.98,-.089):s.block((x,0,.865),(.159,1.04,.154),brass)
coalpit(s,-.537,0,.89,.488)
s.rod((.562,0,.012),(.562,0,.679),(.491,.365),wood,11,smooth=False)
for h in (.112,.536):band(s,(.562,0,h),.503-h*.181,.504-h*.181,.085,iron)
for h,a,b,c in [(.71,.74,.584,steel),(.827,.48,.403,iron),(.946,.378,.327,steel),(1.044,.595,.381,iron),(1.15,.897,.427,steel)]:
    s.block((.547,0,h),(a,b,.143),c,.032)
s.rod((.974,0,1.13),(1.238,0,1.173),(.131,.009),steel)
s.rod((.244,-.003,1.206),(.728,0,1.376),.041,wood)
s.block((.778,0,1.345),(.216,.278,.236),iron)
s.block((.778,0,1.354),(.231,.085,.244),brass)
jewel(s,(.558,-.443,.353),.127,core)
save(s,'smithy')

s=start()
s.lathe((0,0,0),[(0,.877,None,.57),(.284,.814,None,.84),(1.19,.743,None,1),(1.673,.458,None,1),(2.239,.325,None,1)],coalstone,14,smooth=False)
for i in range(6):
    for j in range(12):
        a=TAU*(j+i%2*.5)/12
        if abs(sin(a))<.48 and cos(a)>.1 and 0<i<4:continue
        rr=[.775,.739,.707,.675,.546,.442][i]
        s.block((rr*sin(a),-rr*cos(a),.128+i*.255),(.517*rr,.239,.256),[slate,ash,'665568'][int((j*5+i)%3)],.032,spin=a)
for z,r,h,c in [(.218,.908,.077,brass),(1.301,.768,.156,bronze),(1.721,.539,.155,brass),(2.12,.449,.085,iron),(2.279,.494,.173,brass),(2.367,.415,.038,hot)]:
    band(s,(0,0,z),r,r,h,c,12)
s.block((0,-.704,.581),(.813,.093,.661),ink,.085)
s.block((0,-.766,.55),(.65,.081,.511),hot,.077)
for i in range(-2,3):s.rod((i*.152,-.853,.282),(i*.152,-.853,.89),.034,iron,7)
for i in range(7):
    a=(i-3)*.454
    s.block((.424*sin(a),-.752,.632+.329*cos(a)),(.201,.191,.241),bronze if i!=3 else gold,.022,lean=a)
jewel(s,(0,-.824,1.307),.149,core)
save(s,'smelter')

s=start()
rack(s,2.)
for d in (-1,1):
    s.block((d*.9,-.006,.095),(.261,1.145,.189),wood)
    s.rod((d*.9,-.443,.114),(d*.9,.399,1.22),.061,brass)
s.rod((-.969,.337,.299),(.969,.337,.299),.067,timber)
s.lathe((0,.227,0),[(.401,.692,.04,.78),(.544,.537,.046,.95),(.737,.659,.057,1),(1.041,.59,.062,1.08),(1.217,.501,.05,1.15),(1.484,.71,.042,1.19),(1.591,.318,.039,1.14)],'d88b4a',16,smooth=False)
for d in (-1,1):
    for i in range(5):
        z=.472+i*.244
        s.rod((d*.536,.204,z),(d*.91,.376,z+.09*sin(i)),.017,ivory,6)
for i,c in enumerate([wood,cloth,leather]):
    a,b=(-.91,.073) if i!=1 else (.08,.96)
    s.rod((a,-.236,.176+i*.109),(b,-.236,.176+i*.109),.141,c)
    s.rod((a+.335,-.236,.176+i*.109),(a+.418,-.236,.176+i*.109),.146,brass)
jewel(s,(0,.143,1.407),.116,core)
save(s,'tannery')

s=start()
for z,r,h,c in [(.101,.739,.188,iron),(.224,.633,.079,gold),(.53,.432,.591,cloth),(.786,.491,.073,gold),(.949,.644,.235,iron),(1.042,.716,.066,brass),(1.097,.636,.051,plum)]:
    band(s,(0,0,z),r,r,h,c,10)
for i in range(8):
    a=TAU*i/8
    u=V((sin(a),-cos(a),0))
    s.rod(.396*u+Z*.206,.43*u+Z*.811,.067,bronze)
    jewel(s,u*.469+Z*.51,.083,teal,d=u)
for d in (-1,1):
    s.block((d*.228,-.161,1.235),(.494,.613,.119),wine,.031,tilt=.35,lean=-d*.26)
    s.block((d*.216,-.199,1.302),(.449,.551,.102),ivory,.023,tilt=.35,lean=-d*.26)
    for i in range(5):s.block((d*.219,-.396+.073*i,1.298+.026*i),(.316,.017,.009),wine,.002,lean=-d*.26)
    crystal(s,(d*.69,.095,.801),.174,.819,'!a649f6',V((d*.225,0,1)))
    s.rod((d*.619,.094,.104),(d*.718,.082,1.057),(.156,.212),iron,8)
    jewel(s,(d*.707,-.123,.949),.09)
save(s,'enchanter')

s=start()
table(s);rack(s,2.02)
s.block((0,.31,1.42),(1.822,.282,.078),wood)
for i,c in enumerate([teal,hot,'!8fe644','!b455ff',core,teal]):
    bottle(s,-.701+.277*i,.256,1.46,.34+i%3*.041,c)
s.lathe((-.399,-.109,.923),[(0,.213,None,.73),(.155,.333,None,.85),(.364,.344,None,1),(.445,.253,None,1.1),(.474,.307,None,1.17)],iron,14)
band(s,(-.399,-.109,1.383),.32,.32,.058,brass)
band(s,(-.399,-.109,1.415),.272,.272,.026,'!57ffa3')
s.pipe([(-.248,.024,1.368),(-.217,.023,1.742),(.033,.009,1.807),(.336,0,1.664),(.416,0,1.334)],.043,brass)
bottle(s,.444,-.036,.924,.528,teal)
bottle(s,.738,-.202,.924,.391,'!f64261')
save(s,'alchemy')

s=start()
table(s)
for i in range(3):
    s.block((-.653,.098,.966+i*.084),(.531,.481,.093),[wine,timber,cloth][i],spin=.11*i)
for i,c in enumerate([teal,hot,'!9557ff',core]):
    crystal(s,(-.67+.109*i,-.229,.92),.101,.227+i*.095,c,V((i*.221-.36,.18,1.)))
s.rod((.448,.173,.924),(.448,.173,1.456),.065,bronze)
for i in range(24):
    a,b=TAU*i/24,TAU*(i+1)/24
    s.rod((.448+.383*cos(a),.07,1.461+.383*sin(a)),(.448+.383*cos(b),.07,1.461+.383*sin(b)),.043,gold,6)
    if i%3==0:jewel(s,(.448+.383*cos(a),.014,1.461+.383*sin(a)),.058,teal)
s.block((.276,-.284,.974),(.68,.391,.097),plum)
for i in range(3):jewel(s,(.082+i*.195,-.284,1.029),.088,[hot,teal,core][i],Z)
save(s,'jeweler')

s=start()
for d in (-1,1):
    x=d*.69
    s.block((x,0,.084),(.238,1.217,.164),wood)
    for e in (-1,1):
        s.rod((x,e*.49,.094),(x,0,1.398),.082,timber)
    s.rod((x,-.317,.573),(x,.317,.573),.085,brass)
    s.block((x,-.354,.691),(.456,.231,.505),leather,.046)
    s.block((x,-.453,.761),(.477,.154,.234),cloth,.025)
    jewel(s,(x,-.554,.723),.083,core)
s.rod((-1.041,0,1.284),(1.041,0,1.284),.159,wood)
for d in (-1,1):
    s.block((0,d*.286,1.062),(1.05,.153,.811),cloth,.068,tilt=d*.37)
    s.block((0,d*.42,.743),(1.083,.156,.074),brass,.023)
    s.orb((d*.403,0,1.491),(.151,.358,.285),wood)
s.orb((0,0,1.48),(.473,.311,.136),leather)
s.rod((.433,0,1.581),(.461,0,1.838),.062,brass)
s.orb((.461,0,1.842),(.101,.122,.074),gold)
jewel(s,(0,-.429,1.033),.136,core)
save(s,'saddlery')

# Standalone cut crystal doubles as the maker's mark above upgraded shops.
s=start()
s.pipe([(0,0,-.233),(0,0,-.024),(0,0,.067),(0,0,.235)],[.001,.124,.108,.001],inlay,6,smooth=False)
band(s,(0,0,.018),.13,.13,.039,gold,6)
save(s,'mark')
