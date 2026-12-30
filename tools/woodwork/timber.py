"""Offline geometry for the Dornach timber. Y up, +Z toward the audience.
The small binary stream is read by the Godot packer, never by a player.
All modelling and lighting calculations are in physical space.
"""
from pathlib import Path
from math import pi
import numpy as np
from scipy.interpolate import CubicHermiteSpline, PchipInterpolator
from scipy.ndimage import maximum_filter
import struct


def unit(v):
    return v / np.maximum(1e-12, np.linalg.norm(v, axis=-1, keepdims=True))


def curve(knots, steps=5, rounding=.88):
    """Chord weighted Hermite curve, with an independent handle at each knot."""
    a = np.asarray(knots, float)
    if len(a) == 1:
        return a
    d = np.linalg.norm(np.diff(a[:, :2], axis=0), axis=1)
    t = np.cumsum(np.r_[0., np.maximum(.0001, d)**.52])
    handles = np.gradient(a, t, axis=0)
    handles[1:-1] *= np.broadcast_to(rounding, len(a))[1:-1, None]
    dense = np.r_[np.linspace(t[:-1], t[1:], steps, endpoint=False).T.ravel(), t[-1]]
    return CubicHermiteSpline(t, a, handles)(dense)


def split_normals(v, f, threshold, scale=(1, 1, 1)):
    # Smooth only within a tool face. Split vertices on ridges according to
    # the face angles at final aspect ratio, not at unit scale.
    p = v * scale
    a, b, c = p[f[:, 0]], p[f[:, 1]], p[f[:, 2]]
    raw = np.cross(b-a, c-a)
    valid = np.linalg.norm(raw, axis=1) > 1.e-11
    n = unit(raw[valid])
    f = f[valid]
    pwr = np.linalg.norm(raw[valid], axis=1)**.18
    ids = f.ravel().copy()
    face = np.repeat(n, 3, axis=0)
    weight = pwr.repeat(3)[:, None]
    def average():
        out = np.zeros((ids.max()+1, 3))
        np.add.at(out, ids, face * weight)
        return unit(out)
    normals = average()
    copy = np.arange(len(v))
    cutoff = np.cos(np.deg2rad(threshold))
    for _ in range(4):
        # Cluster the normals in each star around its most divergent plane.
        dots = np.einsum("ij,ij->i", normals[ids], face)
        if not np.any(dots < cutoff):
            break
        min_nd = np.full(len(copy), 1.01)
        np.minimum.at(min_nd, ids, dots)
        pick = np.zeros(len(copy), np.int64)
        at = np.where(dots == min_nd[ids])[0]
        pick[ids[at]] = at
        group = np.logical_and(min_nd[ids] < cutoff,
            np.einsum("ij,ij->i", face[pick[ids]], face) >= cutoff)
        extra, new = np.unique(ids[group], return_inverse=True)
        ids[group] = new + len(copy)
        copy = np.r_[copy, copy[extra]]
        normals = average()
    useful, new = np.unique(ids, return_inverse=True)
    return copy[useful], new.reshape(f.shape), unit(normals[useful]*scale)


def occlusion(v, f, n, blockers=None, count=40, res=440, extent=.65):
    """Cosine-weighted visibility in object space. Uses orthographic shadow
    buffers so even the back side of a lip receives contact shadows. The
    result is light independent. Only model-scale crevices affect the bake.
    """
    p = v.astype(np.float32)
    normals = n.astype(np.float32)
    lower, upper = p.min(axis=0), p.max(axis=0)
    origin = (lower+upper)*.5
    unit_size = np.linalg.norm(upper-lower)*1.03/(res-6)
    a, b, c = p[f[:, 0]], p[f[:, 1]], p[f[:, 2]]
    # Cut long triangles into samples, especially along straight bevels.
    spans = np.maximum.reduce([np.linalg.norm(b-a, axis=1), np.linalg.norm(c-b, axis=1), np.linalg.norm(a-c, axis=1)])
    samples = [p]
    for k in (1, 2, 3, 5, 8, 12):
        keep = (spans/unit_size > {1:2,2:4,3:6,5:12,8:20,12:42}[k])
        if not np.any(keep):
            break
        for i in range(k):
            for j in range(k-i):
                u, w = (i+.3)/k, (j+.3)/k
                samples.append(a[keep]*(1-u-w)+b[keep]*u+c[keep]*w)
    if blockers is not None:
        samples.extend(blockers(np.vstack(samples)))
    pts = np.ascontiguousarray((np.vstack(samples)-origin)/unit_size, dtype=np.float32)
    denom = np.zeros(len(p))
    lit = np.zeros(len(p))
    d = float(extent)/unit_size
    for j in range(count):
        z = (j+.5)/count*2.-1.
        t = j*2.3999632297
        sun = np.array([np.cos(t)*np.sqrt(1-z*z),z,np.sin(t)*np.sqrt(1-z*z)])
        u = unit(np.cross(sun,[0.,1.,0.]))
        axes = np.array([u, np.cross(sun,u), sun], np.float32)
        x, y, h = (pts @ axes.T).T
        x = (x+res*.5).astype(np.int32).clip(0,res-1)
        y = (y+res*.5).astype(np.int32).clip(0,res-1)
        idx = x + y*res
        nearest = np.full(res*res, -1.e4, np.float32)
        np.maximum.at(nearest, idx, h)
        nearest = maximum_filter(nearest.reshape(res,res), 3).ravel()
        ndl = np.maximum(0., normals @ axes[2])
        weight = ndl*(1.+.15*z)
        delta = nearest[idx[:len(p)]] - h[:len(p)] - (1.86/np.maximum(.15,ndl))
        shade = np.clip(delta*.58,0.,1.) * (1./(1.+(delta/d)**2))
        denom += weight
        lit += weight*shade
    return 1.-lit / np.maximum(denom,.001)


def write_mesh(path, v, f, n, colours, uv=None):
    # Godot front faces wind clockwise.
    path = Path(path)
    path.parent.mkdir(exist_ok=True, parents=True)
    assert v.shape == n.shape and colours.shape == (len(v),4)
    if uv is None:
        uv = v[:,:2]
    assert np.isfinite(v).all() and np.isfinite(n).all() and np.isfinite(colours).all()
    assert f.max() < len(v) and f.min() >= 0
    with path.open("wb") as out:
        out.write(struct.pack("<II",len(v),f.size))
        for col in (v,n,uv,colours):
            out.write(np.ascontiguousarray(col,dtype="<f4").tobytes())
        out.write(np.ascontiguousarray(f[:,::-1],dtype="<i4").tobytes())


class Stock:
    def __init__(self):
        self.vertices = []
        self.triangles = []
        self.info = []
        self.total = 0

    def add(self, v, f, info=1.):
        v = np.asarray(v).reshape(-1,3)
        f = np.asarray(f).reshape(-1,3)
        self.vertices.append(v)
        self.triangles.append(f+self.total)
        self.info.append(np.broadcast_to(np.ravel(info), len(v)))
        self.total += len(v)

    def grid(self, points, info=1., flip=False, wrap=False, ring=False):
        # Input indexed [row,col]. Faces follow col x row.
        n, m = points.shape[:2]
        cells = np.arange(n*m).reshape(n,m)
        if wrap:
            cells = np.c_[cells,cells[:,0]]
        if ring:
            cells = np.vstack((cells,cells[0]))
        a,b,c,d = cells[:-1,:-1],cells[:-1,1:],cells[1:,1:],cells[1:,:-1]
        faces = np.stack([a,b,c,a,c,d],axis=-1).reshape(-1,3)
        if flip:
            faces = faces[:,::-1]
        self.add(points,faces,info)

    def raw(self):
        return np.concatenate(self.vertices), np.concatenate(self.triangles), np.concatenate(self.info)
