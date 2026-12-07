from pathlib import Path
from PIL import Image,ImageOps
import json,sys
base=Path(sys.argv[1])/'ScifiProps'
dest=Path(sys.argv[2])
rules={
'Control_Panel':('control_panel',{'ControlPanel':'Control_Panel'}),
'ScifiBarrel':('barrel',{'ScifiBarrel':'ScifiBarrel'}),
'ScifiContainer':('container',{'Container':'ScifiContainer'}),
'ScifiGenerator':('generator',{'Generator':'ScifiGenerator'}),
'Scifi_Bench':('bench',{'Scifi_bench':'Scifi_bench'}),
'Scifi_Chair':('chair',{'Chair':'ScifiChair'}),
'Scifi_Chamber':('chamber',{'Base':'Chamber','Glass':'Glass'}),
'Scifi_Lamp':('lamp',{'Mat':'Lamp'}),
'Scifi_Locker':('locker',{'Door':'Door','Locker':'Locker'}),
}
def load(path,mode): return Image.open(path).convert(mode)
out={}
for src,(name,slots) in rules.items():
 d=base/src; target=dest/name;target.mkdir(parents=True,exist_ok=True)
 out[name]={'fbx':str(next(d.glob('*.fbx'))),'slots':{}}
 for material,prefix in slots.items():
  raw_base=d/(prefix+'_Base_Color.png')
  if not raw_base.exists():raw_base=d/(prefix+'_Color.png')
  item={'base':str(raw_base),'prefix':prefix}
  if material=='Glass':
   rgba=load(raw_base,'RGBA')
   alpha=load(d/'Glass_Opacity.png','L').point(lambda x: round(x*0.68))
   rgba.putalpha(alpha.resize(rgba.size)); rgba.save(target/'Glass_RGBA.png',compress_level=5)
   item['base']=str(target/'Glass_RGBA.png');item['alpha']=True
  else:
   n=load(d/(prefix+'_Normal_DirectX.png'),'RGB')
   r,g,b=n.split(); p=target/(prefix+'_NormalGL.png')
   Image.merge('RGB',(r,ImageOps.invert(g),b)).save(p,compress_level=5)
   item['normal']=str(p)
   p=target/(prefix+'_ORM.png')
   rough=load(d/(prefix+'_Roughness.png'),'L'); metal=load(d/(prefix+'_Metallic.png'),'L')
   Image.merge('RGB',(Image.new('L',rough.size,255),rough,metal)).save(p,compress_level=5)
   item['orm']=str(p)
   em=d/(prefix+'_Emissive.png')
   if em.exists():item['emission']=str(em)
  out[name]['slots'][material]=item
(dest/'list.json').write_text(json.dumps(out))
