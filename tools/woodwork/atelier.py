"""Modelling tools for the elm group. All surfaces are original geometry.

The working elevation has the head of the block at ordinate 24 and the sole
at 1421. X runs to the right, V down, and the last dimension is distance
forward from the sawn back of the block. Exported models are in metres.
"""
import numpy as np
from scipy.interpolate import CubicHermiteSpline, PchipInterpolator
from scipy.spatial.transform import Rotation
from scipy.spatial import cKDTree
from timber import unit, split_normals, write_mesh
from math import sin, cos, radians, pi

METRE = 9.70 / (1421. - 24.)
CENTER = np.array([425.,1421.,190.])
TAU = np.pi*2.

def clamp(x):
    return np.clip(x, 0., 1.)

def smooth(a,b,x):
    t = clamp((x-a)/(b-a))
    return t*t*(3.-2.*t)

def bell(d):
    return np.exp(-np.asarray(d)**2)

def gauss(x,y,cx,cy,rx,ry,skew=0.):
    return bell((x-cx)/rx)*bell((y-cy-(x-cx)*skew)/ry)

def spow(x,p):
    return np.sign(x)*np.power(np.abs(x),p)

def xyz(x,y,z):
    return np.stack(np.broadcast_arrays(x,y,z),axis=-1)

def path(points, div=4, ease=.82, close=False, dims=3):
    """Piecewise cubic with tangents defined separately for each tool pass.
    Chord length parametrization preserves narrow knots and the undercuts.
    """
    p=np.array(points,float)
    if div==1 or len(p)<2:
        return p
    ease=np.broadcast_to(ease,len(p))
    if close:
        p=np.concatenate([p[-1:],p,p[:2]],axis=0)
        ease=np.r_[ease[-1:],ease,ease[:2]]
    ds=np.linalg.norm(np.diff(p[:,:dims],axis=0),axis=1)
    t=np.r_[0.,np.cumsum(np.maximum(.00001,ds)**.62)]
    slope=np.gradient(p,t,axis=0)*ease[:,None]
    h=CubicHermiteSpline(t,p,slope)
    if close:
        t=t[1:-1]
    u=np.linspace(t[:-1],t[1:],div,endpoint=False).T.ravel()
    return h(u if close else np.r_[u,t[-1]])

def sections(ordinates, rows):
    a=np.asarray(rows,float)
    return PchipInterpolator(a[:,0],a[:,1:])(ordinates).T

def steps(v,div):
    return np.r_[np.linspace(v[:-1],v[1:],div,endpoint=False).T.ravel(),v[-1]]

def bridge(n,m,loop=True,ends=True):
    i=np.arange(n*m).reshape(n,m)
    a,b=i[:-1],i[1:]
    c,d=np.roll(i[:-1],-1,1),np.roll(i[1:],-1,1)
    pairs=np.stack([a,c,b,b,c,d],-1)
    if not loop:
        return pairs[:,:-1].reshape(-1,3)
    f=pairs.reshape(-1,3)
    if ends:
        for j,node in ((0,n*m),(-1,n*m+1)):
            cap=xyz(i[j],np.roll(i[j],-1),node)
            f=np.vstack([f,cap[:,::-1] if j==0 else cap])
    return f

class Body:
    def __init__(self,name,depth=1.,hue=0.,cut=.45):
        self.name=name
        self.depth=depth
        self.hue=hue
        self.cut=cut
        self.items=[]
        self.matrix=np.eye(3)
        self.origin=np.zeros(3)

    def place(self,anchor=(0.,0.,0.),target=(0.,0.,0.),scale=1.,euler=(0.,0.,0.)):
        e=Rotation.from_euler('xyz',euler,degrees=True)
        self.matrix=e.as_matrix()*np.asarray(scale)
        self.origin=np.asarray(target,float)-np.array(anchor)@self.matrix.T
        return self

    def local(self,vertices):
        return np.asarray(vertices) @ self.matrix.T+self.origin

    def raw(self,v,f,cut=None,crease=28.,hue=0.,closed=True):
        v=self.local(np.array(v).reshape(-1,3))
        f=np.array(f,int).reshape(-1,3)
        if closed:
            a,b,c=(v-v.mean(0))[f].transpose(1,0,2)
            if (np.cross(b-a,c-a)*a).sum()<0:
                f=f[:,::-1]
        cut=self.cut if cut is None else cut
        info=xyz(np.full(len(v),self.depth),np.broadcast_to(cut,len(v)),self.hue+hue)
        self.items.append([v,f,info,crease])
        return v

    def rings(self,p,ends=True,**kw):
        n,m=p.shape[:2]
        v=p.reshape(-1,3)
        if ends:
            v=np.vstack([v,p[0].mean(0),p[-1].mean(0)])
        return self.raw(v,bridge(n,m,ends=ends),**kw)

    def loft(self,contours,div=3,ease=.78,**kw):
        """Skin measured closed sections. Their planes need not be parallel."""
        a=np.asarray(contours,float)
        n,m=a.shape[:2]
        if div>1:
            sec=np.arange(n,dtype=float)
            slope=np.gradient(a,axis=0)*np.broadcast_to(ease,n)[:,None,None]
            a=CubicHermiteSpline(sec,a,slope)(steps(sec,div))
        return self.rings(a,**kw)

    def reed(self,knots,div=4,m=12,power=1.,ease=.86,front=(0.,0.,1.),angle=0.,
             profile=None,shape=None,**kw):
        """Swept, tapering solid. Each station is x, v, depth, half-width,
        half-thickness and optional section rotation in degrees. Use profile
        to specify the actual tool shape for a keel, hollow or asymmetric lip.
        """
        rows=np.array(knots,float)
        k=path(rows,div,ease)
        ctr=k[:,:3]
        tangent=unit(np.gradient(ctr,axis=0))
        h=np.cross(tangent,front)
        # Parallel transport at pole crossings.
        flat=np.linalg.norm(h,axis=1)
        if np.any(flat<.085):
            for j in np.flatnonzero(flat<.085):
                if j==0:
                    ref=h[np.argmax(flat)] if flat.max()>.085 else np.array([1.,0.,0.])
                else:
                    ref=h[j-1]
                h[j]=ref-tangent[j]*(ref@tangent[j])
        h=unit(h)
        jump=np.r_[False,(h[1:]*h[:-1]).sum(1)<0]
        h *= np.where(np.cumsum(jump)%2,-1.,1.)[:,None]
        up=unit(np.cross(h,tangent))
        w=k[:,3:4]
        d=k[:,4:5] if k.shape[1]>4 else w
        if profile is None:
            t=np.arange(m)*TAU/m
            u,p=spow(np.cos(t),power),spow(np.sin(t),power)
        else:
            u,p=np.array(profile,float).T
        a=np.deg2rad(k[:,5:6] if k.shape[1]>5 else angle)
        s=np.sin(a)
        c=np.cos(a)
        x=u*w*c-p*d*s
        z=p*d*c+u*w*s
        pts=ctr[:,None,:]+h[:,None,:]*x[:,:,None]+up[:,None,:]*z[:,:,None]
        if shape is not None:
            pts=shape(pts,k,u,p)
        return self.rings(pts,**kw)

    def post(self,rows,div=4,m=28,power=.78,shape=None,angles=None,**kw):
        """Turning with independent cross-sections. y, centre x, centre z,
        x radius, z radius, optional yaw, optional section squareness."""
        ys=steps(np.array(rows)[:,0],div)
        s=sections(ys,rows)
        x,z,rx,rz=s[:4,:,None]
        a=np.deg2rad(s[4,:,None]) if len(s)>4 else 0.
        e=s[5,:,None] if len(s)>5 else power
        t=np.arange(m)*TAU/m if angles is None else angles
        u=rx*spow(np.sin(t),e)
        v=rz*spow(np.cos(t),e)
        p=xyz(x+u*np.cos(a)-v*np.sin(a),ys[:,None],z+v*np.cos(a)+u*np.sin(a))
        if shape is not None:
            p=shape(p,ys[:,None],t[None,:])
        return self.rings(p,**kw)

    def nut(self,center,radius,rot=(0.,0.,0.),e=1.,m=20,n=12,shape=None,**kw):
        a=np.arange(m)*TAU/m
        b=np.linspace(-1.552,1.552,n)[:,None]
        p=spow(xyz(np.sin(a)*np.cos(b),np.sin(b),np.cos(a)*np.cos(b)),e)
        if shape is not None:
            p=shape(p)
        p=np.asarray(center)+(p*np.array(radius))@Rotation.from_euler('xyz',rot,degrees=True).as_matrix().T
        return self.rings(p,**kw)

    def slab(self,outline,z0,z1,edge=1.,**kw):
        """Sawn horizontal blocks. outline = list of (x, depth), then two
        ordinates, then edge radius; a flat chamfered profile stays planar."""
        outline=np.asarray(outline,float)
        mid=outline.mean(0)
        inset=outline-unit(outline-mid)*edge
        r=min(abs(z1-z0)*.3,edge)
        return self.rings(np.array([xyz(a[:,0],y,a[:,1]) for y,a in (
            (z0,inset),(z0+r,outline),(z1-r,outline),(z1,inset))]),**kw)

    def sheet(self,layers,div=4,ease=.82,thickness=3.,side=(0.,0.,-1.),**kw):
        """A carved and twisted blade, backed below each fingertip or flute.
        Each supplied line is a complete section across the blade."""
        rows=np.asarray(layers,float)
        rear=rows+np.asarray(side)*thickness
        return self.loft(np.concatenate((rows,rear[:,::-1]),1),div,ease,**kw)

    def gather(self):
        p,f,data=[],[],[]
        count=0
        for v,ids,c,crease in self.items:
            # Preserve groups split by the carver, weld within a tool pass.
            ids=ids[:,::-1]
            vp=(v-CENTER)*[METRE,-METRE,METRE]
            if len(vp)>0:
                p.append(vp)
                f.append(ids+count)
                data.append(c)
                count+=len(vp)
        return np.vstack(p),np.vstack(f),np.vstack(data)

    def build(self):
        # Batch by smooth angle, to split creases quickly even on small details.
        result=[]
        for ang in sorted(set(k[-1] for k in self.items)):
            batch=Body('batch')
            batch.items=[it for it in self.items if it[-1]==ang]
            v,f,c=batch.gather()
            i,f,n=split_normals(v,f,ang)
            result.append((v[i],f,n,c[i]))
        return join(result)

def join(chunks):
    offset=np.cumsum([0]+[len(v[0]) for v in chunks])
    v,_,n,c=map(np.vstack,zip(*chunks))
    f=np.vstack([ch[1]+start for ch,start in zip(chunks,offset)])
    return v,f,n,c

# Cross-cuts, from dull to sharp, for changing directions of the chisel.
BEAD=[(-1.,0.),(-.90,.60),(-.52,.91),(.06,1.),(.55,.92),(.94,.5),(1.,-.34),(.68,-1.),(-.78,-1.)]
KEEL=[(-1.,-.26),(-.93,.05),(-.42,.68),(.18,1.),(.26,.96),(.73,.48),(1.,-.22),(.83,-.75),(-.45,-1.),(-.92,-.71)]
EDGE=[(-1.,-.9),(-.98,.45),(-.62,.62),(.35,.98),(.69,1.),(.88,.84),(1.,.51),(.95,-.78),(.6,-1.),(-.7,-1.)]
HOOK=[(-1.,-.55),(-.96,-.08),(-.79,.21),(-.45,.31),(.14,.57),(.52,.96),(.63,1.),(.86,.79),(1.,.18),(.78,-.94),(.16,-1.),(-.68,-.97)]
SPUR=[(-1.,-.89),(-.98,-.26),(-.71,.28),(-.32,.88),(-.17,1.),(-.06,.96),(.11,.58),(.38,.21),(.74,-.08),(1.,-.19),(.97,-.83),(-.06,-1.)]

def fuse(name, stock, radius=.84, crease=30., iterations=6):
    """Fuse tool passes into one carved surface. Fair a narrow band around
    the joint only. Away from that band a deliberate crest keeps its edge.
    The blade and colour properties follow the embedded timber.
    """
    from manifold3d import Manifold, Mesh64, OpType
    from scipy.sparse import coo_matrix
    parts=[]
    for piece in stock:
        for v,f,c,_ in piece.items:
            m=Manifold(Mesh64(np.array(np.c_[v,c],order='C',dtype=float),
                              np.array(f,order='C',dtype=np.uint64)))
            if m.is_empty():
                raise ValueError('Open surface in '+piece.name+' '+str(m.status()))
            parts.append(m)
    group=Manifold.batch_boolean(parts,OpType.Add)
    if group.is_empty():
        raise ValueError('Could not join '+name+' '+str(group.status()))
    mesh=group.to_mesh64()
    pos=mesh.vert_properties
    f=mesh.tri_verts.astype(np.int32)
    v=pos[:,:3].copy()
    attrib=pos[:,3:].copy()
    weld=np.arange(len(v))
    seam=np.array(mesh.merge_to_vert,int)
    weld[np.array(mesh.merge_from_vert,int)]=seam
    if len(seam):
        sel=np.zeros(len(weld))
        np.add.at(sel,weld,1.)
        merged=np.zeros_like(attrib)
        np.add.at(merged,weld,attrib)
        attrib=merged/np.maximum(1,sel[:,None])
        f=weld[f]
        if radius:
            tree=cKDTree(v[seam])
            distance=tree.query(v,distance_upper_bound=radius*3.)[0]
            weight=smooth(radius*2.7,radius*.23,distance)[:,None]
            i=f.ravel()
            j=f[:,[1,2,0]].ravel()
            length=np.linalg.norm(v[i]-v[j],axis=1)
            val=(np.clip(length/radius,.11,3.)**-.91)*np.exp(-np.maximum(0.,length/radius-2.)*.55)
            rows=np.bincount(i,weights=val,minlength=len(v))
            val=val/np.maximum(rows[i],1.e-9)
            graph=coo_matrix((val,(i,j)),shape=(len(v),len(v))).tocsr()
            weight[rows<1.e-6]=0.
            orig=v.copy()
            for k in range(iterations):
                aim=graph @ v
                v0=v+weight*(aim-v)*.62
                shift=v0-orig
                v=orig+shift/np.maximum(1.,np.linalg.norm(shift,axis=1,keepdims=True)/radius)
                attrib+=weight*((graph @ attrib)-attrib)*.64
    keep,w=np.unique(f,return_inverse=True)
    out=Body(name)
    out.items=[(v[keep],w.reshape(f.shape),attrib[keep],crease)]
    return out
