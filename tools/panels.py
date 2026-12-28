"""Pale veneer and anodized-blue LC directories after the reference display walls."""
from PIL import Image,ImageDraw,ImageFont
import numpy as np
from pathlib import Path
out=Path(__file__).resolve().parents[1]/"art"
rng=np.random.default_rng(304)
n=1024
def noise(w,h):
    return np.asarray(Image.fromarray(rng.normal(size=(h,w)).astype("f")).resize((n,n),Image.Resampling.BICUBIC))
x,y=np.mgrid[:n,:n]/n
a=noise(24,3)*3+noise(174,4)*4+noise(900,20)*3+noise(1024,1024)*2
Image.fromarray((a[...,None]*[1,1.1,1.25]+[222,207,185]).clip(0,255).astype("uint8")).save(out/'ash.jpg',quality=94)
a=noise(3,3)*2.1+noise(12,12)*1.3+noise(81,81)*1.57+noise(1024,1024)*1.72
a[::256,:]-=30;a[:,::256]-=30
a[1::256,:]+=6;a[:,1::256]+=6
Image.fromarray((a[...,None]*[1,1.1,1.25]+[238,228,213]).clip(0,255).astype("uint8")).save(out/'marble.jpg',quality=95)
def font(px,b=False):
    return ImageFont.truetype('C:/Windows/Fonts/segoeui'+('b' if b else '')+'.ttf',px)
for i,columns in enumerate([['Library','Periodicals','Manuscripts','New editions','Reading rooms'],['Power','Air handling','Storage','Relay','Diagnostics'],['Office','Records','Planning','Research','Administration'],['Addresses','Lectures','Sessions','Press','Council']]):
    w,h=1440,810
    blue=[(0,93,152),(14,91,138),(32,112,158),(16,87,136)][i]
    c=np.array(blue)+np.linspace(32,-21,h)[:,None,None]+np.zeros((1,w,3))
    im=Image.fromarray(c.clip(0,255).astype('uint8'))
    d=ImageDraw.Draw(im)
    d.text((58,45),['C O L L E C T I O N S','B U I L D I N G    S Y S T E M S','T H E    W A T C H','P R O G R A M M E'][i],font=font(32,True),fill='white')
    d.text((w-59,49),'O A M     /     0'+str(i+1),anchor='ra',font=font(26),fill='white')
    d.line((59,111,w-59,111),fill='#b0e4fe',width=2)
    for col,t in enumerate(columns):
        x=58+col*268
        d.rectangle((x,149,x+251,716),fill='#60b8df' if col%2==0 else '#489cd1')
        d.rectangle((x,149,x+251,199),fill='#c8ecf8')
        d.text((x+125,173),t,anchor='mm',font=font(23,True),fill='#125582')
        for j in range(12):
            y=217+j*41
            d.text((x+12,y),str((col+1)*100+j+1),fill='white',font=font(18,True))
            u=int(rng.integers(30,115))
            d.rectangle((x+66,y+6,x+66+u,y+9),fill='#d8f7ff')
            d.rectangle((x+66,y+15,x+52+u,y+17),fill='#9fdfec')
            d.text((x+232,y),str(int(rng.integers(3,97))),fill='white',font=font(17),anchor='ra')
    d.line((59,746,w-59,746),fill='#b0e4fe',width=2)
    d.text((60,755),'O A M    H O U S E',font=font(18),fill='#97d3ff')
    im.save(out/('lcd_'+str(i)+'.png'))
