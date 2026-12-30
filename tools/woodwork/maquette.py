"""First Goetheanum at Dornach, an architectural study for the arrival gallery.

Rebuild with python tools/woodwork/maquette.py <empty output directory>, then
godot --headless --script tools/pack_timber.gd -- <output directory> maquette.
Requires NumPy, SciPy, Shapely 2.1+, mapbox-earcut and embreex. No runtime scripts
or image data from the source plates are needed by the game.

Measured from GA 289 plates 20 (plan), 21 (longitudinal section) and 4–18,
https://rsarchive.org/Lectures/GA289/English/SOL/19210907.html
Additional paired photographs and a view from the air (plate 0024),
https://www.rudolfsteinerweb.com/galleries/First_Goetheanum/Exterior/index.html

X east, Y up, Z south. One drawing unit is one pixel of plate 20, origin
at the centre of the larger circle. The hill is cut just below the doors.
"""
from pathlib import Path
from math import cos, sin, radians, acos
import argparse

import mapbox_earcut
import numpy as np
import shapely
from shapely.geometry import Polygon, box
from shapely.geometry.polygon import orient
from timber import curve, split_normals, unit, write_mesh

SIZE = .00534
STONE, BOARD, SLATE, METAL, GLASS, TRIM, MAT = range(7)
CONCRETE = ('d6c8af', STONE)
CAP = ('f0e4cd', STONE)
BASE = ('c3b197', STONE)
CEDAR = ('b58a61', BOARD)
SHINGLE = ('976e50', BOARD)
OAK = ('80563f', TRIM)
RIB = ('bb8a5d', TRIM)
EDGE = ('d8ad78', TRIM)
SHADE = ('533928', TRIM)
NIGHT = ('312925', TRIM)
FRAME = ('503826', METAL)
ZINC = ('827d72', METAL)
COPPER = ('ba8f5f', METAL)
LEAD = ('544f49', METAL)
ROOF = ('788693', SLATE)
WHITE = ('ead5b2', GLASS)
GREY = ('91867a', GLASS)
LINEN = ('e1d4bc', MAT)
SURROUND = ('ebe4d6', MAT)
UP = np.array([0., 1., 0.])
PI = np.pi


def xyz(x, y, z):
    return np.stack(np.broadcast_arrays(x, y, z), axis=-1)


def mirrored(half):
    """Symmetric polyline from a list of points centre outwards."""
    return [(-x, y) for x, y in half[:0:-1]] + list(half)


def triangulate(rings):
    lengths = np.cumsum([len(p) for p in rings], dtype=np.uint32)
    points = np.concatenate(rings).astype(float)
    indices = mapbox_earcut.triangulate_float64(points, lengths)
    return points, indices.astype(int).reshape(-1, 3)


def cut(poly):
    if not poly.is_valid:
        poly = poly.buffer(0.)
    for piece in getattr(poly, "geoms", (poly,)):
        if piece.is_empty or piece.area < .0001:
            continue
        ccw = orient(piece, 1.)
        rings = [np.asarray(p.coords)[:-1] for p in (ccw.exterior, *ccw.interiors)]
        p, indices = triangulate(rings)
        yield rings, p, indices


class Table:
    def __init__(self):
        self.p, self.f, self.ink, self.chart, self.length = [], [], [], [], 0

    def mesh(self, vertices, indices, finish, uv=None):
        p = np.asarray(vertices).reshape(-1, 3)
        colour, kind = finish
        rgb = np.array(tuple(bytes.fromhex(colour)), float) / 255.
        self.p.append(p)
        self.f.append(np.asarray(indices).reshape(-1, 3) + self.length)
        self.ink.append(np.broadcast_to(np.r_[rgb, kind / 255.], (len(p), 4)))
        if uv is None:
            uv = np.column_stack((p[:, 0] + .709 * p[:, 2], p[:, 1]))
        self.chart.append(uv.reshape(-1, 2))
        self.length += len(p)

    def sheet(self, p, finish, uv=None, back=False):
        # Column tangent crossed with row tangent.
        n, m = p.shape[:2]
        a = np.arange(n * m).reshape(n, m)[:-1, :-1].ravel()
        f = np.stack([a, a + 1, a + m + 1, a, a + m + 1, a + m], axis=-1)
        self.mesh(p, f[:, ::-1] if back else f, finish, uv)

    def solid(self, outline, low, high, finish):
        """Footprint extrusion. Draw all horizontal end caps with consistent normals."""
        if not hasattr(outline, "is_valid"):
            outline = Polygon(outline)
        for rings, xy, f in cut(outline):
            self.mesh(xyz(xy[:, 0], low, xy[:, 1]), f, finish)
            self.mesh(xyz(xy[:, 0], high, xy[:, 1]), f[:, ::-1], finish)
            for loop in rings:
                x, z = np.vstack([loop, loop[0]]).T
                self.sheet(xyz(x, np.array([[low], [high]]), z), finish, back=True)

    def rod(self, points, width, finish, sides=7):
        p = np.array(points, dtype=float)
        tangent = unit(np.gradient(p, axis=0))
        ax = np.eye(3)[np.abs(tangent).max(axis=0).argmin()]
        right = unit(np.cross(tangent, ax))
        roll = np.cross(tangent, right)
        a = np.linspace(0., 2. * PI, sides + 1)
        size = np.broadcast_to(width, len(p))[:, None, None]
        s = size * (right[:, None] * np.cos(a)[None, :, None] +
                    roll[:, None] * np.sin(a)[None, :, None])
        self.sheet(p[:, None] + s, finish)

    def field(self, shape, edge, y, finish):
        """Capture a narrow shadow all the way round the sinuous terrace.

        Triangles run along the walls, so hidden samples inside the wall
        never alternate with daylight on the exposed edge of a course.
        """
        board = finish == SURROUND
        pieces = []

        def collect(strip):
            if strip.area > .0001:
                faces = shapely.constrained_delaunay_triangles(strip.segmentize(6.))
                pieces.append(shapely.get_coordinates(faces).reshape(-1,4,2)[:, :3])

        old = edge
        for r in (1.22, 3.34, 6.57, 11.4, 19.1, 27.8):
            new = edge.buffer(r if board else -r, quad_segs=2)
            part = new.difference(old) if board else old.difference(new)
            collect(part.intersection(shape))
            old = new
        if board:
            collect(shape.difference(old))
        else:
            # Finer sampling under the canopies and the foot of each
            # landing, where the timber itself provides the occlusion.
            core = old.intersection(shape)
            x0,z0,x1,z1 = core.bounds
            for z in np.arange(z0,z1,5.72):
                collect(box(x0-.1,z,x1+.1,z+5.72).intersection(core))
        raw = np.concatenate(pieces)
        a = raw[:,1] - raw[:,0]
        b = raw[:,2] - raw[:,0]
        flip = a[:,0]*b[:,1]>a[:,1]*b[:,0]
        raw[flip] = raw[flip,::-1]
        p, refs = np.unique(raw.reshape(-1,2),axis=0,return_inverse=True)
        proximity = shapely.distance(shapely.points(p), edge.boundary)
        chart = np.stack((proximity, np.full(len(p), float(board))),axis=1)
        self.mesh(xyz(p[:,0],y,p[:,1]),refs.reshape(-1,3),finish,chart)

    def save(self, dest, rays=32):
        p = np.concatenate(self.p)
        f = np.concatenate(self.f)
        colours = np.concatenate(self.ink)
        uv = np.concatenate(self.chart)
        refs, f, normals = split_normals(p, f, 31.)
        p, colours, uv = p[refs], colours[refs], uv[refs]
        # At the turning point of the roof valley the last row of slate
        # narrows to a point. Keep each side tangent to its parent sphere.
        kind = np.rint(colours[:, 3] * 255.).astype(int)
        for x, r in ((0., LARGE), (EAST, SMALL)):
            local = p - [x, CENTRE, .0]
            sel = (np.abs(np.linalg.norm(local, axis=1)-r) < .0001) & (kind == SLATE)
            normals[sel] = unit(local[sel])
        if rays:
            ao = visibility(p, f, normals, rays)
            contact = np.where(kind == GLASS, .18, np.where(kind == STONE, .27, .51))
            flat = kind == MAT
            board = uv[flat,1] > .5
            r = uv[flat,0]
            contact[flat] = np.where(board,.083,.81*np.clip((r-1.)/8.,.0,1.))
            ao[flat] = np.maximum(.74,ao[flat])
            penumbra = 1.-np.where(board,.32,.23)*np.exp(-r/np.where(board,5.48,3.86))
            colours[flat,:3] *= penumbra[:,None]
            colours[:, :3] *= (1. - contact * (1. - ao))[:, None]
        p = (p - [23., 0., 0.]) * SIZE
        print("Dornach", len(p), "vertices,", len(f), "triangles. Extents", np.round(np.ptp(p, 0), 3))
        write_mesh(dest / 'dornach.meshbin', p, f, normals, colours, uv)


def visibility(p, faces, normals, count):
    """Bake short-range diffuse occlusion, preserving the open ends of the arcades."""
    from embreex import rtcore_scene
    from embreex.mesh_construction import TriangleMesh
    scene = rtcore_scene.EmbreeScene()
    mesh = TriangleMesh(scene=scene, vertices=p.astype(np.float32),
                        indices=faces.astype(np.int32))
    light = np.zeros(len(p))
    total = np.zeros(len(p))
    origin = (p + normals * .073).astype(np.float32)
    for i in range(count):
        y = 2. * (i + .5) / count - 1.
        angle = i * 2.3999632297
        r = (1. - y*y)**.5
        ray = np.array([r * cos(angle), y, r * sin(angle)])
        incidence = normals @ ray
        hit = incidence > .025
        sample = origin[hit]
        distance = scene.run(sample, np.full_like(sample, ray), query='DISTANCE')
        weight = incidence[hit] * (1.35 + y)
        amount = 1. - np.exp(-np.clip(distance, 0., 500.) / 19.)
        light[hit] += amount * weight
        total[hit] += weight
    del mesh
    return np.sqrt(light / np.maximum(total, .001))


model = Table()


class Face:
    """Local facade plane, optionally bent around the auditorium drum."""
    def __init__(self, x, z, nx=0., nz=1., radius=0.):
        self.c = np.array([x, 0., z])
        self.n = unit(np.array([nx, 0., nz]))
        self.t = np.cross(UP, self.n)
        self.r = radius

    def pt(self, u, y, d):
        x, h, w = np.broadcast_arrays(u, y, d)
        if self.r:
            a = x / self.r
            x, w = (self.r+w) * np.sin(a), (self.r+w) * np.cos(a) - self.r
        return self.c + x[..., None] * self.t + h[..., None] * UP + w[..., None] * self.n

    def strip(self, poly, low, high, finish, ends=True):
        """Panel extrusion normal to the wall with optional cut-outs."""
        if not hasattr(poly, 'is_valid'):
            poly = Polygon(poly)
        for rings, pts, f in cut(poly):
            u, y = pts.T
            model.mesh(self.pt(u, y, high), f, finish, pts)
            if ends:
                model.mesh(self.pt(u, y, low), f[:, ::-1], finish, pts)
            for loop in rings:
                u, y = np.vstack((loop, loop[0])).T
                model.sheet(self.pt(u, y, np.array([[low], [high]])), finish)

    def block(self, u, y, d, w, h, depth, finish):
        self.strip(box(u-w*.5, y-h*.5, u+w*.5, y+h*.5), d-depth*.5, d+depth*.5, finish)

    def rim(self, outer, inner, base, cap, finish):
        p = np.vstack((outer, outer[0]))
        q = np.vstack((inner, inner[0]))
        model.sheet(np.stack([self.pt(*p.T, base), self.pt(*q.T, cap)]), finish)

    def detail(self, outline, start, end, finish, side=OAK, centre=None, taper=.86):
        # An inclined return breaks the sharp outline of a carved relief.
        p = np.array(outline, float)
        origin = p.mean(axis=0) if centre is None else centre
        face = origin + (p - origin) * taper
        if not Polygon(p).exterior.is_ccw:
            p, face = p[::-1], face[::-1]
        self.rim(p, face, start, end, side)
        xy, f = triangulate([face])
        model.mesh(self.pt(*xy.T, end), f, finish, xy)

    def ribbon(self, knots, d, thickness, finish, sides=6):
        line = np.asarray(knots)
        model.rod(self.pt(*line.T, d), thickness, finish, sides)


def arch(x, base, top, w, rise, n=12):
    a = np.linspace(0., PI, n+1)
    return np.vstack([(x-w*.5, base), (x+w*.5, base),
                      np.column_stack((x + w*.5*np.cos(a), top-rise+rise*np.sin(a)))])


def lancet(frame, x, base, top, w, relief, glass, *, rise=None, moulding=OAK,
           centre=False, face=0., border=.74, n=12):
    """Recess with bevelled shoulders, a dark inset, and luminous glass."""
    a = w * .47 if rise is None else rise
    outer = arch(x, base, top, w, a, n)
    inner = arch(x, base+border, top-border, w-2.*border, a-border*.6, n)
    pane = arch(x, base+border*1.5, top-border*1.5, w-3.*border, a-border, n)
    frame.rim(outer, inner, face+.09, face-relief+.31, moulding)
    frame.rim(inner, pane, face-relief+.31, face-relief, FRAME)
    verts, indices = triangulate([pane])
    frame_h = top-base
    tex = (verts-[x, base]) / [w, frame_h]
    model.mesh(frame.pt(*verts.T, face-relief), indices, glass, tex)
    if centre:
        frame.block(x, base+.46*frame_h, face-relief+.12, .58, frame_h*.89, .69, FRAME)
    return Polygon(outer)



# Terrace edges, the low western portal and corresponding side portals.
DECK = 43.5
EAST = 156.
EXTENT = 181.


def doorway(f, x, y, width, height, d, timber=OAK):
    w = width*.5
    spring = y + height*.77
    for s in (-1, 1):
        a = np.array([(0., y+.44), (w-.38, y+.44),
                      (w-.38, spring-height*.058), (.7*w, spring-.036*height),
                      (.0, spring+.046*height)]) * [s, 1.]
        a[:, 0] += x
        f.detail(a, d-.3, d+.34, timber, SHADE, taper=.973)
        q = np.array([(.08*w, y+.18*height), (.3*w, y+.12*height),
                      (.86*w, y+.1*height), (.87*w, y+.18*height),
                      (.5*w, y+.195*height), (.065*w, y+.35*height)]) * [s, 1.]
        q[:, 0] += x
        f.detail(q, d+.33, d+.69, RIB, OAK)
        f.block(x+s*.67, y+height*.391, d+.812, .52, height*.153, .61, COPPER)
    f.block(x, y+height*.4, d+.46, .5, height*.8, .41, FRAME)


def entry(f, width, y=0., top=42.6, side=False):
    area = box(-width*.5, y, width*.5, top)
    for j in [-1, 0, 1]:
        x = 21.6*j
        w = 12.94 if j else 21.4
        h = (30.1 if j else 35.12) + y
        glass = GREY if j else NIGHT
        area = area.difference(lancet(f, x, y+.38, h, w, 4.39, glass, rise=6.1 if j else 7.2,
                                      moulding=CONCRETE, border=.84))
        if j:
            f.block(x, y+14., -3.2, w-1.02, 1., .83, OAK)
            f.block(x, y+6.3, -3.18, w-1.36, 12.7, .89, OAK)
        else:
            doorway(f, x, y, 18.85, h-y, -3.86)
    f.strip(area, -5.13, 0., CONCRETE, False)
    # Single deeply scooped lintel over the three openings.
    f.detail(mirrored([(0, 38.48), (22, 35.74), (29, 33.49), (34, 29.31),
                       (36.45, 23.), (38., 23.), (37.83, 40.22)]) + [(0, 41.11)],
             .04, 2.8, CAP, BASE, (0., 31.), .978)
    for j in (1, -1):
        f.detail(np.array([[34., 1.], [36.1, 32.], [40., 38.], [44., 40.],
                           [43., 30.], [40., 2.]]) * [j, 1.], .12, 2.41, CAP, BASE)
    for j in range(2 if not side else 1):
        f.block(0., .42+.78*j, 1.4-j*1.05, 66.-j*3., .84, 6.24-j*.38, CAP)


def triplet(f, width, base, height, finish=CONCRETE, span=16.6, upper=False):
    area = box(-width*.5, base, width*.5, base+height)
    for k in [-1, 0, 1]:
        x = k * span
        w = (7.14 if k else 12.64) * (1.11 if upper else 1.)
        a = base + (7.67 if upper else 9.23)
        h = base + height - (8.05 if not k else 12.4)
        if height < 33.:
            a = base + 5.63
            h = base + height - 5.1 - 2.87*abs(k)
        area = area.difference(lancet(f, x, a, h, w, 2.53, WHITE if upper else GREY,
                                      border=.54, rise=w*.44, moulding=OAK if upper else BASE,
                                      centre=k==0))
        f.block(x, h-w*.52, -2.07, w-.68, .58, .47, FRAME)
        f.block(x, a-.65, .24, w+1.35, 1.29, 1.83, RIB if upper else CAP)
    f.strip(area, -3.1, 0., finish, False)


def terrace():
    # Straight walling between each pair of concrete returns, with three
    # recessed windows per bay. The parapet follows the lobed plan of the hill.
    half = [(-274., 45.), (-274., 70.), (-258., 82.), (-235., 97.),
            (-225., 99.), (-205., 99.), (-188., 101.), (-172., 107.),
            (-159., 114.), (-143., 131.), (-131., 144.), (-121., 152.),
            (-105., 162.), (-89., 170.), (-36., 186.), (24., 194.),
            (30., 196.), (35., 204.), (37., 227.), (44., 251.), (53., 273.),
            (66., 275.), (154., 275.), (165., 272.), (176., 252.),
            (183., 231.), (184., 174.), (170., 162.), (156., 142.)]
    plan = half + [(x, -z) for x, z in half[::-1]]
    for a, b in zip(plan, plan[1:] + [plan[0]]):
        x, z = np.mean([a, b], axis=0)
        dx, dz = np.subtract(b, a)
        width = np.hypot(dx, dz)
        f = Face(x, z, -dz, dx)
        if width > 80. and (x < -270. or abs(z) > 274.):
            entry(f, width, side=x>0.)
        elif (abs(z)>161. and x<2. and width>51.) or (x>183. and width>50.):
            triplet(f, width, 0., 42.6)
        else:
            f.block(0., 21.23, -1.27, width+.16, 42.57, 2.54, CONCRETE)
    poly = Polygon(plan)
    model.solid(poly.buffer(.73, quad_segs=2), -.01, .71, BASE)
    for s in (-1, 1):
        # The projecting curved stair towers at either side of the lower
        # west entrance interrupt both courses of the terrace moulding.
        a = np.linspace(0., 2.*PI, 30, endpoint=False)
        x, z = -268.7, 61.81*s
        tower = Polygon(np.column_stack((x+22.1*np.cos(a), z+18.62*np.sin(a))))
        model.solid(tower, .0, 42.84, CONCRETE)
        poly = poly.union(tower)
    # Cut the exhibition board to the combined outline of the terrace and
    # the lower half-ring of the stage. The darker rim is a real thin inlay.
    alpha = np.deg2rad(np.arange(-90.,91.,20.))
    east = np.column_stack((EAST+EXTENT*np.cos(alpha),EXTENT*np.sin(alpha)))
    footprint = poly.union(Polygon(east))
    board = box(23.-1.953/SIZE,-1.59/SIZE,23.+1.953/SIZE,1.59/SIZE).buffer(13.,quad_segs=6)
    model.field(board, footprint.buffer(-.36,quad_segs=2), .436, SURROUND)
    model.solid(board.buffer(.79).difference(board), .032, .472, COPPER)
    # The middle of the terrace lies under the building. Remove this part
    # from the high-resolution top, leaving the lower slab intact.
    a = np.linspace(0.,2.*PI,66,endpoint=False)
    hall = Polygon(np.column_stack((121.*np.cos(a),121.*np.sin(a))))
    apron = poly.buffer(-2.29,quad_segs=2)
    model.field(apron.difference(hall), apron, DECK, LINEN)
    for low, high, inset, finish in [(38.83, 40.15, 1.2, BASE),
                                      (40.15, 42.99, 2., CAP),
                                      (42.99, 44.12, 1.07, BASE),
                                      (44.12, 51.63, .9, CONCRETE),
                                      (51.63, 53.51, 1.94, CAP),
                                      (53.51, 54.13, 1.29, BASE)]:
        outer = poly.buffer(inset, quad_segs=2)
        if high > DECK:
            outer = outer.difference(poly.buffer(-2.42, quad_segs=2))
        model.solid(outer, low, high, finish)
    # Four concrete webs mark the junction of the window bays.
    for s in (-1., 1.):
        for x, z, angle in [(-88.5,170.,-21), (-36.,186.,-12.5), (23.8,194.,-3)]:
            f = Face(x, s*z, sin(radians(angle)), s*cos(radians(angle)))
            f.detail([(-1.38,.02), (1.38,.02), (2.02,35.8),
                      (4.52,39.7), (-4.52,39.7), (-2.02,35.8)], -.03, 1.95, CAP, CONCRETE)


# Both domes share a sphere-centre height. Clipping the meridians to the
# common chord prevents an overlap seam at the copper valley between them.
CENTRE = 121.
LARGE, SMALL = 136., 95.4
VALLEY = (EAST**2 + LARGE**2 - SMALL**2) / (2.*EAST)


def bowl(x, r, y, arc, n):
    half = (VALLEY-x) * arc
    clip = np.arccos(np.minimum(1., half / np.maximum(.001, r)))
    angle = clip + np.linspace(0.,1.,n+1)[None,:] * (2.*PI - 2.*clip)
    return xyz(x+r*np.cos(angle)*arc, y, r*np.sin(angle)*arc), angle


def dome(x, radius):
    side = 1 if x==0 else -1
    n = 120 if x==0 else 96
    heel = acos((132.-CENTRE)/radius)
    chord = abs(VALLEY-x)
    knee = np.arcsin(chord/radius)
    # Set out the diamond slate in bands, so units at the crown do not
    # pinch down to needles. A thin open annulus sits at each summit.
    collar = .076
    bands = np.unique(np.r_[collar, .21, .449, .82, knee, 1.12, heel])
    for a, b in zip(bands[:-1], bands[1:]):
        count = max(2, int(np.ceil((b-a)*26.)))
        t = np.linspace(.0,1.,count+1)[:, None]
        p = a + (b-a)*(t**2 if np.isclose(a,knee) else t)
        ring, angle = bowl(x,radius*np.sin(p),CENTRE+radius*np.cos(p),side,n)
        tiles = round(2*PI*radius*sin((a+b)*.5)/4.7)
        chart = np.stack((angle*tiles/(2*PI), np.broadcast_to((p-heel)*radius*.25,angle.shape)), axis=2)
        model.sheet(ring, ROOF, chart)
    rad = radius*sin(heel)
    lip = np.array([(-4.,124.2), (1.9,124.6), (2.1,125.82), (3.45,126.93),
                    (3.81,128.39), (3.72,129.48), (2.36,130.04), (2.42,130.8),
                    (1.32,131.9), (0.,132.)])
    for k, finish in enumerate((SHADE, OAK, RIB, OAK, SHADE, COPPER, ZINC, ZINC, LEAD)):
        p, _ = bowl(x,rad+lip[k:k+2,:1],lip[k:k+2,1:],side,n)
        model.sheet(p, finish, back=True)
    brim = radius*sin(collar)
    cap = CENTRE+radius*cos(collar)
    section = np.array([(1.02,0),(.95,.82),(.79,1.26),(.66,1.24),(.61,.86),
                        (.597,.29),(.06,.32),(.001,.31)])
    for k, finish in enumerate((ZINC, ZINC, LEAD, FRAME, NIGHT, NIGHT, NIGHT)):
        ring,_ = bowl(x,brim*section[k:k+2,:1], cap+section[k:k+2,1:], side,42)
        model.sheet(ring,finish,back=True)


def roofs():
    dome(0., LARGE)
    dome(EAST, SMALL)
    arc = np.linspace(-1.4384, 1.4384, 61)
    r = (LARGE**2-VALLEY**2)**.5
    model.rod(xyz(VALLEY, CENTRE + r*np.cos(arc), r*np.sin(arc)), 1.15, ZINC)
    # The portion of the small dome visible above the storage roof.
    a = np.linspace(-1.73,1.73,61)
    model.sheet(xyz(EAST+94.*np.cos(a), np.array([[104.],[126.]]), 94.*np.sin(a)), SHINGLE, back=True)
    # East half-ring, low and sweeping, pierced at its crown by the small dome.
    profile = curve([(91.1,116.1), (103.,115.), (125.,112.02), (151.,106.65),
                     (170.,99.84), (180.7,92.65), (186.,85.62), (187.5,83.12)], 4)
    a = np.linspace(-PI/2,PI/2,89)[None,:]
    r = profile[:,0:1]
    hood = np.exp(-np.power(a/.169, 4)) * np.clip((r-118.)/68.,0.,1.)**1.8
    t = r + hood*4.5
    cap = xyz(EAST+t*np.cos(a), profile[:,1:]+4.8*hood, t*np.sin(a))
    chart = np.stack((a*32.+r*0., -r*.23+0.*a), axis=2)
    model.sheet(cap, ROOF, chart)
    model.sheet(np.stack((cap[-1],cap[-1]-UP*2.1)), ZINC)
    model.sheet(np.stack((cap[-1]-UP*2.1, xyz(EAST+176.*np.cos(a[0]),81.,176.*np.sin(a[0]))),0), SHADE)
    model.rod(cap[-1]-UP*2.01,.72,LEAD)



def hub_pier(f):
    """Angular posts between window groups. Their broad heads feed the hoods."""
    # Course changes are separate rings, centred on the darker arris.
    outline = np.array([[-1,-.61],[-1,.21],[-.67,.6],[0,1.],
                        [.67,.6],[1,.21],[1,-.61],[-1,-.61]])
    levels = [(45.,5.6,6.3),(50.,5.1,6.3),(54.,4.6,5.1),(58.,2.91,4.26),
              (91.3,3.66,4.36),(96.2,5.61,6.35),(101.,7.42,8.52),
              (106.,5.76,7.16),(114.,4.19,4.64),(124.9,5.4,4.24)]
    curves = np.stack([f.pt(outline[:,0]*w, y, outline[:,1]*d) for y,w,d in levels])
    for j in range(len(curves)-1):
        model.sheet(curves[j:j+2], [BASE, CAP, RIB, CEDAR, EDGE, RIB, OAK, CEDAR, CEDAR][j])
    f.detail([(-4.7,52.1),(0,58.),(4.7,52.1),(0.,48.9)],3.33,6.51,EDGE,OAK,taper=.27)


def crest(f, y, span, courses):
    """Fold a solid relief through its upper and lower arrises (GA 289, 10/14)."""
    scale = span/42.
    # Each stop gives x,y on the upper and lower outline and the forward throw.
    for j, stops in enumerate(courses):
        out_x, out_y, in_x, in_y, depth = curve(stops, 3, .82).T*scale
        for sign in (-1.,1.):
            cut = []
            for u,d in [(0.,-.27),(.083,.54),(.287,.94),(.66,1.),(.92,.71),(1.,-.28)]:
                x = sign*(in_x + (out_x-in_x)*u)
                h = y + in_y + (out_y-in_y)*u
                cut.append(f.pt(x,h,depth*d))
            # The last section sinks into the facade, the first meets its
            # opposite at the centre or resolves into a tapered tip.
            for k, finish in enumerate([SHADE, OAK, RIB, EDGE if j else RIB, CEDAR]):
                model.sheet(np.stack(cut[k:k+2]), finish, back=sign<0)


def carving(f, y, span, version=0):
    if version == 0:
        # The dividing blade between the two curling hoods runs down to a
        # third, double-tipped shape just over the centre of the red window.
        crest(f,y,span,[
            [(2.26,8.6,2.76,4.51,.19), (3.61,9.93,4.12,4.66,3.13),
             (8.81,9.97,7.57,4.25,4.43), (15.21,8.39,11.59,2.51,5.71),
             (19.12,5.13,15.,-.43,5.43), (19.98,1.39,16.33,-1.25,3.67),
             (18.44,-1.93,17.21,-2.04,.01)],
            [(0.,1.76,0.,-3.31,4.71),(2.12,1.36,1.92,-3.93,5.63),
             (4.98,-1.2,5.71,-5.43,6.05),(7.41,-2.12,8.47,-5.82,5.36),
             (11.03,-1.29,11.48,-4.48,3.1),(12.51,.04,12.43,-1.01,.01)]
        ])
        return
    if version == 1:
        # North and south entrances. The two curls turn back under the
        # projecting fascia. The central chevron opens towards the doors.
        crest(f,y,span,[
            [(.0,9.84,.0,5.94,2.01), (5.01,10.12,5.22,6.11,2.92),
             (12.31,9.41,9.81,5.01,4.11), (17.63,7.55,13.04,2.12,5.54),
             (20.69,4.16,15.28,-1.54,6.74),(20.97,.18,17.79,-3.71,6.36),
             (19.2,-2.58,18.53,-3.62,3.32),(17.96,-2.66,17.71,-2.72,.01)],
            [(0.,6.93,0.,.28,6.47),(2.93,5.61,2.61,-.46,6.81),
             (7.49,2.07,6.39,-3.26,7.41), (11.14,-.12,9.72,-6.11,7.28),
             (12.45,-2.63,11.48,-6.42,4.53),(12.24,-4.51,12.01,-5.36,.01)]
        ])
        return
    # The angular tablet above a tall light in the great drum has a
    # recessed field between its outer fold and the projecting diamond.
    a = version-2.
    upper = [(0,7.72), (3.78,9.14), (10.3,8.2), (15.56,5.53),
             (17.9,.48), (16.12,-2.86), (14.2,-3.33), (14.,-.5),
             (10.39,3.68), (6.3,3.34-a*.29),(2.48,-1.83-a*.58),
             (1.82,-4.35),(.0,-2.24)]
    lower = mirrored([(0,.52),(4.12,-3.35),(6.98,-4.72),(10.2,-2.18-a*.44),
                      (9.85,-5.94-a*.33),(6.6,-8.54),(0.,-5.)])
    scale = span/42.
    for sign in (-1., 1.):
        shape = np.array(upper) * [sign*scale, scale] + [0., y]
        f.detail(shape, -.48, 5.35*scale, EDGE, OAK, taper=.93)
        if version in (2,3):
            diamond = np.array([[4.48,-.11],[8.15,2.07],[12.01,-.29],
                                [11.32,-4.32],[7.48,-6.24],[4.44,-3.62]])
            f.detail(diamond * [sign*scale,scale]+[0.,y-.25], .16, 3.35*scale, RIB, OAK, taper=.79)
    f.detail(np.array(lower) * scale+[0.,y], -.33, 5.98*scale, RIB, SHADE, taper=.876)


def auditorium():
    r = 132.
    # West to east: green over the auxiliary door, then blue, violet and
    # rose. The small scale glass reads primarily by reflection.
    dye = [('98a989','8fa18b'), ('778ea8','7b8da7'),
           ('91839d','937e98'), ('bd857a','bb8284')]
    angles = np.deg2rad([23.3,45.7,68.,90.3,112.6])
    stations = np.linspace(0,2.*PI,112,endpoint=False)
    model.solid(np.column_stack((124.*np.cos(stations),124.*np.sin(stations))),
                DECK-.4,127.8,SHINGLE)
    for side in [-1,1]:
        for j, a in enumerate(angles):
            nx, nz = -cos(a), side*sin(a)
            hub_pier(Face(r*nx,r*nz,nx,nz))
            if j==len(angles)-1:
                continue
            centre = (angles[j+1]+a)*.5
            width = 2. * r * np.sin(centre-a) + .12
            nx, nz = -cos(centre), side*sin(centre)
            d = r*cos(centre-a)
            f = Face(nx*d, nz*d, nx, nz)
            f.block(0.,47.5,-1.1,width,8.29,8.85,CONCRETE)
            f.block(0.,51.55,-.53,width,1.38,9.2,SHADE)
            f.block(0.,52.76,.41,width,1.58,6.91,RIB)
            pane = box(-width/2.,52.62,width/2.,125.91)
            for k in (-1,0,1):
                u = k*13.51
                tall = 94.18 if k else 99.13
                low = 55.64 if j else 53.4
                w = 10.33 if k else 13.79
                pane = pane.difference(lancet(f,u,low,tall,w,3.71,(dye[j][int(side>0)],GLASS),
                                      rise=5.55 if k else 6.62, moulding=RIB, border=.85))
                f.block(u,low-.52,-.43,w+1.96,1.08,5.29,OAK)
                if not j:
                    f.block(u,62.,-2.88,w-.81,17.7,.71,SHINGLE)
                    f.block(u,71.,-2.31,w-.38,1.23,1.42,OAK)
                    if not k:
                        doorway(f,0.,low-.63,12.2,22.45,-2.33)
            f.strip(pane, -5.31, 0., CEDAR)
            # The cowl projects just beyond the deep shadow line.
            back = arch(0.,104.65,121.11,41.64,13.6,16)
            f.detail(back,.05,.77,OAK,SHADE,taper=.984)
            carving(f,111.27,41.66,2+j)
            if not j:
                for step in range(6):
                    f.block(0.,DECK+.8+step*1.59,13.28-2.56*step,
                            33.3-step*1.15,1.65,2.69,CAP)
    # Side curtains of the projecting west corridor, seen beneath its roof.
    model.solid(box(-162.6,-34.,-111.1,34.), DECK-.21, 90., SHINGLE)
    model.solid(box(41.,-85.,117.,85.), DECK-.15, 98., SHINGLE)


def rear():
    # Ten-degree half bay either side of the fly door. Its upper leaves
    # are much taller than the pair in the concrete lower floor.
    step = radians(20.)
    radius = EXTENT*cos(step*.5)
    w = 2.*EXTENT*sin(step*.5)+.003
    for i in range(-4,5):
        a = step*i
        f = Face(EAST+radius*cos(a),radius*sin(a),cos(a),sin(a))
        if i:
            triplet(f, w, -.12, 28.2, span=13.78)
            triplet(f, w, 28.08, 54.45, SHINGLE, span=14.51, upper=True)
            f.block(w*.5-.9,54.85,-.74,2.97,53.71,3.1,RIB)
        else:
            f.block(0.,13.96,-.5,w,28.19,7.3,CONCRETE)
            f.block(0.,54.89,-.6,w,53.87,6.7,SHINGLE)
            f.block(0.,42.,2.11,22.04,84.,2.08,NIGHT)
            for s in [-1.,1.]:
                f.block(19.71*s,14.01,1.51,3.52,28.11,3.71,CONCRETE)
                f.block(19.71*s,54.86,1.51,3.52,53.63,3.71,SHINGLE)
                f.block(5.27*s,14.07,3.37,10.37,27.93,.53,FRAME)
                f.block(5.11*s,50.33,3.11,10.,45.28,1.33,SHADE)
                # Paired tall lights. Each has a rising lower edge cut
                # into the three nested arcs on the door leaves.
                pane = curve([(1.18,45.35),(1.39,52.92),(1.09,61.82),
                              (1.17,67.97),(2.21,69.83),(5.23,68.93),
                              (7.27,66.81),(7.69,55.4),(7.83,45.17),
                              (7.07,38.63),(5.28,37.77),(2.9,40.2)],3)
                f.detail(pane*[s,1.],3.82,4.03,('50443c',GLASS),NIGHT,taper=.978)
                for line in [[(.41,9.), (3.25,5.7), (7.,4.1), (9.71,3.48)],
                             [(.2,20.),(2.,17.6),(7.23,14.53),(9.4,14.24)],
                             [(.49,26.7),(5.37,25.7),(8.65,22.94),(9.66,20.)],
                             [(.79,37.),(3.9,31.74),(8.3,31.),(9.3,35.52)],
                             [(.98,40.),(4.39,34.91),(8.72,34.69),(9.21,39.18)],
                             [(.98,45.),(2.34,40.44),(6.83,37.05),(8.33,41.23)],
                             [(.86,61.),(6.12,58.93),(7.48,56.89),(8.36,50.72)]]:
                    f.ribbon(curve(line,4)*[s,1.],4.24,.49,RIB,5)
                for j in range(3):
                    line = curve([(1.,77.-3*j),(6.4,78.-3*j),(14.5-j*2,76.-j*3),
                                  (17.7-3.1*j,71.-2.3*j),(10.34-1.1*j,60.-j*2)],5)
                    f.ribbon(line*[s,1.],3.71,.99 if j else 1.22,OAK)
            f.block(0.,52.91,4.31,.86,49.61,.87,OAK)
            f.block(0.,28.18,4.36,22.1,.72,1.46,LEAD)
        f.block(0.,80.82,-.27,w,2.36,5.78,OAK)
    # Conceal the back of the east annex at both approaches to the terrace.
    model.solid(box(146.,-169.,179.,169.),.16,83.,SHINGLE)



def barrel(f):
    # Each side canopy flares over the outer entrance and dips toward the
    # seam of the domes. Slate turns to sheet metal at the rolled eaves.
    # Cross-sections (half width, continuous roll, nose, forward projection).
    profile = [
               [0.,149.5,136.6,23.1], [16.,148.7,135.9,22.91],
               [25.,146.44,134.,22.2], [34.,140.47,129.5,21.1],
               [42.,128.23,122.68,19.52], [48.,111.9,115.06,17.1],
               [54.,103.91,111.15,15.37], [61.,101.91,108.3,11.14],
               [68.,101.81,106.7,4.3], [73.,103.78,107.81,-4.51]]
    half = curve(profile, 4, rounding=.95)
    u, regular, front, offset = np.vstack((half[:0:-1]*[-1.,1.,1.,1.], half)).T
    rolls = np.array([-160., -105., -94., -89., -74., -63., -57., -45., -35.,
                      -27., -21., -16., -11., -7., -3., -1., .0])
    v = rolls[:, None]
    w = np.clip(np.abs(u)/u.max(),0.,1.)**3
    k = np.exp(-((v+1.17)/18.)**2)
    # A broader zone of flashing is exposed towards the corners.
    thickness = 2.1 + 1.12*k + 1.09*w
    depth = v + offset*k + .93*k*k
    height = regular*(1.-k)+front*k + w*np.exp(-((v+22.)/12.5)**2)*3.76
    narrow = np.clip((-v-57.)/45.,0.,1.)
    roof = f.pt(u * (1. - .268*narrow*w), height, depth)
    along = np.r_[0., np.cumsum(np.linalg.norm(np.diff(roof[0], axis=0),axis=1))]
    chart = np.stack((along[None,:]*.23+0.*depth, np.broadcast_to(-depth*.244, depth.shape)),axis=2)
    model.sheet(roof[:-3], ROOF, chart[:-3], back=True)
    model.sheet(roof[-4:], ZINC, back=True)
    under = roof - thickness[:,:,None]*UP
    model.sheet(under,SHADE)
    model.sheet(np.stack((under[-1],roof[-1])),ZINC)
    model.rod(roof[-1],.671,COPPER)
    model.rod(under[-1],.64,LEAD)
    model.rod(roof[-4],.471,LEAD)
    for idx in (0,-1):
        brim = np.stack((roof[:,idx],under[:,idx]),axis=0)
        model.sheet(brim, ZINC, back=idx==0)
        model.rod(roof[:,idx],.63,LEAD)
    # Rectangular light in the crown of each cross-wing, visible from
    # above in the aerial photograph. Narrow rails anchor the glazing.
    f.block(0.,149.14,-49.3,22.8,2.77,39.1,LEAD)
    f.block(0.,150.36,-49.3,21.1,.84,37.9, GREY)
    for x in [-10.6,0.,10.6]:
        f.block(x,150.92,-49.3,.76,.82,38.83,ZINC)
    for i in range(6):
        f.block(0.,150.9,-68.38+i*7.61,21.75,.74,.66,ZINC)
    # The gable sits a short distance behind the curved fascia.
    inside = abs(u)<50.
    eave = list(zip(u[inside],np.minimum(regular,front)[inside]-1.43))
    gable = Polygon([(-eave[-1][0], DECK-.21), (eave[-1][0], DECK-.21)] + eave[::-1])
    f.strip(gable,-8.,-1.77,SHINGLE)


def shoulders(f, west):
    # Eight planes of each projecting buttress bend away under the eaves.
    for side in (-1,1):
        contour = np.array([[-1.,-.48],[-.93,.31],[-.41,.84],[.31,1.],
                            [.83,.7],[1.,.05],[.91,-.43],[-1.,-.48]])
        if west:
            levels = [(43.4,38.2,8.8,11.), (46.7,38.5,8.75,11.1),
                      (48.,38.5,7.49,9.6), (86.,38.1,7.86,11.1),
                      (93.,37.7,9.78,13.1), (99.1,37.,12.24,16.3),
                      (106.,36.48,12.17,17.9), (111.36,35.1,10.31,14.2),
                      (120.,33.1,7.61,9.26), (128.1,31.02,4.22,6.35)]
        else:
            levels = [(43.4,35.2,9.15,8.96), (46.4,35.2,9.13,8.96),
                      (53.,35.32,7.47,7.34), (84.66,35.61,7.07,7.04),
                      (88.2,35.14,8.19,9.16), (93.1,35.2,10.56,12.6),
                      (103.34,35.4,10.75,13.3), (112.4,36.61,12.1,10.55),
                      (119.05,35.24,8.23,9.81), (123.3,34.1,4.17,5.41)]
        cuts = np.stack([f.pt(side*(x+w*contour[:,0]), y, d*contour[:,1]-.75)
                         for y,x,w,d in levels])
        for j, finish in enumerate((BASE, RIB, CEDAR, RIB, EDGE, RIB, CEDAR, CEDAR, OAK)):
            model.sheet(cuts[j:j+2],finish,back=side<0)
        f.detail(np.array([(28.,44.), (29.,83.), (37.1,93.72), (44.6,84.01),
                           (44.5,43.49)])*[side,1.], -3.5, .08, CEDAR, OAK)


def west_roll(f):
    # The west eave is drawn as one skin. It runs down around the two
    # semicircular stair heads, then returns up to the green door jamb.
    # Each section gives the depth at the crown, the depth at the lip,
    # the half-span, and the height at the spring and crown.
    sections = curve([(-112.,-112.,43.,119.,152.),
                      (-90.,-88.,44.,116.,152.),
                      (-75.,-76.,54.,93.,151.73),
                      (-58.,-63.,66.,82.,151.51),
                      (-43.,-49.,76.1,75.13,151.43),
                      (-32.,-35.,82.3,73.46,151.),
                      (-22.,-21.,83.,73.29,150.8),
                      (-15.,-12.,81.7,74.,150.57),
                      (-8.,-5.,78.,81.84,150.22),
                      (2.,.21,74.9,94.11,149.87),
                      (12.,5.36,72.4,104.,148.88),
                      (22.,10.,69.72,109.44,146.67)],3,.89)
    middle, edge, half, low, top = np.split(sections,5,axis=1)
    t = np.linspace(-1.,1.,69)
    u = half*t
    # Shift the crown forward while turning the last course up a little.
    phase = np.clip((abs(t)-.094)/.893,.0,1.)
    amount = .5-.5*np.cos(PI*phase)
    amount = amount**1.29
    height = top + (low-top)*amount + 2.82*np.maximum(0.,(abs(t)-.879)/.121)**2
    depth = middle + (edge-middle)*abs(t)**2.3
    outer = f.pt(u,height,depth)
    uv = np.stack((t*27.+depth*.0,-depth*.226),axis=2)
    under = outer - (2.4+.53*abs(t))[None,:,None]*UP
    model.sheet(outer[:-3,3:-3],ROOF,uv[:-3,3:-3],back=True)
    model.sheet(outer[:-3,:4],ZINC,back=True)
    model.sheet(outer[:-3,-4:],ZINC,back=True)
    model.sheet(outer[-4:],ZINC,back=True)
    model.sheet(under,SHADE)
    model.rod(outer[-4],.43,LEAD)
    model.sheet(np.stack((under[-1],outer[-1])), ZINC)
    model.rod(outer[-1],.467,COPPER)
    model.rod(under[-1],.7,LEAD)
    for i in [0,-1]:
        model.sheet(np.stack((outer[:,i],under[:,i])),ZINC,back=i<0)
        model.rod(outer[:,i],.43,COPPER)
        model.rod(under[:,i],.67,LEAD)
        # Reveal set back into the roll. The side curves with the roof.
        rows = np.linspace(0.,1.,6)[:,None]
        x = sections[:20,2] * (.806-.15*(rows**2))
        d = (sections[:20,0]+sections[:20,1])*.5
        h = 55. + (sections[:20,3]-50.)*rows
        model.sheet(f.pt((-1. if i==0 else 1.)*x,h,d),SHINGLE,back=i<0)
    # The bulk behind the front. Its section falls away under the roof.
    wall = [(-28.,44.),(28.,44.), (28.,124.),(19.,135.),(-19.,135.),(-28.,124.)]
    f.strip(wall,-94.,-1.,SHINGLE)


def west_front():
    f = Face(-210.2,0.,-1.,0.)
    west_roll(f)
    for s in (-1.,1.):
        # The base follows the circular return only at the corners. One
        # uninterrupted swept hood over the paired stair windows covers
        # the joint with the main barrel without crossing the red panes.
        c = -186.
        a = np.linspace(0.,2.*PI,46,endpoint=False)
        plan = Polygon(np.column_stack((c+24.5*np.cos(a),s*39.5+31.*np.sin(a))))
        model.solid(plan,DECK-.39,71.74,SHINGLE)
        model.solid(plan.buffer(.56,quad_segs=2),DECK-.08,46.2,OAK)
        crest = curve([(38.,99.62,8.6),(44.,94.75,10.52),(51.,87.86,10.44),
                       (60.,80.78,8.67),(66.,77.13,5.81),(71.,75.08,2.14),
                       (75.,74.89,-4.72),(77.,74.36,-10.92)],4)
        u, y, d = crest.T
        v = np.linspace(0.,1.,10)[:,None]
        xx = (u-6.4*v)*s
        depth = d - (d+45.)*v
        h = y + 2.9*v - 3.*v*v
        lip = f.pt(xx,h,depth)
        chart = np.stack((xx*.247,depth*.257),axis=2)
        model.sheet(lip[2:],ROOF,chart[2:], back=s<0.)
        model.sheet(lip[:3],ZINC,back=s<0.)
        model.sheet(lip-2.*UP,SHADE,back=s>0.)
        model.sheet(np.stack((lip[0]-UP*2.,lip[0])),RIB,back=s<0)
        model.rod(lip[0],.61,LEAD)
        # Recessed, curved return over the sloping eyebrow windows.
        cove = lip[3].copy() - UP
        skirt = cove.copy()
        skirt[:,1] = 65.
        model.sheet(np.stack((skirt,cove)),SHINGLE,back=s<0)
        end = lip[:,-1]
        model.sheet(np.stack((end-UP*2.,end)),SHADE,back=s>0.)
        # A short wall rising above the stairs has two small windows.
        d = Face(-212.,54.81*s,-.964,.266*s)
        top = np.array([(-12.88,91.42),(-6.5,86.7),(0.,81.17),(5.,78.4),
                        (12.44,74.74),(12.44,44.),(-12.88,44.)])
        strip = Polygon(top*[s,1.])
        for i in [-1.,1.]:
            strip = strip.difference(lancet(d,i*5.44*s,49.74,63.76,7.96,2.19,
                                           WHITE,face=3.21, border=.61))
        d.strip(strip,-12.,3.21,CEDAR)
        d.ribbon(curve([(-11.63,69.1),(-5.2,70.34),(.52,69.71),
                        (9.,66.5),(12.63,62.16)],4)*[s,1.],3.84,1.3,RIB)
        d.block(0.,48.43,3.35,24.,2.7,2.91,OAK)
        d.block(0.,46.,2.,24.,4.4,5.23,RIB)
        wing = Face(-170.6,72.7*s,0.,s)
        # Sloping single entrance on the flank, set under the return.
        outer = np.array([(-15.,43.37), (12.45,43.37), (12.45,68.98),
                          (7.,70.52), (0.,70.48), (-15.,69.2)])*[s,1.]
        wall = Polygon(outer)
        wall = wall.difference(lancet(wing,0.,DECK+.38,63.92,13.88,2.23,WHITE,border=.72))
        wing.strip(wall,-14.,0.,CEDAR)
        doorway(wing,0.,DECK,12.69,17.1,-1.66)
        wing.ribbon(curve([(-10.1,63.5),(0.,66.11),(9.22,64.12)],4),.64,.92,RIB)
        wing.block(-6.7*s,45.03,.31,35.82,3.04,2.14,OAK)
        # Tail of the hood returns into the main drum.
        plan = Polygon(np.array([[-179.,30.],[-175.,67.],[-159.,69.],[-146.,59.],
                                 [-130.,47.],[-122.,31.],[-137.,23.]])*[1.,s])
        model.solid(plan,DECK-.34,71.6,SHINGLE)
    model.solid(box(-208.12,-37.,-133.,37.),DECK,91.42,SHINGLE)
    centre = Polygon(mirrored([(.0,147.87),(15.,147.44),(23.,144.27),
                               (27.,141.),(32.,136.48),(39.,126.82),(39.,43.)]))
    for j in [-1,0,1]:
        x = j*18.87
        w = 19.48 if not j else 12.39
        top = 103.53 if not j else 97.81
        centre = centre.difference(lancet(f,x,47.7,top,w,4.26,('ba776b',GLASS),rise=w*.465,
                                           border=1.,face=4.7,moulding=OAK))
        bar = np.linspace(-1.,1.,7)
        y = 62.86 + 2.23*(1.-bar**2) - 4.33*abs(j)
        f.ribbon(np.column_stack((x+bar*(w*.5-.57), y)),1.01,.86,RIB)
        f.block(x,51.24,1.05,w-1.,7.91,1.71,OAK)
    f.strip(centre,-1.97,4.7,CEDAR)
    f.block(0.,45.3,3.2,64.2,4.43,5.73,OAK)
    f.detail(mirrored([(0.,107.14),(21.,106.5),(26.3,109.4),(29.,118.91),
                       (25.46,125.),(16.,131.26),(.01,135.06)]), 4.71,5.09,CEDAR,SHINGLE)
    horns = Face(-215.14,0.,-1.,0.)
    carving(horns,118.7,59.74,0)
    shoulders(f,True)


def service_wing(s):
    origin = 108.54
    f = Face(origin,221.9*s,0.,s)
    barrel(f)
    model.solid(box(63.,min(214.*s,57.*s),153.54,max(214.*s,57.*s)),
                DECK-.05,102.6,SHINGLE)
    model.solid(box(76.,min(216.*s,57.*s),141.,max(216.*s,57.*s)),
                100.,124.,SHINGLE)
    gable = Polygon([(-45.,43.39),(45.,43.39),(45.,109.07),(37.,119.2),
                     (24.,129.3),(0.,132.86),(-24.,129.3),(-37.,119.2),(-45.,109.07)])
    for j in [-1,0,1]:
        x = j*19.17
        w = 19.01 if not j else 11.75
        low = 44.64 if not j else 51.98
        top = 74.35 if not j else 69.66
        gable = gable.difference(lancet(f,x,low,top,w,5.12,WHITE if j else NIGHT,
                                        border=1.,face=3.55,moulding=RIB))
        gable = gable.difference(lancet(f,x,81.22 if not j else 79.2,100. if not j else 94.31,
                                        w,5.12,WHITE,border=1.,face=3.55,moulding=RIB,centre=j==0))
        f.block(x,78.3 if not j else 77.62,2.86,w+1.77,1.83,3.37,RIB)
        if j:
            f.block(x,56.47,-1.36,w-2.05,1.07,.82,OAK)
    f.strip(gable,-2.16,3.55,CEDAR)
    doorway(f,0.,44.64,17.12,30.14,-1.19,RIB)
    for j in range(3):
        f.block(0.,43.89+.66*j,5.35-1.61*j,27.3-2.12*j,.69,5.98,CAP)
    shoulders(f,False)
    recess = Face(origin,(221.9+3.63)*s,0.,s)
    recess.detail(mirrored([(0.,106.11),(17.,99.23),(24.,100.6),(28.,108.7),
                             (24.7,117.1),(13.2,121.68),(.01,123.44)]), -.11,.67,SHINGLE,OAK)
    carving(recess,111.75,54.07,1)
    # Four pairs of service windows in wooden horseshoe mouldings.
    side = Face(62.71,0.,-1.,0.)
    qlo, qhi = sorted([s*108.,s*221.7])
    fields = box(qlo,43.13,qhi,102.43)
    for i in range(4):
        u = s*(126.81 + i*18.43)
        for j in range(2):
            y = 50.13 if j==0 else 77.09
            h = 20.51 if j==0 else 18.26
            fields = fields.difference(lancet(side,u,y,y+h,9.97,2.98, GREY,
                                              border=.779,face=3.05,moulding=RIB))
            a = np.linspace(-.94,PI+.94,23)
            for r, t, mat in [(7.34,1.416,OAK),(6.83,.74,EDGE)]:
                ring = np.column_stack((u+r*np.cos(a),y+h-4.4+np.sin(a)*(r+1.21)))
                side.ribbon(ring,4.26 if mat==OAK else 5.21,t,mat)
            side.block(u,y-1.13,4.1,12.3,1.78,4.52,RIB)
            side.block(u,y+h+2.57,4.51,1.94,3.2,2.38,RIB)
    side.strip(fields,-2.81,3.05,SHINGLE)
    side.block(s*164.,47.14,3.05,112.,1.23,2.88,OAK)
    for i in range(15):
        side.block(s*(116.+i*7.08),45.42,3.27,2.37,4.15,3.08,RIB)
    # Low arched stair return between wing and round storage area.
    back = Face(153.71,0.,1.,0.)
    x0,x1 = sorted((-s*219.,-s*100.))
    back.strip(box(x0,46.,x1,103.),-2.7,.0,SHINGLE)
    small = Face(162.12,197.6*s,0.,s)
    area = Polygon([(-12.,43.17), (12.,43.17), (12.,69.24),
                    (7.,74.82),(0.,78.86),(-12.,72.3)])
    for u in (-5.,5.):
        area = area.difference(lancet(small,u,55.55,68.07,6.72,2.61,WHITE,border=.63))
    small.strip(area,-42.,0.,CEDAR)
    crown = curve([(-15.,72.03),(-9.,76.72),(0.,79.81),(8.,76.9),(15.,72.64)],5)
    band = small.pt(crown[:,0],crown[:,1],np.array([[-35.],[2.07]]))
    model.sheet(band,ZINC,back=True)
    model.rod(band[-1],.96,LEAD)


def build(folder, rays):
    terrace()
    rear()
    auditorium()
    west_front()
    for sign in (-1.,1.):
        service_wing(sign)
    roofs()
    model.save(folder, rays)


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('folder', type=Path)
    parser.add_argument('--rays', type=int, default=40)
    options = parser.parse_args()
    build(options.folder, options.rays)
