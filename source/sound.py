"""Original procedural Foley, park ambience and brass-band loop."""
from pathlib import Path
import numpy as np
from scipy import signal
import soundfile as sf
D=Path(__file__).parent.parent/'audio'
rng=np.random.default_rng(34931)
sr=32000
pi=np.pi
def T(d):return np.arange(int(d*sr))/sr
def env(t,dec,att=.002):return np.exp(-t/dec)*(1-np.exp(-t/att))
def sine(freq,t,ph=0):return np.sin(2*pi*(np.cumsum(np.broadcast_to(freq,t.shape))/sr)+ph)
def note(m):return 440*2**((m-69)/12)
def wave(t,f,d,att=.002,kind=0):
    p=np.cumsum(np.broadcast_to(f,t.shape))/sr
    x=np.sin(2*pi*p)
    if kind==1:x=x+.44*np.sin(4*pi*p)+.19*np.sin(8*pi*p)+.12*np.sin(12*pi*p)
    if kind==2:x=(signal.sawtooth(2*pi*p,.65)+x)*.69
    if kind==3:x=np.tanh(2.7*x-.86*np.sin(4*pi*p))+.19*np.sin(6*pi*p)
    return x*env(t,d,att)
def noise(t,f=3400,lo=80):
    x=signal.sosfilt(signal.butter(3,[lo,f],fs=sr,btype='bandpass',output='sos'),rng.normal(size=len(t)))
    return x/max(.001,x.std())
def put(a,x,sec,amp=1):
    i=round(sec*sr)
    if i<0:i+=len(a)
    k=min(len(a)-i,len(x))
    if k<=0:return
    a[i:i+k]+=x[:k]*amp
    if k<len(x):a[:len(x)-k]+=x[k:]*amp
def save(n,x,vol=.85,loop=False):
    if not loop:
        x[:30]*=np.linspace(0,1,30)
        x[-360:]*=np.linspace(1,0,360)
    x=x-x.mean()
    x=x*1.52/max(np.quantile(abs(x),.999),.0001)
    x=np.tanh(x)*vol
    with sf.SoundFile(D/(n+'.ogg'),'w',sr,1 if x.ndim==1 else x.shape[1],format='OGG',subtype='VORBIS') as f:
        for i in range(0,len(x),8192): f.write(x[i:i+8192])
def dink(f,d=.08):
    t=T(5*d)
    return sum(a*wave(t,f*m,d/m**.48) for a,m in zip([1,.33,.13,.06],[1,1.56,2.77,3.98]))
def tick(f=240):
    t=T(.21)
    return noise(t,5300,480)*env(t,.014)*.34+wave(t,f,.022,kind=1)+.57*wave(t,f*2.7,.009)
def puf(d,p=1):
    t=T(d)
    return .7*noise(t,2300,190)*env(t,d*.23,.013)+wave(t,p*(314*np.exp(-42*t)+72),.05)
t=T(1.38)
pop=(.73*noise(t,540,40)*env(t,.145)+.53*noise(t,7100,770)*env(t,.047)+.36*noise(t,3800,1800)*env(t,.083,.01)
    +1.8*wave(t,53+160*np.exp(-32*t),.136,kind=1)+.46*wave(t,175+384*np.exp(-54*t),.13,kind=3))
put(pop,tick(540),.012,.73)
for n in range(13):
    p=T(.3)
    put(pop,wave(p,440+rng.uniform(100,820)+rng.uniform(-1,1)*1900*p,.075,kind=2),.061+.15*rng.random(),.088)
for d in [.112,.21,.263,.389]:put(pop,puf(.66),d,.27*(1-d*2))
save('blast',pop,.99)
for v in [0,1]:
    t=T(.31)
    x=noise(t,4800,790)*(.65+.33*np.sin(t*228))*env(t,.061,.041)
    put(x,tick(290+130*v),.001,.66)
    put(x,tick(580-327*v),.116,.9)
    put(x,dink(1260-190*v,.042),.121,.44)
    save('slide'+str(v),x,.72)
for n,f in [('insert',364),('latch',486),('empty',695),('step0',104),('step1',87),('jump',114),('land',66),('card',142),('metal',318),('door',252)]:
    t=T(.51)
    if n.startswith('step') or n in ['land','jump','card']:
        x=noise(t,4160,550)*env(t,.037,.006)*.15+wave(t,f,.048)+.4*noise(t,520,80)*env(t,.052)
        if n=='land':put(x,puf(.3),.06,.54)
        if n=='jump':put(x,noise(T(.2),1400,600)*env(T(.2),.045,.04),.041,.46)
    else:
        x=t*0
        put(x,tick(f),.01,.44)
        if n!='empty':
            put(x,dink(f*1.59,.102),.027,.7)
            put(x,tick(f*.74),.069)
        if n=='metal':put(x,dink(654,.07),.19,.46)
    save(n,x,.7)
t=T(1.05);x=t*0
for j in range(42):
    put(x,dink(rng.uniform(890,3560),rng.uniform(.018,.138)),rng.uniform(.006,.51)**1.44,.63-j*.013)
x+=noise(t,11200,1900)*env(t,.089)*.65
save('glass',x)
for name,base in [('bonk',188),('boing',265),('boop',412),('duck',627),('horn',343),('bounce',124)]:
    t=T(.77)
    freq=base*(1+np.exp(-30*t)*.89+np.sin(73*t)*np.exp(-7*t)*.39)
    x=wave(t,freq,.15,kind=3)+.21*noise(t,710,190)*env(t,.068)
    if name in ['duck','horn']:
        x=t*0
        for s in [.01,.23]:
            a=T(.23)
            chord=wave(a,(base+base*.16*np.sin(24*a+2)+5*np.sin(41*a))*(1-s),.16,.009,3)
            chord+=wave(a,base*1.23*(1-s),.15,.011,2)*.46
            if name=='duck':chord+=noise(a,2400,820)*env(a,.087)*.33
            put(x,chord*np.minimum(1,(.23-a)*50),s)
    save(name,x)
for n,notes,step in [('click',[73,80],.049),('hover',[86],.04),('collect',[69,73,76,81,88],.083),('combo',[69,76,85],.057),('victory',[57,61,64,69,76,73,76,81],.146),('start',[57,64,69],.094),('timeout',[60,56,52,48],.158)]:
    x=np.zeros(len(T(step*len(notes)+.8)))
    for k,m in enumerate(notes):
        put(x,dink(note(m),.045 if n=='hover' else .115),step*k,.76)
        if n in ['victory','start','timeout']:put(x,wave(T(.71),note(m-12),.132,.008,3),k*step,.58)
    save(n,x,.62)
# Seamless stereo ambience. A breeze, distant tyres and contrasting bird calls.
t=T(26)
channels=[]
for k in range(2):
    x=noise(t,1050,155)*(.025+.011*np.cos(2*pi*t/13))+.063*noise(t,182,32)
    for j in range(12):
        st=rng.uniform(0,25.85)
        for b in range(rng.integers(2,5)):
            a=T(.3)
            f=1840+1000*rng.random()+560*np.sin(18*a+2*j)
            put(x,wave(a,f,.061,.014,1),st+b*.124 if st+b*.124<26 else st+b*.124-26,.11+rng.random()*.23)
    for s in [2,17]:
        a=T(6)
        put(x,noise(a,1100,38)*np.sin(pi*a/6)**3,s+.34*k,.044)
    channels.append(x)
save('park',np.stack(channels,-1),.47,True)
# Eight-bar original electro-swing theme with offbeat organ and answering brass.
beat=60/124
L=beat*64
song=np.zeros(len(T(L)))
for j in range(64):
    t=T(.39)
    if j%4 in [0,2]:put(song,wave(t,56+163*np.exp(-47*t),.084,kind=3),j*beat,.52)
    if j%4 in [1,3]:
        put(song,.3*noise(t,7600,530)*env(t,.063)+wave(t,174,.069),j*beat,.38)
    for a in [0,.62]:
        put(song,noise(t,14100,6100)*env(t,.021 if a else .012),beat*(j+a),.075 if a else .051)
    root=[38,43,38,45,38,43,40,45,41,46,41,48,38,43,45,38][j//4]
    b=root+[0,7,12,10][j%4]
    put(song,wave(T(.68),note(b),.192,.009,2),beat*j,.48)
    if j%2==0:
        put(song,wave(T(.36),note(root+7),.086,.008,2),beat*(j+1.62),.33)
    for m in [12,16,19,22]:
        put(song,wave(T(.36),note(root+m),.088,.013,1),beat*(j+.59),.095)
lead=[(0,74),(1,78),(1.6,81),(2.65,78),(3.55,77),(4,76),(5.64,74),(7,71),(8.6,69),(9,74),(10.58,78),(11,76),(13,73),(14.6,69),(15,68),(15.64,69)]
for b in range(4):
    for j,(k,m) in enumerate(lead):
        f=note(m+[0,0,3,-12][b])
        t=T(.81)
        h=wave(t,f*(1-.056*np.exp(-39*t)+.004*np.sin(27*t)),.159 if j%4==0 else .094,.008,3 if b%2==0 else 1)
        put(song,h,(k+b*16)*beat,.261)
        put(song,h,((k+b*16+.78)*beat)%L,.041)
save('theme',song,.83,True)
print(len(list(D.glob('*.ogg'))),'sounds')
# Sustained motor loop with exact whole-cycle harmonics.
t=T(3.)
motor=0.*t
for i in [1,2,3,4,6,9,12]:
    motor+=(.88 if i==2 else 1/i**.93)*sine(45*i+1.79*np.cos(t*2*pi*3),t,.24*i)
motor+=noise(t,1400,65)*(.052+.02*np.sin(t*90*pi))
save('motor',motor,.67,True)
x=t*0
for j in range(6):
    put(x,tick(112+j*18),j*.081,.87)
put(x,wave(T(1.7),54+129*np.exp(-T(1.7)*3),.4,.036,3),.363,.84)
save("ignition",x[:int(sr*1.52)],.79)
t=T(.62)
save("brake",wave(t,840+115*t+18*np.sin(t*161),.22,.04)+noise(t,4600,2650)*env(t,.22,.031)*.33,.41)
