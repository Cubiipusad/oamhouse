"""Rasterise Natural Earth vectors as channels used by the table's live shader.

Optional rebuild (Python 3, NumPy, Pillow). The project ships the generated data.
Input is Natural Earth's 1:50m Admin 0 country GeoJSON, public domain.
https://raw.githubusercontent.com/nvkelso/natural-earth-vector/master/geojson/ne_50m_admin_0_countries.geojson
https://www.naturalearthdata.com/about/terms-of-use/
"""
import json
from pathlib import Path
from sys import argv

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

size = (3072, 1536)
coverage = Image.new("L", size)
boundaries = Image.new("L", size)
land = ImageDraw.Draw(coverage)
borders = ImageDraw.Draw(boundaries)
for feature in json.loads(Path(argv[1]).read_text(encoding="utf-8"))["features"]:
    shape = feature["geometry"]
    paths = shape["coordinates"]
    if shape["type"] == "Polygon":
        paths = [paths]
    for polygon in paths:
        for ring in polygon:
            points = [((lon + 180) * size[0] / 360, (90 - lat) * size[1] / 180) for lon, lat in ring]
            if len(points) > 2:
                land.polygon(points, 255)
                borders.line(points, 255)

# R=land, G=territory edges, B=coastline and its halo.
mask = np.asarray(coverage.filter(ImageFilter.MaxFilter(3)), float)
inside = np.asarray(coverage.filter(ImageFilter.MinFilter(3)), float)
coast = Image.fromarray(np.uint8(mask - inside))
outline = sum(np.asarray(coast.filter(ImageFilter.GaussianBlur(sigma)), float) * weight
              for sigma, weight in [(0.4, 0.62), (2.3, 0.65), (9.0, 1.15)])
image = Image.merge("RGB", (coverage, boundaries, Image.fromarray(np.uint8(outline.clip(0, 255)))))
output = Path(__file__).resolve().parents[1] / "art" / "suites_earth.png"
image.save(output, optimize=True)
print("Downloaded cartographic vectors encoded in", output)
