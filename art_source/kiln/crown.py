"""Blender background build for the modular Crown of the Vale architecture."""
import os,sys
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from hold import *

basalt='393750';granite='686880';quartz='888190';steelblue='*295579'
tile='18607b';pale='3895a3'; mahogany='5f352b';pine='986040'
glow='!ffc750'; ice='!62eee3'
def save(s,key,ao=.28):
    publish('kiln_'+key,[s.mesh('Crown_'+key,ao=ao)])
    rigkit.reset()

def band(s,z,w,h,end,c,n=8,p=V((0,0,0))):
    s.loft([(p+Z*z,w,w,.72),(p+Z*(z+h*.13),w,w,1.16),(p+Z*(z+h),end,end,.96)],c,n,angle=pi/n,smooth=False)

def cap(s,p,width,h):
    band(s,0,width,.15,width*.96,brass,8,p)
    for j in range(5):
        w=width*(1.-j*.171)
        z=.11+h*j*.157
        band(s,z,w,.183*h,w-width*.216,[tile,'236281','205173','275c7f','267694'][j],8,p)
        for i in range(8):
            d=radial((i+.5)*pi/4)
            s.pipe([p+Z*(z+.064)+d*w,p+Z*(z+.196*h)+d*(w-width*.216)],(.045,.031),brass,5)
    band(s,h*.83,width*.174,.118*h,width*.168,gold,8,p)
    band(s,h*.94,width*.198,.206*h,.02,brass,8,p)

def tower():
    s=Sculpt()
    for i in range(9):
        z=i*.51
        w=.99 if i<2 else .823
        band(s,z,w,.503,w-.046,[stone,granite,stone2,granite,stone][i%5])
    for z,w,height,c in [(0,1.09,.17,basalt),(.16,1.05,.16,quartz),(.88,.99,.16,basalt),(1.05,.91,.093,brass),(3.64,.89,.12,bronze),(4.1,.97,.32,stone),(4.4,1.17,.22,iron),(4.62,1.29,.21,brass),(4.8,1.35,.195,basalt)]:
        band(s,z,w,height,w,c)
    for i in range(4):
        a=i*pi*.5
        d=radial(a);u=Z.cross(d)
        for k in [-1,1]:
            s.block(d*.746+u*k*.271+Z*2.42,(.143,.21,2.61),basalt,.035,a)
        s.block(d*.755+Z*2.47,(.436,.103,1.72),iron,.041,a)
        for j in [-1,1]:
            s.block(d*.816+u*j*.071+Z*2.49,(.087,.059,1.26),glow,.02,a)
        s.gem(d*.828+Z*3.35,.274,d,ice,brass)
        for k in [-1,1]:
            s.block(d*.945+u*k*.288+Z*4.03,(.206,.199,.827),bronze,.036,a,tilt=.65)
    save(s,"bastion")
    s=Sculpt()
    for z,w,height,c in [(0,1.12,.19,iron),(.19,1.03,.21,stone2),(.39,1.,.18,brass),(.57,.913,1.79,basalt),(2.33,1.04,.16,brass),(2.49,1.22,.19,oak),(2.65,1.35,.14,bronze)]:
        band(s,z,w,height,w,c)
    for i in range(8):
        a=i*pi*.25;d=radial(a)
        s.block(d*.853+Z*1.46,(.416,.122,1.37),glow,.055,a)
        s.block(d*.953+Z*1.47,(.092,.144,1.49),bronze,.019,a)
        s.block(d*.941+Z*1.81,(.425,.122,.083),iron,.02,a)
    save(s,'lanternroom')
    s=Sculpt();cap(s,V((0,0,0)),1.86,3.23)
    save(s,'turret')
    s=Sculpt()
    for i in range(8):
        d=radial(i*pi/4)
        s.block(d*.995+Z*.39,(.526,.416,.805),granite,.057,i*pi/4)
        s.block(d*.995+Z*.793,(.589,.458,.126),brass,.03,i*pi/4)
    save(s,'parapet')
    s=Sculpt()
    for z,w,h,c in [(0,.48,.19,basalt),(.18,.415,1.14,granite),(1.27,.46,.22,brass),(1.46,.39,.51,glow),(1.97,.51,.1,iron),(2.07,.51,.48,steelblue)]:
        band(s,z,w,h,.034 if z>2 else w,c)
    for i in range(4):
        d=radial(i*pi/2+.785)
        s.rod(d*.36+Z*1.45,d*.36+Z*2.1,.045,bronze,5)
    save(s,'pier')

def gallery():
    # An elevated carved span with a lit central keystone, leaving a five metre lane.
    s=Sculpt()
    for x in [-1,1]:
        for i in range(6):
            t=i/6
            q=1.-t
            p=V((x*(8.65-t*5.65),0,4.02+2.20*(1-q*q)))
            s.block(p,(1.217,.717,.78),[stone2,granite,stone][i%3],.068,lean=x*math.atan(.8*q))
            s.block(p-Z*.36,(1.19,.802,.102),brass,.027,lean=x*math.atan(.8*q))
            s.block((p.x,0,(p.z+7.)*.5),(.206,.5,7.-p.z),timber,.035)
        for y in [-.37,.37]:
            s.block((x*6.2,y,5.41),(.34,.331,3.14),timber,.033)
            s.block((x*6.2,y,4.79),(1.584,.26,.184),brass,.023)
    for z,size,c in [(6.29,(7.71,.64,.71),stone),(5.96,(7.4,.7,.123),brass),(6.83,(18.96,.79,.43),iron),(7.079,(19.05,1.,.151),brass)]:
        s.block((0,0,z),size,c,.047)
    for i in range(-8,9):
        s.block((i,0,7.26),(.986,1.08,.331),tile,.047)
        for y in [-1,1]:
            s.block((i,.413*y,6.88),(.229,.041,.193),gold,.016,lean=.785)
    for side in [-1,1]:
        v=Y*side
        s.gem(v*.466+Z*6.58,1.196,v,steelblue,brass)
        s.gem(v*1.115+Z*6.58,.68,v,ice,gold)
        for j in [-1,1]:
            s.block((j*1.277,.442*side,6.25),(.755,.108,.116),glow,.023)
    save(s,'highbridge')
    s=Sculpt()
    # Two-sided split pennant. The original local height anchors its wind shader.
    for j in range(12):
        def pos(k,v):
            t=k/12
            return V(((t-.5)*1.38,.074*sin(t*4*pi+v),-v*(2.3+.55*(1-abs(t-.5)*2))))
        prev=None
        for k in range(7):
            row=[s.pt(pos(j+side,k/6),gold if j in [0,11] or k==6 else ('214968' if j%3==0 else '186582')) for side in [0,1]]
            if prev:s.link(prev,row,False,True)
            prev=row
    for y in [-1,1]:
        s.gem((0,.078*y,-1.25),.45,Y*y,teal,brass)
    save(s,'pennon',0)

def workshop():
    # Class-specific vaulted halls surround the original working counter and its dwarf.
    for key,color in [('archive','50528b'),('bazaar','a73a39'),('forester','267760')]:
        s=Sculpt()
        for x in [-2.79,2.79]:
            for y in [-1.89,1.89]:
                s.block((x,y,1.86),(.452,.452,3.72),mahogany,.064)
                for z,w,h,c in [(.31,.752,.62,stone2),(.69,.662,.16,brass),(2.82,.55,.19,bronze),(3.41,.761,.39,oak)]:
                    s.block((x,y,z),(w,w,h),c,.049)
                for d in [X*(-1 if x>0 else 1),Y*(-1 if y>0 else 1)]:
                    s.rod((x,y,2.37),V((x,y,3.56))+d*1.12,.173,pine,6)
                s.gem((x,y+.219*(1 if y>0 else -1),2.1),.282,Y*(1 if y>0 else -1),ice)
        for y in [-1.94,1.94]:
            for z,w,h,c in [(3.61,6.65,.32,mahogany),(3.82,6.82,.106,gold)]:
                s.block((0,y,z),(w,.566,h),c,.045)
            for x in [-2.01,2.01]:
                p=V((x,y,2.44))
                s.rod(p,p+Z*1.23,.049,bronze,6)
                band(s,0,.17,.46,.215,glow,6,p)
                band(s,.436,.29,.24,.069,brass,6,p)
        for i in range(4):
            z=3.83+i*.247
            w=3.681-.239*i;d=2.76-.28*i
            s.loft([((0,0,z),w,d,.88),((0,0,z+.12),w,d,1.16),((0,0,z+.37),w-.455,d-.55,1.)],color,8,e=.38,angle=pi/8,smooth=False)
            for y in [-1,1]:s.block((0,y*d*.968,z+.035),(w*1.4,.112,.123),brass,.029)
        s.block((0,0,4.773),(4.4,2.84,.145),bronze,.053)
        for y in [-1,1]:
            s.gem((0,2.551*y,4.31),.654,Y*y,glow,brass)
        save(s,key)
    s=Sculpt()
    band(s,0,1.32,.3,1.13,bronze)
    for i in range(6):
        r=radial(i*TAU/6)*.886
        s.rod(r+Z*.288,r+Z*1.42,.105,brass,6)
    s.loft([((0,0,.29),.1,.1),((0,0,.85),.615,.615),((0,0,1.51),.1,.1)],ice,6,smooth=False)
    cap(s,Z*1.43,1.584,2.6)
    save(s,'belfry')

def scaffold():
    s=Sculpt()
    for i in range(3):
        x=2.72*i-2.72
        for y in [-.34,.34]:
            s.block((x,y,1.704),(.149,.149,3.408),pine,.023)
            for z in [.44,1.91,3.03]:
                s.block((x,y,z),(.201,.194,.16),bronze,.014)
        s.block((x,0,1.84),(.18,1.209,.14),mahogany,.033)
    for i in range(4):
        s.block((0,-.403+.268*i,1.97),(6.41,.26,.114),[pine,board][i%2],.024)
    for y in [-.34,.34]:
        for z in [.41,3.06]:s.block((0,y,z),(5.97,.124,.11),timber,.019)
        for i in [-1,1]:
            s.rod((i*2.72,y,.36),(0,y,1.95),.101,oak,5)
            s.rod((i*2.72,y,1.93),(0,y,3.01),.085,oak,5)
    save(s,'hoarding')
    s=Sculpt()
    for i in range(8):
        s.block((i%4*1.1-1.65,0,.215+.428*(i//4)),(1.089,.803,.413),s.rng.choice([granite,quartz,stone2]),.047)
    save(s,'course')
    s=Sculpt()
    for i in range(3):
        s.block((0,0,i*.31+.15),(3.14-i*.24,1.2-i*.17,.297),stone2 if i<2 else bronze,.036)
    s.block((0,0,1.62),(2.6,.34,1.33),iron,.09)
    for x in [-1.27,1.27]:
        s.block((x,0,1.65),(.21,.49,1.55),brass,.053)
        s.block((x,0,2.45),(.3,.3,.3),ice,.034,lean=pi/4)
    for y in [-1,1]:
        s.gem((0,y*.175,1.65),.54,Y*y,teal)
        for x in [-.819,.819]:
            for z in [1.46,1.76]:s.block((x,y*.189,z),(.47,.034,.055),gold,.013)
    save(s,'plans')

for job in (() if "counters" in sys.argv else (tower,gallery,workshop,scaffold)):
    rigkit.reset()
    job()


def counters():
    # A waist-high working face and a lower back shelf leave the NPC visible.
    for kind,color in [('ledger','9e3636'),('runes','524b99'),('timber','287966')]:
        s=Sculpt()
        for j in range(8):
            x=(j-3.5)*.401
            s.block((x,-.51,.494),(.388,.81,.856),[board,oak,timber][j%3],.031)
        for z,w,c in [(.086,.168,basalt),(.227,.084,brass),(.897,.09,bronze),(.991,.114,pine)]:
            s.block((0,-.51,z),(3.43,1.,w),c,.028)
        for x in [-1.53,0,1.53]:
            s.block((x,-.932,.54),(.214,.214,.797),mahogany,.014)
            s.gem((x,-1.064,.55),.156,-Y,ice,brass)
        for x in [-.738,.738]:
            s.block((x,-.979,.524),(1.21,.099,.526),color,.044)
            for i in range(4):
                s.block((x+(i-1.5)*.247,-1.036,.525),(.105,.03,.105),brass,.01,lean=pi/4)
        if kind=='ledger':
            for i in range(8):
                x=-1.51+i*.248
                if i in (2,3):continue
                z=s.rng.uniform(.32,.58)
                base=V((x,-.469,1.052))
                s.loft([(base,.085,.085),(base+Z*.098,.119,.122),(base+Z*z*.57,.111,.11),(base+Z*z*.72,.044,.044),(base+Z*z,.045,.045)],['288879','773752','348896'][i%3],8)
                s.rod(base+Z*z,base+Z*(z+.077),.062,brass,8)
            for j in range(7):
                p=V((.739+.155*sin(j*2.4),-.717+.159*cos(j*2.4),1.06))
                s.rod(p,p+Z*(.06+.039*j),.084,gold,10)
        elif kind=='runes':
            for i in range(5):
                z=1.087+.109*i
                s.block((-1,-.61,z),(.681,.407,.108),[wine,steelblue,timber][i%3],.018,i*.156)
                s.block((-1,-.62,z),(.69,.388,.055),ivory,.011,i*.156)
            s.rod((.18,-.486,1.06),(.18,-.486,1.196),.335,bronze,10)
            s.loft([((.18,-.486,z),r,r) for z,r in [(1.16,.036),(1.49,.236),(1.94,.023)]],ice,6,smooth=False)
        else:
            for i in range(8):
                a=V((-.96,-.81+(i%3)*.267,1.165+.218*(i//3)))
                s.rod(a-X*.47,a+X*.47,.127,mahogany,8)
                s.rod(a-X*.477,a-X*.466,.096,pine,8)
            for j in range(8):
                p=V((.3+.238*cos(j*2.4),-.531+.197*sin(j*2.4),1.13+.11*(j//4)))
                s.orb(p,.129,['cb4434','baca41','ec982c'][j%3],7,4)
        save(s,kind)
counters()
