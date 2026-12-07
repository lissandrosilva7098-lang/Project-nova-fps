"""Small, original OpenGL normal map for the Vortex sweatshirt's rib-knit cuff."""
from pathlib import Path
import numpy as np
from PIL import Image

y,x = np.mgrid[:128,:256].astype(np.float32)
u,v = x/256.0,y/128.0
t=2*np.pi
cross= t*(24*u+.035*np.sin(t*3*v)+.022*np.sin(t*(u+2*v)))
narrow = .48+.52*np.cos(cross)
float_y = .76+.24*np.cos(t*(15*v+np.sin(cross)*.18))
height = np.maximum(narrow,0)**1.85 * float_y
dx=(np.roll(height,1,axis=1)-np.roll(height,-1,axis=1))*.72
dy=(np.roll(height,-1,axis=0)-np.roll(height,1,axis=0))*.42
n=np.stack((dx,dy,np.ones_like(dx)),axis=-1)
n/=np.linalg.norm(n,axis=-1,keepdims=True)
out=Path(__file__).resolve().parents[2]/"assets/thirdparty/nova_gloves/vortex_knit_cuff_normal.webp"
Image.fromarray(np.uint8(np.clip((n*.5+.5)*255+0.5,0,255))).save(out,lossless=True,method=6)
