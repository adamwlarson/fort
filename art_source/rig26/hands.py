"""Finger curl for the Fort 26 dwarves.

The generated dwarves have flat, open hands and one rigid hand bone, so a tool haft looked
skewered through the palm. `curl` bends the fingers of the A-posed mesh into a loose fist
before skinning: every vertex past the knuckle line is rolled toward the palm around the
hand's width axis, in two stages (knuckle, then mid-finger), so the fingers wrap a haft.
"""
import math
import numpy as np
import bpy
from mathutils import Vector


def frame(co, p, side):
    """Measured hand frame for one side (+1 = .R on +X). Returns dict with wrist origin `o`,
    unit axes d (along fingers), w (across the palm, toward the thumb), n (out of the palm),
    the vertex mask `sel`, hand coordinates t/u/v, and the fingertip distance `tip`."""
    wrist = np.array(p["wrist"], float) * (side, 1, 1)
    hand = np.array(p["hand"], float) * (side, 1, 1)
    d = hand - wrist
    d /= np.linalg.norm(d)
    rel = co - wrist
    t = rel @ d
    radial = np.linalg.norm(rel - t[:, None] * d, axis=1)
    sel = (t > 0.0) & (radial < 0.2) & (co[:, 0] * side > abs(wrist[0]) * 0.75)
    # The flattest direction of the hand slab is the palm normal.
    pts = rel[sel & (t > 0.03)]
    pts = pts - pts.mean(0)
    pts = pts - (pts @ d)[:, None] * d
    values, vectors = np.linalg.eigh(pts.T @ pts)
    # (the points were flattened along d, so the smallest eigenvector is d itself)
    n = vectors[:, 1] - d * (vectors[:, 1] @ d)
    n /= np.linalg.norm(n)
    # An A-posed palm faces the thigh: down and toward the body.
    if n @ np.array((-side, 0.0, -1.0)) < 0:
        n = -n
    w = np.cross(n, d) * side
    if w[1] > 0:  # thumbs point forward (-Y)
        w = -w
    return {"o": wrist, "d": d, "w": w, "n": n, "sel": sel, "t": t, "u": rel @ w, "v": rel @ n, "tip": float(np.percentile(t[sel], 99.5))}


def curl(obj, p, side, knuckle=0.46, bend=(78.0, 62.0), second=0.72, soften=0.035, thumb=0.6):
    """Bend the fingers of one hand in place. `knuckle` and `second` are fractions of the
    wrist-to-fingertip length where the two finger joints sit; `bend` their angles in degrees.
    The thumb (the lobe sticking out on the thumb side) only takes `thumb` of the first bend."""
    n_verts = len(obj.data.vertices)
    co = np.empty(n_verts * 3, dtype=np.float64)
    obj.data.vertices.foreach_get("co", co)
    co = co.reshape(-1, 3)
    f = frame(co, p, side)
    t, u, v, sel = f["t"], f["u"], f["v"], f["sel"]
    tip = f["tip"]
    # Mid-plane of the palm slab near the knuckles: fingers pivot on it.
    near = sel & (t > tip * (knuckle - 0.15)) & (t < tip * (knuckle + 0.1))
    mid_v = float(np.median(v[near])) if near.any() else 0.0
    # Finger slab width (ignoring the thumb lobe) from the far half of the hand.
    far = sel & (t > tip * 0.75)
    u_lo, u_hi = (float(np.percentile(u[far], 2)), float(np.percentile(u[far], 98))) if far.any() else (-0.05, 0.05)
    out = np.stack([t, u, v], 1)
    for stage, (at, angle) in enumerate(((knuckle, bend[0]), (second, bend[1]))):
        tt, vv = out[:, 0], out[:, 2]
        pivot_t = tip * at if stage == 0 else None
        if stage == 0:
            pt, pv = tip * at, mid_v
        else:
            # The second joint has already been carried round by the first bend.
            a0 = math.radians(bend[0])
            length = tip * (second - knuckle)
            pt = tip * knuckle + math.cos(a0) * length
            pv = mid_v + math.sin(a0) * length
        # Distance past the joint, measured along the (possibly already bent) finger.
        if stage == 0:
            past = t - tip * at
        else:
            past = t - tip * second
        amount = np.clip(past / soften, 0.0, 1.0)
        amount = amount * amount * (3 - 2 * amount)
        is_thumb = (u > u_hi + 0.012) if True else None
        scale = np.where(is_thumb, thumb if stage == 0 else 0.0, 1.0)
        theta = np.radians(angle) * amount * scale * sel
        ct, st = np.cos(theta), np.sin(theta)
        rt, rv = tt - pt, vv - pv
        out[:, 0] = pt + rt * ct - rv * st
        out[:, 2] = pv + rt * st + rv * ct
    moved = f["o"] + out[:, 0:1] * f["d"] + out[:, 1:2] * f["w"] + out[:, 2:3] * f["n"]
    co[sel] = moved[sel]
    obj.data.vertices.foreach_set("co", co.reshape(-1))
    obj.data.update()
    # Where a haft sits in the closed fist, in hand coordinates and armature space.
    grip_t = tip * knuckle + 0.012
    grip_v = mid_v + 0.034
    grip_u = (u_lo + u_hi) * 0.5
    point = f["o"] + f["d"] * grip_t + f["w"] * grip_u + f["n"] * grip_v
    return {"point": point, "frame": f, "mid_v": mid_v, "u": (u_lo, u_hi), "tip": tip, "grip": (grip_t, grip_u, grip_v)}


def render(prefix, centre, f, res=420, scale=0.42):
    """Close-up orthographic previews of one hand: from the front, onto the palm, and end-on."""
    scene = bpy.context.scene
    if not scene.camera:
        cam = bpy.data.objects.new("PreviewCam", bpy.data.cameras.new("PreviewCam"))
        scene.collection.objects.link(cam)
        scene.camera = cam
        sun = bpy.data.objects.new("PreviewSun", bpy.data.lights.new("PreviewSun", 'SUN'))
        sun.data.energy = 3.2
        sun.rotation_euler = (math.radians(50), 0, math.radians(-25))
        scene.collection.objects.link(sun)
        scene.world = bpy.data.worlds.new("PreviewWorld")
        scene.world.use_nodes = True
        scene.world.node_tree.nodes["Background"].inputs[0].default_value = (0.42, 0.45, 0.5, 1)
    engines = [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items]
    scene.render.engine = "BLENDER_EEVEE" if "BLENDER_EEVEE" in engines else "BLENDER_EEVEE_NEXT"
    scene.render.resolution_x = scene.render.resolution_y = res
    scene.camera.data.type = 'ORTHO'
    scene.camera.data.ortho_scale = scale
    target = Vector(centre)
    views = {"front": Vector((0, -1, 0)), "palm": Vector(f["n"]), "thumb": Vector(f["w"]), "tip": Vector(f["d"])}
    for name, direction in views.items():
        scene.camera.location = target + direction.normalized() * 4
        scene.camera.rotation_euler = (target - scene.camera.location).to_track_quat('-Z', 'Y').to_euler()
        scene.render.filepath = prefix + "_" + name + ".png"
        bpy.ops.render.render(write_still=True)
