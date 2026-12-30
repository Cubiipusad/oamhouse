"""Continuous carved architraves of the First Goetheanum, after GA 288.

Build with python tools/woodwork/architraves.py <output-directory>.
Pack with godot --headless --script tools/goetheanum_pack.gd -- <output-directory>.

Coordinates on the drawing board measure whole intercolumnia along the arc
and fractions of height above the abacus. The last coordinate is relief
in metres, positive toward the viewer. Every cut removes a piece of the
ground, including the cuts on the underside of the east niche.
"""
from pathlib import Path
import argparse
import numpy as np
from scipy.interpolate import PchipInterpolator
from scipy.spatial import Delaunay
from shapely import Polygon, contains_xy, is_ccw, is_valid_reason, constrained_delaunay_triangles, get_coordinates, get_parts
from embreex.rtcore_scene import EmbreeScene
from embreex.mesh_construction import TriangleMesh
from timber import Stock, unit, split_normals, write_mesh, curve


def ramp(a, b, x):
    t = np.clip((x-a)/(b-a), 0., 1.)
    return t*t*(3.-2.*t)


def mix(a, b, t):
    return (1.-t)*a + t*b


def color(code):
    return np.array(list(bytes.fromhex(code)))/255.


def illumination(v, f, n, rays):
    """Object-space ambient shadow in deep cuts. Only nearby wood counts."""
    scene = EmbreeScene()
    p = np.asarray(v, np.float32)
    body = TriangleMesh(scene, p, np.asarray(f, np.int32))
    base = np.array([1., 0., 0.])
    t = unit(np.cross(n, np.where(abs(n[:, 0:1]) > .91, [0., 1., 0.], base)))
    s = np.cross(n, t)
    origin = np.ascontiguousarray(p + .0015*n, np.float32)
    value = np.zeros(len(v))
    for j in range(rays):
        q = (j+.5)/rays
        a = j*2.399963229728653
        direction = np.sqrt(q) * (t*np.cos(a) + s*np.sin(a)) + n*np.sqrt(1.-q)
        d = scene.run(origin, np.ascontiguousarray(direction, np.float32), query='DISTANCE')
        value += 1./(1. + (np.minimum(8., d.astype(float))/.87)**2)
    return np.maximum(.49, 1.016-.691*value/rays)


def inside(a, shade=0.):
    return np.column_stack((a, np.broadcast_to(shade, len(a))))


def flat(poly):
    return np.asarray(poly, float)[:, :2]


def sample_loop(knots, steps=5, rounding=.68):
    pts = np.asarray(knots, float)
    h = np.broadcast_to(rounding, len(pts))
    q = np.concatenate((pts[-1:], pts, pts[:2]))
    return curve(q, steps, np.r_[h[-1:], h, h[:2]])[steps:-steps-1]


def triangulate(border, cuts, dx, dy):
    """Constrain the ground to the exact lips of every chisel channel.
    A narrow buffer along each line keeps the interior grid off its edges.
    Split a rare long, encroached edge and retry before clipping centroids.
    """
    holes = [flat(p) for p in cuts]
    ring = flat(border)
    shape = Polygon(ring, holes)
    if not shape.is_valid:
        raise ValueError(f'Carving overlaps: {is_valid_reason(shape)}')
    left, lo, right, hi = shape.bounds
    xx, yy = np.mgrid[left:right:dx, lo:hi:dy]
    inset = shape.buffer(-min(dx, dy)*.38)
    points = np.column_stack((xx.ravel(), yy.ravel()))
    points = points[contains_xy(inset, points[:, 0], points[:, 1])]
    outlines = [ring, *holes]
    refinement = []
    for _ in range(9):
        drawing = np.vstack([*outlines, points])
        unique, reverse = np.unique(drawing.round(10), axis=0, return_inverse=True)
        reverse = reverse.ravel()
        tri = Delaunay(unique)
        idx, neighbors = tri.vertex_neighbor_vertices
        rows = np.repeat(np.arange(len(idx)-1), np.diff(idx))
        dim = len(unique)
        codes = np.unique(rows.astype(np.int64)*dim + neighbors)
        changed = 0
        k = 0
        for j, p in enumerate(outlines):
            ids = reverse[k:k+len(p)]
            k += len(p)
            follows = np.roll(ids, -1)
            mask = (ids != follows) & ~np.isin(ids*dim+follows, codes, assume_unique=True)
            if mask.any():
                jj = np.nonzero(mask)[0]
                mid = .5*(p[jj]+p[(jj+1) % len(p)])
                refinement.append(np.stack((p[jj], p[(jj+1) % len(p)], mid), axis=1))
                outlines[j] = np.insert(p, jj+1, mid, axis=0)
                changed += len(mid)
        if not changed:
            break
    else:
        raise ValueError(f'Constraint did not settle at {mid[:3]}')
    faces = tri.simplices
    center = unique[faces].mean(axis=1)
    keep = contains_xy(shape, center[:, 0], center[:, 1])
    at = {tuple(p): k for k, p in enumerate(unique)}
    refinement = [np.array([at[tuple(p)] for p in batch.round(10).reshape(-1,2)]).reshape(-1,3) for batch in refinement]
    return unique, faces[keep], refinement


def refine(f, splits):
    """Reinsert any edge splits into the opposite bank of a cut too.
    A submillimetre opening in a dome can be visible against a bright sky.
    """
    if not splits:
        return f
    split = {tuple(sorted((int(a),int(b)))): int(m)
             for a,b,m in np.concatenate(splits) if a != b and m not in (a,b)}
    if not split:
        return f
    dim = np.int64(f.max()+1)
    codes = np.array([k[0]*dim+k[1] for k in split])
    others = np.roll(f,1,axis=1)
    ids = np.minimum(f,others).astype(np.int64)*dim+np.maximum(f,others)
    todo = np.any(np.isin(ids,codes),axis=1)
    stack = f[todo].tolist()
    out = []
    while stack:
        a,b,c = stack.pop()
        for _ in range(3):
            m = split.get((min(a,b),max(a,b)))
            if m is not None:
                stack.extend(([a,m,c],[m,b,c]))
                break
            a,b,c = b,c,a
        else:
            out.append((a,b,c))
    if not out:
        return f
    return np.concatenate((f[~todo], np.asarray(out)))


# Section across a single cut. The steep upright often rolls *behind*
# the lip, impossible on a conventional height map. The arrises on
# opposite edges have intentionally different bevel widths.
BEVEL = [(0, 0), (.078, .155), (.142, .676), (.248, .938), (.317, 1),
         (.684, .989), (.833, .933), (.919, .701), (.94, .182), (1, 0)]
KNIFE = [(0, 0), (.094, .239), (.673, .915), (.796, 1), (.844, .974),
         (.979, .243), (1, 0)]
CHIP = [(0, 0), (.015, .303), (.137, .814), (.266, 1), (.517, .972),
        (.852, .443), (.948, .044), (1, 0)]
COVE = [(0, 0), (.036, .406), (.112, .761), (.219, .953), (.349, 1),
        (.587, .934), (.726, .796), (.846, .54), (.939, .185), (1, 0)]
TURN = [(0, 0), (.097, .171), (.029, .718), (.064, .853), (.179, .984),
        (.25, 1), (.599, .906), (.852, .5), (.959, .101), (1, 0)]
SHELF = [(0, 0), (.037, .566), (.074, .891), (.148, .968), (.71, 1),
         (.943, .978), (.997, .914), (.946, .169), (1, 0)]
DROP = [(0, 0), (.068, .39), (.134, .579), (.26, .777), (.449, .988),
        (.526, 1), (.709, .87), (.907, .567), (.98, .262), (1, 0)]


def back(section):
    return [(1-x, y) for x, y in section[::-1]]


class Field:
    """A replaceable front, soffit, or rear wall in unfolded coordinates."""
    def __init__(self, stock, mapping, flip=False, mirror=None):
        self.stock, self.mapping, self.flip, self.mirror = stock, mapping, flip, mirror
        self.cuts = []

    def put(self, drawing, faces, flip=False):
        # Ground triangulation rounds its drawing to 1e-10 intervals.
        # Map the same coordinates on both sides of every carved lip.
        p, tint = self.mapping(*drawing.reshape(-1, 3).round(10).T)
        self.stock.add(p, faces[:, ::-1] if flip != self.flip else faces, tint)

    def band(self, q, flip=False, wrap=False):
        ids = np.arange(q.shape[0]*q.shape[1]).reshape(q.shape[:2])
        if wrap:
            ids = np.c_[ids, ids[:, 0]]
        a, b = ids[:-1, :-1], ids[:-1, 1:]
        c, d = ids[1:, 1:], ids[1:, :-1]
        faces = np.stack([a, b, c, c, d, a], axis=-1).reshape(-1, 3)
        self.put(q, faces, flip)

    def repeat(self, q):
        yield q
        if self.mirror is not None:
            mirrored = q.copy()
            mirrored[..., 0] = 2*self.mirror-q[..., 0]
            yield mirrored

    def gouge(self, knots, section=COVE, steps=5, smooth=.77, relief=False):
        """A ribbon whose boundaries, depth and edge hardness are authored.
        A nearly closed terminal makes a cusp. A broad terminal makes an
        upright cut. The centre-line is never a tube or a round extrusion.
        """
        knots = np.asarray(knots, float)
        # Parameterise by both boundaries, including when one stops.
        m = .5*(knots[:, :2]+knots[:, 2:4])
        q = curve(np.column_stack((m, knots)), steps, smooth)[:, 2:]
        t, d = np.array(section).T
        data = np.dstack((mix(q[:, 0:1], q[:, 2:3], t), mix(q[:, 1:2], q[:, 3:4], t), d*q[:, 4:5]))
        for a in self.repeat(data):
            outline = np.concatenate((a[:, 0], a[::-1, -1]))
            poly = Polygon(flat(outline))
            if not poly.is_valid:
                raise ValueError(f'Tool {knots[0]}: {is_valid_reason(poly)}')
            if relief:
                a = a.copy()
                a[:, :, 2] -= .026
            else:
                self.cuts.append(outline)
            ccw = is_ccw(poly.exterior)
            self.band(a, ccw)
            if relief:
                self.band(a[:, [0,-1]], not ccw)
            # An end section at nonzero relief has an exposed end grain.
            for j, flip in [(0, ccw), (-1, not ccw)]:
                cap = a[j]
                if abs(cap[:, 2]).max() < .0001:
                    continue
                pairs = np.column_stack((t, d))
                tri = get_parts(constrained_delaunay_triangles(Polygon(pairs)))
                idx = get_coordinates(tri).reshape(-1, 4, 2)[:, :3]
                faces = np.argmin(np.linalg.norm(idx[:, :, None, :]-pairs, axis=-1), axis=2)
                self.put(cap, faces, not flip)

    def boss(self, knots, center, profile, steps=4, smooth=.58):
        """Closed piercings, flat pentagonal tables and asymmetrical facets.
        A profile is a sequence of radius and height multipliers about the
        explicitly chosen summit. The outline is not assumed to be circular.
        """
        ring = sample_loop(knots, steps, smooth)
        if ring.shape[1] == 2:
            ring = inside(ring, 1.)
        radius, weight = np.asarray(profile, float).T
        p = np.asarray(center)[None, None, :2]
        xy = mix(p, ring[None, :, :2], radius[:, None, None])
        z = weight[:, None]*ring[None, :, 2]
        for q in self.repeat(np.dstack((xy, z))):
            outer = q[0]
            poly = Polygon(flat(outer))
            if not poly.is_valid:
                raise ValueError(f'Boss {knots[0]}: {is_valid_reason(poly)}')
            self.cuts.append(outer)
            self.band(q, not is_ccw(poly.exterior), True)

    def ground(self, outline, dx=.024, dy=.032):
        pts, faces, refinement = triangulate(outline, self.cuts, dx, dy)
        before = self.stock.total
        self.put(inside(pts), faces)
        if not hasattr(self.stock, 'splits'):
            self.stock.splits = []
        for batch in refinement:
            v = self.stock.vertices[-1]
            i,j,m = batch.T
            v[m] = .5*(v[i]+v[j])
            self.stock.splits.append(batch+before)


# Intersection of the actual abacus planes with the two beams. The lower
# line is another carving in its own right. Plate 43 has an unequal fold.
# The apparent bridge over all six eastern intervals is never circular.
WLO = [
    (-.5, .209), (-.362, .209), (-.299, .189), (-.217, .081), (-.158, .009),
    (-.128, -.005), (.123, -.005), (.179, .028), (.26, .148), (.374, .244),
    (.466, .264), (.546, .264), (.629, .222), (.698, .131), (.85, .017),
    (.962, -.005), (1.076, -.005), (1.17, .034), (1.262, .164),
    (1.327, .261), (1.41, .298), (1.593, .285), (1.739, .162),
    (1.862, .012), (1.944, -.007), (2.085, -.007), (2.211, .063),
    (2.349, .201), (2.448, .214), (2.652, .219), (2.747, .183),
    (2.851, .061), (2.936, -.005), (3.09, -.005), (3.195, .059),
    (3.302, .204), (3.39, .245), (3.456, .192), (3.537, .151),
    (3.61, .156), (3.714, .228), (3.771, .217), (3.846, .053),
    (3.93, -.007), (4.073, -.007), (4.217, .086), (4.316, .182),
    (4.405, .194), (4.489, .157), (4.548, .124), (4.648, .176),
    (4.714, .173), (4.785, .084), (4.904, -.005), (5.085, -.005),
    (5.205, .106), (5.336, .229), (5.433, .26), (5.512, .22),
    (5.582, .266), (5.648, .241), (5.834, .083), (5.924, -.005),
    (6.08, -.005), (6.142, .025), (6.289, .184), (6.424, .302),
    (6.566, .39), (6.781, .48), (7.133, .576), (7.595454546, .602)
]
ELO = [
    (-52.3/20.65, .857), (-2.136, .824), (-1.605, .737), (-1.248, .664),
    (-.787, .478), (-.456, .249), (-.173, .012), (-.093, -.005),
    (.058, -.005), (.138, .029), (.221, .098), (.296, .128), (.354, .13),
    (.417, .095), (.46, .014), (.499, -.011), (.553, .011), (.595, .077),
    (.652, .115), (.745, .118), (.799, .064), (.881, -.005), (1.118, -.005),
    (1.212, .097), (1.309, .14), (1.393, .135), (1.481, .042), (1.535, .039),
    (1.615, .104), (1.706, .13), (1.774, .112), (1.86, -.005), (2.109, -.005),
    (2.201, .089), (2.314, .139), (2.543, .148), (2.696, .124),
    (2.839, .026), (2.902, -.005), (3.103, -.005), (3.209, .056),
    (3.27, .183), (3.355, .261), (3.502, .278), (3.647, .254), (3.744, .176),
    (3.85, .018), (3.932, -.005), (4.119, -.005), (4.246, .208),
    (4.31, .267), (4.406, .233), (4.507, .165), (4.613, .228),
    (4.731, .292), (4.821, .22), (4.88, .036), (4.929, -.005),
    (5.111, -.005), (5.237, .205), (5.324, .306), (5.424, .326), (5.541, .296),
    (5.723, .381), (5.902, .426), (6.064, .413), (5+24.2/20.65, .433),
]


class Ring:
    def __init__(self, east):
        self.east = east
        self.stock = Stock()
        if east:
            self.angle = np.deg2rad([0., 52.3, 73.2, 93.7, 115, 135.2, 155.8, 180])
            self.axis = np.array([-52.3/20.65, 0., 1., 2., 3., 4., 5., 5+24.2/20.65])
            self.cap = np.full(8, 9.38)
            self.radius = 8.60
            self.top = 12.817
            self.start = 7.219
        else:
            self.angle = np.deg2rad([0., 13.55, 35.2, 56.95, 78.5, 100.2, 122.95, 144.9, 180])
            self.axis = np.array([-.5, 0., 1., 2., 3., 4., 5., 6., 6+35.1/22.])
            heads = 10.36+.66*np.arange(7)+.1*(12.37*np.cos(self.angle[1:-1])-13.5)
            self.cap = np.r_[heads[0], heads, heads[-1]]
            self.radius = 12.37
            self.top = 14.367
            self.start = 10.504
        self.end = self.axis[-1]
        self.begin = self.axis[0]
        self.edge_curve = PchipInterpolator(*np.asarray(ELO if east else WLO).T)
        n = np.ceil(126*np.diff(self.axis)).astype(int)
        n[0 if east else -1] = 190
        xx = np.r_[np.concatenate([np.linspace(a, b, count, endpoint=False)
                    for count, a, b in zip(n, self.axis, self.axis[1:])]), self.end]
        self.x = np.r_[xx, 2*self.end-xx[-2::-1]].round(10)
        self.board = self.x
        if not east:
            # Put the seam on the uncarved pier so the central Saturn
            # arch can be worked as a single span.
            seam = np.argmin(abs(self.x+.052))
            period = 2*(self.end-self.begin)
            self.board = np.r_[self.x[seam:-1], self.x[:seam+1]+period]
        self.front = Field(self.stock, self.face, True, self.end)
        self.under = Field(self.stock, self.soffit, False, self.end)

    def plan(self, x):
        x = np.where(x > 2*self.end-self.begin, x-2*(self.end-self.begin), x)
        s = np.where(x > self.end, -1., 1.)
        q = self.end-abs(x-self.end)
        return q, np.interp(q, self.axis, self.angle)*s

    def dimensions(self, x):
        q, a = self.plan(x)
        k = np.clip(np.searchsorted(self.axis, q)-1, 0, len(self.axis)-2)
        rim = self.top
        if self.east:
            rise = .30*ramp(2., 0., abs(self.start*np.sin(a)))*(np.cos(a) < 0.)
            rim += rise
        base = mix(self.cap[k], self.cap[k+1], ramp(self.axis[k]+.09, self.axis[k+1]-.09, q))
        return q, a, base, rim

    def reserve(self, q, t):
        # Broad masses left standing by the adze before the finer cuts.
        # The tips of each column thicken into flared wings. Their place in
        # the arc fixes the crown, even where its lower edge is asymmetric.
        def plane(x,y,w,h,lean=0.):
            u=(t-y)/h
            return np.maximum(0., 1.-((q-x)/w+lean*u)**2-u*u)**1.57
        if self.east:
            amount = .253*plane(.074,.262,.437,.77,.13)+.157*plane(.54,.33,.382,.36,.26)
            amount += .182*plane(.922,.451,.298,.43,.218)+.177*plane(1.216,.566,.405,.366,.19)
            amount += .224*plane(1.894,.328,.366,.466,-.26)+.168*plane(2.506,.347,.451,.422)
            amount += .104*plane(2.241,.689,.817,.259)+.222*plane(2.955,.145,.344,.476)
            amount += .262*plane(3.504,.413,.411,.361)+.128*plane(3.35,.703,.67,.27)
            amount += .226*plane(4.122,.219,.263,.581,.26)+.191*plane(4.476,.285,.353,.423)
            amount += .211*plane(4.974,.212,.388,.65,-.082)+.172*plane(5.457,.364,.442,.389)
            amount += .224*plane(self.end,.48,.797,.325)-.165*plane(self.end,.798,.981,.189)
            return amount
        amount = .201*plane(0.,.287,.322,.629)
        amount += .191*plane(1.03,.375,.478,.481,.266)+.116*plane(1.91,.254,.366,.692)
        amount += .193*plane(2.524,.324,.437,.472)+.139*plane(2.851,.622,.469,.259)
        amount -= .252*plane(3.,.237,.205,.346)
        amount += .164*plane(3.36,.359,.266,.376)
        amount += .238*plane(3.932,.26,.283,.467,.236)+.142*plane(4.566,.335,.425,.422)
        amount += .148*plane(5.132,.225,.427,.459)+.273*plane(5.493,.433,.361,.298)
        amount += .276*plane(6.141,.504,.386,.67,-.225)-.135*plane(5.983,.357,.228,.19)
        amount += .204*plane(6.243,.833,.791,.337,-.373)
        return amount

    def r0(self, q, t):
        # The first wing has two equal horizontal courses. Toward the
        # stage the returned curve gradually becomes a single broad cove.
        field = .384 if self.east else .517
        apron = field*(1.-ramp(.023, .759, t))
        rolled = .164*ramp(.736, .928, t)-.243*ramp(.921, .989, t)+.023*ramp(.99, 1., t)
        return self.start+.115+apron+rolled-self.reserve(q,t)*ramp(1.,.86,t)

    def edge(self, x):
        return self.edge_curve(self.plan(x)[0])

    def face(self, x, t, h):
        q, a, base, rim = self.dimensions(x)
        t = np.where(np.abs(t-self.edge_curve(q))<1.e-8, self.edge_curve(q), t)
        y = mix(base, rim, t)
        r = self.r0(q, t)-h
        if not self.east:
            # Above the proscenium the wood rises bodily into the paint.
            # Hold the soffit on the curtain line, then cut back to the
            # sphere. _crown in the hall shell follows the same curve.
            u = np.clip((np.pi-abs(a))/np.deg2rad(34.85), 0., 1.)
            rise = 2.27*(1.-u*u)*(1.-ramp(.634, 1., u))
            radius = 10.55/np.sin(2.*np.arctan(7.23/10.55))
            cutback = 10.55-np.sqrt(radius*radius-(radius-7.23+rise)**2)
            lip = self.edge_curve(q)
            s = np.maximum(0., (t-lip)/(1.-lip))
            y += rise*s
            # Keep enough solid material behind the broad coves that
            # the painting above cannot break through the carved field.
            swelling = .399*ramp(.0,.346,rim+rise-y)*ramp(.009,.332,s)
            r -= cutback*ramp(.034,.887,s) + swelling*ramp(1.,.629,u)
        light = .99-.078*ramp(.79, .948, t)+.088*ramp(.972, .991, t)+.018*h
        return np.column_stack((np.sin(a)*r, y, np.cos(a)*r)), light

    def rear(self, q, a):
        if self.east:
            r = mix(9.52, 8.163, ramp(-.09, -2.25, q))
            return r+.46*ramp(5.116, self.end, q)
        return mix(13.381, 11.371, ramp(6.044, self.end-.133, q))

    def soffit(self, x, t, h):
        q, a, base, rim = self.dimensions(x)
        lip = self.edge_curve(q)
        r = mix(self.r0(q, lip), self.rear(q, a), t)
        fall = .117*t + .043*ramp(.79, .834, t)-.037*ramp(.844, .952, t)
        y = mix(base, rim, lip)+fall-h
        return np.column_stack((np.sin(a)*r, y, np.cos(a)*r)), 1.-.065*t

    def shell(self):
        x, under = self.x, self.under
        high = np.ones(len(x))
        lo = np.column_stack((self.board, self.edge(self.board)))
        hi = np.column_stack((self.board[::-1], high))
        side = np.linspace(lo[-1], hi[0], 65)[1:-1]
        other = np.linspace(hi[-1], lo[0], 65)[1:-1]
        self.front.ground(np.vstack((lo, side, hi, other)), .020, .022)
        hi = np.column_stack((x[::-1], high))
        lo = np.column_stack((x, high-1))
        side = np.linspace(lo[-1], hi[0], 24)[1:-1]
        other = np.linspace(hi[-1], lo[0], 24)[1:-1]
        under.ground(np.vstack((lo, side, hi, other)), .022, .045)
        # Deep curved reveals. The low edge is shared with the intrados.
        a = self.soffit(x, high, high-1.)[0]
        b = a.copy()
        b[:, 1] = self.top+.208
        reveal = mix(a[None, :, :], b[None, :, :], np.linspace(0., 1., 12)[:, None, None])
        self.stock.grid(reveal, .852)
        # Return the inner edge for a perfectly closed meeting with the
        # crown moulding even through the raised eastern centre.
        c = self.face(x, high, high-1.)[0]
        d = c.copy()
        d[:, 1] += .168
        self.stock.grid(np.stack((c, d)), .946, True)

    def springing(self):
        # Identical edge vertices for the bridge on either side of the
        # curtain. Read from each abacus up to the high centre station.
        x = self.x[:191][::-1] if self.east else self.x[len(self.x)//2-190:len(self.x)//2+1]
        edge = self.soffit(x, 1., 0.)[0]
        edge[:, 2] += -9.64 if self.east else 11.36
        return edge

    def uv(self, v):
        return np.column_stack((np.mod(np.arctan2(v[:, 0], v[:, 2]), np.pi*2.)*self.radius,
                                np.hypot(v[:, 0], v[:, 2])))


def check_joints(v, f, ring):
    """The only open edges should be the upper return into the roof."""
    a, b, c = v[f[:, 0]], v[f[:, 1]], v[f[:, 2]]
    good = np.linalg.norm(np.cross(b-a, c-a), axis=1) > 1.e-11
    left = f[good].ravel().astype(np.int64)
    right = np.roll(f[good], 1, axis=1).ravel().astype(np.int64)
    codes = left*len(v)+right
    if len(np.unique(codes)) != len(codes):
        raise ValueError('Adjacent faces have the same edge winding.')
    unpaired = ~np.isin(right*len(v)+left, codes)
    if np.any(unpaired & (v[left, 1] < ring.top-.015)):
        raise ValueError('Open edge below architrave crown.')


def process(body, name, folder, rays, ring=None):
    v, f, tone = body.raw()
    # Join matching samples across the springings. Remove collapsed terminal
    # triangles before splitting normals on plane changes in world units.
    _, indices, reverse = np.unique(v.round(10).round(6), axis=0, return_index=True, return_inverse=True)
    v, f, tone = v[indices], reverse.ravel()[f], tone[indices]
    f = refine(f, [reverse.ravel()[q] for q in getattr(body,'splits',[])])
    if ring:
        check_joints(v, f, ring)
    ids, f, n = split_normals(v, f, 20.)
    v, tone = v[ids], tone[ids]
    print(f'{name}   {len(v)} points, {len(f)} faces', flush=True)
    light = illumination(v, f, n, rays)
    tint = color('edc9a5' if ring is None else 'efd2b1')
    uv = ring.uv(v) if ring else v[:, [0, 2]]
    warm = 1.+.037*np.sin(uv[:, 0]*.532+uv[:, 1]*.88)
    value = light*tone*warm
    cols = np.column_stack((tint*value[:, None]**[.9, 1., 1.077], np.ones(len(v))))
    if ring:
        # One UV seam at the rear of the audience. Give triangles on both
        # sides their full arc lengths, including when they share a vertex.
        period = np.pi*2.*ring.radius
        jump = np.ptp(uv[f, 0], axis=1) > period*.5
        move = jump[:, None] & (uv[f, 0] < period*.5)
        copies, backrefs = np.unique(f[move], return_inverse=True)
        f[move] = len(v) + backrefs.ravel()
        v, n, cols = (np.concatenate((q, q[copies])) for q in (v, n, cols))
        uv = np.concatenate((uv, uv[copies]+[period, 0.]))
    write_mesh(folder/f'goetheanum_{name}.meshbin', v, f, n, np.clip(cols, 0., 1.), uv)


# EAST, plates 54, 55, 62–65. The source photographs look toward
# opposite walls. We draw the first to sixth interval in that order,
# then map it onto both sides. These pairs of borders were set out
# independently. Hinge lines can turn around inside the carved ground.
def east_draw(r):
    a = r.front
    # The first incision turns up out of the stage opening. Its left side
    # is a single plane. At the foot the narrow point returns to meet it.
    a.gouge([
        (-.578,.766, -.583,.773, .009),
        (-.283,.628, -.245,.815, .146),
        (-.125,.402, -.087,.696, .176),
        (-.050,.210, .043,.404, .21),
        (.011,.067, .048,.09,.049)
    ], KNIFE)
    a.gouge([
        (.194,.17, .222,.174,-.071),(.206,.27, .316,.25,-.217),
        (.201,.431, .338,.414,-.352),(.223,.555, .346,.506,-.399),
        (.287,.631, .385,.555,-.379),(.378,.667, .453,.553,-.327),
        (.501,.663, .536,.536,-.313),(.626,.634, .593,.508,-.286),
        (.745,.56, .679,.455,-.293),(.804,.425, .743,.402,-.263),
        (.826,.282, .793,.268,-.129),(.851,.202, .844,.199,-.018)
    ], CHIP, smooth=.91)
    a.gouge([
        (.32,.16, .303,.181, .029),(.472,.2,.382,.245,.179),
        (.591,.278,.503,.31,.211),(.643,.411,.549,.397,.253),
        (.592,.499,.57,.491,.05)
    ], KNIFE)
    a.gouge([
        (.555,.198,.591,.185,-.08),(.673,.264,.726,.22,-.241),
        (.681,.344,.757,.278,-.208),(.661,.404,.679,.399,-.018)
    ], back(CHIP))
    # Hanging lobe between the first posts, shorter hanging fold between
    # the next pair. The drop extends below the adjacent abacus plane.
    a.gouge([(.354,.142,.396,.174,.039),(.422,.102,.475,.164,.127),
             (.464,.043,.51,.153,.21),(.502,.004,.545,.137,.278),
             (.536,.013,.565,.126,.213),(.604,.132,.615,.145,.059)],
            DROP,smooth=.43)
    a.gouge([
        (.898,.373,.902,.353,-.052),(.847,.521,.919,.468,-.211),
        (.868,.665,.962,.527,-.387),(.973,.724,1.037,.606,-.333),
        (1.091,.736,1.091,.681,-.112),(1.127,.744,1.128,.739,-.018)
    ], CHIP)
    a.gouge([
        (1.054,.193,1.066,.175,-.03),(1.151,.373,1.213,.247,-.323),
        (1.251,.529,1.319,.407,-.431),(1.379,.604,1.422,.524,-.386),
        (1.615,.626,1.698,.546,-.319),(2.05,.655,2.032,.56,-.379),
        (2.35,.673,2.311,.559,-.421),(2.476,.655,2.448,.595,-.246),
        (2.509,.626,2.509,.617,-.024)
    ], back(CHIP), smooth=.79)
    a.gouge([
        (1.563,.379,1.55,.396,.023),(1.718,.279,1.629,.384,.234),
        (1.883,.171,1.877,.255,.282),(1.995,.159,1.999,.208,.248),
        (2.136,.191,2.078,.23,.24),(2.214,.324,2.137,.283,.208),
        (2.253,.411,2.196,.42,.194),(2.327,.471,2.273,.485,.117),
        (2.347,.48,2.343,.487,.041)
    ], back(BEVEL))
    a.boss([(1.86,.295),(1.93,.364),(2.027,.477),(2.101,.369),
            (2.114,.305),(2.066,.254),(1.976,.243)],(2.041,.313),
            [(1.,0.),(.962,-.081),(.661,-.163),(.635,-.073),(.477,.132),(.055,.191),(0.,.19)],
            smooth=[.69,.54,.02,.82,.9,.68,.65])
    # Three sharp tines of the third-to-fourth interval, and the angular
    # hollow with a level sill. The central tine points straight down.
    a.gouge([
        (2.334,.42,2.35,.421,-.046),(2.369,.491,2.394,.446,-.251),
        (2.424,.447,2.398,.388,-.189),(2.515,.512,2.528,.452,-.32),
        (2.647,.445,2.645,.377,-.233),(2.751,.497,2.756,.444,-.281),
        (2.858,.381,2.843,.355,-.047)
    ], KNIFE, smooth=[.12,.22,.038,.076,.013,.078,.37])
    a.gouge([
        (2.354,.354,2.374,.358,-.061),(2.312,.279,2.396,.315,-.224),
        (2.331,.216,2.417,.289,-.343),(2.432,.189,2.478,.268,-.367),
        (2.593,.189,2.586,.267,-.335),(2.683,.206,2.647,.279,-.29),
        (2.76,.25,2.681,.294,-.226),(2.762,.328,2.719,.353,-.137),
        (2.734,.369,2.726,.367,-.017)
    ], back(CHIP), smooth=.82)
    a.boss([(2.893,.082),(2.908,.151),(2.997,.231),(3.085,.158),
            (3.103,.114),(3.052,.059),(3.003,.028),(2.978,.026)],(2.997,.112),
           [(1.,0.),(.849,-.173),(.63,-.26),(.253,-.201),(0.,-.19)],
           smooth=[.418,.611,.046,.612,.842,.493,.461,.66])
    # Plate 64. One continuous deep arch over the paired sharp cavities.
    # Both halves share a peaked central rib, its plane rises to the rim.
    a.gouge([
        (3.057,.279,3.097,.207,-.149),(3.033,.393,3.173,.304,-.34),
        (3.085,.527,3.226,.414,-.438),(3.189,.6,3.302,.495,-.469),
        (3.367,.623,3.439,.527,-.402),(3.596,.613,3.611,.526,-.424),
        (3.807,.599,3.737,.508,-.431),(3.881,.593,3.813,.487,-.476),
        (3.928,.459,3.811,.34,-.492),(3.935,.248,3.832,.229,-.385),
        (3.901,.157,3.84,.124,-.203)
    ], back(COVE), smooth=[.3,.818,.839,.846,.65,.602,.374,.04,.213,.615,.29])
    for side in (-1.,1.):
        q = np.array([[.008,.505],[.157,.465],[.219,.417],[.251,.326],
                      [.182,.371],[.096,.377],[.017,.312]])
        q[:, 0] = 3.501+q[:, 0]*side
        a.boss(q,(3.501+.118*side,.411),
               [(1.,0.),(.918,-.108),(.907,-.227),(.692,-.302),(.142,-.517),(0.,-.552)],
               smooth=[0.,.29,.82,.012,.37,.57,.021])
    # Last pair. Two scoops flank a pointed descending plane, with the
    # broader outside turn cut bodily into the next capital's arch.
    a.gouge([
        (4.089,.157,4.106,.126,-.046),(4.096,.321,4.17,.273,-.317),
        (4.131,.425,4.188,.361,-.382),(4.208,.471,4.247,.392,-.37),
        (4.298,.463,4.295,.358,-.336),(4.388,.369,4.365,.312,-.277),
        (4.478,.339,4.476,.284,-.204),(4.521,.392,4.55,.291,-.27),
        (4.586,.495,4.62,.361,-.376),(4.711,.576,4.72,.454,-.436),
        (4.826,.536,4.797,.417,-.409),(4.906,.383,4.848,.331,-.358),
        (4.939,.251,4.907,.228,-.251),(4.96,.158,4.955,.153,-.049)
    ], back(CHIP),smooth=.716)
    # The dark channel rising behind the lip of the stage arch.
    a.gouge([
        (5.006,.111,5.023,.109,-.052),(5.056,.299,5.107,.214,-.234),
        (5.108,.476,5.195,.304,-.384),(5.201,.579,5.248,.413,-.375),
        (5.336,.605,5.319,.452,-.377),(5.443,.566,5.41,.395,-.327),
        (5.52,.507,5.518,.369,-.298),(5.602,.513,5.612,.395,-.21),
        (5.754,.507,5.756,.44,-.116),(5.829,.499,5.822,.476,-.034)
    ], back(COVE))
    pentagon(r)
    synthesis(r)


def pentagon(r):
    # Front, GA 288 plates 55 and 62. Between the sixth posts, two
    # out-turned horizontal pairs support a *flat* pentagonal table.
    c, a = r.end, r.front
    def pair(coords, profile):
        data = np.array(coords)
        data[:, (0,2)] = c-data[:, (0,2)]
        a.gouge(data, profile, steps=8, smooth=.68)
    pair([(.173,.832,.171,.765,.342),(.282,.848,.285,.749,.388),
          (.472,.859,.494,.731,.407),(.693,.856,.703,.688,.413),
          (.759,.827,.741,.665,.472),(.822,.794,.783,.659,.499),
          (.84,.748,.812,.678,.415),(.841,.737,.855,.724,.266)], TURN)
    pair([(.143,.709,.115,.666,.339),(.312,.692,.284,.591,.417),
          (.489,.664,.493,.556,.48),(.578,.644,.581,.554,.466),
          (.673,.612,.636,.568,.441),(.681,.602,.664,.58,.246)], back(BEVEL))
    # Narrow stem with facets. Crown and stem meet without a central seam.
    a.mirror = None
    a.gouge([(c-.105,.954,c+.105,.954,.073),(c-.042,.932,c+.042,.932,.224),
             (c-.038,.908,c+.038,.908,.38),(c-.022,.897,c+.022,.897,.382)], BEVEL, smooth=.25)
    a.boss([(c,.895),(c+.163,.81),(c+.1,.67),(c-.1,.67),(c-.163,.81)],(c,.774),
           [(1.,0.),(.954,.315),(.996,.594),(.989,.638),(.962,.648),(.13,.648),(0.,.648)],
           steps=9,smooth=0.)
    a.mirror = c


def synthesis(r):
    # Plate 65 looks into the underside of the eastern bay. These cuts go
    # behind the paired lips rather than occupying the face of the arch.
    # Width is measured about the central axis, depth from lip to back.
    c, a = r.end, r.under
    a.boss([(c-.113,.133),(c-.253,.152),(c-.227,.233),(c-.207,.286),
            (c-.137,.258),(c-.061,.36)], (c-.156,.224),
           [(1.,0.),(.813,-.144),(.537,-.23),(.112,-.297),(0.,-.329)],
           smooth=[.034,.032,.15,.018,.032,.035])
    a.boss([(c-.266,.197),(c-.451,.186),(c-.386,.253),(c-.25,.303)],
           (c-.329,.237),[(1.,0.),(.712,-.109),(.39,-.2),(0.,-.266)],smooth=.042)
    a.gouge([
        (c-.152,.644,c-.164,.658,-.041), (c-.204,.48,c-.256,.545,-.174),
        (c-.298,.426,c-.334,.485,-.224), (c-.49,.34,c-.439,.449,-.299),
        (c-.556,.354,c-.513,.448,-.382), (c-.616,.417,c-.556,.494,-.305),
        (c-.649,.535,c-.593,.591,-.199), (c-.655,.61,c-.641,.63,-.051)
    ], COVE)
    a.gouge([
        (c-.093,.44,c-.132,.505,.062),(c-.168,.379,c-.178,.422,.13),
        (c-.285,.345,c-.318,.385,.141),(c-.439,.234,c-.482,.292,.131),
        (c-.55,.228,c-.584,.306,.083),(c-.63,.312,c-.672,.397,.089),
        (c-.744,.443,c-.693,.46,.031)
    ], SHELF)
    a.mirror = None
    a.boss([(c,.366),(c+.084,.208),(c+.077,.126),(c,.149),
            (c-.077,.126),(c-.084,.208)],(c,.211),
           [(1.,0.),(.928,-.068),(.678,-.217),(.152,-.319),(0.,-.33)],
           smooth=[.031,.371,.04,.061,.04,.127])
    # The centre cut returns up in a ridge. Two sides turn into different
    # complementary motifs here, one angular, the other bearing a swell.
    a.gouge([
        (c-.042,.387,c+.042,.387,.131),(c-.088,.469,c+.089,.469,.091),
        (c-.038,.572,c+.039,.572,.012)
    ], KNIFE, smooth=.09)
    a.boss([(c-.383,.497),(c-.299,.559),(c-.317,.644),(c-.424,.7),
            (c-.535,.625),(c-.524,.52),(c-.456,.486)],(c-.444,.596),
           [(1.,0.),(.927,-.047),(.846,.097),(.67,.239),(.483,.304),(.196,.346),(0.,.346)],
           smooth=.762)
    a.gouge([
        (c+.281,.624,c+.314,.67,.084),(c+.344,.529,c+.41,.623,.163),
        (c+.442,.491,c+.454,.585,.272),(c+.537,.512,c+.499,.594,.217),
        (c+.545,.624,c+.506,.634,.114)
    ], KNIFE)
    for side in (1.,-1.):
        a.gouge([
            (c+side*.178,.685,c+side*.249,.683,-.078),
            (c+side*.29,.719,c+side*.394,.741,-.173),
            (c+side*.356,.856,c+side*.438,.784,-.236),
            (c+side*.447,.925,c+side*.506,.823,-.284),
            (c+side*.533,.94,c+side*.581,.854,-.167),
            (c+side*.603,.914,c+side*.612,.87,-.041)
        ], CHIP)
    a.gouge([
        (c+.522,.746,c+.539,.702,-.066),(c+.584,.766,c+.579,.632,-.182),
        (c+.643,.689,c+.66,.656,-.158),(c+.686,.786,c+.706,.711,-.139),
        (c+.734,.699,c+.746,.626,-.127),(c+.763,.777,c+.79,.671,-.099),
        (c+.86,.634,c+.807,.608,-.028)
    ], KNIFE,smooth=.121)
    a.gouge([
        (c-.555,.666,c-.583,.652,-.059),(c-.601,.735,c-.64,.695,-.097),
        (c-.638,.831,c-.661,.752,-.173),(c-.761,.842,c-.713,.757,-.132),
        (c-.808,.72,c-.732,.707,-.131),(c-.802,.623,c-.758,.621,-.088)
    ], back(COVE))
    a.mirror = c


def recess(stage):
    # Both top and rear edges of this wall use the same stations as
    # the cut soffit. The three central facets leave the Group's 4.65 m
    # footprint clear. The side returns terminate behind the last pair.
    x = stage.x[abs(stage.x-stage.end) < stage.end-4.94]
    p = stage.soffit(x, 1., 0.)[0]+[0.,1.32,9.76]
    t = np.linspace(0., 1., 82)[:, None]
    u = p[:, 0]/abs(p[0, 0])
    side = abs(u)
    base = np.interp(side,[0.,.185,.419,.595,.744,.86,1.],
                           [-.193,-.193,-.117,-.035,.241,.701,1.472])
    w = ramp(.621, 1., t)
    depth = mix(base, p[:, 2], w)
    width = mix(3.912*u, p[:, 0], w)
    face = np.stack((width, mix(-.034, p[:, 1], t), depth), axis=-1)
    body = Stock()
    body.grid(face, .982-.121*side[None, :]+.01*t, flip=True)
    return body


# WEST, GA 288 plates 31–45. A cut has two different edges. The lower
# course rises in the body of the arch while the upper grows downward.
# Their paths first break, then turn back and pass across one another.
def west_draw(r):
    a = r.front
    shelf = [(0.,0.),(.192,.242),(.442,.493),(.776,.822),(.916,.984),
             (.953,1.),(.991,.806),(.999,.075),(1.,0.)]
    # 31. The three bearers above the west organ. Each has a straight
    # central shelf with planed cheeks. The upper shelf reaches farthest.
    a.mirror = None
    c = 2*r.end-r.begin
    def middle(knots):
        xy = np.array(knots)
        reflected = xy[:0:-1].copy()
        reflected[:, [0,2]] *= -1.
        p = np.vstack((reflected, xy))
        p[:, [0,2]] += c
        a.gouge(p, shelf, smooth=.39,steps=8)
    middle([(0.,.293,0.,.453,-.437),(.149,.29,.179,.449,-.443),
            (.253,.227,.263,.409,-.463),(.318,.146,.343,.337,-.419),
            (.373,.069,.379,.215,-.329),(.398,.042,.399,.109,-.104)])
    middle([(0.,.515,0.,.735,-.489),(.179,.511,.179,.73,-.5),
            (.263,.471,.289,.666,-.522),(.371,.29,.409,.563,-.486),
            (.417,.167,.421,.379,-.434),(.423,.086,.427,.124,-.122)])
    a.mirror = r.end
    # 33. The landing narrows, and one turned shoulder continues down.
    a.gouge([
        (.097,.036,.108,.125,-.118),(.154,.085,.14,.262,-.264),
        (.246,.251,.207,.388,-.363),(.354,.331,.282,.453,-.384),
        (.449,.35,.429,.471,-.389),(.591,.316,.564,.437,-.371),
        (.703,.232,.681,.393,-.351),(.804,.116,.783,.288,-.316),
        (.888,.079,.865,.197,-.191),(.912,.059,.915,.068,-.058)
    ], shelf, smooth=.807)
    a.gouge([
        (.106,.16,.105,.23,-.153),(.153,.388,.143,.393,-.331),
        (.226,.486,.183,.497,-.433),(.353,.543,.319,.639,-.466),
        (.496,.55,.508,.652,-.469),(.648,.499,.676,.619,-.413),
        (.779,.383,.826,.502,-.327),(.859,.223,.894,.337,-.294),
        (.926,.171,.937,.214,-.067)
    ], shelf)
    # A bevelled upright mortise marks the solar axis.
    a.boss([(.949,.181),(.949,.408),(.997,.601),(1.046,.489),(1.063,.273),
            (1.028,.068),(.973,.093)],(1.004,.298),
            [(1.,0.),(.854,-.111),(.614,-.231),(.341,-.289),(0.,-.302)],
            smooth=[.44,.73,.167,.62,.475,.277,.293])
    # 35. The lower channel arrives at the Moon in a turned-up tip.
    a.gouge([
        (1.101,.048,1.098,.153,-.086),(1.158,.118,1.102,.326,-.264),
        (1.262,.238,1.211,.428,-.364),(1.422,.354,1.358,.491,-.391),
        (1.593,.357,1.612,.48,-.437),(1.684,.292,1.737,.422,-.384),
        (1.751,.187,1.804,.326,-.292),(1.827,.112,1.836,.211,-.263),
        (1.884,.098,1.885,.122,-.063)
    ], shelf)
    a.gouge([
        (1.143,.383,1.119,.408,-.099),(1.206,.478,1.146,.57,-.279),
        (1.354,.558,1.316,.669,-.411),(1.537,.568,1.538,.677,-.433),
        (1.694,.548,1.72,.66,-.401),(1.812,.473,1.864,.569,-.355),
        (1.898,.407,1.913,.48,-.312),(1.924,.392,1.942,.411,-.072)
    ], shelf,steps=8)
    # 37. The first fully returning hook. The sharp tip disappears into
    # the face under the ascending ledge and does not touch the next bay.
    a.gouge([
        (2.037,.259,2.044,.218,-.126),(2.088,.322,2.152,.201,-.311),
        (2.117,.406,2.227,.329,-.388),(2.217,.493,2.297,.42,-.389),
        (2.364,.559,2.377,.492,-.371),(2.589,.566,2.592,.497,-.348),
        (2.749,.549,2.727,.486,-.383),(2.841,.495,2.757,.456,-.416),
        (2.887,.451,2.731,.411,-.441),(2.797,.388,2.685,.392,-.438),
        (2.636,.307,2.614,.37,-.427),(2.524,.299,2.515,.368,-.355),
        (2.436,.333,2.442,.391,-.289),(2.403,.381,2.409,.402,-.089)
    ], back(CHIP),steps=8,smooth=.621)
    a.gouge([
        (1.951,.178,1.962,.158,.062),(1.972,.26,2.012,.208,.175),
        (1.973,.342,2.053,.317,.228),(1.954,.409,2.082,.398,.126),
        (1.949,.453,1.978,.462,.041)
    ], BEVEL, smooth=.436)
    mars(r)
    mercury(r)
    venus(r)


def mars(r):
    a = r.front
    # Two counter-moving branches. A branch passes bodily over its mate
    # and turns back to the shaft. The attachment is buried in the ground.
    for side in (-1., 1.):
        coords = np.array([
            (.028,.025,.002,.048,.143), (.104,.049,.036,.093,.277),
            (.131,.137,.064,.127,.399), (.106,.181,.039,.139,.435),
            (.063,.215,.001,.151,.471), (-.022,.248,-.081,.181,.467),
            (-.075,.297,-.166,.239,.466), (-.093,.346,-.168,.353,.417),
            (-.074,.389,-.123,.423,.266),(-.048,.435,-.071,.48,.117)])
        coords[:, (0,2)] = 3.+coords[:, (0,2)]*side
        coords[:, 4] += side*np.array([0.,0.,.01,.013,.022,.14,.06,.0,.0,.0])
        a.gouge(coords, KNIFE, smooth=.728, relief=True)
        q = np.array([(.018,.312),(.06,.379),(.094,.356),(.067,.253),(.026,.237)])
        q[:, 0] = 3.+q[:, 0]*side
        a.boss(q,(3.+.053*side,.321),[(1.,0.),(.517,-.153),(0.,-.219)],smooth=.34)
    a.gouge([
        (2.958,.037,3.038,.037,.094),(2.972,.132,3.026,.132,.302),
        (2.979,.269,3.019,.269,.306),(2.976,.368,3.026,.368,.311),
        (2.947,.407,3.046,.407,.287),(2.972,.451,3.029,.451,.197)
    ], BEVEL,smooth=.151,relief=True)
    # 39. The heavy shelf crossing the fourth bay has an exposed end.
    a.gouge([
        (2.969,.655,3.081,.629,-.214),(3.054,.732,3.192,.631,-.379),
        (3.21,.74,3.351,.619,-.444),(3.689,.735,3.739,.62,-.448),
        (3.894,.737,3.899,.627,-.474),(4.089,.71,4.084,.633,-.413)
    ], back(SHELF),smooth=.263)
    a.gouge([
        (3.073,.439,3.13,.424,-.097),(3.124,.509,3.177,.379,-.307),
        (3.264,.581,3.254,.475,-.354),(3.388,.557,3.349,.479,-.369),
        (3.471,.471,3.411,.416,-.346),(3.52,.343,3.451,.279,-.373),
        (3.538,.219,3.486,.239,-.173),(3.531,.204,3.523,.209,-.036)
    ], KNIFE,smooth=.831)
    a.gouge([
        (3.224,.319,3.23,.335,.042),(3.292,.319,3.313,.403,.155),
        (3.373,.299,3.376,.392,.294),(3.446,.212,3.426,.325,.289),
        (3.482,.187,3.477,.204,.041)
    ], TURN,smooth=.521)
    a.gouge([
        (3.546,.517,3.555,.521,-.071),(3.566,.412,3.627,.475,-.238),
        (3.579,.309,3.696,.406,-.309),(3.625,.228,3.699,.314,-.297),
        (3.668,.24,3.74,.284,-.153),(3.738,.255,3.733,.268,-.042)
    ], back(CHIP), smooth=.692)


def mercury(r):
    a = r.front
    # Shallow cup at the fifth capital, narrowing toward the stem.
    a.gouge([
        (3.913,.017,4.084,.013,.202),(3.941,.047,4.069,.047,.259),
        (3.939,.131,4.059,.131,.214),(3.93,.229,4.066,.229,.227),
        (3.898,.259,4.091,.259,.29),(3.88,.277,4.112,.277,.384),
        (3.882,.297,4.104,.298,.237)
    ], TURN, smooth=[.1,.41,.73,.41,.47,.536,.126])
    a.gouge([
        (3.878,.338,3.882,.384,-.082),(3.929,.317,3.948,.347,-.298),
        (3.984,.304,3.983,.338,-.326),(4.054,.315,4.041,.341,-.278),
        (4.107,.358,4.088,.391,-.119)
    ], BEVEL, smooth=.644)
    # 41. Near the fifth post a high shelf softens, then suddenly
    # returns upon itself beneath a single rounded, descending finger.
    a.gouge([
        (3.774,.577,3.79,.507,-.113),(3.901,.582,3.928,.447,-.388),
        (4.071,.568,4.078,.428,-.432),(4.166,.61,4.176,.469,-.359),
        (4.232,.643,4.251,.496,-.381),(4.292,.621,4.274,.408,-.406),
        (4.336,.484,4.329,.356,-.428),(4.438,.478,4.449,.356,-.383),
        (4.533,.493,4.546,.382,-.401),(4.589,.581,4.616,.475,-.385),
        (4.761,.56,4.733,.446,-.399),(4.893,.569,4.833,.493,-.319),
        (4.984,.532,4.951,.515,-.113)
    ], back(CHIP),steps=7,smooth=[.5,.59,.856,.762,.81,.706,.733,.74,.694,.727,.743,.748,.44])
    a.gouge([
        (4.262,.75,4.258,.761,.033),(4.353,.702,4.407,.769,.192),
        (4.36,.615,4.453,.674,.243),(4.356,.557,4.447,.566,.328),
        (4.378,.517,4.422,.516,.264),(4.395,.51,4.402,.51,.158)
    ], back(DROP),smooth=.67)
    a.gouge([
        (4.557,.217,4.571,.197,-.042),(4.601,.273,4.652,.226,-.202),
        (4.704,.349,4.745,.239,-.327),(4.793,.323,4.791,.193,-.33),
        (4.836,.246,4.817,.148,-.279),(4.853,.129,4.838,.113,-.101)
    ], BEVEL)
    a.gouge([
        (4.941,.127,4.926,.136,-.018),(4.916,.276,4.877,.301,-.116),
        (4.939,.387,4.87,.428,-.266),(5.01,.413,4.932,.471,-.267),
        (5.036,.419,5.02,.463,-.213),(5.065,.425,5.084,.436,-.064)
    ], KNIFE,smooth=.421)
    a.boss([(5.002,.025),(4.951,.211),(4.966,.344),(5.011,.403),
            (5.071,.394),(5.086,.289),(5.044,.092)],(5.021,.324),
           [(1.,0.),(.818,-.115),(.738,-.088),(.595,.169),(.21,.326),(0.,.359)],
           smooth=[.031,.641,.82,.527,.282,.572,.23])


def venus(r):
    a = r.front
    # The sixth span runs up and over, turns under, and ends in a
    # contracted tongue. Strong changes in height near the proscenium.
    a.gouge([
        (5.017,.568,5.032,.525,-.093),(5.091,.644,5.104,.457,-.388),
        (5.241,.67,5.211,.539,-.43),(5.411,.645,5.366,.563,-.392),
        (5.506,.594,5.503,.492,-.291),(5.579,.551,5.573,.455,-.263),
        (5.607,.513,5.581,.45,-.092)
    ], KNIFE,smooth=.773)
    a.gouge([
        (5.095,.181,5.121,.181,-.028),(5.119,.304,5.166,.262,-.239),
        (5.164,.415,5.254,.321,-.362),(5.302,.465,5.355,.356,-.362),
        (5.426,.432,5.421,.346,-.32),(5.521,.376,5.485,.309,-.233),
        (5.561,.321,5.551,.304,-.037)
    ], back(CHIP))
    # 43, 45. A large wing over the last capital. The curved shadow
    # under the top cut and the downward pointing left cheek share an
    # arris. The narrow beak under the wing encloses a suspended drop.
    a.gouge([
        (5.677,.375,5.699,.369,-.05), (5.675,.505,5.734,.419,-.239),
        (5.73,.61,5.855,.497,-.446), (5.899,.622,5.996,.48,-.561),
        (6.073,.578,6.08,.334,-.522),(6.174,.483,6.179,.451,-.389)
    ], back(CHIP),steps=11,smooth=[.24,.72,.794,.86,.634,.072])
    a.gouge([
        (5.694,.27,5.741,.246,-.04),(5.817,.145,5.827,.201,-.17),
        (5.974,.079,5.969,.131,-.361),(6.133,.146,6.144,.204,-.379),
        (6.263,.242,6.192,.262,-.402),(6.307,.433,6.227,.368,-.449),
        (6.252,.552,6.21,.419,-.364),(6.193,.581,6.202,.524,-.129)
    ], COVE,steps=9)
    a.boss([(5.789,.451),(5.936,.404),(6.022,.321),(6.039,.218),
            (6.011,.159),(5.92,.159),(5.854,.246),(5.839,.355)],(5.941,.246),
           [(1,.0),(.943,-.228),(.791,-.253),(.727,-.043),(.646,.236),(.404,.426),(0.,.554)],
           steps=9,smooth=[.033,.648,.77,.822,.756,.818,.661,.615])
    # The narrow shadow which continues above Venus rises to meet
    # the proscenium before the arm drops into the arch (plates 45, 53).
    a.gouge([
        (5.618,.818,5.62,.806,-.041),(5.919,.804,5.924,.719,-.267),
        (6.201,.791,6.196,.645,-.433),(6.34,.788,6.361,.587,-.537),
        (6.494,.821,6.507,.672,-.479),(6.614,.914,6.642,.79,-.438),
        (6.707,.918,6.716,.887,-.083)
    ], back(CHIP),steps=7)
    a.gouge([
        (6.154,.823,6.143,.858,.079),(6.251,.804,6.296,.938,.33),
        (6.468,.854,6.506,.942,.321),(6.612,.938,6.618,.956,.082)
    ], KNIFE,steps=10)
    # 53. Two nested cuts on the face. The longer one flows over the
    # whole opening, the smaller doubles back at its centre. The curved
    # gesture is repeated on the intrados, visible behind the drapery.
    c = r.end
    a.mirror = None
    p = np.asarray([
        (6.481,.47,6.495,.557,-.195),(6.498,.441,6.607,.679,-.426),
        (6.573,.46,6.73,.737,-.613),(6.697,.55,6.86,.804,-.631),
        (6.913,.684,7.005,.882,-.614),(7.152,.754,7.203,.92,-.60),
        (7.341,.806,7.342,.952,-.543),(7.488,.831,7.484,.956,-.537),
        (c,.831,c,.958,-.557)
    ])
    other = p[-2::-1].copy()
    other[:,[0,2]] = 2*c-other[:,[0,2]]
    a.gouge(np.vstack((p,other)), back(CHIP), steps=10, smooth=.894)
    p = np.asarray([
        (6.963,.578,6.938,.605,-.078),(7.012,.576,7.026,.683,-.314),
        (7.083,.586,7.112,.724,-.426),(7.179,.641,7.216,.754,-.457),
        (7.299,.662,7.314,.775,-.431),(7.433,.683,7.431,.782,-.479),
        (7.515,.661,7.515,.756,-.438),(c,.648,c,.751,-.401)
    ])
    other = p[-2::-1].copy()
    other[:,[0,2]] = 2*c-other[:,[0,2]]
    a.gouge(np.vstack((p,other)), back(BEVEL), steps=10, smooth=.724)
    a.mirror = c
    r.under.gouge([
        (c-.707,.251,c-.698,.253,-.026),(c-.631,.127,c-.597,.407,-.071),
        (c-.57,.15,c-.462,.646,-.108),(c-.391,.228,c-.34,.761,-.121),
        (c-.274,.338,c-.243,.817,-.139),(c-.138,.469,c-.132,.792,-.122),
        (c-.016,.441,c-.007,.684,-.149)
    ], CHIP)


def crossing():
    # Common vault. The facing lips are not concentric. Each of the
    # springings on the intrados has its own rise and plan curvature.
    body = Stock()
    small, large = Ring(True).springing(), Ring(False).springing()
    earlier = np.linspace(0., 1., len(large))

    def arch(x, t, h):
        def at(knots):
            v = np.column_stack([np.interp(1.-abs(x), earlier, c) for c in knots.T])
            v[:, 0] *= np.sign(x)
            return v
        p = mix(at(large), at(small), t[:, None])
        q = np.sin(np.pi*t)
        convex = .091+.197*ramp(.44, 1., abs(x))
        p[:, 1] -= q*(convex+.056*np.cos(8.*t-.6)) + h
        return p, 1.-.096*q

    a = Field(body, arch, True)
    # The second pair turns into the common arch. At the centre the
    # return makes a shallow inverted V under the cap (plate 53).
    path = np.asarray([(-.536,.294,-.53,.332,-.143),(-.476,.231,-.459,.481,-.158),
                       (-.38,.234,-.372,.527,-.239),(-.22,.331,-.196,.551,-.285),
                       (-.133,.325,-.132,.611,-.247),(-.078,.246,-.072,.561,-.275),
                       (0.,.188,0.,.494,-.323)])
    other = path[-2::-1].copy()
    other[:,[0,2]] *= -1.
    a.gouge(np.vstack((path,other)), COVE, steps=13,smooth=.658)
    a.mirror = 0.
    a.gouge([
        (.022,.66,.034,.647,.025),(.091,.779,.105,.701,.093),
        (.184,.812,.183,.618,.117),(.336,.833,.328,.628,.109),
        (.414,.824,.443,.656,.085),(.539,.807,.53,.655,.126),
        (.665,.629,.69,.517,.085),(.818,.57,.806,.53,.019)
    ], back(BEVEL))
    xx = np.linspace(-1., 1., 381)
    yy = np.linspace(0.,1.,45)[1:-1]
    outline = np.column_stack((np.r_[xx,1.+yy*0.,xx[::-1],-1.+yy*0.],
                                np.r_[xx*0.,yy,1.+xx*0.,yy[::-1]]))
    a.ground(outline, .007, .027)
    # At the cheek of the portal a little vertical return enters the
    # adjoining wall. No daylight is visible looking up from either side.
    for side in (-1.,1.):
        stations = np.r_[0.,yy,1.]
        q = arch(np.full_like(stations,side), stations, 0.)[0]
        end = q.copy()
        end[:, 0] += side*.611
        end[:, 1] += .432
        top = end.copy()
        top[:, 1] = 14.62
        body.grid(np.stack((q,end,top)), .876, flip=side<0)
    return body


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('output', type=Path)
    parser.add_argument('--rays', type=int, default=96)
    parser.add_argument('parts', choices=['stage','audience','niche','opening','all'], nargs='?', default='all')
    args = parser.parse_args()
    if args.rays < 1:
        parser.error('--rays must be positive')
    args.output.mkdir(parents=True, exist_ok=True)
    for east in (True, False):
        name = 'stage' if east else 'audience'
        if args.parts not in ('all', name) and not (east and args.parts == 'niche'):
            continue
        r = Ring(east)
        if east:
            east_draw(r)
        else:
            west_draw(r)
        r.shell()
        if args.parts != 'niche':
            process(r.stock, name, args.output, args.rays, r)
        if east:
            process(recess(r), 'niche', args.output, args.rays)
    if args.parts in ('all','opening','audience'):
        process(crossing(), 'opening', args.output, args.rays)


if __name__ == '__main__':
    main()
