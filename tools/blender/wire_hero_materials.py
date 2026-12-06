"""Create shipped Godot body surface mappings without touching FP materials."""
from pathlib import Path
import re
import sys

base,root=map(Path,sys.argv[1:])
for part,(metal,rough) in {
  "torso":(.36,.96),"legs":(.38,.95),"arms":(.33,.96),"pauldron":(.34,.95),
  "belt":(.12,.98),
}.items():
    origin=base/"assets/materials"/f"protagonist_{part}.tres"
    s=origin.read_text()
    s=s.replace(f'resource_name = "protagonist_{part}"',f'resource_name = "protagonist_hero_{part}"')
    for kind in ("albedo","normal","orm"):
        s=re.sub(rf'res://assets/textures/protagonist/[^"/]+_{kind}.png',
            f'res://assets/textures/protagonist/hero/plate_{kind}.png',s,count=1)
    s=re.sub(r'^metallic = .+$',f'metallic = {metal}',s,flags=re.M)
    s=re.sub(r'^roughness = .+$',f'roughness = {rough}',s,flags=re.M)
    s=re.sub(r'^normal_scale = .+$','normal_scale = 0.84',s,flags=re.M)
    s=re.sub(r'^uv1_scale = .+$','uv1_scale = Vector3(2.0, 2.0, 2.0)',s,flags=re.M)
    s=s.replace('roughness_texture_channel = 1','roughness_texture_channel = 1\nmetallic_texture = ExtResource("3_armor_orm")\nmetallic_texture_channel = 2').replace('ExtResource("3_armor_orm")\nmetallic_texture_channel','ExtResource("3_armor_orm")\nmetallic_texture_channel')
    # Belt original has cloth IDs. Use whatever its own packed ORM resource uses.
    slot=re.search(r'^roughness_texture = (.+)$',s,re.M).group(1)
    s=s.replace('metallic_texture = ExtResource("3_armor_orm")',f'metallic_texture = {slot}')
    new=root/"assets/materials"/f"protagonist_hero_{part}.tres"
    new.parent.mkdir(parents=True,exist_ok=True)
    new.write_text(s)
source=(base/"assets/models/characters/nova_protagonist.glb.import").read_text()
end=source.rfind('}\n}')
assert end!=-1
prefix=source[:end].rstrip()
if not prefix.endswith(","):
    prefix+=","
parts=[]
for part in ("torso","legs","arms","pauldron","belt"):
    name=f"protagonist_hero_{part}"
    loc=f"res://assets/materials/{name}.tres"
    parts.append(f'"{name}": {{\n"use_external/enabled": true,\n"use_external/fallback_path": "{loc}",\n"use_external/path": "{loc}"\n}}')
out=root/"assets/models/characters/nova_protagonist.glb.import"
out.write_text(prefix+"\n"+",\n".join(parts)+"\n"+source[end:])
