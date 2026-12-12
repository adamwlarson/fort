"""Fort 39. Run Blender with -b --factory-startup -P art_source/kiln/roads.py."""
import os, sys
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import realms as r
from realms import O,X,Y,Z,TAU,cos,sin,body,rod,ring,drop,origin_angle,blade

gold='*e4ac4b'
bronze='*9c5733'
pine='166361'
wood='693529'
clay='bd4f33'
slate='243550'
cream='ffdb96'
glass='!ffc054'
mint='!41efde'

def foot():
    body(O,[(-.32,.47,.55),(.09,.47,.76),(.2,.41,1.1),(.24,.33,.95)],'536079',8)
    body(Z*.23,[(0,.33,.8),(.06,.37,1.1),(.12,.33,.85)],gold,8)
    for i in range(8):
        a,t=origin_angle(i,8)
        blade(a*.39,a*.48+Z*.22,a*.6+Z*(.18+.1*(i%3)),t*.09,pine)

def lamp(lit):
    foot()
    body(Z*.28,[(0,.25,.5),(.3,.18,.89),(.97,.13,1.2),(1.18,.32,.95)],wood,8)
    for z,rad in ((.39,.23),(1.21,.19),(1.48,.42),(2.21,.43)):
        body(Z*z,[(0,rad,.75),(.045,rad+.036,1.1),(.105,rad,.94)],gold,8)
    body(O,[(1.56,.32,.64),(2.13,.411,1.14),(2.25,.37,.94)],glass if lit else '29747a',8)
    for i in range(8):
        a,t=origin_angle(i,8)
        rod(a*.34+Z*1.54,a*.407+Z*2.25,.034,.042,bronze)
        if not i%2:
            drop(a*.389+Z*1.92,a,.11,cream if lit else mint)
            drop(a*.49+Z*2.13,Z,.09,glass)
    body(Z*2.31,[(0,.59,.7),(.089,.61,1.1),(.18,.36,.87),(.46,.1,1.2)],pine,8)
    ring(Z*2.36,Z,.612,.055,gold,8)
    drop(Z*2.79,Z,.128,gold)
    for i in range(4):
        a,t=origin_angle(i,4)
        r.s.gem(a*.226+Z*.64,.07,a,mint,gold)

def note(i):
    foot()
    c=(glass,mint,'!ff71a4')[i]
    body(O,[(.33,.26,.72),(.62,.35,1),(.72,.22,.85)],slate,8)
    for d in (-1,1):
        x=d*X
        rod(Z*.48+x*.16,Z*1.14+x*.51,.16,.085,gold,5)
        rod(Z*1.14+x*.51,Z*1.79+x*.59,.1,.042,gold,5)
        drop(Z*1.82+x*.59,Z,.08,c)
    ring(Z*1.27,-Y,.509,.063,gold,12)
    ring(Z*1.27,Y,.429,.028,c,12)
    drop(Z*1.27,Z,.21,c,6)
    for j in range(i+1):
        drop(Z*2.05+X*(j-i*.5)*.218,Z,.074,c)
    r.s.gem(Z*.53-Y*.32,.126,-Y,c,gold)

def sprite():
    # A hovering gilded moth with crescent wing tips and two antennae.
    p=Z*.12
    r.s.orb(p,(.217,.205,.27),pine)
    r.s.gem(p-Y*.186,.129,-Y,glass,gold)
    r.s.orb(p+Z*.306,(.244,.209,.21),gold)
    r.s.orb(p+Z*.286-Y*.11,(.222,.16,.159),slate)
    for side in (-1,1):
        x=X*side
        r.s.orb(p+Z*.303-Y*.263+x*.087,(.029,.016,.049),mint,8,4)
        rod(p+Z*.478+x*.09,p+Z*.686+x*.237,.018,.01,gold)
        drop(p+Z*.685+x*.237,Z,.041,glass)
        for j in range(3):
            blade(p+x*.1+Z*.2,p+x*.51+Z*(.43-.24*j)+Y*.08,p+x*(.97-.1*j)+Z*(.75-.49*j),Z*.18+Y*.1,(mint,'339594','174768')[j])
        for j in range(3):
            drop(p+x*(.48+.13*j)+Z*(.35+.082*j)-Y*.034,Z,.042,glass)
    drop(p-Z*.23,Z,.089,mint)

def wagon():
    s=r.s
    for j in range(4):
        s.block(Z*(.69+.114*j),(1.38,1.96,.11),(wood,bronze,wood,'91422c')[j])
    for side in [-1,1]:
        for end in [-1,1]:
            p=X*side*.615+Y*end*.891
            rod(p+Z*.62,p+Z*1.9,.056,.044,gold)
            a=X*side*.797+Y*end*.674+Z*.429
            ring(a,X*side,.433,.104,wood,12,.068)
            ring(a+X*.076*side,X*side,.399,.025,gold,12)
            for j in range(8):
                t=TAU*j/8
                rod(a,a+(Z*cos(t)+Y*sin(t))*.36,.036,.028,bronze)
            rod(a-X*side*.16,a+X*side*.133,.11,.063,gold)
        rod(X*.42*side+Z*.63,X*.41*side-Y*1.74+Z*.34,.071,.047,wood)
    for j in range(9):
        y=Y*(j-4)*.256
        c=cream if j%2 else clay
        for d in (-1,1):
            s.block(y+X*d*.415+Z*2.019,(.94,.255,.13),c,tilt=.38*d)
            drop(y+X*d*.834+Z*1.785,Z,.109,c)
    s.block(Z*2.224,(.116,2.42,.102),bronze)
    for end in [-1,1]:
        s.gem(Y*end*.96+Z*.945,.195,Y*end,mint,gold)
        s.block(Y*end*.07+Z*1.328,(.84,.855,.434),pine)
        for j in [-1,1]:
            s.block(X*j*.27+Y*end*.07+Z*1.334,(.069,.898,.469),gold)
    for d in [-1,1]:
        drop(X*d*.615-Y*.92+Z*1.5,Z,.155,glass)

r.draw('trail_wagon',wagon)
r.draw('trail_light',lambda:lamp(True))
r.draw('trail_lamp',lambda:lamp(False))
r.draw('trail_moth',sprite)
for n in range(3):
    r.draw('trail_chime'+str(n),lambda:note(n))
