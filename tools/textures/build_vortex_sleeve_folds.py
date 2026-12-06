"""Layer original shallow cloth folds over the credited Fabric038 normal map."""
from pathlib import Path
import numpy as np
from PIL import Image

root = Path(__file__).resolve().parents[2]
folder = root / "assets/thirdparty/nova_gloves"
source = folder / "textile_normal_1024.webp"
output = folder / "textile_softfold_normal_1024.webp"
with Image.open(source) as im:
    base = np.array(im.convert("RGB"), dtype=np.float32) / 127.5 - 1.0
ny, nx = base.shape[:2]
y, x = np.mgrid[:ny, :nx].astype(np.float32)
u, v = x/nx, y/ny
t = np.float32(2.0 * np.pi)
# Periodic angled buckling. Local fades break the fold ridges before the
# texture wraps. Keep the real yarn microstructure from Fabric038.
def weave_ridge(a, b, q, r, phase, amp):
    shear = .19*np.sin(t*(q*u+r*v)+phase)+.083*np.cos(t*(2*u-3*v)-phase)
    ridge = np.cos(t*(a*u+b*v+shear))
    regional = (.50+.50*np.cos(t*(u-2*v)+phase))*(.73+.27*np.sin(t*(2*u+v)-phase))
    return (np.maximum(ridge,0.0)**3 - .38*np.maximum(-ridge,0.0)**2)*regional*amp
height = weave_ridge(5,3,1,-2,.62,.63)+weave_ridge(-3,8,2,1,2.31,.29)
dx = (np.roll(height,1,axis=1)-np.roll(height,-1,axis=1))*5.1
dy = (np.roll(height,-1,axis=0)-np.roll(height,1,axis=0))*5.1
normal = np.dstack((base[:,:,0]*.83+dx, base[:,:,1]*.83+dy, np.maximum(base[:,:,2],.04)))
normal /= np.maximum(1e-4,np.linalg.norm(normal,axis=-1,keepdims=True))
out=np.clip(np.rint(normal*127.5+127.5),0,255).astype(np.uint8)
Image.fromarray(out).save(output,lossless=True,method=6)
