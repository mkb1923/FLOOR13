"""Nonverbal creature sound design, no speech samples. Never overwrite a take."""
import numpy as np, wave
from scipy.signal import butter,sosfilt
from pathlib import Path
rng=np.random.default_rng(1313)
sr=44100
def band(x,a,b):return sosfilt(butter(3,[a,b],fs=sr,btype='bandpass',output='sos'),x)
for i,(name,dur) in enumerate([('bite',.57),('split',.44),('mount',.39),('laugh',2.65),('receiver',1.81),('pulse',3.8)]):
 p=Path('assets/audio/p9_'+name+'.wav')
 if p.exists():continue
 t=np.arange(int(sr*dur))/sr
 u=t/dur
 noise=rng.normal(size=t.shape)
 mod=band(noise,5,49)*1.9
 f=np.interp(u,[0,.07,.24,.65,1],[115,273,204,294,87])*(1+mod+.05*np.sin(t*78))*(1+i*.18)
 env=np.exp(-1.65*u)
 if i==3:
  env=np.zeros_like(t)
  for k,on in enumerate([0,.22,.414,.61,.98,1.38,1.59,1.76,2.02,2.28]):
   a=np.maximum(0,t-on)
   env+=np.minimum(1,a*82)*np.exp(-a*(14+k%4))*rng.uniform(.56,1)
  f=(158+133*env)*(1+mod+.08*np.sin(t*17))
 ph=np.cumsum(f)*2*np.pi/sr
 reed=np.sin(ph)+.51*np.sin(ph*2.04)+.39*np.sin(ph*.493)+noise*.28
 reed=np.tanh(reed*3)
 out=band(reed,420,870)+band(reed,1000,1560)*.57+band(reed,2400,3600)*.33
 out+=np.sin(ph*.35)*.44+noise*.06
 if i==2:out+=band(np.sin(ph*1.47+noise*.12),315,1440)*.76
 if i<3:out+=np.exp(-21*t)*(2*np.sin(2*np.pi*(125*t-265*t*t))+band(noise,80,400)*5)
 if i==4:out=band(noise,430,2100)*(.45+.4*np.sin(t*5+mod))+.022*np.sin(ph*.38)
 if i==5:
  f=t%(.44-.012*t)
  out=np.sin(2*np.pi*64*t+np.sin(t*21))*np.exp(-f*12)+band(noise,115,310)*2
  env=.8+.2*np.cos(t*16)
 out=np.tanh(out*env*1.25)
 for delay,gain in [(.032,.18),(.073,.11),(.121,.09)]:
  j=int(delay*sr);out[j:]+=out[:-j]*gain
 out*=np.clip(t/.004,0,1)*np.clip((dur-t)/.063,0,1)
 out*=.56/np.max(np.abs(out))
 with wave.open(str(p),'wb') as w:
  w.setparams((1,2,sr,0,'NONE','none'));w.writeframes((out*32767).astype('<i2').tobytes())
