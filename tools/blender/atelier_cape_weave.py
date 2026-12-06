"""Add fine controlled textile weave to NOVA's existing cape normal.
python3 tools/blender/atelier_cape_weave.py OLD_NORMAL.png NEW_NORMAL.png
Keeps the same albedo, roughness and alpha tear mask; outputs an original
tilted warp/weft normal suitable for the long sculpted folds of Atelier pass 4.
"""
import sys
from pathlib import Path
import numpy as np
from PIL import Image

source,output=map(Path,sys.argv[1:])
N=768
old=np.asarray(Image.open(source).convert("RGB").resize((N,N), Image.Resampling.LANCZOS),dtype=np.float32)/127.5-1
Y,X=np.mgrid[:N,:N].astype(np.float32)/N
tau=2*np.pi
warp = np.sin(tau*(X*193+Y*3))*.051
weft=np.sin(tau*(Y*161-X*7))*.037
rib=(.49+.51*np.sin(tau*(X*42+Y*39))**2)
old[:,:,0]+=warp*rib
old[:,:,1]+=weft*rib
old/=np.maximum(1e-6,np.linalg.norm(old,axis=2)[:,:,None])
output.parent.mkdir(parents=True,exist_ok=True)
Image.fromarray(np.rint(np.clip(old*.5+.5,0,1)*255).astype("uint8"),"RGB").save(output,optimize=True)
print("Fine-woven cape normal 768px")
