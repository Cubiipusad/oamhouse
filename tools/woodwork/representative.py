"""The Representative of Humanity. Central figure, face and asymmetric hands.
Head sections use the frontal photograph with profile depths taken separately.
Local ordinates follow the chin, mouth, wings of the nose, sockets and hairline.
"""
import numpy as np
from scipy.interpolate import PchipInterpolator
from atelier import (Body,xyz,unit,steps,sections,path,spow,bell,smooth,
                     clamp,gauss,TAU,KEEL,HOOK,EDGE,BEAD,SPUR)


def _head_surface(x,y):
    """Carve in the round, reserving the planes below the brow, at the
    corners of the mouth and across the jaw instead of rounding to spheres."""
    X=np.abs(x)
    right=smooth(-3,4,x)
    left=1-right
    def sweep(lead,points,width,gain,start=1.5):
        a,b=np.asarray(points).T
        q=lead
        d=PchipInterpolator(a,b)(np.clip(q,a[0],a[-1]))
        return gain*bell((y-d)/width)*smooth(a[0],a[0]+start,q)*smooth(a[-1],a[-1]-start,q)
    # The indentation on the observer's right turns twice. On the left the
    # large smooth plane rises to the bald temple with only a faint accent.
    z=-gauss(x,y,12,95,21,22)*2.7+gauss(x,y,-17,94,24,23,.04)*1.8
    z+=gauss(x,y,21,102,17,13)*3.0
    z+=sweep(x,[(-7,108),(-4,91),(2,84),(12,80),(24,81)],2.35,-1.43,5.)
    furrow=PchipInterpolator([69,82,91,102,111,116,123],[8,-7,-11,-11,-8,-5,0])(np.clip(y,69,123))
    z-=bell((x-furrow)/2.16)*smooth(74,91,y)*smooth(124,112,y)*2.6
    for groove,hi,wt in [
            ([(-5,107),(1,98),(10,94),(18,94),(27,96),(32,99)],2.2,2.6),
            ([(-1,111),(8,105),(19,105.5),(27,108),(33,108),(39,104)],2.1,2.56)]:
        z+=sweep(x,[(a,b-3.2) for a,b in groove],hi*1.63,wt*.5,4.)
        z+=sweep(x,groove,hi,-wt,4.)
    # The small difference in the two lids is very visible in the carved face.
    # Use the original prow crossing the eye sockets for the bridge of the nose.
    xx=X-(20.7-2.5*right)
    ey=y-(130.1-2.32*right)-.019*xx
    z-=12.16*bell(xx/17.9)*bell((ey+1.56)/10.4)
    z-=2.33*bell((xx+5)/12.)*bell((ey+3.4)/6.7)
    z+=1.54*bell(xx/14.)*bell((ey-8.1)/7.5)
    # The eyes are quite far forward in profile. The overhanging brow
    # casts the dark wedge above the upper lid in the photographs.
    z+=(2.05+3.43*left)*bell((xx+.12)/17.56)*bell(ey/7.88)
    span=10.3+1.04*right
    t=xx/span
    lid=np.maximum(0.,1.-np.abs(t)**1.85)
    top=-lid*(5.45-.72*right)+.151*xx+.26
    bottom=lid*(2.59+1.06*right)+.018*xx+.57
    eye=smooth(-1.12,-.71,t)*smooth(1.23,.69,t)
    # Inclined upper eyelid, angular lower ledge, and a shallow carved eye.
    z+=eye*clamp((ey-top+2.)/3.5)*clamp((bottom-ey+1.9)/3.4)*(3.02+1.85*lid)
    z-=eye*bell((ey-top)/.86)*2.92
    z+=eye*bell((ey-top+2.1)/1.63)*1.94
    z-=eye*bell((ey-bottom)/.83)*1.35
    z+=eye*bell((ey-bottom-1.42)/1.54)*2.11
    radius=np.sqrt(((xx+.85+.73*right)/(1.059-.064*right))**2+(ey+1.42+.158*right+.083*xx)**2)
    inside=smooth(top-.22,top+1.07,ey)*smooth(bottom+.35,bottom-.5,ey)
    z+=inside*(-1.38*bell((radius-3.157)/.91)+.369*bell(radius/2.47)-1.37*bell(radius/1.617))
    brow=ey+15.56-3.13*left-.013*xx**2-.267*xx
    z+=6.91*bell((brow+.91)/5.57)*bell((xx+2.)/22.28)-4.07*bell((brow-3.42)/2.22)*bell(xx/18.8)
    shadow=smooth(-19.,-10.,xx)*smooth(28.,10.,xx)
    z-=1.71*shadow*bell((brow-6.67)/4.87)
    z+=1.54*bell((brow-1.645)/1.36)*bell((xx+2.8)/16.4)
    # The near cheek turns up towards the short end of the lid, while
    # the other is a remarkably flat plane crossed by one bright ridge.
    z+=sweep(X,[(4.,141.),(11.6,146.),(22.,144.),(35.5,133.),(44.,131.)],2.64,1.81,7.)
    z-=sweep(X,[(3,121.5),(9,121),(16,121),(25,124),(32,127),(40,125)],1.5,.83,6.)
    z+=gauss(x,y,0,116,7,13)*3.
    # Narrow, planar nose. A long ridge runs all the way down to the tip.
    yn=np.clip(y+.43*X,109,172)
    line,width,prominence=sections(yn.reshape(-1),[
        [109.,-3.,7.4,0.],[116.,-.9,6.7,2.],[123.,0.,6.9,9.9],
        [134.,.45,7.8,14.5],[148.,.3,8.43,16.7],[158.,.25,9.21,17.93],
        [163.,.1,8.97,17.14], [167.,-.38,8.81,16.98],[169.,-.36,7.12,14.55],
        [170.8,-.23,6.59,7.94],[172.,0.,8.,0.]
    ]).reshape(3,*y.shape)
    dx=x-line
    inset=np.abs(dx)/width
    z+=np.maximum(0.,1.-np.power(inset,1.116))**1.034*prominence*.531
    z+=prominence*.469*bell(dx/(width*1.153))
    # Fortify the shelf below each eye. The rising bridge is a continuous
    # wedge at temple height; the root of the nose never caves in behind it.
    z+=1.08*bell((xx-4.)/16.5)*bell((ey-7.9)/11.3)
    z+=1.43*bell(x/9.1)*bell((y-130.)/12.4)
    z+=7.31*bell((X-9.86)/5.12)*bell((y-158.71+.63*(X-8.2))/5.65)
    z+=2.31*bell((X-10.89-1.08*right)/3.83)*bell((y-161.43+.62*(X-7.3))/4.43)
    z-=2.02*bell((X-13.25)/2.42)*bell((y-162.90+.81*(X-7.3))/6.29)
    z-=3.61*bell((X-9.37)/4.03)*bell((y-165.86+.76*(X-6.2))/1.75)
    z+=1.79*bell((X-3.)/4.92)*bell((y-168.28+.37*X)/4.23)
    z-=2.58*bell((y-172.26+.66*X)/1.73)*bell(x/12.)
    z+=3.1*bell(x/17.)*bell((y-176.)/10.3)
    # The main cheekbone is a slanted tool plane above the deeply inset lips.
    z+=1.78*bell((X-24.)/16.)*bell((y-146+.22*(X-26.))/12.6)
    z-=1.73*bell((X-28.)/14.8)*bell((y-162.+.18*(X-28.))/11.)
    z-=1.49*bell((y-154.-.71*(X-11.))/1.87)*smooth(9,14,X)*smooth(28.5,18.7,X)
    z-=.41*bell((X-(10.6+.38*(y-156.)))/3.1)*smooth(149,162,y)*smooth(184,174,y)
    # Philtrum and the hint of an uneven smile.
    z+=4.86*bell(x/19.2)*bell((y-179.45)/14.61)
    z-=1.66*bell((x+.16)/1.65)*smooth(168,173.5,y)*smooth(188,184,y)
    z+=.95*bell((X-3.27)/2.03)*bell((y-181)/6.38)
    line=185.16+.00324*X**2-.65*bell((X-5.98)/4.43)+.49*bell(x/2.61)-.021*x
    opening=smooth(22.+right*2.2,12.+right*3.8,X)
    z+=opening*(2.13*bell((y-line+2.2)/3.4)+4.05*bell((y-line-2.43)/3.14))
    z-=opening*(3.2*bell((y-line)/1.35)+2.04*bell((y-line-5.46)/2.92))
    z-=1.46*bell((X-17.98-1.36*right)/2.9)*bell((y-186.52)/2.22)
    z+=1.84*bell((X-11.11)/7.2)*bell((y-186)/8.65)
    z+=sweep(x,[(-17.,184.7),(-7.,184.31),(4.,183.84),(12.,184.25),(18.,185.21)],1.02,.56,1.7)
    z-=.85*opening*smooth(184.1,187.08,y)*smooth(196.2,190.1,y)
    z-=2.32*bell((y-193.-.14*x)/4.17)*bell(x/12.7)
    z+=1.987*bell((y-201.)/10.)*bell(x/15.21)
    z-=2.6*bell((X-21.-.18*(192.-y))/12.3)*bell((y-177.)/16.)
    return z


def head_form():
    head=Body("11_Central_profile",.992,.014,.27)
    head.place((0,130,0),(507.5,471,293),(.365,.391,.39),(-6.88,-7.4,-1.72))
    skull=[
        # y, centre, radius, forward, temple depth, back, squareness
        [44,1,1,9,7,4,.9],[47,0,19,34,5,-16,.9],
        [54,-.5,31,48,2,-31,.93],[63,-1,42,56,0,-47,.87],
        [74,-1,47.5,62,0,-55,.91],[89,-.7,51,67.7,0,-61,.93],
        [99,-.37,51.8,69.9,0,-61.6,.935],[110,.1,51.3,70.3,0,-60,.92],
        [117,.1,50.9,70.4,0,-58.6,.90],[122,.13,50.2,64.7,0,-57,.885],
        [127,.4,49.8,61.9,.5,-56,.84],[135,.6,49,58.2,1.5,-54,.82],
        [143,.5,47.7,56.4,2,-52,.825],[151,0,44.9,54.2,2,-49,.83],
        [157.8,0,42.6,53.75,3.5,-46,.84],[165.3,0,40.75,52.1,5.,-43.,.85],
        [171.9,0,38.9,51.57,6,-38,.89],[181.4,.3,35,51.8,8.,-26,.88],
        [186.8,.6,32.45,50.36,9.,-20,.87],[190.8,.66,30.25,47.3,11,-15,.88],
        [194.9,.7,28.5,46.64,14,-9,.87],[202,.69,22,46.46,19,4,.8],
        [206.2,.44,18,45.43,23,11,.72],[209.25,.54,13.29,44.33,25.88,18,.65],
        [210.95,.46,7.54,42.54,29,21.,.61],[211.75,.5,.85,33.3,32.74,31.,.71]]
    # More samples at the eyes, cut nostrils, mouth, folds and front profile.
    ys=np.unique(np.r_[steps(np.array(skull)[:,0],4),np.arange(74.,196.,.485)])
    cx,w,f,t,b,e=sections(ys,skull)[:,:,None]
    theta=np.r_[np.linspace(-np.pi,-1.0,31,endpoint=False),np.linspace(-1.,1.,208,endpoint=False),np.linspace(1.,np.pi,31,endpoint=False)]
    c=np.cos(theta)
    x=cx+w*np.sin(theta)
    z=t+np.where(c>0,(f-t)*spow(c,e),(t-b)*c)
    y=ys[:,None]+np.zeros_like(x)
    z+=_head_surface(x,y)*smooth(.13,.62,c)
    # slight plane on the jaw by ear and the raised temple.
    z+=smooth(.12,.51,c)*bell((np.abs(x)-41)/6)*bell((y-114)/12)*1.3
    # Connect the centre ridge with one draw of the blade down to the point.
    # Keep the centreline unwavering while retaining the two inclined sides.
    meridian=PchipInterpolator([113,117,127,143,158,165,168,169.3,170.6,172,174],
                             [77.38,77.21,75.29,73.03,72.49,72.53,71.91,70.5,63.,58.7,58.95])
    bias=bell(x/4.1)*smooth(109,115,y)*smooth(174,171,y)*smooth(.75,.95,c)
    z+=bias*(meridian(np.clip(y,113.,174.))-z)
    # Cut the small triangular planes on the underside of the nose.
    turn=.5+.5*smooth(0.,3.5,x)
    z+=1.781*bell((abs(x)-7.9)/5.5)*bell((y-162.82+.436*(abs(x)-6.))/3.6)*turn*smooth(.82,.97,c)
    z-=.916*bell((y-171.8+.639*abs(x))/1.56)*bell(x/9.48)*smooth(.76,.98,c)
    z+=.956*bell((y-172.49+.674*abs(x))/1.9)*bell(x/7.12)*smooth(.76,.98,c)
    z-=.683*bell((x+2.5)/2.6)*bell((y-177.5)/6.61)*smooth(.75,.98,c)
    # Asymmetric plane over the cheek, not an incised smile.
    z+=(.79*bell((x-33.)/9.)-1.1*bell((x+37.)/10.2))*bell((y-135.)/19.)*smooth(.48,.68,c)
    z-=.75*bell((y-184.4)/5.3)*bell((x-18.7)/8.)*smooth(.6,.9,c)
    z+=.56*bell((y-179.)/8.)*bell(x/11.)*smooth(.52,.67,c)
    # Slight lift and twist at the far temple.
    y=y-.25*bell((x+32.)/15.)*bell((y-125.)/13.)*smooth(.3,.6,c)
    head.rings(xyz(x,y,z),crease=29.)
    for s in [-1.,1.]:
        # A cupped pinna with hollow concha cut into the side, not a disc.
        t=np.arange(48)*TAU/48.
        ear=[]
        for a,h in [(.015,2.),(.27,2.4),(.51,5.3),(.65,7.4),(.78,8.5),(.90,8.1),(1.,6.),
                    (1.05,2.45),(.91,-3.),(.34,-10.)]:
            ys=136.1-16.15*np.cos(t)*a
            zs=8.97+8.86*np.sin(t)*a*(1.+.24*np.cos(t))-.296*(ys-134.)
            xs=47.35+.86*h+np.cos(t)*4.21*a-3.52*np.sin(t)*a-1.28*bell((ys-145)/5)
            xs-=4.44*bell((ys-136)/7.)*bell((zs-10.)/6.75)
            ear.append(xyz(s*xs,ys,zs))
        head.rings(np.array(ear),cut=.17,crease=33.)
        head.reed([[s*49,124,17,.4],[s*51,129,15,1.9],[s*50,134,16.9,2.44],
                   [s*50.6,138,13,1.89],[s*49,144,12,.6]],m=10,front=(s,0,.15))
        head.reed([[s*53,124,11,.2],[s*54,125,13.,1.52],[s*54,129,10,2.6],[s*51.2,135,7,1.67],
                   [s*52.,137,6,1.47],[s*51,141,7,.22]],m=9,front=(s,0,.5))
    return head

def locks():
    hair=Body("12_Central_mane",.937,.169,.733)
    hair.place((0,130,0),(507.5,471,293),(.365,.391,.39),(-6.88,-7.4,-1.72))
    # A wide swept surface, cut into a faceted cap and turning out to the
    # right. Local cross-cuts tie the broad upper plane into the neck.
    crown=[
        [[-55,107,-2],[-53,94,19],[-45,84,41],[-35,76,54],[-20,71,63],[-7,69,68],[.4,70,67],[6.,68.,68.],[15,70,66],[29,75,59],[43,84,49],[50,94,35],[59,113,4]],
        [[-59,98,-4],[-57,84,23],[-48,72,45],[-36,65,53],[-22,63,64],[-11,61,66],[-4,62,67],[6,58,65],[19,59,62],[31,66,56],[46,72,47],[55,86,32],[60,99,8]],
        [[-59,88,-7],[-55,74,17],[-43,60,31],[-37,55,43],[-24,53,50],[-12,51,51],[-1,50,52],[13,48,53],[26,52,50],[36,57,44],[48,64,36],[56,77,18],[64,94,-1]],
        [[-58,96,-34],[-57,66,-16],[-43,51,-2],[-33,44,10],[-23,43,20],[-14,40,19],[1,41,26],[11,41,24],[25,45,24],[35,51,18],[50,61,11],[61,81,-2],[72,106,-12]],
        [[-55,120,-47],[-55,80,-43],[-44,60,-39],[-31,51,-39],[-20,46,-30],[-12,46,-32],[-1,44,-26],[12,48,-22],[33,55,-19],[46,63,-24],[62,77,-29],[71,100,-35],[78,121,-28]],
        [[-56,133,-69],[-53,104,-64],[-44,93,-59],[-30,78,-56],[-19,72,-56],[-11,75,-57],[7,73,-55],[19,75,-52],[46,78,-52],[62,88,-57],[75,106,-54],[85,124,-52],[90,143,-48]],
        [[-51,154,-92],[-44,129,-88],[-33,112,-87],[-21,110,-95],[-6,106,-100],[10,103,-98],[26,103,-96],[46,106,-95],[65,115,-85],[84,129,-88],[93,139,-83],[100,150,-78],[109,159,-74]],
        [[-42,195,-137],[-34,170,-140],[-16,155,-138],[2,135,-137],[20,133,-140],[33,134,-139],[50,133,-138],[67,134,-140],[90,152,-141],[93,168,-142],[108,183,-136],[117,193,-133],[136,192,-139]]]
    # Extend the inner edge into the cranium instead of leaving a surface seam.
    cross=np.asarray(crown,float)
    # Flow of separate gouges over the crown and down behind the temple.
    # Give the hairline a true double cut with a raised peak off centre.
    cross[0,:,1]+=np.array([3,2,0,-1.5,-1.,1.25,.5,-1.9,.8,2.3,2,1.5,1])
    for i in range(3):
        cross[i,:,2]+=np.array([0,-2,0,.8,-.8,.3,.3,1.4,-.1,-.6,0.,1.,0.])
    # The white plaster study reads like a cap. On the timber example the
    # hairline dies into the forehead near the part, above the furrow.
    cross[0,:,2]-=np.array([0,1.,2.9,4.35,2.38,2.97,3.47,2.4,2.2,3.1,1.8,0.,0.])
    cross[0,:,1]-=np.array([2.,3.,4.,3.48,2.,1.45,1.2,1.8,1.,2.,3.,1.,0.])
    cross[1,:,2]-=np.array([0.,.32,1.64,2.16,1.72,.8,1.28,1.65,1.25,1.6,1.88,.8,0.])
    # The ridge of the parted hair is double faceted and neither side
    # lies as flat as the smooth first plaster study. Roll out at the ear.
    cross[0,:,1]+=np.array([1.,.4,1.,.3,-.6,1.9,1.8,.1,2.4,1.8,.7,.94,2.1])
    cross[0,:,2]+=np.array([1,.7,.36,.65,1.25,-.083,1.17,1.05,2.22,1.78,2.,1.3,.4])
    cross[1,:,1]+=np.array([1.,1.5,2.,1.61,1.65,2.7,1.04,.23,.12,1.5,1.,1.,2.45])
    cross=path(cross.transpose(1,0,2).reshape(13,-1),12,.81).reshape(-1,8,3).transpose(1,0,2)
    cross=path(cross.reshape(8,-1),16,.775).reshape(-1,cross.shape[1],3)
    xx,yy,zz=cross.transpose(2,0,1)
    depth=np.arange(len(cross))[:,None]*.5625
    u=np.linspace(-6.,6.,cross.shape[1])[None,:]
    waves=np.zeros_like(xx)
    for i,t in enumerate([-5.34,-4.43,-3.96,-3.26,-2.33,-1.71,-1.1,-.61,.13,.96,1.62,2.18,2.82,3.4,4.09,4.6,5.14,5.57]):
        middle=t+(.23+.17*np.cos(i))*(1.-depth/32.)-.16*np.sin(depth*.18+i*.37)
        w=(u-middle)/(.09+.033*np.cos(i*.65))
        waves+=(.56*bell(w-1.34)-bell(w))*smooth(44.,16.+i%4,depth)*(1.18+.429*np.sin(i*.681))
        waves-=.741*bell((u-middle-.186)/.102)*bell((depth-8.-i%6)/9.3)
    # Short overlapping imprints of a curved cutting edge across the grain.
    for i in range(25):
        x=-5.82+.479*i+.183*np.cos(i*2.75)
        for j in range(3):
            y=2.964+j*5.913+np.sin(i*1.341+j*.77)*1.486
            tilt=(u-x+.029*(depth-y)*np.cos(x))/.336
            cut=np.sqrt(tilt**2+((depth-y-.35*tilt)/5.2)**2)
            waves-=(.49+.45*np.cos(i*.77+j)**2)*np.maximum(1.-cut**1.7,0.)
            waves-=.23*bell((cut-.756)/.198)*bell((depth-y+3.)/3.17)
    waves-=1.06*bell((u-(.32+.041*depth))/.12)*bell((depth-7.)/10.34)
    waves*=.65+.096*np.sin(u*.48)
    cross[:,:,2]+=waves*np.cos(.045*depth)
    cross[:,:,1]-=waves*np.sin(.047*depth)
    cross[:,:,0]+=waves*u*.13
    interior=cross.copy()
    interior[:,:,0]*=.58
    interior[:,:,1]+=20.
    interior[:,:,2]*=.66
    interior[:,:,2]-=17.*smooth(42.,55.,depth)
    hair.loft(np.concatenate([cross,interior[:,::-1]],1),div=1,crease=21.)
    hair.reed([(31,68,-15,11,15),(41,75,-6,13,16),(48,86,0,12,15),
               (52,96,6,8,14),(56,105,9,5,12),(54,113,3,1,5)],
              profile=BEAD,angle=14.,crease=25.)
    # The parted crest continues behind the ear and is pared down to
    # a single edge on the far side, as in the profile photograph.
    hair.reed([(-.4,65.,62,.2,2.),(5.,58.,62.,4.1,3.6),(9.,48.,50.,3.4,3.6),
               (6.,43.,33.,2.,5.),(3.,42.,13.,.3,1.)],profile=BEAD,front=(0.,-1.,.7))
    hair.reed([(25,62,33,3,7),(32,69,43,7,11),(42,78,31,9,15),
               (47,91,28,6,14),(52,103.,5.,4,11),(62,114.,-7.,1.,7.)],profile=KEEL)
    # Large flaring plane behind the ear, unfolding into the lifted arm.
    hair.reed([(48,78,-28,11,12),(49,100,-18,16,28),(64,122,-28,17,26),
               (82,147,-48,22,31),(99,155,-57,31,35),(127,158,-88,29,24),
               (155,146,-126,14,17),(166,125,-165,2,5)],
              profile=BEAD,div=6,crease=26.)
    hair.reed([(16,74,-27,21,18),(43,84,-34,17,18),(55,99,-32,20,26),
              (62,124,-46,21,25),(79,145,-59,28,32),(106,163,-75,28,25),
              (113,178,-102,29,31),(135,184,-146,23,20),(152,199,-178,8,15)],
              profile=EDGE,angle=20.,crease=24.)
    hair.reed([(42,81,-28,9,11),(53,90,-18,12,11),(58,106,-16,12,11),
               (63,136,-24,9,10),(76,155,-28,10,11),(99,170,-47,15,17),
               (116,179,-69,18,18),(138,175,-103,10,12),(165,158,-126,5,5)],
               profile=HOOK,angle=32.,crease=22.)
    hair.reed([(40,90,-50,8,11),(49,114,-58,14,12),(54,144,-43,19,20),
               (59,163,-37,15,15),(75,181,-48,12,15),(92,192,-62,14,19),
               (117,193,-93,14,19),(148,191,-143,12,19)],profile=KEEL,angle=16.)
    hair.reed([(-42,67,-4,8,19),(-48,78,-9,10,26),(-52,100,-13,7,19),(-50,127,-23,6,17),
               (-47,150,-34,8,18),(-54,163,-58,12,22),(-54,180,-93,16,15),(-23,211,-160,16,8)],profile=EDGE)
    hair.reed([(-46,85,-34,7,14),(-48,102,-21,13,24),(-49,130,-24,12,18),
               (-44,151,-30,9,16),(-47,167,-46,7,11),(-40,171,-71,3,5)],
              profile=HOOK,div=7,crease=22.)
    hair.reed([(4,62,-11,36,31),(8,94,-46,53,29),(12,139,-56,59,36),
               (13,183,-58,58,31),(18,212,-80,51,28),(24,241,-105,33,32)],m=25,power=.91,angle=-4.)
    return hair

def garment():
    b=Body("10_Central_robe",.995,.027,.762)
    # The head turns out from the neck. His right foot bears forward and
    # interrupts the vertical fluting low in the same panel.
    contour=[
        [467,509,279,6,5,0,.98],[480,509,279,15,15,0,.94],
        [489,510,282,16.1,18.6,-4,.93],[496,512,282,15.6,19.6,-4,.95],
        [501,512.4,281,15.65,20.7,-3,.95],[507,513.7,280.6,17.,21.2,-1,.93],
        [512,515.,279.3,23.,23.,0,.96],
        [519,517.,277.7,37,25.5,0,.99],
        [528,516.4,276,51.35,31.4,0,.97],
        [541,513.,272.4,54.,38.8,0,.95],
        [554,512.,270.9,53.7,43.6,0,.94],
        [571,512.1,269.,50.85,45.8,0,.91],
        [590,513.8,268.4,49.75,46.3,0,.90],
        [613,512.,267.2,49.,44.7,-1,.88],
        [638,510.7,266.6,49.,43.,-2,.83],
        [667,509.6,265.,50.,44.,-3,.865],
        [688,506.2,263.,53.,47.,-4.,.865],
        [712,502.56,261.,55.3,51.,-5.8,.84],
        [733,498.6,258.3,58.,56.25,-6,.79],
        [745,496.6,257.,60.,58.,-7.,.79],
        [767,493.,255.,63.,61.,-8.,.75],
        [785,489.3,254.,66.2,65.9,-9.,.71],
        [810,486.6,254.,69.,70.,-9.3,.675],
        [842,483.5,253.,72.75,75.6,-10.,.645],
        [862,481.7,251.,75.75,79.5,-11.,.65],
        [883,480.7,249.,77.6,82.8,-12.,.68],
        [893,480.6,248.,77.3,82.95,-12.,.67],
        [896.6,480.5,248.,76.8,82.65,-12.,.68],
        [899.,481.,248.,75.,81.,-12.,.68]]
    def chisel(p,y,t):
        x=p[:,:,0]
        t=t+0.*x
        y=y+0.*x
        front=smooth(.06,.45,np.cos(t))
        # Tool rides over a fold, then drops into a narrow cut on its lower side.
        def fold(knots,height=1.,width=1.,fade=9.):
            rows=np.array(knots)
            x0,x1=rows[0,0],rows[-1,0]
            yc=PchipInterpolator(rows[:,0],rows[:,1])(np.clip(x,x0,x1))
            d=(y-yc)/width
            weight=smooth(x0,x0+fade,x)*smooth(x1,x1-fade,x)
            tail=1.-.58*bell((y-563.)/44.)*bell((x-498.)/31.)
            return weight*(.425+.442*smooth(564,678,y))*height*tail*(.77*bell((d+6.)/8.1)+.37*bell((d+2.)/3.46)-.44*bell((d-2.)/2.98))
        z=.72*bell((x-511.)/5.3)*bell((y-503.)/15.6)
        z+=1.3*bell((abs(x-513.)-10.+.28*(y-491.))/4.45)*bell((y-500.)/15.)
        z-=2.0*bell((x-512.)/5.6)*bell((y-516.)/3.8)
        z+=fold([(461,540),(474,536),(499,530),(515,529),(539,522),(555,510)],1.9,.68)
        z+=fold([(477,548),(498,544),(540,526),(557,517),(568,505)],2.65,.73)
        z+=fold([(482,558),(499,556.5),(525,544),(550,529),(564,516)],3.6,.71)
        z+=fold([(484,570),(503,572),(523,556),(540,546),(558,529),(567,517)],4.23,.91)
        z+=fold([(490,579),(507,583),(519,578),(539,558),(553,541),(571,526)],4.82,.94)
        z+=fold([(494,598),(508,606),(521,602),(531,588),(543,569),(558,556),(568,538)],6.8,1.4)
        z+=fold([(494,601),(508,609),(520,607.8),(536,595),(551,569),(569,545)],5.47,.94)
        z+=fold([(495,612),(517,632),(531,617),(544,607),(555,586),(566,552)],5.6,.96)
        z+=fold([(503,638),(514,647),(527,635),(543,616),(557,601),(563,582)],5.25,.87)
        z+=fold([(503,675),(516,661),(542,638),(562,616)],3.4,.77)
        z+=fold([(473,682),(491,679),(514,667),(537,660),(558,644),(562,632)],2.15,.63)
        z-=gauss(x,y,504,582,12,13)*2.57
        # A broad broken plane on the quiet side, splayed below the clavicle.
        z+=2.01*gauss(x,y,492.,551.,10.,26.,-.63)
        z-=1.66*gauss(x,y,493.,600.,26.,8.,1.6)
        z-=1.49*gauss(x,y,483.,585.,15.,8.,2.35)
        z+=1.33*gauss(x,y,477.,565.,5.,17.,1.6)
        z+=.88*gauss(x,y,510.,636.,33.,6.,1.09)
        z+=gauss(x,y,541,538,43.,15.,-.59)*4.31
        # Vertical tension on the opposite, lowered arm side.
        for i in range(4):
            yc=590+i*15.
            dx=x-(471.+4.82*i+.25*(y-570.))
            z+=2.4*(bell((dx+2.)/2.85)-.48*bell((dx-1.)/1.39))*bell((y-yc)/(28.+3*i))
        z+=fold([(462,635),(477,644),(491,653),(504,646)],3.56,.72)
        z+=fold([(457,641),(477,655.5),(496,660),(510,648)],2.65,.92)
        # Diagonal hewing across the knee, melting into deep vertical gouges.
        for k,w,h in [
            ([(450,699),(476,693),(514,670),(536,664),(555,650)],1.05,.71),
            ([(439,742),(457,719),(481,706),(508,689),(547,669),(563,651)],1.78,1.04),
            ([(443,754),(487,717),(506,710),(537,686),(559,681)],1.1,.94),
            ([(458,747),(484,732),(531,713),(550,689)],.82,1.11),
            ([(468,775),(500,744),(522,733),(554,706)],.85,1.39),
            ([(481,798),(505,774),(527,769),(549,751)],.49,1.55)]:
            z+=fold(k,w,h,17.)
        z+=gauss(x,y,457,767,19,88,.12)*14.2
        z+=gauss(x,y,433,848,19,81.,-.34)*12.
        z-=gauss(x,y,497,769,22,72.)*4.8
        for i in range(17):
            # The parallel flutes terminate at different heights.
            yc=694+abs(i-5)*6.+12.8*np.sin(2.54*i)
            xc=463.5+5.31*i+(.128-.0157*i)*(892.-y)+np.sin(y*.022+i*.37)*1.71
            dx=(x-xc)/(2.3+.39*np.cos(i*.98))
            z+=smooth(yc-16.,yc+34.,y)*(3.47+.92*np.sin(i*.74))*(.49*bell(dx+.83)-bell(dx-.13))
        z+=.86*bell((x-419-.26*(862.-y))/5.)*bell((y-810)/72.)
        # The interrupted plane between the left collarbone and the hip has
        # rows of gouges opening into the diagonal draw under the left arm.
        f=(x-493.)-.328*(y-551.)
        z-=.80*bell((f-3.)/3.7)*bell((y-561.)/25.31)
        z-=1.49*bell((f-1.6)/1.39)*bell((y-560.)/8.33)
        z-=1.261*bell((x-502+1.1*np.sin(y*.184))/3.14)*bell((y-577.)/14.61)
        z+=1.2*bell((y-579.+(x-503)*1.51)/3.11)*bell((x-502.)/5.66)
        z-=.77*bell((y-597.+.43*(x-491.))/3.09)*bell((x-493.)/9.)
        z+=1.89*gauss(x,y,478.,625.,7.,22.,-.21)
        z-=2.1*gauss(x,y,475.,652.,3.67,8.,-.375)
        z+=1.29*gauss(x,y,468.,648.,3.58,11.,.17)
        z-=1.34*gauss(x,y,473.,681.,17.,3.72,-.54)
        # Cut strokes along the throat and neck, following the change of
        # direction across the carved chest under the hanging hand.
        for j in range(8):
            l=500.27+j*3.3
            tilt=(x-l-.54*(y-507.3)+.61*np.sin(y*.185+j*.57))/2.31
            stroke=bell((y-506.27-3.73*np.sin(j*.88))/8.78)
            z+=stroke*(.291*bell(tilt+1.11)-.534*bell(tilt))
        p[:,:,2]+=z*front
        p[:,:,0]+=.62*np.sin(t*8.+y*.06)*np.abs(np.sin(t))**3*smooth(509.,555.,y)
        # The bottom plane is not level. It lands on two fitted blocks.
        p[:,:,1]-=smooth(839.,900.,y)*(x-402)*.071
        return p
    angle=1.44
    t=np.r_[np.linspace(-np.pi,-angle,34,endpoint=False),
            spow(np.linspace(-1.,1.,240,endpoint=False),1.54)*angle,
            np.linspace(angle,np.pi,34,endpoint=False)]
    b.post(contour,angles=t,div=21,shape=chisel,crease=28.)
    return b


def hands():
    b=Body("13_Central_hands",.996,-.027,.532)
    # Raised left. The open palm is seen foreshortened, the ends of the
    # four fingers turn over towards us. The thumb comes in from the left.
    b.reed([(537,545,269,19,27,0),(543,522,268,23,28,5),
             (556,506,269,19.65,22,3),(568,491,272,14.6,16.5,1),
             (585,468,275,12.7,13.4,0),(601,448,278,11.7,11.3,0),
             (606.4,437.,280,12.2,12.1,1),(608,416,286.4,11.9,11.6,3),
             (609.2,403,293.,10.62,10.83,7),(611.3,389,299,8.9,9.4,5),
             (611.9,381,302,8.5,8.4,0),(612.,377,303,7.7,8.25,-2)],
             div=7,m=28,power=.887)
    # Fluted seam under the lifting shoulder.
    b.reed([(518,559,307,2,3),(536,544,300,7.1,8.2),(555,520,288,6.,9.),
             (567,498,281,4.2,4.7),(581,480,281,3.25,4.6),(590,463,280,1.2,2.3)],
             m=12,profile=EDGE,angle=-7.,div=7,crease=22.)
    def palm(p,y,t):
        # The incised plane scoops the palm, leaving two small ridges
        # that rise to meet the bent fingers in the conservation view.
        dx=p[:,:,0]-611.46
        z=-2.16*bell((dx+1.97)/8.6)*bell((y-364.5)/9.862)
        z-=.671*bell((dx+1.4)/1.34)*bell((y-358.)/7.21)
        z+=1.72*bell((dx-4.12-.189*(y-367.))/4.29)*bell((y-365.)/10.3)
        z+=1.38*bell((dx+7.14-.568*(y-370.))/3.81)*bell((y-369.)/7.88)
        z+=.809*bell((y-373.18+.36*dx)/1.39)
        z-=.56*bell((y-375.15+.33*dx)/1.12)
        p[:,:,2]+=z*smooth(.06,.77,np.cos(t))
        return p
    b.post([(354.,613.,301.,4.,3.,0.),(357.,612.5,301.5,9.7,5.,-2.),
             (363.,611.8,302.,11.65,6.45,-4.),(370.,611.47,303.,11.27,7.,-4.),
             (375.,611.5,303.,9.68,7.31,-2.),(383.,611.75,301.5,8.35,8.15,0.),
             (387.,612.,300.,6.,6.2,0.)],m=40,div=7,power=.812,shape=palm)
    b.reed([(609,379,303,4.61),(603,375,305,4.6),(598.2,370,308.1,3.42),
            (596.7,364.1,309.7,2.911),(598.71,361.1,311.,2.751),(601.97,360.,312.8,2.48),
            (604.87,360.16,315.4,2.19),(606.3,360.52,316.11,1.76),
            (606.74,360.67,316.487,.82)],m=17,div=6,power=.765,front=(.37,0.,1.))
    for j,(x,y,z,r) in enumerate([(603.6,349.85,316.9,3.112),(609.5,348.63,318.35,3.36),
                                     (616.18,351.09,316.66,3.167),(621.41,353.23,314.,2.826)]):
        shift=(j-1.5)*.47
        curl=1.04-.33*j
        b.reed([(x-2*shift-1.,366.,301.,r*1.22),(x-shift,359.,303.,r*1.022),
                (x+.13,y+3.31,304.663,r*1.03),(x,y+1.64,306.,r),
                (x+.12,y,309.4,r*1.044),(x+.21,y+.039,z-5.,r*.986),
                (x+.36,y+.516,z-3.,r*.915),(x+.121,y+1.492,z-1.2,r*.845),
                (x+.097,y+2.287+curl*.49,z-.144,r*.726),
                (x+.067,y+2.94+curl*.863,z+.171,r*.535),
                (x-.056,y+3.271+curl,z+.273,r*.228)],
                m=18,div=5,power=.714,front=(1.,0.,0.))
    # Lowered right. Palm up with the fingers gently turning down and out.
    b.reed([(488,536,271,17,26),(473,541,273,16.3,23),
            (464,551,274,15.3,17.6),(459.5,566,276,13.6,13.35),
            (452,588.,279.,12.4,12.3),(445.1,606.4,282.7,11.67,11.35),
            (442.3,620.6,288.53,12.45,11.9),(440.4,635.3,299.4,11.45,10.4),
            (438.7,648.,310.,9.2,9.6),(437.75,654.5,317.7,8.25,9.),
            (437.1,659.5,323.,7.9,8.15)],m=28,div=7,power=.87)
    b.reed([(437.5,651.,314.,7.4,7.0,3),(437,657.,322.,9.25,8.,0.),
            (436.3,662.,331.,12.65,7.9,-3.),(435.5,666.,340.,12.7,6.5,-6.),
            (434.8,668.5,344.,10.4,5.,-7.)],m=24,div=4,power=.86)
    b.reed([(441.5,659,326,4.82),(446.5,661.,331.,4.2),(450.5,665.,335.,3.9),
            (451.1,670.4,340.,3.06),(450,674.,345.,2.62),(449.5,675.,346.,1.6),
            (449.2,675.,346.9,.6)],m=13,div=4,power=.88)
    for j,(x,y,z,r) in enumerate([(425.,674.6,352.,2.53),(430.85,679.15,357.,2.97),
                                     (437.24,680.3,357.6,3.25),(443.1,677.,355.2,2.96)]):
        b.reed([(x-1.2,661.,333.,r*1.19),(x-.82,664.,341.,r*1.12),
                (x-.66,666.3,z-5.,r),(x-.09,670.35,z-2.,r*.97),
                (x,y-2.,z,r*.89),(x+.11,y,z-.56,r*.65),
                (x+.16,y+.54,z-1.,r*.31)],m=13,div=4,power=.79,front=(1.,0.,0.))
    return b


def centre():
    from atelier import fuse
    return [fuse("11_Head_and_hair",[head_form(),locks()],.4,31.),
            fuse("10_Gesture",[garment(),hands()],1.66,33.,11)]


if __name__=='__main__':
    import study
    study.run(centre())
