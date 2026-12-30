"""The little watching figure and its long, unbalanced stone shelf.
Proportions follow the close view of the Weltenhumor. The cowl rolls
from a spear-thin lip on the left to a great arch on the opposite side.
"""
from atelier import (Body,xyz,steps,sections,path,spow,bell,smooth,clamp,
                     gauss,TAU,KEEL,HOOK,EDGE,BEAD,SPUR,fuse)
from scipy.interpolate import PchipInterpolator
import numpy as np


def rock(name,depth=1.,color=.085,cut=.48):
    return Body(name,depth,color,cut).place(target=(104.,81.,135.),scale=(.417,.409,.408))


def mask():
    b=rock('31_Rock_spirit',1.045,-.18,.33)
    # Step out past the short return of the rim. The chin projects.
    b.origin+=np.array([4.2,1.,19.7])
    contour=[
        # ordinate and left, bridge, right, temple plane, brow tip
        (133,237,262,300,12,42),(165,180,268,328,21,79),
        (179,164,272,347,37,101),(184,168,275,355,44,116),
        (205,188,280,364,41,134),(223,205,285,373,42,143),
        (235,218,290,375,39,142),(248,228,296,374,35,141),
        (263,243,301,375,35,139),(281,262,310,373,41,139),
        (300,282,318,370,52,129),(316,300,330,367,59,127),
        (328,312,334,365,73,121),(338,321,339,362,85,111),
        (344,330,343,355,89,103),(346,341,344,348,92,97)]
    y=np.unique(np.r_[steps(np.array(contour)[:,0],4),np.arange(195.,341.,.84)])
    left,c,right,edge,front=sections(y,contour)[:,:,None]
    t=np.r_[np.linspace(-np.pi,-1.52,21,endpoint=False),
            np.linspace(-1.52,1.52,204,endpoint=False),np.linspace(1.52,np.pi,21,endpoint=False)]
    co=np.cos(t)
    x=c+np.sin(t)*np.where(t<0,c-left,right-c)
    y=y[:,None]+0*x
    z=edge+np.where(co>0,(front-edge)*spow(co,.96),co*70.)
    xx=x-c+(1.15*np.sin(y*.04)+.23*np.cos(y*.28))*smooth(186.,243.,y)
    h=y+.23*xx
    d=np.abs(xx)
    near=smooth(-2.,4.,xx)
    # One arch is lifted in amusement. The other is chiseled almost flat.
    eye=244.+near*2.6
    u=(d-31.4)/21.65
    v=h-eye
    roof=v+14.-u**2*3.-1.5*u+near*5.6*u
    brow=(18.6*bell((roof+4.4+4.*near)/11.)-4.*bell((roof-4.)/5.))*bell(u/1.43)
    brow+=3.74*bell((v+7.)/7.43)*bell((d-47.)/17.)
    hollow=-16.7*bell(u/1.14)*bell((v+1.4)/12.46)
    brow+=(3.6+5.*near)*bell((roof+6.2+near*1.4)/8.4)*bell(u/1.52)
    hollow-=near*6.91*bell((v+3.+4.*u)/9.73)*bell(u/1.46)
    upper=-6.2+5.2*u*u+2.5*u+near*(2.33-3.*u)
    lower=4.1-4.22*u*u+1.36*u-near*(1.36+2.7*u)
    lid=smooth(1.08,.77,np.abs(u))
    hollow+=lid*(9.12*bell(v/7.9)+4.7*bell((v-lower-2.)/2.7)-6.1*bell((v-lower)/1.89))
    hollow+=bell(u/1.12)*(9.8*bell((v-upper+2.87)/4.31)-8.35*bell((v-upper-.6)/2.1))
    iris=np.hypot((u+.11*near-.16)*21.,v+2.2)
    hollow+=lid*((1.-near*.58)*(2.8*bell(iris/5.)-1.98*bell((iris-4.4)/1.47)-4.3*bell(iris/2.43)))
    hollow-=2.99*bell((h-256.-2.*u)/1.5)*bell(u/1.18)
    hollow+=3.7*bell((h-258.-2.*u)/2.8)*bell(u/1.1)
    bridge=15.2*bell((d-6.44)/10.6)*bell((y-250.)/36.)
    blade=np.maximum(0.,1.-d/13.56)
    nose=blade*smooth(208.,224.,y)*smooth(301.,289.,y)*(14.9+.358*(y-216.))
    nose+=9.*bell(d/19.)*bell((y-285.)/12.)
    nose-=8.26*bell((y+xx*.28-296.+abs(xx)*.20)/2.7)*bell(d/14.36)
    cheeks=9.*bell((h-267.)/12.)*bell((d-46.)/18.)-7.*bell((h-288.)/19.)*bell((d-43.)/14.)
    mouthline=308.-.279*xx-.00747*xx*xx
    # Two short hooked corners with the right cheek drawn upwards.
    mouthline+=2.28*bell((xx-24.)/4.6)-3.78*bell((xx-15.)/8.6)
    lip=bell((xx-2.)/25.4)
    cheeks+=3.42*bell((d-27.)/7.)*bell((y-mouthline)/13.)
    lips=(5.*bell((y-mouthline+5.)/4.7)-8.*bell((y-mouthline)/3.13)+5.*bell((y-mouthline-5.7)/5.6))*lip
    cheeks-=4.*bell((h-280.-d*.49)/3.)*bell((d-24.)/13.)
    # Paired oblique passes continue the small tip of the nose.
    cheeks+=6.2*bell((y-323.-xx*.03)/10.2)*bell((xx-3.)/19.3)
    nose+=3.24*bell((d-9.8)/4.4)*bell((y-288.4+.28*xx)/3.97)
    nose-=2.87*bell((d-14.)/2.86)*bell((y-272.+.28*xx)/15.)
    z+=smooth(-.08,.59,co)*(brow+hollow+bridge+nose+cheeks+lips)
    b.rings(xyz(x,y,z),crease=26.)
    return b


def hood():
    b=rock("30_The_overhang",.995,.19,.69)
    # A rolled left cheek grows out of the rock and turns into the brow.
    b.sheet([
        [(111,489,-53),(131,486,47),(166,471,79),(221,450,89),(291,420,71)],
        [(96,418,-41),(121,421,64),(157,399,93),(204,379,91),(268,365,53)],
        [(75,355,-30),(99,339,77),(145,336,89),(207,318,87),(251,324,69)],
        [(61,265,-15),(75,254,90),(105,243,124),(163,255,107),(230,282,90)],
        [(49,197,52),(63,186,118),(93,190,135),(155,213,109),(229,255,97)],
        [(65,158,81),(76,164,129),(100,166,146),(156,183,135),(219,210,97)],
        [(109,149,74),(123,162,117),(141,174,150),(195,195,145),(254,216,109)],
        [(181,165,36),(188,181,87),(219,192,138),(242,211,138),(285,231,120)],
        [(255,145,23),(247,177,78),(274,194,117),(286,222,134),(306,239,114)],
        [(309,97,17),(302,151,69),(307,175,119),(313,202,129),(331,222,114)]],
        div=6,thickness=82.,crease=23.)
    # Left-most turned rim and the diagonal cuts inside it.
    b.reed([(144,487,49,8,29),(107,391,86,13,25),(66,268,128,15,36),
            (55,197,132,13,21),(76,164,148,16,27),(108,165,151,14,33),
            (183,189,148,13,26),(235,215,150,11,26),(278,222,153,5,13)],
           profile=KEEL,div=6,angle=-13.,crease=22.)
    for j in range(4):
        b.reed([(125+j*11,466-j*16,62,6.,13.),(107+j*13,383-j*23,92,8.,17.),
                (84+j*14,288-j*13,115,6.,18.),(76+j*16,235-j*7,125,7.8,19.),
                (95+j*13,194+j*6,135,7.2,22.),(143+j*15,197+j*8,125,6.7,18.),
                (185+j*13,225+j*9,123,1.,8.)],
               div=6,profile=HOOK,angle=-7.,cut=.74)
    # Overhanging split shelf. Broad, nearly horizontal on top, returning
    # in a double rolled undercut to the supporting hand.
    crest=[[(267,163,31),(275,203,109),(294,215,147),(326,176,113),(339,145,91),(350,118,61)],
           [(306,99,13),(312,115,138),(319,141,185),(343,154,166),(359,160,124),(379,172,44)],
           [(337,58,-17),(325,83,129),(324,109,194),(367,126,175),(405,148,98),(422,187,14)],
           [(374,30,-17),(356,49,141),(351,84,209),(388,108,204),(451,129,120),(473,153,11)],
           [(445,24,-21),(429,36,163),(413,68,225),(457,89,213),(499,121,156),(555,134,21)],
           [(569,31,-9),(556,43,169),(532,64,221),(550,102,197),(608,113,143),(619,135,13)],
           [(712,47,2),(708,62,155),(676,82,204),(699,106,177),(734,115,134),(742,133,7)],
           [(885,86,6),(887,91,117),(874,107,164),(880,121,126),(892,124,104),(911,141,19)],
           [(1043,117,22),(1040,118,99),(1016,126,128),(1026,133,101),(1047,141,86),(1062,149,28)],
           [(1162,147,9),(1154,151,69),(1141,151,74),(1148,156,63),(1150,160,37),(1157,160,19)]]
    # True interior below, with the top taking the broad planer marks.
    b.loft(np.array(crest,float),div=7,ease=.78,crease=20.)
    b.reed([(294,198,118,9,22),(329,166,153,17,31),(393,151,173,17.,43.),
            (473,140,181,22,49),(582,119,180,16.,44.),(741,118,140,15.,29.),
            (892,125,102,8.,31.),(1098,144,76,1.2,13.)],profile=EDGE,div=5,crease=18.)
    b.reed([(316,111,154,6,31),(344,86,192,12,34),(382,68,204,11,28),(445,60,221,9,17),
            (535,60,212,8,21),(737,91,186,6,17),(960,119,142,3,12),(1112,147,76,1,8)],
           profile=KEEL,angle=23.,div=7)
    b.reed([(283,185,118,6,11),(293,160,108,10,16),(321,121,146,14,16),
            (341,75,155,11,25),(378,48,163,10,29),(448,40,182,4,19)],profile=BEAD)
    return b


def folded():
    b=rock("32_Watching_hands",1.05,.015,.59)
    # At this end the shelf turns down past the right side of the face.
    b.reed([(616,105,83,24,69),(539,127,119,39,67),(498,170,134,43,69),
            (491,232,125,38,66),(479,281,125,38,61),(460,329,130,34,55),
            (451,356,143,36,50),(410,384,145,32,54),(376,393,138,9,52)],
           profile=EDGE,div=8,angle=-21.)
    b.reed([(530,150,139,14,26),(494,188,154,38,37),(486,267,152,33,41),
            (474,300,157,33,28),(461,327,160,18,31),(423,363,160,6,15)],
           profile=BEAD,angle=21.,div=7)
    for i in range(5):
        y=[181.,203.,239.,262.,293.][i]
        b.reed([(448.-4.*i,y+48,172,4,13),(478-6*i,y+18,179,17,24),
                (509.-8.*i,y,173,18,24),(529.-10.*i,y-21,154,6,21),(536-12*i,y-33,126,1,11)],
               profile=SPUR,angle=-28.,div=4,crease=20.)
    b.reed([(145,464,53,28,38),(212,428,92,29,38),(271,416,132,29,43),
            (310,421,173,26,42),(332,431,178,18,39)],profile=BEAD)
    for i in range(4):
        x=275+i*12
        y=402+i*15
        b.reed([(x-19,y+1,134,4,31),(x,y+2,167,9.5,39),(x+27,y+5,191,10,23),
                (x+52,y-1,196,9,23),(x+63,y-9.,185,8,24),(x+69,y-17,174,2,14)],
               profile=EDGE,div=6,ease=.8)
    for i in range(3):
        x=387+i*24
        b.reed([(x+43,327+i*4,140,11,19),(x+4,349+i*7,170,15,27),
                (x-13,375+i*5,192,12,26),(x-20,388+i*5,180,8,21),
                (x-26,392+i*4,164,1,8)],profile=BEAD,div=5)
    # The hand and the rock are one piece. Fan the carved arrises
    # from the knuckle of the elbow and lose them inside the shelf below.
    for j in range(6):
        b.reed([(125+5*j,464-j*12,74+6*j,2,18),(153+5*j,451-j*11,91+5*j,5,20),
                (193+j*3,434-8*j,110+5*j,5.4,22),(224+j*3,423-9*j,137-3*j,5.3,26),
                (247+j*3,421-11*j,147-2*j,4,23),(279+j*4,425-12*j,148-4*j,1.4,18)],
               profile=EDGE,angle=18.,div=7)
    for j in range(4):
        b.reed([(161+3*j,456-11*j,73+6*j,8,15),(163+12*j,472-12*j,51+8*j,9,24),
                (158+21*j,500-11*j,42+9*j,9,40),(155+22*j,536-6*j,38+7*j,6,26),
                (167+21*j,579+10*j,34+6*j,2,18)],
               profile=KEEL,angle=19.,div=6)
    b.reed([(227,426,142,11,27),(260,403,163,12,27),(284,393,180,8.6,26),
            (310,397,196,5,22),(339,402,188,2,15)],profile=BEAD,div=8)
    return b


def humour():
    rim,face,hand=hood(),mask(),folded()
    rim.reed([(158,167,19,3,14),(207,172,57,12,36),(264,169,88,20,52),
              (296,143,97,21,62),(332,100,129,20,50),(368,62,159,8,29)],profile=EDGE)
    rim.reed([(106,164,147,5,26),(179,190,147,13,29),(226,205,155,13.,23.),
              (260,218,159,11,21),(285,219,164,8,21),(303,224,161,2,16)],
             profile=BEAD,angle=-28.,div=8)
    rim.reed([(239,296,52,10,17),(300,310,44,25,44),(353,285,56,41,57),
              (382,228,57,51,61),(385,173,62,40,68),(393,146,23,28,73)],
             profile=BEAD,div=6)
    hand.reed([(274,420,116,17,61),(306,428,131,38,62),(333,418,145,32,61),
               (368,413,128,23,62),(390,398,121,6,26)],profile=BEAD,div=6)
    hand.reed([(395,387,115,12,36),(410,382,131,25,51),(432,377,128,24,47),
               (474,337,113,24,51),(485,286,98,7,39)],profile=BEAD)
    return [face,rim,hand]

if __name__=='__main__':
    import study,block
    study.run(humour()+[block.stock(),block.banks()])
