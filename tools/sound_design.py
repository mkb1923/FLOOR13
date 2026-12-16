"""Original offline foley for FLOOR 13. Python 3, numpy, scipy."""
import wave
from pathlib import Path
import numpy as np
from scipy.signal import butter,sosfilt
R=24000
rng=np.random.default_rng(131304)
def start(seconds):
 global t
 t=np.arange(round(seconds*R))/R
def noise(lo,hi):
 x=sosfilt(butter(3,[lo,hi],fs=R,btype='bandpass',output='sos'),rng.normal(size=t.size))
 return x/np.std(x)
def tone(freq):
 return np.sin(2*np.pi*np.cumsum(np.broadcast_to(freq,t.shape))/R)
def pulse(at,decay,attack=.005):
 x=np.maximum(t-at,0)
 return (1-np.exp(-x/attack))*np.exp(-x/decay)
def cloud(at,width):return np.exp(-((t-at)/width)**2)
def out(name,x):
 x=x* np.minimum(1,t*65)*np.clip((t[-1]-t)*14,0,1)
 with wave.open(str(Path(__file__).resolve().parents[1]/'assets/audio'/('p4_'+name+'.wav')),'wb') as f:
  f.setparams((1,2,R,0,'NONE','NONE'))
  f.writeframes((x/max(abs(x))*20600).astype('<i2').tobytes())
for i in range(3):
 start(1.68)
 wind=noise(250,1120)*.7+noise(900,2600)*.18
 out('air'+str(i),(.54*cloud(.33,.19)+cloud(1.02+i*.04,.32))*(wind+.6*noise(140,440))*(1+.12*noise(2,12)))
 start(1.5)
 out('step'+str(i),pulse(.03,.078)*(tone(44+73*np.exp(-t*22))+noise(50,280)*.5)+pulse(.07,.09)*noise(320,1670)*.21+pulse(.15,.04)*noise(90,900)*.23)
 start(2.5)
 out('pipe'+str(i),sum(pulse(.08+j*.18,.63/(j+1))*(tone((134+i*27)*(1+j*.71)+noise(1,6)*3)+noise(145,660)*.26) for j in range(4))+.25*noise(80,270)*cloud(1.35,.57))
start(.88)
out('pulse',(pulse(.05,.073,.019)+.68*pulse(.26,.054,.02))*(tone(52+noise(1,4)*4)+.33*noise(35,104)))
start(1.85)
out('rasp',cloud(.8,.48)*(noise(70,320)+.24*noise(480,1200))*(.62+.26*tone(14+4*np.sin(6*t))+.16*noise(1,10)))
start(.7)
out('joint',sum(pulse(a,d)*noise(250,2100) for a,d in [(.02,.017),(.105,.031),(.25,.012)])+.32*pulse(.14,.1)*noise(70,210))
start(2.3)
out('crawl',sum(pulse(i,.14)*noise(170,1550) for i in [.02,.14,.48,.57,.73,1.05,1.47,1.58])+.58*noise(68,220)*cloud(.9,.6))
start(2.5)
out('pressure',sum(pulse(a,.18)*(.62*noise(50,390)+tone(66)) for a in [.03,.22,.34,1.12,1.39])+noise(150,720)*cloud(.95,.45)*.26)
start(4.0)
out('water',noise(85,390)*cloud(1.8,.9)*(.6+.15*noise(1,7))+sum(pulse(a,.05)*tone(510+1800*(t-a)) for a in [.2,.45,1.7,2.72,3.11]))
start(8)
out('undertow',sum(tone(f)*.32 for f in (50,51.125,75.25,99.875))+noise(40,160)*.27)
start(1.4)
out('rush',cloud(.42,.235)*(noise(52,386)+.22*noise(780,1960))+pulse(.48,.24)*tone(109-47*t))
