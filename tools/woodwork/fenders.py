"""Upper aisle carved heating shields, shaped after GA 288 pl.26 and Fäth p.62.

The plate shows the lower-storey concrete version. The upper wooden family
is interpreted from that motif and Steiner's description of its variations.
"""
from pathlib import Path
import sys
import numpy as np
from scipy.interpolate import PchipInterpolator
from atelier import Body,fuse,clamp,smooth,bell,xyz
from timber import split_normals,write_mesh
from assembly import manifold,weld
from study import Bench


def guard(variation):
    b=Body('Fender')
    # Coordinates 370 by 292 from the near frontal Fäth plate. Front face,
    # short reverse chamfer, rear and underside are all part of the one cut.
    x=np.linspace(-165,165,138)
    q=abs(x[None,:])
    s=np.linspace(0.,1.,77)[:,None]
    height=PchipInterpolator([0.,23.,52.,86.,117.,137.,146.,165.],
        [291.,288.,279.,263.,251.,249.,254.,269.])(q)
    d=variation
    height=height-9.7*d*bell(q/50.)+d*5.7*bell((q-66.)/29.)
    sill=29.-.008*q+.62*np.sin(q*.081)
    y=sill+(height-sill)*s
    xx=np.broadcast_to(x,y.shape)
    # Crown and arris taper to meet in the inverted central fold.
    rim=209.+.482*q+.0027*q*q
    top=(18.+1.71*d)*smooth(rim-3.1,rim+3.1,y)*smooth(126.,36.,q)
    top+=.211*clamp((y-rim)/23.)*(y-rim)*smooth(109.,53.,q)
    top-=3.2*bell((y-rim+3.)/5.2)*smooth(108.,75.,q)
    crease=164.-12.*d+5.3*(q/164.)**2
    shield=.084*(y-119.)+.034*q
    shield+=7.4*(1.-bell((y-124.)/106.))
    shield+=.21*np.maximum(0,116.-y)*bell((q-50.)/19.)
    shield+=8.*np.exp(-abs((y-crease)/9.)**1.12)*smooth(37.,75.,q)
    shield+=10.2*bell((y-crease+2.)/15.)*smooth(93.,157.,q)
    # Twin acute diamonds. Their returns drop to ledges with a broad,
    # hollowed throat underneath and an oblique lip over the heat outlet.
    u=q-(51.2+3.81*d)
    point=(y-crease)
    c=clamp(1.-np.maximum(-point/23.+abs(u/46.),point/36.+abs(u/45.)))
    shield+=(47.-5.3*d)*c**.81
    shield+=14.2*bell((u-2.)/33.8)*bell(point/48.1)
    shield-=9.17*bell((point+26.)/8.1)*bell(u/34.6)
    shield+=6.3*bell((point+1.04)/3.7)*bell(u/43.)
    shield+=11.9*bell((u+1.)/24.)*bell((y-92.)/56.)
    z=shield+top+48.
    z-=4.33*smooth(.982,1.,s)+2.1*smooth(.044,0.,s)
    z-=.00064*q*q*bell((y-290.)/67.)
    z=np.maximum(z,17.)
    back=np.zeros_like(y)
    b.rings(np.concatenate([xyz(xx,y,z),xyz(xx[:,::-1],y[:,::-1],back)],axis=1))
    for side in (-1.,1.):
        f=side
        # Edges of the screen roll up to two little ears. In plan they
        # rake back over the ends of the heating pipes.
        b.post([(-2,148*f,18,31.41,44),(.2,148*f,18,31.99,44.51),
            (12,149*f,17,31.41,44.),(50,150*f,19,24.,38.),(87,154*f,19,20.,35.),
            (137,158*f,23,23.,41.),(159.-8*d,158*f,28,26.,53.),(172,159*f,27,26.,44.),
            (191,164*f,26,22.8,42.),(229,167*f,22,21.2,40.),(257,166*f,21,20.6,38.),
            (269,161*f,22,20.,35.),(282,157*f,20,18.54,33.),(287,154*f,17,13.,27.),
            (289,153.2*f,16,8.,22.)],m=29,div=4,power=.66)
        b.post([(-2,f*46.,21.,19.,41.),(.3,f*46.,21.,19.2,41.21),
                (7,f*46.,21.,19.,41.),(43,f*45.,24.,19.,42.),
                (84,f*47.,26.,18.,40.),(112,f*47.,31.,16.,45.),
                (127,f*48.,29.,13.,30.),(134,f*48.,29.,7.,14.)],m=22,div=5,power=.51)
    solid=fuse('Fender',[b],4.71,25.,12)
    v,f,a,_=solid.items[0]
    m=max(manifold(v,f,a).decompose(),key=lambda a:a.volume()).simplify(.287)
    v,f,_,_=weld(m)
    # Local centre at foot, width one, contact in front of the wall.
    v=(v-[0.,0.,-27.])*[1./378.,1./293.,.00304]
    ix,faces,n=split_normals(v,f,26.,scale=(1.61,1.1,1.))
    vv=v[ix]
    vis=Bench(vv*[1.61,1.1,1.],faces,n,np.ones((len(vv),3))).ao(112)
    x,y,z=vv.T
    stain=1.-.08*bell((y-.51)/.12)-.23*smooth(.194,.0,y)
    c=(.54+.445*vis)*stain
    return vv,faces,n,np.c_[c,c,c,np.ones(len(c))]


if __name__=='__main__':
    output=Path(sys.argv[1])
    for i in (0,1,2):
        v,f,n,c=guard(i*.65)
        print('Screen',i,len(v),'vertices',len(f),'faces',v.min(0),v.max(0))
        write_mesh(output/('shield%d.meshbin'%i),v,f,n,c)
