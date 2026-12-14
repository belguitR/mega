extends Node3D
## Builds the palace and bridge in world coordinates.

const STONE := 0
const IVORY := 1
const SHADOW := 2
const BRONZE := 3
const TEAL := 4
const PATINA := 5
const WINDOW := 6
const GOLD := 7

var _materials: Array[Material] = []
var _batches: Dictionary = {}
var _prisms: Dictionary = {}
var _box := BoxMesh.new()
var _lancet: ArrayMesh
var _cloth: ShaderMaterial


func build() -> void:
	for color: Color in [
		Color("#c7b58f"), Color("#f0dfb8"), Color("#a29478"),
		Color("#476b65"), Color("#377c74"), Color("#67a69a"),
		Color("#2c4653"), Color("#daab59"),
	]:
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.88
		if _materials.size() <= SHADOW:
			var limestone := ShaderMaterial.new()
			limestone.shader = preload("res://valley/stone.gdshader")
			limestone.set_shader_parameter("tint",color)
			_materials.append(limestone)
		else:
			_materials.append(material)

	_box.size = Vector3.ONE
	_lancet = _lancet_mesh()
	_palace()
	_bridge()
	_flush()


func _batch(mesh: Mesh, surface: int, center: Vector3, size: Vector3) -> void:
	var key := Vector2i(mesh.get_instance_id(), surface)
	if not _batches.has(key):
		_batches[key] = { "mesh": mesh, "transforms": [] }
	_batches[key]["transforms"].append(Transform3D(Basis.from_scale(size), center))


func _flush() -> void:
	for key: Vector2i in _batches:
		var batch: Dictionary = _batches[key]
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = batch["mesh"]
		multi.instance_count = batch["transforms"].size()
		for index: int in multi.instance_count:
			multi.set_instance_transform(index, batch["transforms"][index])
		var node := MultiMeshInstance3D.new()
		node.multimesh = multi
		node.material_override = _materials[key.y]
		add_child(node)
	_batches.clear()


func _block(center: Vector3, size: Vector3, surface: int = STONE) -> void:
	_batch(_box, surface, center, size)


func _round(
	origin: Vector3, radius: float, height: float, upper_ratio: float, surface: int, sides: int = 16
) -> void:
	var key := Vector2(upper_ratio, sides)
	if not _prisms.has(key):
		var mesh := CylinderMesh.new()
		mesh.bottom_radius = 1.0
		mesh.top_radius = upper_ratio
		mesh.height = 1.0
		mesh.radial_segments = sides
		mesh.rings = 0
		_prisms[key] = mesh
	_batch(
		_prisms[key], surface,
		origin + Vector3.UP * height * 0.5,
		Vector3(radius, height, radius)
	)


func _lancet_mesh() -> ArrayMesh:
	var outline := PackedVector2Array([
		Vector2(-0.5, 0), Vector2(0.5, 0), Vector2(0.5, 0.65),
		Vector2(0.35, 0.84), Vector2(0, 1), Vector2(-0.35, 0.84), Vector2(-0.5, 0.65),
	])
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index: int in range(1, outline.size() - 1):
		for point: Vector2 in [outline[0], outline[index + 1], outline[index]]:
			surface.set_normal(Vector3.BACK)
			surface.add_vertex(Vector3(point.x, point.y, 0))
	return surface.commit()


func _opening(front: Vector3, width: float, height: float, barred: bool = true) -> void:
	_batch(_lancet, IVORY, front, Vector3(width + 0.44, height + 0.23, 1))
	_batch(_lancet, WINDOW, front + Vector3(0, 0.08, 0.025), Vector3(width, height, 1))
	_block(
		front + Vector3(0, 0.04, 0.07),
		Vector3(width + 0.67, 0.19, 0.30), IVORY
	)
	if barred:
		_block(
			front + Vector3(0, height * 0.30, 0.075),
			Vector3(0.10, height * 0.52, 0.09), GOLD
		)


func _keep(center: Vector3, width: float, depth: float, height: float, floors: int) -> void:
	var front := center.z + depth * 0.5
	_block(center + Vector3.UP * height * 0.5, Vector3(width, height, depth))
	_block(center + Vector3.UP * 0.6, Vector3(width + 1.1, 1.2, depth + 1.1), SHADOW)
	for floor_index: int in floors:
		var level := center.y + 2.2 + floor_index * (height - 3.0) / floors
		for slot: int in range(-2, 3):
			_opening(Vector3(center.x + width * slot * 0.17, level, front + 0.04), 0.95, 2.4)
		_block(
			Vector3(center.x, level - 0.38, center.z),
			Vector3(width + 0.44, 0.25, depth + 0.44), IVORY
		)
	var roof := center.y + height
	_block(Vector3(center.x, roof - 0.36, center.z), Vector3(width + 0.9, 0.55, depth + 0.9), IVORY)
	_block(Vector3(center.x, roof + 0.20, center.z), Vector3(width + 0.62, 0.60, depth + 0.62), STONE)
	for slot: int in range(ceili(width / 1.65)):
		var x := center.x - width * 0.5 + 0.55 + slot * 1.65
		for side: int in [-1, 1]:
			_block(Vector3(x, roof + 0.74, center.z + side * depth * 0.5), Vector3(0.82, 0.9, 0.72), IVORY)
	for slot: int in range(ceili(depth / 1.65)):
		var z := center.z - depth * 0.5 + 0.55 + slot * 1.65
		for side: int in [-1, 1]:
			_block(Vector3(center.x + side * width * 0.5, roof + 0.74, z), Vector3(0.72, 0.9, 0.82), IVORY)


func _tower(base: Vector3, radius: float, wall: float, spire: float) -> void:
	_round(base - Vector3.UP * 0.35, radius + 0.35, 1.25, 0.95, SHADOW)
	_round(base, radius, wall, 1.0, STONE)
	for level: float in [wall * 0.34, wall * 0.66]:
		_round(base + Vector3.UP * level, radius + 0.09, 0.20, 1.0, IVORY)
		_opening(base + Vector3(0, level + 0.33, radius + 0.015), radius * 0.32, 2.4)
	_round(base + Vector3.UP * (wall - 1.4), radius + 0.04, 0.75, 1.15, SHADOW)
	_round(base + Vector3.UP * (wall - 0.65), radius * 1.19, 0.65, 1.0, IVORY)
	_round(base + Vector3.UP * wall, radius * 1.19, 0.34, 1.0, BRONZE)
	_round(base + Vector3.UP * (wall + 0.34), radius * 1.19, spire * 0.25, 0.68, TEAL)
	_round(base + Vector3.UP * (wall + 0.34 + spire * 0.25), radius * 0.81, spire * 0.74, 0.06, PATINA)
	_round(base + Vector3.UP * (wall + spire + 0.19), radius * 0.15, 0.52, 0.25, GOLD, 8)
	_round(base + Vector3.UP * (wall + spire + 0.67), radius * 0.06, 0.64, 0.0, GOLD, 8)


func _palace() -> void:
	_block(Vector3(0, 10.1, -87), Vector3(37.8, 1.45, 37.2), SHADOW)
	_block(Vector3(0, 10.8, -87), Vector3(37.0, 0.32, 36.5), IVORY)
	_keep(Vector3(0, 11, -89), 24.0, 18.0, 15.9, 3)
	_keep(Vector3(0, 23.4, -93), 14.0, 12.0, 8.8, 2)
	_tower(Vector3(0, 25.7, -94.5), 4.08, 13.8, 14.1)

	for side: int in [-1, 1]:
		# Entry terraces and a series of low posts lead the eye uphill.
		for index in 6:
			var z := -31.0 - 6.0*index
			var y := 5.0 + 5.0*smoothstep(28.0,60.0,-z)
			var marker := Vector3(side*4.25,y-0.18,z)
			_round(marker,0.44,1.3,0.8,STONE,8)
			_round(marker+Vector3.UP*1.3,0.44,0.16,1.0,IVORY,8)
			_round(marker+Vector3.UP*1.46,0.24,0.51,0.0,GOLD,6)
		_block(Vector3(side*12.5,9.42,-63),Vector3(15,1.62,1.0),STONE)
		_block(Vector3(side*12.5,10.26,-63),Vector3(15.25,0.17,1.2),IVORY)
		for index in 4:
			var base := Vector3(side*(6.4+3.75*index),10.32,-63)
			_round(base,0.86,0.72,1.14,IVORY,10)
			_round(base+Vector3.UP*.72,1.03,0.21,1.0,GOLD,10)
			_round(base+Vector3.UP*.93,0.97,3.8,0.02,BRONZE,10)
		_keep(Vector3(side * 13.2, 11.0, -89.5), 9.5, 19.0, 11.8, 2)
		_tower(Vector3(side * 15.9, 11.0, -98.6), 3.7, 18.7, 11.2)
		_tower(Vector3(side * 10.0, 12.0, -84.5), 3.0, 19.7, 8.7)
		_keep(Vector3(side * 10.1, 11.0, -70.4), 13.7, 5.2, 6.2, 1)
		_tower(Vector3(side * 16.7, 11.0, -71.5), 3.25, 14.0, 8.4)
		_tower(Vector3(side * 4.45, 10.95, -69.2), 2.4, 12.5, 7.0)
		_banner(Vector3(side * 7.4, 16.3, -67.7), 1.60, 4.35)
		_banner(Vector3(side * 4.65, 24.3, -79.87), 1.35, 5.35)

	_block(Vector3(0, 15.45, -69.4), Vector3(6.6, 8.9, 5.3))
	_block(Vector3(0, 19.8, -69.4), Vector3(7.7, 0.48, 5.8), IVORY)
	for slot: int in range(-2, 3):
		_block(Vector3(slot * 1.38, 20.25, -66.65), Vector3(0.85, 0.8, 0.75), IVORY)
	_opening(Vector3(0, 10.86, -66.71), 4.36, 7.5, false)
	for slot: int in range(-3, 4):
		_block(Vector3(slot * 0.53, 12.52, -66.61), Vector3(0.083, 3.25, 0.08), BRONZE)
	_block(Vector3(0, 13.77, -66.59), Vector3(3.43, 0.14, 0.1), BRONZE)
	for step: int in 3:
		_block(Vector3(0, 10.18 + step * 0.2, -64.84 - step * 0.5), Vector3(5.5, 0.43, 1.65), STONE)


func _banner(top: Vector3, width: float, length: float) -> void:
	if _cloth == null:
		var shader := Shader.new()
		shader.code = """
shader_type spatial;
render_mode cull_disabled;
void vertex() {
	VERTEX.z += UV.y * (0.25 * sin(VERTEX.x * 5.0 + UV.y * 5.0 - TIME * 1.8) + 0.27);
}
void fragment() {
	if (UV.y > 0.82 + abs(UV.x - 0.5) * 0.36) discard;
	vec3 red = vec3(0.34, 0.046, 0.077);
	vec3 gold = vec3(0.75, 0.44, 0.14);
	vec2 emblem = abs(UV - vec2(0.5, 0.38));
	bool trim = UV.x < 0.065 || UV.x > 0.935 || UV.y < 0.028;
	bool crest = emblem.x + emblem.y * 2.4 < 0.23 && emblem.x + emblem.y * 2.4 > 0.15;
	ALBEDO = trim || crest ? gold : red;
	ROUGHNESS = 0.91;
}
"""
		_cloth = ShaderMaterial.new()
		_cloth.shader = shader
	var fabric := PlaneMesh.new()
	fabric.orientation = PlaneMesh.FACE_Z
	fabric.size = Vector2(width, length)
	fabric.subdivide_width = 8
	fabric.subdivide_depth = 16
	fabric.material = _cloth
	var node := MeshInstance3D.new()
	node.mesh = fabric
	node.position = top + Vector3(0, -length * 0.5, 0.12)
	add_child(node)
	_block(top, Vector3(width + 0.40, 0.13, 0.20), BRONZE)
	for side: int in [-1, 1]:
		_block(top + Vector3(side * (width * 0.5 + 0.16), 0, 0), Vector3(0.21, 0.23, 0.27), GOLD)


func _bridge() -> void:
	_block(Vector3(0, 4.37, 0), Vector3(9.1, 0.94, 54.0), STONE)
	_block(Vector3(0, 4.85, 0), Vector3(9.4, 0.24, 54.0), SHADOW)
	for row in 54:
		for col in 6:
			var finish := IVORY if (col == 0 or col == 5) else STONE
			_block(Vector3(col * 1.4 - 3.5, 4.974, row - 26.5), Vector3(1.37, 0.052, 0.976), finish)
	for edge in [-1, 1]:
		for pier in [-25.5, -8.5, 8.5, 25.5]:
			var post := Vector3(edge*4.48,6.0,pier)
			_round(post,0.39,1.3,0.69,IVORY,8)
			_round(post + Vector3.UP*1.3,0.42,0.2,1.0,GOLD,8)
			_round(post + Vector3.UP*1.5,0.42,0.95,0.0,TEAL,8)
	for z: float in [-25.55, -8.55, 8.55, 25.55]:
		_block(Vector3(0, 0.54, z), Vector3(8.7, 7.1, 3.82))
		_block(Vector3(0, -0.75, z), Vector3(9.4, 2.52, 4.7), SHADOW)
		_block(Vector3(0, 1.13, z), Vector3(9.7, 0.28, 4.02), IVORY)

	var masonry := SurfaceTool.new()
	var voussoirs := SurfaceTool.new()
	masonry.begin(Mesh.PRIMITIVE_TRIANGLES)
	voussoirs.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z: float in [-17.0, 0.0, 17.0]:
		_arch(z, masonry, voussoirs)
	_place_mesh(masonry, STONE)
	_place_mesh(voussoirs, IVORY)

	for side: int in [-1, 1]:
		var x := side * 4.49
		_block(Vector3(x, 5.43, 0), Vector3(0.43, 0.89, 54.0))
		_block(Vector3(x, 5.91, 0), Vector3(0.61, 0.17, 54.0), IVORY)
		for index: int in range(-8, 9):
			var z := index * 3.23
			_block(Vector3(x, 5.62, z), Vector3(0.63, 1.27, 0.67))
			_block(Vector3(x, 6.26, z), Vector3(0.83, 0.19, 0.87), IVORY)


func _arch(z: float, masonry: SurfaceTool, voussoirs: SurfaceTool) -> void:
	const PIECES := 19
	const SPRING := -1.05
	const HORIZONTAL := 6.77
	const VERTICAL := 4.61
	for index: int in PIECES:
		var a := PI * index / PIECES
		var b := PI * (index + 1) / PIECES
		var inner_a := Vector2(SPRING + VERTICAL * sin(a), z + HORIZONTAL * cos(a))
		var inner_b := Vector2(SPRING + VERTICAL * sin(b), z + HORIZONTAL * cos(b))
		var outer_a := Vector2(SPRING + (VERTICAL + 0.82) * sin(a), z + (HORIZONTAL + 0.79) * cos(a))
		var outer_b := Vector2(SPRING + (VERTICAL + 0.82) * sin(b), z + (HORIZONTAL + 0.79) * cos(b))
		_fascia(masonry, 4.33, [inner_a, inner_b, Vector2(4.44, inner_b.y), Vector2(4.44, inner_a.y)])
		var wedge := masonry if index % 4 == 0 else voussoirs
		_fascia(wedge, 4.52, [
			inner_a.lerp(inner_b, 0.016), inner_b.lerp(inner_a, 0.016),
			outer_b.lerp(outer_a, 0.016), outer_a.lerp(outer_b, 0.016),
		])
		_quad(masonry, [
			Vector3(-4.52, inner_a.x, inner_a.y), Vector3(4.52, inner_a.x, inner_a.y),
			Vector3(4.52, inner_b.x, inner_b.y), Vector3(-4.52, inner_b.x, inner_b.y),
		])


func _fascia(surface: SurfaceTool, x: float, points: Array[Vector2]) -> void:
	for side: int in [-1, 1]:
		var vertices: Array[Vector3] = []
		for point: Vector2 in points:
			vertices.append(Vector3(side * x, point.x, point.y))
		if side == 1:
			vertices.reverse()
		_quad(surface, vertices)


func _quad(surface: SurfaceTool, vertices: Array[Vector3]) -> void:
	for index: int in [0, 1, 2, 0, 2, 3]:
		surface.add_vertex(vertices[index])


func _place_mesh(surface: SurfaceTool, material: int) -> void:
	surface.generate_normals()
	var node := MeshInstance3D.new()
	node.mesh = surface.commit()
	node.material_override = _materials[material]
	add_child(node)
