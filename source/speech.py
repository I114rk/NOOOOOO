"""Bake Russian performances with Piper, then stylise pitch and duration.
Usage: python speech.py DIRECTORY_WITH_denис.onnx_AND_dmitri.onnx RAW_WAV_DIRECTORY
Both models use their matching .onnx.json in the same folder.
"""
from pathlib import Path
import wave,sys
import numpy as np
from scipy import signal
import soundfile as sf
from piper_tts import PiperVoice,SynthesisConfig
here=Path(__file__).parent
raw=Path(sys.argv[2])
raw.mkdir(exist_ok=True,parents=True)
dest=here.parent/'audio/voices'
strings=(here/'lines.txt').read_text('utf8').strip().splitlines()
def hold_voice(x,rate,secs):
    # Repeat waveform periods in the steady vowel, crossing at zero.
    env=signal.fftconvolve(abs(x),np.ones(rate//12),mode='same')
    mid=np.argmax(env)
    mid=min(len(x)-rate//14,max(mid,rate//14))
    test=x[mid-rate//22:mid+rate//22]
    a=signal.correlate(test,test,mode='full')[len(test)-1:]
    period=int(np.argmax(a[rate//260:rate//90])+rate//260)
    n=int(.048*rate/period)*period
    sl=x[mid-n:mid+n]
    if len(sl)<2*n: return x
    # Match the two adjacent chunks with cosine fades.
    m=np.linspace(0,np.pi,n)
    block=sl[n:]*(.5+.5*np.cos(m))+sl[:n]*(.5-.5*np.cos(m))
    return np.concatenate([x[:mid],np.tile(block,round(secs*rate/n)),x[mid:]])
for k,voice in enumerate(['denis','dmitri']):
    v=PiperVoice.load(str(Path(sys.argv[1])/(voice+'.onnx')))
    for i,line in enumerate(strings):
        fname=raw/f'voice{k}_{i}.wav'
        if i in (0,1):line=['Нет!', 'Ааа!'][i]
        panic=i<12 or i>=19
        syn=SynthesisConfig(length_scale=(.98 if k else 1.04) if panic else 1.06,noise_scale=.68,noise_w_scale=.78)
        if not fname.exists():
            with wave.open(str(fname),'wb') as f:v.synthesize_wav(line,f,syn_config=syn)
        x,sr=sf.read(fname)
        idx=np.where(abs(x)>.012*np.max(abs(x)))[0]
        x=x[max(0,idx[0]-400):idx[-1]+1000]
        if i<2:x=hold_voice(x,sr,.63+i*.18)
        t=np.arange(len(x))/len(x)
        if i<2:
            pitch=(1.34+.3*np.sin(np.pi*t)-.24*t+.031*np.sin(t*46)+.026*np.cos(81*t))*(.96 if k else 1.11)
        elif panic:
            pitch=(1.06 if k else 1.23)+.09*np.cos(2*np.pi*t+1.4*i)+.12*np.sin(np.pi*t)+.07*np.sin(17*t)
        else:
            pitch=(.97 if k else 1.09)+.035*np.cos(t*10+i)
        # Interpolate time for a comic, continually changing inflection.
        timeline=np.cumsum(1/pitch)
        x=np.interp(np.arange(timeline[-1]),timeline,x)
        x-=x.mean()
        x=signal.sosfilt(signal.butter(2,95,fs=sr,btype='highpass',output='sos'),x)
        x=np.tanh(x*min(16,.255/(np.mean(x*x)**.5+.0001)))*.86
        x[:100]*=np.linspace(0,1,100)
        x[-360:]*=np.linspace(1,0,360)
        sf.write(dest/f'{k}_{i:02}.ogg',x,sr,format="OGG",subtype="VORBIS")
        print(voice,i,round(len(x)/sr,2),flush=True)
