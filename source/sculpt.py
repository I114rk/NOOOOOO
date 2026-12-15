"""Original Sculta-Pipe assemblies for НЕЕЕЕТ!
Regenerate the .sculta sources with Python, then export each one with
sculta eval --strict --scene --out models/NAME.glb source/sculta/NAME.sculta
X right, Y forward, Z up. Centimetres in Sculta, metres on glTF export.
"""
from pathlib import Path
from math import *
out=Path(__file__).parent/'sculta'
out.mkdir(exist_ok=True)
data=[]
pal={
"petrol":("12515c",.42,.27),"jade":("19c8b3",.39,.23),"deep":("0e2438",.27,.36),
"ink":("0b1626",.1,.38),"bright":("a3f6eb",.34,.23),"vanilla":("ffeece",.16,.27),
"gold":("ffa32b",.48,.24),"butter":("ffdb58",.42,.21),"bronze":("b34b19",.42,.33),
"red":("ef3d32",.25,.25),"pink":("fe688b",.18,.27),"chrome":("9db5c2",.72,.23),
"coal":("283347",.56,.31),"wood":("b95123",.04,.39),"maple":("ee913d",.04,.34),
"bark":("743424",.04,.46),"copper":("e0753d",.48,.31),
"glove":("23364b",0,.66),"leather":("142235",0,.55),"fabric":("087987",0,.69),
"pad":("415670",0,.62),"knit":("f59a24",0,.64),"stitch":("f5db96",0,.54),
"gumm":("1c2231",.0,.76),"paint":("ef522f",.26,.24),"screen":("254565",.54,.18),
"light":("ffe8a6",.16,.17),"pine":("48a17c",.0,.56),"sun":("ffbd21",.12,.38),
"duck":("ffcf25",.05,.31),"tangerine":("ff7326",.02,.37),"sugar":("fffced",0,.4),
"rubber":("c64937",0,.53),"bottle":("479dd5",.24,.23),"darkcard":("a36336",0,.9),
"card":("d99b58",0,.88),"tape":("ffe0a2",0,.58),"grass":("77bb62",.02,.65)}
def mat(col):
    key,me,ro=pal[col]
    c=tuple(round(int(key[i:i+2],16)/255,4) for i in [0,2,4])
    return f'mat("{col}", color={c}, metallic={me}, roughness={ro})'
def part(n,obj,c,at=None,r=None,s=None,b=0,smooth=0,bs=2):
    if b: obj+=f" | bevel(all,{b},segs={bs})"
    if s: obj+=' | scale'+str(s)
    if r: obj+=' | rot'+str(r)
    if at: obj+=' | move'+str(at)
    if smooth: obj+=f" | smooth(angle={smooth})"
    data.append(f"{n} = {obj} | {mat(c)}")
def box(n,d,p,c,b=0,r=None,bs=2):
    part(n,'box'+str(d),c,p,r,b=b,bs=bs,smooth=44 if b else 0)
def ball(n,d,p,c,r=None,N=12):
    part(n,f'sphere(1,segs={N})',c,p,r,d,smooth=80)
def cyl(n,rad,L,p,c,axis='z',N=16,r=None,b=0):
    part(n,f'cyl({rad},{L},segs={N},axis={axis})',c,p,r,b=b,smooth=48 if N>=10 else 0)
def ring(n,R,w,p,c,r=(90,0,0),N=20):
    part(n,f'torus({R},{w},segs={N})',c,p,r,smooth=70)
def tube(n,path,w,c):
    part(n,f'tube({path},r={w})',c,smooth=60)
def lathe(n,points,p,c,r=None,N=24):
    part(n,f'revolve({points},segs={N})',c,p,r,smooth=48)
def star(n,r1,r2,z0,z1,p,c,r=None):
    pts=[(round((r1 if i%2==0 else r2)*cos(pi*i/5+pi/2),4),round((r1 if i%2==0 else r2)*sin(pi*i/5+pi/2),4)) for i in range(10)]
    part(n,f'extrude2d({pts},{z0},{z1})',c,p,r)
def save(name):
    (out/(name+'.sculta')).write_text('units("cm")\n'+'\n'.join(data)+'\n',encoding='utf8')
    print(name,len(data))
    data.clear()

# Carnival popper with a duck mascot, twin cushions, tank and brass bell.
box('lacquer',(15,33,16),(0,11,-1),'petrol',3,bs=4)
box('hull',(15.7,30,12.5),(0,10,1.3),'jade',2.7,bs=4)
box('saddle',(13,32,5.2),(0,10,6),'vanilla',2.2,bs=3)
box('bonnet',(9,30,3.8),(0,10,7.3),'deep',1.7,bs=3)
box('racing',(2.4,28,0.5),(0,10,9.12),'gold',.22)
box('heel',(14.5,4,14.2),(0,-5,-.4),'deep',1.8,bs=3)
box('chin',(11,25,5.4),(0,12,-7.3),'coal',1.6)
box('shoulder',(11,24,10),(0,-16,-6.8),'wood',3.3,(9,0,0),4)
box('cap',(11.5,4,10.5),(0,-25,-8.2),'leather',1.6,(9,0,0))
for i in [-1,1]:
    a='L' if i<0 else 'R'
    box('fairing'+a,(1.9,25,8),(i*7.4,10,.4),'jade',.85)
    box('badge'+a,(.75,12,5.7),(i*8.34,4,.45),'petrol',.34)
    for k in range(3):
        box(a+'dart'+str(k),(.49,1.25,4),(i*8.79,1+k*2.7,.45),'butter',.19,(-26,0,0))
    for k in range(4):
        box(a+'air'+str(k),(.43,1.25,4.6),(i*8.34,13+k*2.3,.5),'deep',.2,(-20,0,0))
    for k in range(2):
        cyl(a+'latch'+str(k),1.25,1.5,(i*7.7, -1+24*k,-4.8),'gold','x',12)
        cyl(a+'fastener'+str(k),.65,.3,(i*8.5,-1+24*k,-4.8),'coal','x',6)
    box('rail'+a,(1.1,22,1.15),(i*5.25,11,7.43),'copper',.48)
# Pressure dial. The pointer animates with each pop.
for n,R,L,y,h,c in [('back',6,3,-7,2.4,'petrol'),('brim',5.5,2,-8,2.4,'gold'),('dial',4.68,.46,-9.12,2.4,'vanilla')]:
    cyl(n,R,L,(0,y,h),c,'y',32)
ring('rim',5.04,.59,(0,-9.1,2.4),'butter',N=32)
for k in range(11):
    t=radians(-118+k*23.6)
    box('tick'+str(k),(.4,.14,1.15),(round(3.63*sin(t),4),-9.42,round(2.4+3.63*cos(t),4)),'red' if k<3 else 'petrol',.05,(0,round(degrees(t),4),0))
cyl('gong',.95,.75,(0,-9.65,2.4),'deep','y')
tube('spring',[(-5,17,5),(-8,22,4),(-9,27,1),(-9,30,-4),(-6,35,-7)],.82,'red')
tube('cable',[(-4,-5.7,-3),(-7,-6,-5),(-8,-3,-7),(-8,4,-8),(-6,9,-9)],.63,'copper')
save('popper')
lathe('tank',[(4,19),(5.5,24),(5.5,29),(5.1,30),(5.1,62),(6,68),(5.6,72)],(0,0,1.4),'coal',(-90,0,0),32)
lathe('horn',[(4.9,61),(5.9,63),(6.2,68),(6.8,72),(8.6,77),(9.9,79),(10,81),(8.8,82),(7.7,81),(6.1,76),(4.1,69),(4.1,62),(4.9,61)],(0,0,1.4),'gold',(-90,0,0),32)
ring('mouth',9.17,1.04,(0,81.1,1.4),'butter',N=32)
ring('bumper',7.0,.75,(0,72,1.4),'red',N=28)
for i,(y,r,h,c) in enumerate([(27,6.6,3.5,'gold'),(30,6.14,2,'deep'),(32,5.99,1,'butter'),(57,5.6,2,'jade'),(60,6.4,3,'deep'),(63,6.7,2.7,'jade'),(65,6.4,1.3,'bright')]):
    cyl('hoop'+str(i),r,h,(0,y,1.4),c,'y',24,b=.24)
for k in range(6):
    t=2*pi*k/6
    cyl('stripe'+str(k),.52,25,(round(5.1*sin(t),4),44,round(1.4+5.1*cos(t),4)),'jade' if k%2 else 'chrome','y',10)
for k in range(6):
    box('fin'+str(k),(5.8,1.6,1.3),(0,32+4*k,6.95),'petrol',.5)
cyl('piston',3.8,46,(0,41,-7.4),'chrome','y',24)
cyl('nose',4.2,6,(0,63,-7.4),'petrol','y',24,b=.45)
cyl('cherry',3.35,2,(0,66.4,-7.4),'red','y',24,b=.44)
box('neck',(6.2,4.4,12.5),(0,60,-2.8),'deep',1.7)
# Rubber mascot at the end of the moving tube.
ball('ducky',(2.9,3.7,2.25),(0,67,9.4),'duck',N=16)
ball('head',(2.55,2.28,2.5),(0,66,12),'duck',N=16)
ball('beak',(1.9,1.56,.72),(0,63.96,11.38),'tangerine')
for k in range(2):
    ball('eye'+str(k),(.42,.34,.6),((k-.5)*2.34,64.04,12.5),'ink')
    ball('wing'+str(k),(.83,2.22,1.27),((k-.5)*4.7,67.1,9.3),'butter')
save('bell')
lathe('woodslide',[(4.5,29),(6.1,30),(6.8,33),(6.1,36),(5.9,48),(6.8,51),(6.5,53),(5.4,54)],(0,0,-7.8),'wood',(-90,0,0),24)
for k in range(9):
    ring('grain'+str(k),6,.57,(0,34+k*1.98,-7.8),'maple' if k%2==0 else 'bark')
for k in [0,1]:
    cyl('rim'+str(k),6.6,2.4,(0,30+23*k,-7.8),'bronze','y',24,b=.5)
    ring('gold'+str(k),6.26,.63,(0,29+25*k,-7.8),'butter')
save('slide')
lathe('sleeve',[(1.8,0),(2.08,.4),(2.08,7),(1.6,7.45)],(0,0,0),'red',N=20)
cyl('cup',2.24,2.4,(0,0,.95),'gold',N=20,b=.29)
ring('seal',1.98,.18,(0,0,6.6),'vanilla',(0,0,0),16)
star('confetti',1.44,.65,-.42,-.22,(0,0,0),'vanilla')
save('pop')
# The palm cradles the moving grip from below. Fingers are articulated lobes.
ball("palm",(7.1,8.7,3.8),(-1,41,-14.5),'glove',(0,20,0),16)
ball("heel",(5.5,6.1,4.7),(-5.3,36,-14.4),'leather',(13,13,23))
for i in range(4):
    y=35.9+3.32*i
    ball('finger'+str(i),(3.8,1.96,2.4),(4.9,y,-13.1),'pad',(0,-35,0))
    ball('tip'+str(i),(2.09,1.86,3.6),(6.96,y,-9.6-i*.22),'leather',(0,-7,0))
    box('zip'+str(i),(1.54,2.28,1.3),(8.2,y,-10.65),'gold',.53,(0,-6,0))
ball("thumb",(3.15,7.77,3.54),(-7.3,39,-8.7),'glove',(19,13,-8),16)
ball("thumbtip",(2.87,4.3,3.1),(-6.64,43.85,-6.47),'pad',(23,0,-12),16)
box("thumbband",(1.13,3.38,1.9),(-9.45,39.2,-7.54),'knit',.47,(22,3,-12))
ball("outer",(2.56,6,3.9),(-8.8,36.4,-12.55),'pad',(8,4,0))
save('mitt')
# Right hand sits under the counter; long sleeve for every field of view.
ball('palm',(5.6,6.8,7.7),(4.3,1.4,-11.65),'glove',(-6,18,8),16)
for k in range(4):
    ball('digit'+str(k),(5.15,2.77,1.88),(-.2,6.23,-7.5-k*3.13),'pad',(3,0,9))
    ball('end'+str(k),(2.28,3.3,1.9),(-4.3,4,-7.5-k*3.13),'leather',(8,0,2))
ball('thumb',(3.4,6.3,3.55),(5.8,-1.7,-8.94),'pad',(20,0,12))
box('stripe',(2,6.8,3),(8.5,1.1,-13),'knit',1)
save('grip')
lathe('coat',[(10,-56),(11.3,-43),(10.8,-24),(9.5,-18),(9.8,-13),(8.4,-9),(6,-6)],(0,0,0),'fabric',N=16)
lathe('cuff',[(7.9,-12),(8.8,-10),(7.7,-8),(7.25,-2),(5.5,1.4)],(0,0,0),'knit',N=16)
for k in range(3):
    ring('stitch'+str(k),7.51+k*.22,.43,(0,0,-3-k*2.7),'stitch',(0,0,0),16)
ring('seam',9.76,.7,(0,0,-14),'jade',(0,0,0),16)
ring('second',10.63,1.43,(0,0,-21),'vanilla',(0,0,0),16)
save('sleeve')
# Cars face forward in +Y, local wheels on X. Body paint is a tint mask.
for van in (False,True):
    box('skirt',(174,422,51),(0,0,60),'paint',13)
    box('belt',(181,424,32),(0,0,83),'paint',11)
    box('seam',(181.7,413,5),(0,0,67),'gumm',2.2)
    if not van:
        part('cab','loft([(94,[(-84,-152),(84,-152),(84,111),(-84,111)]),(157,[(-71,-107),(71,-107),(71,50),(-71,50)])],segs=12)','screen')
        box('roof',(147,176,12),(0,-26,157),'paint',5.5)
    else:
        box('van',(177,371,124),(0,-23,126),'paint',14)
        box('windows',(179,346,58),(0,-15,137),'screen',9)
        box('roof',(179,374,19),(0,-23,183),'vanilla',8)
        box('visor',(156,19,6),(0,157,169),'vanilla',2.5)
    for k,i in enumerate([-1,1]):
        a='L' if i<0 else 'R'
        x=82*i
        if not van:
            tube(a+'pillar',[(x,112,92),(i*71,52,157)],4.85,'paint')
            tube(a+'rear',[(x,-151,94),(i*70,-104,157)],6.8,'paint')
            tube(a+'post',[(i*84,-25,92),(i*71,-25,157)],4.5,'gumm')
            tube(a+'trim',[(i*85,-155,98),(i*85,115,98)],1.74,'chrome')
        else:
            for j in range(4):
                box(a+'beam'+str(j),(11,11,72),(i*85,141-j*101,135),'paint',3.3)
            box(a+'bar',(6,351,7),(i*89,-15,105),'vanilla',2)
        box(a+'mirror',(21,14,13),(i*94,73,109),'gumm',5.3)
        box(a+'glass',(17,5,9),(i*95,67,109),'chrome',2)
        for j,y in enumerate([-138,137]):
            b=a+str(j)
            cyl(b+'rim',37,24,(x,y,37),'gumm','x',20,b=4)
            cyl(b+'tire',26,5,(i*94,y,37),'coal','x',20,b=1.6)
            cyl(b+'hub',19,6,(i*96,y,37),'chrome' if not van else 'vanilla','x',16,b=2)
            cyl(b+'cap',8,8,(i*96,y,37),'deep','x',12,b=2)
            for m in range(4):
                cyl(b+'nut'+str(m),3,3,(i*99,y+round(13*sin(m*pi/2)),37+round(13*cos(m*pi/2))),'coal','x',6)
            box(b+'handle',(5,22,5),(i*91,y*.46-42,86),'chrome',2.1)
        box(a+'light',(39,12,22),(i*58,210,77),'light',5.9)
        box(a+'sign',(11,14,21),(i*79,208,76),'gold',4.5)
        box(a+'stop',(46,11,24),(i*58,-211,80),'red',4.7)
        box(a+'turn',(17,12,10),(i*58,-213,79),'gold',3.3)
        box(a+'bump',(180,18,14),(0,211*i,48),'gumm',6)
        box(a+'number',(47,5,13),(0,221*i,51),'sugar',1.8)
        for j in range(5):
            box(a+'digit'+str(j),(3,2,7),(j*7-14,224*i,51),'ink',.6)
    box('nose',(73,11,25),(0,212,78),'ink',4)
    for j in range(3):
        box('grill'+str(j),(71,6,3),(0,217,72+j*6.7),'chrome',1.3)
    cyl('emblem',8.4,5,(0,220,78),'chrome','y',12)
    star('star',6,3,0,1,(0,223,78),'gold',(-90,0,0))
    box('boot',(62,12,20),(0,-210,79),'gumm',4)
    save('bus' if van else 'sedan')

# The city mascot and the collectible badges.
ball('body',(31,42,26),(0,3,29),'duck',N=20)
ball('head',(26,24,24),(0,-16,56),'duck',N=20)
ball('bill',(19,18,7),(0,-35,51),'tangerine',N=16)
ball('lip',(18,14,5),(0,-35,46.6),'gold',N=16)
for k,i in enumerate([-1,1]):
    ball('eye'+str(k),(3.9,3.5,5.75),(i*11,-37,60),'ink')
    ball('shine'+str(k),(1.36,1.1,1.76),(i*11-1,-40,62),'sugar')
    ball('wing'+str(k),(9.8,25,14),(i*26,6,29),'gold',(14,0,0),16)
cyl('crown',16,6,(0,-14,78),'deep',N=18,b=2.2)
ball('cap',(17.6,17,8),(0,-14,83),'vanilla',N=16)
star('brass',4,2,0,2,(0,-30.7,82),'gold',(90,0,0))
ball('tail',(16,17,9),(0,35,38),'duck',(27,0,0))
save('duck')
# The cast. Each prefix marks a rigidly skinned region with its own local origin.
# Layout is in character space with positive Y toward the viewer.
pal.update({
 "skin":("ef9961",0,.66),"flush":("eb7355",0,.63),"hair":("533335",.0,.62),
 "coat":("15b09b",.03,.59),"trim":("ffc543",.03,.52),"pants":("23465d",.03,.62),
 "mouth":("521c33",0,.74),"tongue":("ff6078",0,.58),"iris":("3b7c98",0,.24)})
ball('hips_seat',(25,17,14),(0,0,2),'pants')
box('hips_waist',(47,32,8),(0,0,5),'gumm',3.6)
box('hips_buckle',(13,3.8,7.4),(0,16.3,5),'gold',1.8)
box('hips_loop',(6.4,1.3,3.4),(0,18,5),'ink',.57)
part('body_chest','revolve([(18,0),(24,3),(26,16),(24,35),(28,43),(23,49),(10,54)],segs=16)','coat',s=(1,.74,1),smooth=54)
ball('body_neck',(12.4,11,13),(0,0,52),'skin')
part('body_collar','torus(13,3,segs=16)','trim',(0,0,50),s=(1,.9,.88),smooth=60)
box('vest_zip',(1.6,2.1,39),(0,18.3,24),'vanilla',.7)
for i in [-1,1]:
    a='L' if i<0 else 'R'
    box('vest_'+a,(12.6,3,10),(i*11,16.4,12),'trim',1.24,(0,0,-12*i))
    box('tie_'+a,(11,4,10),(i*7,15.8,44),'sugar',1.6,(0,32*i,0))
    box('dung_'+a,(5,3.3,24),(i*12,15.9,37),'pants',1.4)
    cyl('dung_button'+a,2.34,2,(i*12,18.1,29),'gold','y',10)
box('dung_bib',(32,6.6,27),(0,16,16),'pants',2.4)
box('dung_patch',(16,1.7,9),(0,19.5,20),'trim',.77)
box('tie_knot',(8,5,8),(0,17,41),'red',1.6,(0,45,0))
part('tie_silk','extrude2d([(0,3),(6,9),(3,39),(-3,39),(-6,9)],-1.6,1.6)','red',(0,19.5,0),(90,0,0))
for i in range(3):
    part('stripes_band'+str(i),f'cyl({26.64-i*.56},4.33,segs=16)','vanilla',(0,0,14+i*11),s=(1,.74,1),smooth=45)
box('hood_muff',(29,5.6,13),(0,17,14),'trim',2.4)
ball('hood_back',(24,17,12),(0,-11,42),'coat')
for i in range(2):
    tube('hood_string'+str(i),[(i*14-7,12,50),(i*14-7,18,43),(i*13-6,19,30+i*3)],.92,'sugar')
ball('arm_shoulder',(10.4,11.1,12.5),(0,0,-5),'coat')
part('arm_upper','revolve([(6.5,-30),(9,-25),(10,-7),(8,1)],segs=12)','coat',smooth=58)
cyl('arm_cuff',9.16,4.2,(0,0,-21),'trim',N=12)
part('fore_elbow','revolve([(6.1,-23),(7.5,-18),(8.2,-4),(6.1,3)],segs=10)','skin',smooth=68)
ball('fore_joint',(8,8,7),(0,0,0),'skin')
ball('fore_mitt',(8.2,9.3,10.4),(0,.7,-26),'skin')
ball('fore_thumb',(4.72,5.3,6.2),(0,7.5,-24),'skin',(17,0,0),10)
for j in range(3):
    ball('fore_digit'+str(j),(3.4,4.4,6.2),(0,5.34-j*5.2,-31.6-1.1*(j%2)),'skin',N=8)
cyl('watch_band',7.9,5.44,(0,0,-15),'trim',N=12)
cyl('watch_dial',4.4,2.72,(-7,0,-15),'chrome','x',12)
cyl('watch_face',3.4,2.92,(-7.3,0,-15),'deep','x',12)
part('leg_thigh','revolve([(9,-40),(10.8,-33),(11.64,-11),(12,4)],segs=12)','pants',smooth=52)
ball('leg_knee',(10.24,10.62,10.35),(0,0,-36),'pants',N=10)
part('shin_calf','revolve([(8.4,-32),(9,-23),(10.33,-12),(9.9,0)],segs=12)','pants',smooth=54)
cyl('shin_sock',9.54,5.1,(0,0,-24),'vanilla',N=12)
box('shin_sole',(20.5,32,5.7),(0,5.74,-43.1),'vanilla',2.75)
box('shin_sneaker',(20,31,12.5),(0,5.6,-37),'ink',5.9)
ball('shin_flat',(10,10,9),(0,.3,-33.5),'ink',N=10)
for i in range(2):
    box('shin_lace'+str(i),(14.6,2.3,2.3),(0,9.8+i*4.4,-30.45-i*.63),'trim',1)
save('wardrobe')

ball('face_head',(28,24.5,28),(0,0,24),'skin',N=20)
ball('face_cheeks',(25.5,22.2,17.6),(0,3,13),'skin',N=16)
ball('face_schnoz',(7.1,8.4,6.1),(0,25.9,22.3),'flush',N=14)
ball('face_tip',(5.8,7.66,5.1),(0,27,23.5),'skin',N=12)
for i in [-1,1]:
    a='L' if i<0 else 'R'
    ball('face_ear'+a,(6.8,5.2,8.2),(i*26.2,0,20),'skin')
    ball('face_rose'+a,(4.5,2.1,5.6),(i*28,3.7,20.2),'flush',N=10)
    ball('face_freckle'+a,(4.1,1.9,2.75),(i*17.6,19.74,16.5),'flush',(0,0,-26*i),10)
    ball('eyes_white'+a,(8.56,6.9,9.84),(i*9.7,0,0),'sugar',N=14)
    ball('eyes_iris'+a,(4,2.91,5.77),(i*8.46,5.78,.44),'iris')
    ball('eyes_dark'+a,(3.21,2.26,4.85),(i*8.46,6.83,.47),'ink')
    ball('eyes_spark'+a,(1.27,1.25,1.58),(i*8.46+1,8.6,2.5),'sugar',N=8)
    box('brow_arch'+a,(14.66,4.3,4.4),(i*10,0,.54),'hair',2.04,(0,i*15,-i*21))
    ball('stache_side'+a,(10.6,3.45,3.66),(i*8.69,26.8,16.6),'hair',(0,i*11,-i*10))
    ring('spec_frame'+a,10.35,1.32,(i*11,27.8,31),'ink',(90,0,0),16)
    box('spec_bar'+a,(2,27,2.6),(i*23,14.4,31),'ink',.91,(0,0,i*9))
    ball('shades_lens'+a,(11.97,4.1,9.64),(i*12,27.74,30),'screen')
    box('shades_brow'+a,(24,4,4.6),(i*12,28.5,36),'ink',1.55)
box('spec_bridge',(6,2.5,2.4),(0,28.4,31),'ink',.94)
box('shades_bridge',(13,3,3),(0,29,30),'ink',1.44)
ball('lips_cavity',(11.4,4.3,8.9),(0,0,0),'mouth',N=16)
box('lips_teeth',(14.55,2.52,3.6),(0,3.31,5.1),'sugar',1.21)
ball('lips_tongue',(7.26,2,3.65),(0,3.29,-4.5),'tongue',N=12)
ball('bald_fringe',(26.6,18.9,19.4),(0,-6,26),'hair')
ball('crop_wig',(28.96,24,18.66),(0,-3.3,39.13),'hair',N=16)
ball('crop_quiff',(21.93,11.4,10),(7.9,11.64,47.5),'hair',(0,-7,-13))
ball('crop_wave',(16.4,6.8,7.6),(12.3,14.36,51.4),'hair',(0,-20,-10))
for i in range(9):
    t=i*pi*2/9
    ball('curl_wig'+str(i),(11.45,12,11+(i%3)*1.5),(round(cos(t)*22,4),round(sin(t)*17-2,4),44+(i%2)*2),'hair',N=10)
ball('curl_top',(25,21,16.67),(0,0,51.94),'hair')
ball('bob_hair',(31,24,27),(0,-6,32),'hair',N=16)
for k,i in enumerate([-1,1]):
    ball('bob_side'+str(k),(9.4,15,22.5),(i*24,-2,19.5),'hair',(0,-i*9,0))
ball('bob_sweep',(20.1,9.43,10),(9,14,46.21),'hair',(0,-13,-10))
part('cap_dome','revolve([(29,39),(29.7,42),(28.2,49),(22,55),(10,60),(3,61)],segs=16)','trim',s=(1,.87,1),smooth=60)
cyl('cap_nub',4,3.4,(0,0,61),'coat',N=12,b=1.5)
ball('cap_bill',(26,19,3.2),(0,21,40.5),'trim',N=14)
star('cap_logo',7,3,0,3,(0,23,49),'vanilla',(-90,0,0))
part('wool_hat','revolve([(27,39),(29,44),(27,54),(16,63),(4,66)],segs=16)','coat',s=(1,.9,1),smooth=54)
part('wool_rib','cyl(30,8,segs=16)','trim',(0,0,41),s=(1,.9,1),smooth=52)
ball('wool_pom',(9,9,9),(0,0,67),'trim')
part('hard_dome','revolve([(30,36),(29,45),(26,53),(16,60),(3,62)],segs=16)','gold',s=(1,.91,1),smooth=57)
box('hard_ridge',(9,47,16),(0,0,54),'gold',4.4)
ball('hard_rim',(34,33,3),(0,4,39),'butter',N=16)
ball('bun_hair',(28.9,24.3,21),(0,-4,37.5),'hair',N=16)
ball('bun_knot',(15,16,14),(0,-14,57),'hair')
ring('bun_ring',13,2,(0,-14,52),'trim',(0,0,0),14)
save('faces')
# Street furniture and movable toys, local origins at the centre of mass.
box('cube',(71,70,69),(0,0,0),'card',3)
box('label',(34,1.3,25),(8,-35,2),'vanilla',.5)
for i in [-1,1]:
    a='L' if i<0 else 'R'
    box('tape'+a,(12,70,1.2),(0,0,i*34.8),'tape')
    box('strap'+a,(1.5,12,70),(i*35.4,0,0),'tape')
    box('stamp'+a,(3,1.6,13),(i*7+8,-35.62,1),'darkcard')
    part('up'+a,'extrude2d([(-5,0),(5,0),(0,6)],0,1.33)','darkcard',(i*7+8,-35.7,5),(90,0,0))
for i in range(7):
    box('line'+str(i),(1.6+(i%2),1.4,9),(-18+i*4.5,35,3),'bark')
save('parcel')
lathe('tank',[(30,-46),(32,-44),(32,44),(30,46)],(0,0,0),'paint',N=16)
for j,z in enumerate([-44,-24,24,44]):
    cyl('bar'+str(j),33.8,4.6,(0,0,z),'coal',N=16,b=1)
cyl('lid',31,2,(0,0,46),'chrome')
cyl('top',7,4,(18,0,47.5),'ink',N=8)
cyl('label',32.25,28,(0,0,0),'vanilla',N=16)
cyl('badge',13.28,3,(0,-32,0),'petrol','y',12)
star('mark',10.7,5,0,2,(0,-33.5,0),'butter',(90,0,0))
save('drum')
part('bin','cone(24,30,74,segs=12)','pine',smooth=42)
cyl('foot',25,5,(0,0,-36),'deep',N=12)
cyl('lip',32,5,(0,0,35),'deep',N=12)
cyl('void',27,1,(0,0,38),'ink',N=12)
for i in range(8):
    a=2*pi*i/8
    box('rib'+str(i),(3.4,3.8,63.4),(round(26.56*cos(a),3),round(26.56*sin(a),3),0),'petrol',1.42,(0,5,45*i))
for i in range(3):
    ball('paper'+str(i),(8,7.3,10),(-13+12*i,-5+i*4,38),'vanilla' if i!=1 else 'card',(0,12*i,20*i),8)
save('bin')
box('pad',(48,46,6),(0,0,2),'paint',2.8)
box('back',(46,6,36),(0,24,30),'paint',2.7,(-8,0,0))
for i in [-1,1]:
    a='L' if i<0 else 'R'
    tube('leg'+a,[(i*22,-21,-43),(i*20,-19,-2),(i*20,18,-2),(i*22,22,-43)],2.3,'chrome')
    cyl('post'+a,2.1,37,(i*18,21,18),'chrome',N=10,r=(-7,0,0))
    for j in [-1,1]:
        cyl('toe'+a+str(j+1),2.64,4,(i*22,21.6*j,-42.5),'gumm',N=10)
save('chair')
ball('base',(23,23,23),(0,0,0),'sugar',N=16)
for i in range(5):
    ang=i*72
    for j in [0,1]:
        z=26.565*(-1 if j else 1)
        a=radians(ang+j*36)
        cyl('hex'+str(i)+str(j),8.4,3.4,(round(19.2*cos(a),4),round(19.2*sin(a),4),round(9.7*(-1 if j else 1),4)),'deep',N=5,r=(0,90-z,ang+j*36))
for i in [-1,1]:
    cyl('pent'+str(i+1),8.3,3.4,(0,0,i*21.6),'deep',N=5)
save('ball')
for i in range(5):
    box('seat'+str(i),(208,9.3,6.6),(0,-22+i*11,45.3),'maple',1.54)
for i in range(3):
    box('back'+str(i),(208,5.3,12.72),(0,28+i*2.7,61+i*14.75),'wood',1.5,(-11,0,0))
for k,x in enumerate([-81,81]):
    tube('leg'+str(k),[(x,-21,2.5),(x,-15,40),(x,22,40),(x,25,2.5)],3.12,'petrol')
    tube('arm'+str(k),[(x,-18,41),(x,-16,65),(x,27,65),(x,32,40),(x,39,94)],2.9,'petrol')
    for j in range(3):
        cyl('stud'+str(k)+str(j),1.65,7,(x,28+j*2.7,61+j*14.75),'coal','y',8)
save('bench')
lathe('column',[(16,0),(16,28),(11,52),(8,54),(6.1,444),(6.5,455)],(0,0,0),'deep',N=10)
for j in range(3):
    cyl('band'+str(j),10,8,(0,0,65+j*12),'butter' if j!=1 else 'deep',N=12)
tube('arm',[(0,0,416),(0,0,453),(0,-24,473),(0,-65,494),(0,-109,495)],4.45,'deep')
box('hood',(37,77,16),(0,-124,494),'petrol',6)
box('beam',(30,71,10),(0,-124,487),'light',4.72)
save('streetlight')
box('case',(112,75,204),(0,0,103),'paint',6)
box('sign',(99,7,48),(0,-37,171),'vanilla',2.8)
box('slot',(62,7.77,59),(-18,-38,99),'deep',3.3)
box('panel',(29,6,82),(31,-38,88),'chrome',2.1)
box('coin',(7,6,15),(31,-42,116),'coal',1.98)
cyl('push',7.4,6,(31,-43,91),'red','y',16,b=1.6)
cyl('go',7.4,6,(31,-43,68),'jade','y',16,b=1.6)
cyl('cup',9.4,23,(-18,-42,80),'vanilla',N=12)
cyl('jet',5.48,12,(-18,-43,123),'chrome')
for i in range(6):
    box('vent'+str(i),(54,4.4,3.5),(-12,-37,16+i*7),'deep',1.4)
save('soda')
# Modular blue city stop with timber seating, reception sign and route post.
for i in range(4):
    x=i*142-213
    cyl('post'+str(i),6.6,284,(x,81,142),'petrol',N=10)
    if i<3:
        box('wall'+str(i),(136,8,207),(x+71,82,140),'bottle',3)
        box('ad'+str(i),(120,3,155),(x+71,76,148),'vanilla',1)
        box('poster'+str(i),(110,3,141),(x+71,74,148),['jade','pink','gold'][i],1.3)
        cyl('sun'+str(i),42,4,(x+71,72,151),'butter','y',16)
        star('symbol'+str(i),30,14,0,4,(x+71,69,151),'sugar',(90,0,0))
for k,x in enumerate([-213,213]):
    box('side'+str(k),(9,158,214),(x,6,142),'bottle',3.7)
    cyl('front'+str(k),6.6,270,(x,-73,135),'petrol',N=10)
    tube('rail'+str(k),[(x,-71,83),(x,-77,259),(x,78,285)],6.55,'petrol')
box('roof',(474,230,18),(0,0,276),'bottle',7,(7,0,0))
box('banner',(461,18,57),(0,-107,264),'deep',5)
box('seat',(295,47,10),(0,40,47),'maple',4)
for i,x in enumerate([-130,0,130]):
    box('leg'+str(i),(14,43,45),(x,40,22),'deep',3)
save('stop')
# Right boxing glove, palm facing in, local +Y is the direction of the punch.
ball('palm',(7.1,10.1,8.7),(0,0,0),'glove',(0,1.3,1),16)
ball('pad',(5.55,9.21,8.31),(3,2,1.2),'fabric',(0,5,0),16)
for k in range(4):
    z=(k-1.5)*3.94
    ball('knuckle'+str(k),(5.15,5.42,2.54),(-.84,7.23-abs(z)*.18,z),'glove',(0,5,1))
    ball('digit'+str(k),(3.36,5.12,2.26),(-5.41,4.76-abs(z)*.13,z),'pad',(-4.2,0,-13))
    ball('piping'+str(k),(1.96,2.36,1.1),(2.55,9.4-abs(z)*.18,z),'knit',N=10)
ball('thumb',(3.39,7.1,3.54),(-6.19,-1.23,3.14),'leather',(-39,0,8),14)
ball('knob',(3.52,4.59,3.38),(-7.17,2.42,.97),'pad',(-40,0,10),14)
cyl('cuff',7.72,6.1,(0,-7.2,0),'knit','y',16,b=1.5)
ring('seam',7.34,.62,(0,-9.6,0),'stitch',N=18)
cyl('seal',3.31,1.3,(0,-.8,8.13),'butter',N=16)
star('emblem',2.43,1.04,0,1.45,(0,-.8,7.59),'jade')
save('fist')
# Retractable double hatch above the comedy cars. Flat dark panels imply
# the opening over the tinted cab. A raised lip frames the riders.
box('plate',(145,84,5),(0,0,1.5),'petrol',2.4)
box('lip',(141,80,5),(0,0,3.8),'chrome',2.45)
box('inner',(136,76,3.4),(0,0,5.2),'leather',1.64)
for k,i in enumerate([-1,1]):
    x=33*i
    cyl('well'+str(k),30.5,2.4,(x,0,6.6),'ink',N=24)
    ring('seal'+str(k),30.5,2.8,(x,0,7.3),'jade',(0,0,0),24)
    ring('piping'+str(k),33,1.05,(x,0,6.7),'butter',(0,0,0),24)
    for j in range(4):
        jx=62 if j%2 else 4
        cyl('bolt'+str(k)+str(j),1.9,1.9,(jx*i,32 if j<2 else -32,7.4),'chrome',N=8)
    tube('grip'+str(k),[(69*i,19,3),(69*i,19,13),(69*i,-18,13),(69*i,-18,3)],2.5,'gold')
save('hatch')
# Enamel and gilt plinth, dark inset for the admiral's nameplate.
lathe('foundation',[(0,0),(161,0),(166,5),(166,8),(161,12),(0,12)],(0,0,0),'vanilla',N=48)
cyl('tape',155,20,(0,0,18),'petrol',N=48,b=2)
cyl('top',150,5,(0,0,28.5),'gold',N=48,b=2.3)
ring('rim',154.5,2.8,(0,0,24.5),'butter',(0,0,0),48)
ring('trim',157.5,2.5,(0,0,11.5),'gold',(0,0,0),48)
box('tablet',(146,9,24),(0,-155,18),'butter',4)
box('title',(139,3,19),(0,-159,18),'deep',1.4)
for i,side in enumerate([-1,1]):
    star('star'+str(i),7.2,3.2,0,2,(59*side,-161,18),'butter',(90,0,0))
    for j in range(4):
        a=(j+.06)*pi/7+.62
        cyl('lamp'+str(i)+str(j),3.2,1.5,(side*155*cos(a),155*sin(a),17),'light',N=8,r=(0,90,side*degrees(a)))
save('plinth')
