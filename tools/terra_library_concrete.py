"""Read only four named bitmap members; never extract supplied scene or scripts."""
from io import BytesIO
from pathlib import Path
from zipfile import ZipFile
from PIL import Image
src=Path("concrete.zip")
with ZipFile(src) as archive:
 def map_(name):
  info=archive.getinfo("Concrete049_1K-JPG_"+name+".jpg")
  assert info.file_size<3_000_000
  im=Image.open(BytesIO(archive.read(info)))
  assert im.format=="JPEG" and im.size==(1024,1024)
  return im.resize((512,512),Image.Resampling.LANCZOS)
 map_("Color").convert("RGB").save("out/concrete_albedo.jpg",quality=86,optimize=True)
 map_("NormalGL").convert("RGB").save("out/concrete_normal.jpg",quality=91,optimize=True)
 Image.merge("RGB",(map_("AmbientOcclusion").convert("L"),map_("Roughness").convert("L"),Image.new("L",(512,512),0))).save("out/concrete_orm.jpg",quality=90,optimize=True,subsampling=0)
