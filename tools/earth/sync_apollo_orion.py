#!/usr/bin/env python3
"""Adapt the selected official APOLLO models for Órion. Requires Pillow."""
import hashlib, io, json, struct, sys, zipfile
from pathlib import Path
from PIL import Image

FILES = {
    "01_Standard/GLB/Raumboden_Waben_4m.glb":"HoneycombFloor",
    "01_Standard/GLB/Wand_Technik_Anschluss_4m.glb":"UtilityBulkhead",
    "02_Raummodule/GLB/DACH_GANG_V4_4M.glb":"ServiceCanopy",
    "03_Objektassets/GLB/Energie_Diagnoseplatz.glb":"PowerDiagnosticsDesk",
    "03_Objektassets/GLB/Neu_Wartungswagen.glb":"ServiceCart",
}
def digest(data):
    return hashlib.sha256(data).hexdigest()
def main():
    src=Path(sys.argv[1])
    verified="8171665faf1a45c4fa68f49c4bb52444591816093430b23c72ad32b377011a77"
    if digest(src.read_bytes()) != verified:
        raise SystemExit("Official APOLLO ZIP checksum did not match")
    out=Path(__file__).resolve().parents[2]/"assets/thirdparty/apollo_orion"
    out.mkdir(parents=True,exist_ok=True)
    (out/"textures").mkdir(exist_ok=True)
    archive=zipfile.ZipFile(src)
    prefix="Godot_Edition/"
    for n in ("LICENSE.md","LICENSE_CC_BY_4.0.txt"):
        (out/n).write_bytes(archive.read(prefix+n))
    manifest=["source_sha256\tsource_file\tadapted_model"]
    for rel,name in FILES.items():
        origin=prefix+"assets/"+rel
        raw=archive.read(origin)
        jlen,jtype=struct.unpack_from("<II",raw,12)
        blen,btype=struct.unpack_from("<II",raw,20+jlen)
        assert jtype==0x4E4F534A and btype==0x004E4942
        doc=json.loads(raw[20:20+jlen])
        binary=raw[28+jlen:28+jlen+blen]
        views=doc["bufferViews"]
        detached=set()
        for im in doc.get("images",[]):
            view_index=im.pop("bufferView"); detached.add(view_index)
            view=views[view_index]; start=view.get("byteOffset",0)
            data=binary[start:start+view["byteLength"]]
            im.pop("mimeType",None)
            path="textures/"+digest(data)[:20]+".png"
            im["uri"]=path
            if not (out/path).exists():
                with Image.open(io.BytesIO(data)) as pixels:
                    pixels.thumbnail((1024,1024),Image.Resampling.LANCZOS)
                    pixels.save(out/path,optimize=True)
        packed=bytearray()
        for i,view in enumerate(views):
            start=view.get("byteOffset",0)
            view["byteOffset"]=len(packed)
            if i in detached:
                # Keep indices stable; these formerly embedded image views have no references.
                packed.extend(bytes(4))
                view["byteLength"]=4
            else:
                packed.extend(binary[start:start+view["byteLength"]])
                packed.extend(bytes((-len(packed))%4))
        doc["buffers"]=[{"byteLength":len(packed),"uri":name+".bin"}]
        (out/(name+".bin")).write_bytes(packed)
        (out/(name+".gltf")).write_text(json.dumps(doc,ensure_ascii=False,separators=(",",":"))+"\n")
        manifest.append("\t".join((digest(raw),origin,name+".gltf")))
    (out/"SOURCE-MANIFEST.tsv").write_text("\n".join(manifest)+"\n")
if __name__=="__main__":
    main()
