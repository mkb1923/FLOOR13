"""Phase 9 face in head-local metres. Run from root, then godot --headless -s tools/grin.gd."""
import numpy as np
from numpy import sin,cos,pi,exp,sqrt
rng=np.random.default_rng(618)
parts=[];faces=[];offset=0
def surface(fn,m,n,color,jaw=0,gaze=0,kind=0):
 global offset
 u,v=np.meshgrid(np.linspace(0,1,m+1),np.linspace(0,1,n+1))
 xyz=np.stack(np.broadcast_arrays(*fn(u,v)),axis=-1)
 normals=np.cross(np.gradient(xyz,axis=1),np.gradient(xyz,axis=0))
 if m==168:
  normals[:,0]=normals[:,-1]=(normals[:,0]+normals[:,-1])*.5
 normals/=np.maximum(1e-12,np.linalg.norm(normals,axis=2,keepdims=True))
 weight=jaw(u,v) if callable(jaw) else u*0+jaw
 attrs=np.stack([weight,u*0+gaze,u*0+kind],axis=2)
 rgb=np.broadcast_to(color,xyz.shape) if not callable(color) else color(u,v)
 parts.append(np.concatenate((xyz,normals,rgb,attrs),axis=-1).reshape(-1,12))
 k=(np.arange((m+1)*(n+1)).reshape(n+1,m+1)[:-1,:-1]).flatten()+offset
 faces.append(np.array([k,k+m+1,k+1,k+1,k+m+1,k+m+2]).T)
 offset+=xyz.size//3
def oval(p,r,c,j=0,g=0,k=0,m=20,n=12):
 def fn(u,v):
  h=(v-.5)*3.139
  return p[0]+r[0]*cos(h)*sin(2*pi*u),p[1]+r[1]*sin(h),p[2]+r[2]*cos(h)*cos(2*pi*u)
 surface(fn,m,n,c,j,g,k)
def skull(u,v):
 a=u*2*pi;h=(v-.5)*3.139
 y=.128*sin(h)+.006
 x=.099*cos(h)*sin(a)*(1-.23*np.clip(-y*11,0,1))
 z=.091*cos(h)*cos(a)-.008
 def bump(X,Y,W,H):return exp(-((abs(x)-X)/W)**2-((y-Y)/H)**2)
 z+=np.maximum(cos(a),0)*(.014*bump(.052,.004,.021,.019)-.024*bump(.042,.034,.025,.021)+.013*bump(.039,.062,.029,.012)+.021*bump(.0,.019,.012,.046)-.024*bump(0,-.035,.053,.022))
 # Asymmetric temporal hollows, orbital rims, fatigue folds and an oblique nasal bridge.
 face=np.maximum(cos(a),0)
 z+=face*(.011*bump(.0,.002,.012,.02)+.015*bump(.057,.001,.015,.011)-.009*bump(.057,-.014,.012,.009)+.009*bump(.043,.061,.029,.011)-.008*bump(.076,.049,.014,.037))
 z+=face*(.0011*sin(515*y+sin(x*57)*1.4)*bump(.028,.081,.052,.012)+.0012*sin(730*y+cos(x*108)*2)*bump(.042,.006,.02,.008))
 z+=.00058*sin(217*x+34*y)*cos(312*y+87*x)
 x+=face*.003*sin(y*50)*bump(0,.015,.022,.037)
 return x,y,z
def complexion(u,v):
 x,y,z=skull(u,v)
 shade=1-.71*exp(-((abs(x)-.041)/.035)**2-((y-.031)/.029)**2)-.42*exp(-((y+.024)/.023)**2)
 shade*=.84+.07*sin(x*590+y*70)*cos(400*y)+.05*sin(170*x)*sin(y*227)+.081*sin(71*x+21*y)
 stain=exp(-((abs(x)-.045-.003*sin(172*y))/.006)**2-((y-.002)/.032)**2)
 return np.stack([.50*shade,.475*shade**1.6,.406*shade**1.52],axis=-1)*(1.-stain[:,:,None]*.65)
surface(skull,168,134,complexion,lambda u,v:np.clip((-skull(u,v)[1]-.022)/.045,0,1))
skin=(.405,.308,.246);gums=(.146,.025,.024);black=(.004,.001,.002)
for s in [-1,1]:
 x=s*.042
 oval((x,.033,.065),(.032,.03,.017),(.074,.013,.018))
 oval((x,.033,.075),(.022,.019,.016),(.45,.41,.32),k=1,m=30,n=18)
 oval((x-s*.002,.033,.090),(.010,.011,.002),(.052,.021,.013),g=1,k=1)
 oval((x-s*.002,.033,.092),(.007,.008,.002),black,g=1,k=1)
 oval((x-.004,.038,.094),(.0011,.0012,.0008),(.94,.94,.85),g=1,k=2,m=10,n=6)
 def lid(u,v):
  a=2*pi*u;t=2*pi*v
  return x+(.023+.004*cos(t))*cos(a),.033+(.017+.005*cos(t))*sin(a)+s*.004*cos(a),.078+.004*sin(t)-.006*s*cos(a)
 surface(lid,44,8,(.14,.044,.037))
 oval((.009*s,-.001,.097),(.006,.005,.004),(.23,.17,.135))
 oval((.008*s,-.004,.102),(.003,.0016,.0015),black)
 oval((s*.091,.013,-.002),(.013,.027,.011),skin)
# Creased tear ducts and wet threads under the rims.
 for j in range(4):
  def fold(u,v):
   h=pi*u
   return x+(.025+j*.001)*cos(h),.032-(.025+j*.002)*sin(h)+.001*cos(13*h)+v*.00053,.074-.006*s*cos(h)+.003*sin(h)
  surface(fold,34,1,(.096,.024,.022))
 for j in range(9):
  def vein(u,v):
   a=j*2.4+.075*sin(11*u+j)
   r=.010+u*.011
   return x+r*cos(a)+.00032*v,.033+r*sin(a)*.85,.075+.016*sqrt(1-(r/.022)**2)+.00048
  surface(vein,14,1,(.18,.014,.019))
# The two edges have identical endpoints. Only the lower arc follows the mandible.
def arc(t):return -.033+.034*t*t+.002*sin(6*t)
def depth(t):return .093-.035*t*t
def cavern(u,v):
 t=u*2-1
 return t*.073,arc(t)+(.011-.029*v)*(1-t*t)**.52,depth(t)
surface(cavern,56,10,black,lambda u,v:v*(1-(u*2-1)**4))
for lower in (0,1):
 def lip(u,v):
  t=u*2-1;a=2*pi*v
  return .073*t,arc(t)+((-.018 if lower else .011)+.004*cos(a))*sqrt(1-t*t),depth(t)+.003+.006*sin(a)
 surface(lip,64,10,gums,lambda u,v:lower*(1-(2*u-1)**4))
 for i in range(-9,10):
  t=(i+.24*lower)/10.3
  length=rng.uniform(.008,.018)*(.95-.38*t*t)
  def tooth(u,v):
   h=2*pi*u;w=(1-.38*v**5)*.0034
   return .073*t+w*sin(h)+.0007*v*sin(i),arc(t)+(-.016 if lower else .01)*sqrt(1-t*t)+(1 if lower else -1)*length*v,depth(t)+.004+w*cos(h)+.001*sin(pi*v)
  surface(tooth,10,6,(.39,.307,.199),lower*(1-t**4),kind=1)
  oval((.073*t+.0007*sin(i),arc(t)+(-.016 if lower else .01)*sqrt(1-t*t)+(1 if lower else -1)*length,depth(t)+.004),(.0022,.0018,.0022),(.39,.307,.199),lower*(1-t**4),k=1,m=8,n=4)
# Hair follows the cranium before hanging free. Unequal locks leave one eye more exposed.
for i in range(304):
 a=rng.uniform(-pi,pi)
 if -.47<a<.65 and rng.random()>.17: continue
 length=rng.uniform(.16,.54) if abs(a)>.8 else rng.uniform(.11,.26)
 phase=rng.uniform(0,6.28);width=rng.uniform(.00055,.0036)
 def lock(u,v):
  b=a+width*(u-.5)*15+.055*sin(phase+v*13)
  h=np.minimum(v*5,1.51);d=np.maximum(v-.302,0)
  r=.111*sin(h)+d*.042+.008*sin(v*17+phase)*d
  return r*sin(b)+.015*d*sin(phase+v*9),.008+.138*cos(h)-length*d,r*cos(b)-.004+.015*d*cos(v*12+phase)
 surface(lock,1,15,(.009,.006,.005),kind=3)
v=np.concatenate(parts);f=np.concatenate(faces)
with open('tools/face.bin','wb') as out:
 out.write(np.array([len(v)],'<i4').tobytes());out.write(v.astype('<f4').tobytes());out.write(f.astype('<i4').tobytes())
print(len(v),len(f))
