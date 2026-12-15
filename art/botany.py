"""Reduce selected Poly Haven 1K glTF meshes for instancing. Run in Blender 4.5."""
from pathlib import Path
import bpy
from mathutils import Vector

root = Path(__file__).resolve().parents[1]
for asset, index, budget in [('fern_02',0,960),('flower_gazania',3,1100),
                              ('flower_heliophila',2,2300),('boulder_01',0,480)]:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    src = root/'test-results'/asset/(asset+'.gltf')
    bpy.ops.import_scene.gltf(filepath=str(src))
    meshes = [obj for obj in bpy.context.scene.objects if obj.type=='MESH']
    obj = sorted(meshes, key=lambda o: o.data.name)[index]
    if asset=='flower_heliophila':
        obj = min(meshes,key=lambda o:len(o.data.polygons))
    obj.name = 'Specimen'
    bpy.ops.object.select_all(action='DESELECT')
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    obj.parent = None
    obj.location = (0,0,0)
    bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    if asset=='boulder_01':
        bpy.ops.object.mode_set(mode='EDIT')
        bpy.ops.mesh.select_all(action='SELECT')
        bpy.ops.mesh.remove_doubles(threshold=.0001)
        bpy.ops.object.mode_set(mode='OBJECT')
    mod = obj.modifiers.new('Field LOD','DECIMATE')
    mod.ratio = min(1.,budget/len(obj.data.polygons))
    bpy.ops.object.modifier_apply(modifier=mod.name)
    bounds = list(zip(*obj.bound_box))
    origin = Vector([(min(v)+max(v))*.5 for v in bounds])
    if asset!='boulder_01':
        origin.z = min(bounds[2])
    for vert in obj.data.vertices:
        vert.co -= origin
        if asset=='boulder_01':
            for i in range(3):
                vert.co[i] /= max(bounds[i])-min(bounds[i])
    for material in obj.data.materials:
        material.use_backface_culling = False
    print('Botany',asset,len(obj.data.polygons),obj.dimensions[:])
    bpy.ops.export_scene.gltf(filepath=str(root/'game/assets/vale'/(asset+'.glb')),
        use_selection=True,export_animations=False,export_image_format='AUTO')
