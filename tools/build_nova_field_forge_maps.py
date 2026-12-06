"""Build two independent game-ready UV atlases. CC0 raw inputs stay offline."""
from pathlib import Path
import argparse
from io import BytesIO
import json
from zipfile import ZipFile

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from scipy.ndimage import distance_transform_edt, gaussian_filter

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets/materials/nova_field_forge"
FONT = Path("/usr/share/fonts/truetype/dejavu/DejaVuSansCondensed-Bold.ttf")


def unpack(zip_file):
    with ZipFile(zip_file) as archive:
        def read(suffix, mode):
            matching = next(n for n in archive.namelist() if n.endswith(f"_{suffix}.jpg"))
            with Image.open(BytesIO(archive.read(matching))) as im:
                return np.array(im.convert(mode), dtype=np.float32) / 255.
        return read("Color", "L"), read("NormalGL", "RGB"), read("Roughness", "L")


def tile(tex, width, height, sx, sy, offset):
    y, x = np.mgrid[:height, :width]
    h,w=tex.shape[:2]
    return tex[(np.int32(y*sy)+offset)%h,(np.int32(x*sx)+offset*2)%w]


def stamp(im, variant,p, cell):
    d=ImageDraw.Draw(im)
    dark=(19,31,47) if variant=="lumen" else (39,39,56)
    pale=(166,181,188) if variant=="lumen" else (177,185,199)
    warm=(165,75,34) if variant=="lumen" else (158,93,108)
    if cell in (0,6): sign=1
    elif cell in (1,7): sign=-1
    else: sign=0

    def line(points, color, width=2):
        d.line([p(*x) for x in points],fill=color,width=width,joint="curve")
    def block(points,color):
        d.polygon([p(*x) for x in points],fill=color)
    def txt(center,label,fs,color):
        # Letterforms are raster insignia, not a bundled font.
        f=ImageFont.truetype(str(FONT),size=fs) if FONT.exists() else ImageFont.load_default()
        d.text(p(*center),label,anchor="mm",font=f,fill=color,stroke_width=0)

    if variant == "lumen":
        if cell>=6:
            # Low-key serial notches on the upper receiver; existing workshop
            # badge there remains independent and untouched.
            line(((.103,.029),(.135,.029),(.149,.025),(.201,.025)),pale,2)
            line(((.150,.019),(.190,.019),(.199,.023)),dark,3)
            for y in (.154,.160,.166):
                line(((y,.018),(y+.005,.022)),warm,2)
            line(((-.021,.015),(-.007,.015),(-.002,.020),(.028,.020)),pale,1)
        elif sign:
            # The moving top has its own seal; body-only workshop mark stays
            # unchanged several centimetres below this line.
            block([(.064,.061),(.074,.068),(.141,.068),(.131,.061)],dark)
            txt((.102,.0646),"LM · P4",17,pale)
            line(((.096,.058),(.142,.058),(.167,.060)),pale,2)
            line(((.145,.056),(.167,.056),(.181,.053)),dark,3)
            for y in [.185,.191,.197,.203]:
                line(((y,.040),(y+.005,.045)),pale,2)
            line(((.228,.035),(.239,.037),(.247,.032)),warm,3)
        elif cell==2:
            block([(.080,-.027),(.129,-.027),(.135,-.024),(.088,-.024)],dark)
            txt((.108,-.025),"A / NOVA",11,pale)
            line(((.064,.022),(.085,.024),(.176,.024),(.198,.019)),warm,3)
            line(((.064,-.027),(.068,-.025),(.077,-.025)),pale,2)
        elif cell==5:
            # A restrained rear service seal: the back of the moving part is
            # the single closest painted face to the normal gameplay camera.
            block([(-.013,.038),(.013,.038),(.016,.042),(.014,.050),
                   (-.014,.050),(-.016,.042)],dark)
            line(((-.012,.039),(.012,.039),(.015,.042)),pale,3)
            line(((-.014,.049),(.014,.049)),warm,4)
            txt((.000,.0445),"P 4",14,pale)
    else:
        if sign:
            # Keep the old workshop serial on the receiver. New markings are
            # small alignment/finish accents instead of overlapping logos.
            line(((-.076,.038),(-.033,.038),(-.015,.044),(.039,.044)),pale,2)
            line(((.101,-.002),(.123,-.002),(.133,.006)),pale,2)
            line(((.266,.036),(.281,.036),(.288,.032)),pale,2)
            txt((.322,.014),"04",16,pale)
            for y in [.350,.357,.364,.371]:
                line(((y,.020),(y+.005,.026)),warm,2)
        elif cell==2:
            # Machined-looking shallow guide surrounding the original spine;
            # painted reference markings sit on its bevel-free inner stripe.
            block([(-.105,-.016),(.017,-.016),(.041,-.011),(.049,-.007),(.049,.007),
                   (.027,.013),(-.096,.013),(-.109,.008),(-.109,-.011)],dark)
            txt((-.041,.000),"NOVA / V T",14,pale)
            line(((-.104,-.016),(.018,-.016),(.037,-.012)),pale,2)
            line(((-.101,.013),(-.031,.013),(-.015,.010),(.018,.010)),warm,3)
            txt((.100,.005),"V Ó R T I C E",14,pale)
            line(((.278,-.011),(.371,-.011),(.393,-.008),(.445,-.008)),pale,2)
        elif cell==5:
            # Short dark contour on the camera-facing end; the chassis is
            # still the exact same mesh and magnetic/camera points.
            block([(-.017,.011),(.017,.011),(.022,.016),(.022,.036),
                   (.016,.041),(-.016,.041),(-.022,.036),(-.022,.016)],dark)
            line(((-.018,.015),(-.015,.012),(.016,.012),(.020,.016)),pale,2)
            line(((-.017,.040),(.015,.040)),warm,3)
            txt((0.,.025),"V T",13,pale)

def bake(desc, metal_scan, variant):
    assert desc["mesh"]==variant
    aw,ah=desc["atlas"];cw,ch=desc["chart"];pad=desc["pad"]
    one=np.zeros((ah,aw,3),np.uint8)
    normal_map=Image.fromarray(one + np.array([128,128,255],np.uint8))
    orm_map=Image.fromarray(one + np.array([255,128,50],np.uint8))
    color_map=Image.fromarray(one + np.array([45,55,64],np.uint8))
    rng=np.random.default_rng(371070 if variant=="lumen" else 212110)
    y,x=np.mgrid[:ch,:cw]
    # Base colour is sRGB; keep light values restrained to avoid clipped white.
    base_col=(88.,104.,123.) if variant=="lumen" else (78.,86.,111.)

    for cell,faces in enumerate(desc["shapes"]):
        if not faces:
            continue
        left=(cell%2)*cw;bottom=(cell//2)*ch
        local=lambda u,v:(u-left,ch-1-(v-bottom))
        area=Image.new("L",(cw,ch)); d=ImageDraw.Draw(area)
        for poly in faces:
            d.polygon([local(u,v) for u,v in poly],fill=255)
        inside=np.asarray(area)>0
        dist=distance_transform_edt(inside)
        outer=distance_transform_edt(~inside)
        # The edge tarnish follows the actual panel contour, not a repeating
        # global "all scratches" layer. Microcontrast pools behind the edge.
        m,n,r=(tile(m,cw,ch,*mul,11+cell*271) for m,mul in
                  zip(metal_scan,[(1.3,2.1),(1.3,2.1),(1.3,2.1)]))
        flake=gaussian_filter(rng.random((ch,cw)),(1.2,2.3),mode="wrap")
        wear=np.exp(-np.square((dist+outer)/3.1))*np.clip((flake-.45)*5,0,.65)
        g=rng.normal(0.,1.,(ch,cw))
        swept=gaussian_filter(g,(.4,2.9),mode="wrap")
        broad=gaussian_filter(g,6.7,mode="wrap")
        hair=Image.new("L",(cw,ch));dd=ImageDraw.Draw(hair)
        for _ in range(435):
            py,px=int(rng.integers(0,ch)),int(rng.integers(0,cw))
            if not inside[py,px]: continue
            long=int(rng.integers(3,26))
            dd.line((px,py,px+long,py+int(rng.integers(-3,4))),fill=int(rng.integers(9,64)),width=1)
        hair=np.asarray(hair,dtype=np.float32)/255
        dr=(m-.60)*24+swept*5+broad*33+g*1.1
        color = (51.,64.,80.) if cell>=6 else base_col
        rgb=np.tile(np.asarray(color),(ch,cw,1))+dr[:,:,None]
        u=(x-pad)/(cw-2*pad)
        v=(ch-1-y-pad)/(ch-2*pad)
        axis,sign=desc["directions"][cell]
        if sign==-1: u=1-u
        ix,iy=((1,2) if axis==0 else (1,0) if axis==2 else (0,2))
        box = desc["receiver_bounds"] if cell>=6 else desc["bounds"]
        la,ha=box[ix]
        lb,hb=box[iy]
        U=la+u*(ha-la); V=lb+v*(hb-lb)
        def p(a,b):
            cx=(a-la)/(ha-la); cy=(b-lb)/(hb-lb)
            if sign==-1: cx=1-cx
            return pad+cx*(cw-2*pad),ch-1-pad-cy*(ch-2*pad)
        if cell>=6:
            lower = .009 - .010 * np.clip((U-.13)/.08,0.,1.)
            rgb+=(V>lower)[:,:,None]*[13.,14.,15.]
            rgb+=((U>.037)&(U<.126)&(V<.014))[:,:,None]*[-9.,-9.,-7.]
            rgb+=(np.abs(V-lower)<.0013)[:,:,None]*[-8.,-10.,-11.]
        if variant=="lumen" and axis==0 and cell<6:
            band = .048 + .021 * np.clip((U-.147)/.080, 0., 1.)
            rgb+=(V>band)[:,:,None]*[17.,18.,20.]
            rgb+=((U>.193)&(V>band-.009)&(U<.244))[:,:,None]*[9.,6.,-1.]
            rgb+=((V<.036)&(U>.095))[:,:,None]*[-15.,-14.,-14.]
            rgb+=(np.abs(V-band)<.0016)[:,:,None]*[-12.,-14.,-14.]
        if variant=="lumen" and axis==2:
            rgb+=((np.abs(V)<.021)&(U>.022)&(U<.193))[:,:,None]*[-14.,-12.,-10.]
            rgb+=((np.abs(V)>.024)&(U>.045)&(U<.164))[:,:,None]*[10.,10.,11.]
        if variant=="vortex" and axis==0:
            # Pewter upper cheek islands over a deep gunmetal lower chassis.
            seam=.025+(U+.015)*.087
            silver=((V>seam)&(U<.158)) | (((U>.247)&(U<.329))&(V>.025))
            rgb+=silver[:,:,None]*[35.,35.,34.]
            rgb+=((U>.165)&(U<.279))[:,:,None]*[-12.,-10.,-4.]
            rgb+=((V<seam-.015)&(U<.16))[:,:,None]*[-13.,-13.,-13.]
            rgb+=(np.abs(V-seam)<.0017)[:,:,None]*[-12.,-15.,-17.]
        if variant=="vortex" and axis==2 and sign==1:
            rgb+=(np.abs(V)<.011)[:,:,None]*[17.,16.,15.]
            rgb+=((U>.185)&(U<.259))[:,:,None]*[-12.,-11.,-7.]
        chips = np.zeros_like(wear)
        cut_oil = np.zeros_like(wear)
        if variant=="vortex" and axis in (0,2) and (axis==0 or sign==1):
            # Wear on the painted shell only: intermittent contact patches on
            # exposed edges, not freckling across the whole plate. The original
            # silhouette, tint families, icon colors and moving pieces stay put.
            coarse = gaussian_filter(g,(3.4,6.6),mode="wrap")
            fine = gaussian_filter(g,(.65,1.35),mode="wrap")
            patch = np.clip(.53+10.7*coarse+2.1*fine,0,1)
            worn_reach = 1.0 + 9.0*np.power(patch,2.8)
            reach = np.clip((worn_reach - dist - outer + .5)*.55,0,1)
            if axis==0:
                exposed = (V>.019) | (U>.29)
                exposed &= (U<-.031) | ((U>.012)&(U<.19)) | ((U>.27)&(U<.47))
            else:
                exposed = (np.abs(V)>.013) & ((U<-.019) | ((U>.15)&(U<.38)))
            chips = reach * exposed * np.clip((patch-.54)*2.3,0,.72)
            cut_oil = exposed * np.exp(-np.square((dist+outer)/5.4)) * (1.0-patch)
            # The abraded undercoat is a desaturated, slightly brighter metal.
            # A small dark band next to low-wear edges keeps the bevel distinct.
            rgb+=chips[:,:,None]*[77.,84.,88.]
            rgb-=cut_oil[:,:,None]*[12.,11.,9.]
        rgb+=(hair*32+wear*(66 if cell>=6 else 72))[:,:,None]*np.array([1.03,.98,.88])
        color=Image.fromarray(np.clip(rgb,0,255).astype(np.uint8))
        stamp(color,variant,p,cell)
        # End use of stamps is intentionally selective: no all-over decals.
        height = .12*gaussian_filter(g,.65)+.35*swept + hair*.9
        panel_rim = np.zeros_like(inside)
        if variant=="lumen" and cell==5:
            # Height and roughness make the rear printed outline read under
            # varying light without adding emitting decals or contact meshes.
            panel_rim = (np.abs(U) < .0138) & ((np.abs(V-.0387)<.0009)|(np.abs(V-.0498)<.0008))
            height += gaussian_filter(panel_rim.astype(float),1.1)*.72
        if variant=="vortex":
            height += gaussian_filter(chips,.72)*.51
        dy,dx=np.gradient(height)
        rgbn=np.stack([-.086*dx,.086*dy,np.ones_like(dx)],axis=-1)
        rgbn[:,:,:2]+=(n[:,:,:2]*2.-1.)*.15
        rgbn/=np.sqrt((rgbn**2).sum(2,keepdims=True))
        norm=Image.fromarray(np.uint8(np.clip((rgbn*.5+.5)*255+0.5,0,255)))
        roughness=np.clip(.49+(r-.45)*.19+broad*.055-wear*.28+hair*.12-panel_rim*.064-chips*.14+cut_oil*.075,.25,.68)
        metalness=np.clip((.30 if cell>=6 else .19 if variant=="lumen" else .28)+wear*.60+hair*.15+chips*.38,0,.88)
        ao=np.clip(.99-wear*.14+broad*.048,.74,1.)
        orm=Image.fromarray(np.uint8(np.stack([ao,roughness,metalness],axis=-1)*255+.5))
        paste_xy=(left,ah-bottom-ch)
        color_map.paste(color,paste_xy);normal_map.paste(norm,paste_xy);orm_map.paste(orm,paste_xy)
    OUT.mkdir(parents=True,exist_ok=True)
    for key,img,quality in (("color",color_map,92),("normal",normal_map,94),("orm",orm_map,94)):
        img.save(OUT/f"{variant}_{key}.webp",format="WEBP",quality=quality,method=6)


if __name__=="__main__":
    parser=argparse.ArgumentParser()
    parser.add_argument("--metal037-zip",type=Path,required=True)
    parser.add_argument("--uv-dir",type=Path,required=True)
    parser.add_argument("--variant",choices=("lumen","vortex"),help="Bake only the selected weapon atlas.")
    args=parser.parse_args()
    scan=unpack(args.metal037_zip)
    for variant in ((args.variant,) if args.variant else ("lumen","vortex")):
        desc=json.loads((args.uv_dir/f"{variant}_uv.json").read_text(encoding="utf-8"))
        bake(desc,scan,variant)
