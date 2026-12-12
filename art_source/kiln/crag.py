"""Fort 38 layered slate outcrop. Blender -b --factory-startup -P art_source/kiln/crag.py"""
import os,sys
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from sculpt import *

# The main seam runs along X. Exposed faces look along game +Z (Blender -Y).
# Each shoulder breaks at a different height relative to the central rock.
shadow='333043'; slate='4f5461'; steel='687489'; quartz='9496a1'
lichen='5b813f'; alpine='8dac47'; turf='426147'
s=Sculpt()
rand=s.rng.uniform

def strata(x,y,h,w,b,n,lean,chip,green,side):
    base=V((x,y,-.41))
    push=V((lean,side,0))
    mats=[shadow,slate,steel,'75788a',quartz]
    rows=[(0,.89,shadow,.72),(.23,1.05,slate,.92),
          (chip-.052,1.02,steel,1.),(chip,.85,'8e90a2',1.15),
          (chip+.012,.87,shadow,.83),(chip+.18,.94,mats[int(rand(1,4))],.95),
          (.899,.92,steel,1.12),(.98,.81,quartz,.91),(1,.68,quartz,1.13)]
    if green:
        rows[-2:]=[(.963,.84,turf,.89),(.988,.91,lichen,.98),(1,.75,alpine,1.04)]
    if h<3.0:rows=[rows[i] for i in range(len(rows)) if i not in (1,5)]
    angle=rand(.03,.51)
    tilt=rand(-.15,.16)
    prev=[]
    for k,(z,r,c,shade) in enumerate(rows):
        row=[]
        for i in range(n):
            a=i*TAU/n+angle
            q=V((cos(a)*w,sin(a)*b,0))*r*rand(.95,1.03)
            pos=base+Z*(z*(h+.41)+q.x*tilt+rand(-.031,.031))+push*z+q
            row.append(s.pt(pos,c,shade*(.89+.17*(i%2))))
        if prev:s.link(prev,row,False)
        else:s.face(row[::-1])
        prev=row
    s.face(prev)

def hummock(p,w,h,c):
    s.loft([(p-Z*.45,w,w*.8,.63),(p+Z*h*.5,w*.93,w*.69,.91),
            (p+X*rand(-.12,.12)+Z*h,w*.63,w*.59,1.01)],
           [slate,steel,c],5,smooth=False)

def grass(p,k,color):
    for i in range(k):
        d=V((rand(-.17,.17),rand(-.12,.12),0))
        e=V((d.y,-d.x,0)).normalized()*.054
        s.face([s.pt(p-e,turf),s.pt(p+e,lichen),s.pt(p+d+Z*rand(.13,.37),color)])

def saxifrage(p,c):
    bud=p+Z*rand(.161,.25)
    s.pipe([p-Z*.031,bud],[.021,.011],lichen,3)
    core=s.pt(bud+Z*.034,'fcca3a')
    for i in range(5):
        a=TAU*i/5
        d=X*cos(a)+Y*sin(a)
        t=Z.cross(d)
        s.face([core,s.pt(bud+d*.104+t*.044,c),s.pt(bud+d*.104-t*.044,c)])

def build():
    for x,y,h,w,b,lean,tilt,green in [
        (-2.98,.05,1.26,.82,.87,-.15,.23,True),
        (-2.27,.16,2.48,.88,.96,.21,.12,False),
        (-1.43,.11,3.79,.91,1.01,.03,.24,True),
        (-.44,.18,4.72,1.05,.98,.16,.27,False),
        (.47,.12,5.19,.88,1.04,-.27,.19,True),
        (1.42,.18,3.48,.9,.88,.15,.29,False),
        (2.34,.06,2.69,.86,.91,-.26,.12,True),
        (3.05,.13,1.42,.74,.89,.05,.22,False)]:
        strata(x,y,h,w,b,5,lean,rand(.39,.67),green,tilt)
        if green:
            p=V((x+lean,y+tilt,h))
            for sign in [-1,1]:
                q=p+X*sign*.21-Y*.22
                grass(q-Z*.057,4,'bad75d')
                if sign==1 and h<4:saxifrage(q,'fff2c7')
    # The second fault line slumps forward into low, grassy balconies.
    for x,h,w in [(-1.86,1.18,.71),(-.76,2.21,.69),(.51,2.86,.8),(1.73,1.52,.75)]:
        strata(x,-.92,h,w,.49,5,.21,.48,True,.17)
        p=V((x+.21,-.75,h))
        grass(p-X*.26-Z*.033,4,'d0d86a')
        for j in range(2):saxifrage(p+X*.16*j,'ffe9b1' if j else 'e486ed')
    for i in range(9):
        x=-3.31+i*.83
        p=V((x,-1.06 if i%3 else .96,.023))
        hummock(p,rand(.34,.56),rand(.39,.86),[alpine,quartz,'868fa1'][i%3])
    # Preserve the old convex hull's dimensions, independent of chip jitter.
    for p in s.v:
        p.x=max(-3.788,min(p.x,3.788))
        p.y=max(-1.426,min(p.y,1.433))
        p.z=min(p.z,5.26)
    print('triangles',sum(len(f)-2 for f in s.f))
    rigkit.reset()
    publish('kiln_crag',[s.mesh('Crown_crag',ao=.278)])

if __name__=='__main__':build()
