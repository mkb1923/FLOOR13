"""Original Phase 5 nonverbal sound design. Python, numpy, scipy."""
from pathlib import Path
import numpy as np
from scipy import signal,io
r=32000
rng=np.random.default_rng(1301)
for name,d in [('loop_motor',4),('loop_spray',5),('starter',1),('brakes',.7),('wrapping',.85),('clasp',.26),('throat',2.2),('lung',2.8),('charge',1.1),('scrape',1.5),('echo_step',.95)]:
 t=np.arange(round(r*d))/r
 def noise(a,b):
  x=signal.sosfilt(signal.butter(3,[a,b],fs=r,btype='bandpass',output='sos'),rng.normal(size=len(t)))
  return x/x.std()
 def wave(f):return np.sin(2*np.pi*np.cumsum(f+0*t)/r)
 def pulse(freq):
  p=wave(freq)
  return (p*.45+np.tanh(3*p)*.22+np.maximum(0,p)**9)
 env=np.sin(np.pi*t/d)**.72
 if name=='loop_motor':
  f=32+.7*wave(2)+.4*wave(5)
  y=pulse(f)+.45*pulse(f*2)+.12*noise(104,370)*(.7+wave(f))+.025*noise(700,2000)
 elif name=='loop_spray':y=noise(110,550)*.6+noise(1800,7700)*(.52+.13*wave(2))
 elif name=='starter':y=env*(pulse(15+26*t)+.25*noise(480,1750)*(1+wave(9)))
 elif name=='brakes':y=env*(noise(800,4300)*.36+.12*wave(1280-330*t)+noise(120,240))
 elif name in ('clasp','echo_step'):
  y=0
  for a in (.01,d*.52):
   x=np.maximum(0,t-a)
   y=y+(t>a)*np.exp(-x*13/d)*(noise(98,380)+.37*noise(1400,4600)+wave(110-60*x))
 elif name=='wrapping':y=env*(noise(500,7400)*(.2+np.maximum(noise(10,54),0))+noise(100,450))
 else:
  q={'throat':43,'lung':28,'charge':71,'scrape':58}[name]
  f=q*(1+.4*env+.08*noise(2,16)+.03*wave(11))
  y=(pulse(f)+.5*pulse(f*1.49)+noise(280,610)*.23)*(1+.27*wave(7))
  if name=='lung':y=.2*y+noise(320,1600)*(.46+.33*wave(.52))
  if name=='scrape':y=.23*y+.34*noise(1100,1280)*np.maximum(0,noise(3,18))
  if name=='charge':y+=.4*noise(680,1900)+pulse(f*2.05)
  y=np.tanh(y*1.15)*env
  for delay in [.044,.119,.163]:
   n=int(delay*r);y[n:]+=y[:-n]*.18
 y-=y.mean()
 y*=np.clip(np.minimum(t,d-t)*160,0,1)
 io.wavfile.write(Path(__file__).resolve().parents[1]/'assets/audio'/(name+'.wav'),r,(y*25500/max(abs(y))).astype('<i2'))
