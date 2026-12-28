"""Generate the House material library and an edition of six landscape prints."""
import numpy as np
from PIL import Image,ImageDraw,ImageFont,ImageFilter
from pathlib import Path
from math import pi,cos,sin
import random
out=Path(__file__).resolve().parents[1]/"art"
R=np.random.default_rng(23)
random.seed(23)
n=1024
Y,X=np.mgrid[:n,:n]/n
def fnoise(w,h=None):
    if h==None: h=w
    m=R.normal(size=(h,w)).astype("f")
    return np.asarray(Image.fromarray(np.pad(m,2,'wrap')).resize((n,n),Image.Resampling.BICUBIC,box=(2,2,w+2,h+2)))
def save(name,data):
    Image.fromarray(data.clip(0,255).astype('uint8')).save(out/(name+'.jpg'),quality=94,subsampling=0)
def tint(data,color,weight):
    return color+data[...,None]*weight
def fbm(): return sum(fnoise(2**i)/1.7**(i-2) for i in range(2,11))
dust=fnoise(1024)
s=fbm()
vein=13*np.exp(-np.abs(s*13))+8*np.exp(-np.abs(s*4))
save('travertine',tint(.28*fnoise(4,81)+.28*fnoise(7,290)+.4*fbm()+.29*dust,[225,211,188],[12,12,12])-vein[...,None]*.38)
vein=vein+20*np.exp(-np.abs(s*45))+.6*(s*5)**2/10
tile=tint(.7*fbm()+.24*dust,[234,221,200],[6,6,7])-vein[...,None]
tile[::256,:,:]*=.73
tile[:,::256,:]*=.73
tile[1::256,:,:]*=1.07
tile[:,1::256,:]*=1.07
save('marble',tile)
for i,(base,amp) in enumerate([([89,52,33],[19,15,13]),([194,155,112],[13,15,15])]):
    u=X+.006*fnoise(5,2)+.002*fnoise(11,4)+.001*fnoise(31,7)
    g=np.sin(u*2*pi*9)*.33+np.sin(u*2*pi*61)*.18+fnoise(14,2)*.51+fnoise(202,5)*.48+fnoise(370,30)*.3+fnoise(640,25)*.21+.18*dust
    timber=tint(g,base,amp)
    timber[:,::512]*=.75
    save(['walnut','oak'][i],timber)
save("weave",tint(.37*fbm()+.4*dust+.26*np.cos(Y*2*pi*356)+.24*np.sin(X*2*pi*422),[201,188,170],[21,21,21]))
save("carpet",tint(.73*dust+.36*fnoise(360,210)+.28*fnoise(18,74)+.12*fnoise(58,12)+.1*fnoise(9),[174,158,142],[31,31,31]))
shadow=Image.new("L",(256,256))
d=ImageDraw.Draw(shadow)
d.rounded_rectangle((41,44,215,212),radius=30,fill=142)
shadow=shadow.filter(ImageFilter.GaussianBlur(radius=23))
sh=Image.new("RGBA",(256,256),(41,24,12,0))
sh.putalpha(shadow)
sh.save(out/"contact.png")
palettes=[
['f1ddba','b49f82','af7453','596877','294454','ecbf73'],
['94cbd1','e6dfc7','b4bdad','609297','2e5858','eac36d'],
['faf2df','d0b476','cb9261','934b35','363340','ecbd95'],
['dde4eb','c6c6b4','899fa7','2d5c7c','1c344b','ecc870'],
['dfcdc3','e2b79d','c78274','706070','353853','ebc695'],
['d6c593','e8dcc1','adb19c','687655','333d34','f5d496']]
def rgb(x): return np.array(tuple(bytes.fromhex(x)))
for i,pal in enumerate(palettes):
    c=list(map(rgb,pal))
    p=Y[...,None]
    image=c[0]*(1-p)+c[1]*p
    x=[.68,.28,.74,.52,.32,.64][i]
    y=.38+.03*(i%3)
    r=.06+.02*(i%2)
    image[((X-x)*1.62)**2+(Y-y)**2<r*r]=c[5]*1.1
    for a in range(4):
        h=.47+.075*a+.2*(X-.5)*(-1)**(i+a)+sum(fnoise(2**j,1)[0]/(j*j)*.25 for j in range(2,9))
        image=np.where((Y>h)[...,None],c[a+1]+(Y-h)[...,None]*34,image)
    line=fnoise(9,507)*.005
    image=np.where((Y>.714+line)[...,None],image[np.clip(((1.43-Y+line*3)*n).astype(int),0,n-1),np.arange(n)]*.69+c[3]*.31,image)
    image[(Y>.72)&(abs(X-x)<.008+abs(line)*3)&(line<-.0035)]=c[5]
    image+=((fnoise(16,480)*.45+fnoise(380,43)*.4+fnoise(1024)*.71+fbm()*.32)*9)[...,None]
    for j in range(80):
        u=random.randrange(n); v=random.randrange(n); l=random.randrange(4,80)
        image[v:v+random.randrange(1,4),u:u+l]=c[5]*1.02
    save('land_'+str(i),image)
def font(px,b=False):
    return ImageFont.truetype('C:/Windows/Fonts/segoeui'+('b' if b else '')+'.ttf',px)
for i,(heading,sub,accent) in enumerate([('Collection','READING ROOM','8ce8dd'),('House network','LIVE SYSTEMS','ffbb7e'),('The Watch','DUTY REGISTER','ecdb9a'),('Proceedings','ASSEMBLY','aed7fe')]):
    W,H=1536,864
    im=Image.new('RGB',(W,H),'#081c2b')
    d=ImageDraw.Draw(im)
    ac='#'+accent; muted='#709aaa'; line='#2b5268'
    d.text((72,45),'O A M     /     '+sub,font=font(24,True),fill=ac)
    d.text((1460,44),'01    /    04',font=font(24),fill='white',anchor='ra')
    d.line((72,105,1460,105),fill=line,width=2)
    d.text((65,138),heading,font=font(74),fill='white')
    for j,t in enumerate([['Manuscripts','Field editions','Periodicals','Audio archive','Indexes'],['Studios','Mainframe','Vault','Concourse','Garden relay'],['Briefings','Operations','Research','Registry','Stewardship'],['Programme','Addresses','Discussion','Minutes','Resolutions']][i]):
        y=282+j*94
        d.text((74,y),'0'+str(j+1),fill=ac,font=font(23))
        d.text((150,y-8),t,fill='white',font=font(33))
        d.rounded_rectangle((529,y+13,784,y+18),3,fill=line)
        d.rounded_rectangle((529,y+13,529+random.randrange(65,256),y+18),3,fill=ac)
        d.line((72,y+65,784,y+65),fill=line,width=2)
    cx,cy=1150,447
    for j in range(12):
        r=260-j*17
        d.ellipse((cx-r,cy-r,cx+r,cy+r),outline=line,width=1)
        a=random.randrange(360)
        d.arc((cx-r,cy-r,cx+r,cy+r),a,a+random.randrange(40,270),fill=ac if j%3==0 else muted,width=4 if j%3 else 8)
    for j in range(90):
        a=j*pi/45
        d.line((cx+273*cos(a),cy+273*sin(a),cx+282*cos(a),cy+282*sin(a)),fill=muted,width=2)
    d.text((cx,cy),'0'+str(i+1),font=font(56),fill=ac,anchor='mm')
    d.line((72,773,1460,773),fill=line,width=2)
    d.text((72,796),'O A M      H O U S E',fill=muted,font=font(20,True))
    d.text((1460,796),'D I R E C T O R Y     /     '+sub,fill=ac,font=font(20),anchor='ra')
    im.save(out/('lcd_'+str(i)+'.png'))
