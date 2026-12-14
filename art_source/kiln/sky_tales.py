"""Fort 44. Original flying landmarks. Run with a clean, background Blender.
blender --background --factory-startup -P art_source/kiln/sky_tales.py [-- march ...]
Local +Z is up, -Y faces the approaching traveller. One kiln material per mesh.
"""
import os, sys
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from sculpt import *
O=V((0,0,0))
sun='!ffb434'; pearl='!fff6ab'; aqua='!46ffee'; ice='!91eaff'
navy='1b417d';green='188475'; pine='194543'; spruce='256657'; leaf='89bb42'
sand='f4cc86'; stone='55547c'; chalk='ffeac1'; indigo='222752'; blue='365c99'
copper='*bf5b30'; rust='963a23'; scarlet='c23332'; orchid='!ff669b'
def radial(i,n):
    a=i*TAU/n
    return X*sin(a)-Y*cos(a)
def profile(p,rows,c,n=12,axis=Z,ref=None,soft=False):
    return s.loft([(p+z*axis,r,r,g) for z,r,g in rows],c,n,axis,ref=ref,smooth=soft)
def twig(a,b,w,c,r=None,k=6):
    s.loft([(a,w,w,.82),(b,r if r!=None else w,r if r!=None else w,1.08)],c,k,b-a,smooth=False)
def oval(p,size,c,n=9):
    s.orb(p,size,c,n,5,smooth=False)
def bezel(p,axis,r,w,c,n=20):
    a=Z if abs(axis.z)<.8 else X
    b=axis.cross(a).normalized()
    prev=None
    for width,z,g in ((r,-w*.4,.64),(r,w*.35,.91),(r-w*.3,w*.64,1.24),(r-w,w*.4,1),(r-w,-w*.4,.8)):
        row=[s.pt(p+axis*z+(a*cos(i*TAU/n)+b*sin(i*TAU/n))*width,c,g) for i in range(n)]
        if prev:s.link(prev,row,False)
        else:first=row
        prev=row
    s.link(prev,first,False)
def lantern(p,r=1,col=sun):
    profile(p,[(z*r,w*r,g) for z,w,g in [(-1,.07,1),(-.68,.28,1),(-.53,.52,1),(-.49,.46,1),(.4,.57,1),(.48,.68,1),(.78,.21,1),(.95,.09,1)]],[brass,gold,bronze,col,col,brass,gold,bronze],7)
    for i in range(4):
        u=radial(i,4)
        twig(p+r*(u*.48-Z*.48),p+r*(u*.58+Z*.42),r*.042,brass)
def tassels(a,b,n,col=sun,dip=1.5):
    pts=[a.lerp(b,i/n)-Z*dip*sin(i*pi/n) for i in range(n+1)]
    s.pipe(pts,.042,bronze,5)
    for i,p in enumerate(pts[1:-1]):
        if i%2==0:lantern(p-Z*.33,.38,col)
        else:
            q=(b-a).normalized()*.34
            s.face([s.pt(p-q,red),s.pt(p+q,scarlet),s.pt(p-Z*.83,gold)])
def rock(p,r,h,c=stone,n=8):
    profile(p,[(-h,r*.12,.45),(-h*.6,r*.51,.66),(-h*.18,r,.93),(0,r*.89,1.25)],c,n)
def island(r,top,base=stone):
    rock(O,r,r*.86,base,13)
    for i in range(13):
        u=radial(i,13);p=u*r*.77
        rock(p-Z*.2,r*rand(.21,.4),r*rand(.29,.84),tint(base,rand(.83,1.19)),6)
        if i%3==0:rock(p*1.6-Z*rand(1,5),rand(.4,1.1),rand(.7,2.2),base)
    profile(O,[(-.48,r*.98,.8),(-.22,r*1.07,1),(.1,r*.97,1.1)],top,16)
def tree(p,h,c):
    twig(p,p+Z*h*.92,h*.044,leather,h*.012)
    for j in range(3):
        q=p+Z*h*(.14+.2*j)
        profile(q,[(0,h*(.225-.039*j),.7),(.12*h,h*(.19-.036*j),.98),(.47*h,.022,1.17)],tint(c,1.+.11*j),7)
def house(p,r,roof,wall,chime=sun):
    def tower(rows,c,n=10):
        profile(p,[(z*r,w*r,g) for z,w,g in rows],c,n)
    tower([(-.5,.34,.64),(-.12,1.14,.76),(0,1.18,1),(.12,.94,.8),(1.32,.94,1),(1.53,1.2,.79)],[leather,bronze,clay,wall,wall,leather])
    for i in range(8):
        u=radial(i,8)
        q=p+r*(u*.9+Z*.76)
        s.block(q,(.51*r,.16*r,.75*r),leather,.05,i*TAU/8)
        s.block(q+u*.072*r,(.36*r,.095*r,.59*r),chime,.04,i*TAU/8)
        twig(q-r*.32*Z+u*.13*r,q+r*.32*Z+u*.13*r,.029*r,brass)
    tower([(1.4,1.36,.8),(1.52,1.39,1.),(1.65,1.09,1.1),(2.34,.55,1),(2.28,.69,.85),(2.42,.59,1),(3.03,.15,1.15),(3.39,.04,1)],[bronze,gold,roof,roof,brass,roof,roof,gold])
    oval(p+Z*3.18*r,.144*r,gold)
def march():
    # Brocade balloon, ribbed hull, pendant cabin, twin fins and a carved gull prow.
    p=Z*4.6
    def sphere(t,a,k=1.):
        return p+X*8.4*sin(t)+(Y*3.54*cos(a)+Z*3.95*sin(a))*cos(t)*k
    for i in range(16):
        prev=None
        for j in range(19):
            t=(j/18-.5)*3.09
            dye=[scarlet,'b92736','f8b75b','b62939'][i%4] if j not in (2,3,8,9,10,15,16) else [green,pine,spruce,green][i%4]
            row=[s.pt(sphere(t,(i+f)*TAU/16,1.+.042*sin(pi*f)),dye,.79+.2*sin(f*pi)+.1*cos(t)) for f in [0,.5,1]]
            if prev:s.link(prev,row,True,True)
            prev=row
        s.pipe([sphere((j/18-.5)*3.12,i*TAU/16) for j in range(19)],.044,brass,5)
    for j in (-7,-5,-2,2,5,7):
        t=j/9*pi*.5
        s.pipe([sphere(t,i*TAU/48,1.047) for i in range(49)],.092,gold,6)
        for sign in [-1,1]:
            if abs(j)==5:twig(sphere(t,-.58 if sign==1 else pi+.58),V((j*.81,sign*1.24,-.97)),.074,leather)
    for sign in [-1,1]:
        q=p+Y*sign*3.91
        bezel(q,Y,1.52,.21,gold,18)
        s.gem(q,1.23,Y*sign,sun)
        for i in range(8):
            d=Z*cos(i*pi/4)+X*sin(i*pi/4)
            twig(q+d*1.48,q+d*1.93,.15,gold,.01)
    s.loft([(V((0,0,z)),a,b) for z,a,b in [(-3.4,3.15,.43),(-2.7,4.78,1.26),(-1.45,5.78,1.73),(-1.25,6.28,1.93),(-.98,6.24,1.85)]],[bronze,leather,clay,gold,rust],16,smooth=False)
    for i in range(18):
        u=radial(i,18)
        q=V((u.x*5.1,u.y*1.53,-2.04))
        oval(q,.25,gold);oval(q+u*.09,.208,pearl)
    house(V((-3.,0,-1.1)),1.24,green,red)
    for x in (-5.,-1.,2.,5.):
        s.pipe([V((x,0,-1.1)),V((x,0,.7)),sphere(x/9,-pi/2)],.08,brass,6)
        lantern(V((x*.72,0,-3.98)),.71)
    for sign in [-1,1]:
        q=p-X*6
        s.pipe([q,q+V((-2.,0,sign*1.64)),q+V((-4.1,0,sign*3.4))],[.94,1.23,.04],scarlet,5,smooth=False)
    s.pipe([V((4,0,-1.75)),V((6,0,-.92)),V((6.65,0,.18)),V((7.6,0,.43))],[.52,.64,.36,.05],gold,8)
    tassels(V((-5,0,-2.46)),V((5,0,-2.46)),14,pearl,2.2)
def elder():
    # Suspended fishing hamlet with a bridge between living trees.
    for j,x in enumerate([-4.4,4.2]):
        p=X*x+Z*(1.11*j)
        s.pipe([p-Z*5,p-Z*2+X*.8,p,p+Z*3-X*1.3,p+Z*5],[.13,1.3,1.12,.79,.21],leather,9,smooth=False)
        for i in range(7):
            d=radial(i,7)
            q=p+d*rand(1.9,3.9)+Z*rand(4.8,6.67)
            s.pipe([p+Z*2.,q-d*.6-Z*1.8,q],[.34,.25,.1],clay,6)
            oval(q,(2.68,2.42,1.48),[green,'498e4b',leaf,'b9dc67'][i%4])
            for k in range(5):
                a=q+radial(k,5)*rand(1.4,2.53)
                oval(a,(1.22,1.27,.94),['558841','83c744','328361','bbd948'][k%4])
                if k%2==0:
                    b=a-Z*rand(1.38,3.65)
                    twig(a,b,.038,pine); lantern(b,.44,aqua if i%2 else sun)
        house(p-Y*1.49,1.56,red if j else green,'e7a963')
        house(p+X*(2.2 if j else -2.2)-Y*.36+Z*1.15,1.03,'24698a',clay)
        for i in range(16):
            u=radial(i,16)
            s.pipe([p+u*1.04,p+u*1.63-Z*rand(1,2),p+u*1.87-Z*rand(2.54,4.96)],[.27,.15,.016],green if i%3 else leather,5)
    a=V((-3,-2.12,.1));b=V((3,-2.12,1.18))
    for i in range(14):
        q=a.lerp(b,i/13.)-Z*sin(i*pi/13)*1.18
        s.block(q,(.46,1.3,.13),clay,.03,lean=cos(i*pi/13)*.52-.19)
        if i%3==0:twig(q,q+Z*1.43,.062,leather)
    tassels(a+Z*1.4,b+Z*1.4,10,sun,1.16)
def iron():
    # Mobile foundry. A clockwork colossus of turning gears and suspended chains.
    island(4.8,brass,'473348')
    for x in (-3.4,3.4):
        q=X*x+Y*1.1
        profile(q,[(0,1.44,.83),(.58,1.56,1.),(1,1.3,1.),(6.9,.88,.91),(7.2,1.2,1),(7.5,1.12,.93),(7.7,.91,1.)],[leather,brass,rust,'993746',coal,gold,hot],9)
        for j in range(6):bezel(q+Z*(1.47+j*.87),Z,1.46-j*.065,.187,bronze,10)
        for j in range(5):
            u=radial(j,5)
            twig(q+u*1.17+Z*2,q+u+Z*5.38,.078,hot)
    house(Y*2.,2.,copper,leather)
    for j in range(4):
        r=1.1-j*.17
        for sign in (-1,1):
            q=V((sign*(5.3+j*1.26),0,2.6+j*.63))
            s.block(q,(2.,.55,1.98*r),brass,.09,lean=-.52*sign)
            s.block(q-Y*.33,(1.7,.16,1.49*r),red,.05,lean=-.52*sign)
    for x in (-2,0,2):
        q=V((x,-2,-1))
        for j in range(6):bezel(q-Z*j*.66,Y if j%2 else X,.49,.106,brass,8)
        lantern(q-Z*4.8,1.13,hot)
def gear():
    bezel(O,Y,3.98,.77,brass,24)
    bezel(O,Y,3.66,.18,gold,24)
    for j in range(18):
        d=X*cos(TAU*j/18)+Z*sin(TAU*j/18)
        s.block(d*4.09,(.71,.85,.62),copper,.066,lean=-TAU*j/18)
        if j%3==0:twig(d*.65,d*3.46,.28,gold)
    s.gem(-Y*.28,1.66,-Y,hot)

def storm():
    # The storm ray. A deep belly, fluted leading edge and two long pennant tails.
    s.orb(O,(2.74,5.62,1.97),indigo,21,11)
    s.orb(-Z*.58-Y*.39,(2.65,5.14,1.45),'679ac6',18,9)
    bezel(Z*1.8,Z,1.49,.25,gold)
    s.gem(Z*1.95,1.38,Z,aqua)
    for h in (-1,1):
        u=X*h
        s.pipe([u*1.49-Y*3.8,u*1.65-Y*5.25+Z*.19,u*2.82-Y*6.54+Z*.45,u*3.6-Y*7.41+Z*1.72],[.62,.57,.21,.03],gold,9)
        s.gem(u*1.31-Y*4.36+Z*.06,.63,-Y,ice)
        prev=None
        for i in range(16):
            t=i/15;center=u*(1.24+t*10.4)+Y*(t**2*4.5)-Z*sin(t*pi)*1.56+Z*(t**3*2.83)
            w=4.14*(1.-t)**1.32+.042
            row=[]
            for j in range(14):
                a=TAU*j/14.
                point=center-Y*(w*cos(a))+Z*(w*.226*sin(a))
                row.append(s.pt(point,[gold,blue,blue,indigo,blue,indigo,teal,'2862a5',indigo,indigo,blue,blue,'437fbe',aqua][j],1-t*.21))
            if prev:s.link(prev,row,True)
            prev=row
            if i%2==0:
                for sign in [-1,1]:oval(center+Z*w*.23*sign,(.22,.39,.076),ice)
            if i in [1,4,7]:
                q=center-Y*w*.91
                s.pipe([q,q+Y*.17-Z*1.59,q+Y*2.28-Z*2.71],[.072,.05,.027],gold,5)
                lantern(q+Y*2.28-Z*2.92,.57,aqua)
        s.pipe([Y*3.+u*.76,Y*6.+u*.64,Y*9.+Z*1.1+u*1.4,Y*13.+Z*1.83+u*1.15],[.78,.51,.17,.057],blue)
        for j in range(7):oval(Y*(6.+j)+u*(.64+.11*j)+Z*(.32*j),.23-j*.018,aqua)
def rime():
    # Curled sleeping frost wyrm. The tail wraps the broken glacier twice.
    island(5.1,'d9faff','355f9a')
    for i in range(19):
        p=radial(i,19)*4.04
        if p.y<-.8:continue
        spike(p,rand(3.,9.),rand(.49,1.73),'3b82c3','c1faff',p*.32)
    path=[V((4.63*cos(t),3.36*sin(t),1.05+.165*j)) for j in range(27) for t in [.3*j-2.41]]
    path.extend([V((4.1,-1.6,4.2)),V((2.31,-3.6,3.2)),V((0,-4.1,2.3))])
    s.pipe(path,[min(.14+.104*i,1.37) for i in range(len(path))],'387680',11)
    for i,q in enumerate(path[1:-3]):
        spike(q+Z*min(.09*(i+1),1.06),.53+.038*i,.3,blue,ice,Y*.51)
        if i%3==1:oval(q+Z*.46+(q.xy.to_3d()).normalized()*.918,.22,aqua)
    p=V((-.5,-4.35,2.36))
    oval(p,(2.21,1.93,1.77),'4fa3ad',14)
    oval(p-Y*1.42-Z*.49,(1.69,1.19,.93),'8aced0')
    oval(p-Y*1.4-Z*1.12,(1.49,.99,.48),ivory)
    for h in [-1,1]:
        u=X*h
        q=p+u*1.19-Y*1.28
        s.pipe([q-u*.49+Z*.18,q+Y*.05,q+u*.43+Y*.28+Z*.19],[.075,.11,.05],ink,6)
        s.pipe([q-u*.49+Z*.26,q+Z*.57,q+u*1.17+Y*.68+Z*.83],[.19,.38,.05],navy,6)
        s.pipe([p+u*1.29+Z*.97,p+u*2.17+Y*.38+Z*1.91,p+u*2.42+Y+Z*3.63,p+u*2.04+Y+Z*4.35],[.69,.46,.21,.04],ivory,8)
        oval(p-Y*2.43-Z*.19+u*.61,(.17,.14,.105),ink)
        twig(p-Y*2.-Z*.68+u*1.24,p-Y*2.04-Z*1.56+u*1.17,.22,milk,.021)
        for i in range(3):
            q=p+u*(2.8+i*.56)+Y*.74-Z*1.47
            oval(q,(.41,.72,.51),'7eaaca');twig(q-Y*.41,q-Y*1.05-Z*.2,.24,ivory,.02)
    s.gem(p-Y*1.59+Z*.96,.58,-Y,teal)
def spike(p,h,r,c,d,lean=O):
    s.loft([(p,r,r,.73),(p+lean*.65+Z*h*.65,r*.84,r*.84,.99),(p+lean*.81+Z*h*.86,r*.66,r*.66,1.1),(p+lean+Z*h,.023,.023,1.2)],[c,c,d,d],6,smooth=False)
def resin():
    # Matriarch of the hornet caravans, her saddle carries a honey pavilion.
    s.loft([(V((x,0,z)),w,w*1.04) for x,z,w in [(-6.4,-.5,.02),(-5.5,0,.68),(-4.25,.19,1.68),(-3.4,.16,2.08),(-2.45,.1,2.27),(-1.44,0,2.32),(-.52,0,2.01),(.15,0,1.46)]],[ink,ink,'d67812',leather,'e79e26',leather,'e9a123',leather],14,X)
    oval(X*1.26,(2.6,2.34,2.56),'dc7d18',13)
    oval(X*3.44-Z*.25,(1.84,1.99,1.84),leather,14)
    for h in (-1,1):
        u=Y*h
        q=X*4.21+u*1.32
        oval(q,(1.,.87,1.24),ink,11)
        oval(q+u*.54+X*.36,(.48,.4,.73),green)
        oval(q+u*.76+X*.53+Z*.34,.21,pearl)
        s.pipe([X*3.86+Z+u*.68,X*4.6+Z*2.65+u*1.31,X*6.29+Z*2.41+u*1.91],[.15,.109,.067],bronze)
        oval(X*6.29+Z*2.41+u*1.91,.27,sun)
        for j in range(3):
            p=X*(1.88-j*1.41)+u*1.42-Z*.77
            s.pipe([p,p+u*1.11-Z*.78,p+u*1.12-X*.5-Z*2.32,p+u*1.05+X*.15-Z*2.46],[.26,.29,.144,.05],leather,7)
            lantern(p+u*1.22-Z*1.14,.57)
        for j in range(2):
            p=X*(.64-j)+Z*.98+u*1.32
            d=(u*4.7-X*(1.8+3*j)+Z*(5.8-2.9*j)).normalized()
            s.loft([(p+d*l,w,w*.11) for l,w in [(0,.12),(2,.94),(5,1.71),(7,1.46),(7.85,.62),(8,.15)]],[brass,'fff2bd','ffdd77','fff2bd',gold,brass],10,d,ref=X)
            twig(p,p+d*7.75,.095,brass,.03)
    house(-X*2.13+Z*2.11,1.03,green,sand)
    for j in range(6):oval(X*1.59+Y*(j-2.5)*.73+Z*2.03,.59,'f9ac23')
def spore():
    island(5.6,'5e59bb','332356')
    for j,(x,y,h,r) in enumerate([(0,1.8,8.,4.39),(-4,0,5.3,3.),(3.83,.28,4.62,3.3),(-1,-2.9,2.7,1.94)]):
        q=V((x,y,0))
        s.pipe([q,q+X*.36+Z*h*.46,q+Z*h],[r*.46,r*.26,r*.47],'8c82ca')
        house(q-Y*(r*.26)+Z*h*.28,r*.46,'853a75','685696',aqua)
        p=q+Z*h
        profile(p,[(-.84,r*.43,.72),(-.54,r*.91,1.),(0,r,1.),(.43,r*.96,1.),(r*.43,r*.72,1.),(.71*r,r*.26,1.),(.73*r,r*.05,1.1)],['544593',aqua,'51ddeb','5840a5','833bb1','d451bd','fc8bac'],17,soft=True)
        for i in range(15):
            u=radial(i,15)
            oval(p+u*r*.726+Z*r*.405,(.217,.2,.24),orchid if i%2 else ice)
            if i%3==0:
                a=p+u*r*.883-Z*.34;b=a-Z*rand(1.1,3.6)
                twig(a,b,.038,aqua);oval(b,(.18,.18,.4),aqua)
    for i in range(16):
        u=radial(i,16)
        p=u*4.78
        s.pipe([p,p+u-Z*2.9,p+u*.35-Z*rand(4.26,7.91)],[.35,.13,.024],teal if i%3==0 else '61319f',5)
def cinder():
    # Suspended basalt caldera and furnace chains.
    for j in range(22):
        u=radial(j,22);p=u*4.97
        h=rand(2.7,6.8) if p.y>0 else rand(1.1,3.1)
        w=rand(.75,1.48)
        profile(p,[(-rand(3.,7.),w*.37,.68),(-1.,w,1.),(h-.35,w,.94),(h-.16,w,1),(h,w*.83,.88)],['342032','4d3242','5c4850',hot,'281c36'],6)
        if j%4==1:
            s.pipe([p+Z*h,p+u*1.15+Z*(h-.21),p+u*1.23-Z*3.,p+u*1.53-Z*7.],[.47,.37,.22,.026],hot,6)
    profile(O,[(-6.,.38,.8),(-1,5.,1.),(2.6,5.19,1.),(3.1,3.,1.)],[ink,'492f43',hot,core],14)
    for j in range(23):
        q=radial(j,23)*rand(2.,5.)+Z*rand(3.81,11.1)
        rock(q,rand(.16,.61),rand(.6,1.36),'492f43');oval(q,.18,hot)
    bezel(Z*8,Y,3.,.48,gold)
    s.gem(Z*8,1.93,-Y,hot)
    for i in (-1,1):tassels(X*i*4.8+Z*2,X*i*1.93+Z*8,6,hot,1.63)

def frost():
    # Split-tail glacier phoenix, wing plates radiating from two icy wrists.
    s.orb(O,(1.48,3.36,1.41),'2f65a3',15,8)
    s.orb(-Y*.89-Z*.43,(1.38,2.51,1.21),'a2edff')
    s.pipe([-Y*1.27,-Y*2.48+Z*.31,-Y*3.55+Z*1.61,-Y*4.23+Z*1.78],[1.34,1.11,.79,.84],blue)
    oval(-Y*4.55+Z*1.78,(1.,1.28,1.04),'7addee')
    s.pipe([-Y*5.+Z*1.79,-Y*5.81+Z*1.92,-Y*6.68+Z*1.39],[.71,.59,.02],gold,7)
    for h in [-1,1]:
        u=X*h
        s.gem(u*.67-Y*5.06+Z*1.96,.29,u*.74-Y*.67,teal,indigo)
        spike(u*.56-Y*4.36+Z*2.27,1.31,.36,blue,ice,u*1.29+Y*2)
        wrist=u*5.67-Y*.86+Z*2.21
        s.pipe([u*.7,wrist*.61,wrist,u*9.9+Y*2.1+Z*3.62],[1.17,.83,.67,.11],'4277ad')
        for j in range(12):
            f=j/11
            a=wrist.lerp(u*1.,f)
            b=a+u*(6.84-6.1*f)+Y*(2.2+4.31*f)+Z*(3.6-5.12*f)
            d=(b-a).normalized()
            s.loft([(a,.53,.22),(a.lerp(b,.42),.81,.34),(a.lerp(b,.78),.51,.21),(b,.034,.032)],[indigo,'427fae','8eeaff',ice],6,d,ref=Y if j<6 else X,smooth=False)
            spike(a,.4,.32,'5283d1',aqua,Y*1.92)
        for j in range(3):
            s.pipe([Y*2.,u*.55+Y*4.-Z*.36,u*(1.9+j)+Y*7.-Z*1.32,u*(3.9+j)+Y*(9+j*1.2)-Z*.12],[.68,.56,.32,.04],[teal,blue,ice][j])
        lantern(u*1.22+Y*1.1-Z*1.53,.68,aqua)
def bloom():
    island(6.3,green,'6f7075')
    p=Y*1.
    for j in range(9):
        u=radial(j,9);q=p+u*4.27
        h=7. if j in (1,2,3,4,5,6,7,8) else 1.56
        profile(q,[(0,.82,.78),(.57,.81,1),(.78,.57,.99),(1,.51,1),(h-.53,.44,1),(h-.31,.76,1),(h,.81,1)],[stone,ivory,brass,chalk,'e5d2b4',gold,chalk],9)
        if j in (0,8):continue
        a=q+Z*h;b=p+radial(j+1,9)*4.27+Z*h
        s.block((a+b)*.5,((a-b).length+1,1.41,.78),ivory,.14,spin=(j+.5)*TAU/9)
        for i in range(7):
            k=a.lerp(b,i/6.)
            oval(k+Z*.48,(.61,.78,.48),leaf if i%2 else green)
            if i%2==0:
                a1=k+u*.78
                for m in range(6):
                    a1+=Z*rand(-.59,-.26)
                    oval(a1,.31,['e55083','f39ab1',spruce][(i+m)%3])
    for j in range(12):
        q=radial(j,12)*5.58
        if q.y>=-1:tree(q,rand(4.,10.),pine)
        for k in range(8):
            a=q+radial(k,8)*.71
            oval(a+Z*.41,.59,spruce if k%3 else leaf)
            oval(a+Z*.86,.31,['ff6683','ffd3bb','e54e86'][k%3])
    bezel(p+Z*4.2,Y,2.69,.27,gold,24)
    for j in range(9):
        u=radial(j,9)
        s.loft([(p+Z*2,.19,.19),(p+u+Z*3.38,.81,.42),(p+u*1.72+Z*5.1,.045,.045)],['c93f67','fc688d','ffd9c4'],6,ref=Z.cross(u),smooth=False)
    oval(p+Z*4.6,.76,sun)
def signal():
    # A hovering compass. The gameplay interaction lives at its ground projection.
    bezel(O,Y,.58,.064,brass,12);bezel(O,Y,.505,.018,pearl,12)
    for i in range(4):
        d=X*cos(i*pi/2)+Z*sin(i*pi/2)
        s.pipe([d*.49,d*.581,d*.76],[.056,.098,.004],gold,4,smooth=False)
    s.gem(O,.349,-Y,sun)
    s.gem(O,.349,Y,sun)
    for j in range(3):
        q=X*(j-1)*.23-Z*.9
        twig(q+Z*.41,q,.015,bronze)
        oval(q-Z*(.16 if j==1 else 0),(.044,.044,.126),teal)
def bee():
    s.orb(O,(.17,.32,.175),'f6a937')
    for j in [-1,1]:
        s.orb(Y*j*.105,(.173,.065,.173),leather)
        s.orb(X*j*.232+Z*.21,(.27,.14,.045),ivory,8,4)
        s.orb(X*j*.092-Y*.25+Z*.043,.055,ink)
def swallow():
    s.orb(O,(.18,.52,.154),ink,8,4)
    for h in (-1,1):
        s.pipe([X*.08*h,X*.61*h-Y*.05+Z*.19,X*1.32*h+Y*.29+Z*.14],[.19,.16,.016],indigo,5)
        twig(Y*.24,Y*.93+X*.32*h,.128,ink,.018)
    twig(-Y*.37,-Y*.72,.082,brass,.01)

def build(key,fn):
    global s,rand
    rigkit.reset()
    s=Sculpt();rand=s.rng.uniform
    fn()
    obj=s.mesh('Voyage_'+key,ao=.34)
    # Regenerate the compact single-surface exports directly from this file.
    rigkit.export([obj],'kiln_sky_'+key)

if __name__=='__main__':
    args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
    for key in 'march elder iron gear storm rime resin spore cinder frost bloom signal bee swallow'.split():
        if not args or key in args: build(key,globals()[key])
