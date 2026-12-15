"""Build the playable skin from the shared caster wardrobe. Blender 4.5."""
from pathlib import Path
from math import sin, cos, pi
import bpy
from mathutils import Vector

root = Path(__file__).resolve().parents[1]
bpy.ops.wm.open_mainfile(filepath=str(root/'art/caster.blend'))
objects = bpy.data.objects
for name in ['Portrait','Locks','Crook']:
    bpy.data.objects.remove(objects[name],do_unlink=True)

def mat(name):
    return bpy.data.materials[name]

def skin_piece(name, verts, faces, finish):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts,[],faces)
    mesh.materials.append(mat(finish))
    for poly in mesh.polygons:
        poly.use_smooth = True
    obj = bpy.data.objects.new(name,mesh)
    bpy.context.collection.objects.link(obj)
    return obj

def loft(name, x, rings, finish):
    # Elliptical sections follow the calf, ankle, instep and toe box.
    verts, faces = [], []
    sides = 28
    for j,(z,y,w,d) in enumerate(rings):
        for i in range(sides):
            a = i*2*pi/sides
            verts.append((x+w*cos(a), y+d*sin(a), z))
            if j:
                k = j*sides+i
                n = j*sides+(i+1)%sides
                faces.append((k-sides,n-sides,n,k))
    faces.extend([tuple(reversed(range(sides))),tuple(range(len(verts)-sides,len(verts)))])
    return skin_piece(name,verts,faces,finish)

def band(name,x,z,w,d,h,finish):
    loft(name,x,[(z+t*h,0,w*r,d*r) for t,r in [(0,.96),(.2,1),(.8,1),(1,.96)]],finish)

rig = bpy.data.armatures.new('Wayfarer')
arm = bpy.data.objects.new('Wayfarer',rig)
bpy.context.collection.objects.link(arm)
bpy.context.view_layer.objects.active = arm
arm.select_set(True)
bpy.ops.object.mode_set(mode='EDIT')

def bone(name,head,tail,parent=None):
    item = rig.edit_bones.new(name)
    item.head, item.tail = head, tail
    if parent:
        item.parent = rig.edit_bones[parent]

bone('Pelvis',(0,0,.81),(0,0,.98))
bone('Spine',(0,0,.98),(0,0,1.15),'Pelvis')
bone('Chest',(0,0,1.15),(0,0,1.39),'Spine')
bone('Mantle',(0,-.09,1.25),(0,-.15,.84),'Chest')
bone('Hem',(0,-.15,.84),(0,-.21,.46),'Mantle')
bone('Trail',(0,-.21,.46),(0,-.26,.19),'Hem')
for side,s in [('L',-1),('R',1)]:
    x = s*.09
    bone('Thigh'+side,(x,0,.81),(x,0,.44),'Pelvis')
    bone('Shin'+side,(x,0,.44),(x,0,.08),'Thigh'+side)
    bone('Foot'+side,(x,0,.08),(x,.16,.08),'Shin'+side)
    x = s*.177
    bone('Arm'+side,(x,0,1.235),(x,0,1.015),'Chest')
    bone('Elbow'+side,(x,0,1.015),(x,0,.795),'Arm'+side)
    bone('Hand'+side,(x,0,.795),(x,0,.705),'Elbow'+side)
bpy.ops.object.mode_set(mode='OBJECT')

for side,s in [('L',-1),('R',1)]:
    x = s*.09
    loft('Leg'+side,x,[(.3,0,.049,.05),(.39,0,.055,.057),(.428,.006,.064,.067),
        (.45,.006,.065,.067),(.49,0,.059,.067),(.55,0,.071,.074),
        (.66,-.006,.082,.091),(.77,-.008,.092,.10),(.864,0,.086,.092)],'Midnight silk')
    loft('Shin'+side,x,[(.055,0,.05,.058),(.11,0,.054,.062),(.15,0,.048,.052),
        (.21,-.007,.054,.061),(.27,-.012,.063,.071),(.344,0,.062,.07),(.385,0,.067,.073)],'Cordovan')
    for z,w,d in [(.123,.057,.065),(.175,.056,.067),(.316,.068,.078),(.363,.072,.077)]:
        band('Shin'+side,x,z,w,d,.019,'Aubergine folds')
        band('Shin'+side,x,z+.013,w+.001,d+.001,.005,'Old gold')
    loft('Foot'+side,x,[(.012,.048,.063,.121),(.04,.048,.064,.122),(.062,.052,.061,.116),
        (.086,.031,.058,.087),(.112,.006,.052,.062),(.145,0,.048,.052)],'Cordovan')
    loft('Foot'+side,x,[(0,.045,.063,.121),(.012,.045,.066,.124),(.025,.045,.065,.123)],'Midnight silk')
    for src,dst,h in [('Sleeve','Arm',1.235),('Bracer','Elbow',1.015)]:
        obj = objects[src].copy()
        obj.name = dst+side
        obj.data = obj.data.copy()
        bpy.context.collection.objects.link(obj)
        obj.location = (s*.177,0,h)
    if side=='L':
        loft('HandL',-.177,[(-.118+.795,0,.008,.016),(.706,0,.019,.04),
            (.754,0,.025,.044),(.799,0,.029,.031),(.825,0,.025,.027)],'Cordovan')
        for i in range(4):
            y = -.026+i*.017
            loft('HandL',-.177,[(.647+abs(i-1)*.008,y,.006,.007),(.68,y,.01,.009),(.72,y,.01,.01)],'Cordovan')

# Layered shoulder lames and narrow gilt edges move with the lifting arm.
for j in range(3):
    z = 1.146+j*.046
    r = .09-j*.005
    loft('ArmR',.193,[(z,0,r,.106),(z+.013,0,r+.004,.11),
         (z+.064,0,r-.021,.087),(z+.079,0,.026,.057)],'Aubergine folds')
    band('ArmR',.193,z+.004,r+.006,.111,.008,'Old gold')

# The travel purse hangs on the left hip.
loft('Pelvis',-.155,[(.764,.03,.042,.063),(.78,.03,.06,.076),
    (.858,.03,.063,.078),(.91,.03,.044,.059)],'Cordovan')
loft('Pelvis',-.155,[(.848,.03,.067,.08),(.884,.03,.061,.084),
    (.926,.03,.052,.075)],'Aubergine folds')
loft('Pelvis',-.219,[(.84,.03,.007,.012),(.85,.03,.012,.014),
    (.866,.03,.007,.012)],'Old gold')

# Hem streamers share the cloak weights and continue the gold border.
for side in [-1,1]:
    for offset,width,finish in [(0,.061,'Aubergine folds'),(.023,.003,'Old gold'),(-.023,.003,'Old gold')]:
        verts, faces = [], []
        for j in range(32):
            t = j/31
            for edge in [-1,1]:
                verts.append((side*(.157+.206*t+.024*sin(t*7)+offset+edge*width*.5),
                    -.109-.151*t-.028*sin(8*t)-(.004 if offset else 0),
                    1.203-.977*t+.034*edge*t**6))
            if j:
                faces.append((2*j-2,2*j-1,2*j+1,2*j))
        skin_piece('Ribbon',verts,faces,finish)

for src in ['Sleeve','Bracer']:
    bpy.data.objects.remove(objects[src],do_unlink=True)

def fade(x):
    t = min(1,max(0,x))
    return t*t*(3-2*t)

def blend(a,b,t):
    return [(a,1-t),(b,t)]

def influences(name, p):
    z = p.z
    if name == 'Visage':
        if z < .9:
            return blend('Pelvis','ThighL' if p.x<0 else 'ThighR',.67*fade((.86-z)/.20))
        if z < 1.06:
            return blend('Pelvis','Spine',fade((z-.9)/.16))
        return blend('Spine','Chest',fade((z-1.06)/.15))
    if name == 'Train' or name.startswith('Ribbon'):
        if z>.98:
            return blend('Chest','Mantle',fade((1.26-z)/.26))
        if z>.62:
            return blend('Mantle','Hem',fade((.98-z)/.36))
        return blend('Hem','Trail',fade((.62-z)/.32))
    if name.startswith('Leg'):
        return blend('Shin'+name[-1],'Thigh'+name[-1],fade((z-.39)/.10))
    return [(name.split('.')[0],1)]

bpy.ops.object.select_all(action='DESELECT')
pieces = [o for o in bpy.context.scene.objects if o.type=='MESH']
for obj in pieces:
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    obj.select_set(False)
    groups = {}
    for vertex in obj.data.vertices:
        p = vertex.co
        if obj.name=='Visage' and p.z<.91:
            # Short riding tunic leaves the knees free during high steps.
            p.z = .91-(.91-p.z)*.51
        for key,w in influences(obj.name,p):
            if w<=0:
                continue
            assert key in rig.bones,key
            if key not in groups:
                groups[key] = obj.vertex_groups.new(name=key)
            groups[key].add([vertex.index],w,'REPLACE')
for obj in pieces:
    obj.select_set(True)
bpy.context.view_layer.objects.active = objects['Visage']
bpy.ops.object.join()
body = bpy.context.object
body.name = 'TravelCoat'
body.parent = arm
body.modifiers.new('Skin','ARMATURE').object = arm
arm.show_in_front = True
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(root/'art/wayfarer.blend'))
bpy.ops.export_scene.gltf(filepath=str(root/'game/assets/wayfarer.glb'),export_yup=True,export_animations=False)

# Keep the same joint layout for townspeople but spend fewer vertices on distant embroidery.
reduction = body.modifiers.new('Town LOD','DECIMATE')
reduction.ratio = .18
bpy.ops.object.modifier_apply(modifier=reduction.name)
bpy.ops.export_scene.gltf(filepath=str(root/'game/assets/townsfolk.glb'),export_yup=True,export_animations=False)
