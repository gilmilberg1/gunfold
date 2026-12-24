"""Makes a running cycle from ONE still of the armoured demon on green (gil's picture). armoured.py IN.jpg OUT.png
The upper body is morphed between the picture and its mirror image, so the arms swing over; the legs are separate layers
that swap roles half way, while the whole figure leaves the ground. 16 frames of 256, 4 x 4: two steps."""
import sys, numpy as np
from PIL import Image, ImageDraw
import scipy.ndimage as N
from scipy.interpolate import RBFInterpolator
S = 1024
t = np.asarray(Image.open(sys.argv[1]).convert('RGB').resize((S, S), Image.LANCZOS)).astype(np.float32)
r, g, b = t[..., 0], t[..., 1], t[..., 2]
al = 1 - np.clip((g - np.maximum(r, b) - 22) / 90, 0, 1)
al = np.clip((N.gaussian_filter(al, .7) - .4) / .5, 0, 1)
c = t.copy(); c[..., 1] = np.minimum(g, np.maximum(r, b) * .98 + 2)
solid = al > .9; w = N.gaussian_filter(solid.astype(np.float32), 3) + 1e-6      # edges take the colour of what is inside them
c = np.where(solid[..., None], c, np.stack([N.gaussian_filter(c[..., i] * solid, 3) / w for i in range(3)], -1))
A = np.concatenate([c / 255 * al[..., None], al[..., None]], -1)                 # premultiplied
def mask(*polys):
    im = Image.new('L', (S, S)); d = ImageDraw.Draw(im)
    for p in polys: d.polygon(p, fill=255)
    return N.gaussian_filter(np.asarray(im).astype(np.float32) / 255, 1.0)[..., None]
FRONT = mask([(372, 672), (384, 628), (430, 626), (478, 640), (496, 668), (497, 712), (500, 1000), (360, 1000), (360, 700)])
REAR = mask([(566, 676), (600, 668), (640, 664), (660, 700), (660, 850), (512, 850), (512, 742), (536, 738), (548, 706)])
FRONT = FRONT * (1 - REAR)
front, rear, upper = A * FRONT, A * REAR, A * (1 - np.clip(FRONT + REAR, 0, 1))
lum = lambda x: x
flip = lambda im: im[:, ::-1]
PL = np.array([(440, 82), (302, 178), (235, 252), (300, 385), (207, 352), (138, 560), (215, 605), (240, 460), (365, 420), (343, 668), (400, 520), (395, 200)], float)
PR = np.array([(588, 82), (737, 192), (808, 270), (715, 415), (853, 413), (880, 635), (812, 675), (770, 510), (670, 440), (668, 662), (632, 520), (640, 205)], float)
MID = np.array([(512, 185), (512, 380), (510, 470), (520, 585), (528, 735)], float)
EDGE = np.array([(x, y) for x in (0, 341, 682, 1023) for y in (0, 341, 682, 1023) if x in (0, 1023) or y in (0, 1023)], float)
m = lambda p: np.stack([S - p[:, 0], p[:, 1]], 1)
PA = np.concatenate([PL, PR, MID, EDGE]); PB = np.concatenate([m(PR), m(PL), m(MID), EDGE])
gy, gx = np.mgrid[0:S:16, 0:S:16]; G = np.stack([gx.ravel(), gy.ravel()], 1).astype(float)
def warp(im, frm, to):                      # im has its marks at frm, wanted at to
    f = RBFInterpolator(to, frm, kernel='thin_plate_spline', smoothing=1.0)(G).reshape(S // 16, S // 16, 2)
    u = np.stack([N.zoom(f[..., i], 16, order=1, grid_mode=True, mode='nearest') for i in range(2)], 0)
    return np.stack([N.map_coordinates(im[..., i], [u[1], u[0]], order=1) for i in range(4)], -1)
def limb(im, hip, sx, sy, dx, dy, light):   # scaled about the hip, moved, shaded
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
    o = np.stack([N.map_coordinates(im[..., i], [(yy - hip[1] - dy) / sy + hip[1], (xx - hip[0] - dx) / sx + hip[0]], order=1) for i in range(4)], -1)
    o[..., :3] *= light; return o
over = lambda top, under: top + under * (1 - top[..., 3:])
ss = lambda a, b, x: (lambda k: k * k * (3 - 2 * k))(np.clip((x - a) / (b - a), 0, 1))
hips = np.zeros((S, S, 4), np.float32); im = Image.new('L', (S, S)); ImageDraw.Draw(im).polygon([(392, 560), (630, 560), (640, 672), (590, 706), (440, 700), (384, 668)], fill=255)
hips[..., 3] = N.gaussian_filter(np.asarray(im) / 255., 2); hips[..., :3] = np.array([.13, .085, .06]) * hips[..., 3:]
half = []
for i in range(8):
    k = i / 8.0; q = .5 - .5 * np.cos(np.pi * k)
    P = PA * (1 - q) + PB * q; mix = ss(.32, .68, k)
    up = warp(upper, PA, P) * (1 - mix) + warp(flip(upper), PB, P) * mix
    HL, HR = (436, 640), (600, 668)
    # left leg: carries the body, then trails and lifts
    a = ss(.5, .72, k)
    left = limb(front, HL, 1, 1 - .16 * ss(0, .7, k), 10 * k, 0, 1 - .28 * k) * (1 - a) + limb(flip(rear), (S - HR[0], HR[1]), 1, 1 + .30 * (1 - ss(.5, 1, k)), 0, 0, 1 - .1 * (1 - k)) * a
    # right leg: folded behind, then the knee comes through and the foot reaches for the ground
    e = ss(.26, .46, k)
    right = limb(rear, HR, 1, 1 - .22 * ss(0, .4, k), 0, 0, 1) * (1 - e) + limb(flip(front), (S - HL[0], HL[1]), 1.05, .62 + .38 * ss(.3, 1, k), -8 * (1 - k), 0, .8 + .2 * k) * e
    legs = over(left, right) if k < .55 else over(right, left)
    f = over(up, over(legs, hips))
    lift = 30 * np.sin(np.pi * k) ** 1.2 - 10 * np.exp(-((k - .12) / .1) ** 2)
    half.append(np.stack([N.shift(f[..., j], (-lift, 0), order=1) for j in range(4)], -1))
frames = half + [flip(h) for h in half]
sheet = np.zeros((1024, 1024, 4), np.float32)
for i, f in enumerate(frames):
    s = f.reshape(256, 4, 256, 4, 4).mean((1, 3)); sheet[(i // 4) * 256:(i // 4 + 1) * 256, (i % 4) * 256:(i % 4 + 1) * 256] = s
a = sheet[..., 3:]; w = N.gaussian_filter(a[..., 0], 2)[..., None] + 1e-5
rgb = np.where(a > .4, sheet[..., :3] / np.maximum(a, 1e-3), np.stack([N.gaussian_filter(sheet[..., i], 2) for i in range(3)], -1) / w)
Image.fromarray((np.clip(np.concatenate([rgb, a], -1), 0, 1) * 255).astype(np.uint8), 'RGBA').save(sys.argv[2]); print('ok')
