"""Build machined wall lettering from Jost. Python 3, fonttools, shapely >= 2.1.
Run with a temporary JSON output path, then tools/cast.gd with the same path.
The finished game uses the compressed geometry in art/cast_letters.res.
"""
from pathlib import Path
import json
import sys
from string import ascii_uppercase, digits
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont
from fontTools.pens.basePen import BasePen
import shapely as sh

font = TTFont(Path(__file__).resolve().parents[1] / "art/Jost.ttf")
font = instantiateVariableFont(font, {"wght": 495})
cmap = font.getBestCmap()
glyphs = font.getGlyphSet()
cap = font["OS/2"].sCapHeight


class Contours(BasePen):
    def __init__(self):
        super().__init__(glyphs)
        self.polys = []

    def _moveTo(self, p):
        self.pts = [p]

    def _lineTo(self, p):
        self.pts.append(p)

    def _qCurveToOne(self, control, end):
        start = self.pts[-1]
        for i in range(1, 9):
            t = i / 8
            self.pts.append(tuple(a*(1-t)**2 + 2*b*(1-t)*t + c*t*t for a, b, c in zip(start, control, end)))

    def _closePath(self):
        if len(self.pts) > 2:
            xy = [(x / cap, y / cap) for x, y in self.pts]
            p = sh.Polygon(xy)
            self.polys.append((p.exterior.is_ccw, p.buffer(0)))

    def outline(self):
        # Overlapping contours of equal winding are one casting. The reverse
        # winding cuts out the counter in letters such as P, B and R.
        a, b = (sh.union_all([p for ccw, p in self.polys if ccw == winding]) for winding in (0, 1))
        return a.symmetric_difference(b).simplify(0.00056, preserve_topology=True)


def cast(outline):
    pts = []
    def emit(*points):
        for xyz in points:
            pts.extend(round(k, 6) for k in xyz)

    def cap_surface(shape, depth, front=True):
        for tri in sh.get_parts(sh.constrained_delaunay_triangles(shape)):
            coords = list(tri.exterior.coords)[:3]
            if tri.exterior.is_ccw == front:
                coords.reverse()
            emit(*[(x, y, depth(x, y)) for x, y in coords])

    inner = outline.buffer(-.008, join_style="mitre", mitre_limit=2)
    cap_surface(inner, lambda x, y: .075)
    cap_surface(outline - inner, lambda x, y: .075 if inner.boundary.distance(sh.Point(x,y)) < 1e-6 else .066)
    cap_surface(outline, lambda x, y: 0, False)
    for poly in sh.get_parts(sh.orient_polygons(outline)):
        for ring in (poly.exterior, *poly.interiors):
            for a, b in zip(ring.coords, list(ring.coords)[1:]):
                emit((*a,0), (*a,.066), (*b,0), (*b,0), (*a,.066), (*b,.066))
    return pts


letters = {}
for char in ascii_uppercase + digits + ".,&'/’+·–-()ÉÜÖÄ":
    if ord(char) not in cmap:
        continue
    g = glyphs[cmap[ord(char)]]
    c = Contours()
    g.draw(c)
    shape = c.outline()
    assert shape.is_valid and not shape.is_empty, char
    letters[char] = [g.width / cap, cast(shape)]

# Tracking on the large signs is deliberately wide. Correct only the
# optical gaps around crossbars and diagonals.
pairs = {s: -.068 for s in ["AT","VA","AV","WA","AW","TA","LT","LV","YA","AY","LY","FA","PA","AT","CA","OA","LA","VO","TO"]}
Path(sys.argv[1]).write_text(json.dumps({"glyphs":letters,"pairs":pairs}, separators=(",", ":")),encoding="utf8")
print("Made", len(letters), "metal letters")
