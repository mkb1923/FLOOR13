"""Offline baking of original nonverbal creature, music and skin assets."""
import numpy as np, csv
from scipy import ndimage as nd,signal,io
from pathlib import Path
from PIL import Image
root=Path(__file__).resolve().parents[1]
rng=np.random.default_rng(31306)
def texture(s):
 a=nd.gaussian_filter(rng.standard_normal((1024,1024)),s,mode='wrap')
 return a/a.std()
w=texture(19)
a=texture(3)
p=texture(.72)
scars=np.exp(-np.abs(w+.07*a)*22)
h=.1*p+.22*a+.48*w-.86*scars
x,y=(np.roll(h,1,i)-np.roll(h,-1,i) for i in [1,0])
norm=np.stack([x,y,np.ones_like(h)],-1)
norm/=np.linalg.norm(norm,axis=-1,keepdims=True)
for name,v in [('dermis_normal',norm*.5+.5),('dermis_rough',.57+.1*w+.05*a+.07*p-.25*scars)]:
 Image.fromarray((np.clip(v,0,1)*255).astype('uint8')).save(root/'assets/textures'/(name+'.png'))
r=32000
cues=[
('stalk',2.65,'Observation','Very soft nasal pull through a narrow wet airway, two dry jaw ticks.'),
('growl',2.48,'Investigation','Low chest resonance buckles into a gritty throat rattle, stops suddenly.'),
('wail',2.27,'Door breach','A hoarse animal shriek splits in two then folds into a wheeze, no piercing peak.'),
('pursuit',1.73,'Running','Breathless double bark, chesty low rasp leading a hard exhale.'),
('left',.54,'Stride L','Very heavy bare heel on terrazzo, damp sole, one nail click.'),
('right',.61,'Stride R','Uneven weighted foot landing on tile with a short dragging toe.'),
('crawl',.69,'Low chase','Two quick hand slaps, knuckles on gritty stone, trailing claw.'),
('ceiling',1.89,'Above player','Skitter crossing plaster, loose grit, irregular hand contacts, overhead.'),
('scratch',1.62,'Search','Five fine nails drag slowly on painted plaster, grating tail.'),
('door',1.03,'Blocked','Shoulder blows against a hollow veneered door, latch rattles twice.'),
('near',1.45,'Close range','Intimate sudden inhalation, saliva clicks, restrained throat tremor.'),
('attack',.96,'Capture','Abrupt snapping jaw and guttural charge with a tight blunt impact at 0.22 s.'),
('far',3.17,'Distant warning','Far off mournful animal call rising a minor second, slight flutter and uneasy decline.'),
('retreat',1.26,'Retreat','Receding uneven heel drag, three increasingly faint quick contacts.')]
with open(root/'MONSTER_AUDIO_MANIFEST.csv','w',encoding='utf-8-sig',newline='') as f:
 out=csv.writer(f);out.writerow(['id','trigger','generation_prompt','duration_seconds','filename','destination_folder','included_source','replacement_status'])
 for k,d,event,desc in cues:
  out.writerow(['M6_'+k.upper(),event,'Original horror foley, single isolated mono take, dry, no music or words. Same gaunt creature with a torn resonant throat. '+desc+' No reverb, preserve headroom.',d,'m6_'+k+'.wav','res://assets/monster/','res://assets/audio/m6_'+k+'.wav','Procedural included. External take optional.'])
def save(k,y):
 y-=y.mean()
 y*=np.clip(np.minimum(t,d-t)*115,0,1)
 io.wavfile.write(root/'assets/audio'/(k+'.wav'),r,(np.tanh(y/np.std(y)*.47)*23000).astype('<i2'))
def noise(lo,hi):
 a=signal.sosfilt(signal.butter(3,[lo,hi],fs=r,btype='bandpass',output='sos'),rng.standard_normal(len(t)))
 return a/a.std()
def osc(f):return np.sin(np.cumsum(f+t*0)*2*np.pi/r)
def burst(a,tau):
 u=np.maximum(t-a,0);return (1-np.exp(-u*900))*np.exp(-u/tau)
for k,d,_,_ in cues:
 t=np.arange(int(d*r))/r
 env=np.sin(np.pi*t/d)**.84
 air=noise(390,1580)*.49+noise(110,400)*.4+noise(2200,4900)*.11
 grit=np.maximum(0,noise(6,63)-1.25)**2
 f={'far':87,'wail':107,'near':35,'growl':43,'pursuit':61,'attack':70}.get(k,33)
 fundamental=f*(.87+.46*env+.095*noise(2,11)+.047*osc(8.7))
 folds=np.tanh(osc(fundamental)*2.7+.44*osc(.513*fundamental)+.25*noise(69,289))
 y=.28*folds
 for hz,bw,g in [(280,160,.54),(756,211,.28),(1420,327,.13)]:
  band=signal.sosfilt(signal.butter(2,[hz-bw/2,hz+bw/2],fs=r,btype='bandpass',output='sos'),folds)
  y+=band*g/max(band.std(),.01)
 y=(y+.33*air)*(.8+.21*noise(2,9))*env
 if k in ('near','stalk'):y=(air+.14*y+.075*grit)*env*(.62+.38*osc(.85))
 if k in ('pursuit','attack'):y*=.38+burst(.04,.32)*3+burst(.47,.28)*2
 hits={'left':[.025,.08,.17],'right':[.04,.16,.2,.29],'crawl':[.04,.16,.35],'ceiling':[.07,.3,.47,.73,1.12,1.2,1.46],'door':[.03,.15,.31,.43],'retreat':[.065,.33,.59,.82],'attack':[.22]}
 if k in hits:
  if k!='attack':y*=0
  for i,b in enumerate(hits[k]):
   weight=1/(1+i*.52)
   y+=weight*(burst(b,.10)*(noise(53,169)+.68*osc(62+26*burst(b,.1)))+burst(b+.016,.04)*air+burst(b+.027,.025)*noise(1600,4200)*.3)
 if k=='scratch':y=env*(.27*air+(.23+grit*.37)*noise(805,957)+noise(1730,1900)*.22)
 if k=='far':y=signal.sosfilt(signal.butter(3,910,fs=r,output='sos'),y)
 save('m6_'+k,y)
for k,d in [('loop_sixth',12),('six_home',7),('six_return',6),('loop_transmission',4),('six_air',2.2),('six_out',1.3)]:
 t=np.arange(int(r*d))/r
 if k=='loop_sixth':
  y=noise(60,148)*.08
  for b in np.arange(.05,d,.5):
   y+=burst(b,.18)*(osc(49)+.32*osc(99)+noise(89,370)*.18)+burst(b+.186,.098)*.4*osc(73)
  y+=osc(146+.12*osc(.5))*.18*osc(.25)
 elif k=='loop_transmission':
  y=osc(48+.25*osc(2))+.36*osc(96)+noise(111,260)*(.18+.13*osc(24))+.18*osc(144)
 elif 'six_' in k and k in ('six_air','six_out'):
  y=np.sin(np.pi*t/d)**1.5*(noise(350,1200)+.37*noise(1370,3500))*(.8+.11*noise(1,9))
 else:
  y=noise(120,340)*.015
  for i,f in enumerate([196,293.66,369.99,392] if k=='six_home' else [196,293.66,207.65,103.83]):
   a=.06+i*1.08
   y+=burst(a,1.14)*(osc(f)+.3*osc(f*2.001)+.12*osc(f*3.02))
 save(k,y)

# Existing contact foley still used alongside the new creature layers.
import wave
contacts={
 'p4_joint':('At the edge of sight','one dry double joint pop, skin stretching'),
 'p4_rasp':('Hiding, outside cover','thin rasp of a blocked airway through teeth'),
 'p4_crawl':('Ceiling traversal','fingers dragging hard across rough painted concrete')}
for i,t in enumerate(['heel','midfoot','toe']):
 contacts['p4_step'+str(i)]=('Cover, step behind player','slow heavy '+t+' landing on hard tile')
for i,t in enumerate(['dry slap','short scuff','heel drop','toe peel']):
 contacts['step_bare_'+str(i)]=('Unseen steps in pursuit','single bare foot on tile, '+t)
with open(root/'MONSTER_AUDIO_MANIFEST.csv','a',encoding='utf-8',newline='') as f:
 out=csv.writer(f)
 for k,(event,desc) in contacts.items():
  with wave.open(str(root/'assets/audio'/(k+'.wav'))) as wav:
   d=round(wav.getnframes()/wav.getframerate(),3)
  out.writerow([k.upper(),event,'Isolated horror foley, '+desc+'. No music, speech, room echo or clipping. Dry mono.',d,k+'.wav','res://assets/monster/','res://assets/audio/'+k+'.wav','Original supporting foley included. Optional override.'])
