# 9.4.3: repaint the sides of the NPC heads by PLACE, not by colour. The sheet bake projected the 3/4 close-up over the
# whole side of the head (a second eye at the temple, streaks down the jaw, stripes on the shoulders); 8.5 only flattened
# the first side plane. Here every head texel that isn't on the front of the face becomes hair, skin or ear from where it
# sits on the head (texmap.py: per texel -> position + normal; face looks to -y, z up).
#   blender -b --python clean_heads.py -- <texture.png> <out.png> <map.npz> male|female
import bpy, sys, numpy as np
src, out, mp, kind = sys.argv[sys.argv.index('--') + 1:]
d = np.load(mp); P, N = d['P'], d['N']
im = bpy.data.images.load(src); S = im.size[0]
px = np.array(im.pixels[:]).reshape(S, S, 4)[::-1].copy()
ok = ~np.isnan(P[..., 0]); P = np.nan_to_num(P, nan=-99.0)
x, y, z = P[..., 0], P[..., 1], P[..., 2]; nx, ny, nz = N[..., 0], N[..., 1], N[..., 2]
rgb = px[..., :3]; lum = rgb.mean(-1); warm = rgb[..., 0] - rgb[..., 2]
man = kind == 'male'
zn = 1.82 if man else 1.80                      # where the neck starts
head = ok & (z > zn) & (z < 2.25) & (np.abs(x) < .2)
core = head & (ny < -.3) & (np.abs(nx) < .62) & (np.abs(x) < .088) & (z > 1.86)      # the face itself
isskin = head & (warm > .12) & (lum > .3)
skin = np.median(rgb[isskin & core], 0) * .94
ishair = head & (lum < .22) & (z > 2.0)
hair = np.median(rgb[ishair], 0)

if man:
    # the hairline seen from the side: over the temple, a short sideburn, over the ear, down behind it to the nape
    line = np.interp(y, [-.20, -.085, -.08, -.03, -.025, .05, .055, .13], [2.10, 2.10, 2.035, 2.03, 2.045, 2.045, 1.985, 1.925])
    hairy = z > line
    ear = (np.abs(y - .012) < .03) & (z > 1.975) & (z < 2.045)
    rim = ear & ~((np.abs(y - .016) < .016) & (z > 1.99) & (z < 2.032))
else:
    # long hair: it falls from the temple back over the ears
    line = np.interp(z, [1.80, 1.88, 2.06, 2.10, 2.2], [.03, -.005, -.055, -.10, -.2])
    hairy = (y > line) | (z > 2.065)
    ear = rim = np.zeros_like(head)
side = head & ~core
keep = side & hairy & (lum < .3) & (warm < .14)                                       # hair that already is hair keeps its strands
hf = side & hairy & ~keep
sk = side & ~hairy
px[hf, :3] = hair
px[sk, :3] = skin
px[sk & ear, :3] = skin * 1.06
px[sk & rim, :3] = skin * .84
# the front: nothing dark on the lower cheeks and the jaw (the mouth and the chin shade stay)
low = core & (z < 1.955) & (np.abs(x) > .042) & ((lum < skin.mean() * .86) | (warm < .12))
px[low, :3] = skin
# the neck: skin only, a shade darker under the chin
neck = ok & (z > 1.775 if man else z > 1.75) & (z <= zn + .04) & (np.abs(x) < .075) & (np.abs(y) < .11) & ~core & ~(hairy & (z > 1.80) & (y > .02) & (not man)) & (np.abs(nz) < .8)
nb = neck & (lum < skin.mean() * .85) & ((warm > .02) | ((y < .06) & (lum < .3) & (z > 1.77)))
px[nb, :3] = skin * .92
chin = core & (z < 1.895) & (lum < skin.mean() * .9)
px[chin, :3] = skin * .92
# shoulders: the top and the side in the cloth's own colour at that height (no dark stripes)
sh = man & ok & (z > 1.60) & (z < 1.85) & (np.abs(x) > .062) & (np.abs(x) < .30)
ref = sh & (z < 1.80) & (np.abs(ny) > .6) & (np.abs(x) > .12)
cloth = np.median(rgb[ref], 0) if man else skin
bad = sh & ((np.abs(nz) > .3) | (np.abs(nx) > .45)) & ((np.abs(rgb - cloth).max(-1) > .16) | (lum < cloth.mean() * .72)) & ((np.abs(x) > .1) | (warm < .12))
px[bad, :3] = cloth
# the arms: the dark seam down the outside takes the colour round it at that height (sleeve or skin); dark sleeves stay
arm = man & ok & (np.abs(x) > .2) & (z > 1.09) & (z < 1.72)
for sg in (-1, 1):
    for z0 in np.arange(1.09, 1.72, .04):
        b = arm & (x * sg > 0) & (z >= z0) & (z < z0 + .04)
        if b.sum() < 8: continue
        L = px[..., :3].mean(-1); lit = b & (L > .26) & (L < .8)
        if lit.sum() < b.sum() * .45: continue
        px[b & (L <= .26), :3] = np.median(px[lit][:, :3], 0)
# bleed the head and shoulder texels into the unused gaps round them, so seams and small mips stay clean too
done = head | neck | sh | arm
for _ in range(3):
    for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
        m = np.roll(done, (dy, dx), (0, 1)) & ~ok & ~done
        px[m, :3] = np.roll(px, (dy, dx), (0, 1))[m, :3]; done |= m
print('CLEAN', src.split('/')[-1], 'hair', hf.sum(), 'skin', sk.sum(), 'low', low.sum(), 'shoulder', bad.sum(), 'cloth', cloth.round(2))
o = bpy.data.images.new('o', S, S, alpha=True); o.pixels = px[::-1].ravel(); o.filepath_raw = out; o.file_format = 'PNG'; o.save()
