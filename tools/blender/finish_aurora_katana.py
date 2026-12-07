"""Bake UV/textile PBR onto the Blender-authored Carmesim prop without editing geometry.
Usage: python3 finish_aurora_katana.py INPUT.glb FINAL.glb
Uses only the stdlib; every original position/normal/index accessor stays bit-identical.
"""
from pathlib import Path
import math
import json
import struct
import sys
import zlib

path = Path(sys.argv[1])
out = Path(sys.argv[2])
raw = path.read_bytes()
jlen = struct.unpack_from('<I', raw, 12)[0]
doc = json.loads(raw[20:20 + jlen])
data = bytearray(raw[28 + jlen:])
assert len(doc['meshes']) == 1
assert doc['nodes'][0]['name'] == 'CrimsonKatana_Carmesim_Atelie'
assert len(doc['materials']) == 9
# Also accept the existing Atelier build. Strip its appended map/accessor
# data so the finishing step remains reproducible without the raw glTF.
if 'images' in doc:
    assert doc['images'][0]['name'] == 'carmesim_twill_albedo'
    original_accessors = 27
    first_uv_view = doc['accessors'][original_accessors]['bufferView']
    del data[doc['bufferViews'][first_uv_view]['byteOffset']:]
    del doc['bufferViews'][first_uv_view:]
    del doc['accessors'][original_accessors:]
    for prim in doc['meshes'][0]['primitives']:
        prim['attributes'].pop('TEXCOORD_0', None)
    for m in doc['materials']:
        m.pop('normalTexture', None)
        m['pbrMetallicRoughness'].pop('baseColorTexture', None)
        m['pbrMetallicRoughness'].pop('metallicRoughnessTexture', None)
TAU = math.tau

def buf(blob, target=None):
    data.extend(bytes((-len(data)) % 4))
    view = {'buffer': 0, 'byteOffset': len(data), 'byteLength': len(blob)}
    if target:
        view['target'] = target
    data.extend(blob)
    doc['bufferViews'].append(view)
    return len(doc['bufferViews']) - 1

def uv_for(ribbon, steel=False):
    prim = doc['meshes'][0]['primitives'][ribbon]
    p = doc['accessors'][prim['attributes']['POSITION']]
    view = doc['bufferViews'][p['bufferView']]
    stride = view.get('byteStride', 12)
    offset = view.get('byteOffset', 0) + p.get('byteOffset', 0)
    coords = []
    for i in range(p['count']):
        x, y, z = struct.unpack_from('<fff', data, offset + stride*i)
        length = -z
        # Branchless projection on the rolled wrap keeps both crossing bands seamless.
        # y changes mainly around the wrapped section; no camera-space effect.
        mid = .0013 - .040 * length
        transverse = (y-mid)*.64 + x*.49
        coords.extend([length*2.6, y*38.0] if steel else [length*98.0, transverse*195.0])
    block = struct.pack('<'+'f'*len(coords), *coords)
    doc['accessors'].append({'bufferView': buf(block,34962), 'componentType':5126, 'count':p['count'], 'type':'VEC2'})
    prim['attributes']['TEXCOORD_0'] = len(doc['accessors'])-1

def tex_height(x,y):
    # Dense twill direction alternates at each crossing, with soft crowns.
    w=math.cos(TAU * 4.0*x)
    f=math.cos(TAU * (5.0*y + .18*math.sin(TAU*2.0*x)))
    pick=math.sin(TAU * (2.0*x + 2.0*y))
    swap=.5+.35*pick
    return (.55+.40*w)*swap + (.55+.40*f)*(1.0-swap)

def image(kind):
    size = 512 if kind.startswith('steel') else 256
    rows=[]
    def clamp(v):return max(0,min(255,int(round(v))))
    for j in range(size):
        row=bytearray((0,))
        for i in range(size):
            x,y=i/size,j/size
            hv=tex_height(x,y)
            if kind.startswith('steel'):
                # Fine longitudinal marks break up into long and short passes.
                # Integral phase frequencies keep all four map borders periodic.
                def phase(rate, drift, depth):
                    return TAU*(rate*y + depth*math.sin(TAU*drift*x))
                a, b, c = phase(41, 2, .11), phase(67, 3, .17), phase(11, 1, .10)
                pass_mask = .70 + .30*math.sin(TAU*x + math.cos(TAU*3*y))
                grain = .56*math.sin(a)+.27*math.sin(b)+.17*math.sin(c)
                if kind == 'steel_rough':
                    color = (255, 114 + 26*grain*pass_mask + 15*math.sin(c), 255)
                else:
                    slope = .60*math.cos(a)+.29*math.cos(b)+.11*math.cos(c)
                    color = (127.5 + 2*math.cos(TAU*x)*grain,
                             127.5 + 13*slope*pass_mask, 254.5)
            elif kind=='albedo':
                warm = .5 + .5*math.sin(TAU*(4*x + y))
                color=(174+52*hv+10*warm, 167+61*hv, 172+59*hv)
            else:
                dx=(tex_height(x+1/size,y)-tex_height(x-1/size,y))*1.56
                dy=(tex_height(x,y+1/size)-tex_height(x,y-1/size))*1.56
                length=(1+dx*dx+dy*dy)**.5
                color=(127.5*(1-dx/length),127.5*(1-dy/length),127.5*(1+1/length))
            row.extend(clamp(c) for c in color)
        rows.append(row)
    def chunk(t,d):
        return struct.pack('>I',len(d))+t+d+struct.pack('>I',zlib.crc32(t+d))
    return b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',size,size,8,2,0,0,0))+chunk(b'IDAT',zlib.compress(b''.join(rows),9))+chunk(b'IEND',b'')

doc['images']=[]
doc['textures']=[]
doc['samplers']=[{'magFilter':9729,'minFilter':9987,'wrapS':10497,'wrapT':10497}]
for name in ('albedo','normal','steel_rough','steel_normal'):
    doc['images'].append({'name':'carmesim_twill_'+name,'mimeType':'image/png','bufferView':buf(image(name))})
    doc['textures'].append({'sampler':0,'source':len(doc['images'])-1})

finishes=[
    ((.266,.313,.364),.77,.38), # satin body, broad restrained reflections
    ((.51,.56,.61),.87,.24),  # highest polish only on the bevel
    ((.070,.094,.131),.61,.51), # recessed relief, not black paint
    ((.185,.221,.265),.73,.44),
    ((.034,.023,.028),.00,.86),   # dry leather substrate
    ((.226,.014,.027),.00,.76),   # woven dyed fibers, no metal specular
    ((.310,.024,.037),.00,.68),
    ((.048,.058,.075),.59,.48),   # graphite hardware
    ((.254,.103,.067),.66,.50),   # small amber NOVA-style hardware accent
]
for i,(rgb,metal,rough) in enumerate(finishes):
    material=doc['materials'][i]
    p=material['pbrMetallicRoughness']
    p.update(baseColorFactor=[*rgb,1],metallicFactor=metal,roughnessFactor=rough)
    if i in (0,1,2,3):
        uv_for(i, steel=True)
        p['roughnessFactor'] = min(1.0,rough*2.35)
        p['metallicRoughnessTexture']={'index':2}
        material['normalTexture']={'index':3,'scale':.45 if i in (0,2) else .23}
    if i in (5,6):
        uv_for(i)
        material['normalTexture']={'index':1,'scale':.34}
        p['baseColorTexture']={'index':0}
data.extend(bytes((-len(data))%4))
doc['buffers'][0]['byteLength']=len(data)
j=json.dumps(doc,ensure_ascii=False,separators=(',',':')).encode()
j+=b' '*((-len(j))%4)
out.write_bytes(struct.pack('<4sIII4s',b'glTF',2,28+len(j)+len(data),len(j),b'JSON')+j+struct.pack('<I4s',len(data),b'BIN\0')+data)
