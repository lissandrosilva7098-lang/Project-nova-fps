from pathlib import Path
from io import BytesIO
from zipfile import ZipFile
import json, struct, posixpath
from PIL import Image
from urllib.parse import unquote

out = Path("assets/thirdparty/orion")
out.mkdir(parents=True, exist_ok=True)
with ZipFile("/tmp/803042912.zip") as z:
    for prefix, short in [("01_painted_hull_panels","hull"),("11_corridor_wall_panels","wall"),("21_metal_floor_plates","deck")]:
        def read(suffix):
            with z.open(f"sci_fi_spaceship_station_textures/textures/{prefix}/{prefix}_{suffix}.png") as f:
                return Image.open(f).convert("RGB")
        metal = Image.new("L",(2048,2048),0) if short=="hull" else read("metallic").convert("L")
        orm = Image.merge("RGB",(read("ao").convert("L"),read("roughness").convert("L"),metal))
        for suffix,im in [("color",read("basecolor")),("normal",read("normal_gl")),("orm",orm)]:
            for size in (1024,2048):
                dest=out/"station"/str(size)
                dest.mkdir(parents=True,exist_ok=True)
                im.resize((size,size),Image.Resampling.LANCZOS).save(dest/f"{short}_{suffix}.jpg",quality=91,subsampling=0,optimize=True)
with ZipFile("/tmp/803042345.zip") as z:
    pic=Image.open(BytesIO(z.read("DaySkyHDRI054A_4K_TONEMAPPED.jpg"))).convert("RGB")
    for width in (2048,4096):
        pic.resize((width,width//2),Image.Resampling.LANCZOS).save(out/f"clouds_{width}.jpg",quality=92,optimize=True)
with ZipFile("/tmp/803016889.zip") as z:
    for stem,name in [("Kommando_Navigationsterminal","navigation"),("HUB-01_GLASKUPPEL_SEPARAT_Y-UP","cupola"),("Lager_Frachtcontainer","cargo")]:
        path=next(p for p in z.namelist() if p.endswith("/"+stem+".glb"))
        data=z.read(path)
        jlen=struct.unpack_from("<I",data,12)[0]
        doc=json.loads(data[20:20+jlen])
        print(name,len(data),[(i.get("uri"),i.get("mimeType")) for i in doc.get("images",[])][:10],[(n.get("name"),n.get("translation"),n.get("scale")) for n in doc.get("nodes",[])][:8])
        # Preserve authored geometry. Embed any same-pack image reference to keep imports relocatable.
        payload=bytearray(data[28+jlen:])
        for im in doc.get("images",[]):
            if "uri" in im:
                uri=unquote(im.pop("uri"))
                image=z.read(posixpath.normpath(posixpath.join(posixpath.dirname(path),uri)))
                payload.extend(b"\0"*(-len(payload)%4))
                im["bufferView"]=len(doc["bufferViews"])
                im["mimeType"]="image/png" if image.startswith(b"\x89PNG") else "image/jpeg"
                doc["bufferViews"].append(dict(buffer=0,byteOffset=len(payload),byteLength=len(image)))
                payload.extend(image)
        doc["buffers"][0]["byteLength"]=len(payload)
        payload.extend(b"\0"*(-len(payload)%4))
        header=json.dumps(doc,separators=(",",":")).encode()
        header+=b" "*(-len(header)%4)
        dst=out/"apollo";dst.mkdir(exist_ok=True)
        (dst/(name+".glb")).write_bytes(struct.pack("<4sII",b"glTF",2,28+len(header)+len(payload))+struct.pack("<I4s",len(header),b"JSON")+header+struct.pack("<I4s",len(payload),b"BIN\0")+payload)
    lic=next(p for p in z.namelist() if p.endswith("LICENSE_CC_BY_4.0.txt"))
    (out/"apollo/LICENSE.txt").write_bytes(z.read(lic))
