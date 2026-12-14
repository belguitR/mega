"""Build the Wayfarer's Gate. Run with Blender in background mode."""
from pathlib import Path
import math as m
import random

import bpy
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[1]
rng = random.Random(47)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene


def material(name, color, roughness=.72, metal=0, glow=0):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*color, 1)
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get('Principled BSDF')
    shader.inputs['Base Color'].default_value = (*color, 1)
    shader.inputs['Roughness'].default_value = roughness
    shader.inputs['Metallic'].default_value = metal
    shader.inputs['Emission Color'].default_value = (*color, 1)
    shader.inputs['Emission Strength'].default_value = glow
    return mat


stone = [material(f'Weathered limestone {i}', col) for i, col in enumerate([
    (.37, .40, .32), (.49, .49, .38), (.59, .54, .41), (.42, .44, .36),
    (.29, .33, .29), (.44, .43, .34), (.54, .51, .43)])]
trim = material('Aged brass', (.48, .24, .065), .35, .76)
bright = material('Polished brass', (.68, .39, .13), .27, .7)
seam = material('Carved recess', (.064, .074, .059))
light = material('Incised copper lumen', (.035, .69, .59), .31, .24, 2.8)
foliage = [material(f'Vegetation {i}', col) for i, col in enumerate([
    (.064, .13, .043), (.16, .24, .052), (.27, .32, .073), (.11, .26, .12)])]
petal = material('Saffron petals', (.78, .35, .026))
center = material('Pollen', (.84, .66, .16))
gem = [material(f'Aether facet {i}', col, .29, .23, glow) for i, (col, glow) in enumerate([
    ((.018, .23, .36), .3), ((.025, .48, .58), .65), ((.08, .73, .75), .95),
    ((.28, .9, .92), 1.15), ((.038, .34, .41), .45), ((.24, .66, .66), .8)])]


def surface(obj, mat, bevel=0):
    obj.data.materials.append(mat)
    if bevel:
        modifier = obj.modifiers.new('Worn edges', 'BEVEL')
        modifier.width = bevel
        modifier.segments = 2
        modifier = obj.modifiers.new('Weighted corner normals', 'WEIGHTED_NORMAL')
        modifier.keep_sharp = True
    return obj


def mesh(name, verts, faces, mat, bevel=0):
    data = bpy.data.meshes.new(name)
    data.from_pydata(verts, [], faces)
    data.update()
    obj = bpy.data.objects.new(name, data)
    scene.collection.objects.link(obj)
    return surface(obj, mat, bevel)


def cylinder(name, radius, depth, z, mat, bevel=.032, sides=48):
    bpy.ops.mesh.primitive_cylinder_add(vertices=sides, radius=radius, depth=depth, location=(0, 0, z))
    obj = bpy.context.object
    obj.name = name
    return surface(obj, mat, bevel)


def track(name, points, thickness, mat):
    path = bpy.data.curves.new(name, 'CURVE')
    path.dimensions = '3D'
    path.bevel_depth = thickness
    path.bevel_resolution = 2
    spline = path.splines.new('POLY')
    spline.points.add(len(points) - 1)
    for point, co in zip(spline.points, points):
        point.co = (*co, 1)
    obj = bpy.data.objects.new(name, path)
    scene.collection.objects.link(obj)
    surface(obj, mat)
    bpy.ops.object.select_all(action='DESELECT')
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.convert(target='MESH')
    obj.select_set(False)


def rock(name, xyz, scale, mat, subdivision=1):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=subdivision, radius=1, location=xyz)
    obj = bpy.context.object
    obj.name = name
    obj.scale = scale
    obj.rotation_euler.z = rng.uniform(-m.pi, m.pi)
    return surface(obj, mat)


def radial(a, r, z, y):
    return (r * m.cos(a), y, z + r * m.sin(a))


# Built in tiers and individual masonry blocks so the silhouette reads at game scale.
cylinder('Foundation', 1.91, .21, .105, stone[4], .05)
cylinder('Lower limestone course', 1.82, .17, .245, stone[0], .036)
cylinder('Foundation braiding', 1.786, .027, .319, trim, .008)
cylinder('Upper limestone course', 1.69, .19, .388, stone[3], .024)
cylinder('Recessed upper lip', 1.61, .069, .484, stone[1], .021)
cylinder('Inlaid border', 1.555, .026, .519, bright, .007)
cylinder('Sanctum floor', 1.523, .024, .533, stone[0], .007)
for r, width in [(1.37, .009), (.75, .008), (.33, .011)]:
    track('Floor engraving', [(r*m.cos(i*m.tau/64), r*m.sin(i*m.tau/64), .546) for i in range(65)], width, trim)

for i in range(24):
    a = i*m.tau/24
    pts = [(r*m.cos(a+d), r*m.sin(a+d), .548) for d, r in [(0, 1.32), (.023, 1.255), (0, 1.20), (-.023, 1.255), (0, 1.32)]]
    track('Compass stamp', pts, .008, trim)

arch_z = 1.91
for i in range(12):
    a = m.radians(-18 + i*18)
    b = a + m.radians(17.25)
    if i == 6:
        continue
    if i == 7:
        a += .075
    if i == 5:
        b -= .045
    inside = rng.uniform(.98, 1.055)
    outside = rng.uniform(1.43, 1.50)
    front = rng.uniform(-.305, -.26)
    back = rng.uniform(.22, .29)
    outline = [radial(t, r, arch_z, front) for t, r in [
        (a, inside), ((a+b)/2, inside), (b, inside-.024),
        (b+rng.uniform(-.032, .027), outside-.011), ((a+b)/2, outside), (a-.012, outside-.031)]]
    verts = outline + [(x+rng.uniform(-.034,.034), back, z+rng.uniform(-.028,.028)) for x,_,z in outline]
    faces = [tuple(reversed(range(6))), tuple(range(6,12))] + [(j,(j+1)%6,(j+1)%6+6,j+6) for j in range(6)]
    mesh('Limestone voussoir', verts, faces, rng.choice(stone), .049)
    for r, thickness in [(1.135, .016), (1.39, .012)]:
        track('Brass channel', [radial(a+.035+(b-a-.07)*j/6, r, arch_z, front-.003) for j in range(7)], thickness, trim)
    mid = (a+b)/2
    glyph = [(mid,1.30),(mid-.04,1.22),(mid,1.17),(mid+.04,1.22),(mid,1.30)]
    track('Inlaid runic diamond', [radial(t,r,arch_z,front-.009) for t,r in glyph], .013, bright)
    track('Luminous rune stroke', [radial(mid, r, arch_z, front-.023) for r in (1.201,1.263)], .012, light)
    if i in (0, 3, 5, 8, 11):
        split = [(b-.037,1.32), (b-.072,1.29), (b-.051,1.27), (b-.087,1.23)]
        track('Weathered hairline', [radial(t,r,arch_z,front+.001) for t,r in split], .004, seam)

for sign in [-1, 1]:
    for z, dims, mat in [(.65, (.38,.425,.103), stone[1]), (.756,(.339,.39,.042), trim), (1.045,(.27,.31,.267),stone[5]), (1.363,(.31,.356,.115),stone[2])]:
        bpy.ops.mesh.primitive_cube_add(size=2, location=(sign*1.14, 0, z))
        obj = bpy.context.object
        obj.name = 'Portal pier'
        obj.scale = dims
        bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
        surface(obj, mat, .049 if mat != trim else .018)
    track('Pier seal', [(sign*1.14+x,-.327,1.04+z) for x,z in [(0,.18),(.099,0),(0,-.18),(-.099,0),(0,.18)]], .026, trim)
    rock('Pier lumen', (sign*1.14,-.348,1.04), (.035,.026,.067), light)

# Suspended crystal with deliberately asymmetric triangular facets.
verts = [(0,-.04,2.77), (.075,.02,1.32)]
for j in range(6):
    angle = j*m.tau/6 + .2
    verts.append((.341*m.cos(angle), -.04+.27*m.sin(angle), 2.12+rng.uniform(-.12,.12)))
faces = [(0,2+j,2+(j+1)%6) for j in range(6)] + [(1,2+(j+1)%6,2+j) for j in range(6)]
crystal = mesh('Suspended aether', verts, faces, gem[0], .006)
for mat in gem[1:]:
    crystal.data.materials.append(mat)
for face, i in zip(crystal.data.polygons, [5,2,1,3,1,0,2,1,5,0,4,0]):
    face.material_index = i
for xyz, s in [((-.48,-.17,1.41),.058), ((.51,.02,2.46),.065), ((.41,-.24,1.52),.040), ((-.48,.02,2.62),.041)]:
    rock('Drifting aether mote', xyz, (s*.52,s*.60,s*1.4), gem[3])

for cx, cy in [(-1.39,-.44),(-1.22,.58),(.99,-.75),(1.4,.28),(-.52,-1.34),(.28,1.31)]:
    for j in range(7):
        x,y = cx+rng.uniform(-.15,.15),cy+rng.uniform(-.13,.13)
        if m.hypot(x,y) > 1.52:
            continue
        s = rng.uniform(.043,.112)
        rock('Moss cushion', (x,y,.557), (s,s*.73,s*.39),rng.choice(foliage),2)
        if j < 5:
            for k in range(3):
                lean = rng.uniform(-.06,.06)
                height = rng.uniform(.056,.16)
                mesh('Bent grass blade', [(x-.017,y,.558),(x+.017,y,.558),(x+lean*.7,y+.018,.55+height*.56),(x+lean,y+.044,.55+height),(x+lean*.55-.008,y+.017,.55+height*.55)],[(0,1,2,4),(4,2,3)],rng.choice(foliage))
        if j in [1,5]:
            h=rng.uniform(.09,.15)
            track('Wildflower stem',[(x,y,.55),(x+.012,y,.55+h)],.005,foliage[3])
            for k in range(5):
                angle = k*m.tau/5
                rock('Wildflower petal',(x+.012+.019*m.cos(angle),y+.019*m.sin(angle),.55+h),(.018,.014,.009),petal)
            rock('Flower center',(x+.012,y,.558+h),(.013,.013,.01),center)

# Merge only the export copy to keep draw calls bounded by material.
# Blender -Y becomes glTF +Z, and the exported origin stays at ground level.
for obj in scene.objects:
    obj.select_set(True)
bpy.ops.object.duplicate()
bpy.ops.object.convert(target='MESH')
asset = mesh('Wayfarer Gate', [], [], stone[0])
asset.select_set(True)
bpy.context.view_layer.objects.active = asset
bpy.ops.object.join()
bpy.ops.export_scene.gltf(filepath=str(ROOT/'game/assets/shrine.glb'), export_format='GLB', use_selection=True, export_apply=True)
bpy.data.objects.remove(asset, do_unlink=True)

# Noise and bump are studio-only. The GLB uses matching solid limestone colors.
for mat in stone:
    nodes, links = mat.node_tree.nodes, mat.node_tree.links
    shader = nodes.get('Principled BSDF')
    color = tuple(mat.diffuse_color)
    grain = nodes.new('ShaderNodeTexNoise')
    grain.inputs['Scale'].default_value = 46
    grain.inputs['Detail'].default_value = 3
    coordinates = nodes.new('ShaderNodeTexCoord')
    links.new(coordinates.outputs['Object'], grain.inputs['Vector'])
    pigment = nodes.new('ShaderNodeMixRGB')
    pigment.inputs[1].default_value = tuple(c * .82 for c in color[:3]) + (1,)
    pigment.inputs[2].default_value = tuple(c * 1.10 for c in color[:3]) + (1,)
    links.new(grain.outputs['Fac'], pigment.inputs[0])
    links.new(pigment.outputs[0], shader.inputs['Base Color'])
    bump = nodes.new('ShaderNodeBump')
    bump.inputs['Strength'].default_value = .18
    bump.inputs['Distance'].default_value = .016
    links.new(grain.outputs['Fac'], bump.inputs['Height'])
    links.new(bump.outputs[0], shader.inputs['Normal'])

floor = material('Midnight petrol cyclorama', (.021,.045,.054), .83)
cylinder('Studio ground', 200, .035, -.021, floor, 0, 64)


def aim(obj, point):
    obj.rotation_euler = (Vector(point) - obj.location).to_track_quat('-Z','Y').to_euler()


def area(name, xyz, point, power, color, size):
    data = bpy.data.lights.new(name, 'AREA')
    data.energy, data.color, data.shape, data.size = power, color, 'DISK', size
    obj = bpy.data.objects.new(name, data)
    scene.collection.objects.link(obj)
    obj.location = xyz
    aim(obj,point)


area('Warm limestone key', (-3.3,-4.5,6.6), (0,0,1.2), 670, (1,.82,.59), 4.1)
area('Glacial rim', (2.1,2.4,4.2), (0,0,1.4), 960, (.31,.79,1), 2.5)
area('Soft front fill', (4,-5,2.8), (0,0,1.2), 270, (.54,.79,1), 4.0)
data = bpy.data.lights.new('Crystal cast', 'POINT')
data.energy, data.color, data.shadow_soft_size = 27, (.18,.82,1), .3
obj = bpy.data.objects.new('Crystal cast', data)
scene.collection.objects.link(obj)
obj.location = (0,-.22,2.04)

camera_data = bpy.data.cameras.new('Diorama camera')
camera = bpy.data.objects.new('Diorama camera', camera_data)
scene.collection.objects.link(camera)
camera.location = (4.1,-8.6,4.9)
aim(camera, (0,0,1.56))
camera_data.type = 'ORTHO'
camera_data.ortho_scale = 5.18
scene.camera = camera
world = bpy.data.worlds.new('Studio ambient')
world.use_nodes = True
world.node_tree.nodes['Background'].inputs[0].default_value = (.085,.135,.17,1)
world.node_tree.nodes['Background'].inputs[1].default_value = .25
scene.world = world
scene.render.engine = 'CYCLES'
scene.cycles.samples = 32
scene.cycles.use_denoising = True
scene.render.resolution_x = 1000
scene.render.resolution_y = 1000
scene.render.resolution_percentage = 100
scene.view_settings.view_transform = 'AgX'
scene.view_settings.look = 'AgX - Medium High Contrast'
scene.use_nodes = True
nodes = scene.node_tree.nodes
nodes.clear()
render = nodes.new('CompositorNodeRLayers')
glow = nodes.new('CompositorNodeGlare')
glow.glare_type = 'FOG_GLOW'
glow.inputs['Threshold'].default_value = 1.15
output = nodes.new('CompositorNodeComposite')
scene.node_tree.links.new(render.outputs['Image'],glow.inputs['Image'])
scene.node_tree.links.new(glow.outputs[0],output.inputs['Image'])
scene.render.filepath = '//shrine.png'
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'art/shrine.blend'))
bpy.ops.render.render(write_still=True)
