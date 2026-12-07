import bpy,json,math,pathlib,sys
from mathutils import Matrix,Vector
args=sys.argv[sys.argv.index('--')+1:]
p=pathlib.Path(args[0])
registry=json.loads((p/'list.json').read_text())
dest=pathlib.Path(args[1])
dest.mkdir(parents=True,exist_ok=True)
report={}
def node_image(nodes,path,color=True):
 n=nodes.new('ShaderNodeTexImage')
 n.image=bpy.data.images.load(path,check_existing=True)
 n.image.colorspace_settings.name='sRGB' if color else 'Non-Color'
 return n
for asset,source in registry.items():
 bpy.ops.wm.read_factory_settings(use_empty=True)
 bpy.ops.import_scene.fbx(filepath=source['fbx'],use_image_search=False)
 objs=[o for o in bpy.context.scene.objects if o.type=='MESH']
 rotation=Matrix.Rotation(math.pi/2,4,'X')
 for o in objs:
  o.data.transform(rotation@o.matrix_world)
  o.parent=None
  o.matrix_world=Matrix.Identity(4)
 bpy.context.view_layer.update()
 verts=[v.co for o in objs for v in o.data.vertices]
 center=Vector((.5*(min(v.x for v in verts)+max(v.x for v in verts)),
                .5*(min(v.y for v in verts)+max(v.y for v in verts)),min(v.z for v in verts)))
 for o in objs:o.data.transform(Matrix.Translation(-center));o.data.update()
 for source_name,item in source['slots'].items():
  material=bpy.data.materials[source_name]
  material.name=item['prefix'];material.use_nodes=True
  n=material.node_tree.nodes;n.clear(); links=material.node_tree.links
  sh=n.new('ShaderNodeBsdfPrincipled'); out=n.new('ShaderNodeOutputMaterial')
  links.new(sh.outputs['BSDF'],out.inputs['Surface'])
  base=node_image(n,item['base']);links.new(base.outputs['Color'],sh.inputs['Base Color'])
  if item.get('alpha'):
   material.surface_render_method='BLENDED'
   sh.inputs['Roughness'].default_value=.17
   links.new(base.outputs['Alpha'],sh.inputs['Alpha'])
  else:
   orm=node_image(n,item['orm'],False);sep=n.new('ShaderNodeSeparateColor')
   links.new(orm.outputs['Color'],sep.inputs['Color'])
   links.new(sep.outputs['Green'],sh.inputs['Roughness']);links.new(sep.outputs['Blue'],sh.inputs['Metallic'])
   normal=node_image(n,item['normal'],False);mapping=n.new('ShaderNodeNormalMap')
   links.new(normal.outputs['Color'],mapping.inputs['Color']);links.new(mapping.outputs['Normal'],sh.inputs['Normal'])
   if 'emission' in item:
    emissive=node_image(n,item['emission']);links.new(emissive.outputs['Color'],sh.inputs['Emission Color'])
    sh.inputs['Emission Strength'].default_value=1.0
 for o in list(bpy.context.scene.objects):o.select_set(o in objs)
 bpy.context.view_layer.objects.active=objs[0]
 output=dest/(asset+'.glb')
 bpy.ops.export_scene.gltf(filepath=str(output),export_format='GLB',use_selection=True,
  export_yup=True,export_image_format='AUTO',export_apply=False,export_animations=False)
 for o in objs:o.data.calc_loop_triangles()
 report[asset]={'file':output.name,'triangles':sum(len(o.data.loop_triangles) for o in objs),
               'meshes':[o.name for o in objs],'bytes':output.stat().st_size}
 print('NATIVE_PROP',asset,report[asset],flush=True)
(dest/'MODELS.json').write_text(json.dumps(report,indent=2)+'\n')
