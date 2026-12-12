"""Fort 38 wild companions of the five monuments. Run Blender -b -P .../realm_groves.py."""
import os,sys
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import realms as r
import grove
from sculpt import *
from realms import (blade,crystal,rod,drop,origin_angle,body,direction,ring,pebble,blossom,
    O,maple,lava,magma,basalt,plumrock,blue,indigo,violet,velvet,orchid,silver,glacier,navy,
    jade,moss,lilypad,rose,blush,marble)

def spray(p,w,h,dyes,n=7):
    # Split tips, a cool underplane and a sunlit mantle. Handfuls of leaves
    # extend past the crown edge to break up the silhouette at eye level.
    phase=rand(0.,TAU)
    prev=False
    for i,(size,z) in enumerate([(.51,-.64),(.99,-.29),(.94,.083),(.55,.72)]):
        row=[]
        for j in range(n):
            a=phase+TAU*j/n+z*.15
            pos=p+direction(a)*w*rand(.81,1.19)*size+Z*h*(z+rand(-.24,.27))
            row.append(s.pt(pos,dyes[i],rand(.89,1.13)))
        if prev:s.link(prev,row,i==1)
        else:s.face(row[::-1])
        prev=row
    s.face(prev)
    for j in range(n):
        u=direction(phase+TAU*j/n)
        a=p+u*w*.72+Z*h*rand(-.19,.29)
        b=a+u*w*rand(.34,.51)+Z*h*rand(-.49,.28)
        t=Z.cross(u)*w
        for k in [-1,1]:
            s.face([s.pt(a-t*.19,dyes[1]),s.pt(a+t*.19,dyes[2]),s.pt(b+t*.18*k,dyes[3])])
        s.face([s.pt(a-t*.08,dyes[2]),s.pt(a+t*.12+Z*h*.23,dyes[3]),s.pt(b+Z*h*.11,dyes[3])])

def resin(s):
    # Widely spreading warm autumn oak. The stem stays inside the axe collider.
    s.pipe([Z*-.46,Z*.16,Z*2.31+X*.1,Z*4.38-X*.34,Z*6.14+X*.37,Z*7.88-X*.13],
        [.54,.489,.35,.31,.258,.079],['432130','75342a','803324','723020','5c2528','75352a'],8,smooth=False)
    for i in range(6):
        d,t=origin_angle(i,6)
        s.pipe([d*.89-Z*.13,d*.45+Z*.26,d*.23+Z*1.84],[.052,.195,.098],['74362a','9c4e26','4e2229'],4,smooth=False)
    for i in range(8):
        d=direction(i*2.4+.38);t=Z.cross(d)
        k=i/7
        reach=(2.24-1.42*k)*rand(.76,1.18)
        start=Z*(2.49+3.54*k)-X*.33*sin(k*5)
        arm=start+d*reach*.52+Z*rand(.59,1.14)+t*.12
        end=d*reach+Z*(4.34+4.11*k)+t*rand(-.19,.37)
        s.pipe([start,arm,arm+d*.57+Z*.41,end],[.238,.182,.101,.042],maple,5,smooth=False)
        dyes=[['*882434','*c74615','*f9791c','*ffb11f'],
              ['*9c3c17','*cb5d0d','*fc911c','*ffcf3b'],
              ['*ad4e1b','*d67415','*ffaa29','*ffdd60']][min(2,i//3)]
        spray(end,rand(1.57,2.19),rand(.96,1.76),dyes,7)
    for i in range(2):
        d=direction(i*2.4+1.43)
        spray(Z*(5.14+i*.91)+d*1.07,1.42,.99,['*791f1c','*c13c10','*f0780d','*ffa024'],5)

def cap(p,r,n,c,accent,sag):
    prev=None
    for k,(w,z,color) in enumerate([(.14,-.14,velvet),(.77,-.161,accent),(1.,-.031,accent),
                                 (.96,.12,c[0]),(.68,.43,c[1]),(.23,.59,c[2])]):
        row=[]
        for j in range(n):
            u=TAU*j/n
            row.append(s.pt(p+direction(u)*r*w+Z*r*(z+(sag*cos(u)+.05*sin(3*u))*w),color,.92+.13*(j%2)))
        if prev:s.link(prev,row,k>3)
        prev=row
    s.face(prev)
    for j in range(0,n,2):
        a=TAU*j/n
        d=direction(a)
        edge=p+d*r*.86+Z*r*(sag*cos(a)+.05*sin(3*a)-.093)
        blade(p-Z*.14*r,mix(p,edge,.53)-Z*.253*r,edge,Z.cross(d)*r*.082,'8a92ee',.64)
        if n>10:
            q=p+d*r*.719+Z*r*(.386+(sag*cos(a)+.05*sin(3*a))*.71)
            rod(q-Z*r*.126,q+(Z*.053+d*.06)*r,.089*r,.064*r,'!b6eeff' if j%4 else '!66e8ff',5)
            if j%4==0:
                tip=edge-Z*rand(1.27,2.37)
                rod(edge,tip,.031,.016,velvet,3)
                drop(tip,Z,.144,teal,4)

def spore(s):
    s.pipe([Z*-.31,Z*.23,Z*2.18-X*.081,Z*3.9+X*.32,Z*5.2+X*.71,Z*6.61+X*.38,Z*7.17],
           [.6,.55,.36,.42,.4,.57,.78],[velvet,'5b3eb5','5f9aca','4184b7','759cda','7cdfe8',blue],8)
    for i in range(5):
        d,t=origin_angle(i,5)
        s.pipe([d*.69-Z*.16,d*.49+Z*.47,d*.36-X*.081+Z*1.81],[.058,.091,.025],jade if i%2 else blue,4)
    cap(Z*7.16,3.356,16,['1a659d','16b5ba','a3ece7'],'!26ecfc',.121)
    for j in range(4):
        d=direction(j*2.42)
        base=Z*(2.02+j*.57)+X*.17*j
        top=base+d*(1.40+.23*j)+Z*1.47
        s.pipe([base,mix(base,top,.82)-Z*.46,top],[.235,.16,.23],['57419e','8f88e3',blue],5)
        cap(top,rand(.91,1.57),8,['3e39a7','9348d2','db88de'],orchid if j%2 else blue,-.14)

def cinder(s):
    # Blackened caldera brim and a lava well overflowing down to the ground.
    body(O,[(-.51,2.37,.75),(.28,2.34,.69),(.73,1.91,.91),(1.61,1.66,.83),
         (2.12,1.41,.93),(2.37,1.23,1.07)],[basalt,plumrock,basalt,'5f273c',lava,magma],11)
    body(Z*2.32,[(0,1.12,.72),(.35,.74,.96),(.42,.41,1.)],[lava,magma,core],8)
    for i in range(7):
        d,t=origin_angle(i,7)
        h=[3.28,1.63,4.57,7.31,5.84,8.6,3.19][i]
        p=d*1.63-Z*.68
        tip=Z*1.05+d*.43
        # Staggered organ pipes, splitting along planes of cooled magma.
        size=rand(.65,.88)
        for j in range(3):
            a=p+tip*(j/3)+Z*h*j/3
            b=p+tip*((j+1)/3)+Z*h*(j+1)/3
            s.loft([(a,size*.79,size*.79,.68),(a+Z*.097,size,size,1.12),
                (b-Z*.08,size*.91,size*.91,1.),(b,size*.79,size*.79,.94)],
                [lava,basalt,'48334a','633b46' if i%2 else basalt],6,smooth=False)
        a=p+d*size*.88
        s.pipe([a,a+d*.21+Z*.92,a+d*.31+t*.11+Z*h*.48,
             b+d*size*.94+t*.02-Z*.31,b+d*.55],[.064,.085,.089,.079,.056],lava,4,smooth=False)
        if h>3.5:
            s.pipe([a+d*.32+t*.13+Z*h*.51,a+d*.16+t*.39+Z*h*.59,
                    a+t*.53+Z*h*.72],[.083,.057,.013],magma,4,smooth=False)
        rod(b,b+Z*.071,size*.65,size*.54,lava if i%3 else '8b493e',6)
        seam=d*1.16+t*.6+Z*2.131
        tail=d*2.65+t*rand(.24,.58)
        s.pipe([seam,d*1.69+t*.55+Z*1.41,d*2.17+t*.62+Z*.73,tail+Z*.21,tail+d*.26-Z*.054],
               [.27,.183,.12,.094,.031],lava if i%2 else magma,4)
    for i in range(8):
        d,t=origin_angle(i,8)
        p=d*2.43-Z*.24
        crystal(p,rand(.9,2.12),.36,Z+d*.23,[basalt,plumrock,'845045'],5)
        pebble(d*2.71,.297,plumrock,5)

def frost(s):
    # Sheets of blue ice and a hat of bright fresh snow behind cut quartz.
    body(O,[(-.71,2.26,.86),(.21,2.31,.61),(1.16,1.91,.88),(1.31,1.61,1.14)],
        [navy,glacier,'5886be','c7efff'],9)
    crystal(Y*.46-Z*.25,9.15,1.16,Z+X*.135,[navy,'4c9edf','!a3eaff'],6)
    for i in range(9):
        d,t=origin_angle(i,9)
        h=[4.14,6.81,3.56,5.21,7.14,4.8,5.48,6.16,3.31][i]
        n=Z+d*rand(.067,.21)+t*.083
        pos=d*1.22-Z*.24
        crystal(pos,h,.81,n,[navy,'48b6dc','dbfeff'] if i%2 else ['225eac','47abdc',sky],6,i*.81)
        b=d*1.66+t*.24
        e=b+d*.89+Z*rand(1.63,3.18)
        s.loft([(b,.62,.62,.75),(mix(b,e,.82),.49,.49,.89),(mix(b,e,.9),.51,.51,1.06),
                (e,.39,.39,1.03)],[navy,glacier,'e1f6ff','bce4ef'],5,smooth=False)
        crystal(d*2.09-t*.28-.15*Z,rand(1.1,2.5),rand(.19,.37),d*.21+Z,
            [glacier,'71e7fc',sky],5)
        # Luminous fissure along one exposed face of the spire.
        a=pos+n*h*.32+d*.683
        b=pos+n*h*.63+d*.648
        mid=mix(a,b,.56)+t*.28
        s.pipe([a,mid,b],[.034,.091,.017],blue,3)
        s.pipe([mid,mid+t*.21+Z*.24-d*.14,mid+t*.48+Z*.39-d*.47],[.042,.039,.013],sky,3)
    for j in range(7):
        d,t=origin_angle(j,7)
        pebble(d*2.46,.539,'b7daf5' if j%2==0 else '72a2c9',5)

def bloom(s):
    # Broken arcade around an intact 3.1m by 4m passage through the middle.
    for sign in [-1,1]:
        p=X*sign*2
        body(p,[(-.61,.53,.62),(.33,.53,.86),(.53,.48,.92),(.64,.42,1.),(3.53,.37,.86),
            (3.68,.46,.88),(3.86,.518,1.),(4.21,.498,.98)],
            ['81857a',marble,'b79d66',marble,ivory,brass,'c6ba91',marble],8,pi/8)
        for i in range(6):
            d,t=origin_angle(i,6)
            rod(p+d*.376+Z*.59,p+d*.35+Z*3.64,.069,.066,marble,4)
        for h in [.66,3.42]:
            ring(p+Z*h,Z,.44,.066,brass,8)
    # Continuous lintel beneath the broken arch, with an exposed line of glyphs.
    s.block(Z*4.27,(5.11,.97,.451),marble,.069)
    s.block(Z*4.533,(5.24,1.03,.143),brass,.042)
    for side in [-1,1]:
        s.gem(Y*.53*side+Z*4.32,.349,side*Y,orchid,gold)
        for sign in [-1,1]:
            s.block(Y*.498*side+X*sign*1.18+Z*4.29,(1.41,.081,.091),gold,.016)
    for i in [0,1,2,3,7,8]:
        a=pi*(i+.5)/9
        p=Z*4.32+(X*cos(a)+Z*sin(a))*1.97
        s.block(p,(.43,.89,.665),marble,.048,lean=-a)
    # An old, twisted cherry tree draped over the ruin.
    s.pipe([X*2.38-Z*.28,X*2.5-Y*.4+Z*1.4,X*2.36-Y*.39+Z*2.89,X*2.71+Z*4.5,
        X*2.35+Z*5.87,X*1.19+Z*6.59],[.297,.245,.27,.256,.167,.116],'542830',6,smooth=False)
    for i in range(7):
        u=direction(i*2.4)
        a=X*2.46+Z*4.86
        h=5.11+rand(.11,2.3)
        p=V((rand(-1.56,2.12),u.y*.91,h)) if i<5 else (X*2.36+u*.46+Z*h)
        s.pipe([a,mix(a,p,.51)+Z*.42,p],[.17,.124,.046],'5e3238',5,smooth=False)
        spray(p,rand(.781,1.26),rand(.48,.96),['a92357','d73765','ef6196','ff94a8'],6)
    for i in range(4):
        sign=1 if i%2 else -1
        d=Y if i<2 else -Y
        a=X*2.21*sign+Z*4.49+d*.51
        for j in range(8):
            p=a-Z*.396*j+X*sin(.91*j)*.173
            b=p-Z*.37+X*(.27 if j%2 else -.27)
            blade(p,mix(p,b,.5)+d*.17,b,d*.144+X*.161,[jade,lilypad,moss][j%3])
            if j==3 or j==6:blossom(p+d*.118,.238,d,blush,core,5)
            rod(p,p-Z*.419+X*(sin(.91*(j+1))-sin(.91*j))*.173,.054,.041,'30613c',3)

class CapMesh(Sculpt):
    # The mushroom shares the forestry clips but needs an emissive finish.
    def mesh(self,name,arm=None,ao=.14):
        return super().mesh('Crown_spore_grove',arm,.147)

def export(family,fn):
    global s,rand
    rigkit.reset()
    s=CapMesh() if family=='spore' else Sculpt()
    r.s=s
    rand=r.rand=s.rng.uniform
    fn(s)
    key=family+'_grove'
    radius=max(v.xy.length for v in s.v)
    h=max(v.z for v in s.v)
    print(key,'height %.2f radius %.2f'%(h,radius),flush=True)
    if family in ('spore','resin'):
        grove.animate(key,s)
    else:
        publish('kiln_'+key,[s.mesh('Crown_'+key,ao=.26)])

if __name__=='__main__':
    args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
    for fn in [resin,spore,cinder,frost,bloom]:
        if not args or fn.__name__ in args:export(fn.__name__,fn)
