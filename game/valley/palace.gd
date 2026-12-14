extends "res://valley/masonry.gd"


var _lancet := _lancet_mesh()
var _prism := PrismMesh.new()
var _topiary := SphereMesh.new()
var _cloth: ShaderMaterial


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


func _approach() -> void:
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
			_round(base + Vector3.UP*.93,0.16,1.3,0.7,BRONZE,8)
			for tier in 3:
				var spread := 2.45 - tier * 0.49
				_batch(_topiary, HEDGE, base + Vector3.UP*(1.85+tier*.82), Vector3(spread,1.75,spread))


func _uses_slate() -> bool:
	return true


func _compose() -> void:
	_prism.size = Vector3.ONE
	_topiary.rings = 6
	_topiary.radial_segments = 12
	_approach()
	_block(Vector3(0, 9.9, -87), Vector3(40, 1.8, 38), SHADOW)
	_block(Vector3(0, 10.85, -87), Vector3(40.4, 0.3, 38.4), IVORY)
	_hall(Vector3(0, 11, -90), 26, 17, 4, 9)
	_hall(Vector3(-2, 26, -94), 15, 11, 2, 5)
	_lantern(Vector3(-2, 35, -95))
	_tower(Vector3(-15, 11, -98), 3.8, 25, 13)
	_tower(Vector3(14, 11, -97), 4, 20, 10)
	_tower(Vector3(9, 11, -86), 3.2, 24, 10)
	_tower(Vector3(-10, 11, -82), 2.8, 19, 9)
	for side: int in [-1, 1]:
		_hall(Vector3(side * 14, 11, -86), 8, 20, 2, 3)
		_gallery(Vector3(side * 10, 11, -68))
		_tower(Vector3(side * 17, 11, -72), 3.35, 13, 9)
		_tower(Vector3(side * 4.65, 10.7, -69.2), 2.15, 12, 7)
		_banner(Vector3(side * 4.65, 20, -66.92), 1.65, 5.9)
		_banner(Vector3(side * 5.78, 27.1, -81.2), 1.85, 6.4)
	_gate()


func _window(p: Vector3, w: float, h: float, glazed: bool = true) -> void:
	_batch(_lancet, IVORY, p, Vector3(w + 0.42, h + 0.25, 1))
	_batch(_lancet, SHADOW, p + Vector3.BACK * 0.02, Vector3(w + 0.16, h + 0.12, 1))
	_batch(_lancet, GLASS if glazed else WINDOW, p + Vector3.BACK * 0.04, Vector3(w, h, 1))
	if glazed:
		_block(p, Vector3(w + 0.68, 0.17, 0.47), IVORY)
		_block(p + Vector3(0, h * 0.44, 0.08), Vector3(0.08, h * 0.88, 0.09), GOLD)
		_block(p + Vector3(0, h * 0.6, 0.08), Vector3(w, 0.08, 0.09), GOLD)


func _column(p: Vector3, h: float, r: float) -> void:
	_round(p, r * 1.36, 0.38, 0.93, STONE, 8)
	_round(p + Vector3.UP * 0.38, r, h - 0.78, 0.83, IVORY, 8)
	_round(p + Vector3.UP * (h - 0.4), r, 0.4, 1.45, IVORY, 8)


func _gallery(p: Vector3) -> void:
	_block(p + Vector3(0, 3.1, -3), Vector3(10, 6.2, 6))
	_block(p + Vector3(0, 0.42, -2.7), Vector3(10, 0.84, 6.9), SHADOW)
	for bay in 4:
		_window(p + Vector3((bay - 1.5) * 2.5, 0.85, 0.03), 2.12, 4.8, false)
	for post in 5:
		_column(p + Vector3((post - 2) * 2.5, 0.84, 0.42), 4.02, 0.31)
	_block(p + Vector3(0, 6, -2.7), Vector3(10, 0.43, 7.1), IVORY)
	for step in 19:
		_block(p + Vector3((step - 9) * 0.52, 6.72, 0.47), Vector3(0.2, 1.1, 0.26), STONE)
	_block(p + Vector3(0, 7.3, 0.47), Vector3(10, 0.2, 0.55), IVORY)


func _gate() -> void:
	for step in 5:
		_block(Vector3(0, 10.0 + step * 0.2, -64 - step * 0.5), Vector3(6, 0.4, 1.6))
	_block(Vector3(0, 15.8, -69), Vector3(6.6, 9.6, 5.8))
	var entry := Vector3(0, 10.99, -66.06)
	_batch(_lancet, IVORY, entry, Vector3(6.4, 9, 1))
	_batch(_lancet, GOLD, entry + Vector3.BACK * 0.04, Vector3(5.6, 8.44, 1))
	_window(entry + Vector3.BACK * 0.1, 4.74, 7.8, false)
	for side: int in [-1, 1]:
		_column(entry + Vector3(side * 2.81, 0, 0.4), 5.9, 0.35)
	for slot in range(-4, 5):
		var h := 7.27 - absf(slot) * 0.47
		_block(entry + Vector3(slot * 0.51, h/2, 0.2), Vector3(0.1, h, 0.12), BRONZE)
	for y in [1.1, 4.7]:
		_block(entry + Vector3(0, y, 0.22), Vector3(4.69, 0.14, 0.1), GOLD)
	_block(Vector3(0, 20.6, -69), Vector3(7, 0.48, 6.6), IVORY)
	_gable(Vector3(0, 20.8, -69), Vector3(7.5, 4.7, 7.1), TEAL)
	_gable(Vector3(0, 20.8, -65.48), Vector3(7, 4.5, 0.43), IVORY)
	_window(Vector3(0, 21, -65.23), 1.32, 2.48)
	_finial(Vector3(0, 25.3, -65.5), 1.6)


func _gable(base: Vector3, size: Vector3, finish: int) -> void:
	_batch(_prism, finish, base + Vector3.UP * size.y * 0.5, size)


func _hall(p: Vector3, w: float, d: float, storeys: int, bays: int) -> void:
	var h := storeys * 4.4
	_block(p + Vector3.UP * h * 0.5, Vector3(w, h, d))
	for level in storeys:
		var course := p + Vector3.UP * level * 4.4
		_block(course, Vector3(w + 0.56, 0.35, d + 0.56), IVORY)
		for face in 4:
			var width := w if face % 2 == 0 else d
			var depth := d if face % 2 == 0 else w
			var count := bays if face % 2 == 0 else roundi(d / 3)
			_frame = Transform3D(Basis(Vector3.UP, face * PI / 2), course)
			for bay in count:
				var x := width * ((bay + 0.5) / count - 0.5)
				_window(Vector3(x, 0.7, depth/2 + 0.03), 1.26, 2.96)
		_frame = Transform3D.IDENTITY
	var roof := p + Vector3.UP * h
	_block(roof, Vector3(w + 1, 0.61, d + 1), IVORY)
	_frame = Transform3D(Basis(Vector3.UP, PI/2), roof)
	var rise := minf(7, d * 0.5)
	_gable(Vector3.UP * 0.3, Vector3(d + 1.5, rise, w + 1), TEAL)
	_frame = Transform3D.IDENTITY
	_block(roof + Vector3.UP * (rise + 0.3), Vector3(w + 1, 0.21, 0.32), GOLD)
	for slot in range(0, bays, 2):
		var dormer := roof + Vector3(w * ((slot + 0.5)/bays - 0.5), 0.24, d/2)
		_block(dormer + Vector3(0, 1.3, -1.9), Vector3(2.04, 2.6, 4))
		_window(dormer + Vector3(0, 0.24, 0.13), 1.02, 2.03)
		_gable(dormer + Vector3(0, 2.6, -2.1), Vector3(2.6, 1.85, 5), PATINA)
		_finial(dormer + Vector3(0, 4.4, 0.14), 0.83)


func _finial(p: Vector3, h: float) -> void:
	_round(p, h * 0.08, h * 0.29, 1.8, GOLD, 8)
	_round(p + Vector3.UP * h * 0.29, h * 0.14, h * 0.71, 0, GOLD, 8)


func _tower(p: Vector3, r: float, h: float, rise: float) -> void:
	_round(p, r, h, 1, STONE)
	_round(p - Vector3.UP * 0.5, r + 0.45, 1.5, 0.93, SHADOW)
	var roof := p + Vector3.UP * h
	var levels := floori(h / 5)
	for level in levels:
		var course := p + Vector3.UP * (h - 1.2 - (level + 1) * 5)
		_round(course, r + 0.14, 0.28, 1, IVORY)
		for bay in 8:
			_frame = Transform3D(Basis(Vector3.UP, PI * bay/4), course)
			_window(Vector3(0, 0.74, r + 0.015), r * 0.39, 3.1)
		_frame = Transform3D.IDENTITY
	_round(roof - Vector3.UP * 1.24, r, 0.78, 1.15, SHADOW)
	_round(roof - Vector3.UP * 0.46, r * 1.16, 0.46, 1, IVORY)
	_spire(roof, r * 1.26, rise)


func _spire(p: Vector3, r: float, h: float) -> void:
	_round(p, r, 0.18, 1, GOLD)
	p.y += 0.18
	_round(p, r, h * 0.22, 0.63, TEAL)
	p.y += h * 0.22
	_round(p, r * 0.65, h * 0.78, 0.055, PATINA)
	_round(p, r * 0.68, 0.16, 1, BRONZE)
	_round(p + Vector3.UP * h * 0.42, r * 0.35, 0.12, 1, GOLD)
	_finial(p + Vector3.UP * h * 0.77, h * 0.22)


func _lantern(p: Vector3) -> void:
	_round(p, 4.55, 6, 1, STONE)
	_round(p + Vector3.UP * 5, 4.6, 1, 1.13, IVORY)
	_round(p + Vector3.UP * 6, 5.4, 3, 0.58, TEAL)
	var terrace := p + Vector3.UP * 9
	_round(terrace, 3.25, 0.4, 1, GOLD)
	for bay in 8:
		var radial := Vector3.BACK.rotated(Vector3.UP, PI * bay / 4)
		_column(terrace + radial * 2.48, 5.25, 0.33)
		if bay % 2 == 0:
			var pinnacle := p + radial * 5
			_round(pinnacle, 0.83, 8, 1, IVORY)
			_spire(pinnacle + Vector3.UP * 8, 1.09, 4)
	_round(terrace + Vector3.UP * 5.25, 3.18, 0.5, 1.04, IVORY)
	_spire(terrace + Vector3.UP * 5.75, 3.58, 8.25)
