"""Fort 38. Four working landmarks and four ground plants of the early March.
Run Blender in background mode with --factory-startup -P art_source/kiln/wilds.py.
Dimensions in metres. Surface UV selects the existing Kiln paint materials.
"""
import os, sys
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from sculpt import *

ZERO=V((0,0,0))
dusk='32314a';basalt='4a485d';navy='19394b';honey='!ffbf46';lava='!ff5d19'
storm='!73efff';frost='!a9ffff';rune='!67ffc1';steelblue='*37677a'
def ray(a):
    return X*cos(a)+Y*sin(a)

def band(s,p,w,h,col,end=None,n=12,axis=Z):
    v=w if end is None else end
    s.loft([(p,w*.91,w*.91,.78),(p+axis*h*.18,w,w,.95),
            (p+axis*h*.87,v,v,1.08),(p+axis*h,v*.94,v*.94,1.14)],
            col,n,axis,angle=pi/n,smooth=False)

def hoop(s,p,r,q,col,n=48,axis=Y):
    u=X if abs(axis.x)<.95 else Y
    u=axis.cross(u).cross(axis).normalized()
    v=axis.cross(u).normalized()
    r1,r2=q if isinstance(q,tuple) else (q,q)
    previous=[]
    for j in range(n+1):
        d=u*cos(j*TAU/n)+v*sin(j*TAU/n)
        ring=[s.pt(p+d*(r+r1*cos(t*pi/3))+axis*r2*sin(t*pi/3),col,.82+.27*cos(t*pi/3)) for t in range(6)]
        if previous:s.link(previous,ring,False)
        previous=ring

def crystal(s,p,r,h,colors,tilt=ZERO,n=6):
    path=[(p-Z*r*.4,r*.4,.6),(p+tilt*.2+Z*h*.15,r,.68),
          (p+tilt*.81+Z*h*.77,r*.87,1.),(p+tilt+Z*h,r*.04,1.2)]
    s.loft([(q,w,w,k) for q,w,k in path],colors,n,smooth=False)

def gear(s,r,col,teeth):
    hoop(s,ZERO,r,(r*.11,.19),col,teeth*3)
    hoop(s,-Y*.16,r*.96,.047,gold,teeth*3)
    for i in range(teeth):
        a=TAU*i/teeth;v=V((cos(a),0,sin(a)))
        s.block(v*r*1.117,(r*.216,.29,pi*r/teeth),col,.035,lean=-a)
        if i%3==0:
            s.block(v*r*.53,(r*.87,.265,r*.108),iron,.037,lean=-a)
            s.block(v*r*.53-Y*.143,(r*.78,.052,r*.031),brass,.012,lean=-a)
            s.rod(v*r-Y*.18,v*r-Y*.23,.062,ivory,6)
    band(s,-Y*.38,r*.239,.67,bronze,n=12,axis=Y)
    s.gem(-Y*.39,r*.233,-Y,honey)
def save_obj(s,name,offset=ZERO,ao=.29):
    ob=s.mesh(name,ao=ao)
    ob.location=offset
    return ob

def forge():
    rigkit.reset()
    s=Sculpt()
    # A tiered smelting hall with flanking draft stacks and an open central throat.
    for side in [-1,1]:
        p=X*side*5.4+Y*.65
        for z,w,h,c,end in [(-3,2.35,5,basalt,2.1),(1,2.33,1.0,bronze,2.27),(2,1.99,5.5,'80392d',1.66),(7.48,1.85,.7,iron,1.88),(8.15,1.78,2.4,'763733',1.43),(10.55,1.62,.4,bronze,1.62),(10.94,1.45,2.7,iron,1.22),(13.52,1.59,.54,brass,1.65),(14.05,1.32,.7,dusk,1.1),(14.71,1.15,.31,lava,1.18)]:
            band(s,p+Z*z,w,h,c,end,10)
        for j in range(4):
            band(s,p+Z*(2.6+j*1.26),2.09-j*.079,.23,iron,n=10)
        for j in range(10):
            a=(j+.5)*TAU/10
            v=ray(a)
            s.block(p+v*1.52+Z*9.4,(.29,.45,2.05),iron,.035,a)
            s.block(p+v*1.588+Z*9.4,(.3,.19,1.68),lava,.02,a)
            s.block(p+v*1.21+Z*14.58,(.38,.37,1.51),iron,.025,a)
        s.block(p-Y*1.91+Z*4.84,(2.39,.66,3.83),dusk,.08)
        for j in range(4):
            s.block(p-Y*2.26+Z*4.83+X*(j-1.5)*.527,(.271,.091,2.98),honey,.035)
        for z in [3.4,5.73]:
            s.block(p-Y*2.36+Z*z,(2.24,.22,.24),iron,.02)
        s.pipe([p+Z*11.53,p-X*side*1.81+Z*11.53,p-X*side*2.71+Z*12.33,
                p-X*side*2.78+Z*14.2],.489,bronze,10)
    s.block((0,1,5.99),(8.63,3.69,13.9),dusk,.27)
    for i in range(7):
        s.block((0,0,10.9+i*.52),(10.1-1.12*i,4.24-.37*i,.72),navy if i%2==0 else steelblue,.07)
        s.block((0,-.01,11.+i*.52),(10.29-1.12*i,4.28-.37*i,.106),brass,.02)
    for i in range(-3,4):
        s.block((i*1.12,-.97,5.1),(.89,.41,9.11),'5c413b',.03)
    s.block((0,-1.31,5.12),(6.3,.83,5.06),ink,.16)
    for j in range(-4,5):
        h=4.2-abs(j)*.32
        s.block((j*.622,-1.781,2.76+h/2),(.487,.169,h),honey if abs(j)<2 else lava,.049)
    for sign in [-1,1]:
        for j in range(4):
            s.block((sign*3.35,-1.824,.33+j*1.58),(1.246,1.09,1.48),basalt,.06)
        for j in range(4):
            a=(j+.5)*pi/8
            s.block((sign*3.345*cos(a),-1.82,5.68+2.17*sin(a)),(1.217,1.1,1.05),bronze,.06,lean=-sign*a)
        s.block((sign*4.07,-1.166,7.48),(.5,.88,8.11),iron,.08)
        s.block((sign*4.07,-1.663,7.48),(.125,.146,7.82),brass,.016)
        s.pipe([X*sign*2.5+Y*(-1.41)+Z*6.5,X*sign*2.5-Y*2.7+Z*6.2,X*sign*2.5-Y*2.8+Z*1.66],
               (.22,.28,.24),lava,8)
    s.block((0,-1.71,9.02),(10.3,1,.42),bronze,.06)
    s.block((0,-1.706,9.267),(10,.865,.111),gold,.02)
    s.gem((0,-1.43,13.6),1.1,-Y,lava,brass)
    parts=[save_obj(s,'Crown_Ironworks')]
    for i,(x,z,r,count) in enumerate([(0,9.28,2.18,24),(-3.49,9.29,1.03,12),(3.49,9.29,1.03,12)]):
        g=Sculpt()
        gear(g,r,brass if i==0 else bronze,count)
        parts.append(save_obj(g,'Gear%d'%i,V((x,-2.64,z)),.109))
    publish('kiln_wild_forge',parts)

def fruit(s,p,w):
    s.loft([(p+Z*t*w,w*r,w*r,g) for t,r,g in [(-1.61,.14,.62),(-.61,.788,.93),(.075,1.,1.2),(.72,.758,1.1),(1.13,.25,.9)]],
           ['!fe8562',honey,'!ffefac',honey,'!f69a2a'],7,smooth=False)
    for t in [-1.18,.57]:
        band(s,p+Z*w*t,w*(.58 if t<0 else .91),.164*w,brass,n=7)
    s.pipe([p-Z*w*1.51,p-Z*w*1.97,p-Z*w*2.46+X*.05],[w*.083,w*.165,.012],'a5334d',6)

def petal(s,p,d,u,r,col):
    tip=p+d*r
    mid=mix(p,tip,.56)
    a,b,c,e,f=[s.pt(q,col,g) for q,g in [(p,.53),(mid+u*r*.31,.91),(tip,1.22),(mid-u*r*.31,.97),(mid+Z*.13*r,1.)]]
    for face in [(a,b,f),(b,c,f),(c,e,f),(e,a,f)]:s.face(face)

def elder():
    rigkit.reset()
    wood=Sculpt()
    leaves=Sculpt()
    rng=wood.rng
    rand=rng.uniform
    bark='734438'
    # Twin boles knit into a vaulted arch behind the cache. The canopy blooms in tiers.
    for side in [-1,1]:
        home=X*side*4.35+Y*2.11
        for i in range(8):
            v=ray(i*TAU/8)
            wood.pipe([home+Z*3.94,home+v*1.2+Z*1.24,home+v*2.314+Z*.21,home+v*3.14-Z*.32],
                      [.15,.619,.472,.17],tint(bark,rand(.54,1.05)),7,smooth=False)
        path=[home-Z*.46,home+Z*.65,home+X*side*.71+Z*2.81,home+X*side*.45+Z*4.28,Y*2.4+X*side*3.76+Z*6.45,
              Y*2.1+X*side*1.32+Z*8.74,Y*1.88-X*side*.61+Z*9.21,Y*2.4-X*side*2.39+Z*11.07,Y*2.2-X*side*2.86+Z*15.71]
        radii=[1.925,1.42,1.229,1.192,1.232,1.17,.937,.794,.175]
        wood.pipe(path,radii,bark,13,smooth=False)
        for i in range(9):
            wood.pipe([q+ray(i*TAU/9+j*.36)*r*.963 for j,(q,r) in enumerate(zip(path,radii))],
                      [.28,.29,.19,.16,.11,.21,.15,.117,.01],rng.choice(['492c30','673c2f','92573b','ac6a3c']),6,smooth=False)
        for t,w in [(1.28,1.61),(1.49,1.59),(1.77,1.54)]:
            hoop(wood,home+X*side*.26+Z*t,w,.057,brass,16,Z)
        for i in range(7):
            a=i*2.399+side*1.2
            v=ray(a);u=Z.cross(v)
            p=path[3] if i<3 else path[7]
            reach=rand(3.75,7.97)
            q=p+v*reach+Z*rand(3.,6.)
            elbow=mix(p,q,.42)+u*rand(-1.04,1.24)-Z*.96
            wood.pipe([p,mix(p,elbow,.5)+Z*.38,elbow,mix(elbow,q,.76)-Z*.79,q],[.74,.525,.47,.194,.01],bark,8,smooth=False)
            for k in [0,-1,1]:
                center=q+u*k*rand(1.2,2.4)+v*rand(-.5,.5)-Z*abs(k)*rand(.63,1.48)
                if k:wood.pipe([elbow,mix(elbow,center,.53)-Z*.83,center],[.26,.21,.021],bark,7,smooth=False)
                r=rand(2.02,3.19)*(.715 if k else 1.)
                palette=(['11463f','147554','36935b','72be60','d1ec83'] if (i+k)%4 else
                         ['235040','197958','40af6e','79d581','e1ff85'])
                prev=[]
                angle=rand(0,1)
                for l,(z,wd) in enumerate([(-.51,.07),(-.26,.82),(.04,1.0),(.37,.73),(.57,.1)]):
                    row=[]
                    for j in range(11):
                        d=ray(j*TAU/11+angle+l*.093)
                        row.append(leaves.pt(center+d*r*wd*rand(.84,1.16)+Z*r*(z+rand(-.148,.139)),'*'+palette[l],rand(.82,1.11)))
                    if prev:leaves.link(prev,row,False)
                    prev=row
                leaves.face(prev)
                for j in range(17):
                    d=ray(j*2.4+angle)
                    petal(leaves,center+d*r*.68+Z*rand(-.41,.51),d-Z*rand(.11,.96),Z.cross(d),rand(.61,1.27),'*'+rng.choice(palette[2:]))
                for j in range(4):
                    v2=ray(2.4*j+angle+2)
                    p0=center+v2*r*.688
                    reach=rand(1.05,3.36)
                    p1=p0-Z*reach+v2*.35
                    leaves.pipe([p0,mix(p0,p1,.18),mix(p0,p1,.45),mix(p0,p1,.75),p1],[.15,.38,.34,.22,.018],
                                ['*6f3669','*bd597f','*e480a2','*ffadc2','*ffe7d7'],6,smooth=False)
            if i%2==0 or i<3:
                end=mix(elbow,q,.58)-Z*rand(2.56,3.48)
                wood.pipe([mix(elbow,q,.58)-Z*.39,end],[.04,.031],brass,5)
                fruit(wood,end,.39)
        for i in range(4):
            v=ray(i*.55-2.35)
            wood.gem(home+v*1.254+X*side*.67+Z*(3.23+.32*cos(i*2.)),.33,v,rune,brass)
    hoop(wood,V((0,.1,7.31)),1.97,.119,brass)
    hoop(wood,V((0,.11,7.31)),1.72,.039,rune)
    for i in range(12):
        a=TAU*i/12
        wood.gem((cos(a)*1.947,-.04,sin(a)*1.947+7.31),.258,-Y,rune if i%3 else honey,bronze)
    wood.pipe([V((0,.1,9.21)),V((0,.07,7.41))],.052,brass,7)
    fruit(wood,V((0,.05,7.41)),.869)
    for i in [-3,-2,-1,1,2,3]:
        p0=X*i*1.22+Z*(7.72-.37*abs(i))+Y*1.06
        p1=p0-Z*(1.92-.65*cos(i))
        wood.pipe([p0+Z*.62,p1],[.051,.029],brass,6)
        fruit(wood,p1,.275)
    publish('kiln_wild_elder',[save_obj(wood,'ElderArch'),save_obj(leaves,'Boughs_LanternTree',ao=.0)])

def orrery():
    rigkit.reset()
    s=Sculpt()
    # An airborne observatory, with a shattered inverted summit and a sun-catcher.
    base=V((0,0,8.41))
    for i in range(14):
        a=i*TAU/14
        v=ray(a)
        p=base+v*4.18
        h=s.rng.uniform(2.5,4.61)
        s.loft([(p-v*.92-Z*h,.13,.13,.76),(p-v*.45-Z*h*.55,.718,.82,.84),
                (p-Z*.55,1.02,1.05,1.15),(p,.98,.936,1.14)],
                ['!73c8fa','383354','565485','416687'],6,smooth=False)
        crystal(s,p,.615,1.56+s.rng.random()*1.16,['392656','5b3cbb','5daded',storm],v*.77)
        s.gem(p+v*1.09-Z*.79,.418,v,storm,brass)
    for z,w,h,c in [(-1.05,3.46,.52,bronze),(-.59,4.46,.46,navy),(-.18,4.46,.13,storm),(-.05,4.39,.36,steelblue),(.26,4.5,.11,brass)]:
        band(s,base+Z*z,w,h,c,n=14)
    for i in range(7):
        v=ray((i+.48)*TAU/7)
        s.pipe([base+v*3.1,base+v*3.39+Z*1.18,base+v*3.68+Z*2.49],[.42,.19,.05],brass,8)
        s.gem(base+v*3.7+Z*2.21,.51,v,storm,brass)
    center=Z*15.68
    s.loft([(center+Z*h,w,w,g) for h,w,g in [(-3.96,.026,1.),(-1.18,1.65,.88),(.61,1.87,1.),(1.91,1.344,1.),(4.52,.04,1.)]],
           [storm,'6e55bf','6bd6ff','!61c8f6',storm],6,smooth=False)
    for i in range(6):
        v=ray(i*pi/3)
        s.pipe([center+v*.084-Z*3.79,center+v*1.688-Z*1.18,center+v*1.919+Z*.61,center+v*1.41+Z*1.91,center+v*.075+Z*4.44],
               [.04,.124,.139,.094,.045],brass,5)
    parts=[save_obj(s,'HangingOrrery')]
    for i,(r,c) in enumerate([(5.34,brass),(4.65,steelblue),(3.94,bronze)]):
        s=Sculpt()
        hoop(s,ZERO,r,.168,c)
        hoop(s,ZERO,r-.30,.051,storm)
        for j in range(36):
            a=j*TAU/36
            v=V((cos(a),0,sin(a)))
            if not j%6:
                s.gem(v*r-Y*.139,.451,-Y,storm,brass)
                s.gem(v*r+Y*.139,.451,Y,storm,brass)
                crystal(s,v*r,.27,.12,[brass,brass,brass,brass],v*.85,4)
            else:s.block(v*(r-.09),(.62,.22,.087),gold,.02,lean=-a)
        parts.append(save_obj(s,'Astrolabe%d'%i,center))
    publish('kiln_wild_storm',parts)

def glacier():
    rigkit.reset()
    s=Sculpt()
    cold=['364067','3a70a7','70d1df','d2ffff']
    ice='c8e7e9';bone='efe1bf';ridge='6f9fab'
    # A wyrm entombed in blue ice. Two sweeping tusks frame the approach.
    for sign in [-1,1]:
        p=X*sign*5.42+Y*2.39
        for j in range(12):
            v=ray(j*TAU/12)
            crystal(s,p+v*s.rng.uniform(.37,2.23),s.rng.uniform(.61,1.91),
                    s.rng.uniform(2.13,8.42),cold,v*s.rng.uniform(.81,2.61))
        crystal(s,p,.843,10.78,cold,X*sign*3.91+Y*.3)
        crystal(s,p+Y*1.51,1.267,13.291,cold,X*sign*2.71+Y*.6)
        # The two half-arches support an open jaw over the chest.
        s.pipe([p-Z*.64,p+Z*2.66,p-X*sign*.31+Z*5.22,p-X*sign*1.75+Z*7.33,
                Y*2.45+Z*9.42],[1.773,1.14,1.19,1.2,.931],ridge,9,smooth=False)
        for j in range(3):
            q=p+Y*(1.31*j)
            s.pipe([q+Z*2.76,q+X*sign*(.82+j*.5)+Z*5.23,q+X*sign*(.11+j*.36)+Z*(7.36+j*.53),
                    q-X*sign*2.22+Z*(9.83+j*.62),Y*(2.7+j*1.33)+Z*(10.48+j*.85)],
                   [.72,.56,.56,.41,.27],ice if j else bone,8,smooth=False)
        s.pipe([p+Z*4.8,p-Y*1.28+Z*2.82,p-Y*2.57+Z*2.51,p-Y*3.71+Z*3.99],
               [.639,.39,.271,.023],bone,7,smooth=False)
    # Head and long chamfered snout, with facets overlaid on a slate underskull.
    center=Z*10.691+Y*1.39
    s.loft([(center+Y*y+Z*z,w,h,k) for y,z,w,h,k in
            [(-5.61,-2.59,.61,.519,.69),(-5.1,-2.57,1.543,1.037,.91),(-3.89,-1.89,1.429,1.07,1.01),
             (-2.37,-.91,1.95,1.431,.91),(-1,0,2.96,2.23,1.),(1.09,.45,3.102,2.57,1.1),(3.68,.114,2.23,1.93,.93),(5.26,-1.117,1.5,1.56,.69)]],
           ['6f92a8',ice,ice,ridge,ridge,'83bed0','44869a','486575'],10,Y,X,e=.71,smooth=False)
    for i in range(6):
        p=center+Y*(-4.24+1.26*i)+Z*(-.748+.91*i)
        if i>3:p.z-=.31*(i-3)
        crystal(s,p,.55+.14*i,.93+.38*i,cold,Y*.984)
    for sign in [-1,1]:
        side=sign*X
        q=center+side*2.2+Z*1.71
        path=[q,q+side*1.18+Y*1.92+Z*.83,q+side*2.19+Y*3.73+Z*2.73,
              q+side*2.66+Y*4.61+Z*5.03,q+side*1.91+Y*4.04+Z*7.69]
        s.pipe(path,[1.21,.91,.72,.47,.039],[ridge,ice,bone,ice,frost],11,smooth=False)
        for k in range(3):
            u=mix(path[0],path[1],.25+.194*k)
            d=(path[1]-path[0]).normalized()
            s.rod(u,u+d*.27,1.133-.072*k,brass if k!=1 else bronze,9)
        for k in range(2):
            u=path[k+1]
            s.pipe([u,u+side*1.68+Z*.92,u+side*2.56+Z*3.217],[.44,.39,.019],[ridge,ice,bone],7,smooth=False)
        # Luminous almond eyes under a downward-angled horned brow.
        view=(side*.62-Y*.78).normalized()
        eye=center+side*1.83-Y*1.81+Z*.279
        for depth,a,b,col in [(0,1.21,.846,navy),(.27,.861,.49,storm),(.41,.165,.473,ink)]:
            s.orb(eye+view*depth,(a,b,.419 if depth==0 else .312),col,10,5,view,ref=(side*.78+Y*.62+Z*.31).normalized(),smooth=False)
        s.pipe([eye-side*1.19-Y*.98+Z*.386,eye+Z*.89,eye+side*1.51+Y*1.1+Z*2.04,
                eye+side*3.21+Y*2.7+Z*2.831],[.376,.697,.489,.019],bone,7,smooth=False)
        for i in range(3):
            p=center+side*2.34+Y*(i*1.38-1.17)-Z*.79
            s.pipe([p,p+side*1.42+Y*.86-Z*.51,p+side*2.19+Y*1.39+Z*(i*.69)],[.87,.444,.016],ice,7,smooth=False)
        nostril=center+side*.81-Y*5.14-Z*2.317
        s.orb(nostril-Y*.152,(.422,.53,.126),navy,8,4,-Y)
        s.pipe([nostril-Z*.71,nostril+side*.515-Z*2.016,nostril+side*.216-Z*3.41-Y*.33],[.359,.26,.016],bone,8)
        for i in range(3):
            p=center+side*(1.21+i*.117)-Y*(3.96-i*.521)-Z*(2.56-.39*i)
            s.pipe([p,p-Z*(1.579-.22*i)],[.264,.026],ice,6)
        for j in range(4):
            p=side*(1.95+j*.63)+Y*(1.18+j*.22)+Z*(7.53-j*.381)
            s.pipe([p,p-Z*(.873+j*.111)],[.117,.008],frost,5)
    s.gem(center-Y*3.01+Z*1.17,.71,-Y,frost,gold)
    publish('kiln_wild_frost',[save_obj(s,'IceboundWyrm',ao=.38)])

def scatter():
    for zone in ['forge','elder','storm','frost']:
        rigkit.reset()
        s=Sculpt()
        if zone=='forge':
            for j in range(8):
                v=ray(j*2.399)
                base=v*s.rng.uniform(.05,.59)-Z*.057
                r=s.rng.uniform(.13,.32)
                end=base+Z*s.rng.uniform(.17,.71)+v*.11
                s.loft([(base,r,r,.65),(end-Z*.08,r*.917,r*.917,.96),(end,r*.84,r*.84,1.16)],
                       ['452c3d','9d472b','d49747'],6,smooth=False)
                if j%2==0:
                    p=end-Z*.126
                    s.loft([(p,r*.969,r*.969),(p+Z*.027,r*.955,r*.955)],'f2a64b',6,smooth=False)
        elif zone=='elder':
            for i in range(14):
                v=ray(i*2.39)
                petal(s,ZERO,v*.86+Z*s.rng.uniform(.31,.87),Z.cross(v),s.rng.uniform(.46,.87),s.rng.choice(['71ad5a','47b78a','237454']))
            for i in range(3):
                d=ray(i*2.21)
                q=d*.31+Z*(.51+i*.13)
                s.pipe([d*.11-Z*.069,q],.032,'428157',4)
                for j in range(7):
                    v=ray(j*TAU/7)
                    petal(s,q,v+Z*.44,Z.cross(v),.228,'fb7e9d')
                s.orb(q+Z*.052,.073,honey,5,3)
        elif zone=='storm':
            for j in range(6):
                v=ray(j*2.399)
                u=Z.cross(v)
                q=v*.36+Z*s.rng.uniform(.41,1.02)
                s.pipe([v*.09-Z*.082,q],[.054,.029],navy,4)
                crystal(s,q,.107,.269,['483685','8851a3','4dbbdd',storm],v*.125,4)
                for k in [-1,1]:
                    petal(s,q*.27,v*.66+u*k*.52+Z*.72,u,.56,'5268b1')
        else:
            for j in range(8):
                v=ray(j*2.399)
                h=s.rng.uniform(.23,.91)
                crystal(s,v*.39,.17,h,['405f82','5991ac','92deea','e8faf6'],v*.35,5)
        publish('kiln_sprig_'+zone,[save_obj(s,'Sprig_'+zone,ao=.0)])

def works():
    rigkit.reset()
    s=Sculpt()
    # Fitted sleeves over the quarry's existing collision geometry.
    for z in [.51,1.66,3.51,4.62,5.55,6.15]:
        s.block((0,0,z),(.62,.65,.19),iron,.037)
        for sign in [-1,1]:
            s.gem((0,.326*sign,z),.101,Y*sign,honey,brass)
    for y in [-.277,.277]:
        for x in [-1,1]:
            s.block((.174*x,y,3.16),(.117,.08,5.34),bronze,.014)
        s.block((1.74,y,5.899),(5.72,.135,.334),'7f3826',.032,lean=-.165)
        for i in range(8):
            x=-.72+i*.71
            s.block((x,y,5.68+.166*x),(.16,.182,.488),brass,.016,lean=-.165)
        hoop(s,V((0,y,1.5)),.53,.119,brass,18)
        hoop(s,V((4.2,y,6.25)),.272,.082,brass,14)
        for i in range(4):
            s.block((0,y,1.5),(1.09,.084,.084),iron,.012,lean=i*pi*.25)
        s.gem((0,y*1.29,1.5),.261,Y*(1 if y>0 else -1),honey,brass)
    for z in [.48,.99]:
        s.block((4.2,0,z),(1.269,.914,.12),iron,.022)
    for x in [3.74,4.67]:
        s.block((x,0,.758),(.121,.917,.81),bronze,.019)
    for j in range(8):
        p=V((4.2,0,1.12))+ray(j*2.39)*.29
        s.orb(p,(.25,.17,s.rng.uniform(.18,.39)),s.rng.choice([basalt,iron,'8a4a31']),5,3,smooth=False)
    for z,w,h,c in [(6.23,.532,.27,bronze),(6.49,.421,.573,honey),(7.05,.538,.143,iron)]:
        band(s,Z*z,w,h,c,n=8)
    band(s,Z*7.19,.516,.53,navy,.036,8)
    for i in range(6):
        v=ray(i*TAU/6)
        s.rod(Z*6.36+v*.423,Z*7.11+v*.423,.039,brass,5)
    publish('kiln_iron_lift',[save_obj(s,'Crown_Copperlift')])
    rigkit.reset()
    s=Sculpt()
    for sign in [-1,1]:
        x=sign*2.22
        s.block((x,.0,1.721),(.557,.796,3.45),'76341d',.046)
        for z in [.27,.73,2.87,3.254]:
            s.block((x,0,z),(.717,.9,.22),iron,.04)
            s.gem((x,.45,z),.148,Y,honey,brass)
        s.block((x,.407,1.797),(.159,.144,1.72),brass,.03)
        s.block((x*.55,.548,1.613),(2.087,.15,.191),bronze,.039,lean=-sign*.68)
        for z in [.499,2.79]:
            s.block((1.03*sign,.568,z),(1.91,.134,.222),iron,.027)
            for j in range(5):
                s.rod((sign*(.275+.386*j),.594,z),(sign*(.275+.386*j),.699,z),.054,brass,6)
    s.block((0,.07,3.577),(5.219,.849,.518),iron,.042)
    s.block((0,.06,3.802),(5.426,.95,.127),brass,.026)
    s.gem((0,.667,1.69),.646,Y,honey,brass)
    publish('kiln_iron_threshold',[save_obj(s,'Crown_Forgegate')])

if __name__=='__main__':
    for builder in [forge,elder,orrery,glacier,scatter,works]:
        if '--' not in sys.argv or builder.__name__ in sys.argv[sys.argv.index('--')+1:]:
            builder()
