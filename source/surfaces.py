"""Tileable albedo, height microdetail, signs and app identity."""
from pathlib import Path
import numpy as np
from scipy import ndimage
from PIL import Image,ImageDraw,ImageFont
p=Path(__file__).parent.parent
dst=p/'textures'
rng=np.random.default_rng(9987)
n=512
Y,X=np.mgrid[0:n,0:n]/n
def noise(n):
    return ndimage.map_coordinates(rng.normal(size=(n,n)),[Y*n,X*n],mode='grid-wrap',order=3)
def tex(name,pixels):
    if pixels.ndim==2:pixels=np.stack([pixels]*3,-1)
    Image.fromarray(np.uint8(np.clip(pixels,0,255))).save(dst/(name+'.png'))
def pattern(b,x,y):
    i=np.int32(x*b.shape[0])%b.shape[0];j=np.int32(y*b.shape[1])%b.shape[1]
    return b[i,j]
fine=noise(512)
sand=noise(128)
coarse=noise(12)
fog=noise(4)
silk=noise(32)
splotch=noise(7)+noise(14)*.45
tex("fleck",np.stack([110+fine*25+sand*22+fog*8,114+27*silk+27*coarse+fog*26,106+fine*16+40*np.sin(224*X+coarse*2+np.sin(78*X+fog*2))],-1))
tex("road",190+fine*18+sand*7+fog*5+coarse*4+silk*4-37*(fine>2.04)+26*(fine< -2.02))
tex("lawn",np.stack([211+coarse*9,217+coarse*5,180+coarse*8],-1)+(fine*8+silk*11+sand*11+fog*11+splotch*4)[...,None])
def brick(name,nx,ny,rough,stagger):
    y=Y*ny;x=X*nx+np.floor(y)%2*stagger
    d=np.minimum.reduce([(x%1)/nx,(1-x%1)/nx,(y%1)/ny,(1-y%1)/ny])*n
    values=rng.normal(size=(nx,ny))*rough
    h=pattern(values,(x%nx)/nx,Y)+fine*4+sand*3+coarse*4+218
    h-=np.where(d<1.6,62,np.where(d<2.8,24,0))
    h+=np.where(((x%1)<.5)&(d>1.5)&(d<3.5),30,0)
    tex(name,h)
    dx,dy=np.gradient(ndimage.gaussian_filter(h,1))
    tex(name+'_normal',np.stack([128-2.45*dy,128+2.45*dx,np.full_like(dx,248)],-1))
brick('walk',8,8,7,0)
brick('paving',6,12,10,.5)
brick('brick',7,18,16,.5)
brick('panel',2,2,6,0)
tex('glass',np.stack([181+28*Y,200+32*Y,228+23*Y],-1)+(14*splotch+fog*7+fine*2)[...,None])
tex('cloud',128+fog*35+coarse*24+silk*11+noise(60)*6)
# Icons and lettering use the bundled fonts.
def font(k):
    return ImageFont.truetype(str(p/'ui/RussoOne.ttf'),k)
def word(draw,pos,text,sz,col,limit=1100,anchor='mm'):
    while draw.textlength(text,font=font(sz))>limit:sz-=1
    draw.text(pos,text,font=font(sz),fill=col,anchor=anchor)
def duck(d,x,y,s=1):
    def ell(a,b,w,h,c):d.ellipse((x+s*(a-w),y+s*(b-h),x+s*(a+w),y+s*(b+h)),fill=c)
    ell(0,39,99,66,'#ffb517')
    ell(17,-29,70,75,'#ffdb33')
    ell(81,-13,40,18,'#ee5938')
    ell(48,-45,10,16,'#141c35')
    ell(51,-50,4,5,'white')
    ell(4,-98,61,24,'#1b3853')
    ell(4,-108,61,19,'#fff2d0')
    ell(31,-86,43,9,'#173048')
    ell(-22,38,53,31,'#ffdf3d')
    ell(-28,29,25,11,'#ffed86')
def poster(idx,bg,fg,title,sub,kind):
    im=Image.new('RGB',(1024,512),bg); d=ImageDraw.Draw(im)
    d.ellipse((592,-94,1240,598),fill=fg)
    d.polygon([(0,0),(510,0),(0,69)],fill='#fff0c8')
    for i in range(3):d.polygon([(470+33*i,419),(493+33*i,419),(463+33*i,479),(440+33*i,479)],fill=fg)
    word(d,(310,191),title,152,'#fff5d5',554)
    word(d,(310,313),sub,61,fg,534)
    if kind==0:duck(d,801,270,1.52)
    if kind==1:
        for i in range(3):
            x=735+i*75;y=245+(i%2)*30
            d.ellipse((x-64,y-64,x+64,y+64),fill='#39964b',outline='#fff4c2',width=7)
            d.ellipse((x-31,y-31,x-3,y-3),fill='#a8e55a')
        d.arc((651,80,979,360),0,180,fill='#158166',width=19)
    if kind==2:
        d.rounded_rectangle((738,96,896,416),radius=43,fill='#af3727')
        d.rounded_rectangle((764,48,870,125),radius=25,fill='#fff5d2')
        d.rectangle((738,162,896,332),fill='#ffd739')
        word(d,(817,247),'№5',89,'#a03226',141)
    if kind==3:
        for k in range(6):
            a=k*np.pi/3
            x=818+113*np.cos(a);y=250+113*np.sin(a)
            d.ellipse((x-59,y-59,x+59,y+59),fill='#fff3d4')
        d.ellipse((731,163,905,337),fill='#ffb81b')
        word(d,(818,250),'+',110,'#ff6435')
    im.save(dst/f'poster{idx}.png')
poster(0,'#136c81','#ff6343','КРЯ!','время отдыхать',0)
poster(1,'#117557','#ffce5c','ГОРОХ','всё по горошине',1)
poster(2,'#d33a31','#fba125','КВАС','всему голова',2)
poster(3,'#9b4a98','#f8919e','ВЕСНА','круглый год',3)
im=Image.new('RGBA',(512,512)); d=ImageDraw.Draw(im)
d.rounded_rectangle((10,10,502,502),111,fill='#112642')
d.rounded_rectangle((33,33,479,479),94,fill='#20c5b5')
d.ellipse((71,74,441,444),fill='#173354')
duck(d,226,268,1.48)
word(d,(407,130),'!',180,'#ff5949')
im.save(p/'ui'/ 'icon.png')
im.save(p/'ui'/'game.ico',sizes=[(16,16),(24,24),(32,32),(48,48),(64,64),(128,128),(256,256)])
