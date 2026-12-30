"""Elm block, the hollow rock, terrace and the two banks of the carving.
Unfinished laminations, transverse seating cuts and the water courses over
the sole follow the timber group rather than the clay studies.
"""
import numpy as np
from atelier import (Body,xyz,unit,steps,sections,path,spow,bell,smooth,clamp,
                     gauss,TAU,KEEL,HOOK,EDGE,BEAD,SPUR)


def cleave(b,rows,cut=None,density=(4,12),crease=21.,ease=.66,swirl=.72,
           chamfer=.085,rear=0.,hue=0.,tracery=False):
    """Stock hewn back at each height to an irregular chamfered rectangle.
    A row is ordinate, two edges, depth at left, centre and right, back.
    The front can be chased by an independent cutting function in xyz."""
    keys=np.asarray(rows,float)
    ys=steps(keys[:,0],density[0])
    if tracery:
        fine=np.arange(377.,497.,.81)
        ys=np.unique(np.r_[ys[(ys<376.8)|(ys>497.2)],fine])
    left,right,dl,dc,dr,back=sections(ys,keys)[:,:,None]
    w=right-left
    bevel=np.minimum(w*chamfer, (dc-back)*.102)
    u=np.linspace(0,1,density[1])[None,:]
    if tracery:u=np.r_[np.linspace(0.,.526,103,endpoint=False),np.linspace(.526,1.,249)][None,:]
    v=ys[:,None]+np.zeros_like(u)
    x=left+bevel+(w-2*bevel)*u
    z=(1-u)*dl+u*dr+4*u*(1-u)*(dc-.5*dl-.5*dr)
    if cut is not None:z+=cut(x,v,u)
    z+=(np.sin(u*24.+v*.056)+.7*np.sin(u*57.-v*.097))*swirl
    fore=xyz(x,v,z)
    # Both returns cut away to the block at the back.
    dl=z[:,:1]
    dr=z[:,-1:]
    def points(x,z):return xyz(x,ys[:,None],z)
    u1=np.linspace(0,1,13)[None,:]
    k=swirl*(np.sin(u1*345+ys[:,None]*.11)+1.7*np.sin(u1*24-ys[:,None]*.035))*np.sin(np.pi*u1)
    r=points(right+k,dr-bevel-(dr-back-2*bevel)*u1)
    l=points(left-k,back+bevel+(dl-back-2*bevel)*u1)
    backrow=points(right-bevel-(w-2*bevel)*u,back+rear*np.sin(u*np.pi))
    b.rings(np.concatenate([fore,r,backrow,l],axis=1),crease=crease,hue=hue)


def mantle(x,y):
    """Stepped sweeps behind the Representative, below the hewn bar.
    A double crown under the broken wing opens into short fanlike cuts.
    Measurements follow the full timber and the close-up of the raised arm.
    """
    def stripe(d,w):
        # A sharp lip and a smaller roll where each cut runs out.
        return .86*bell((d+.56*w)/w) - 1.07*bell((d-.81*w)/(.71*w))
    r=abs(x-558.26)
    # At its shallowest the block slopes down towards the two halves.
    h1=402.3-.056*(x-554.)+.032*np.maximum(r-16.,0.)**2
    h2=431.42-.023*(x-547.)+.017*r**2+2.*np.cos(x*.162)+.43*np.sin(x*.435)
    h3=449.23+.024*r**2+2.09*np.cos(x*.336)
    roof=smooth(503.,537.,x)*smooth(632.,606.,x)
    z=4.57*bell((y-420.)/72.)
    z+=(15.84*bell((y-415.)/17.)+stripe(y-h1,2.34)*9.67+
        stripe(y-h2,3.22)*14.89+stripe(y-h3,2.87)*10.31)*roof
    # Ridges curl in opposite directions on either side of the cusp.
    for i in range(-5,6):
        d=x-558.-i*(2.71+.091*(y-398.)+.00388*(y-395.)**2)
        d+=1.63*np.sin(y*.127+i*1.62)
        z-=bell(d/(1.56+.34*np.cos(.8*i)))*7.42*smooth(401.,410.,y)*smooth(433.,424.,y)
        axis=x-557.7-i*(3.18+.142*(y-444.5))
        upper=470.2+.137*(x-556.)-abs(i)+1.44*np.sin(i*1.48)
        z+=smooth(442.,451.,y)*(1.-smooth(upper-1.,upper+4.,y))*(
                 5.32*bell((axis-2.46)/3.13)-5.87*bell((axis+.226)/1.498))
    # Rounded ridge separating the two scalloped shapes.
    gap=x-500.+.249*(y-409.)+.00321*(y-390.)**2
    z-=14.*bell(gap/5.79)*bell((y-390.)/49.)
    # The angular sweep on the left breaks into the vertical fluting.
    h4=392.+.572*(x-451.)+.0072*(x-455.)**2
    z+=stripe(y-h4,2.198)*14.7*bell((x-459.)/48.)
    for j in range(13):
        line=443.3+j*4.67-.873*(y-394.)
        width=2.24+.337*np.cos(j*.719)
        edge=(x-line)/width
        z-=7.12*bell(edge)*smooth(h4-1.,h4+2.3,y)*smooth(h4+22.,h4+11.,y)*smooth(503.,482.,x)
    # The inner side under the wing has a fan hollow whose rays turn
    # down behind the shoulder. These lines continue even behind the neck.
    for j in range(9):
        tilt=.034*(j-2.36)
        line=424.8+j*7.82+.00265*(y-514.74)**2+.136*(y-421.)*tilt
        z+=(4.11*bell((x-line+2.34)/4.73)-6.38*bell((x-line)/2.89))*smooth(417.,433.+j*2.,y)*smooth(632.,547.,y)
    z+=2.85*bell((x-534.7)/60.)*bell((y-519.)/56.)
    return z


def stock():
    b=Body("01_Elm_heart",.94,.24,.82)
    # The back runs at a slight batter. The central fissure and the shelves
    # behind the lifted hand are deeper than the striations at the west edge.
    def scallops(x,y,u):
        val=23.6*gauss(x,y,443,415,43,174)
        val-=7.2*bell((x-(450-.22*(y-406.)))/8.)*bell((y-405)/121.)
        for i,(a,depth,rad) in enumerate([(438,5,4),(453,7,6),(483,4,5),(522,9,5),
                                           (550,4,4),(591,12,6),(616,9,7)]):
            m=smooth(229,359,y)*smooth(640,478,y)
            val-=depth*bell((x-a-6.*np.sin((y-128.)*.026+i*.63))/rad)*m
        for i,(y0,a,d,span) in enumerate([(357,471,7,75),(404,502,16,84),(435,541,16,81),
                                            (456,548,23,42),(468,563,10,32)]):
            axis=y0+2.*np.sin(x*.12)+.07*(x-a)+.004*(x-a)**2
            val+=(d*bell((y-axis+5.)/8.)-d*.54*bell((y-axis-2.)/2.5))*bell((x-a)/span)
        # The gouge strokes turn into an arch behind the head.
        for j in range(12):
            dx=x-484.-j*13.
            m=smooth(350,402,y)*smooth(507,431,y)
            val-=2.46*bell((dx-(.0028*(j-5)*(y-396.)**2))/3.1)*m
        region=smooth(390.,423.,x)*smooth(636.,609.,x)*smooth(341.,372.,y)*smooth(634.,563.,y)
        cut=region>0.
        val[cut]=val[cut]*(1.-.704*region[cut])+region[cut]*mantle(x[cut],y[cut])
        val+=22.*gauss(x,y,553,494,71,43,-.58)
        val-=23.*gauss(x,y,313,370,87,105)
        val-=19.*gauss(x,y,292,647,85,91)
        val-=13.*gauss(x,y,339,768,86,135)
        val+=13.8*gauss(x,y,405,689,38,75,-.39)
        val+=10.6*gauss(x,y,411,572,21,163)
        val-=8.7*bell((x-425.-6.*np.sin(y*.02))/3.9)*bell((y-454.)/223.)
        for j in range(18):
            a=(j*26.33+171.8)+9.24*np.sin(y*.013+j*.55)
            val+=1.4*bell((x-a)/(4.32+.73*np.sin(j*1.3)))
        return val
    cleave(b,[
        (51,407,472,91,94,85,45),(69,389,559,96,125,111,29),
        (91,304,590,92,141,117,26),(105,265,623,92,152,135,23),
        (134,212,632,98,155,129,21),(162,142,635,117,150,135,19),
        (195,135,664,115,141,140,17),(225,142,680,123,134,132,15),
        (253,149,685,128,115,126,15),(277,150,682,129,108,122,14),
        (335,139,663,116,102,108,14),(384,138,658,110,114,99,15),
        (464,149,653,107,127,108,16),(529,143,650,126,112,115,16),
        (555,143,647,129,98,101,17),(590,149,649,111,81,93,16),
        (632,149,653,87,77,92,15),(724,154,648,89,72,99,16),
        (781,154,649,87,77,111,15),(818,151,655,94,91,115,14),
        (850,151,659,104,104,134,13),(894,139,665,151,162,157,9),
        (925,139,688,191,178,183,7),(954,138,688,146,152,160,7),
        (984,137,687,73,89,91,6),(1020,138,689,61,64,68,6),
        (1090,136,696,57,58,64,4),(1234,134,724,74,59,76,3),
        (1290,121,728,101,108,116,3),(1407,126,724,109,108,115,2)
    ],scallops,density=(9,208),swirl=.94,chamfer=.077,crease=26.,tracery=True)
    # Six unfinished ridges break the silhouette of the uppermost blocks.
    for knots in [
        [(284,107,75,24,36),(297,85,84,20,48),(314,70,89,18,23),(323,69,96,10,15),(335,97,101,9,14)],
        [(361,108,73,28,66),(385,76,82,22,57),(401,39,84,19,48),(419,32,79,11,38),(440,41,84,16,39),(461,82,99,30,54)],
        [(435,89,76,22,47),(464,58,77,12,51),(482,64,87,14,44),(501,112,89,28,54)],
        [(466,106,87,29,51),(491,67,90,16,50),(514,62,84,13,43),(536,72,95,15,48),(556,123,99,25,63)],
        [(501,68,90,8,38),(522,87,103,14,44),(533,124,120,13,36),(564,146,127,11,31)],
        [(541,147,83,22,43),(573,90,81,18,54),(603,73,80,13,39),(618,102,98,13,44),(631,172,105,18,39)]
    ]:
        b.reed(knots,profile=EDGE,ease=.53,crease=18.)
    # Cut stumps remain behind the long overhanging slab.
    for i,(x,end) in enumerate([(383,59),(396,38),(410,31),(427,35),(443,42),(496,58),(536,77),(592,71),(615,85)]):
        b.reed([(x+5.,end,118.,1.2,6.),(x,end+13.,127.,6.2,12.),
                (x+3*np.sin(i),end+40.,134.,8.34,15.),(x+9.,end+66.,134.,11.5,14.)],
               div=5,ease=.74,profile=SPUR,cut=1.,crease=22.)
    return b


def banks():
    b=Body("02_Rock_banks",1.02,.18,.84)
    # Shallow stair of rock behind the west edge. It is nearly hidden in
    # the frontal view but catches a spear of light when seen from the left.
    b.reed([(152,308,67,8,19),(142,313,54,10,39),(132,299,58,4,13),
            (126,329,53,10,24),(127,383,63,12,32),(133,426,66,17,43),
            (135,451,65,8,39),(152,471,60,14,44),(166,496,54,17,34)],
           profile=EDGE,angle=-19,div=6,ease=.47)
    for i in range(5):
        b.reed([(139,317+i*12,31,5,17),(126,333+i*13,54,5.6,21),
                (128,351+i*13,82,6.2,19),(143,374+i*13,94,4.45,17),
                (160,385+i*14,114,3.,16.)],profile=HOOK,angle=14.,div=5)
    def left(x,y,u):
        val=-9.7*gauss(x,y,205,359,13,123,-.6)
        val+=13.5*gauss(x,y,183,487,37,48,-.42)
        for i in range(14):
            curve=(.04*i-.18)*np.sin(y*.009+3.)+.03*np.sin(y*.032+i*.8)+.26+i*.043
            val+=2.9*bell((u-curve)/.023)
        # Splayed indentation under the hood. The middle three strokes rise
        # together, then turn back on either hand.
        for j in range(4):
            axis=348.+9*j+1.61*np.abs(x-191.+.12*(y-335))
            val-=4.2*bell((y-axis)/3.6)*bell((x-190.)/29.)*smooth(436,393,y)
        val+=9.*gauss(x,y,239,550,63,14,-.44)
        val+=8.3*gauss(x,y,172,635,29.,18.,-.66)
        val+=9.2*gauss(x,y,169,845,21.,58.,-.34)
        return val
    cleave(b,[(143,136,165,132,135,123,68),(168,125,205,175,176,155,41),
              (205,133,222,142,158,124,30),(237,144,239,162,151,144,32),
              (277,152,247,141,168,171,31),(284,151,242,132,143,172,27),
              (341,149,232,124,147,161,26),(393,143,248,139,162,166,30),
              (474,154,275,158,171,170,26),(518,146,280,176,198,180,26),
              (551,147,292,183,213,196,26),(570,146,251,169,203,195,24),
              (587,149,226,166,201,181,25),(616,150,213,155,194,171,29),
              (663,152,209,150,187,162,24),(709,153,211,143,187,159,28),
              (750,152,210,152,196,170,30),(795,156,211,144,190,166,27),
              (831,151,213,157,193,163,26),(864,148,215,159,218,188,21),
              (915,142,230,174,241,219,25),(954,137,254,214,278,269,21),
              (996,134,220,211,284,223,18)],left,density=(8,51),swirl=.89,crease=27.)
    b.reed([(147,293,80,1.,12),(141,367,91,11,51),(150,437,118,13,52),
            (153,495,120,4,49),(157,536,91,4,17)],profile=KEEL)
    for j in range(5):
        b.reed([(191+j*5,544-j*8,205-j*6,1.,5.),
                (207+j*6.,536-j*7,201-j*4,5.5,9.),(229+j*6.,528-j*8,203-j*3,6.,10.),
                (266+j*5.,528-j*7,191-j*4.,7,13.),(292+j*5,541-j*6,170,2.,16.)],
               profile=KEEL,cut=.78)
    # Right support, rising from the right-hand side of the cavern.
    def right(x,y,u):
        h=smooth(527,643,y)*smooth(927,888,y)
        dx=x-(621+10*np.sin(y*.014))
        val=h*13*bell((dx-22.)/15.)
        val+=13.*gauss(x,y,627,643,38.,12.,-.37)
        for j in range(16):
            f=x-(562+j*6.13+7.32*np.sin(.025*y+j*.36)+3.46*np.sin(.068*y+1.4*j))
            val+=(bell((f-1.5)/2.24)-bell((f+1.5)/2.21))*h*3.25
        return val
    cleave(b,[(439,583,638,110,134,133,28),(515,567,654,137,151,142,26),
              (562,563,663,144,164,150,25),(586,561,657,152,179,164,20),
              (605,562,656,182,205,179,21),(625,564,662,174,196,179,21),
              (644,554,661,137,165,129,22),(698,551,661,125,147,130,21),
              (720,552,659,123,150,138,21),(785,553,661,148,170,163,19),
              (849,555,662,149,204,174,20),(878,553,670,189,232,193,21),
              (913,548,691,244,298,240,21),(934,535,695,269,308,225,21),
              (964,525,697,241,243,207,20)],
           right,density=(11,65),swirl=.72,crease=25.)
    # Sweep of vertical tool scallops gathered in the small pointed fore-rock.
    for i in range(8):
        xx=576+i*7.25
        b.reed([(xx+3,786+np.cos(i)*27,164.,.55,3.6),
                (xx-4.,812+i,181,4.36,8.),(xx-6.,845.,194,5.41,14.),
                (xx,879.,228.,5.,11.),(xx+4.,917.,273.,6.67,13.),
                (xx-4.,937.,291.,3.2,9.)],div=6,ease=.8,profile=KEEL,angle=-7.)
    for i in range(7):
        a=(i-3.)/3.
        b.reed([(587+a*3,844.+5.*abs(a),261,2,5),
                (586+a*9.,858.,277.-9.*abs(a),4.5,11.),
                (585+a*20.,886.,302.-19.*abs(a),6.44,28.),
                (587+a*26.,918.,321.-18.*abs(a),8.5,26.),
                (587+a*27.,935.,324.-16.*abs(a),7.8,19.)],div=5,ease=.77,profile=EDGE,
               cut=.64,crease=19.)
    return b

def terrace():
    b=Body("03_Cut_terrace",1.065,-.14,.55)
    # Horizontal laminations left square below the Representative's feet.
    # Some of the forward edges are staggered, with real shadow gaps.
    def lay(v0,v1,x0,x1,z0,z1,j=0,skew=0.,cut=1.3,hue=0.):
        # The left arris is cut on the bias. Its runout is still visible
        # where it changes direction at the beginning of the hollow.
        a=min(49.+j,.23*(x1-x0))
        xk=x0+a
        poly=[(x0+6+j*.21,z0),(x1-12,z0+8),(x1,z1-12+skew),
              (x1-8,z1+skew),(xk,z1),(x0,z1-min(a*.93,42.))]
        b.slab(poly,v0,v1,edge=cut,hue=hue,crease=18.)
        v=b.items[-1][0]
        v[:,1]+=np.interp(v[:,0],[x0,xk,x1],[-6.4,1.9,.13])*np.clip((v[:,2]-z0)/(z1-z0),0,1)
        v[:,1]+=np.clip((v[:,0]-xk)/250.,0.,1.)*np.sin(v0*.434)*2.2
    lay(939.,965.,170.,637.,70.,321.,8,5,2.,.1)
    lay(928.,945.,189.,634.,51.,333.,15,-2,1.02,-.1)
    lay(912.,930.,198.,584.,83.,349.,-2,-4.,1.46)
    lay(895.,914.,251.,556.,96.,325.,-1,-8.,1.3)
    lay(900.,918.,218.,392.,121.,357.,4,-2.,1.5)
    lay(890.,902.,227.,412.,112.,342.,5,-21.,1.26)
    lay(882.,890.2,242.,401.,131.,294.,0,-8.,.8)
    lay(879.,883.,255.,400.,111.,271.,2,1.,.7)
    lay(878.,895.,401.,571.,105.,289.,1,3.,.96)
    lay(895.,902.,393.,463.,233.,355.,1,2.,.93)
    lay(901.,914.,402.,463.,225.,329.,-1,-15.,1.)
    lay(904.,919.,264.,391.,256.,365.,1,-13.,.92)
    lay(943.,966.,178.,568.,185.,347.,-4,-7.,1.)
    lay(961.,972.,173.,543.,168.,338.,5,4.,.82)
    # Left rear corner under the jutting block, pared down the buttress
    # in three steps. Leave the small individual shadow lips under the top.
    for k in range(3):
        j=3.-k
        b.slab([(130.+8*j,148),(247.,157),(281.+12*k,298),(202.+3*j,338.-4*k),
                (173.+4*j,329.-2*k),(139.+6*j,301.-7*k)],
               934+19*k,959+21*k,edge=1.75,hue=.12-.05*k,crease=21.)
        v=b.items[-1][0]
        v[:,1]+=np.interp(v[:,0],[130.,181.,209.,281.],[22.,-1.2,2.35,0.])
    # Two long, genuinely twisted steps. The topmost runs up to the left
    # hem with a wide notch and ends in the ashlar beside the right foot.
    for i,(x0,x1,y,z,high) in enumerate([(264,398,888,353,12),(408,570,888,344,10)]):
        b.slab([(x0,187),(x1+8,172),(x1+3,z-8),(x1-11,z),
                (x0+20,z+1),(x0-6,z-17)],y,y+high,edge=.78,crease=19.)
        v=b.items[-1][0]
        t=(v[:,0]-x0)/(x1-x0)
        v[:,1]+=(-7.+15.*t if i==0 else 10.-14.*t)
        v[:,2]+=np.sin(np.pi*t)*3.8
    lay(928.,934.,254.,462.,184.,353.,4,-1.8,.61)
    lay(957.,977.,177.,319.,113.,324.,0,2.,1.)
    lay(969.,982.,175.,312.,170.,334.,-6,1.,1.06)
    lay(979.,992.,170.,314.,136.,336.,6,-6.,.87)
    lay(990.,1005.,146.,235.,119.,324.,0,0.,1.14)
    lay(1005.,1011.,161.,262.,145.,325.,4,-2.,.65)
    # The smaller, unfinished shelf at the foot of the neighbouring pair.
    cleave(b,[(781,289,370,83,120,88,45),(813,256,415,101,152,136,40),
              (827,244,421,135,195,141,31),(844,236,422,153,213,157,24),
              (866,230,421,180,239,172,26),(883,224,438,207,245,211,20),
              (898,210,452,236,269,221,21)],density=(4,31),swirl=1.2)
    return b


def cave():
    b=Body("04_Arch_and_sole",.98,.17,.77)
    # Chisel gashes and layer offsets on the left pillar of rock.
    def cut(x,y,u):
        line=.95*np.round(np.sin(np.floor((y-970.)/5.2)*78.932))
        return line+.37*np.sin(x*.25)+1.19*np.sin(y*.052+x*.14)
    cleave(b,[(925,147,201,176,233,230,7),(954,139,247,218,288,274,8),
              (979,132,220,246,314,314,9),(988,132,207,264,311,299,10),
              (999,131,211,267,312,300,8),(1008,134,252,264,312,306,6),
              (1021,133,242,271,306,304,6),(1047,132,228,269,306,305,8),
              (1087,127,220,256,302,302,9),(1135,123,217,246,304,301,8),
              (1165,124,221,240,305,300,8),(1222,124,220,239,301,302,8),
              (1249,121,217,245,305,303,6),(1269,115,219,243,303,301,6),
              (1315,103,222,211,296,298,4),(1374,107,224,228,294,271,3),
              (1414,119,227,233,264,225,4)],cut,density=(16,24),swirl=1.,crease=24.)
    # Individual chisel shelves left exposed under the stepped corner.
    # In a frontal photograph the exposed lifts look almost regular.
    # In profile only a few of them stand noticeably proud of their neighbours.
    rng=np.random.default_rng(194)
    beds=np.r_[.0,np.cumsum(rng.uniform(.69,1.56,43))]
    beds=1010.+beds*(240.8/beds[-1])
    for i,(y,y1) in enumerate(zip(beds[:-1],beds[1:])):
        x1=219+29.*np.exp(-(i/4.53)**2)+1.7*np.sin(i*.72)+rng.uniform(-1.19,1.61)
        x0=148+3.*np.cos(i*.24+1.)+1.8*np.sin(i*.51)+rng.uniform(-.91,1.88)
        z=307.8+1.05*np.sin(i*.66)+rng.uniform(-.77,1.23)
        ledge=rng.uniform(-1.89,.43)
        end=rng.uniform(-.81,1.4)
        b.slab([(x0-3,z-32),(x1-3,z-28),(x1,z+end),(x1-26,z+ledge),
                (x0+6,z+.46-end*.37),(x0,z-.3)],y,y1-.03,
               edge=rng.uniform(.27,.96),crease=17.,hue=np.sin(i*3.4)*.19)
    # Lower right: layered outer buttress and the nearly straight inside
    # diagonal. The entire recess remains hollow back to the rear carving.
    def return_cut(x,y,u):
        a=u-.65+.07*np.sin(y*.037)
        return 11.2*np.sin(y*.037+u*4.)+6.4*np.cos(y*.035+u*33.)-20*bell(a/.09)
    cleave(b,[(885,614,673,155,204,196,9),(923,581,694,220,236,205,10),
              (971,582,697,205,242,208,6),(1023,607,700,200,214,183,6),
              (1078,615,716,193,215,195,6),(1125,628,728,182,218,207,6),
              (1172,640,736,204,239,211,6),(1225,667,745,215,237,203,6),
              (1262,677,754,229,259,212,4),(1305,669,756,287,284,227,4),
              (1345,656,753,296,302,278,12),(1373,657,752,301,309,274,12),
              (1416,676,738,269,306,284,7)],return_cut,density=(11,52),swirl=1.36,crease=22.)
    def scored(x,y,u):
        t=x-535.-.43*(y-966.)+8.*np.sin(y*.039)
        v=7.21*np.sin(.073*y+t*.148)+2.54*np.sin(t*.50+.072*y)
        v+=6.3*bell((y-971.-.54*(x-557.))/9.)-5.2*bell((y-985.-.54*(x-554.))/8.)
        return v
    cleave(b,[(909,526,684,216,259,225,53),(927,520,677,257,298,224,34),
              (946,495,648,256,323,232,32),(963,489,637,257,321,245,44),
              (986,512,642,249,311,242,53),(1027,544,645,243,305,231,55),
              (1074,573,658,236,299,229,52),(1108,598,668,251,284,226,63),
              (1160,626,677,240,279,219,73),(1211,650,680,218,276,217,65),
              (1266,671,698,259,289,237,59),(1288,676,702,252,280,233,34)],
           scored,density=(15,55),swirl=1.23,crease=22.)
    # Parallel combed cuts peel away from the narrow right flank.
    for j in range(7):
        off=j*5.73
        b.reed([(631.+off,924.-j,252.-j*5,4.,8.),
              (632.+off,958.,261.-j*9,6.,17.),(641.+off,1006.,275.-j*9,5.4,18.),
              (654.+off,1055.,248.-j*6,6.,20.),(657.+off,1103.,254.-j*3,7.3,16.),
              (669.+off,1152.,267.-j*4,8.,21.),(674.+off,1208.,270.-j*3,6.,20.),
              (686.+off,1261.,283.-j*3,5.,20.),(695.+off,1315.,302.-j*2,5.8,21.),
              (692.+off,1362.,308.,5.94,21.)],
             profile=HOOK if j%2 else EDGE,angle=18.,ease=.55,div=5,crease=21.)
    for j in range(4):
        b.reed([(678.+j*4.,943.,212.,3.,5.),(662+j*6.,980.,225.,5.,17.),
                (675.+j*7.,1024.,244.,11.,19.),(680.+j*7.,1048.,257.,7.,16.),
                (705.+j*5.,1062.,230.,7.,14.),(697.+j*6.,1093.,222.,8.,11.),
                (704+j*4.,1162.,228.,4.,11.)],profile=KEEL,angle=-24.,div=4,crease=19.)
    # Separate bedding courses carry the skewed pedestal.
    corners=[(104.,126.),(124.,9.),(696.,5.),(741.,95.),(755.,171.),(742.,312.),
             (683.,314.),(683.,375.),(179.,378.),(173.,313.),(111.,292.),(98.,166.)]
    b.slab(corners,1364.,1416.,edge=2.3,hue=.2)
    b.slab([(179,313),(680,313),(682,380),(180,383)],1408.,1421.,edge=.89,hue=.41)
    b.slab([(103,102),(139,16),(708.,16),(757.,160),(745.,261),(679.,268),(173.,260),(106.,233)],
           1316.,1364.,edge=2.3)
    # Uneven front ledge. The hill under the left flare comes up much further.
    def sole(x,y,u):
        return (4.8*np.sin(x/49.+y*.025)+2.31*np.sin(x*.07-y*.054)
                -12.*gauss(x,y,511,1379,41,28,-.51)
                +8.*gauss(x,y,358,1348,39,32,-.26)
                -8.*gauss(x,y,584,1361,37,42,.1))
    cleave(b,[(1265.,187,667,202,222,172,6),(1278,180,675,283,283,248,5),
              (1290.,182,677,324,354,297,3),(1305.,181,676,349,368,318,4),
              (1318.,179,680,366,375,335,4),(1340.,180,679,375,378,343,4),
              (1374.,177,681,371,374,342,3),(1401.,180,682,370,374,361,2),
              (1409.,181,683,375,377,375,2)],sole,density=(6,112),swirl=1.24,crease=22.)
    b.nut((236,1324,306),(64,61,62),(12,9,15),m=13,n=11,e=.76,crease=17.)
    b.nut((335,1320,270),(119,42,66),(-12,12,9),m=17,n=11,e=.79,crease=21.)
    b.nut((426,1305,260),(136,31,73),(6,1,0),m=17,n=11,e=.88,crease=21.)
    b.nut((553,1307,237),(119,40,112),(5,15,0),m=19,n=12,e=.82,crease=20.)
    b.nut((140,1302,213),(31,53,45),(5.,12.,12.),e=.8,m=11,n=9,crease=15.)
    # Jagged bedding along the broken front of the plinth.
    wave=[
        [(189.,1350.,343.,25.,17.),(226.,1340.,342.,49.,31.),(274.,1341.,347.,46.,35.),
         (311.,1356.,354.,34.,27.),(360.,1361.,354.,25.,16.)],
        [(308.,1369.,351.,15.,20.),(359.,1353.,355.,38.,35.),(404.,1340.,359.,37.,36.),
         (455.,1331.,344.,30.,40.),(485.,1329.,338.,17.,26.)],
        [(471.,1375.,352.,6.,19.),(509.,1366.,345.,20.,35.),(541.,1354.,339.,17.,29.),
         (602.,1348.,339.,31.,26.),(663.,1347.,311.,25.,25.)]]
    for a in wave:b.reed(a,profile=EDGE,angle=12.,ease=.45,crease=19.)
    # The hewn facets on either side of the low stream.
    for i,(x,y,d,w,h) in enumerate([(201,1375,374.,24.,19.),(251,1384,372.,39.,29.),
            (303,1354,371.,37.,36.),(361,1388,369.,31.,18.),(403,1366,377.,49.,27.),
            (460,1342,373.,36.,22.),(493,1384,374.,37.,23.),(601,1358,375.,27.,23.),
            (626,1346,371.,48.,26.),(638,1385,378.,26.,14.)]):
        b.nut((x,y,d-7.),(w,h,13.+5.*np.sin(i*2.)),rot=(6,-3,43.*np.sin(3.67*i)),
              e=.76,m=9,n=7,crease=15.)
    for i in range(8):
        x=498.+6*i
        y=1372.+8*np.sin(i*.32)
        b.reed([(x-8.,y+11.,373.,1.2,8.),(x-3.,y+7.,380.,3.,6.),
                (x+10.,y-5.,380.,2.6,7.),(x+14.,y-10.,374.,1.,6.)],profile=SPUR)
    # Low flame/stream breaking over the base across courses.
    paths=[
        [(252,1321,330,3,6),(308,1301,354,15,16),(350,1308,373,10,11),
         (398,1304,382,8,12),(428,1293,371,7,19),(451,1298,372,7,14),
         (476,1294,365,6,15),(493,1302,375,8,13),(502,1322,385,10.,13.),
         (493,1343,383,7.,16.),(476,1355,380,5.,11.),(454,1360,382,4.,10.),(429,1381,376,.6,3.)],
        [(477,1297,337,6,9),(503,1314,355,7.,16.),(521,1333,373,9.,17.),
         (541,1327,374,8.,15.),(555,1323,372,6.,14.),(569,1315,373,8.,16.),
         (621,1306,346,7.,23.),(668,1290,316,6.,23.),(678,1285,294,3.,6.)],
        [(611,1310,348,8.,23.),(581,1318,356,6.,24.),(567,1334,371,6.,15.),
         (565,1354,368,5.,19.),(571,1374,368,5.,14.),(569,1388,362,.6,11.)],
        [(479,1249,301,2.6,9.),(508,1274,326,9.,9.),(520,1300,358,7.8,12.),
         (534,1305,371,8.,9.),(553,1302,367,9.,10.),(561,1308,373,4.,7.),
         (574,1311,365,.5,7.)],
        [(426,1251,262,3.,5.),(454,1267,275,12,14.),(477,1276,299,8.,12.),
         (521,1265,314,7.,14.),(553,1268,311,6.,12.),(571,1287,344,5.,23.),
         (592,1301,350,4.,11.),(626,1294,331,1.,4.)]]
    for j,line in enumerate(paths):
        b.reed(line,profile=SPUR if j%2 else KEEL,angle=12.,ease=.8,div=7,crease=23.)
    return b

def masses():
    return [stock(),banks(),terrace(),cave()]


if __name__=="__main__":
    import representative, study
    study.run(masses()+representative.centre())
