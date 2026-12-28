"""Convert the supplied OAM vector paths into a closed, bevelled mesh.
Optional rebuild. Requires Python 3, NumPy and Shapely >= 2.1. The OBJ ships in art.
The designed paths use M/L/C/Z and a single common scale and translation, so
normalising the result to one metre cancels the common SVG transform.
"""
from collections import Counter
from math import cos, sin, pi
from pathlib import Path
import re
from xml.etree import ElementTree

import numpy as np
import shapely as sh
from shapely.affinity import affine_transform


ART = Path(__file__).resolve().parents[1] / "art"
SOURCE = ART / "oam.svg"
OUT = ART / "suites_oam.obj"
HALF_DEPTH = .023
BEVEL = .0058


def paths():
    for element in ElementTree.parse(SOURCE).iter():
        if not element.tag.endswith("path"):
            continue
        tokens = iter(re.findall(r"[A-Za-z]|-?[0-9]*\.?[0-9]+", element.attrib["d"]))
        part = sh.Polygon()
        def xy():
            return np.array([float(next(tokens)), -float(next(tokens))])
        for op in tokens:
            if op == "M":
                dots = [xy()]
            elif op == "L":
                dots.append(xy())
            elif op == "C":
                a, b, c, d = dots[-1], xy(), xy(), xy()
                for t in np.linspace(0, 1, 10)[1:]:
                    u = 1 - t
                    dots.append(a*u**3 + 3*b*u*u*t + 3*c*u*t*t + d*t**3)
            elif op == "Z":
                ring = sh.make_valid(sh.Polygon(dots))
                part = part.symmetric_difference(ring)
            else:
                raise ValueError(f"Unexpected SVG command {op}")
        yield part


shape = sh.union_all(list(paths()))
xmin, ymin, xmax, ymax = shape.bounds
s = 1 / (ymax - ymin)
shape = affine_transform(shape, [s, 0, 0, s, -(xmin+xmax)*s/2, -(ymin+ymax)*s/2])
shape = sh.set_precision(shape.simplify(.00018), .000001)
verts, norms, faces = {}, {}, []


def key(store, pt):
    coords = tuple(round(float(v), 7) for v in pt)
    return store.setdefault(coords, 1 + len(store))


def triangle(a, b, c):
    normal = np.cross(np.subtract(b, a), np.subtract(c, a))
    size = np.linalg.norm(normal)
    if size < 1e-15:
        raise ValueError("Zero area")
    vn = key(norms, normal / size)
    faces.append((key(verts, a), key(verts, b), key(verts, c), vn))


def flat_or_bevel(ring, contour, offset0, offset1):
    outer = set(tuple(row) for row in sh.get_coordinates(contour))
    for face in sh.get_parts(sh.constrained_delaunay_triangles(ring)):
        a, b, c = list(sh.orient_polygons(face).exterior.coords)[:3]
        front = [(x, y, offset0 if (x, y) in outer else offset1) for x, y in (a, b, c)]
        triangle(*front)
        triangle(*[(x, y, -z) for x, y, z in front[::-1]])


for part in sh.get_parts(sh.orient_polygons(shape)):
    if part.area <= 0:
        continue
    z = HALF_DEPTH - BEVEL
    for outline in [part.exterior, *part.interiors]:
        for a, b in zip(outline.coords, outline.coords[1:]):
            triangle((*a, -z), (*b, -z), (*b, z))
            triangle((*a, -z), (*b, z), (*a, z))
    prev = part
    for angle in (pi/4, pi/2):
        inset = sh.set_precision(sh.buffer(part, -BEVEL*(1-cos(angle)), quad_segs=3), .000001)
        z1 = HALF_DEPTH - BEVEL + BEVEL*sin(angle)
        flat_or_bevel(prev.difference(inset), prev, z, z1)
        prev, z = inset, z1
    flat_or_bevel(prev, prev, HALF_DEPTH, HALF_DEPTH)


# Opposite windings of every edge must pair off. Reject accidental open seams.
edges = Counter((u, v) for a, b, c, _ in faces for (u, v) in [(a, b), (b, c), (c, a)])
wrong = [(edge, n) for edge, n in edges.items() if n != 1 or edges[edge[::-1]] != 1]
assert not wrong, f"{len(wrong)} unpaired edges, including {wrong[:4]}"
with OUT.open("w", encoding="utf-8", newline="\n") as f:
    f.write("# OAM relief, 1 m high, front +Z, centred at the origin\no OAM\n")
    for pt in verts:
        f.write("v %.7f %.7f %.7f\n" % pt)
    for pt in norms:
        f.write("vn %.7f %.7f %.7f\n" % pt)
    for a, b, c, n in faces:
        f.write(f"f {a}//{n} {b}//{n} {c}//{n}\n")
print(OUT, len(verts), "vertices", len(faces), "closed triangles", shape.bounds)
