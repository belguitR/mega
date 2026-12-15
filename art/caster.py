"""Blender 4.5. Run from repo root with blender -b --factory-startup -P art/caster.py."""
from math import sin, cos, pi, exp
from pathlib import Path
import bpy
from mathutils import Vector

bpy.ops.wm.read_factory_settings(use_empty=True)
root = Path(__file__).resolve().parents[1]
parts = {}


def material(name, hexcode, metal=0, rough=.54):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = [float(int(hexcode[i:i+2],16)/255)**2.2 for i in (0,2,4)] + [1]
    mat.metallic, mat.roughness = metal, rough
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get('Principled BSDF')
    for key, value in [('Base Color',mat.diffuse_color),('Metallic',metal),('Roughness',rough)]:
        shader.inputs[key].default_value = value
    return mat


skin = material('Warm skin','bf8262')
lip = material('Rose','955142')
hair = [material('Chestnut',c,0,.72) for c in ('48251c','55291c','693320','894731')]
silk = material('Midnight silk','2b2834',.03,.82)
velvet = material('Aubergine folds','32293b',.02,.88)
gold = material('Old gold','dcad65',.68,.31)
leather = material('Cordovan','442931',.1,.47)
ivory = material('Ivory','dac0a2')
ink = material('Kohl','1c1219')
gem = material('Amethyst','ab72db',.35,.2)


def mesh(group, verts, faces, mat):
    data = bpy.data.meshes.new(group)
    data.from_pydata(verts, [], faces)
    obj = bpy.data.objects.new(group,data)
    bpy.context.collection.objects.link(obj)
    data.materials.append(mat)
    for poly in data.polygons:
        poly.use_smooth = True
    parts.setdefault(group,[]).append(obj)
    return obj


def sheet(group, fn, rows, cols, mat):
    verts = [fn(i/rows,j/cols) for i in range(rows+1) for j in range(cols+1)]
    faces = [(n,n+1,n+cols+2,n+cols+1) for i in range(rows)
             for j in range(cols) for n in [i*(cols+1)+j]]
    return mesh(group,verts,faces,mat)


def cord(group, path, width, mat, steps=24, sides=7):
    def point(t,u):
        axis = (Vector(path(min(1,t+.0001)))-Vector(path(max(0,t-.0001)))).normalized()
        a = axis.orthogonal().normalized()
        b = axis.cross(a)
        return Vector(path(t)) + (cos(2*pi*u)*a+sin(2*pi*u)*b)*width(t)
    sheet(group,point,steps,sides,mat)


def bead(group,x,y,z,w,d,h,mat):
    def surface(t,u):
        return (x+w*sin(t*pi)*cos(u*2*pi),y+d*sin(t*pi)*sin(u*2*pi),z-h*cos(t*pi))
    sheet(group,surface,12,20,mat)


# MakeHuman CC0 facial topology. Only head and neck are included in the source crop.
import json
points, faces, coords = json.loads((root/'art/face.json').read_text())
head = mesh('Portrait',[(-x*.102,(z-.57)*.102,.766+y*.102) for x,y,z in points],faces,skin)
uv = head.data.uv_layers.new()
for loop,(u,v) in zip(uv.data,coords):
    loop.uv = ((u-.7)/.3,(v-.2)/.6) if u>.7 and .2<v<.8 else (.5,.41)

# Face crops from Toigo's Freckles and Mindfront's Aksel. The same UVs drive pigment and surface relief.
nodes = skin.node_tree.nodes
links = skin.node_tree.links
shader = nodes.get('Principled BSDF')
for kind in ['diffuse','NRM']:
    image = nodes.new('ShaderNodeTexImage')
    image.image = bpy.data.images.load(str(root/('art/face_'+kind+'.png')))
    if kind == 'NRM':
        image.image.colorspace_settings.name = 'Non-Color'
        normal = nodes.new('ShaderNodeNormalMap')
        normal.inputs['Strength'].default_value = .58
        links.new(image.outputs['Color'],normal.inputs['Color'])
        links.new(normal.outputs['Normal'],shader.inputs['Normal'])
    else:
        links.new(image.outputs['Color'],shader.inputs['Base Color'])
    image.image.pack()

for s in (-1,1):
    x = s*.032
    bead('Portrait',x,.073,1.509,.013,.013,.012,ivory)
    bead('Portrait',x,.085,1.509,.0066,.003,.0066,hair[0])
    bead('Portrait',x,.087,1.509,.0036,.002,.0044,ink)
    bead('Portrait',x+.0018,.089,1.511,.001,.0006,.001,ivory)
    cord('Portrait',lambda t:(s*(.019+.026*t),.079+.007*sin(pi*t)-.003*t,
         1.508+.0047*sin(pi*t)+.002*t),lambda t:.0002+.0011*sin(t*pi),ink)
    cord('Portrait',lambda t:(s*(.019+.026*t),.079+.006*sin(pi*t)-.003*t,
         1.508-.004*sin(pi*t)+.002*t),lambda t:.0002+.0009*sin(t*pi),lip)
    cord('Portrait',lambda t:(s*(.011+.048*t),.096-.022*t**1.5,1.523+.006*sin(t*pi)+.002*t),
         lambda t:.0004+.0027*sin(pi*t)**.65,hair[0])
    bead('Portrait',s*.082,.011,1.474,.004,.004,.009,gold)
    bead('Portrait',s*.082,.011,1.458,.004,.004,.011,gem)

# Crown arcs over the forehead, then separates into tapering spiral locks.
def cap(t,u):
    a = 2*pi*u
    v = t*(1.97-.84*cos(a))
    return (.086*sin(v)*sin(a),.111*sin(v)*cos(a),1.518+.124*cos(v))
sheet('Portrait',cap,32,64,hair[0])
for i in range(52):
    angle = (i+.5)*2*pi/52
    def strand(t):
        a = angle+.12*sin(3*t+angle)
        p = cap(t,a/(2*pi))
        return (p[0]*1.035,p[1]*1.04,p[2]+.003)
    cord('Portrait',strand,lambda t:.0007+.008*sin(pi*t)**.5,hair[i%3],18)
for i in range(45):
    a = (i-22)/22
    length = .49+.055*cos(i*4.2)-.075*abs(a)
    def lock(t):
        return (a*(.052+.058*sin(t*pi*.83))+.013*sin(9*t+i*.82)*t,
                -.053-.15*t+.05*a*a-.025*sin(pi*t)+.014*cos(i*5+8*t)*t,
                1.53-length*t)
    cord('Locks',lock,lambda t:.0003+(.016+.006*cos(i*3))*(1-t**2.5),hair[i%3],28,10)
    cord('Locks',lambda t:Vector(lock(t))+Vector((0,-.016*(1-t**2.5),.002)),
         lambda t:.0014*sin(t*pi),hair[3],28,5)
for s in (-1,1):
    for i in range(4):
        cord('Portrait',lambda t:(s*(.008+.072*(1-exp(-6*t))+.007*sin(t*9+i)),
            .077-.010*i+.014*sin(8*t+i*.35),1.614-(.30+.022*i)*t),
            lambda t:.013*(1-t**2)+.0001,hair[i%3])

# Fluted coat and gathered collar.
def garment(profile,mat):
    def surface(t,u):
        a = 2*pi*u
        k = min(int(t*(len(profile)-1)),len(profile)-2)
        z,w,d = Vector(profile[k]).lerp(Vector(profile[k+1]),t*(len(profile)-1)-k)
        pleat = 1+.036*sin(17*a+z*3)+.017*cos(27*a-z*5)
        return (w*sin(a)*pleat,d*cos(a)*pleat,z)
    sheet('Visage',surface,len(profile)*3,96,mat)

garment([(.39,.228,.17),(.65,.193,.144),(.91,.142,.112),(1.02,.124,.095),
         (1.18,.175,.112),(1.25,.182,.097),(1.31,.062,.064)],silk)
garment([(.929,.149,.12),(.985,.142,.111),(1.006,.14,.108)],leather)
for z in [.93,.992]:
    garment([(z,.151,.12),(z+.006,.151,.12)],gold)
# A bias-cut hood. The rim dips over the brow and opens around the cheekbones.
def hood(t,u):
    a = (u-.5)*pi*1.35
    r = (1-t**5)**.5
    fold = .005*cos(11*a+3*t)+.002*cos(21*a-2*t)
    x = (.132+fold)*sin(a)*r
    y = .145-.37*t-.097*(abs(a)/2.13)**1.8+.014*cos(4*a)*(1-t)
    z = 1.462+(.204+fold)*cos(a)*r-.024*t-.042*exp(-a*a*22)*(1-t)
    return (x,y,z)

sheet('Portrait',hood,42,96,silk)
for offset, w, mat in [(0,.006,leather),(.025,.002,gold),(.049,.0013,gold)]:
    cord('Portrait',lambda u:hood(offset,u),lambda t:w,mat,96)
for j in range(34):
    cord('Portrait',lambda t:hood(.035+.011*sin(2*pi*t),(j+t)/34),
         lambda t:.0008,gold,9,4)

def scarf(t,u):
    a = 2*pi*u
    r = .11+.153*t+.009*sin(18*a+5*t)*t
    sag = .038*sin(a+.7)*sin(pi*t)+.016*sin(3*a+5*t)
    return (r*sin(a),(.105+.061*t)*cos(a)+.008*sin(12*a+t),
            1.383-.204*t+sag+.012*sin(25*t+4*sin(a)))
sheet('Visage',scarf,54,112,velvet)
for t in [.92,.965,.998]:
    cord('Visage',lambda u:scarf(t,u),lambda u:.002,gold,112)
for s in [-1,1]:
    bead('Visage',s*.168,.122,1.243,.032,.014,.032,gold)
    bead('Visage',s*.168,.134,1.243,.022,.009,.022,leather)
    bead('Visage',s*.168,.141,1.243,.012,.008,.015,gem)
for i in range(2):
    cord('Visage',lambda t:(.336*(t-.5),.136+.041*sin(t*pi),
         1.245-(.077+i*.038)*sin(pi*t)),lambda t:.002,gold,48)

# Embroidered back mantle in its own local space for wind animation.
def cape(t,u):
    a = u*2-1
    fold = .022*sin(18*a+2*t)+.011*sin(31*a-3*t)
    return (a*(.206+.15*t),-.092-.173*t+.085*a*a+fold*(.4+t),
            1.252-t*(1.035-.18*a*a+.02*sin(a*12)))
sheet('Train',cape,48,96,silk)
for offset, thickness, mat in [(.965,.024,velvet),(.955,.004,gold),(.99,.004,gold)]:
    sheet('Train',lambda t,u:Vector(cape(offset+thickness*t,u))+Vector((0,-.003,0)),3,96,mat)
for s in (-1,1):
    for j in range(3):
        cord('Train',lambda t:Vector(cape(t,.5+s*(.488-j*.014)))+Vector((0,-.003,0)),
             lambda t:.002 if j!=1 else .005,gold if j!=1 else velvet,60)
    for j in range(4):
        cord('Train',lambda t:Vector(cape(.23+.35*t,.5+s*(.14-j*.031)*sin(pi*t)**2))
             +Vector((0,-.005,0)),lambda t:.002,gold,42)
    cord('Train',lambda t:Vector(cape(.30+.43*t,.5+s*.22*sin(t*pi)*(.8-t)))
         +Vector((0,-.006,0)),lambda t:.003,gold,44)
for j in range(5):
    x,y,z = cape(.58+j*.035,.5)
    bead('Train',x,y-.005,z,.006,.005,.012,gold)

# Sculpted sleeves in joint space, with separate leather scales and cuff bindings.
for group in ['Sleeve','Bracer']:
    def sleeve(t,u):
        a = 2*pi*u
        if group == 'Sleeve':
            r = .059+.021*sin(pi*t)+.007*sin(t*24+2*sin(a*3))-.023*t**3
        else:
            r = .056-.017*t+.003*cos(8*a+3*t)
        return (r*sin(a),.93*r*cos(a),.016-.255*t)
    sheet(group,sleeve,40,48,silk if group=='Sleeve' else leather)
    for t in [.12,.16,.81,.9]:
        cord(group,lambda u:sleeve(t,u),lambda u:.0024,gold,48)
    if group=='Bracer':
        for i in range(8):
            cord(group,lambda t:sleeve(.16+.65*t,(i+.29*sin(t*pi))/8),
                 lambda t:.0015,gold,18)
    bead(group,0,0,-.213,.045,.045,.033,silk)

# Twisted dark wood inlaid with a fine brass helix.
for i in range(5):
    def vine(t):
        a = t*12+2*pi*i/5
        r = .012+.011*t**5+.05*t**19
        return (r*cos(a),r*sin(a),-.77+1.545*t)
    cord('Crook',vine,lambda t:.008+.004*t**4,leather,84)
    cord('Crook',lambda t:Vector(vine(t))+Vector((.008*cos(t*12+2*pi*i/5),
        .008*sin(t*12+2*pi*i/5),0)),lambda t:.0014,gold,84)
    cord('Crook',lambda t:((.074+.014*sin(pi*t))*cos(12+2*pi*i/5+t),
         (.074+.014*sin(pi*t))*sin(12+2*pi*i/5+t),.775+.174*t),
         lambda t:.009*(1-t)+.0006,gold,36)

for name, objects in parts.items():
    bpy.ops.object.select_all(action='DESELECT')
    for obj in objects:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]
    bpy.ops.object.join()
    obj = bpy.context.object
    obj.name = name
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.mesh.normals_make_consistent(inside=False)
    bpy.ops.object.mode_set(mode='OBJECT')
    if name != 'Visage':
        bpy.context.scene.cursor.location = (0,0,{'Train':1.25,'Locks':1.51,'Portrait':1.39}.get(name,0))
        bpy.ops.object.origin_set(type='ORIGIN_CURSOR')
    if name == 'Portrait':
        obj.shape_key_add(name='Basis')
        blink = obj.shape_key_add(name='Blink')
        for vertex in blink.data:
            x,y,z = vertex.co
            gap = z-.119
            if y < .063 or y > .109 or abs(gap) > .016:
                continue
            weight = max(0,min(1,(.020-abs(abs(x)-.032))/.009))
            weight *= min(1,(.016-abs(gap))/.009)
            vertex.co.z -= gap*.985*weight
            vertex.co.y += weight*(.001 if gap>0 else 0)
    for m in obj.data.materials:
        m.use_backface_culling = False

bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(root/'art/caster.blend'))
bpy.ops.export_scene.gltf(filepath=str(root/'game/assets/caster.glb'),export_yup=True,export_animations=False)
