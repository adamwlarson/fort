"""Three harvestable trees for the Vale. Rigid animation plus painted, wind-swept tips."""
from sculpt import *

def ray(a):
    return V((cos(a),sin(a),0))

def build(kind):
    rigkit.reset()
    s=Sculpt()
    rng=s.rng
    rand=rng.uniform
    pine=kind=='pine_tree'
    birch=kind=='birch_tree'
    h=7.85 if pine else 6.62 if birch else 6.24
    width=.235 if pine else .168 if birch else .36
    bark='624134' if pine else 'f3d9af' if birch else '684433'
    dark='402e32' if not birch else '776155'
    def trunk(t):
        if pine:return V((.15*t*t,.07*sin(t*7),t*h))
        if birch:return V((.59*t-.15*sin(t*6),.16*sin(t*6),t*h))
        return V((.31*sin(t*8.2)-.22*sin(t*4),.20*sin(t*9.4),t*h))
    # A twisting bole with flutes, vertical strokes and spreading buttresses.
    last=[]
    for t,k,light in [(-.052,1.63,.55),(.025,1.48,.68),(.07,1.22,.8),(.18,1.,1.),(.28,.91,1.08),(.39,.79,.93),(.52,.61,.88),(.74,.40,.8),(.91,.23,.83),(1.,.031,.7)]:
        row=[]
        for j in range(14):
            a=j*TAU/14+.29*sin(t*5)
            r=width*k*(1.0+.078*sin(j*12.91)+.09*(j%2))
            row.append(s.pt(trunk(t)+ray(a)*r,bark,light*(.8+.29*(j%2)+.08*cos(j*2.7))))
        if last:s.link(last,row,False)
        last=row
    for j in range(8):
        d=ray(j*2.4)
        s.pipe([trunk(.18),trunk(.068)+d*width*.67,d*width*1.72+Z*.095,d*width*rand(2.2,3.7)-Z*.055],[width*.22,width*.65,width*.49,.017],tint(bark,rand(.69,.98)),6,smooth=False)
    if birch:
        for j in range(28):
            a=j*2.4
            t=rand(.019,.69)
            s.pipe([trunk(t)+ray(a+u)*width*(1.08-t*.84)+Z*u*.035 for u in [-.68,0,.41]],[.004,rand(.012,.048),.003],dark,4)
    else:
        for i in range(16):
            d=ray(i*2.4)
            t=rand(.045,.34)
            s.pipe([trunk(v)+d*width*(1.28-v*1.4) for v in (t,t+.036,t+.11)],[.005,.038,.005],tint(bark,rand(.52,1.32)),4)
    def leaf(o,tip,u,w,color,fold):
        # Blade folds catch sunlight while the whole spray reads as a broad brush stroke.
        p=mix(o,tip,.47)
        a,b,c,d,e=[s.pt(q,'*'+color,g) for q,g in [(o,.67),(p-u*w,.95),(tip,1.18),(p+u*w,.89),(p+Z*fold,1.08)]]
        s.face([a,b,e]);s.face([e,b,c]);s.face([e,c,d]);s.face([a,e,d])
    if pine:
        # Drooping fronds with gaps between whorls. Never a solid skirt.
        for j in range(10):
            t=.229+.078*j
            w=(1.05-t)**.74*2.23
            n=8 if j<5 else 6
            for k in range(n):
                a=TAU*k/n+j*2.39+rand(-.21,.21)
                d=ray(a);u=Z.cross(d)
                start=trunk(t+rand(-.029,.028))
                reach=w*rand(.68,1.07)
                fall=rand(.16,.46)*reach
                c=tint(['215451','255b50','246458','2b6856','397b60','33785c','458962','508e67','63a46e','84b971'][j],rand(.88,1.08))
                def limb(f):
                    return start+d*reach*f-Z*(fall*f+.13*sin(f*pi))
                if j<6:s.pipe([start,limb(.55),limb(.97)],[.073,.037,.008],bark,5,smooth=False)
                for l in range(4):
                    f=.12+l*.205
                    span=min(.51,w*.46)*(1.1-l*.16)
                    for side in [-1,1]:
                        origin=limb(f)+Z*.103
                        tip=limb(f+.235)+u*(span*side*rand(.8,1.2))-Z*rand(.025,.225)
                        leaf(origin,tip,(d-u*side).normalized(),.30*span,tint(c,rand(.84,1.16)),.129)
                        leaf(mix(origin,tip,.44)+Z*.048,tip+d*.165-Z*.092,u,span*.211,c,.039)
                    leaf(limb(f),limb(f+.37)+Z*rand(.035,.22),u,span*.67,tint(c,1.14),.167)
        for i in range(7):
            leaf(trunk(.895),trunk(1.05)+ray(i*2.4)*.097,ray(i*2.4+1.57),.179,'92b966',.04)
    else:
        # Uneven branches carry layered banks of sunlit leaves, with a cool underside.
        for i in range(12):
            t=.244+.059*i
            d=ray(i*2.4)
            u=Z.cross(d)
            start=trunk(t)
            reach=(2.37-1.93*t)*(.68 if birch else 1.)*rand(.76,1.28)
            end=start+d*reach+Z*rand(.88,1.64)
            if i==11:end=trunk(1.)
            elbow=mix(start,end,.49)-Z*.29+u*rand(-.27,.27)
            s.pipe([start,mix(start,elbow,.45)+Z*.076,elbow,mix(elbow,end,.62)+u*.21,end],[width*.68,width*.51,width*.36,.068,.022],bark,7,smooth=False)
            for j in [0,1,-1]:
                p=end if not j else mix(elbow,end,.77)+u*j*rand(.45,.91)+Z*rand(-.19,.32)
                r=rand(.79,1.28)*(1 if not j else .68)*(.71 if birch else 1.)
                if j:s.pipe([elbow,mix(elbow,p,.73)-Z*.23,p],[.097,.042,.016],bark,5)
                shade=rand(.85,1.09)*(.88+.26*t)
                colors=['843c28','bf5a23','e7942d','ffbd39','ffdd66'] if birch else ['143b39','245737','417b3c','71a73e','a9cb4d']
                phase=rand(0,6.28)
                last=[]
                for layer,(z,rad) in enumerate([(-.45,.28),(-.24,.89),(.003,1.),(.29,.73),(.5,.22)]):
                    row=[]
                    for k in range(9):
                        a=TAU*k/9+phase+.09*layer
                        q=p+V((cos(a),sin(a)*.84,0))*rad*r*rand(.83,1.16)+Z*(z+rand(-.12,.12))*r
                        row.append(s.pt(q,'*'+colors[layer],shade*rand(.86,1.08)))
                    if last:s.link(last,row,True)
                    else:s.face(row[::-1])
                    last=row
                s.face(last)
                for k in range(13):
                    a=k*2.399+phase
                    v=ray(a);ux=Z.cross(v)
                    b=rand(-.21,.47)
                    q=p+v*r*(.74-max(b,0)*.57)+Z*(b*r)
                    light=colors[4 if b>.23 else (3 if b>-.08 else 2)]
                    for side in [-1,0,1]:
                        tip=q+v*r*rand(.26,.5)+ux*r*.223*side+Z*r*(.21*b-rand(.07,.32) if birch else rand(-.16,.16))
                        leaf(q,tip,ux-d*.05,r*rand(.088,.17),tint(light,rand(.83,1.11)*shade),.068)
    animate(kind,s)

def animate(kind,s):
    obj=s.mesh('Boughs',ao=0)
    obj.animation_data_create()
    def clip(name,keys):
        action=bpy.data.actions.new(name)
        obj.animation_data.action=action
        for frame,pitch,lean in keys:
            obj.rotation_euler=(radians(pitch),radians(lean),0.)
            obj.keyframe_insert('rotation_euler',frame=1+frame)
        track=obj.animation_data.nla_tracks.new()
        track.name=name
        track.strips.new(name,1,action)
        obj.animation_data.action=None
        obj.rotation_euler=(0.,0.,0.)
    clip('Idle',[(0,0,-.26),(28,.41,.36),(52,.125,.32),(74,-.16,-.11),(104,0,-.26)])
    clip('Hit',[(0,0,0),(2,1,4),(6,-1,-2),(10,0,0)])
    clip('Destruction',[(0,0,0),(6,2,-10),(15,6,-59),(20,7,-90),(23,7,-86)])
    publish('kiln_'+kind,[obj])
