"""Baked locomotion for the keepers. Blender +Z up, -Y forward, dimensions in metres."""
from math import atan2, acos, cos, degrees, hypot, pi, sin, radians
from mathutils import Euler
from rigkit import Animator
from biped import setup_neutral
from build_dwarves import DWARVES


def cycle(points, phase):
    """Closed, nonuniform Hermite curve for ground contacts and rounded recovery arcs."""
    phase %= 1.
    i = max(j for j, point in enumerate(points) if point[0] <= phase)
    n = len(points)
    a, b, c, d = (points[j % n] for j in range(i-1, i+3))
    x0, x1 = b[0], c[0] + int(i+1 >= n)
    length = x1 - x0
    t = (phase - x0) / length
    for j in range(1, len(b)):
        left = (c[j]-a[j]) * length / (x1 - a[0] + int(i == 0))
        right = (d[j]-b[j]) * length / (d[0] - x0 + int(i+2 >= n))
        yield b[j] + (c[j]-b[j])*t*t*(3-2*t) + left*t*(1-t)**2 - right*t*t*(1-t)


def hinge(hip, knee, ankle, reach, drop, bend=1):
    """Solve two rigid segments in the sagittal plane, retaining rest joint angles."""
    def vector(a, b):
        y, z = b[0]-a[0], a[1]-b[1]
        return hypot(y, z), atan2(y, z)

    upper, rest_a = vector(hip, knee)
    lower, rest_b = vector(knee, ankle)
    radius = min(upper+lower-.0002, max(abs(upper-lower)+.0002, hypot(reach, drop)))
    angle = atan2(reach, drop)
    alpha = angle - bend * acos((radius*radius+upper*upper-lower*lower)/(2*radius*upper))
    beta = angle + bend * acos((radius*radius+lower*lower-upper*upper)/(2*radius*lower))
    thigh = degrees(alpha - rest_a)
    return thigh, degrees(beta - rest_b) - thigh


def gait(anim, joints, clip, length, stride, lean, recoil, swing):
    aiming = clip == 'March'
    sprint = clip == 'Run'
    bones = {}
    roots = []
    hip, knee, ankle = [joints[name][1:] for name in ('hip','knee','ankle')]
    scale = (hip[1]-ankle[1]) / .36
    stretch = 1.09 if sprint else .81 if aiming else 1.
    # A grounded phase travels at the same rate as the character. The rear heel
    # then rolls up, the knee passes under the chest and the boot reaches forward.
    contact = .36 * stretch * scale / stride
    path = [
        (0., -.136, .019, -8.),
        (contact*.4, .008, .0, 0.),
        (contact*.76, .138, .033, 9.),
        (contact, .224, .084, 23.),
        (.24, .287, .164, 43.),
        (.36, .252, .205 if sprint else .165, 49.),
        (.51, .106, .164 if sprint else .142, 34.),
        (.67, -.106, .127 if sprint else .09, 11.),
        (.79, -.206, .114 if sprint else .084, -6.),
        (.91, -.222, .076, -15.),
    ]
    def put(bone, x=0, y=0, z=0):
        bones.setdefault(bone, []).append((i, (x,y,z)))
    for i in range(length+1):
        t = i/length
        phase = 2*pi*t
        load = cos(2*phase-.78)
        thrust = sin(2*phase-.8)
        twist = cos(phase+.16)
        sway = sin(phase+.72)
        dz = (-.040 - recoil*load) * scale
        roots.append((i, (.006*sway, .006*thrust, dz)))
        turn = -(4. if sprint else 3.)*twist
        put("pelvis", 0., 0., turn)
        if aiming:
            put("spine", 5.+load, 0., -10.-turn)
            put("chest", 0, 0, -8.)
            put("head", -3.-load, 0, 16.)
            put("upper_arm.R", -78+load, 0, -10)
            put("upper_arm.L", -60+load, 0, 40)
            put("forearm.R", -10)
            put("forearm.L", -46)
        else:
            # Counter-rotate about Z instead of rocking the whole torso side to side.
            shoulders = (6.6 if sprint else 4.1)*cos(phase+.38)
            put("spine", lean*.66 + 1.3*load, -.7*sway, shoulders*.6-turn)
            put("chest", lean*.34 + .7*load, .55*sway, shoulders*.4)
            put("neck", -lean*.45-load, 0, -.35*shoulders)
            put("head", -lean*.42-load+.65*thrust, 0, -.6*shoulders)
        for suffix, offset, sign in (('.R',0,1),('.L',.5,-1)):
            y, lift, pitch = cycle(path,t+offset)
            reach = y*scale*stretch - sign*joints['hip'][0]*sin(radians(turn)) - .006*thrust
            drop = hip[1] + dz - ankle[1] - lift*scale
            thigh, shin = hinge(hip, knee, ankle, reach, drop)
            put('thigh'+suffix, thigh, 2.6*sign, -turn)
            put('shin'+suffix, shin)
            put('foot'+suffix, pitch-thigh-shin, -2.6*sign)
            if not aiming:
                # The loaded hand carries the tool clear of the beard, the free arm drives.
                drive = cos(phase+.30)*sign
                power = swing*(.63 if sign == 1 else 1.)
                put("upper_arm"+suffix, power*drive - lean*.58, -4.*sign, 2.*sign)
                put("forearm"+suffix, -(32. if sprint else 18.) + drive*11.)
                put("hand"+suffix, 6.-drive*power*.36, 0, 3*sign)
    anim.clip(clip, length, bones, moves={'root': roots})


def mounted(anim):
    # Open the hips and point the boots out over the saddle cloth. Use the same
    # seat in mounted work clips so switching actions never pulls a foot inward.
    for suffix, sign in (('.R',1),('.L',-1)):
        for bone, rotation in [('thigh',(-62,-19*sign,26*sign)),
                               ('shin',(65,0,0)),('foot',(-5,12*sign,-18*sign))]:
            name = bone+suffix
            pb = anim.arm.pose.bones[name]
            q = anim._basis(name,Euler(tuple(map(radians,rotation))).to_quaternion())
            for track in anim.arm.animation_data.nla_tracks:
                if not track.name.startswith('Ride'): continue
                action = track.strips[0].action
                anim.arm.animation_data.action = action
                pb.rotation_quaternion = q
                for f in (1,action.frame_range[1]): pb.keyframe_insert("rotation_quaternion",frame=f)
                anim.arm.animation_data.action = None
                pb.rotation_quaternion.identity()


def restyle(arm, name):
    joints = DWARVES[name]['p']
    anim = Animator(arm)
    setup_neutral(anim, joints)
    tracks = arm.animation_data.nla_tracks
    for track in list(tracks):
        if track.name in ('Walk','Run','March','Ride'):
            tracks.remove(track)
    gait(anim,joints,'Walk',24,2.56,9.,.014,23.)
    gait(anim,joints,'Run',24,3.16,16.,.025,37.)
    gait(anim,joints,'March',24,2.18,5.,.012,19.)
    for rush in (False, True):
        keys = {}
        for i in range(17):
            p = i*pi/8
            pulse = sin(p)*(.8 if not rush else 2.5)
            tilt = 12. if rush else 5.
            for name, value in {
                "spine":(tilt+pulse,0,0), "head":(-tilt*.73-pulse*.86,0,0),
                "upper_arm.R":(-7.-pulse,-5,0), "upper_arm.L":(-29.-pulse,1,14),
                "forearm.R":(-25.+pulse,0,0), "forearm.L":(-45.+pulse,0,0),
            }.items():
                keys.setdefault(name,[]).append((i,value))
        anim.clip("Ride_Rush" if rush else "Ride",16,keys)
    mounted(anim)
