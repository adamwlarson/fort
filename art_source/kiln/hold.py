"""Modular keep. Local dimensions in metres match the existing Godot pieces."""
from sculpt import *
stone='53546a';stone2='676677';mortar='303240';ocean='236079';jade='287584'
timber='583428';oak='845031';bark='482b24';board='955c38';lamp='!ffb23e'

def out(s,key,ao=.38):
    publish('kiln_'+key,[s.mesh(key.capitalize(),ao=ao)])
def radial(a):return V((sin(a),-cos(a),0))
def pyramid(s,z,w,h,end,c,n=4):
    # Four planes and narrow painted return at each eave.
    f=math.sqrt(2) if n==4 else 1.
    s.lathe((0,0,0),[(z,w*f*.935,None,.56),(z+.042,w*f,None,.92),(z+.112,w*f,None,1.07),(z+h,end*f,None,.90)],c,n,angle=pi/n,smooth=False)
def roof():
    s=Sculpt()
    s.block((0,0,.07),(4.44,4.44,.22),timber,.06)
    for j in range(5):
        w=2.397-.424*j;z=.165+.455*j
        pyramid(s,z,w,.489,w-.524,[ocean,'22566d','20516b','225976','285c73'][j])
        for k in range(4):
            a=k*pi/2;r=radial(a);u=Z.cross(r)
            s.block(r*w+Z*(z+.084),(2*w,.053,.086),brass if j==0 else '38768b',.019,a)
            for i in range(1,round(w*2)):
                offset=(i/round(w*2)-.5)*2
                s.pipe([r*width+Z*height+u*width*offset for width,height in [(w,z+.11),(w-.524,z+.496)]],.013,'183d53',5)
            s.rod((r+u)*w+Z*(z+.074),(r+u)*(w-.524)+Z*(z+.53),(.061,.042),brass if j<1 else bronze,7)
    for i in range(4):
        a=i*pi/2
        s.gem(radial(a)*2.34+Z*.22,.465,radial(a),'238992',brass)
        s.gem(radial(a)*2.497+Z*.22,.201,radial(a),teal)
    pyramid(s,2.398,.315,.552,.043,brass)
    out(s,'roof')

def wall(window,masonry=False):
    s=Sculpt()
    s.block((0,0,2.5),(3.96,.353,4.96),mortar)
    for j in range(10):
        z=.253+.496*j; n=4+j%2
        for k in range(n):
            w=4/n;c=s.rng.choice(['494957','545363','605c66','575869']) if j<3 or masonry else s.rng.choice(['75503a','694432','664331','724c39'])
            s.block(((k+.5)*w-2,0,z),(w-.012,.428,.49),c,.043)
    for x in [-1.775,0,1.775]:
        s.block((x,0,2.51),(.37,.581,4.96),stone if masonry else bark,.042)
        for j in range(10 if masonry else 4):
            s.block((x,0,.24+j*.465),(.49+.072*(j%2),.628,.456),[stone,stone2][j%2],.054)
        for z in [1.89,3.887,4.81]:
            s.block((x,0,z),(.442,.611,.122),bronze)
    for z in [.105,1.353,4.18,4.828]:
        s.block((0,0,z),(4.04,.538,.212 if z<4.8 else .358),timber if z>1 else stone,.036)
    for sign in [-1,1]:
        for x in [-.882,.882]:
            if window:
                s.block((x,.224*sign,2.86),(.686,.135,1.724),timber,.05)
                s.block((x,.289*sign,2.86),(.50,.138,1.526),ink,.044)
                for k in [-1,1]:
                    s.block((x+.1*k,.366*sign,2.85),(.134,.026,1.205),lamp,.011)
                s.block((x,.275*sign,2.103),(.829,.39,.183),stone2,.034)
                s.block((x,.244*sign,3.651),(.818,.223,.127),bronze,.027)
            elif masonry:
                s.gem((x,sign*.243,3.71),.247,Y*sign,'2c747c',bronze)
            else:
                s.block((x,.227*sign,2.802),(.157,.126,2.894),oak,.02,lean=.541 if x<0 else -.541)
            s.block((x,.345*sign,4.56),(.259,.518,.91),timber,.046,tilt=.48*sign)
    out(s,('stone_' if masonry else '')+('window' if window else 'wall'))

def brazier():
    s=Sculpt()
    s.lathe((0,0,0),[(0.,1.29,None,.55),(.09,1.302,None,1),(.22,1.19,None,1),(.285,1.087,None,.8),(.48,.99,None,.65),(.978,1.158,None,1),(1.046,1.192,None,1)], [stone,stone,stone2,iron,iron,'*644442',bronze],32)
    for z,r,c,h in [(.211,1.19,brass,.08),(.333,1.11,bronze,.073),(.884,1.185,brass,.067),(.96,1.229,bronze,.112),(1.05,1.24,gold,.044)]:
        s.rod((0,0,z),(0,0,z+h),r,c,36,bevel=.019)
    s.rod((0,0,1.09),(0,0,1.101),1.105,iron,32)
    s.rod((0,0,1.098),(0,0,1.11),.875,hot,32)
    for j in range(26):
        a=j*2.4;r=.18+.63*(j/26)**.5
        s.orb(radial(a)*r+Z*1.106,(.208,.154,.112),s.rng.choice([coal,hot,clay,core]),8,4)
    for j in range(24):
        d=radial(j*TAU/24)
        s.block(d*1.081+Z*.606,(.224,.074,.23),iron,.023,j*TAU/24,lean=pi/4)
        s.orb(d*1.185+Z*.899,.034,bronze,7,4)
    objs=[s.mesh('Foundation',ao=.4)]
    s=Sculpt()
    for i in range(4):
        a=i*pi/2;d=radial(a)
        s.block(d*1.12+Z*.612,(.541,.311,.773),iron,.064,a)
        s.gem(d*1.269+Z*.648,.267,d,core,brass)
        d=radial(a+.7854)
        s.loft([(d*.924+Z*.235,.195,.135),(d*1.073+Z*.81,.141,.125),(d*1.189+Z*1.19,.16,.149),(d*1.212+Z*1.412,.102,.116),(d*1.119+Z*1.625,.025,.017)], [bronze,iron,brass,gold,brass],8,Z,Z.cross(d),e=.58,smooth=False)
        s.block(d*1.173+Z*1.035,(.451,.419,.142),bronze,.023,a+pi/4)
    objs.append(s.mesh('Fourkeystones',ao=.28))
    s=Sculpt()
    for i in range(5):
        s.orb(radial(i*2.4)*.347+Z*(1.49+i*.287),(.027,.027,.058),core,6,4)
    objs.append(s.mesh('Boundember',ao=0))
    s=Sculpt()
    def arc(s,r,w,a,b,c,z=.018,n=108):
        last=None
        for i in range(n+1):
            t=a+(b-a)*i/n
            row=[s.pt(radial(t)*k+Z*z,c,.84+.16*cos(t*12.)) for k in (r-w*.5,r+w*.5)]
            if last:s.link(last,row,False,True)
            last=row
    for j,(r,w,c) in enumerate([(1.41,.067,bronze),(1.703,.086,brass),(1.803,.036,bronze),(2.13,.051,brass),(2.185,.034,bronze)]):
        arc(s,r,w,0,TAU,c)
    for i in range(24):
        a=i*TAU/24;v=radial(a)
        if i%6==0:
            s.gem(v*1.977+Z*.026,.304,Z,'249793',brass)
            for side in [1,-1]:
                s.block(v*6.065+Z*.011+Z.cross(v)*side*.108,(.039,7.746,.013),bronze,.004,a)
        elif i%2==0:
            s.gem(v*1.975+Z*.025,.117,Z,'257378',brass)
        else:s.block(v*1.941+Z*.016,(.039,.211,.018),bronze,.003,a)
    objs.append(s.mesh('Inlaidcompass',ao=0))
    for i,tag in enumerate('SENW'):
        s=Sculpt();a=i*pi/2;v=radial(a)
        arc(s,2.154,.065,a-.59,a+.59,core,.037,24)
        s.block(v*6.045+Z*.019,(.061,7.71,.015),'!339a98',.005,a)
        for j in range(4):
            p=v*(2.72+2.06*j)+Z*.031
            for side in [-1,1]:
                s.pipe([p+Z.cross(v)*.146*side,p+v*.178],.026,core,6)
        objs.append(s.mesh('Signal_'+tag,ao=0))
    publish('kiln_hearth',objs)

def workshop():
    s=Sculpt()
    for x in [-1.211,1.211]:
        for y in [-.81,.81]:
            s.block((x,y,1.397),(.254,.263,2.774),oak,.034)
            for i in range(2):
                s.block((x,y,i*.23+.11),(.426,.411,.225),[stone,stone2][i],.032)
            for z in [.473,2.155,2.485]:
                s.block((x,y,z),(.288,.304,.099),bronze,.017)
            s.block((x*.835,y,2.278),(.144,.207,.736),timber,.021,lean=-.71 if x>0 else .71)
        s.block((x,0,2.626),(.311,2.4,.286),timber)
    for y in [-.827,.827]:
        s.block((0,y,2.562),(3.114,.25,.233),timber)
    for i in [-1,1]:
        for j in range(8):
            s.block((i*.806,(j-3.5)*.323,2.983),(1.894,.33,.136),s.rng.choice([ocean,'296173','2f6379']),.027,lean=i*.455)
        for k in range(3):
            s.block((i*(k+.5)*.529,0,3.388-(k+.5)*.255),(.098,2.611,.075),'3b7785',.012,lean=i*.455)
        for y in [-1.264,1.264]:
            s.block((i*.802,y,2.934),(1.905,.16,.198),oak,.023,lean=i*.456)
            s.block((i*.802,y*1.035,3.031),(1.912,.163,.052),brass,.017,lean=i*.456)
        s.block((i*.763,0,.509),(.244,1.04,.924),timber)
        s.block((i*.763,0,.178),(.369,1.106,.185),bronze)
    s.block((0,0,3.385),(.204,2.79,.194),brass)
    s.block((0,0,.959),(2.281,1.21,.164),board)
    s.block((0,0,.827),(2.23,1.18,.103),oak)
    s.block((.207,0,1.082),(.814,.503,.121),iron)
    s.block((.192,0,1.245),(.496,.409,.297),iron)
    s.block((.207,0,1.448),(1.111,.492,.19),steel,.033)
    s.rod((-.346,0,1.465),(-.715,0,1.515),(.136,.023),steel)
    for j in range(5):
        s.block((-.859+.063*j,.705,1.579+j*.063),(.063,.061,1.16-j*.106),iron if j%2 else bronze,.009,lean=.131)
    s.block((0,.74,1.649),(2.351,.136,.116),oak)
    p=V((-.513,-.55,2.113))
    s.rod(p+Z*.124,p+Z*.475,.023,iron)
    s.rod(p-Z*.161,p+Z*.172,.136,lamp,8)
    for z in [-.181,.175]:
        s.rod(p+Z*z,p+Z*(z+.064),.177,bronze,8)
    for i in range(4):
        q=p+radial(i*pi*.5+.78)*.132
        s.rod(q-Z*.15,q+Z*.177,.016,iron,5)
    out(s,'workshop')


def stockpile():
    s=Sculpt()
    for k in range(2):
        x=-.687+.793*k;z=.471
        s.block((x,0,z),(.787,1.005,.871),timber,.05)
        for i in range(5):
            s.block((x-.286+i*.143,0,z),(.139,1.059,.842),s.rng.choice([oak,'885338','78432a']),.019)
        for side in [-1,1]:
            s.block((x+side*.331,0,z),(.115,1.122,.913),board)
            s.block((x,0,z+side*.383),(.781,1.121,.133),board)
            s.block((x,side*.562,z),(.105,.073,.878),board,.018,lean=.72)
            for h in [-.294,.294]:
                s.block((x,h*1.37,z),(.803,.089,.935),bronze,.016)
            for h in [-.394,.394]:
                s.orb((x+side*.328,-.575,z+h),.032,brass,6,4)
    for i in range(5):
        a=V((-.725+(i%3)*.368+.168*(i//3),-.397,1.096+(i//3)*.297))
        s.rod(a,a+Y*.96,.191,timber,10)
        s.rod(a-Y*.025,a,.153,'c78c50',10)
        for y in [.132,.718]:
            s.rod(a+Y*y,a+Y*(y+.057),.197,bronze,10)
    p=V((.944,-.079,0))
    s.lathe(p,[(.034,.297,None,.67),(.166,.36,None,1),(.478,.409,None,1),(.823,.372,None,1),(.995,.312,None,1)],oak,14,smooth=False)
    for z,r in [(.106,.356),(.316,.403),(.727,.405),(.931,.344)]:
        s.rod(p+Z*z,p+Z*(z+.067),r,iron,14,bevel=.028)
    s.gem((.106,-.572,.49),.162,-Y,'2b9091',brass)
    out(s,'stockpile')
def tent():
    s=Sculpt()
    # Individual stitched panels overlap the ridge pole.
    for side in (-1,1):
        for j in range(8):
            y=(j-3.5)*.34
            s.block((side*.619,y,.885),(2.105,.345,.068),tint('356470',.87+.16*s.rng.random()),.014,lean=side*.961)
            if j in [0,7]:
                s.block((side*.619,y,.924),(2.125,.179,.065),'c1905a',.012,lean=side*.961)
        for y in (-1.285,1.285):
            s.rod((side*1.24,y,.015),(0,y,1.781),(.062,.057),oak)
            s.pipe([(side*.921,y,.529),(side*1.625,y,.07)],.018,'c28e55',7)
            s.rod((side*1.625,y,0),(side*1.653,y,.17),.039,board,7)
        s.block((side*1.24,0,.116),(.137,2.76,.152),timber)
        s.block((side*.621,-1.034,.896),(2.11,.045,.095),brass,.009,lean=side*.961)
        for j in range(4):
            p=V((side*.658,-.91+j*.6,.96))
            s.gem(p,.14,(side*.821,0,.574),'246173',brass)
        for y in [-1.21,1.21]:
            q=[s.pt((side*x,y,z),c) for x,z,c in [(0,1.752,'244555'),(.27,.053,'172536'),(1.201,.05,'284550'),(.386,1.17,'456977')]]
            s.face(q)
    s.rod((0,-1.482,1.76),(0,1.482,1.76),.071,oak)
    for side in [-1,1]:
        s.rod((0,side*1.22,0),(0,side*1.22,1.8),.059,timber)
        s.gem((0,side*1.49,1.766),.158,Y*side,teal)
    s.rod((.836,-1.442,.117),(.836,-1.442,.412),.092,lamp,7)
    s.rod((.836,-1.442,.404),(.836,-1.442,.482),(.13,.032),iron,7)
    out(s,'tent')
def watch():
    s=Sculpt()
    s.block((0,0,.124),(1.92,1.92,.248),stone,.068)
    for j in range(4):
        a=j*pi*.5
        n=radial(a)
        p=radial(a+pi/4)*.946
        s.block(p+Z*1.163,(.347,.347,2.096),timber,.042)
        for k in range(3):
            s.block(p+Z*(.243+k*.271),(.493-k*.034,.493-k*.034,.267),[stone,stone2,stone][k],.033)
        for z in [.943,1.864]:
            s.block(p+Z*z,(.41,.41,.096),bronze,.014)
        s.block(n*.694+Z*1.27,(1.116,.167,.158),oak,.022,a)
        for side in [-1,1]:
            s.block(n*.625+Z*1.371,(.147,.141,1.83),timber,.019,a,lean=side*.664)
        s.gem(n*.796+Z*1.327,.338,n,lamp,brass)
        s.block(p+Z*2.,(.419,.423,.35),oak)
    s.block((0,0,2.243),(2.07,2.07,.303),ocean,.049)
    s.block((0,0,2.391),(2.126,2.126,.075),brass,.014)
    s.block((0,0,2.465),(2.141,2.141,.132),iron)
    for j in range(4):
        a=j*pi*.5
        for i in range(6):
            s.block(radial(a)*1.039+Z.cross(radial(a))*(i-2.5)*.329+Z*2.236,(.313,.058,.191),jade,.012,a)
    objs=[s.mesh('Tower',ao=.31)]
    s=Sculpt()
    s.rod((0,0,2.484),(0,0,2.67),(.791,.59),bronze,14)
    s.rod((0,0,2.63),(0,0,2.74),.614,brass,14)
    s.rod((0,0,2.73),(0,0,3.204),(.461,.414),iron,12)
    for j in range(4):
        a=j*pi*.5;n=radial(a)
        s.gem(n*.434+Z*2.965,.214,n,core if j==2 else '2c9294',brass)
    pyramid(s,3.175,.602,.32,.28,ocean)
    pyramid(s,3.449,.325,.283,.046,brass)
    s.block((0,-.676,3.22),(.123,.632,.109),bronze)
    s.block((0,-.796,3.134),(.113,.377,.21),garnet)
    turret=s.mesh('Turret',ao=.176)
    turret.data.transform(Matrix.Translation((0,0,-2.538)))
    turret.location.z=2.538
    objs.append(turret)
    s=Sculpt()
    for j in range(4):
        a=j*pi*.5;n=radial(a)
        for k in range(2):
            s.block(n*.686+Z*(.429+.272*k),(1.13,.278,.264),stone2 if k else stone,.035,a)
        s.block(n*.757+Z*.819,(1.389,.194,.139),brass,.019,a)
        s.block(n*.717+Z*1.787,(1.36,.223,.23),timber,.026,a)
    objs.append(s.mesh('Up2',ao=.18))
    s=Sculpt()
    for j in range(4):
        a=j*pi*.5+pi/4;n=radial(a)
        p=n*1.205
        s.rod(p+Z*2.479,p+Z*2.763,(.154,.105),brass,8)
        s.loft([(p+Z*2.708,.035,.035),(p+Z*2.884,.113,.113),(p+Z*3.133,.009,.009)],teal,5,smooth=False)
    objs.append(s.mesh('Up3',ao=.2))
    publish('kiln_watch',objs)

def build():
    for fn in [watch,lambda:wall(True,True),lambda:wall(False,True),tent,brazier,roof,lambda:wall(True),lambda:wall(False),workshop,stockpile]:
        rigkit.reset()
        fn()
