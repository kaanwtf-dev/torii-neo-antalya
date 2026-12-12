import bpy, sys, math, mathutils
args=sys.argv[sys.argv.index('--')+1:]
glb, tex, out = args
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=glb)
for o in list(bpy.data.objects):
    if o.name.startswith('Icosphere'): bpy.data.objects.remove(o)
if tex != '-':
    img=bpy.data.images.load(tex)
    for n in [n for m in bpy.data.materials if m.node_tree for n in m.node_tree.nodes]:
        if n.type=='TEX_IMAGE': n.image=img; n.interpolation='Closest'
sc=bpy.context.scene
sc.render.engine='BLENDER_WORKBENCH'
sc.display.shading.light='FLAT'; sc.display.shading.color_type='TEXTURE'
sc.render.resolution_x=sc.render.resolution_y=400
cam=bpy.data.cameras.new('c'); cam.type='ORTHO'; cam.ortho_scale=.5
co=bpy.data.objects.new('c',cam); sc.collection.objects.link(co); sc.camera=co
tgt=mathutils.Vector((0,0,float(__import__('os').environ.get('TZ_',1.98))))
for name,d in [('front',(0,-1,0)),('right',(-1,0,0)),('left',(1,0,0)),('q',(0.7,-0.7,0)),('back',(0,1,0))]:
    co.location=tgt+mathutils.Vector(d)*3
    co.rotation_euler=(tgt-co.location).to_track_quat('-Z','Y').to_euler()
    sc.render.filepath=out+'_'+name+'.png'
    bpy.ops.render.render(write_still=True)
