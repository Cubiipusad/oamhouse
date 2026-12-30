"""Materials and finishing for the hand-cut elm, authored in physical units.
The tile stores light/dark grain and two tool heights. Macro colour, laminae,
stain, carved relief and cavity shadows belong to the solid itself.
"""
from pathlib import Path
import numpy as np
from scipy.ndimage import map_coordinates
from scipy.spatial import cKDTree
from PIL import Image
from atelier import unit,smooth,bell,clamp
import argparse

TILE=1.53

def block(x,y,z,s=0.):
    # Lattice values are independent of batch size or order.
    m=np.sin(x*13.14928+y*182.1155+z*31.352+s*119.94)*45587.046235
    return 2.*(m-np.floor(m)) - 1.


def flow(x,y,z,s=0.):
    i,j,k=np.floor(x),np.floor(y),np.floor(z)
    a,b,c=smooth(0.,1.,x-i),smooth(0.,1.,y-j),smooth(0.,1.,z-k)
    def row(j0,k0):
        return (1.-a)*block(i,j0,k0,s)+a*block(i+1.,j0,k0,s)
    return (1.-c)*((1.-b)*row(j,k)+b*row(j+1,k))+c*((1.-b)*row(j,k+1)+b*row(j+1,k+1))


def tint(v):
    x,y,z=v.T
    # Bed faces across the entire block, including each of the projecting
    # wings. A few planks are discontinuous end-to-end. Widths are irregular.
    seed=np.random.default_rng(1922)
    joins=np.r_[0.,np.cumsum(seed.uniform(.084,.17,110))]
    plank=np.searchsorted(joins,np.maximum(y,0.),side='right')-1
    plank=np.clip(plank,0,len(joins)-2)
    knot=smooth(0.,.9,y)
    x0=x+.22*flow(x*.23,y*1.35,z*2.)+.64*block(plank,0.,0.,24.)
    cut=np.floor(x0/1.43)
    cross=np.floor((z+.23*block(cut,plank,1.37))/.67)
    patina=block(cut,plank,cross,2.)*.084+block(plank,cross,1.,4.)*.051
    y0=joins[plank]
    y1=joins[plank+1]
    dist=np.minimum(y-y0,y1-y)
    v0=flow(x*7.24,y*5.86,z*8.67,13.)
    brow=flow(x*2.27,y*3.4,z*2.15,5.)*.042+v0*.035
    g=flow(x*.91,y*42.,z*2.4,6.+plank*.093)*.053
    g+=flow(x*7.,y*31.,z*2.2,7.)*.02
    ridge=bell(dist/.0042)*(.092+.052*v0)
    years=flow(x*1.3,y*1.15,z*1.8,14.)
    light=1.+g+brow+patina-ridge+years*.077
    warm=patina*.5+.13*years+.091*v0
    return light,warm


def hew(v,n,info,labels):
    # Shallow changes in the actual mesh, approximately one to four mm.
    # Leave the bedding surface flat. Faces receive the very finest tools.
    x,y,z=v.T
    a=flow(x*4.,y*4.4,z*4.8,3.)
    b=flow(x*9.8,y*7.2,z*8.65,9.)
    w=flow(x*7.2,y*8.4,z*3.15,6.)
    p=xyzfield(x,y,z,a,b,w)
    # Gouges are longest on the flank pieces and the vertical block.
    # Carve by the lower envelope of the rounded cutting edge of each tool.
    q=xyzfield(x-.034,y+.014,z+.063,b,w,a)
    q[:,0]+=q[:,1]*.66
    q[:,2]+=q[:,0]*.23
    flute=cuts(p,[.061,.107,.084],.0098,1.6)
    short=cuts(q,[.036,.042,.047],.00385,5.5)
    depth=np.clip(.781*flute+.58*short-.00105,.0-.004,.006)
    depth+=(a*.00277+b*.00193+w*.00116)
    depth*=np.clip((info[:,1]-.12)*1.29,.07,1.12)
    # The direction of the long draw changes with the anatomical plane.
    # Keep the cuts short on the bridge and under the eyes and turn them up
    # along the cheeks. These are measurements in the actual solid, so the
    # chisel marks retain their depth when the model is rotated or exported.
    portrait=labels==11
    small=np.isin(labels,[21,24,31,42,43,52,54])
    arms=labels==10
    scale=np.ones(len(info))
    scale[np.isin(labels,[3,55])]=.16
    scale[arms]=.77
    scale[portrait]=.60
    scale[small]=.67
    depth*=scale
    depth+=.0019*w*(.5+info[:,1])*scale
    if portrait.any():
        xx,yy,zz=x[portrait],y[portrait],z[portrait]
        # Dull and bright transitions, from fishtail cuts on the jaw to
        # short chisel marks around the temple and the larger adze on hair.
        turn=.32*bell((yy-6.505)/.199)+.16
        hair=smooth(.3,.51,info[portrait,1])
        coords=np.c_[xx+.115*(yy-6.554)+.192*zz,
                     yy-turn*abs(xx-.56)+.081*zz,zz-.21*yy]
        coords+=.00617*np.c_[b[portrait],a[portrait],w[portrait]]
        blade=cuts(coords,[.018,.027,.03],.00274,10.)
        blade+=.000254*flow(xx*31.,yy*39.,zz*29.,13.)
        blade*=.491+.306*bell((yy-6.439)/.13)
        # Keep turns in the profile free of chatter.
        brow=smooth(.026,.049,abs(xx-.56))*smooth(.016,.036,abs(yy-6.586))
        blade*=.396+.72*brow
        depth[portrait]+=blade*(.694+.3*hair)
    if small.any():
        d=q[small]
        d[:,0]+=.019*np.sin(d[:,1]*14.)
        edge=cuts(d,[.019,.028,.024],.0035,12.67)
        depth[small]+=edge*.607
    if arms.any():
        # Progressively wider tool on the breast, with broken oblique
        # marks across the knee. Keep the tips of the digits distinct.
        xx,yy,zz=x[arms],y[arms],z[arms]
        run=smooth(4.19,5.3,yy)
        grain=np.c_[xx+.287*yy,yy-.32*xx,zz+.239*yy]
        grain+=.0087*np.c_[w[arms],a[arms],b[arms]]
        fine=cuts(grain,[.041,.058,.047],.00829,16.)
        depth[arms]+=fine*(.57+.24*run)
    # Tool softens at the bearing plane and at the perimeter of the stock.
    edge=smooth(.012,.071,y)*smooth(9.71,9.59,y)
    edge*=.08+.92*smooth(-1.26,-1.06,z)
    return n*(depth*edge)[:,None]


def xyzfield(x,y,z,a,b,c):
    return np.array([x+.029*a+.021*b+.05*y+.088*z,
                    y+.020*b+.027*c-.06*x+.142*z,
                    z+.036*c+.012*a+.094*x-.096*y]).T


def cuts(p,size,depth,j):
    # Nearest irregular tool paths. Work on an approximately cubical grid,
    # rounded at the bottom and meeting with a sharp arris.
    x,y,z=(p/np.array(size)).T
    i,jj,k=np.floor(x),np.floor(y),np.floor(z)
    d=np.full(len(p),3.)
    sx=np.where(x-i>.5,1.,-1.)
    sy=np.where(y-jj>.5,1.,-1.)
    sz=np.where(z-k>.5,1.,-1.)
    for a in (0,1):
        for b in (0,1):
            for c in (0,1):
                u,v,w=i+a*sx,jj+b*sy,k+c*sz
                dx=x-u-.5-.27*block(u,v,w,j)
                dy=y-v-.5-.21*block(u,v,w,j+3)
                dz=z-w-.5-.24*block(u,v,w,j+6)
                d=np.minimum(d,dx*dx+dy*dy+dz*dz+.033*block(u,v,w,j+9))
    return (np.minimum(.69,d)-.18)*depth


def tile(dest,res=2048):
    # A seamless cutting map. A different cap height and a twisted long
    # axis for each stroke prevent a geometrically repeating stipple.
    def field(w,h,x,y,order=3):
        noise=rng.normal(0.,1.,(h,w)).astype('f')
        return map_coordinates(noise,[y*h,x*w],order=order,mode='grid-wrap')
    def gouge(u,v,m,n,rough=.13):
        yy,xx=np.mgrid[:n,:m]
        ang=rng.normal(.0,.218,(n,m))
        length=rng.uniform(.71,1.39,(n,m))
        width=rng.uniform(.805,1.21,(n,m))
        flare=rng.uniform(-.21,.21,(n,m))
        slope=rng.uniform(-.123,.173,(n,m))
        adj=rng.uniform(-rough,rough,(n,m))
        a=xx+.5+rng.uniform(-.31,.31,(n,m))+.14*(yy%2)
        b=yy+.5+rng.uniform(-.28,.28,(n,m))
        arr=np.stack([a,b],-1).reshape(-1,2)
        tree=cKDTree(arr,boxsize=[m,n])
        st=np.stack([u%1.*m,v%1.*n],2).reshape(-1,2)
        d=np.empty(len(st),np.float32)
        ridge=np.empty_like(d)
        for start in range(0,len(st),120000):
            sl=slice(start,start+120000)
            points=st[sl]
            _,j=tree.query(points,k=7,workers=3)
            ds=points[:,None,:]-arr[j]
            ds-=np.round(ds/[m,n])*[m,n]
            dx,dy=ds.transpose(2,0,1)
            rx=dx+dy*ang.ravel()[j]
            ry=dy-dx*ang.ravel()[j]
            # A wider mouth as the blade leaves the cut. One edge can be
            # almost level while the other is a vertical step.
            hit=(rx*width.ravel()[j]*(1.+ry*flare.ravel()[j]))**2
            hit+=.64*(ry*length.ravel()[j])**2+adj.ravel()[j]+ry*slope.ravel()[j]
            hit=np.partition(hit,1,axis=1)
            d[sl]=hit[:,0]
            ridge[sl]=hit[:,1]-hit[:,0]
        return d.reshape(u.shape),ridge.reshape(u.shape)
    rng=np.random.default_rng(27417)
    u,v=np.meshgrid(np.arange(res,dtype='f')/res,np.arange(res,dtype='f')/res)
    w=field(4,6,u,v)
    k=field(15,18,u,v)
    t=field(36,41,u,v)
    h=field(8,12,u,v)
    j=field(24,43,u,v)
    # Tool travels in families of overlapping cuts, much as in plate 10.
    s=u+.017*w+.0026*j+.012*h
    f=v+.020*h+.0029*k
    gouge1,seam1=gouge(s,f,85,59,.078)
    gouge2,seam2=gouge(u+.009*w+.011*h+.003*k,v+.017*w+.0021*j,147,119,.044)
    gouge3,seam3=gouge(u+.012*w+.002*h+.00087*t,v+.025*h+.006*j,41,23,.063)
    pick=clamp(.31+.19*h+.24*w+.11*k)
    d1=np.minimum(.7,gouge1)*(.84-.28*pick)+.29*gouge2+.29*gouge3
    d2=np.minimum(.67,gouge3)*(.69+.19*pick)+.59*gouge1+.1*gouge2
    d1+=.036*k+.038*t+.025*w+.017*j
    d2+=.067*k+.045*t+.033*w+.031*j
    # Elm has interlocked, locally wavering grain, small elongated pores
    # and strong spring growth bands. Freckling survives the varnish.
    bend=field(3,7,u,v)*.011+field(6,26,u,v)*.003+field(31,76,u,v)*.00038
    axis=v+bend
    band=.5+.5*np.cos(axis*289.*np.pi*2.+1.74*field(5,36,u,v))
    fibre=field(56,1051,u,axis,1)
    ring=field(9,181,u,axis)
    lines=field(29,562,u+.021*t,axis,1)
    raw=rng.normal(size=u.shape).astype('f')
    pore=(field(504,1607,u,axis,1)*.6+.4*raw)
    holes=clamp((pore-1.06)*3.15)
    dark=band**5.6
    grain=.539+.042*w+.037*k+.034*t+.049*ring+.035*fibre+.035*lines+.028*raw
    grain-=.102*dark+.056*clamp((fibre-1.5)*2.)+.16*holes
    grain+=.032*bell(seam1/.021)
    fiberchip=.56+.062*fibre+.04*lines+.031*raw+.022*ring-.11*dark-.24*holes
    pixels=np.dstack([grain,.31+.66*d1*(.88+.35*pick),.3+.61*d2*(1.09-.26*pick),fiberchip])
    pixels=np.uint8(clamp(pixels)*255.+.5)
    dest.mkdir(parents=True,exist_ok=True)
    Image.fromarray(pixels).save(dest/'elm.png')
    print('Elm',res,'px',np.mean(pixels,axis=(0,1)),np.std(pixels,axis=(0,1)))


if __name__=='__main__':
    ap=argparse.ArgumentParser()
    ap.add_argument('destination',type=Path)
    ap.add_argument('--res',type=int,default=2048)
    op=ap.parse_args()
    tile(op.destination,op.res)
