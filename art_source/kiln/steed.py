"""Brassbell, a mountain cob. Run blender -b --factory-startup -P art_source/kiln/steed.py"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sculpt import *
from stride import cycle, hinge

bay, roast, toast = 'a75732','703936','c57c42'
flax, honey, down = 'efbd77','b47641','ffe6a9'
saddle, strap, ocean = '874631','4a2831','196572'
sides = [(1,'.R'),(-1,'.L')]
legs = [('fore',(-.47,.893),(-.524,.474),(-.49,.138),1),
        ('hind',(.49,.915),(.632,.455),(.494,.138),-1)]


def skeleton():
    bones = []
    def add(name, a, b, parent=None):
        bones.append(dict(name=name,head=a,tail=b,parent=parent,roll=(1,0,0)))
    add('barrel',(0,0,.89),(0,-.41,.96))
    add('saddle',(0,0,1.18),(0,0,1.26),'barrel')
    add('neck',(0,-.406,1.),(0,-.785,1.49),'barrel')
    add('head',(0,-.765,1.486),(0,-1.104,1.34),'neck')
    add('mane',(0,-.62,1.513),(0,-.309,1.258),'neck')
    add('tail',(0,.694,1.043),(0,.961,.749),'barrel')
    add('brush',(0,.961,.749),(0,1.043,.327),'tail')
    for side, label in sides:
        add('ear'+label,(side*.098,-.818,1.645),(side*.139,-.833,1.809),'head')
        for kind,a,b,c,_ in legs:
            y,z=c
            add(kind+label,(side*.184,*a),(side*.184,*b),'barrel')
            add(kind+'Cannon'+label,(side*.184,*b),(side*.184,*c),kind+label)
            add(kind+'Foot'+label,(side*.184,*c),(side*.184,y-.09,.03),kind+'Cannon'+label)
    return rigkit.build_armature('Brassbell',bones)


def coat(s):
    s.bone='barrel'
    s.loft([((0,y,z),r,h,g) for y,z,r,h,g in [
        (-.791,.898,.048,.10,.71),(-.754,.942,.157,.198,.86),(-.661,.93,.236,.262,.95),
        (-.484,.933,.298,.305,1.04),(-.308,.897,.282,.299,1.02),(-.12,.866,.307,.27,.96),
        (.12,.865,.309,.273,.92),(.358,.896,.285,.28,.97),(.504,.91,.299,.3,1.02),
        (.663,.926,.261,.253,.98),(.76,.935,.145,.167,.81),(.781,.946,.041,.074,.69)]],bay,18,Y,X)
    s.bone='neck'
    s.loft([((0,y,z),r,h,g) for y,z,r,h,g in [
        (-.464,.917,.176,.192,.85),(-.502,1.055,.249,.257,.92),(-.562,1.215,.206,.245,.98),
        (-.63,1.389,.165,.207,1.08),(-.7,1.52,.14,.154,1.05),(-.776,1.587,.139,.102,.91)]],bay,16,None,X)
    # Low breast collar with tooled plaques.
    s.bone='barrel'
    for a,_ in sides:
        path=[(x*a,y,z) for x,y,z in [(0,-.789,.92),(.161,-.735,.939),(.256,-.629,.959),(.302,-.492,.989),(.287,-.303,1.097)]]
        s.pipe(path,.043,strap,9)
        s.pipe([V(p)+Z*.026 for p in path],.021,brass,7)
        s.pipe([V(p)-Z*.023 for p in path],.014,brass,7)
        s.gem((a*.218,-.704,.949),.048,(a*.74,-.7,.07))
    s.gem((0,-.817,.91),.099)
    s.lathe((0,-.828,.797),[(-.04,.045,None,.83),(-.033,.048,None,1),(-.018,.036,None,1),(.016,.031,None,1.15),(.04,.012,None,.8)],gold,10)
    s.orb((0,-.827,.746),.014,brass,7,4)


def face(s):
    s.bone='head'
    # Cheeks and tapered nose, then the dark soft mouth and oat-coloured blaze.
    s.loft([((0,y,z),r,h,g) for y,z,r,h,g in [
        (-.663,1.527,.039,.05,.76),(-.72,1.53,.138,.14,.91),(-.805,1.518,.176,.178,1),
        (-.912,1.51,.176,.162,1.03),(-.997,1.477,.141,.127,1.08),(-1.079,1.395,.12,.105,1),
        (-1.155,1.326,.125,.085,.86),(-1.191,1.301,.068,.046,.69)]],bay,18,None,X)
    s.orb((0,-1.152,1.326),(.134,.109,.094),'673d38',16,8)
    s.orb((0,-1.121,1.273),(.099,.095,.065),'4d3132',14,7)
    s.pipe([(0,-.9,1.662),(.008,-.99,1.625),(.003,-1.06,1.555),(0,-1.115,1.485),(-.015,-1.163,1.417),(-.012,-1.192,1.39)],
           [.062,.05,.03,.024,.021,.014],down,9)
    for a,label in sides:
        s.bone='head'
        point=lambda x,y,z:(a*x,y,z)
        p=V(point(.152,-.964,1.532))
        s.orb(p,(.029,.052,.044),roast,11,6)
        s.orb(p+X*.017*a,(.019,.04,.037),ink,12,7)
        s.orb(p+V((.027*a,-.013,-.004)),(.015,.028,.028),'65382a',10,6)
        s.orb(p+V((.038*a,-.017,.002)),(.008,.018,.02),'261920',10,6)
        s.orb(p+V((.043*a,-.026,.013)),.009,milk,8,5)
        s.pipe([point(.176,-.919,1.546),point(.165,-.96,1.575),point(.142,-1.003,1.552)],[.011,.02,.009],roast,7)
        s.orb(point(.089,-1.22,1.336),(.032,.024,.024),'2c2026',10,5)
        s.pipe([point(.125,-1.137,1.28),point(.105,-1.193,1.261),point(.06,-1.217,1.254),point(0,-1.22,1.25)],.008,'2a1923',6)
        # Fitted bridle with a brass bit and three raised cheek rivets.
        s.pipe([point(.108,-.73,1.63),point(.183,-.823,1.559),point(.181,-.883,1.471),
                point(.153,-.999,1.394),point(.148,-1.1,1.334)],.025,strap)
        s.pipe([point(.12,-.758,1.638),point(.19,-.841,1.556),point(.191,-.894,1.47),
                point(.166,-.998,1.39),point(.16,-1.095,1.332)],.009,brass,7)
        s.gem(point(.182,-.868,1.489),.048,(a,.05,.02))
        s.pipe([point(.015,-1.134,1.467),point(.08,-1.117,1.446),point(.124,-1.091,1.403),
                point(.133,-1.074,1.339),point(.109,-1.048,1.286),point(0,-1.02,1.268)],.022,strap,8)
        s.orb(point(.15,-1.099,1.341),.032,gold,9,5)
        # The bit follows the head. The other end is tied to the pommel.
        rows=s.pipe([point(.148,-1.087,1.332),point(.217,-.991,1.23),point(.238,-.844,1.217),
                     point(.241,-.644,1.283),point(.216,-.39,1.302),point(.155,-.221,1.218)],.012,leather,7)
        for ring,weight in zip(rows,(0.,.12,.34,.66,.91,1.)):
            for vertex in ring:s.rein_weights.append((vertex,weight))
        s.bone='ear'+label
        s.loft([(point(.096,-.802,1.61),.043,.061,.78),(point(.106,-.808,1.68),.047,.053,1.1),
                (point(.127,-.824,1.754),.038,.045,1.),(point(.145,-.845,1.811),.007,.009,.64)],bay,9)
        s.pipe([point(.11,-.85,1.679),point(.125,-.861,1.727),point(.141,-.867,1.791)],[.009,.022,.004],roast,7)
    s.bone='head'
    for i in range(5):
        x=(i-2)*.044
        s.pipe([(x,-.768,1.649),(x,-.886,1.705-abs(x)*.29),(x+.037,-.967,1.661-abs(x)*.28),(x+.05,-1.01,1.598-abs(x)*.23)],
               [.038,.053,.039,.004],honey if i%2 else flax,8)
    s.gem((0,-1.023,1.604),.053,(0,-.74,.64))


def hair(s):
    s.bone='mane'
    s.pipe([(0,-.77,1.62),(0,-.602,1.579),(0,-.449,1.417),(0,-.312,1.21)],[.084,.125,.112,.086],honey,10)
    for a,_ in sides:
        for i in range(8):
            y=-.74+.044*i
            z=1.65-.027*i-.004*i*i
            s.pipe([(.025*a,y,z-.02),(.097*a,y+.013,z),(.152*a,y+.054,z-.072),(.19*a,y+.12,z-.167),(.195*a,y+.152,z-.217)],
                   [.029,.046,.042,.034,.002],flax if i%3 else down,7)
        # Plaited locks on each side of the crest.
        for j in range(7):
            p=(a*(.142+.008*j+.009*(-1)**j),-.722+.028*j,1.581-.043*j)
            s.orb(p,(.047,.047,.041),down if j%2 else flax,8,4)
        s.rod((a*.2,-.544,1.326),(a*.208,-.512,1.268),.044,brass,10)
        s.pipe([(a*.208,-.513,1.278),(a*.214,-.493,1.217),(a*.224,-.44,1.171)],[.027,.054,.006],honey,8)
    s.bone='tail'
    s.pipe([(0,.654,1.039),(0,.813,1.056),(0,.92,.925),(0,.96,.738)],[.066,.093,.103,.104],honey,11)
    s.rod((0,.921,.872),(0,.943,.818),.113,brass)
    for i in range(10):
        a=TAU*i/10
        d=V((cos(a),sin(a),0))
        s.bone='tail'
        s.pipe([V((0,.732,1.043))+d*.066,V((0,.861,.995))+d*.087,V((0,.921,.87))+d*.078],
               [.019,.036,.024],flax if i%2 else down,7)
        s.bone='brush'
        s.pipe([V((0,.947,.835))+d*.057,V((0,.984,.714))+d*.094,V((0,1.014,.541))+d*.098,
                V((0,1.058,.374))+d*.083,V((.043,1.104,.278+.066*sin(i*4)))+d*.051],
               [.036,.053,.058,.048,.004],[flax,honey,down,flax][i%4],7)
    s.pipe([(0,.956,.806),(0,1,.55),(0,1.078,.29)],[.074,.1,.03],honey,10)

def tack(s):
    s.bone='saddle'
    # Blanket slopes over the barrel. A scalloped edge and a second inset line
    # keep its silhouette readable where the rider's cloak hangs over the back.
    for side,label in sides:
        def cloth(u,v):
            return V((side*(.327*sin(u*pi*.538)), -.27+.79*v, 1.168-.28*u*u-.195*u**3*(.68+.32*cos(4*pi*v-3))))
        last=None
        for k,u in enumerate([0,.17,.36,.53,.67,.8,.895,.915,.958,.982,1.]):
            row=[s.pt(cloth(u,v/18),gold if k in [6,7,9,10] or v in [0,18] else ocean,1.06-.21*u+.043*sin(v*2.)) for v in range(19)]
            if last:s.link(last,row,True,True)
            last=row
        p=V((side*.312,.384,.926))
        s.block(p,(.136,.294,.233),saddle,.028,tilt=.09)
        s.block(p+V((side*.018,-.005,.074)),(.139,.307,.094),leather,.024)
        s.block(p+X*side*.089,(.019,.055,.133),strap,.011)
        s.gem(p+X*side*.094,.043,(side,0,0))
        for end in [-1.,1.]:
            s.orb(p+V((side*.09,end*.115,.081)),.013,brass,7,4)
        s.pipe([(side*.154,-.109,1.189),(side*.302,-.124,1.069),(side*.332,-.133,.853),(side*.365,-.136,.808),(side*.415,-.145,.803),(side*.438,-.156,.846)],.023,strap,9)
        s.gem((side*.359,-.139,.813),.04,(side,0,0))
    s.loft([((0,y,z),r,h,g) for y,z,r,h,g in [(-.255,1.185,.174,.053,.79),(-.22,1.206,.21,.074,1),
            (-.12,1.182,.199,.038,1),(0,1.158,.201,.036,.95),(.142,1.17,.202,.051,.95),
            (.216,1.194,.231,.073,1),(.241,1.193,.221,.058,.85)]],leather,14,Y,X)
    s.rod((-.274,.523,1.211),(.274,.523,1.211),.099,'314e61',14)
    for x in [-.275,.275]:
        s.rod((x,.523,1.211),(x*1.03,.523,1.211),.076,'578392',14)
        s.rod((x*.53,.523,1.211),(x*.685,.523,1.211),.105,strap,14)
        s.orb((x*.61,.608,1.265),.026,gold,8,5)


def shanks(s):
    for a,suffix in sides:
        x=a*.184
        for kind,hip,knee,ankle,_ in legs:
            front=kind=='fore'
            s.bone=kind+suffix
            s.orb((x,hip[0],hip[1]+.007),(.129 if front else .147,.172 if front else .205,.212),bay,12,7)
            s.loft([((x,y,z),r,h,g) for y,z,r,h,g in [
                (knee[0],knee[1]-.043,.048,.041,.73),(knee[0],knee[1]+.02,.075,.081,.82),
                (knee[0]*.58+hip[0]*.42,knee[1]+.155,.083,.099,.94),
                (hip[0]-(.012 if front else .073),hip[1]-.139,.11,.138 if front else .166,.94),
                (hip[0],hip[1],.126,.148,1.05),(hip[0],hip[1]+.134,.092,.108,.93)]],bay,11)
            s.bone=kind+'Cannon'+suffix
            base=V((x,*ankle))
            top=V((x,*knee))
            s.pipe([base-Z*.019,base+Z*.034,mix(base,top,.42),mix(base,top,.76),top,top+Z*.038],
                   [.05,.07,.052,.057,.074,.038],[flax,milk,down,roast,roast,bay],10)
            s.rod(mix(base,top,.66),mix(base,top,.758),.063,leather,9)
            s.rod(mix(base,top,.69),mix(base,top,.72),.065,brass,9)
            for j in range(7):
                d=V((cos(j*TAU/7),sin(j*TAU/7),0))
                s.pipe([base+d*.043+Z*.094,base+d*.063+Z*.033,base+d*.091-Z*.012],
                       [.018,.037,.012],down if j%2 else flax,6)
            s.bone=kind+'Foot'+suffix
            s.loft([((x,ankle[0]-shift,z),w,h,g) for z,shift,w,h,g in [
                (.004,.032,.075,.097,.59),(.018,.031,.091,.104,.82),(.044,.029,.092,.104,1.08),
                (.104,.011,.081,.086,.98),(.145,.002,.064,.059,.74),(.163,0,.041,.054,.69)]],
                ['393340','292331','3f3440','513f42','5c4142',roast],12,e=.85)


def motions(anim):
    # One loop is a complete four-foot cycle. The hind pair lead the gallop
    # and the staggered fore pair brake the fall before a gathered suspension.
    for clip,n,stride,lift,spread,pitch in [
        ('Idle',72,0,0.,0.,0.),('Walk',32,1.83,.082,.25,1.45),
        ('Trot',24,3.21,.154,.5,1.78),('Gallop',24,5.82,.264,.116,4.45),('Leap',18,0,.31,0,3.7)]:
        bones={}
        roots=[]
        def pose(name,x=0,y=0,z=0):
            bones.setdefault(name,[]).append((i,(x,y,z)))
        for i in range(n+1):
            t=i/n
            a=TAU*t
            drive=clip in ('Gallop','Leap')
            lean=pitch*(-cos(a-.52) if drive else sin(a))
            heave={'Idle':.003*sin(a)-.004,'Walk':-.028-.012*cos(2*a-1.25),
                   'Trot':-.028-.043*cos(2*a-1.17),'Gallop':-.042-.052*cos(2*a-1.22),'Leap':0.}[clip]
            roots.append((i,(0.,0.,heave)))
            pose('barrel',lean)
            pose('neck',(-5.5*cos(a-.27) if drive else 1.75*sin(a))-lean*.64,0,2.72*sin(a) if not stride else .45*sin(a))
            pose('head',-2.4*sin(a+.57) if drive else 2.9*sin(a+.3),0,1.75*sin(a+.27))
            pose('tail',(32. if drive else 8.)+6.4*sin(a),8.*cos(a),7.*sin(a))
            pose('brush',(14. if drive else -11.)+6.*sin(a-.75),16.*cos(a-.72),4.*sin(a-.56))
            pose('mane',(-7. if drive else 1.) + 4.3*sin(a-.55),2.4*cos(a),0)
            for side,suffix in sides:
                pose('ear'+suffix, -6.-14.*max(0.,sin(a*2.+side))**5,3.*side*sin(a),0)
                for kind,hip,knee,ankle,bend in legs:
                    front=kind=='fore'
                    if stride:
                        shift=(.426 if front else 0.) if drive else ((.25 if clip=='Walk' else .5) if front else 0.)
                        lag=(spread if side>0 else 0.) if drive else (.5 if side>0 else 0.)
                        step=(t-shift-lag)%1
                        span=.83 if drive else .70 if clip=='Trot' else .60
                        duration=span/stride
                        path=[(0,-span*.49,.029,-10),
                            (duration*.48,0.,0.,0.),(duration,span*.5,.063,26.),
                            (duration+(1.-duration)*.18,span*.605,lift*.88,52 if front else 38),
                            (duration+(1.-duration)*.39,span*.26,lift,52 if front else 32),
                            (duration+(1.-duration)*.61,-span*.26,lift*.8,20 if front else 4),
                            (duration+(1.-duration)*.82,-span*.655,lift*.65,-16)]
                        step_y,step_z,angle=cycle(path,step)
                    elif clip=='Leap':
                        step_y,step_z,angle=(.12,.332,55.) if front else (.17,.242,44.)
                    else:
                        step_y,step_z,angle=0.,0.,0.
                    # Counter the barrel's inclination at the upper joint and keep
                    # the sole against the terrain through the supporting phase.
                    phi=radians(lean)
                    y=hip[0]*cos(phi)-(hip[1]-.89)*sin(phi)
                    z=hip[0]*sin(phi)+(hip[1]-.89)*cos(phi)+.89+heave
                    thigh,shin=hinge(hip,knee,ankle,ankle[0]+step_y-y,z-ankle[1]-step_z,bend)
                    pose(kind+suffix,thigh-lean)
                    pose(kind+'Cannon'+suffix,shin)
                    pose(kind+'Foot'+suffix,angle-thigh-shin)
        anim.clip(clip,n,bones,moves={'barrel':roots})


def build():
    rigkit.reset()
    s=Sculpt()
    s.rein_weights=[]
    coat(s)
    face(s)
    hair(s)
    tack(s)
    shanks(s)
    arm=skeleton()
    model=s.mesh("Brassbell",arm,.128)
    for vertex,weight in s.rein_weights:
        model.vertex_groups["head"].add([vertex],1.-weight,'REPLACE')
        model.vertex_groups["saddle"].add([vertex],weight,'REPLACE')
    motions(Animator(arm))
    publish("kiln_cob",[arm,model])


if __name__=='__main__':
    build()
