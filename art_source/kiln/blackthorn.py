"""Fort 51. The Blackthorn Legion. Run with Blender 5 in background mode.
Painted and skinned with the shared Kiln tools. Z up and facing -Y.
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sculpt import *
import thieves
night='*202639'; bevel='*505c70'; jet='*191728'; velvet='710e34'
rose='bd2043'; hem='ed593d'; sun='!ffac36'; eye='!ff312c'; snow='*ffe2a3'
basalt='*393144'; brick='*554450'; stone='*695463'
rng=random.Random(51)

def thorn(s,p,r,c=gold):
    # The rose of seven thorns appears on every rank and over the courtyard.
    p=V(p)
    s.gem(p,r*.49,-Y,eye,c)
    for sign in [-1,1]:
        for j in range(3):
            a=p+X*sign*r*(.13+.135*j)+Z*r*(-.55+.48*j)
            s.pipe([a,a+V((.42*sign,0,.19))*r,a+V((sign*.57,0,.65-.07*j))*r],
                   [.065*r,.112*r,.003],c,5,smooth=False)
    s.rod(p-Z*.89*r,p+Z*1.29*r,(.13*r,.008),c,5)

def horn(s,p,side,scale):
    pts=[V(p)+scale*V((side*x,y,z)) for x,y,z in [(0,0,0),(.142,.04,.03),(.23,.09,.24),(.23,.025,.38),(.204,-.07,.47)]]
    s.pipe(pts,[scale*r for r in [.107,.09,.056,.028,.002]],[bronze,brass,gold,snow,milk],8,smooth=False)
    s.rod(pts[0],mix(pts[0],pts[1],.62),.118*scale,night,9)

def raider(name):
    rigkit.reset()
    chief=name=='vargan'; dog=name=='briarhound'; guard=name=='thornshield'
    base='emberrunner' if dog else ('brute' if chief else 'raider')
    s,bones=thieves.hound() if dog else thieves.biped(base)
    dye={plum:rose,wine:velvet,lilac:hem,slate:night,coal:jet,ivory:bevel,shard:brass,clay:bronze,hot:eye}
    s.paint=[(dye.get(col,col),g) for col,g in s.paint]
    s.bone='mask'
    if dog:
        for k in (-1,1):
            horn(s,(k*.17,-.63,.81),k,.62)
            for i in range(3):
                p=V((k*.219,-.23+.131*i,.765))
                s.pipe([p,p+V((.12*k,.18,.16)),p+V((.15*k,.34,.3))],[.1,.062,.003], [velvet,rose,gold],6)
        s.bone='mantle'
        s.rod((0,-.54,.719),(0,-.349,.705),(.294,.36),velvet,13)
        s.rod((0,-.422,.71),(0,-.39,.709),.364,brass,13)
        for k in (-1,1):s.gem((k*.328,-.437,.72),.122,k*X,sun)
    else:
        s.lathe((0,-.428,1.13),[(.04,.292,.206,.82),(.129,.33,.226,1),(.258,.287,.223,1),(.371,.148,.167,1.1),(.409,.054,.068,1.12)],night,12,smooth=False)
        s.lathe((0,-.428,1.13),[(.13,.337,.245,.88),(.164,.343,.251,1.16),(.195,.311,.235,1.15)],brass,12,smooth=False)
        for sign in [-1,1]:
            p=V((.127*sign,-.634,1.117))
            s.block(p,(.246,.077,.145),jet,.03,lean=sign*-.26)
            s.block(p-Y*.042,(.163,.035,.041),sun,.009,lean=sign*-.26)
            s.block(p+Z*.079-Y*.014,(.312,.092,.056),gold,.023,lean=sign*-.26)
            horn(s,(.248*sign,-.393,1.32),sign,1.24 if chief else (.84 if guard else .51))
            s.pipe([(sign*.201,-.615,.95),(sign*.228,-.694,1.0),(sign*.253,-.724,1.127)],[.061,.039,.002],ivory,7)
        s.gem((0,-.661,1.303),.093,-Y,eye,snow)
        if not guard:
            for i in range(-2,3):
                p=V((.092*i,-.435,1.422-.036*abs(i)))
                s.pipe([p,p+Z*.213,p+Z*(.34-.077*abs(i))+Y*.21+X*.07*i],[.091,.059,.002],[velvet,rose,hem],6)
        s.bone='mantle'
        for k in [-1,1]:
            q=V((k*(.47 if chief else .396),0,1.056))
            for j in range(3):
                t=q+V((.058*k*j,0,-.092*j))
                s.lathe(t,[(-.052,.241,.264,.63),(-.015,.248,.268,1),(.04,.218,.226,1),(.135,.141,.183,1.1)],[bronze,gold,bevel,night],9,smooth=False)
            for i in range(3):
                a=q+V((k*(.058+.045*i),-.123+i*.132,.063))
                s.pipe([a,a+Z*.123+X*k*.079,a+Z*(.175+.067*i)+X*k*.221],[.066,.049,.002],[bronze,brass,snow],6)
            # Split brocade train falling away from the shoulders.
            for i in range(3):
                p=V((k*(.085+i*.102),.263,1.16))
                q=p+V((k*.141,.313,-.424))
                d=q+V((k*.13,.143,-.442+i*.086))
                s.loft([(p,.137,.068),(q,.169,.051),(d,.015,.01)],[rose,velvet if i%2 else garnet,brass],7,None,X)
        if chief:
            for k in (-1,1):
                a=V((k*.39,.376,1.09));b=a+V((k*.16,.077,.84))
                s.rod(a,b,.042,brass)
                s.rod(b,b+Z*.26,(.083,.001),gold,5)
                s.block(b-Z*.32,(.235,.043,.59),rose,.016,lean=.155*k)
                thorn(s,b-Z*.265-Y*.028,.126)
        if guard or chief:
            s.bone='lowR'
            p=V((.521,-.494,.651))
            for j in range(2):
                q=p-Y*.07*j
                w=.38-j*.041
                s.loft([(q-Z*.511,.115,.056),(q-Z*.254,w,.082),(q+Z*.379,w,.091),(q+Z*.558,.157,.069)],brass if j==0 else night,9,e=.55,smooth=False)
            thorn(s,p-Y*.172,.337)
            for sign in [-1,1]:
                s.rod(p+X*.296*sign+Z*.289,p+X*.331*sign+Z*.657,(.067,.002),gold,6)
        else:
            s.bone='mantle'
            p=V((0,.351,1.437))
            s.pipe([p+.569*(X*cos(TAU*j/24)+Z*sin(TAU*j/24)) for j in range(25)],.031,gold,7)
            for k in (-1,1):
                q=V((k*.562,-.486,.375))
                s.bone='fist'+('L' if k<0 else 'R')
                s.orb(q,.148,eye,9,5)
                s.gem(q-Y*.094,.13,-Y,sun)
    scale={'vargan':1.67,'thornshield':1.17,'thornseer':1.02,'briarhound':1.04}[name]
    s.v=[v*scale for v in s.v]
    for b in bones:
        for key in ('head','tail'):b[key]=V(b[key])*scale
    arm=rigkit.build_armature('Blackthorn_'+name,bones)
    model=s.mesh('FiredClay',arm,.178*scale)
    thieves.animate(arm,base)
    publish('kiln_'+name,[arm,model])

# With names after --, only those raiders are rebuilt and the buildings are left alone.
chosen=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
for kind in chosen or ['vargan','thornshield','thornseer','briarhound']:raider(kind)
if chosen:sys.exit()

# Corner watchtowers are instanced by the game. Keep entrances clear on all four sides.
def save(s,key):
    publish('kiln_briar_'+key,[s.mesh('Briar_'+key,ao=.37)])

def band(s,z,r,h,c):
    s.lathe((0,0,z),[(-h*.5,r*.93,None,.67),(-h*.32,r,None,1),(.27*h,r,None,1),(.5*h,.98*r,None,1.21)],c,12,smooth=False)

rigkit.reset()
s=Sculpt()
band(s,2.42,1.51,5.24,basalt)
for j in range(7):
    for i in range(12):
        t=TAU*(i+j*.5)/12
        v=V((cos(t),sin(t),0))
        s.block(1.515*v+Z*(.21+j*.653),(.331,.951,.644),rng.choice([stone,brick,brick,basalt]),.061,spin=t)
for z,r,h,c in [(.24,1.87,.58,night),(3.44,1.79,.38,night),(3.725,1.76,.09,brass),(4.67,1.923,.54,night),(5.02,2.024,.19,brass),(5.45,1.445,.87,velvet),(6.28,1.329,1.81,night)]:
    band(s,z,r,h,c)
for j in range(8):
    t=TAU*(j+.5)/8
    v=X*cos(t)+Y*sin(t)
    s.block(v*1.711+Z*5.41,(.41,.711,.79),bevel,.09,spin=t)
    s.block(v*1.348+Z*6.25,(.065,.265,.92),sun,.023,spin=t)
    s.rod(v*1.658+Z*5.29,v*1.95+Z*6.27,(.132,.009),brass,6)
    s.rod(v*1.06+Z*6.39,v*1.71+Z*8.29,(.246,.006),night,6)
for j in range(3):
    z=6.52+j*.782
    r=2.11-j*.523
    s.lathe((0,0,z),[(0,r,None,.6),(.113,r,None,1.1),(.297,r*.779,None,.97),(1.24,.39*r,None,.88)],[gold,brass,rose,velvet],8,smooth=False)
band(s,9.23,.348,.38,brass)
s.rod((0,0,9.26),(0,0,10.65),(.314,.008),gold,7)
s.block((0,-1.759,2.798),(1.24,.096,2.862),velvet,.026)
thorn(s,(0,-1.861,2.93),.749)
save(s,'spire')

rigkit.reset()
s=Sculpt()
for k in [-1,1]:
    for j in range(2):
        s.block((k*3.58,j*12-6,1.39),(3.25,1.01,2.98),brick,.088)
        s.block((k*6,j*7.16-3.58,1.39),(1.01,3.25,2.98),brick,.088)
        for h in [.39,2.68]:
            s.block((k*3.58,j*12-6,h),(3.28,1.28,.34),night,.065)
            s.block((k*6,j*7.16-3.58,h),(1.28,3.28,.34),night,.065)
        for i in range(4):
            for pos in [(k*(2.3+i*.84),j*12-6,3.),(k*6,j*7.16-4.84+i*.84,3.)]:
                s.block(pos,(.578,.607,.725),bevel,.062)
                s.rod(V(pos)+Z*.336,V(pos)+Z*(.87+.32*(i%2)),(.162,.006),brass,6)
    p=X*2.424*k-Y*6.
    s.block(p+Z*2.284,(1.,1.586,4.716),basalt,.095)
    for h in [.48,2.5,3.811,4.345]:
        s.block(p+Z*h,(1.234,1.81,.254),brass if h==3.811 else night,.062)
    s.block(p+Z*1.59-Y*.803,(.35,.08,1.199),sun,.02)
    horn(s,p+Z*4.38,k,4.68)
    s.pipe([(k*2.064,-6.86,4.01),(k*1.577,-6.92,4.273),(k*.794,-6.92,4.436),(0,-6.96,4.813)],.101,gold,7)
s.block((0,-6,4.436),(4.66,1.59,1.062),night,.117)
for i in range(9):
    p=X*(i-4)*.431-Y*6.+Z*3.95
    s.rod(p,p-Z*(.326+.121*(i%2)),(.094,.003),gold,5)
s.block((0,-6.,5.006),(5.38,1.765,.272),brass,.07)
s.block((0,-6.823,4.956),(1.83,.233,1.836),velvet,.078,lean=pi/4)
thorn(s,(0,-7.027,4.926),1.021)
save(s,'walls')

rigkit.reset()
s=Sculpt()
for h in [.134,2.055]:
    s.block((0,0,h),(1.76,1.64,.252),night,.059)
    s.block((0,0,h+.079),(1.81,1.691,.057),brass,.017)
for i in range(4):
    for k in [-1,1]:
        p=X*k*.78+Y*(-.712+.472*i)
        s.rod(p,p+Z*2.34,.056,bevel,6)
        if i>0:s.rod(p+Z*2.09,p+Z*2.59,(.134,.005),brass,6)
        if i<2:
            p=X*(-.264+.528*i)+Y*k*.712
            s.rod(p,p+Z*2.055,.041,steel,6)
s.gem((0,-.806,1.11),.248,-Y,teal)
save(s,'cage')
