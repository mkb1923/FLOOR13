"""Periodic oxidation, paint edge, grit and damp masks. Offline only."""
from pathlib import Path
import numpy as np
from scipy.ndimage import gaussian_filter
from PIL import Image
rng=np.random.default_rng(618)
def n(s):
 a=gaussian_filter(rng.standard_normal((1024,1024)),s,mode='wrap')
 return a/a.std()
def sat(a):return np.clip(a,0,1)
y,x=np.mgrid[0:1024,0:1024]/1024
flake=n(29)+n(8)*.5+n(1.8)*.26+n(.35)*.11
shell=sat((flake-.36)*6)
drip=n((62,3.1))*.47+n((23,1.25))*.22
grit=n(.47)*.12+n(2)*.06
seam=np.sin(2*np.pi*(4*x+.003*n(12)))
fibres=sat((abs(seam)-.994)*150)
stain=sat(.54*n(46)+drip*.5+.5)
Image.fromarray(np.uint8(255*sat(np.stack([shell*.62+fibres*.3+.045,stain,.5+grit,np.exp(-abs(flake-.36)*9)*.87+.12*stain],axis=2)))).save(Path(__file__).resolve().parents[1]/'assets/textures/patina.png')
