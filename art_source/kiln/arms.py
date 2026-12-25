"""Fort 54: swings authored from the blade back to the shoulder.

Earlier clips were keyed as joint angles and nobody checked where the axe head went: at contact it
sat 0.3 m in front of the belt, pointing backwards. Here every key says where the fist is, which way
the haft points and which way the edge faces. Arms, off hand and feet are solved to match, so a blow
lands at the same spot for all eight dwarves. Since Fort 57 the fighting itself is in swings.py.

Directions are (side, ahead, up) in metres: +side is the weapon hand.
blender -b --factory-startup -P art_source/kiln/arms.py -- [dwarf_vanguard ...]
"""
import bpy, json, os, sys
from math import acos, atan2, cos, degrees, pi, radians, sin
from mathutils import Euler, Matrix, Quaternion, Vector as V
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', 'rig26')); sys.path.insert(0, HERE)
from sculpt import publish
import rigkit
from rigkit import Animator
from biped import setup_neutral
from build_dwarves import DWARVES
from stride import hinge

FORWARD = V((0, -1, 0))
def bl(t): return V((t[0], -t[1], t[2]))

def curve(keys, f):
    """Hermite through (frame, tuple) keys; a turning point is never overshot."""
    if f <= keys[0][0]: return keys[0][1]
    if f >= keys[-1][0]: return keys[-1][1]
    i = max(j for j, k in enumerate(keys) if k[0] <= f)
    a, b = keys[i], keys[i+1]
    h = b[0]-a[0]; t = (f-a[0])/h
    def tangent(j, c):
        if j <= 0 or j >= len(keys)-1: return 0.
        p, q, r = keys[j-1], keys[j], keys[j+1]
        s, u = (q[1][c]-p[1][c])/(q[0]-p[0]), (r[1][c]-q[1][c])/(r[0]-q[0])
        return 0. if s*u <= 0 else 2*s*u/(s+u)
    out = []
    for c in range(len(a[1])):
        m, n = tangent(i, c)*h, tangent(i+1, c)*h
        out.append((2*t**3-3*t*t+1)*a[1][c]+(t**3-2*t*t+t)*m+(3*t*t-2*t**3)*b[1][c]+(t**3-t*t)*n)
    return tuple(out)

def frame(y, x):
    """Right-handed axes with Y along `y` and X as near `x` as it can be."""
    y = y.normalized(); x = (x-y*x.dot(y)).normalized(); z = x.cross(y)
    return Matrix((x, y, z)).transposed()

class Smith:
    def __init__(self, arm, name):
        self.arm = arm; self.p = DWARVES[name]['p']; self.role = name.split('_')[1]
        self.an = Animator(arm); setup_neutral(self.an, self.p)
        self.rest = {b.name: b.matrix_local.copy() for b in arm.data.bones}
        self.parent = {b.name: b.parent.name if b.parent else None for b in arm.data.bones}
        self.order = [b.name for b in arm.data.bones]
        g = json.load(open(os.path.join(HERE, 'grips.json')))[name]
        self.grip = {'.R': self.held(V(g['grip']), V(g['dir']), V(g['edge']), 'hand.R')}
        flip = lambda v: V((-v[0], v[1], v[2]))
        self.grip['.L'] = self.held(flip(g['grip']), flip(g['dir']), flip(g['edge']), 'hand.L')

    def held(self, at, d, e, hand):
        m = frame(d, e).to_4x4(); m.translation = at
        return self.rest[hand].inverted() @ m

    def carried(self, pose, bone):
        up = self.parent[bone]
        return pose[up] @ self.rest[up].inverted() @ self.rest[bone] if up else self.rest[bone].copy()

    def body(self, angles, root):
        """Pose matrices for everything keyed as angles; arms hang in their neutral pose."""
        pose = {}
        for b in self.order:
            m = self.carried(pose, b)
            if b == 'root': m = Matrix.Translation(root) @ m
            q = Euler([radians(a) for a in angles.get(b, (0, 0, 0))], 'XYZ').to_quaternion()
            pose[b] = m @ self.an._basis(b, q).to_matrix().to_4x4()
        return pose

    def reach(self, pose, side, target, pole):
        """Two-bone arm to put the fist's grip frame on `target`."""
        s = 1 if side == '.R' else -1
        ua, fa, ha = 'upper_arm'+side, 'forearm'+side, 'hand'+side
        hand = target @ self.grip[side].inverted()
        a0, b0, c0 = (self.rest[b].translation for b in (ua, fa, ha))
        base = self.carried(pose, ua)
        S = base.translation.copy(); W = hand.translation.copy()
        la, lb = (b0-a0).length, (c0-b0).length
        d = W-S; dist = min(max(d.length, abs(la-lb)+.03), (la+lb)*.975)
        W = S+d.normalized()*dist; n = d.normalized()
        along = (la*la-lb*lb+dist*dist)/(2*dist); out = max(1e-5, la*la-along*along)**.5
        pole = V(pole); side_dir = (pole-n*pole.dot(n)).normalized()
        E = S+n*along+side_dir*out
        u, w = (E-S).normalized(), (W-E).normalized()
        h = u.cross(w).normalized()
        def turn(rest_dir, now):
            h0 = rest_dir.cross(FORWARD).normalized()
            was = Matrix((rest_dir, h0, rest_dir.cross(h0))).transposed()
            to = Matrix((now, h, now.cross(h))).transposed()
            return to @ was.transposed()
        m = turn((b0-a0).normalized(), u) @ self.rest[ua].to_3x3()
        pose[ua] = Matrix.Translation(S) @ m.to_4x4()
        fore = turn((c0-b0).normalized(), w) @ self.rest[fa].to_3x3()
        # The wrist turns less than the blade does: half of the roll comes from the forearm.
        guess = fore @ self.rest[fa].to_3x3().inverted() @ self.rest[ha].to_3x3()
        delta = (hand.to_3x3() @ guess.inverted()).to_quaternion()
        roll = 2*atan2(V((delta.x, delta.y, delta.z)).dot(w), delta.w)
        # Stay on the same side of the half turn as the frame before, or the wrist spins between keys.
        before = self.roll.get(side, 0.)
        roll += 2*pi*round((before-roll)/(2*pi)); self.roll[side] = roll
        fore = Quaternion(w, roll*.55).to_matrix() @ fore
        pose[fa] = Matrix.Translation(E) @ fore.to_4x4()
        pose[ha] = Matrix.Translation(W) @ hand.to_3x3().to_4x4()
        for b in self.order:
            if self.parent[b] == ha: pose[b] = self.carried(pose, b)

    def legs(self, angles, root, feet, turn):
        hip, knee, ankle = [self.p[k][1:] for k in ('hip', 'knee', 'ankle')]
        for suffix, sign, foot in (('.R', 1, feet[:3]), ('.L', -1, feet[3:])):
            ahead, lift, pitch = foot
            thigh, shin = hinge(hip, knee, ankle, -ahead-root.y, hip[1]+root.z-ankle[1]-lift)
            angles['thigh'+suffix] = (thigh, 2.6*sign, -turn)
            angles['shin'+suffix] = (shin, 0, 0)
            angles['foot'+suffix] = (pitch-thigh-shin, -2.6*sign, 0)

    def idle(self):
        pose = self.body({'forearm.R': (-6, 0, 0), 'forearm.L': (-6, 0, 0), 'spine': (1.5, 0, 0)}, V((0, 0, 0)))
        m = pose['hand.R'] @ self.grip['.R']
        f = lambda v: (v.x, -v.y, v.z)
        return f(m.translation), f(m.col[1].to_3d()), f(m.col[0].to_3d())

    def sway(self, f, length, amount):
        s = amount*sin(2*pi*f/length)*(1-f/length*.6)
        if self.role == 'ranger': return (-s*.1, s*.6, s*.2)
        if self.role == 'engineer': return (0, s*1.6, 0)
        return (s*.7+amount*.35*sin(pi*f/length), s*.35, 0)

    def bake(self, name, length, blade, torso, feet=None, root=None, off=None, second=None, seated=True, loop=False, sway=16.):
        """blade: (frame, fist, haft, edge[, pole]). torso: {bone: keys}. second: (frame, weight, offset
        down the haft) for the other hand. off: angle keys for the other arm while it is free."""
        idle = self.idle()
        at = [[], [], [], []]
        for key in blade:
            f = key[0]; row = idle if key[1] == 'idle' else key[1:4]
            for j in range(3): at[j].append((f, row[j]))
            at[3].append((f, key[4] if len(key) > 4 else (.66, -.30, -.68)))
        # The haft and edge turn together as one rotation, so a roll is spread over the whole recovery.
        turns = []
        for (f, d), (_, e) in zip(at[1], at[2]):
            q = frame(bl(d), bl(e)).to_quaternion()
            if turns and Quaternion(turns[-1][1]).dot(q) < 0: q.negate()
            turns.append((f, tuple(q)))
        for ride in ([False, True] if seated else [False]):
            clip = ('Ride_' if ride else '')+name
            tracks = self.arm.animation_data.nla_tracks
            for t in list(tracks):
                if t.name == clip:
                    old = t.strips[0].action; tracks.remove(t); bpy.data.actions.remove(old)
            action = bpy.data.actions.new(clip); self.arm.animation_data.action = action
            last = {}; self.roll = {}
            for f in range(length+1):
                shift = bl(curve(root, f)) if root and not ride else V((0, 0, 0))
                angles = {b: curve(k, f) for b, k in torso.items()}
                if ride:
                    angles['pelvis'] = (0, 0, 0)
                    x, y, z = angles.get('spine', (0, 0, 0)); angles['spine'] = (x*.8+4, y, z)
                    for suffix, sign in (('.R', 1), ('.L', -1)):
                        angles['thigh'+suffix] = (-62, -19*sign, 26*sign)
                        angles['shin'+suffix] = (65, 0, 0); angles['foot'+suffix] = (-5, 12*sign, -18*sign)
                else:
                    self.legs(angles, shift, curve(feet, f) if feet else (0, 0, 0, 0, 0, 0), angles.get('pelvis', (0, 0, 0))[2])
                angles['trailing'] = self.sway(f, length, sway)
                for b, k in (off or {}).items(): angles[b] = curve(k, f)
                pose = self.body(angles, shift)
                T = Quaternion(curve(turns, f)).normalized().to_matrix().to_4x4()
                T.translation = bl(curve(at[0], f))+shift
                pole = bl(curve(at[3], f))
                self.reach(pose, '.R', T, pole)
                if second:
                    weight, drop = curve(second, f)
                    if weight > .001:
                        # Hold the haft where the fist really is, after the arm ran out of reach.
                        real = pose['hand.R'] @ self.grip['.R']
                        other = real.copy(); other.translation = real.translation-real.col[1].to_3d()*drop
                        solved = dict(pose)
                        self.reach(solved, '.L', other, V((-pole.x, pole.y, pole.z)))
                        chain = ('upper_arm.L', 'forearm.L', 'hand.L')
                        local = lambda m, b: (self.carried(m, b).inverted() @ m[b]).to_quaternion()
                        mixed = {b: local(pose, b).slerp(local(solved, b), weight) for b in chain}
                        for b in chain: pose[b] = self.carried(pose, b) @ mixed[b].to_matrix().to_4x4()
                for b in self.order:
                    if b == 'grip.R': continue
                    pb = self.arm.pose.bones[b]
                    q = (self.carried(pose, b).inverted() @ pose[b]).to_quaternion()
                    if b in last and last[b].dot(q) < 0: q.negate()
                    last[b] = q.copy()
                    pb.rotation_quaternion = q; pb.keyframe_insert('rotation_quaternion', frame=1+f)
                    if b == 'root':
                        pb.location = self.rest['root'].to_quaternion().inverted() @ shift
                        pb.keyframe_insert('location', frame=1+f)
            track = tracks.new(); track.name = clip
            strip = track.strips.new(clip, 1, action); strip.action_frame_start = 1; strip.action_frame_end = 1+length
            self.arm.animation_data.action = None
            for pb in self.arm.pose.bones: pb.rotation_quaternion = Quaternion(); pb.location = (0, 0, 0)

HIGH = (.92, .10, -.12)   # elbow out, for hands above the shoulder
LOW = (.66, -.30, -.68)

def clips(s):
    # Chopping and mining, two hands, looping. Contact on frame 8.
    s.bake('Gather', 17, [
        (0, (.24, .22, .84), (.40, .02, .92), (-.02, .99, -.02)),
        (3.6, (.34, .00, 1.14), (.34, -.80, .48), (.06, .50, .86), HIGH),
        (6, (.25, .27, 1.12), (.20, .30, .93), (-.10, .94, -.28), HIGH),
        (8, (.05, .48, .74), (-.12, .97, -.20), (-.36, -.24, -.90)),
        (9.6, (.06, .45, .70), (-.10, .97, -.12), (-.36, -.16, -.92)),
        (13, (.18, .30, .72), (.18, .60, .78), (-.12, .78, -.60)),
        (17, (.24, .22, .84), (.40, .02, .92), (-.02, .99, -.02))],
        {'pelvis': [(0, (0, 0, 4)), (3.6, (0, 0, 11)), (8, (6, 0, -8)), (17, (0, 0, 4))],
         'spine': [(0, (6, 0, 4)), (3.6, (-5, 0, 18)), (8, (18, 0, -12)), (10, (17, 0, -11)), (17, (6, 0, 4))],
         'chest': [(0, (2, 0, 3)), (3.6, (-4, 0, 12)), (8, (10, 0, -9)), (17, (2, 0, 3))],
         'head': [(0, (-6, 0, -9)), (3.6, (5, 0, -34)), (8, (-18, 0, 22)), (17, (-6, 0, -9))]},
        feet=[(0, (-.12, 0, 5, .12, 0, 0)), (8, (-.12, 0, 10, .12, 0, 0)), (17, (-.12, 0, 5, .12, 0, 0))],
        root=[(0, (0, 0, -.04)), (3.6, (.02, -.03, -.02)), (8, (-.01, .06, -.075)), (17, (0, 0, -.04))],
        second=[(0, (1, .13)), (17, (1, .13))], seated=False, sway=10.)
    # Two taps a loop, the free hand steadying the work. Contacts on frames 6 and 14.
    up = lambda f: (f, (.27, .26, 1.02), (.10, -.52, .85), (0, .85, .52), HIGH)
    hit = lambda f: (f, (.18, .47, .66), (-.06, .97, -.22), (0, -.22, -.97))
    s.bake('Build', 16, [(0, (.22, .40, .82), (.02, .62, .78), (0, .78, -.62)), up(3), hit(6), (7.4, (.19, .45, .70), (-.05, .98, -.06), (0, -.06, -.99)), up(11), hit(14), (16, (.22, .40, .82), (.02, .62, .78), (0, .78, -.62))],
        {'spine': [(0, (15, 0, 2)), (3, (10, 0, 6)), (6, (20, 0, -4)), (11, (10, 0, 6)), (14, (20, 0, -4)), (16, (15, 0, 2))],
         'chest': [(0, (8, 0, 0)), (6, (11, 0, -3)), (11, (6, 0, 3)), (14, (11, 0, -3)), (16, (8, 0, 0))],
         'head': [(0, (-9, 0, 0)), (6, (-6, 0, 5)), (11, (-9, 0, -6)), (14, (-6, 0, 5)), (16, (-9, 0, 0))]},
        feet=[(0, (.16, 0, 0, -.14, 0, 22)), (16, (.16, 0, 0, -.14, 0, 22))],
        root=[(0, (0, .02, -.085)), (6, (0, .03, -.095)), (11, (0, .02, -.08)), (14, (0, .03, -.095)), (16, (0, .02, -.085))],
        off={'upper_arm.L': [(0, (-52, 0, 12)), (6, (-55, 0, 14)), (16, (-52, 0, 12))], 'forearm.L': [(0, (-34, 0, 0)), (6, (-38, 0, 0)), (16, (-34, 0, 0))]}, sway=4.)

def saddle(s):
    """Ride_Gather leans out over the tool-side stirrup; only the seated version exists."""
    z = (0, 0, 0)
    s.bake('Gather', 17, [
        (0, (.52, .16, .76), (.62, .10, .78), (.10, .97, -.20), (.3, -.9, -.1)),
        (3.6, (.42, -.04, 1.16), (.30, -.76, .58), (.20, .60, .78), HIGH),
        (6, (.54, .16, 1.00), (.72, .30, .62), (.50, .30, -.80), HIGH),
        (8, (.64, .26, .56), (.62, .56, -.55), (.30, -.10, -.95), (.2, -.9, .2)),
        (9.6, (.63, .25, .52), (.62, .56, -.55), (.30, -.10, -.95), (.2, -.9, .2)),
        (13, (.58, .20, .62), (.70, .42, .57), (.20, .70, -.60), (.3, -.9, 0)),
        (17, (.52, .16, .76), (.62, .10, .78), (.10, .97, -.20), (.3, -.9, -.1))],
        {'spine': [(0, (4, 10, 14)), (3.6, (-2, 4, 26)), (8, (10, 24, 14)), (10, (10, 24, 14)), (17, (4, 10, 14))],
         'chest': [(0, (0, 5, 6)), (3.6, (-4, 2, 12)), (8, (7, 13, 6)), (17, (0, 5, 6))],
         'head': [(0, (0, 0, 10)), (3.6, (-4, 0, -4)), (8, (10, 0, 22)), (17, (0, 0, 10))]},
        off={'upper_arm.L': [(0, (-24, 0, 12)), (17, (-24, 0, 12))], 'forearm.L': [(0, (-48, 0, 0)), (8, (-56, 0, 0)), (17, (-48, 0, 0))]}, sway=8.)

def build(name):
    bpy.ops.wm.open_mainfile(filepath=os.path.join(rigkit.ROOT, 'art_source', 'blender', 'kiln_'+name+'.blend'))
    arm = next(o for o in bpy.context.scene.objects if o.type == 'ARMATURE')
    meshes = [o for o in bpy.context.scene.objects if o.type == 'MESH']
    s = Smith(arm, name)
    # `saddle` bakes both; the standing clip from `clips` then replaces the first of the pair.
    saddle(s); clips(s)
    import swings
    swings.melee(swings.Fighter(arm, name, meshes))
    publish('kiln_'+name, [arm]+meshes)

if __name__ == '__main__':
    names = sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
    for name in names or ['dwarf_'+r+b for r in ('vanguard', 'warden', 'ranger', 'engineer') for b in ('', '_b')]:
        build(name); print('ARMS', name, flush=True)
