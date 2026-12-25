"""Fort 57: melee keyed as whole-body poses.

A clip is a list of rows (frame, pose). Frames are the frames of the finished clip at 24 fps, so a
blow keyed on frame 10 lands 10/24 s in. Each pose names only the channels that change there:

fist, haft, edge  where the weapon hand is, which way the weapon points, which way its edge faces
pole              which way the weapon elbow points
hold              (weight, metres down the haft) for the other hand; negative is up the haft
off               where the other hand goes while it is free
hips, torso       (pitch, roll, yaw) of pelvis and chest, each measured from the ground
look              (pitch, yaw) of the head, also from the ground, so the eyes stay on the enemy
root              the body's weight, (side, ahead, up)
spin              (pitch, roll, yaw) of the whole dwarf about its middle
R, L              boots: (outward, ahead, lift, heel up, toes out). A raised heel pivots on the ball.
air               1 while the boots travel with the body instead of standing on the ground
floor             1 keeps the lowest point of the body exactly on the ground

Directions are (side, ahead, up): +side is the weapon hand, +yaw turns toward it, +pitch leans forward.
Hips are read slightly early and the weapon last, so every blow starts from the ground.
"""
import bpy
import numpy as np
from math import acos, cos, pi, radians, sin, atan2, degrees
from mathutils import Matrix, Quaternion, Vector as V
from arms import Smith, bl, curve, frame, HIGH, LOW

EARLY = {'hips': 1.2, 'root': .5, 'torso': .6, 'look': 1., 'spin': .4}
BLANK = {'hips': (0, 0, 0), 'torso': (2, 0, 0), 'look': (0, 0), 'root': (0, 0, 0), 'spin': (0, 0, 0), 'pole': LOW,
         'R': (0, 0, 0, 0, 0), 'L': (0, 0, 0, 0, 0), 'air': (0,), 'floor': (0,), 'hold': (0, .13), 'off': (-.42, .10, .60)}

WIND = 150.   # how far a forearm turns before it starts to look wrung

def turned(p, r, y):
    """Turn first, then lean: a pitch always tips toward the enemy, however far the body is wound."""
    return (Matrix.Rotation(radians(p), 3, 'X') @ Matrix.Rotation(radians(r), 3, 'Y') @ Matrix.Rotation(radians(y), 3, 'Z'))

def arc(a, b, w):
    """Slerp that keeps to the side it is given; the built-in one always takes the shorter way round."""
    d = max(-1., min(1., a.dot(b))); t = acos(d)
    if sin(t) < 1e-4: return a.slerp(b, w)
    return (a*(sin((1-w)*t)/sin(t))+b*(sin(w*t)/sin(t))).normalized()

def ease(a, b, x):
    x = min(1., max(0., (x-a)/(b-a))); return x*x*(3-2*x)

class Fighter(Smith):
    def __init__(self, arm, name, meshes):
        super().__init__(arm, name)
        self.name = name; self.notes = []
        self.mauls = self.grip
        self.stand = {k: self.still(k) for k in ('Idle', 'Aim', 'Ride')}
        # The game lines the pike up with the aiming pose, so it sits in the fist at its own angle.
        at = self.mauls['.R'].translation
        m = frame(V((0, -1, 0)), V((1, 0, 0))).to_4x4()
        held = self.stand['Aim']['hand.R'].to_3x3().inverted() @ m.to_3x3()
        right = held.to_4x4(); right.translation = at
        rest = self.rest['hand.R'] @ right
        flip = lambda v: V((-v[0], v[1], v[2]))
        self.pikes = {'.R': right, '.L': self.held(flip(rest.translation), flip(rest.col[1]), flip(rest.col[0]), 'hand.L')}
        self.skin(meshes)

    def still(self, clip):
        """First frame of a finished clip, in armature space."""
        data = self.arm.animation_data
        data.action = next(t for t in data.nla_tracks if t.name == clip).strips[0].action
        bpy.context.scene.frame_set(1)
        pose = {b: self.arm.pose.bones[b].matrix.copy() for b in self.order}
        data.action = None
        for pb in self.arm.pose.bones: pb.rotation_quaternion = Quaternion(); pb.location = (0, 0, 0)
        return pose

    def skin(self, meshes):
        points, weights = [], []
        for mesh in meshes:
            names = {g.index: g.name for g in mesh.vertex_groups}; place = self.arm.matrix_world.inverted() @ mesh.matrix_world
            for v in mesh.data.vertices:
                row = [0.]*len(self.order)
                for g in v.groups:
                    if names[g.group] in self.rest: row[self.order.index(names[g.group])] = g.weight
                if sum(row): points.append((*(place @ v.co), 1.)); weights.append(row)
        self.points = np.array(points); w = np.array(weights); self.weights = w/w.sum(1, keepdims=True)
        self.unrest = {b: self.rest[b].inverted() for b in self.order}

    def lowest(self, pose):
        z = np.array([(pose[b] @ self.unrest[b])[2] for b in self.order])
        return float(((self.points @ z.T)*self.weights).sum(1).min())

    def aim_joint(self, pose, a, b, end, pole, limit, back):
        """Bend two bones so that the joint after them reaches `end`. Returns how far short it fell."""
        a0, b0 = self.rest[a].translation, self.rest[b].translation
        c0 = self.rest[('foot' if a.startswith('thigh') else 'hand')+a[-2:]].translation
        S = self.carried(pose, a).translation.copy(); d = end-S
        la, lb = (b0-a0).length, (c0-b0).length
        dist = min(max(d.length, abs(la-lb)+.03), (la+lb)*limit); n = d.normalized()
        along = (la*la-lb*lb+dist*dist)/(2*dist); out = max(1e-6, la*la-along*along)**.5
        E = S+n*along+(pole-n*pole.dot(n)).normalized()*out; W = S+n*dist
        def turn(rest_dir, now, h):
            h0 = rest_dir.cross(back).normalized(); h = (h-now*h.dot(now)).normalized()
            was = Matrix((rest_dir, h0, rest_dir.cross(h0))).transposed()
            return Matrix((now, h, now.cross(h))).transposed() @ was.transposed()
        # The hinge is taken from the pole, not from the bend, so a straight limb cannot flip.
        h = n.cross(-pole)
        for bone, now, base, tip, at in ((a, (E-S).normalized(), a0, b0, S), (b, (W-E).normalized(), b0, c0, E)):
            pose[bone] = Matrix.Translation(at) @ (turn((tip-base).normalized(), now, h) @ self.rest[bone].to_3x3()).to_4x4()
        return (end-W).length

    def boots(self, pose, spun, lift, key, hips):
        for side, sign, row in (('.R', 1, key('R')), ('.L', -1, key('L'))):
            out, ahead, up, heel, toes = row
            ankle, toe = V(self.p['ankle']), V(self.p['toe'])
            for v in (ankle, toe): v.x *= sign
            ball = ankle.lerp(toe, 1.08); ball.z = 0
            pivot = ball if heel > 0 else V((ankle.x, ankle.y+.05, 0))
            rot = Matrix.Rotation(radians(toes*sign), 3, 'Z') @ Matrix.Rotation(radians(heel), 3, 'X')
            at = pivot+rot @ (ankle-pivot)+V((out*sign, -ahead, up))
            yaw = radians((hips[2]+toes*sign)*.5+14*sign)
            pole = V((sin(yaw), -cos(yaw), min(1., up*3)))   # a tucked knee comes up, not forward
            foot = 'foot'+side
            miss = self.aim_joint(pose, 'thigh'+side, 'shin'+side, spun @ at+lift, spun.to_3x3() @ pole, .999, V((0, 1, 0)))
            pose[foot] = Matrix.Translation(self.carried(pose, foot).translation) @ (spun.to_3x3() @ rot @ self.rest[foot].to_3x3()).to_4x4()
            if miss > .05: self.flag('boot%s short %.2f' % (side, miss))

    def drape(self, amount):
        """Cape, scarf or plume on a soft spring: it lags a turn, lifts in a fall and swings on after a stop."""
        was = None; at = [0., 0.]; speed = [0., 0.]; k = amount/16.
        def step(shift, yaw, pitch):
            nonlocal was
            now = (-shift.y, shift.z, yaw, pitch); d = [a-b for a, b in zip(now, was or now)]; was = now
            pull = (max(-3., min(46., k*(150*d[0]-190*d[1]-.5*d[3]))), max(-34., min(34., -k*.9*d[2])))
            for i in (0, 1):
                speed[i] = speed[i]*.62+(pull[i]-at[i])*.3; at[i] += speed[i]
            x, y = max(-4., min(48., at[0])), max(-36., min(36., at[1]))
            if self.role == 'ranger': return (-x*.3, y*.6, y*.2)
            if self.role == 'engineer': return (0, y*.8, 0)
            return (x, y*.5, 0)
        return step

    def flag(self, text): self.notes.append((self.at, text))

    def perform(self, name, length, rows, pike=False, settle=None, loop=False, seated=False, sway=16., early=True, extra=None, fold=0.):
        """`settle` (from, to) eases the last frames into the standing pose. `extra` may add to a channel."""
        self.grip = self.pikes if pike else self.mauls
        stand = self.stand['Ride' if seated else 'Aim' if pike else 'Idle']
        tracks = {}
        for f, pose in rows:
            for k, v in pose.items(): tracks.setdefault(k, []).append((f, v))
        for k, v in BLANK.items(): tracks.setdefault(k, [(0, v)])
        ways = []
        for f, d in tracks['haft']:
            q = frame(bl(d), bl(curve(tracks['edge'], f))).to_quaternion()
            if ways and Quaternion(ways[-1][1]).dot(q) < 0: q.negate()
            ways.append((f, tuple(q)))
        nla = self.arm.animation_data.nla_tracks
        for t in list(nla):
            if t.name == name:
                old = t.strips[0].action; nla.remove(t); bpy.data.actions.remove(old)
        action = bpy.data.actions.new(name); self.arm.animation_data.action = action
        drape = self.drape(sway); self.fits = None
        # First look at every way of holding the weapon in every frame, then play the best run of them, smoothed.
        for f in [*range(length+1), *range(length+1)]:
            if f == 0:
                if self.fits is None: self.fits = {'.R': {}, '.L': {}}; self.fixed = False
                else: self.settle_fits(length, loop); drape = self.drape(sway)
                last = {}; before = {}; self.roll = {}; self.elbow = {}; self.unwind = None; self.notes = []
            self.at = f
            def key(k):
                v = curve(tracks[k], f+(EARLY.get(k, 0) if early and not loop else 0))
                return extra(k, f, v) if extra else v
            hips = (0, 0, 0) if seated else key('hips'); shift = V((0, 0, 0)) if seated else bl(key('root'))
            p, r, y = (0, 0, 0) if seated else key('spin')
            mid = V((0, 0, .55))
            whirl = Matrix.Translation(mid) @ (Matrix.Rotation(radians(y), 3, 'Z') @ Matrix.Rotation(radians(p), 3, 'X') @ Matrix.Rotation(radians(r), 3, 'Y')).to_4x4() @ Matrix.Translation(-mid)
            cloth = drape(shift, y+(0 if seated else key('torso')[2]), key('torso')[0]) if sway else (fold if self.role in ('vanguard', 'warden') else 0, 0, 0)
            def solve(shift):
                spun = Matrix.Translation(shift) @ whirl; pose = {}
                turn = spun.to_3x3(); torso = key('torso')
                if seated: torso = (torso[0]*.7+4, torso[1], torso[2]*.85)
                a, b = turned(*hips).to_quaternion(), turned(*torso).to_quaternion()
                pitch, yaw = key('look'); yaw = min(torso[2]+74, max(torso[2]-74, yaw))
                c = turned(pitch, 0, yaw).to_quaternion()
                way = {'pelvis': a, 'spine': a.slerp(b, .5), 'chest': b, 'neck': b.slerp(c, .35), 'head': c}
                swing = [radians(v) for v in cloth]
                for bone in self.order:
                    m = self.carried(pose, bone)
                    if bone == 'root': m = spun @ m
                    elif bone in way: m = Matrix.Translation(m.translation) @ (turn @ way[bone].to_matrix() @ self.rest[bone].to_3x3()).to_4x4()
                    elif bone == 'trailing':
                        m = m @ self.an._basis(bone, (Matrix.Rotation(swing[2], 3, 'Z') @ Matrix.Rotation(swing[1], 3, 'Y') @ Matrix.Rotation(swing[0], 3, 'X')).to_quaternion()).to_matrix().to_4x4()
                    else: m = m @ self.an._basis(bone, Quaternion()).to_matrix().to_4x4()
                    pose[bone] = m
                if seated:
                    for bone in ('thigh', 'shin', 'foot'):
                        for side in ('.R', '.L'):
                            b2 = bone+side; ride = self.stand['Ride']
                            pose[b2] = self.carried(pose, b2) @ (self.carried(ride, b2).inverted() @ ride[b2]).to_quaternion().to_matrix().to_4x4()
                else: self.boots(pose, whirl, V((0, 0, 0)).lerp(shift, key('air')[0]), key, hips)
                T = Quaternion(curve(ways, f)).normalized().to_matrix().to_4x4(); T.translation = bl(key('fist'))
                T = self.within_reach(pose, spun @ T, *key('hold')); pole = bl(key('pole'))
                self.wield(pose, '.R', T, turn @ pole, pike)
                self.off_hand(pose, spun, turn, pole, key)
                return pose
            pose = solve(shift)
            for _ in range(2):
                low = self.lowest(pose)
                if low < -.012 and not seated: shift.z -= low+.005; pose = solve(shift)   # hems and beards stay out of the ground
            weight = key('floor')[0]
            if weight:
                for _ in range(2):
                    shift.z -= self.lowest(pose)*weight; pose = solve(shift)
            if settle and f > settle[0]: pose = self.blend(pose, stand, ease(*settle, f))
            if not self.fixed: continue
            self.inspect(name, pose, whirl, before, seated)
            for b in self.order:
                if b == 'grip.R': continue
                pb = self.arm.pose.bones[b]; local = self.carried(pose, b).inverted() @ pose[b]
                q = local.to_quaternion()
                if b in last and last[b].dot(q) < 0: q.negate()
                last[b] = q.copy()
                pb.rotation_quaternion = q; pb.keyframe_insert('rotation_quaternion', frame=f)
                if b == 'root': pb.location = local.translation; pb.keyframe_insert('location', frame=f)
        track = nla.new(); track.name = name
        strip = track.strips.new(name, 0, action); strip.action_frame_start = 0; strip.action_frame_end = length
        self.arm.animation_data.action = None
        for pb in self.arm.pose.bones: pb.rotation_quaternion = Quaternion(); pb.location = (0, 0, 0)
        if self.notes:
            grouped = {}
            for at, text in self.notes:
                words = text.split(' '); grouped.setdefault(' '.join(words[:-1]), []).append('%d:%s' % (at, words[-1]))
            for k, v in grouped.items(): print('  NOTE', self.name, name, k, ' '.join(v))

    def within_reach(self, pose, T, weight, drop):
        """Shift the weapon until both hands can hold it, clear of the chest."""
        T = T.copy(); chest = pose['chest'] @ self.unrest['chest']; back = chest.inverted()
        for _ in range(24):
            for side, w, down in (('.R', 1., 0.), ('.L', weight, drop)):
                if w < .05: continue
                at = T.translation-T.col[1].to_3d()*down
                p = back @ at; q = (p.x/.23)**2+((p.y+.02)/.25)**2
                if q < 1 and .45 < p.z < 1.15:
                    want = V((p.x, -.02-.25*(1-(p.x/.23)**2)**.5, p.z)); T.translation += (chest @ want-at)*w*ease(.45, .6, p.z)*(1-ease(.95, 1.15, p.z))
                wrist = T.translation-T.col[1].to_3d()*down
                a0, b0, c0 = (self.rest[b+side].translation for b in ('upper_arm', 'forearm', 'hand'))
                span = ((b0-a0).length+(c0-b0).length)*.96+(.09 if side == '.R' else .05)
                gap = self.carried(pose, 'upper_arm'+side).translation-wrist
                if gap.length > span: T.translation += gap.normalized()*(gap.length-span)*w
        return T

    def bent(self, pose, side, T, pole, swivel, spin, wound=0.):
        """One way of holding the weapon at T: elbow swung by `swivel`, fist turned round the haft by `spin`."""
        ua, fa, ha = 'upper_arm'+side, 'forearm'+side, 'hand'+side
        hand = T @ Matrix.Rotation(radians(spin), 4, 'Y') @ self.grip[side].inverted()
        S = self.carried(pose, ua).translation; axis = (hand.translation-S).normalized()
        side_dir = pole-axis*pole.dot(axis)
        if side_dir.length < .05: side_dir = V((0, 0, -1))-axis*-axis.z
        trial = {self.parent[ua]: pose[self.parent[ua]]}
        miss = self.aim_joint(trial, ua, fa, hand.translation, Matrix.Rotation(radians(swivel), 3, axis) @ side_dir, .975, V((0, -1, 0)))
        w = (self.rest[ha].translation-self.rest[fa].translation).normalized()
        fore = trial[fa].to_3x3(); along = (fore @ self.rest[fa].to_3x3().inverted() @ w).normalized()
        guess = fore @ self.rest[fa].to_3x3().inverted() @ self.rest[ha].to_3x3()
        delta = (hand.to_3x3() @ guess.inverted()).to_quaternion()
        roll = 2*atan2(V((delta.x, delta.y, delta.z)).dot(along), delta.w)
        roll += 2*pi*round((wound-roll)/(2*pi))
        trial[fa] = Matrix.Translation(trial[fa].translation) @ (Quaternion(along, roll*.6).to_matrix() @ fore).to_4x4()
        wrist = self.carried(trial, ha).translation
        trial[ha] = Matrix.Translation(wrist) @ hand.to_3x3().to_4x4()
        bend = degrees(along.angle((hand.to_3x3() @ self.rest[ha].to_3x3().inverted()) @ w))
        chest = pose['chest'] @ self.unrest['chest']; inside = 0.
        for p in (trial[fa].translation, trial[fa].translation.lerp(wrist, .5)):
            q = chest.inverted() @ p; inside += max(0., 1-((q.x/.25)**2+(q.y/.24)**2)) if .5 < q.z < 1.02 else 0.
            inside += max(0., 1-((q.x/.2)**2+(q.y/.24)**2+((q.z-1.2)/.24)**2))
        cost = (max(0., bend-40)/20)**2+((swivel+180) % 360-180)**2/8100+inside*12+miss*20
        up = pose['chest'].to_3x3(); lift = trial[fa].translation-S
        out = up.inverted() @ (lift-axis*lift.dot(axis)).normalized()
        self.trial_turn = (up.inverted() @ trial[ua].to_3x3()).to_quaternion()
        return cost, trial, roll, out

    def wield(self, pose, side, T, pole, free):
        """Put the fist on T. `free` lets it turn round the haft, for a round shaft or the second hand."""
        wound = swivel = spin = 0.
        if self.fixed:
            *way, spin, wound = self.fits[side][self.at]; up = pose['chest'].to_3x3(); pole = up @ V(way)
            hand = T @ Matrix.Rotation(radians(spin), 4, 'Y') @ self.grip[side].inverted()
            axis = (hand.translation-self.carried(pose, 'upper_arm'+side).translation).normalized()
            if side in self.elbow:
                # An elbow never swings round its own arm faster than this, whatever the fit asked for.
                was, was_axis = (up @ v for v in self.elbow[side])
                was = was_axis.rotation_difference(axis) @ was; want = pole-axis*pole.dot(axis)
                gap = degrees(atan2(axis.dot(was.cross(want)), was.dot(want))); limit = 26.
                if abs(gap) > limit: pole = Matrix.Rotation(radians(limit if gap > 0 else -limit), 3, axis) @ was
                else: pole = want
            self.elbow[side] = (up.inverted() @ pole.normalized(), up.inverted() @ axis)
        else: self.fits[side][self.at] = (dict(pose), T, pole, free)
        cost, trial, self.roll[side], way = self.bent(pose, side, T, pole, swivel, spin, wound)
        for b in ('upper_arm', 'forearm', 'hand'): pose[b+side] = trial[b+side]
        for b in self.order:
            if self.parent[b] == 'hand'+side: pose[b] = self.carried(pose, b)

    def best_run(self, side, fits):
        """The cheapest way through the whole clip, so an early choice cannot wind the forearm up later on."""
        frames = sorted(fits); score = None; back = []; rows = []
        for f in frames:
            pose, T, pole, free = fits[f]; row = []
            for a in range(-180, 180, 15):
                for b in (range(-180, 180, 30) if free else (0,)):
                    cost, _, roll, way = self.bent(pose, side, T, pole, a, b); q = self.trial_turn
                    for turn in (-360, 0, 360):
                        d = degrees(roll)+turn
                        if abs(d) < 300: row.append((cost+(d/WIND)**4*2, d, b, q.w, q.x, q.y, q.z, a))
            now = np.array(row)
            if score is None: score = now[:, 0]
            else:
                was = rows[-1]; turn = np.degrees(2*np.arccos(np.clip(np.abs(now[:, 3:7] @ was[:, 3:7].T), 0, 1)))
                slip = np.abs(now[:, None, 2]-was[None, :, 2]); slip = np.minimum(slip, 360-slip)
                step = (turn/40)**2+(slip/50)**2+((now[:, None, 1]-was[None, :, 1])/50)**2+score[None]
                back.append(step.argmin(1)); score = now[:, 0]+step.min(1)
            rows.append(now)
        i = int(score.argmin()); picks = [i]
        for b in reversed(back): i = int(b[i]); picks.append(i)
        run = {}; last = None
        for f, row, i in zip(frames, rows, reversed(picks)):
            pose, T, pole, free = fits[f]; best = (row[i][7], row[i][2]); wound = radians(row[i][1])
            if last: best = tuple(b+360*round((a-b)/360) for a, b in zip(last, best))
            def cost(p):
                c, _, roll, _ = self.bent(pose, side, T, pole, *p, wound)
                return c+(degrees(roll)/WIND)**4*2+(((p[0]-last[0])/40)**2+((p[1]-last[1])/40)**2 if last else 0)
            for step in (12, 6, 3):
                best = min(((best[0]+a, best[1]+b) for a in (-step, 0, step) for b in ((-step, 0, step) if free else (0,))), key=cost)
            _, _, roll, way = self.bent(pose, side, T, pole, *best, wound); last = best
            run[f] = (*way, best[1], roll)
        return run

    def settle_fits(self, length, loop):
        for side in self.fits:
            if not self.fits[side]: continue
            old = self.best_run(side, self.fits[side]); fits = self.fits[side] = {}
            for f in old:
                near = [((g % length if loop else g), w) for g, w in ((f-2, 1), (f-1, 2), (f, 3), (f+1, 2), (f+2, 1))]
                near = [(old[g], w) for g, w in near if g in old]; total = sum(w for _, w in near)
                fits[f] = tuple(sum(v[i]*w for v, w in near)/total for i in range(5))
        self.fixed = True

    def off_hand(self, pose, spun, turn, pole, key):
        side = '.L'; chain = ('upper_arm.L', 'forearm.L', 'hand.L')
        local = lambda m, b: (self.carried(m, b).inverted() @ m[b]).to_quaternion()
        self.aim_joint(pose, chain[0], chain[1], spun @ bl(key('off')), turn @ V((-.75, .45, -.55)), .97, V((0, -1, 0)))
        pose['hand.L'] = self.carried(pose, 'hand.L') @ self.an._basis('hand.L', Quaternion()).to_matrix().to_4x4()
        weight, drop = key('hold')
        if weight > .001:
            real = pose['hand.R'] @ self.grip['.R']; other = real.copy()
            other.translation = real.translation-real.col[1].to_3d()*drop
            solved = dict(pose)
            self.wield(solved, side, other, turn @ V((-.85, .1, -.5)), True)
            gap = ((solved['hand.L'] @ self.grip['.L']).translation-other.translation).length
            if weight > .95 and gap > .05: self.flag('off hand short %.2f' % gap)
            mixed = {b: local(pose, b).slerp(local(solved, b), weight) for b in chain}
            for b in chain: pose[b] = self.carried(pose, b) @ mixed[b].to_matrix().to_4x4()

    def blend(self, pose, other, w):
        """Ease every joint toward `other`. The weapon arm may unwind the long way if that keeps the weapon up and in front."""
        local = lambda m, b: self.carried(m, b).inverted() @ m[b]
        def mix(signs, w):
            out = {}
            for b in self.order:
                a, c = local(pose, b), local(other, b); q, t = a.to_quaternion(), c.to_quaternion()
                if b in signs:
                    if b in self.eased and self.eased[b].dot(q) < 0: q.negate()
                    if signs[b]*first[b].dot(t) < 0: t.negate()
                    now[b] = q.copy()
                elif q.dot(t) < 0: t.negate()
                m = arc(q, t, w).to_matrix().to_4x4(); m.translation = a.translation.lerp(c.translation, w)
                out[b] = self.carried(out, b) @ m
            return out
        arm = ('upper_arm.R', 'forearm.R', 'hand.R'); now = {}
        if self.unwind is None:
            self.eased = {}; first = {b: local(pose, b).to_quaternion() for b in arm}; best = None
            ways = (1,) if self.grip is self.pikes else (1, -1)   # a pike is level already and has no wrong way up
            for signs in ((x, y, z) for x in ways for y in ways for z in ways):
                signs = dict(zip(arm, signs)); cost = .2*sum(v < 0 for v in signs.values())
                for part in (.2, .35, .5, .65, .8):
                    out = mix(signs, part); held = out['hand.R'] @ self.grip['.R']; way = held.col[1].to_3d()
                    head = held.translation+way*.6-out['chest'].translation; head.z = 0
                    cost += max(0., -way.z)+max(0., way.y)*2+max(0., .5-head.length)*4
                if best is None or cost < best[0]: best = (cost, signs)
            self.unwind = (best[1], first); now = {}
        signs, first = self.unwind
        out = mix(signs, w); self.eased = now
        return out

    def inspect(self, name, pose, whirl, before, seated):
        for side, turn in self.roll.items():
            if abs(turn) > 2.6: self.flag('forearm%s twisted %.0f' % (side, degrees(turn)))
        low = self.lowest(pose)
        if low < -.025 and not seated: self.flag('below ground %.2f' % low)
        inside = pose['chest'] @ self.rest['chest'].inverted()
        for side in ('.R', '.L'):
            u, f, h = (pose[b+side] for b in ('upper_arm', 'forearm', 'hand'))
            fore = (h.translation-f.translation).normalized()
            rest = (self.rest['hand'+side].translation-self.rest['forearm'+side].translation).normalized()
            now = (h.to_3x3() @ self.rest['hand'+side].to_3x3().inverted()) @ rest
            bend = degrees(fore.angle(now))
            if bend > 100: self.flag('wrist%s bent %.0f' % (side, bend))
            for part, p in (('elbow', f.translation), ('wrist', h.translation), ('fore', f.translation.lerp(h.translation, .5))):
                q = inside.inverted() @ p
                if (q.x/.21)**2+(q.y/.18)**2 < 1 and .5 < q.z < 1.0: self.flag('%s%s in chest %.2f' % (part, side, abs(q.y)))
                if (q.x/.17)**2+(q.y/.19)**2+((q.z-1.2)/.2)**2 < 1: self.flag('%s%s in head %.2f' % (part, side, abs(q.y)))
            for b in ('upper_arm', 'forearm', 'thigh', 'shin'):
                b += side; q = (self.carried(pose, b).inverted() @ pose[b]).to_quaternion()
                if b in before:
                    a = degrees(before[b].rotation_difference(q).angle); a = min(a, 360-a)
                    if a > 95: self.flag('%s jumps %.0f' % (b, a))
                before[b] = q

SLAM = (.92, -.05, .25)   # elbows out over a level haft, so the forearms come down onto it

# Where one swing leaves the dwarf is where the next one starts.
AFTER_A = dict(fist=(-.30, .34, .66), haft=(-.93, .14, -.34), edge=(-.14, -.98, -.02), hips=(4, 0, -28), torso=(18, -6, -56),
               root=(-.03, .15, -.12), R=(.02, .28, 0, 0, 0), L=(.02, -.12, 0, 30, 14), off=(-.46, -.20, .66))
AFTER_B = dict(fist=(.53, -.06, 1.02), haft=(.93, -.20, .30), edge=(-.20, -.98, .0), hips=(2, 0, 26), torso=(8, 6, 56), pole=(.5, -.5, -.7),
               root=(.03, .13, -.10), R=(.03, -.12, 0, 30, 14), L=(.02, .27, 0, 0, 0), off=(-.36, .34, .72))
AFTER_C = dict(fist=(.03, .54, .55), haft=(0, .985, -.17), edge=(0, -.17, -.985), hips=(16, 0, 0), torso=(42, 0, -4), look=(-4, 0),
               root=(0, .16, -.19), R=(.05, .22, 0, 0, 10), L=(.05, -.12, 0, 34, 14), hold=(1, .13), off=(-.2, .5, .5), pole=SLAM)
AFTER_HB = dict(fist=(-.34, .24, .90), haft=(-.97, -.12, .20), edge=(.12, -.99, .05), hips=(3, 0, -30), torso=(12, -8, -66),
                root=(-.03, .13, -.11), R=(.03, .28, 0, 0, 0), L=(.03, -.12, 0, 32, 16), hold=(1, .13), off=(-.5, .1, .8))

def light(s):
    # Off the shoulder and down across the body, the weapon-side foot stepping through.
    s.perform('Axe_Swing', 34, [
        (0, dict(fist=(.42, .02, .92), haft=(.30, -.30, .90), edge=(.10, .95, .28), hips=(0, 0, 10), torso=(2, 0, 24), root=(.01, -.02, -.04),
                 R=(.02, -.04, 0, 0, 10), L=(.02, .04, 0, 0, 6), off=(-.40, .20, .66), pole=HIGH)),
        (4.5, dict(fist=(.42, -.24, 1.22), haft=(.32, -.72, .61), edge=(.10, .68, .72), hips=(-2, 0, 24), torso=(-8, 9, 58), root=(.05, -.10, -.09),
                   R=(.03, -.16, 0, 0, 26), L=(.02, .08, 0, 0, 0), off=(-.24, .46, .96), pole=HIGH)),
        (6.8, dict(fist=(.43, -.22, 1.27), haft=(.34, -.86, .38), edge=(.10, .44, .89), torso=(-9, 10, 62), root=(.03, -.04, -.07), R=(.03, -.13, .02, 30, 16))),
        (8.6, dict(fist=(.40, .26, 1.14), haft=(.62, .24, .75), edge=(-.36, .93, 0), hips=(6, 0, -10), torso=(8, 0, 18), root=(0, .08, -.05),
                   R=(.02, .16, .09, -14, 0), pole=HIGH)),
        (10, dict(fist=(.12, .56, .86), haft=(.04, .99, -.10), edge=(-.86, -.02, -.51), hips=(8, 0, -22), torso=(19, -7, -20), root=(-.01, .16, -.12),
                  R=(.02, .30, 0, 0, 0), L=(.02, -.10, 0, 26, 10), off=(-.48, .02, .80), pole=LOW)),
        (11.6, dict(fist=(-.20, .50, .68), haft=(-.72, .62, -.32), edge=(-.62, -.76, -.10), torso=(23, -9, -44), root=(-.02, .19, -.14), pole=LOW)),
        (14.5, dict(AFTER_A, fist=(-.35, .28, .62), haft=(-.96, -.06, -.28), edge=(.05, -.99, .02), torso=(22, -9, -62), hips=(5, 0, -31), root=(-.03, .19, -.145), off=(-.46, -.24, .70))),
        (24, AFTER_A), (29, dict(AFTER_A, R=(.02, .12, .05, 0, 0), L=(.02, -.04, .02, 14, 8)))], settle=(23, 34))
    # Back the other way, flat at chest height, the other foot stepping through.
    s.perform('Swing_B', 34, [
        (0, AFTER_A),
        (4, dict(fist=(-.32, .16, .92), haft=(-.78, -.56, .28), edge=(-.56, .82, .06), hips=(4, 0, -34), torso=(16, -10, -70), root=(-.05, .02, -.13),
                 R=(.02, .12, 0, 0, 0), L=(.03, -.14, .02, 24, 10), off=(-.50, -.16, .80), pole=(.6, .5, -.3))),
        (6.6, dict(fist=(-.31, .18, .95), haft=(-.74, -.62, .26), edge=(-.62, .78, .06), torso=(15, -10, -72), hips=(4, 0, -26), root=(-.03, .05, -.11), L=(.02, .02, .08, 8, 4))),
        (8.5, dict(fist=(-.08, .52, .94), haft=(-.66, .74, .10), edge=(.74, .67, -.04), hips=(5, 0, 6), torso=(15, -2, -28), root=(0, .13, -.09), L=(.02, .26, .05, -14, 0), off=(-.46, .10, .82))),
        (10, dict(fist=(.20, .60, .95), haft=(.10, .99, .03), edge=(.99, -.10, -.06), hips=(5, 0, 20), torso=(15, 5, 14), root=(.02, .17, -.12),
                  R=(.03, -.08, 0, 24, 12), L=(.02, .29, 0, 0, 0), off=(-.40, .28, .80), pole=LOW)),
        (11.6, dict(fist=(.46, .38, .99), haft=(.80, .59, .10), edge=(.59, -.80, -.06), torso=(12, 7, 40), root=(.03, .18, -.13))),
        (14.5, dict(AFTER_B, fist=(.54, -.12, 1.05), haft=(.90, -.36, .24), edge=(-.37, -.93, 0), torso=(8, 8, 63), hips=(2, 0, 30), root=(.03, .16, -.12))),
        (25, AFTER_B), (29, dict(AFTER_B, L=(.02, .10, .05, 0, 0), R=(.02, -.04, .02, 12, 8)))], settle=(24, 34))
    # Both hands, both feet off the ground, straight down.
    s.perform('Swing_C', 44, [
        (0, dict(AFTER_B, hold=(0, .13), air=(0,))),
        (3.4, dict(fist=(.36, .16, .98), haft=(.34, -.46, .82), edge=(.10, .86, .50), hips=(10, 0, 12), torso=(26, 0, 24), look=(-2, 0), root=(0, .02, -.17), pole=HIGH,
                   R=(.03, -.04, 0, 14, 10), L=(.03, .10, 0, 0, 6), hold=(.9, .13), air=(0,))),
        (7, dict(fist=(.13, -.02, 1.40), haft=(.02, -.80, .60), edge=(0, .60, .80), hips=(-10, 0, 4), torso=(-22, 0, 6), look=(8, 0), root=(0, .06, .17), pole=HIGH,
                 R=(.04, -.10, .22, 42, 10), L=(.04, .0, .27, 34, 8), hold=(1, .13))),
        (9, dict(fist=(.11, .02, 1.42), haft=(.01, -.86, .50), edge=(0, .50, .86), hips=(-6, 0, 2), torso=(-24, 0, 3), root=(0, .12, .20),
                 R=(.04, .06, .26, 20, 8), L=(.04, -.16, .28, 46, 10), pole=HIGH)),
        (10.6, dict(fist=(.09, .42, 1.28), haft=(0, .42, .91), edge=(0, .91, -.42), hips=(8, 0, 0), torso=(12, 0, 0), look=(0, 0), root=(0, .17, .02), pole=HIGH, R=(.05, .20, .07, -8, 8), L=(.05, -.14, .10, 40, 12))),
        (12, dict(fist=(.05, .62, .76), haft=(0, .99, -.12), edge=(0, -.12, -.99), hips=(15, 0, 0), torso=(38, 0, -3), look=(-6, 0), root=(0, .18, -.15),
                  R=(.05, .24, 0, 0, 10), L=(.05, -.12, 0, 34, 14), pole=SLAM)),
        (13.8, dict(AFTER_C, fist=(.03, .54, .50), haft=(0, .975, -.22), edge=(0, -.22, -.975), torso=(47, 0, -4), root=(0, .18, -.215))),
        (17, dict(AFTER_C, fist=(.03, .56, .60), haft=(0, .995, -.10), edge=(0, -.10, -.995), torso=(40, 0, -4), root=(0, .16, -.18))),
        (28, AFTER_C), (38, dict(AFTER_C, fist=(.22, .34, .62), haft=(.05, .62, .78), edge=(.05, .78, -.62), torso=(16, 0, 4), hips=(6, 0, 2), root=(0, .06, -.08),
                                 R=(.03, .10, .04, 0, 8), L=(.03, -.05, 0, 14, 10)))], settle=(33, 44), sway=30.)

def heavy(s):
    # The head swings out behind, over the top and down, with a stamp of the leading foot.
    s.perform('Heavy_Swing', 42, [
        (0, dict(fist=(.36, .20, .74), haft=(.34, .10, .93), edge=(.10, .99, -.10), hips=(4, 0, 6), torso=(10, 0, 14), root=(.01, 0, -.06),
                 R=(.03, 0, 0, 0, 10), L=(.03, .04, 0, 0, 8), hold=(.7, .13), off=(.1, .3, .6))),
        (6, dict(fist=(.42, -.06, .74), haft=(.52, -.78, .35), edge=(.80, .60, .1), hips=(8, 0, 26), torso=(14, 8, 56), look=(-2, 0), root=(.05, -.10, -.15),
                 R=(.05, -.18, 0, 0, 28), L=(.03, .10, 0, 0, 0), hold=(1, .13))),
        (11, dict(fist=(.22, .02, 1.38), haft=(.16, -.94, .30), edge=(.03, .30, .95), hips=(-8, 0, 16), torso=(-20, 4, 26), look=(6, 0), root=(.02, -.07, .03),
                  R=(.04, -.08, .14, 26, 12), L=(.03, .06, 0, 6, 0), pole=HIGH)),
        (13.8, dict(fist=(.17, .06, 1.42), haft=(.07, -.90, .43), edge=(0, .43, .90), torso=(-23, 2, 14), hips=(-6, 0, 8), root=(.01, .02, .03), R=(.04, .20, .20, -12, 6), L=(.03, .02, 0, 22, 4), pole=HIGH)),
        (15.5, dict(fist=(.12, .42, 1.28), haft=(.02, .38, .92), edge=(0, .92, -.38), torso=(10, 0, 4), hips=(6, 0, 0), look=(0, 0), root=(0, .14, -.04), R=(.05, .33, .07, -12, 6), pole=HIGH)),
        (17, dict(fist=(.06, .62, .80), haft=(0, .995, -.08), edge=(0, -.08, -.995), hips=(14, 0, -6), torso=(36, 0, -6), look=(-6, 0), root=(0, .20, -.16),
                  R=(.05, .32, 0, 0, 8), L=(.04, -.12, 0, 36, 12), pole=SLAM)),
        (18.6, dict(fist=(.04, .60, .57), haft=(0, .995, -.10), edge=(0, -.10, -.995), torso=(45, 0, -6), root=(0, .20, -.215))),
        (21, dict(fist=(.04, .60, .66), haft=(0, 1, .02), edge=(0, .02, -1), torso=(38, 0, -6), root=(0, .18, -.18))),
        (30, dict(AFTER_C, fist=(.05, .56, .62), haft=(0, .995, -.08), edge=(0, -.08, -.995), torso=(36, 0, -4), R=(.05, .28, 0, 0, 8))),
        (37, dict(fist=(.24, .34, .62), haft=(.05, .62, .78), edge=(.05, .78, -.62), torso=(16, 0, 4), hips=(6, 0, 2), root=(0, .07, -.08), R=(.03, .12, .05, 0, 8), L=(.03, -.05, 0, 14, 10)))],
        settle=(31, 42), sway=24.)
    # Hauled back round the hip, then flat across with the whole body behind it.
    s.perform('Heavy_B', 42, [
        (0, dict(AFTER_C, fist=(.05, .56, .62), haft=(0, .995, -.08), edge=(0, -.08, -.995), torso=(36, 0, -4), R=(.05, .28, 0, 0, 8))),
        (5, dict(fist=(.34, .34, .74), haft=(.72, .55, .42), edge=(.40, .20, -.90), hips=(8, 0, 14), torso=(20, 4, 34), look=(0, 0), root=(.05, .02, -.17), R=(.05, .06, .04, 0, 16), L=(.04, .02, 0, 10, 8))),
        (11, dict(fist=(.36, -.10, .82), haft=(.62, -.76, .16), edge=(.76, .63, .06), hips=(4, 0, 34), torso=(10, 10, 76), root=(.07, -.09, -.17), R=(.06, -.18, 0, 0, 34), L=(.03, .16, 0, 0, 0))),
        (13.8, dict(fist=(.36, -.10, .84), haft=(.66, -.73, .16), edge=(.73, .66, .06), torso=(9, 10, 78), hips=(5, 0, 24), root=(.05, 0, -.14), R=(.05, -.10, .05, 30, 18))),
        (15.5, dict(fist=(.38, .34, .88), haft=(.92, .38, .04), edge=(-.38, .92, .02), hips=(8, 0, -8), torso=(16, 0, 24), root=(.01, .12, -.12), R=(.04, .22, .06, -12, 4), off=(0, .4, .8))),
        (17, dict(fist=(.10, .60, .90), haft=(.06, .995, 0), edge=(-.995, .06, 0), hips=(8, 0, -24), torso=(19, -6, -16), root=(-.01, .19, -.14), R=(.03, .31, 0, 0, 0), L=(.03, -.12, 0, 32, 12))),
        (18.7, dict(fist=(-.18, .48, .90), haft=(-.78, .62, .04), edge=(-.62, -.78, .04), torso=(18, -8, -44), root=(-.03, .21, -.16))),
        (22, dict(AFTER_HB, fist=(-.36, .20, .94), haft=(-.95, -.24, .22), edge=(.24, -.97, .05), torso=(13, -9, -74), hips=(3, 0, -34), root=(-.04, .18, -.14))),
        (31, AFTER_HB), (37, dict(AFTER_HB, R=(.02, .12, .05, 0, 0), L=(.02, -.05, .02, 14, 8), root=(-.01, .06, -.08), hold=(.6, .13)))], settle=(30, 42), sway=30.)
    # Swung up over the far shoulder and into a leap that ends in a crater.
    s.perform('Heavy_C', 48, [
        (0, AFTER_HB),
        (5, dict(fist=(-.20, .34, .62), haft=(-.80, .10, -.30), edge=(-.2, -.95, .2), hips=(14, 0, -18), torso=(34, -6, -44), look=(-2, 0), root=(-.02, .04, -.21),
                 R=(.04, .12, 0, 0, 4), L=(.04, -.02, 0, 10, 10), air=(0,))),
        (9.5, dict(fist=(-.10, .28, 1.30), haft=(-.60, -.30, .74), edge=(-.35, .94, .1), hips=(-6, 0, -8), torso=(-8, 0, -24), look=(6, 0), root=(0, .05, .10), pole=(.9, .3, -.1),
                   R=(.05, .02, .10, 36, 8), L=(.05, -.06, .12, 40, 10))),
        (13.6, dict(fist=(.08, .0, 1.44), haft=(0, -.90, .43), edge=(0, .43, .90), hips=(-10, 0, 0), torso=(-26, 0, 4), look=(10, 0), root=(0, .13, .30), pole=HIGH,
                    R=(.06, .10, .38, 14, 8), L=(.06, -.18, .36, 54, 12))),
        (15.4, dict(fist=(.09, .42, 1.30), haft=(0, .34, .94), edge=(0, .94, -.34), hips=(8, 0, 0), torso=(10, 0, 0), look=(0, 0), root=(0, .20, .10), pole=HIGH, R=(.08, .26, .15, -8, 12), L=(.07, -.10, .20, 40, 16))),
        (17, dict(fist=(.05, .64, .72), haft=(0, .995, -.06), edge=(0, -.06, -.995), hips=(18, 0, 0), torso=(44, 0, -2), look=(-10, 0), root=(0, .22, -.19), R=(.09, .26, 0, 0, 18), L=(.09, .0, 0, 26, 24), pole=SLAM)),
        (18.7, dict(fist=(.04, .60, .53), haft=(0, .99, -.12), edge=(0, -.12, -.99), torso=(53, 0, -2), root=(0, .21, -.245))),
        (21.5, dict(fist=(.04, .60, .62), haft=(0, 1, 0), edge=(0, 0, -1), torso=(45, 0, -2), root=(0, .19, -.21))),
        (33, dict(fist=(.04, .56, .58), haft=(0, .995, -.08), edge=(0, -.08, -.995), torso=(42, 0, -2), root=(0, .17, -.20), R=(.08, .24, 0, 0, 16), L=(.08, .0, 0, 24, 22))),
        (42, dict(fist=(.24, .34, .62), haft=(.05, .62, .78), edge=(.05, .78, -.62), torso=(16, 0, 4), hips=(6, 0, 2), root=(0, .06, -.08), R=(.03, .10, .04, 0, 8), L=(.03, -.02, 0, 10, 10)))],
        settle=(37, 48), sway=30.)

def specials(s):
    # A turn right round on the ball of the foot, weapon out at arm's length and trailing the shoulders.
    s.perform('Sweep', 40, [
        (0, dict(AFTER_A, spin=(0, 0, 0), hold=(.6, .13))),
        (3.6, dict(fist=(-.16, .48, .74), haft=(-.66, .74, -.05), edge=(-.74, -.66, 0), hips=(10, 0, -30), torso=(24, 0, -42), look=(0, -50), root=(0, .04, -.19), spin=(0, 0, -26),
                   R=(.04, .06, 0, 0, 0), L=(.03, -.02, 0, 12, 10), hold=(1, .13))),
        (8, dict(fist=(.42, .34, .84), haft=(.86, .50, .02), edge=(-.50, .86, 0), hips=(4, 0, 0), torso=(12, 12, 30), look=(0, -30), root=(0, .02, -.06), spin=(0, 0, -205),
                 R=(.02, .02, .10, 26, 6), L=(-.02, 0, 0, 22, 6))),
        (12, dict(fist=(.18, .58, .88), haft=(.24, .97, .01), edge=(-.97, .24, 0), hips=(6, 0, -10), torso=(18, 4, 0), look=(0, 0), root=(0, .08, -.14), spin=(0, 0, -346),
                  R=(.05, .18, 0, 0, 6), L=(.04, -.08, 0, 26, 12))),
        (14, dict(fist=(-.16, .50, .88), haft=(-.74, .67, .04), edge=(-.67, -.74, 0), hips=(6, 0, -24), torso=(18, -6, -40), root=(-.02, .12, -.18), spin=(0, 0, -362), R=(.06, .24, 0, 0, 4), L=(.05, -.12, 0, 32, 16))),
        (18, dict(AFTER_HB, spin=(0, 0, -364), torso=(16, -9, -74), root=(-.04, .14, -.17), R=(.06, .24, 0, 0, 4), L=(.05, -.12, 0, 32, 16))),
        (22, dict(AFTER_HB, spin=(0, 0, -360), R=(.06, .24, 0, 0, 4), L=(.05, -.12, 0, 32, 16))),
        (30, dict(AFTER_HB, spin=(0, 0, -360), R=(.06, .24, 0, 0, 4), L=(.05, -.12, 0, 32, 16))),
        (35, dict(R=(.02, .10, .05, 0, 0), L=(.02, -.04, .02, 14, 8), hold=(.5, .13)))], settle=(28, 40), sway=40.)
    # From the heels, up past the enemy's chin, and the swing carries the dwarf off the ground.
    s.perform('Launch', 41, [
        (0, dict(AFTER_B, air=(0,), hold=(0, .13))),
        (5, dict(fist=(.46, -.10, .62), haft=(.66, -.74, -.12), edge=(.70, .66, -.2), hips=(14, 0, 30), torso=(36, 12, 58), look=(-6, 0), root=(.05, -.04, -.24),
                 R=(.06, -.10, 0, 0, 30), L=(.04, .16, 0, 0, 0), hold=(1, .13), air=(0,), off=(0, .4, .6))),
        (7.4, dict(fist=(.46, .02, .58), haft=(.80, -.50, -.30), edge=(.46, .84, -.1), torso=(34, 13, 52), hips=(12, 0, 16), root=(.04, .04, -.23), R=(.05, -.10, 0, 24, 20))),
        (9.4, dict(fist=(.34, .42, .66), haft=(.54, .78, -.32), edge=(-.22, .50, .84), hips=(6, 0, -4), torso=(18, 6, 14), look=(-2, 0), root=(.01, .12, -.10), R=(.05, -.10, 0, 34, 12), L=(.03, .18, 0, 6, 0))),
        (11, dict(fist=(.12, .56, 1.02), haft=(.06, .90, .43), edge=(0, -.43, .90), hips=(-4, 0, -14), torso=(-2, 0, -14), look=(-10, 0), root=(0, .16, .05), R=(.04, -.06, .03, 44, 10), L=(.03, .18, 0, 30, 0), air=(0,), pole=(.9, -.1, -.4))),
        (13, dict(fist=(.02, .26, 1.42), haft=(-.06, .24, .97), edge=(0, -.97, .24), hips=(-12, 0, -20), torso=(-20, -4, -30), look=(-16, 0), root=(0, .16, .24), R=(.03, .10, .30, 24, 6), L=(.03, .02, .20, 52, 4), pole=HIGH)),
        (15.5, dict(fist=(-.03, .10, 1.46), haft=(-.16, -.30, .94), edge=(.05, -.95, -.30), torso=(-23, -5, -36), root=(0, .16, .25), R=(.03, .12, .32, 18, 6), L=(.03, -.06, .22, 56, 4), pole=HIGH)),
        (18.5, dict(fist=(-.03, .08, 1.40), haft=(-.22, -.46, .86), edge=(.05, -.88, -.46), hips=(2, 0, -14), torso=(-4, -3, -30), look=(-6, 0), root=(0, .14, -.12), R=(.05, .20, 0, 0, 8), L=(.04, -.08, 0, 28, 12))),
        (27, dict(fist=(-.02, .12, 1.32), haft=(-.20, -.44, .87), edge=(.05, -.90, -.44), hips=(4, 0, -12), torso=(2, -2, -26), look=(0, 0), root=(0, .12, -.08), R=(.05, .20, 0, 0, 8), L=(.04, -.08, 0, 26, 12), hold=(1, .13))),
        (31, dict(fist=(.24, .34, 1.22), haft=(.10, .06, .99), edge=(.98, -.15, -.10), torso=(5, 0, -8), hold=(0, .13), pole=(.9, 0, -.4))),
        (35, dict(fist=(.38, .32, .90), haft=(.10, .35, .93), edge=(.30, .87, -.36), torso=(6, 0, 0), root=(0, .05, -.06), R=(.03, .08, .05, 0, 6), L=(.03, -.03, 0, 12, 8), hold=(0, .13), pole=LOW))],
        settle=(33, 41), sway=30.)
    # Coiled, weapon laid back over the shoulder, shaking with the strain.
    coil = dict(fist=(.25, .14, 1.02), haft=(.38, -.76, .53), edge=(.15, .58, .80), hips=(8, 0, 28), torso=(16, 8, 54), look=(2, 0), root=(.05, -.09, -.17),
                R=(.07, -.16, 0, 0, 30), L=(.05, .17, 0, 0, 4), hold=(1, .13), off=(0, .3, .9), pole=HIGH)
    shake = lambda size: (lambda k, f, v: (v[0]+size*sin(f*pi*.5*1.6), v[1], v[2]+size*sin(f*pi*.5*2.4+1)) if k == 'fist' else (v[0]+size*90*sin(f*pi*.5*1.6), v[1], v[2]-size*70*sin(f*pi*.5*2.4)) if k == 'torso' else v)
    s.perform('Charge', 20, [(0, coil), (10, dict(coil, fist=(.26, .12, 1.00), torso=(18, 9, 57), root=(.055, -.10, -.185))), (20, coil)], loop=True, sway=5., extra=shake(.008))
    s.perform('Smash', 36, [
        (0, coil),
        (2, dict(fist=(.20, .10, 1.42), haft=(.08, -.62, .78), edge=(0, .78, .62), hips=(-2, 0, 8), torso=(-10, 2, 18), root=(.02, .06, .04), R=(.05, .10, .14, 6, 10), L=(.05, .15, 0, 16, 2), pole=HIGH)),
        (3.6, dict(fist=(.12, .48, 1.24), haft=(.02, .50, .87), edge=(0, .87, -.50), hips=(10, 0, -4), torso=(16, 0, 2), look=(0, 0), root=(0, .18, -.04), R=(.06, .34, .06, -10, 8), pole=HIGH)),
        (5, dict(fist=(.05, .64, .76), haft=(0, .995, -.08), edge=(0, -.08, -.995), hips=(16, 0, -6), torso=(40, 0, -6), look=(-8, 0), root=(0, .22, -.18), R=(.07, .34, 0, 0, 10), L=(.06, -.06, 0, 38, 14), pole=SLAM)),
        (6.8, dict(fist=(.04, .60, .52), haft=(0, .99, -.13), edge=(0, -.13, -.99), torso=(53, 0, -6), root=(0, .22, -.25))),
        (9.5, dict(fist=(.04, .60, .62), haft=(0, 1, 0), edge=(0, 0, -1), torso=(45, 0, -6), root=(0, .20, -.21))),
        (22, dict(fist=(.04, .56, .57), haft=(0, .995, -.09), edge=(0, -.09, -.995), torso=(43, 0, -5), hips=(14, 0, -4), look=(-6, 0), root=(0, .18, -.205), R=(.06, .30, 0, 0, 10), L=(.06, -.06, 0, 36, 14), hold=(1, .13))),
        (31, dict(fist=(.24, .34, .62), haft=(.05, .62, .78), edge=(.05, .78, -.62), torso=(16, 0, 4), hips=(6, 0, 2), root=(0, .07, -.08), R=(.03, .12, .05, 0, 8), L=(.03, -.03, 0, 12, 10), hold=(.4, .13)))],
        settle=(25, 36), sway=30., early=False)

def pike(s):
    LEAD = .34
    AFTER_T = dict(fist=(.22, .52, .82), haft=(-.05, .99, .02), edge=(1, .05, 0), hips=(6, 0, -20), torso=(22, 0, -26), root=(0, .22, -.15),
                   L=(.03, .30, 0, 0, 0), R=(.04, -.14, 0, 34, 16), hold=(1, -.10), pole=(.8, .1, -.6))
    AFTER_TB = dict(fist=(.28, .50, 1.00), haft=(-.04, .96, -.27), edge=(1, .04, 0), hips=(8, 0, -18), torso=(28, 0, -30), root=(0, .22, -.14),
                    R=(.03, .32, 0, 0, 0), L=(.04, -.12, 0, 34, 14), hold=(1, -.08), pole=HIGH)
    s.perform('Thrust', 27, [
        (0, dict(fist=(.31, .12, .80), haft=(-.12, .99, .05), edge=(1, .12, 0), hips=(2, 0, 14), torso=(6, 0, 34), root=(.01, -.05, -.07), L=(.03, .12, 0, 0, 0), R=(.04, -.06, 0, 0, 22), hold=(1, -LEAD), pole=(.8, .1, -.6))),
        (2.7, dict(fist=(.33, -.02, .78), haft=(-.16, .98, .10), edge=(1, .16, 0), hips=(0, 0, 26), torso=(2, 4, 58), root=(.03, -.13, -.10), L=(.03, .16, .05, -10, 0), R=(.05, -.14, 0, 0, 30), hold=(1, -LEAD))),
        (4.2, dict(fist=(.27, .36, .82), haft=(-.08, .995, .04), edge=(1, .08, 0), hips=(6, 0, 0), torso=(14, 0, 16), root=(.01, .08, -.10), L=(.03, .30, .05, -12, 0), hold=(1, -.24))),
        (5.5, dict(AFTER_T, fist=(.20, .66, .84), haft=(-.03, 1, 0), torso=(24, 0, -34), hips=(8, 0, -24), root=(0, .26, -.16))),
        (7.2, dict(AFTER_T, fist=(.20, .68, .83), torso=(25, 0, -37), root=(0, .27, -.17))),
        (15, AFTER_T), (21, dict(fist=(.27, .36, .86), haft=(-.08, .99, .05), torso=(10, 0, 0), hips=(3, 0, 0), root=(0, .06, -.07), L=(.03, .12, .05, 0, 0), R=(.03, -.06, 0, 12, 14)))],
        pike=True, settle=(16, 27))
    # The second is driven down from the shoulder, on the other foot.
    s.perform('Thrust_B', 28, [
        (0, AFTER_T),
        (2.8, dict(fist=(.32, -.10, 1.22), haft=(-.12, .97, -.20), edge=(1, .12, 0), hips=(-2, 0, 22), torso=(-8, 6, 50), root=(.02, .0, -.06), L=(.03, .12, 0, 0, 0), R=(.04, -.02, .08, 22, 12), hold=(1, -LEAD), pole=HIGH)),
        (4.2, dict(fist=(.32, .32, 1.16), haft=(-.08, .98, -.18), edge=(1, .08, 0), hips=(6, 0, 0), torso=(12, 0, 12), root=(.01, .12, -.07), R=(.03, .26, .07, -12, 2), hold=(1, -.22), pole=HIGH)),
        (5.5, dict(AFTER_TB, fist=(.28, .62, 1.02), haft=(-.03, .97, -.24), torso=(30, 0, -34), root=(0, .26, -.15))),
        (7.2, dict(AFTER_TB, fist=(.27, .63, .98), torso=(33, 0, -38), root=(0, .27, -.17))),
        (16, AFTER_TB), (22, dict(fist=(.27, .36, .88), haft=(-.08, .99, .05), torso=(10, 0, 0), hips=(3, 0, 0), root=(0, .06, -.07), R=(.03, .12, .05, 0, 4), L=(.03, -.04, 0, 12, 10)))],
        pike=True, settle=(17, 28))
    # The last is thrown with the whole body, both feet leaving the ground.
    lunge = dict(fist=(.20, .72, .82), haft=(-.02, 1, -.03), edge=(1, .02, 0), hips=(20, 0, -26), torso=(40, 0, -40), look=(-4, 0), root=(0, .34, -.19),
                 L=(.04, .44, 0, 0, 0), R=(.05, -.10, 0, 46, 14), hold=(.6, -.06), pole=(.8, .1, -.6), off=(-.42, .10, 1.0))
    s.perform('Thrust_C', 42, [
        (0, dict(AFTER_TB, air=(0,), off=(-.3, .5, .9))),
        (4, dict(fist=(.33, -.04, .68), haft=(-.16, .98, .12), edge=(1, .16, 0), hips=(6, 0, 32), torso=(14, 8, 70), look=(0, 0), root=(.05, -.12, -.21), R=(.06, -.14, 0, 0, 34), L=(.04, .10, 0, 0, 0), hold=(1, -LEAD), pole=(.8, .1, -.6))),
        (6.8, dict(fist=(.32, .10, .80), haft=(-.12, .99, .04), edge=(1, .12, 0), hips=(8, 0, 12), torso=(16, 4, 46), root=(.02, .12, .06), R=(.05, -.18, .10, 50, 14), L=(.04, .28, .22, -16, 0), hold=(1, -.30))),
        (9, dict(lunge, fist=(.20, .76, .85), root=(0, .34, -.15))),
        (10.8, dict(lunge, fist=(.19, .77, .81), torso=(44, 0, -46), root=(0, .37, -.215))),
        (25, lunge), (35, dict(fist=(.27, .36, .86), haft=(-.08, .99, .05), torso=(12, 0, 0), look=(0, 0), hips=(4, 0, 0), root=(0, .10, -.08), L=(.03, .16, .05, 0, 0), R=(.03, -.04, 0, 14, 12), hold=(1, -.30)))],
        pike=True, settle=(30, 42), sway=30.)
    s.perform('Pike_Sweep', 40, [
        (0, dict(AFTER_T, spin=(0, 0, 0))),
        (3.6, dict(fist=(-.10, .40, .84), haft=(-.80, .58, -.05), edge=(.58, .80, 0), hips=(8, 0, -30), torso=(20, 0, -44), look=(0, -50), root=(0, .04, -.18), spin=(0, 0, -26), pole=(.6, .2, -.6),
                   R=(.04, .02, 0, 0, 0), L=(.03, .04, 0, 12, 10), hold=(1, -.18))),
        (8, dict(fist=(.40, .30, .92), haft=(.88, .47, .02), edge=(.47, -.88, 0), hips=(4, 0, 0), torso=(12, 12, 34), look=(0, -30), root=(0, .02, -.06), spin=(0, 0, -205), pole=LOW,
                 R=(.02, .02, .10, 26, 6), L=(-.02, 0, 0, 22, 6), hold=(.4, -.10))),
        (12, dict(fist=(.20, .56, .92), haft=(.24, .97, -.02), edge=(.97, -.24, 0), hips=(6, 0, -10), torso=(18, 4, 0), look=(0, 0), root=(0, .08, -.14), spin=(0, 0, -346), R=(.05, .18, 0, 0, 6), L=(.04, -.08, 0, 26, 12), hold=(1, -.14))),
        (14, dict(fist=(-.08, .48, .92), haft=(-.72, .69, 0), edge=(.69, .72, 0), hips=(6, 0, -24), torso=(18, -6, -40), root=(-.02, .12, -.18), spin=(0, 0, -362), R=(.06, .24, 0, 0, 4), L=(.05, -.12, 0, 32, 16), hold=(1, -.16))),
        (18, dict(fist=(-.22, .26, .94), haft=(-.98, .16, .04), edge=(.16, .98, 0), torso=(16, -8, -66), root=(-.04, .14, -.16), spin=(0, 0, -364), pole=(.4, .4, -.7))),
        (28, dict(fist=(-.18, .30, .92), haft=(-.95, .30, .04), edge=(.30, .95, 0), torso=(14, -7, -58), hips=(4, 0, -26), root=(-.03, .13, -.13), spin=(0, 0, -360), R=(.06, .24, 0, 0, 4), L=(.05, -.12, 0, 32, 16), hold=(1, -.18))),
        (34, dict(fist=(.20, .28, .92), haft=(-.2, .97, .05), edge=(.97, .2, 0), torso=(8, 0, -6), hips=(3, 0, -4), root=(0, .05, -.07), R=(.03, .08, .05, 0, 8), L=(.03, -.02, .02, 12, 8), hold=(1, -LEAD)))],
        pike=True, settle=(28, 40), sway=40.)
    # Point low, under the guard, then levered up until the dwarf hangs off it.
    s.perform('Pike_Launch', 38, [
        (0, dict(AFTER_TB, air=(0,))),
        (5, dict(fist=(.36, .10, .68), haft=(-.06, .95, -.30), edge=(1, .06, 0), hips=(12, 0, 24), torso=(32, 10, 48), look=(-4, 0), root=(.03, -.06, -.23), R=(.06, -.12, 0, 0, 28), L=(.04, .18, 0, 0, 0), hold=(1, -LEAD), pole=(.8, .1, -.6))),
        (7.6, dict(fist=(.35, .14, .66), haft=(-.05, .95, -.30), torso=(34, 9, 40), hips=(12, 0, 12), root=(.03, .04, -.22), hold=(1, -LEAD), R=(.05, -.12, 0, 22, 20))),
        (9.5, dict(fist=(.22, .40, .72), haft=(-.03, .99, -.05), hips=(6, 0, -4), torso=(20, 4, 10), look=(-2, 0), root=(.01, .14, -.12), R=(.05, -.12, 0, 34, 14), hold=(1, -.26))),
        (11, dict(fist=(.14, .48, .98), haft=(0, .88, .47), edge=(1, 0, 0), hips=(-4, 0, -10), torso=(0, 0, -10), look=(-10, 0), root=(0, .18, .04), R=(.04, -.08, .03, 44, 10), L=(.03, .20, 0, 30, 0), hold=(1, -.24), pole=(.9, -.1, -.4))),
        (13, dict(fist=(.10, .32, 1.24), haft=(0, .46, .89), hips=(-12, 0, -14), torso=(-18, -3, -22), look=(-16, 0), root=(0, .18, .23), R=(.03, .10, .30, 24, 6), L=(.03, .02, .20, 52, 4), hold=(1, -.22), pole=HIGH)),
        (15.5, dict(fist=(.08, .24, 1.28), haft=(0, .22, .97), torso=(-21, -4, -26), root=(0, .18, .24), R=(.03, .12, .32, 18, 6), L=(.03, -.06, .22, 56, 4))),
        (18.5, dict(fist=(.10, .30, 1.12), haft=(0, .34, .94), hips=(4, 0, -10), torso=(4, -2, -22), look=(-4, 0), root=(0, .14, -.13), R=(.05, .20, 0, 0, 8), L=(.04, -.08, 0, 28, 12))),
        (26, dict(fist=(.12, .32, 1.06), haft=(0, .42, .90), torso=(8, -2, -18), look=(0, 0), root=(0, .12, -.09), R=(.05, .20, 0, 0, 8), L=(.04, -.08, 0, 26, 12), hold=(1, -.24))),
        (33, dict(fist=(.27, .36, .88), haft=(-.05, .98, .15), torso=(8, 0, 0), hips=(3, 0, 0), root=(0, .05, -.06), R=(.03, .08, .05, 0, 6), L=(.03, -.02, 0, 12, 8), hold=(1, -LEAD)))],
        pike=True, settle=(27, 38), sway=30.)
    # Raised over the shoulder like a harpoon, then driven down through whatever is in front.
    coil = dict(fist=(.34, -.14, 1.22), haft=(-.14, .97, -.17), edge=(1, .14, 0), hips=(4, 0, 28), torso=(-2, 8, 58), look=(4, 0), root=(.05, -.12, -.16), R=(.07, -.18, 0, 0, 32), L=(.05, .18, 0, 0, 0), hold=(1, -LEAD), pole=HIGH)
    shake = lambda k, f, v: (v[0]+.008*sin(f*pi*.8), v[1], v[2]+.008*sin(f*pi*1.2+1)) if k == 'fist' else (v[0]+.7*sin(f*pi*.8), v[1], v[2]-.6*sin(f*pi*1.2)) if k == 'torso' else v
    s.perform('Pike_Charge', 20, [(0, coil), (10, dict(coil, fist=(.35, -.17, 1.21), torso=(-3, 9, 61), root=(.055, -.13, -.175))), (20, coil)], pike=True, loop=True, sway=5., extra=shake)
    drive = dict(fist=(.26, .60, .84), haft=(-.02, .95, -.30), edge=(1, .02, 0), hips=(18, 0, -22), torso=(44, 0, -34), look=(-8, 0), root=(0, .30, -.21), R=(.04, .42, 0, 0, 4), L=(.05, -.08, 0, 44, 14), hold=(1, -.08), pole=(.9, -.1, -.4))
    s.perform('Pike_Smash', 36, [
        (0, coil),
        (2, dict(fist=(.32, .02, 1.34), haft=(-.12, .96, -.24), hips=(2, 0, 8), torso=(-4, 4, 36), root=(.02, .08, .02), R=(.05, .12, .15, 0, 8), L=(.05, .16, 0, 16, 0), pole=HIGH)),
        (3.5, dict(fist=(.20, .42, 1.20), haft=(-.06, .96, -.28), hips=(12, 0, -8), torso=(20, 0, 4), look=(0, 0), root=(0, .22, -.08), R=(.04, .40, .06, -10, 4), hold=(1, -.22), pole=HIGH)),
        (5, dict(drive, fist=(.27, .66, .92), root=(0, .30, -.17))), (6.8, dict(drive, fist=(.26, .64, .78), torso=(50, 0, -40), root=(0, .31, -.24))), (20, drive),
        (30, dict(fist=(.27, .36, .86), haft=(-.08, .99, .05), torso=(12, 0, 0), look=(0, 0), hips=(4, 0, 0), root=(0, .08, -.08), R=(.03, .16, .05, 0, 6), L=(.03, -.02, 0, 14, 12), hold=(1, -.30)))],
        pike=True, settle=(25, 36), sway=30., early=False)

def dodge(s):
    # Chin in, over the shoulders and back onto the feet. The weapon lies across the body, along the axle.
    ball = dict(fist=(.20, .30, .66), haft=(-.97, .16, .18), edge=(.10, .95, -.2), hips=(4, 0, 0), torso=(56, 0, 0), look=(88, 0), root=(0, 0, 0), R=(.0, .20, .26, 20, 6), L=(.0, .16, .26, 20, 6), hold=(0, .13), off=(-.20, .36, .56), air=(1,), floor=(1,), pole=(.9, 0, -.4))
    s.perform('Roll', 12, [
        (0, dict(ball, spin=(8, 0, 0), torso=(34, 0, 0), look=(20, 0), fist=(.30, .34, .66), off=(-.24, .46, .60), R=(.02, .14, 0, 0, 6), L=(.02, -.14, 0, 34, 10), air=(0,), root=(0, .06, -.16))),
        (2, dict(ball, spin=(52, 0, 0), torso=(50, 0, 0), look=(70, 0), R=(.0, .02, .10, 30, 6), L=(.0, -.10, .10, 44, 6), root=(0, .04, 0))),
        (4, dict(ball, spin=(140, 0, 0))), (8, dict(ball, spin=(285, 0, 0))),
        (10, dict(ball, spin=(344, 0, 0), torso=(44, 0, 0), look=(30, 0), R=(.04, .22, .06, 0, 8), L=(.04, .04, .08, 10, 10))),
        (12, dict(ball, spin=(360, 0, 0), torso=(30, 0, 8), look=(0, 0), fist=(.36, .22, .70), haft=(.10, .60, .79), edge=(.1, .79, -.6), off=(-.36, .30, .64), R=(.05, .12, 0, 0, 10), L=(.05, -.10, 0, 24, 12), root=(0, 0, -.17), air=(0,)))],
        sway=0, early=False, fold=-30.)
    s.perform('Backstep', 10, [
        (0, dict(fist=(.36, .16, .74), haft=(.10, .50, .86), edge=(.1, .86, -.5), torso=(22, 0, 10), hips=(8, 0, 4), root=(0, .03, -.15), R=(.03, .10, 0, 0, 10), L=(.03, -.02, 0, 10, 8), off=(-.36, .30, .74), air=(0,))),
        (2.5, dict(fist=(.36, .30, .84), haft=(.04, .42, .90), edge=(0, .9, -.42), torso=(-6, 0, 16), hips=(-8, 0, 6), root=(0, -.06, .05), R=(.03, .20, .10, -18, 8), L=(.03, .04, .05, 30, 8), off=(-.38, .42, .96))),
        (5, dict(fist=(.38, .32, .82), torso=(-12, 0, 20), hips=(-10, 0, 8), root=(0, -.08, .10), R=(.04, .24, .20, -14, 8), L=(.04, .08, .14, 20, 8), off=(-.46, .38, 1.0))),
        (7.5, dict(fist=(.38, .20, .74), haft=(.08, .52, .85), torso=(18, 0, 18), hips=(8, 0, 8), root=(0, -.02, -.16), R=(.05, .16, 0, -4, 10), L=(.05, -.14, 0, 22, 12), off=(-.46, .22, .78))),
        (10, dict(fist=(.38, .18, .74), torso=(20, 0, 16), hips=(8, 0, 6), root=(0, 0, -.14), R=(.05, .12, 0, 0, 10), L=(.05, -.12, 0, 24, 12), off=(-.42, .24, .72)))], sway=20.)

def signature(s, pike=False):
    # The pike has its own copy, because it sits in the fist the other way about.
    name = 'Pike_Signature' if pike else 'Signature'
    role = s.role
    if role == 'vanguard':
        # The armoured shoulder goes in first with everything he weighs behind it.
        ram = dict(fist=(.36, -.36, .72), haft=(.62, -.62, .48), edge=(.70, .70, .0), hips=(16, 0, 34), torso=(34, -10, 70), look=(-2, 6), root=(0, .36, -.15), L=(.05, .44, 0, 0, 0), R=(.05, -.12, 0, 48, 18), hold=(0, .13), off=(-.02, .36, .82), pole=(.6, -.7, -.2))
        rows = [(0, dict(AFTER_C, air=(0,))),
            (6.5, dict(fist=(.10, .56, .72), haft=(.42, .30, .86), edge=(.1, .92, -.37), hips=(8, 0, -30), torso=(22, 6, -58), look=(0, 0), root=(-.05, -.12, -.21), R=(.05, .10, 0, 0, 0), L=(.05, -.18, 0, 0, 30), hold=(0, .13), off=(-.36, -.02, .74), pole=LOW)),
            (9.5, dict(fist=(.13, .56, .74), torso=(24, 6, -60), hips=(12, 0, -20), root=(-.03, -.04, -.20), L=(.05, -.10, .05, 24, 20), off=(-.34, .02, .76))),
            (12, dict(fist=(.44, .06, .72), haft=(.60, -.30, .74), edge=(.6, .8, 0), hips=(14, 0, 14), torso=(26, -6, 24), root=(0, .20, -.04), L=(.05, .36, .12, -14, 4), R=(.05, -.06, .02, 44, 14), off=(-.12, .34, .80))),
            (14, ram), (15.8, dict(ram, torso=(38, -12, 78), root=(0, .40, -.17), off=(.0, .40, .84))), (20, dict(ram, torso=(33, -10, 72), root=(0, .37, -.14))), (32, dict(ram, torso=(30, -9, 64), root=(0, .33, -.14), L=(.05, .40, 0, 0, 0))),
            (41, dict(fist=(.42, .06, .70), haft=(.20, .30, .93), edge=(.2, .93, -.3), torso=(12, 0, 18), hips=(5, 0, 8), root=(0, .10, -.08), L=(.03, .16, .05, 0, 0), R=(.03, -.04, 0, 16, 12), off=(-.36, .20, .66)))]
        s.perform(name, 48, rows, settle=(36, 48), pike=pike, sway=30.)
    elif role == 'warden':
        # Hauled up to its full height, held there, and brought down like the clapper of a great bell.
        toll = dict(fist=(.04, .60, .55), haft=(0, .99, -.12), edge=(0, -.12, -.99), hips=(20, 0, 0), torso=(48, 0, 0), look=(-4, 0), root=(0, .20, -.23), R=(.10, .22, 0, 0, 20), L=(.10, .10, 0, 8, 20), hold=(1, .13), pole=SLAM)
        ring = lambda k, f, v: (v[0], v[1], v[2]+.03*sin((f-15)*2.4)*max(0, 1-(f-15)/14)) if k == 'fist' and f > 15 else (v[0]+3*sin((f-15)*2.4+.5)*max(0, 1-(f-15)/14), v[1], v[2]) if k == 'torso' and f > 15 else v
        s.perform(name, 50, [(0, dict(AFTER_C, air=(0,))),
            (4, dict(fist=(.06, .36, .62), haft=(0, .60, .80), edge=(0, .80, -.60), hips=(12, 0, 0), torso=(30, 0, 0), look=(4, 0), root=(0, .02, -.21), R=(.08, .04, 0, 0, 16), L=(.08, -.02, 0, 0, 16), hold=(1, .13))),
            (8.5, dict(fist=(.05, .20, 1.46), haft=(0, .05, 1), edge=(0, 1, -.05), hips=(-6, 0, 0), torso=(-14, 0, 0), look=(-10, 0), root=(0, .04, .05), R=(.08, .04, 0, 34, 14), L=(.08, -.02, 0, 34, 14), pole=(.95, .1, -.1))),
            (11.4, dict(fist=(.05, .06, 1.48), haft=(0, -.50, .87), edge=(0, .87, .50), hips=(-10, 0, 0), torso=(-25, 0, 0), look=(0, 0), root=(0, .05, .10), R=(.08, .06, .02, 42, 14), L=(.08, 0, .02, 42, 14), pole=HIGH)),
            (12.7, dict(fist=(.06, .46, 1.30), haft=(0, .40, .92), edge=(0, .92, -.40), hips=(8, 0, 0), torso=(12, 0, 0), root=(0, .14, -.02), R=(.10, .20, .06, 0, 18), L=(.10, .08, .04, 14, 18), pole=HIGH)),
            (14, dict(toll, fist=(.05, .64, .74), haft=(0, .995, -.05), edge=(0, -.05, -.995), torso=(42, 0, 0), root=(0, .20, -.18))),
            (15.8, dict(toll, torso=(53, 0, 0), root=(0, .20, -.25))), (34, dict(toll, torso=(43, 0, 0), fist=(.04, .57, .57), root=(0, .17, -.21))),
            (43, dict(fist=(.24, .34, .62), haft=(.05, .62, .78), edge=(.05, .78, -.62), torso=(16, 0, 4), hips=(6, 0, 2), look=(0, 0), root=(0, .06, -.08), R=(.04, .10, .04, 0, 10), L=(.04, .02, 0, 6, 10)))],
            settle=(38, 50), pike=pike, sway=36., extra=ring)
    elif role == 'engineer':
        # The hammer does the work: it drags him round once, off his feet, and then down.
        s.perform(name, 48, [(0, dict(AFTER_C, spin=(0, 0, 0), air=(0,))),
            (3.6, dict(fist=(.40, .10, .66), haft=(.86, -.36, -.12), edge=(.36, .92, 0), hips=(10, 0, 22), torso=(24, 6, 52), look=(0, 10), root=(.04, -.02, -.21), spin=(0, 0, 0), R=(.06, -.06, 0, 0, 24), L=(.05, .12, 0, 0, 4), hold=(1, .13))),
            (6.6, dict(fist=(.44, .34, .84), haft=(.84, .54, .10), edge=(-.54, .84, 0), hips=(6, 0, 0), torso=(8, -10, 26), look=(0, -20), root=(0, .02, .02), spin=(0, -10, -130), R=(.04, -.02, .10, 34, 8), L=(.0, .06, .02, 30, 4), off=(.1, .5, .8))),
            (9.6, dict(fist=(.34, .38, 1.16), haft=(.60, .30, .74), edge=(-.45, .89, 0), hips=(-4, 0, 0), torso=(-10, -6, 16), look=(4, -10), root=(0, .06, .24), spin=(0, -10, -290), R=(.05, .02, .32, 40, 8), L=(.04, .04, .26, 44, 4), pole=HIGH)),
            (11.4, dict(fist=(.12, .06, 1.46), haft=(.06, -.62, .78), edge=(0, .78, .62), hips=(-8, 0, 0), torso=(-24, 0, 4), look=(6, 0), root=(0, .12, .27), spin=(0, 0, -350), R=(.06, .14, .34, 10, 10), L=(.06, -.16, .32, 54, 12), pole=HIGH)),
            (12.7, dict(fist=(.09, .44, 1.30), haft=(0, .36, .93), edge=(0, .93, -.36), hips=(8, 0, 0), torso=(12, 0, 0), look=(0, 0), root=(0, .18, .06), spin=(0, 0, -360), R=(.08, .26, .10, -8, 12), L=(.07, -.10, .14, 40, 14), pole=HIGH)),
            (14, dict(fist=(.05, .64, .72), haft=(0, .995, -.06), edge=(0, -.06, -.995), hips=(18, 0, 0), torso=(44, 0, -2), look=(-10, 0), root=(0, .22, -.19), spin=(0, 0, -360), R=(.09, .28, 0, 0, 16), L=(.08, -.06, 0, 34, 20), pole=SLAM)),
            (15.8, dict(fist=(.04, .60, .52), haft=(0, .99, -.13), edge=(0, -.13, -.99), torso=(54, 0, -2), root=(0, .21, -.25))),
            (18.5, dict(fist=(.04, .62, .68), haft=(0, .99, .10), edge=(0, .10, -.99), torso=(42, 0, -2), root=(0, .18, -.19))),
            (22, dict(fist=(.04, .58, .56), haft=(0, .995, -.09), edge=(0, -.09, -.995), torso=(47, 0, -2), root=(0, .18, -.22))),
            (33, dict(fist=(.04, .57, .57), torso=(43, 0, -2), root=(0, .17, -.205), R=(.08, .26, 0, 0, 14), L=(.08, -.06, 0, 32, 18), hold=(1, .13))),
            (42, dict(fist=(.24, .34, .62), haft=(.05, .62, .78), edge=(.05, .78, -.62), torso=(16, 0, 4), hips=(6, 0, 2), root=(0, .06, -.08), R=(.03, .10, .04, 0, 8), L=(.03, -.02, 0, 10, 10), hold=(.4, .13)))],
            settle=(37, 48), pike=pike, sway=44.)
    else:
        # Up and round like a thrown axe, then the cut comes with the landing.
        land = dict(fist=(-.26, .40, .52), haft=(-.86, .36, -.18), edge=(-.38, -.90, -.2), hips=(14, 0, -26), torso=(36, -8, -52), look=(-6, 0), root=(-.02, .22, -.23), R=(.06, .34, 0, 0, 4), L=(.06, -.10, 0, 42, 22), off=(-.50, -.16, 1.02), pole=LOW)
        s.perform(name, 46, [(0, dict(AFTER_C, spin=(0, 0, 0), air=(0,))),
            (3.6, dict(fist=(.42, .0, .70), haft=(.60, -.76, .10), edge=(.76, .6, 0), hips=(12, 0, 24), torso=(32, 8, 56), look=(-4, 0), root=(.03, 0, -.23), spin=(0, 0, 14), R=(.04, -.04, 0, 0, 20), L=(.04, .10, 0, 0, 0), hold=(0, .13), off=(-.10, .44, .76))),
            (6.4, dict(fist=(.50, .16, 1.02), haft=(.84, .04, .54), edge=(-.1, .99, 0), hips=(0, 0, 0), torso=(2, 0, 18), look=(0, -30), root=(0, .06, .26), spin=(14, 0, -96), R=(.0, .14, .36, 10, 4), L=(.02, -.18, .28, 56, 6), off=(-.46, .16, 1.04), pole=HIGH)),
            (9.4, dict(fist=(.48, .10, 1.18), haft=(.74, -.20, .64), edge=(.1, .96, .2), torso=(-4, 0, 20), look=(0, -30), root=(0, .12, .48), spin=(18, 0, -238), R=(.0, .16, .66, 8, 4), L=(.02, -.10, .62, 60, 6), off=(-.48, .06, 1.10), pole=HIGH)),
            (12, dict(fist=(.38, .16, 1.24), haft=(.50, -.40, .77), edge=(-.1, .87, .48), hips=(6, 0, 0), torso=(4, 6, 24), look=(0, 0), root=(0, .18, .24), spin=(8, 0, -346), R=(.03, .32, .32, -10, 4), L=(.04, -.14, .34, 50, 12), off=(-.36, .30, 1.0), pole=HIGH)),
            (14, dict(fist=(.12, .62, .78), haft=(.10, .97, -.22), edge=(-.72, -.08, -.69), hips=(14, 0, -18), torso=(32, -4, -18), look=(-6, 0), root=(0, .24, -.17), spin=(0, 0, -360), R=(.05, .36, 0, 0, 4), L=(.05, -.10, 0, 40, 16), off=(-.50, .02, .96), pole=LOW)),
            (15.8, dict(land, torso=(40, -10, -56), root=(-.02, .26, -.25), spin=(0, 0, -360))), (19, dict(land, spin=(0, 0, -360))), (31, dict(land, torso=(32, -7, -46), root=(-.02, .20, -.21), spin=(0, 0, -360))),
            (40, dict(fist=(.10, .34, .60), haft=(-.10, .70, .70), edge=(.1, .7, -.7), hips=(5, 0, -6), torso=(12, 0, -10), look=(0, 0), root=(0, .08, -.08), R=(.03, .14, .05, 0, 6), L=(.03, -.04, 0, 14, 10), off=(-.42, .06, .66)))],
            settle=(35, 46), pike=pike, sway=44.)

def riding(s):
    """Seated versions: the legs stay in the saddle and the blow leans out over the weapon-side stirrup."""
    s.perform('Ride_Axe_Swing', 28, [
        (0, dict(fist=(.42, .06, .94), haft=(.30, -.20, .93), edge=(.1, .95, .2), torso=(2, 0, 20), pole=HIGH, off=(-.18, .34, .66))),
        (5.5, dict(fist=(.42, -.18, 1.26), haft=(.34, -.82, .45), edge=(.1, .5, .86), torso=(-8, 6, 50), pole=HIGH)),
        (8.4, dict(fist=(.46, .26, 1.18), haft=(.62, .20, .76), edge=(-.3, .95, 0), torso=(6, 10, 22), pole=HIGH)),
        (10, dict(fist=(.34, .52, .84), haft=(.26, .94, -.22), edge=(-.72, 0, -.69), torso=(20, 14, 0), pole=LOW)),
        (12, dict(fist=(.06, .48, .78), haft=(-.60, .76, -.24), edge=(-.76, -.62, -.1), torso=(20, 8, -26))),
        (15, dict(fist=(-.16, .36, .82), haft=(-.92, .30, -.1), edge=(-.3, -.95, 0), torso=(14, 2, -46))),
        (20, dict(fist=(-.10, .38, .84), haft=(-.86, .45, -.05), edge=(-.45, -.88, 0), torso=(12, 2, -38)))], seated=True, settle=(18, 28))
    s.perform('Ride_Swing_B', 28, [
        (0, dict(fist=(-.10, .38, .84), haft=(-.86, .45, -.05), edge=(-.45, -.88, 0), torso=(12, 2, -38), off=(-.18, .34, .66))),
        (4.5, dict(fist=(-.24, .24, .98), haft=(-.82, -.40, .40), edge=(-.42, .90, .05), torso=(10, -4, -58), pole=(.6, .4, -.4))),
        (8.4, dict(fist=(.02, .52, .96), haft=(-.60, .79, .10), edge=(.79, .60, 0), torso=(14, 4, -20), pole=LOW)),
        (10, dict(fist=(.30, .56, .92), haft=(.20, .98, 0), edge=(.98, -.20, 0), torso=(15, 12, 14))),
        (12, dict(fist=(.52, .30, .98), haft=(.88, .46, .08), edge=(.46, -.88, 0), torso=(10, 12, 40))),
        (15, dict(fist=(.54, -.06, 1.04), haft=(.92, -.32, .22), edge=(-.33, -.94, 0), torso=(6, 9, 56))),
        (20, dict(fist=(.53, -.02, 1.00), haft=(.93, -.20, .30), edge=(-.20, -.98, 0), torso=(5, 7, 46)))], seated=True, settle=(18, 28))
    slam = dict(fist=(.42, .46, .62), haft=(.30, .93, -.20), edge=(.05, -.22, -.97), torso=(30, 20, 6), look=(6, 14), hold=(0, .13), pole=(.7, -.5, -.3))
    def chop(name, length, wind, hit):
        s.perform(name, length, [
            (0, dict(fist=(.40, .10, .90), haft=(.30, -.10, .95), edge=(.1, .99, .1), torso=(4, 2, 18), off=(-.18, .34, .66))),
            (wind, dict(fist=(.34, -.06, 1.38), haft=(.22, -.88, .42), edge=(.05, .43, .90), torso=(-16, 6, 36), look=(4, 8), pole=HIGH)),
            (hit-1.6, dict(fist=(.36, .34, 1.28), haft=(.20, .40, .89), edge=(.05, .90, -.42), torso=(8, 12, 18), pole=HIGH)),
            (hit, dict(slam, fist=(.40, .54, .78), haft=(.24, .97, -.08))), (hit+1.8, slam), (hit+4, dict(slam, fist=(.42, .48, .68), torso=(26, 18, 6))),
            (hit+10, dict(slam, fist=(.42, .46, .66), torso=(25, 17, 7)))], seated=True, settle=(hit+8, length), sway=22.)
    chop('Ride_Heavy_Swing', 36, 12, 17)
    s.perform('Ride_Heavy_B', 36, [
        (0, dict(slam, fist=(.42, .46, .66), torso=(25, 17, 7), off=(-.18, .34, .66))),
        (7, dict(fist=(.52, .10, .84), haft=(.92, -.20, .10), edge=(.2, .97, 0), torso=(10, 12, 40), look=(0, 0), pole=LOW)),
        (13, dict(fist=(.44, -.18, .96), haft=(.70, -.70, .16), edge=(.7, .71, 0), torso=(2, 10, 60))),
        (15.4, dict(fist=(.52, .28, .92), haft=(.93, .35, .03), edge=(-.35, .93, 0), torso=(12, 12, 26))),
        (17, dict(fist=(.26, .56, .90), haft=(.22, .97, 0), edge=(-.97, .22, 0), torso=(18, 8, -2))),
        (19, dict(fist=(-.04, .46, .90), haft=(-.72, .69, .04), edge=(-.69, -.72, 0), torso=(16, 2, -30))),
        (22, dict(fist=(-.20, .28, .96), haft=(-.97, .10, .18), edge=(-.1, -.99, 0), torso=(12, -2, -52))),
        (27, dict(fist=(-.16, .32, .94), haft=(-.95, .22, .18), edge=(-.2, -.97, 0), torso=(11, -1, -44)))], seated=True, settle=(25, 36), sway=26.)
    # Starts high rather than from the standing charge, because the seat leaves no room for the coil.
    s.perform('Ride_Smash', 30, [
        (0, dict(fist=(.34, -.10, 1.30), haft=(.22, -.88, .42), edge=(.05, .43, .90), torso=(-14, 6, 40), look=(4, 8), pole=HIGH, off=(-.18, .34, .66))),
        (2, dict(fist=(.34, -.02, 1.42), haft=(.20, -.66, .72), edge=(.05, .73, .67), torso=(-16, 7, 30), pole=HIGH)),
        (3.6, dict(fist=(.36, .38, 1.24), haft=(.20, .50, .84), edge=(.05, .84, -.5), torso=(12, 13, 16), pole=HIGH)),
        (5, dict(slam, fist=(.40, .54, .78), haft=(.24, .97, -.08))), (6.8, dict(slam, torso=(36, 23, 6))), (9.5, dict(slam, fist=(.42, .48, .68), torso=(28, 19, 6))), (18, dict(slam, fist=(.42, .46, .64)))],
        seated=True, settle=(17, 30), sway=26., early=False)
    s.perform('Ride_Thrust', 24, [
        (0, dict(fist=(.36, .0, .92), haft=(.06, .99, -.05), edge=(1, -.06, 0), torso=(4, 2, 30), off=(-.18, .34, .66), pole=(.8, .1, -.6))),
        (2.7, dict(fist=(.40, -.20, .94), haft=(.06, .99, -.05), torso=(-2, 6, 50))),
        (5.5, dict(fist=(.30, .60, .92), haft=(.05, .98, -.16), torso=(20, 10, -10))), (7.2, dict(fist=(.29, .62, .90), torso=(22, 10, -14))),
        (16, dict(fist=(.30, .52, .90), torso=(17, 8, -8)))], pike=True, seated=True, settle=(16, 24))

def melee(s):
    for part in (light, heavy, specials, pike, dodge, signature, riding): part(s)
    signature(s, True)
