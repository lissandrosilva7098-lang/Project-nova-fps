import bpy, math, os
from pathlib import Path
from mathutils import Vector
root=Path.cwd()
out=root/'assets/models/weapons/aurora'
out.mkdir(parents=True,exist_ok=True)
specs=[
 ('vesper','Vésper S9','Submetralhadora',.41,.16,.09,.10,5,'kinetic',1,1,9,780,36,1.4,52),
 ('lumen','Lúmen P4','Pistola',.24,.026,.062,.04,2,'energy',0,0,22,330,14,.4,50),
 ('meridian','Meridiano R7','Fuzil de precisão',.50,.22,.077,.49,2,'kinetic',4,0,70,85,6,.08,215),
 ('caldera','Caldeira M6','Canhão rotativo',.50,.16,.15,.26,6,'energy',1,1,11,900,72,1.7,75),
 ('relay','Relé A3','Carabina',.45,.19,.086,.19,4,'kinetic',1,1,16,510,27,.6,100)]
def mat(name,rgb,metal,rough,em=0):
 m=bpy.data.materials.new(name);m.diffuse_color=(*rgb,1);m.use_nodes=True
 n=m.node_tree.nodes.get('Principled BSDF')
 for k,v in [('Base Color',(*rgb,1)),('Metallic',metal),('Roughness',rough)]: n.inputs[k].default_value=v
 if em:
  n.inputs.get('Emission Color',n.inputs.get('Emission')).default_value=(*rgb,1)
  n.inputs['Emission Strength'].default_value=em
 return m
for idx,(id,name,kind,L,stock,W,barrel,cells,slot,cat,mode,dmg,rpm,mag,spread,reach) in enumerate(specs):
 bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete()
 white=mat('Cerâmica polar',(.75,.77,.74),.49,.34);steel=mat('Titânio',(.16,.18,.20),.87,.28);dark=mat('Grafite',(.036,.042,.049),.57,.4);red=mat('Lacre rubro',(.67,.045,.025),.45,.39);ion=mat('Células iônicas',(.03,.72,1),.25,.21,2.6)
 def box(label,x,y,z,w,l,h,m,angle=0):
  bpy.ops.mesh.primitive_cube_add(size=1,location=(x,y,z))
  o=bpy.context.object;o.name=label;o.dimensions=(w,l,h)
  bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
  o.rotation_euler.x=angle
  bevel=o.modifiers.new('Fresagem','BEVEL');bevel.width=min(w,l,h)*.20;bevel.segments=2
  bpy.ops.object.modifier_apply(modifier=bevel.name);o.data.materials.append(m)
 def tube(x,y,z,r,l,m):
  bpy.ops.mesh.primitive_cylinder_add(vertices=12,radius=r,depth=l,rotation=(math.pi/2,0,0),location=(x,y,z))
  bpy.context.object.data.materials.append(m)
 # Blender +Y forward maps to -Z in glTF.
 box('Longarina',0,L*.38,.005,W,L,.096,dark)
 box('Carenagem',0,L*.43,.062,W*1.12,L*.97,.045,white)
 box('Punho',0,-.014,-.078,.042,.057,.14,dark,-.22)
 box('Base do punho',0,-.027,-.148,.05,.062,.017,steel)
 box('Guarda-mato',0,.047,-.081,.019,.087,.016,steel)
 box('Travessa',0,.09,-.046,.017,.015,.077,dark)
 if idx!=1:
  box('Coronha',0,-stock*.58,.012,W*.70,stock,.042,steel)
  box('Soleira',0,-stock*.98,-.009,W*.92,.036,.097,white,-.12)
 if idx in (0,4): box('Alimentador',0,L*.26,-.072,.051,.084,.105,dark,-.12)
 for side in [-1,1]:
  box('Placa lateral',side*W*.48,L*.48,.012,.015,L*.75,.065,white)
  box('Faixa de inspeção',side*W*.57,L*.42,.034,.004,L*.68,.005,red)
  box('Recesso térmico',side*W*.57,L*.44,-.007,.007,L*.52,.045,dark)
  for i in range(cells):
   y=L*(.23+.40*i/max(1,cells-1))
   box('Dissipador',side*W*.62,y,-.004,.007,.012,.033,ion,-.2)
  for i in range(4):
   box('Aleta',side*W*.57,L*(.7+.04*i),.055,.008,.007,.024,steel,-.27)
 muzzle=L*.88+barrel
 if idx==3:
  for i in range(5):
   theta=i*2*math.pi/5
   tube(math.cos(theta)*.041,L*.88+barrel*.48,.012+math.sin(theta)*.041,.018,barrel,steel)
  tube(0,muzzle-.037,.012,.066,.035,dark)
 else:
  tube(0,L*.88+barrel*.5,.012,W*.30,barrel,steel)
  box('Freio de boca',0,muzzle-.01,.013,W*.76,.072,.056,white)
  tube(0,muzzle+.023,.012,W*.24,.012,dark)
 for x in [-.024,.024]: box('Arco do colimador',x,L*.15,.108,.007,.022,.058,steel)
 box('Ponte do colimador',0,L*.15,.137,.054,.022,.007,dark)
 box('Massa de mira',0,L*.76,.098,.004,.012,.028,ion)
 bpy.ops.object.select_all(action='SELECT');bpy.context.view_layer.objects.active=bpy.context.selected_objects[0]
 bpy.ops.object.join();o=bpy.context.object;o.name=id
 bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
 bpy.ops.export_scene.gltf(filepath=str(out/(id+'.glb')),export_format='GLB',use_selection=True)
 p=root/('weapons/models/'+id+'_model.tscn')
 p.write_text(f'''[gd_scene format=3]
[ext_resource type="PackedScene" path="res://assets/models/weapons/aurora/{id}.glb" id="model"]
[sub_resource type="SphereMesh" id="flash"]
radius = 0.04
height = 0.08
[node name="Arma" type="Node3D"]
[node name="Core" parent="." instance=ExtResource("model")]
[node name="GripRight" type="Marker3D" parent="."]
position = Vector3(0,-0.075,0.015)
[node name="SightAnchor" type="Marker3D" parent="."]
position = Vector3(0,0.112,{-L*.15:.4f})
[node name="Muzzle" type="Marker3D" parent="."]
position = Vector3(0,0.012,{-muzzle-.03:.4f})
[node name="MuzzleFlash" type="MeshInstance3D" parent="Muzzle"]
visible = false
mesh = SubResource("flash")
''')
 import re
 s=(root/'resources/definitions/weapons/zephyr_pulse.tres').read_text().replace('zephyr_pulse',id)
 for key,val in {'weapon_category':cat,'fire_mode':mode,'damage':dmg,'fire_rate_rpm':rpm,'spread_degrees':spread,'magazine_size':mag,'reserve_ammo':mag*6,'range_meters':reach,'reload_seconds':round(1.0+mag*.023,2),'icon_path':'"res://assets/ui/icons/weapon_'+id+'.svg"','display_name':'"'+name+'"','description':'"'+kind+' da linha Aurora."','tags':'Array[StringName]([&"aurora"])'}.items():
  s=re.sub(r'^'+key+' = .*$',key+' = '+str(val),s,flags=re.M)
 (root/('resources/definitions/weapons/'+id+'.tres')).write_text(s)
 s=(root/'resources/definitions/items/weapons/zephyr_pulse.tres').read_text().replace('zephyr_pulse',id).replace('&"energy"','&"'+slot+'"').replace('Pulso Zéfiro',name).replace('&"starter"','&"aurora"')
 s=re.sub(r'^description = .*$',f'description = "{kind} de serviço da linha Aurora."',s,flags=re.M)
 (root/('resources/definitions/items/weapons/'+id+'.tres')).write_text(s)
 # Orthographic side silhouette derived from the finished mesh, same proportions as the in-game gun.
 coords=[(v.co.y,v.co.z) for v in o.data.vertices];ys,zs=zip(*coords);factor=min(122/(max(ys)-min(ys)),58/(max(zs)-min(zs)))
 faces=[]
 for face in o.data.polygons:
  if face.normal.x<.04:continue
  poly=' '.join(f'{3+(max(ys)-coords[i][0])*factor:.1f},{4+(max(zs)-coords[i][1])*factor:.1f}' for i in face.vertices)
  faces.append('<polygon points="'+poly+'"/>')
 target=root/('assets/ui/icons/weapon_'+id+'.svg');target.parent.mkdir(parents=True,exist_ok=True)
 target.write_text('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 64" width="128" height="64"><g fill="#eaf1f6">' + ''.join(faces) + '</g></svg>')
