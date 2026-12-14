"""Fort 45 riding companions. Blender 5.2 -b --factory-startup -P art_source/kiln/skybound.py
Optionally append -- hart drake ray to select mounts. All dimensions in metres.
The horse's bridle, saddle and four-point foot contact solver use the same
world-space pivots as the rider. Each mount carries its own saddle joint.
"""
import os, sys
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from sculpt import *
import steed

moon='!aaffd9'; jade='139f88'; moss='145363'; dark='183047'; mint='85e7ce'
coalblue='24234b'; lagoon='176899'; tide='19bfd0'; iris='9582f8'
chili='b53532'; fire='ec6541'; shadow='5b233e'; belly='f6a33e'; lava='!ff8917'
sides=steed.sides

def plume(s,p,d,w,c,tip):
    p=V(p);d=V(d)
    s.pipe([p,p+d*.4,p+d*.78+Z*w*.28,p+d+Z*w*.68],[w*.61,w,w*.5,.003],[c,c,tip,tip],7,smooth=False)

def eye(s,p,d,r,col):
    p=V(p);d=V(d).normalized()
    s.orb(p,(r*.89,r*1.19,r*1.1),ink,12,7)
    s.orb(p+d*r*.53,r*.76,col,11,7)
    s.orb(p+d*r*1.,(r*.35,r*.38,r*.61),ink,10,7)
    s.orb(p+d*r*1.27+Z*r*.33-Y*r*.11,r*.18,milk,7,5)

def hart(s):
    # Fallow coat, winter collar and forked golden antlers, with suspended teardrops.
    steed.bay='237e7b';steed.roast=moss;steed.ocean='412865';steed.flax=mint
    steed.coat(s);steed.shanks(s);steed.tack(s)
    s.bone='head'
    s.loft([((0,y,z),r,h) for y,z,r,h in [(-.665,1.51,.08,.106),(-.75,1.533,.165,.157),
        (-.861,1.53,.178,.16),(-.95,1.49,.134,.131),(-1.044,1.456,.089,.082),(-1.148,1.421,.066,.065)]],moss,16,None,X)
    s.orb((0,-1.076,1.408),(.098,.123,.073),ivory,10,6)
    s.orb((0,-1.161,1.451),(.084,.063,.057),ink,10,6)
    s.pipe([(0,-.797,1.684),(0,-.928,1.628),(0,-1.032,1.523),(0,-1.128,1.48)],[.046,.044,.022,.018],milk)
    s.gem((0,-.94,1.621),.08,(0,-.78,.6),moon)
    for a,l in sides:
        x=X*a
        s.bone='head'
        eye(s,x*.134-Y*.921+Z*1.537,x-Y*.39,.054,moon)
        s.pipe([x*.16-Y*.87+Z*1.606,x*.128-Y*.931+Z*1.613,x*.085-Y*.994+Z*1.559],[.034,.027,.004],ivory)
        s.pipe([x*.146-Y*.775+Z*1.625,x*.26-Y*.811+Z*1.84,x*.49-Y*.754+Z*2.01,
                x*.64-Y*.58+Z*2.25,x*.61-Y*.506+Z*2.55],[.073,.071,.065,.046,.004],[bronze,brass,gold,ivory,moon],9)
        for q,d in [((.267,-.81,1.843),(.021,-.25,.306)),((.46,-.754,1.999),(.03,-.145,.435)),
                    ((.636,-.593,2.238),(.184,.028,.165)),((.593,-.646,2.18),(-.26,.18,.342))]:
            q=V(q);d=V(d);q.x*=a;d.x*=a
            s.pipe([q,q+d*.6-Y*.06,q+d],[.05,.036,.003],[gold,ivory,moon],8)
        for i in range(3):
            q=x*(.36+i*.089)-Y*.76+Z*(1.914+i*.064)
            end=q-Z*(.18+.079*i)
            s.rod(q,end,.007,brass,5)
            s.orb(end,(.024,.024,.061),moon,7,4)
        s.bone='ear'+l
        p=x*.128-Y*.78+Z*1.603
        plume(s,p,x*.252+Y*.121+Z*.078,.079,moss,mint)
        plume(s,p-Y*.035,x*.226+Y*.097+Z*.087,.048,ivory,gold)
        s.bone='neck'
        for j in range(7):
            q=x*(.126+.024*sin(j*.71))-Y*(.742-.028*j)+Z*(1.49-j*.064)
            plume(s,q,x*.098+Y*.116-Z*(.135+j*.011),.096,milk if j%2 else mint,moss)
        s.bone='barrel'
        for j in range(12):
            q=x*(.256+.035*cos(j*.75))+Y*(.477+.049*(j%4))+Z*(.882+.092*(j//4)+.018*sin(j))
            s.orb(q,.022 if j%3 else .034,moon,7,4)
        s.bone='tail'
        plume(s,(0,.652,.983),x*.065+Y*.29+Z*.158,.098,ivory,mint)
    return steed.skeleton()

def extra_bones(arm,dragon):
    bpy.context.view_layer.objects.active=arm
    bpy.ops.object.mode_set(mode="EDIT")
    bones=arm.data.edit_bones
    def add(name,p,q,parent):
        b=bones.new(name);b.head=p;b.tail=q;b.parent=bones[parent];b.align_roll(Z)
    for h,l in sides:
        u=X*h
        a=u*.29-Y*.353+Z*1.044
        b=u*1.34-Y*.53+Z*1.32 if dragon else u*1.12+Z*.97
        add("Wing"+l,a,b,"barrel")
        add("Fan"+l,b,b+u*1.19+Y*.32,"Wing"+l)
    if dragon:add("chin",(0,-.958,1.43),(0,-1.424,1.28),"head")
    add("whip",(0,1.5,.8),(0,2.02,.94),"brush")
    bpy.ops.object.mode_set(mode="OBJECT")
    return arm

def tail(s,dragon):
    shade=shadow if dragon else coalblue
    c=chili if dragon else lagoon
    glow=lava if dragon else sky
    for j,b in enumerate(['tail','brush','whip']):
        s.bone=b
        p=V([(0,.56,.924),(0,.938,.82),(0,1.49,.797)][j])
        q=V([(0,.99,.821),(0,1.53,.797),(0,2.06,.945)][j])
        r=[.188,.125,.072,.026][j:j+2]
        s.pipe([p,(p+q)*.5-Z*.024,q],[r[0],sum(r)*.5,r[1]],c,12)
        for k in range(3):
            u=k/3.
            loc=p.lerp(q,u)+Z*(r[0]*(1.-u)+r[1]*u-.032)
            plume(s,loc,Y*.108+Z*(.117-j*.024),.054-j*.008,shade,glow)
    for h,l in sides:
        plume(s,q-Y*.12,X*h*.162+Y*.36+Z*.078,.094,fire if dragon else tide,glow)
        plume(s,q+Y*.021,X*h*.086+Y*.407+Z*.011,.068,glow,gold)
    s.gem(q+Z*.049,.072,Z,glow)

def drake(s):
    steed.bay=chili;steed.roast=shadow;steed.ocean=dark;steed.flax=belly;steed.down=fire
    steed.shanks(s);steed.tack(s)
    s.bone="barrel"
    s.loft([((0,y,z),w,h) for y,z,w,h in [
        (-.935,1.,.1,.13),(-.701,.97,.32,.328),(-.483,.908,.389,.381),(-.219,.855,.334,.318),
        (.155,.883,.302,.287),(.49,.89,.354,.314),(.67,.952,.261,.213),(.895,.969,.102,.099)]],chili,16,Y,X)
    for j in range(8):
        s.orb((0,-.683+j*.164,.692-.044*sin(j*.55)),(.273,.17,.116),belly if j%2 else 'ea8b39',12,6)
    s.bone="neck"
    s.pipe([(0,-.492,1.),(0,-.723,1.083),(0,-.89,1.383),(0,-.967,1.534)],[.29,.31,.231,.198],chili,16)
    for j in range(6):
        q=V((0,-.924-.038*j,.9+.087*j))
        s.orb(q,(.206-.01*j,.104,.102),belly if j%2 else 'ffd075',11,5)
        plume(s,q+Y*.489+Z*.145,Y*.12+Z*.141,.072,shadow,fire)
    s.gem((0,-1.041,1.107),.147,-Y,lava)
    s.bone="head"
    s.loft([((0,y,z),r,h) for y,z,r,h in [
        (-.731,1.492,.148,.148),(-.938,1.543,.349,.296),(-1.123,1.546,.316,.247),
        (-1.246,1.484,.218,.136),(-1.381,1.445,.233,.138),(-1.506,1.452,.226,.133),(-1.575,1.43,.154,.096)]],chili,16,None,X,e=.8)
    s.gem((0,-1.19,1.741),.104,(0,-.73,.7),lava)
    for a,l in sides:
        x=X*a
        s.bone='head'
        q=x*.231-Y*.94+Z*1.706
        s.pipe([q,q+x*.126+Y*.156+Z*.116,q+x*.212+Y*.373+Z*.17,q+x*.208+Y*.514+Z*.298],
               [.118,.091,.052,.003],[shadow,belly,ivory,milk],10)
        s.rod(q+x*.044+Y*.062+Z*.048,q+x*.071+Y*.092+Z*.072,.122,gold)
        for k in range(3):
            p=x*.247-Y*.958+Z*(1.641-.105*k)
            plume(s,p,x*(.276-k*.027)+Y*.251+Z*(.084-.106*k),.105,fire,belly)
        p=x*.28-Y*1.119+Z*1.562
        eye(s,p,x-Y*.76,.1,core)
        s.pipe([p+x*.122+Y*.161+Z*.158,p+x*.035+Z*.123,p-x*.089-Y*.114+Z*.043],
               [.011,.076,.046],shadow,9)
        s.orb(x*.128-Y*1.528+Z*1.529,(.048,.035,.032),ink,9,5)
        s.pipe([x*.21-Y*1.482+Z*1.361,x*.186-Y*1.451+Z*1.235],[.047,.003],ivory)
        for j in range(3):
            p=x*(.278+.032*sin(j))-Y*.545+Z*(.81+.089*j)
            plume(s,p,x*.17+Y*.14+Z*.105,.082,shadow,fire)
        for kind,hip,knee,ankle,b in steed.legs:
            s.bone=kind+'Foot'+l
            p=x*.184+Y*ankle[0]+Z*.075
            for j in [-1,0,1]:
                q=p+X*.056*j
                s.pipe([q,q-Y*.103+Z*.012,q-Y*(.213-.045*abs(j))-Z*.061],[.049,.045,.005],[shadow,ivory,milk],7)
    s.bone="chin"
    s.orb((0,-1.294,1.315),(.206,.273,.078),shadow,14,6)
    s.orb((0,-1.308,1.267),(.202,.261,.077),belly,14,6)
    tail(s,True)
    for h,l in sides:
        x=X*h
        a=x*.275-Y*.353+Z*1.044
        b=x*1.34-Y*.53+Z*1.32
        s.bone="Wing"+l
        elbow=x*.75-Y*.153+Z*1.18
        s.pipe([a,elbow,b],[.151,.12,.093],shadow,11)
        s.rod(mix(a,elbow,.41),mix(a,elbow,.61),.151,brass)
        s.gem(elbow+Z*.102,.084,Z,lava)
        # Fluted membranes. A rib is shared by the two adjacent cloth panels.
        tips=[x*.34+Y*.66+Z*.899,x*.741+Y*.958+Z*.995,x*1.373+Y*1.347+Z*.933,
              x*1.972+Y*1.149+Z*.971,x*2.586+Y*.72+Z*1.055,x*3.15+Y*.154+Z*1.264]
        roots=[a,elbow,b,b,b,b]
        for j in range(len(tips)-1):
            last=None
            for n in range(11):
                u=n/10.
                s.bone=('Wing' if j<1 or (j==1 and n<6) else 'Fan')+l
                start=roots[j].lerp(roots[j+1],u)
                end=tips[j].lerp(tips[j+1],u)-Y*.196*sin(pi*u)
                row=[]
                for k in range(10):
                    t=k/9.
                    v=start.lerp(end,t)+Z*(.132*sin(t*pi)-.068*sin(u*pi)*t)
                    c=gold if k==9 else ('ff9331' if k==8 else ('e54729' if (j+n)%4 else 'f5562b'))
                    row.append(s.pt(v,c,.81+.22*sin(t*2.24)+.15*sin(u*pi)))
                if last:s.link(last,row,False,True)
                last=row
        for j in range(6):
            s.bone=('Wing' if j<2 else 'Fan')+l
            root=roots[j];tip=tips[j];mid=root.lerp(tip,.49)+Z*.133
            s.pipe([root,mid,tip,tip+Y*.089-Z*.03],[.075,.045,.021,.003],[shadow,shadow,brass,ivory],8)
            if j>=2:
                for k in range(3):
                    p=root.lerp(tip,.44+.14*k)+Z*.128
                    s.orb(p,(.041,.043,.042),lava,6,4)
        s.pipe([b,b-Y*.105+Z*.125,b-Y*.207+Z*.162],[.081,.045,.003],ivory)
    return extra_bones(steed.skeleton(),True)

def ray(s):
    steed.ocean='124865'
    steed.tack(s)
    s.bone='barrel'
    body=[(-1.294,.84,.087,.053),(-1.18,.882,.489,.171),(-.751,.86,.602,.275),
          (-.311,.857,.57,.306),(.15,.841,.481,.301),(.511,.84,.357,.226),(.819,.847,.153,.123)]
    s.loft([((0,y,z),w,h) for y,z,w,h in body],lagoon,18,Y,X)
    s.loft([((0,y,z-h*.49),w*.943,h*.611) for y,z,w,h in body],mint,18,Y,X)
    for j in range(4):
        s.orb((0,-1.211+j*.046,.914+j*.046),(.039+.019*j,.041,.046),sky,7,4)
    for h,l in sides:
        x=X*h
        s.bone='barrel'
        p=x*.421-Y*1.038+Z*.92
        eye(s,p,x-Y*.86,.119,sky)
        s.pipe([p-Y*.08+Z*.116,p+x*.075+Y*.046+Z*.141,p+x*.33+Y*.28+Z*.124],
               [.022,.06,.004],gold)
        # Two curled cephalic fins and narrow bars of light below the eyes.
        path=[x*.313-Y*1.124+Z*.853,x*.391-Y*1.402+Z*.799,
              x*.562-Y*1.613+Z*.862,x*.65-Y*1.61+Z*1.037,x*.624-Y*1.499+Z*1.124]
        s.pipe(path,[.14,.115,.076,.048,.005],[coalblue,lagoon,tide,sky,moon],12)
        for j in range(4):
            q=x*.474-Y*(.86-j*.115)+Z*.825
            s.pipe([q+Z*.05,q+x*.116,q+x*.092+Y*.082-Z*.087],[.028,.019,.009],sky,7)
        # Rippling swept fins, scored with paired crescent bands and pearl spots.
        sections=[(.31,-1.09,.76,.87,.159),(.56,-.92,.92,.862,.127),(.91,-.65,1.04,.916,.096),
                  (1.12,-.51,1.14,.961,.091),(1.45,-.215,1.084,1.,.062),
                  (1.77,.07,.97,1.105,.048),(2.037,.342,.786,1.26,.037),(2.19,.633,.664,1.402,.013)]
        last=None
        for k,(span,front,back,z,width) in enumerate(sections):
            s.bone=('Wing' if k<=3 else 'Fan')+l
            row=[]
            for m in range(28):
                t=m*TAU/28
                v=x*span+Y*mix((0,front,0),(0,back,0),.5-.5*cos(t)).y+Z*(z+width*sin(t)+.06*cos(t))
                c=(gold if m in [0,14] else (sky if m in [1,10] else (tide if m in [3,4,11] else (iris if m in [7,12] else coalblue)))) if m<=14 else mint
                row.append(s.pt(v,c,.96+.15*sin(t)))
            if last:s.link(last,row,False)
            last=row
            if k in [0,7]:continue
            for f in [.37,.48,.58]:
                q=x*span+Y*(front*(1-f)+back*f)+Z*(z+width+.06*(1.-2*f))
                s.orb(q,(.042,.057,.017),sky if f!=.48 else gold,7,4)
    tail(s,False)
    return extra_bones(steed.skeleton(),False)

def flight(anim,key):
    # Retain the articulated ground contacts, then layer a delayed outer wing
    # over the shoulder stroke. The dragon also has a separate gliding pose.
    dragon=key=='drake'
    class Adapter:
        def clip(self,name,n,bones,moves):
            if name=='Leap':return
            if not dragon and name!='Idle':return
            compose(name,n,bones,moves)
    def compose(name,n,bones,moves):
        flying=name in ['Leap','Glide']
        beat=name=='Leap'
        def add(b,x=0.,y=0.,z=0.):
            bones.setdefault(b,[]).append((i,(x,y,z)))
        if flying or not dragon:
            moves={'barrel':[]}
            bones.clear()
        for k in ['tail','brush','whip']:bones.pop(k,None)
        for i in range(n+1):
            t=TAU*i/n
            if flying or not dragon:
                a=.096 if beat else .035
                moves['barrel'].append((i,(0,0,-a*cos(t))))
                add('barrel',2.6*sin(t-.43),2.32*sin(t))
                add('neck',-4.6+3.1*sin(t+.66))
                add('head',5.6+1.31*cos(t))
            add('tail',2.7*sin(t),0,7.*cos(t))
            add('brush',5.1*sin(t-.81),0,9.*cos(t-.88))
            add('whip',8.*sin(t-1.6),0,11.*cos(t-1.62))
            if dragon:add('chin',3.7+3.6*sin(t))
            for h,l in sides:
                if flying and dragon:
                    for pair,phi in [('fore',-54.),('hind',-45.)]:
                        add(pair+l,phi+3.*sin(t))
                        add(pair+'Cannon'+l,61. if pair=='fore' else 12.)
                        add(pair+'Foot'+l,48.)
                if not dragon:
                    add('Wing'+l,0,-h*(2.+(17. if beat else 7.)*cos(t)),0)
                    add('Fan'+l,0,-h*(22. if beat else 12.)*cos(t-1.34),0)
                elif flying:
                    add('Wing'+l,0,-h*((35.*cos(t)+6.) if beat else 5.*cos(t)),h*7.)
                    add('Fan'+l,0,h*((15.-26.*cos(t-1.18)) if beat else 6.*sin(t)),h*7.)
                else:
                    add('Wing'+l,0,-h*(31.+2.*sin(t)),h*42.)
                    add('Fan'+l,0,h*(72.+2.2*sin(t-.7)),h*34.)
        anim.clip(name,n,bones,moves=moves)
    steed.motions(Adapter())
    compose('Leap',19 if dragon else 27,{}, {})
    compose('Glide',56,{}, {})

def jet():
    # A double bellows with a central star sapphire and two live exhausts.
    rigkit.reset()
    s=Sculpt()
    s.block((0,.348,.984),(.598,.292,.54),leather,.053)
    s.block((0,.512,.991),(.46,.142,.426),dark,.044)
    s.gem((0,.604,1.005),.191,Y,teal)
    for j in range(12):
        u=X*cos(j*TAU/12)+Z*sin(j*TAU/12)
        s.rod(Y*.626+Z*1.005+u*.171,Y*.626+Z*1.005+u*.212,.022,gold,7)
    for h,label in sides:
        x=X*h
        p=x*.316+Y*.425+Z*1.011
        s.pipe([p+Z*z for z in [-.38,-.327,-.252,-.19,.087,.207,.274,.31]],
               [.162,.147,.103,.131,.147,.135,.095,.036],
               [brass,iron,bronze,dark,'316272',brass,gold,core],14)
        for i,z in enumerate([-.345,-.243,-.186,-.116,.141,.205,.245]):
            radius=[.158,.135,.142,.145,.153,.151,.127][i]
            s.rod(p+Z*z,p+Z*(z+.029),radius,teal if i in (1,5) else brass,14)
        s.pipe([p+Z*.119,p+x*.148+Z*.018,p+x*.177-Z*.085,p-Z*.155],.024,bronze,8)
        for n in range(3):
            s.pipe([p+Z*.11,p+x*(.183+n*.019)+Z*(.195-n*.094),p+x*(.317-n*.043)+Z*(.29-n*.137)],
                   [.037,.064,.009],gold if n==0 else chili,6,smooth=False)
        s.gem(p+Y*.133,.074,Y,core)
    objects=[s.mesh("Bellows",ao=.086)]
    for h,label in sides:
        s=Sculpt()
        p=X*(.316*h)+Y*.425+Z*.637
        s.pipe([p,p-Z*.11,p-Z*.29,p-Z*.57],[.121,.133,.078,.003],[sky,teal,'!3c97ff',teal],9)
        for j in [-1,1]:plume(s,p+X*.061*j,X*.036*j-Z*.429,.051,sky,teal)
        objects.append(s.mesh('Flame'+label,ao=0.))
    publish('kiln_ride_jet',objects)

def build(key):
    if key=='jet':return jet()
    rigkit.reset()
    s=Sculpt();s.rein_weights=[]
    arm=globals()[key](s)
    model=s.mesh('Voyager_'+key,arm,.139)
    motion=Animator(arm)
    if key=='hart':steed.motions(motion)
    else:flight(motion,key)
    publish('kiln_ride_'+key,[arm,model])

if __name__=='__main__':
    names=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
    for name in names or ['hart','drake','ray','jet']:build(name)
