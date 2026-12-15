extends "res://valley/masonry.gd"


var _lancet := _lancet_mesh()
var _prism := PrismMesh.new()
var _rose_disc := _disc_mesh()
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
	vec3 amber = vec3(0.73, 0.35, 0.028);
	vec3 gold = vec3(1.0, 0.79, 0.28);
	vec2 emblem = abs(UV - vec2(0.5, 0.38));
	bool trim = UV.x < 0.065 || UV.x > 0.935 || UV.y < 0.028;
	bool crest = emblem.x + emblem.y * 2.4 < 0.23 && emblem.x + emblem.y * 2.4 > 0.15;
	ALBEDO = trim || crest ? gold : amber;
	EMISSION = ALBEDO * 0.09;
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
	(_materials[STONE] as ShaderMaterial).set_shader_parameter("tint", Color("#d6ceb7"))
	(_materials[IVORY] as ShaderMaterial).set_shader_parameter("tint", Color("#fff3d4"))
	(_materials[SHADOW] as ShaderMaterial).set_shader_parameter("tint", Color("#ad9d7d"))
	_approach()
	_block(Vector3(0, 9.9, -87), Vector3(40, 1.8, 38), SHADOW)
	_block(Vector3(0, 10.85, -87), Vector3(40.4, 0.3, 38.4), IVORY)
	_nave()
	_belfry(Vector3(2.4, 31.0, -96), 3.8, 64.0)
	for side: int in [-1, 1]:
		_belfry(Vector3(side * 8.9, 11, -80.8), 3.2, 55.0 if side < 0 else 58.0)
		_belfry(Vector3(side * 12.6, 11, -100.0), 2.4, 44.0)
		_aisle(side)
		_gallery(Vector3(side * 10, 11, -68))
		_pinnacle(Vector3(side * 18.1, 17.4, -68.5), 1.12, 8.5)
		_pinnacle(Vector3(side * 4.65, 17.4, -69.2), 0.95, 10.4)
		_banner(Vector3(side * 4.65, 20.9, -66.92), 1.4, 5.7)
		_banner(Vector3(side * 12.65, 28.5, -81.0), 1.9, 7.3)
	_gate()


func _window(p: Vector3, w: float, h: float, glazed: bool = true) -> void:
	_batch(_lancet, IVORY, p, Vector3(w + 0.58, h + 0.53, 1))
	_batch(_lancet, SHADOW, p + Vector3(0, 0.11, 0.03), Vector3(w + 0.28, h + 0.26, 1))
	_batch(_lancet, GLASS if glazed else WINDOW, p + Vector3(0, 0.22, 0.05), Vector3(w, h, 1))
	_block(p + Vector3(0, 0.1, 0.07), Vector3(w + 0.72, 0.19, 0.38), IVORY)
	if glazed:
		_block(p + Vector3(0, h * 0.43, 0.09), Vector3(0.12, h * 0.8, 0.07), IVORY)
		_block(p + Vector3(0, h * 0.59, 0.09), Vector3(w, 0.11, 0.07), SHADOW)
		if w > 1.75:
			_rose_petal(p + Vector3(0, h * 0.79, 0.12), w * 0.19, 0.09, IVORY)


func _disc_mesh() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for segment in 32:
		for point: Vector2 in [
			Vector2.ZERO,
			Vector2.from_angle(TAU * (segment + 1) / 32.0),
			Vector2.from_angle(TAU * segment / 32.0),
		]:
			surface.set_normal(Vector3.BACK)
			surface.add_vertex(Vector3(point.x, point.y, 0))
	return surface.commit()


func _strut(start: Vector3, end: Vector3, width: float, depth: float, finish: int) -> void:
	var direction := end - start
	var upright := direction.normalized()
	var across := upright.cross(Vector3.BACK)
	var frame := _frame
	_frame = frame * Transform3D(Basis(across, upright, Vector3.BACK), (start + end) / 2.0)
	_block(Vector3.ZERO, Vector3(width, direction.length() + width * 0.42, depth), finish)
	_frame = frame


func _rose_petal(p: Vector3, radius: float, width: float, finish: int) -> void:
	for segment in 16:
		var start := Vector2.from_angle(TAU * segment / 16.0) * radius
		var end := Vector2.from_angle(TAU * (segment + 1) / 16.0) * radius
		_strut(p + Vector3(start.x, start.y, 0), p + Vector3(end.x, end.y, 0), width, width, finish)


func _rose(p: Vector3, radius: float) -> void:
	for rim: Vector3 in [Vector3(1.19, 0, IVORY), Vector3(1.08, 0.04, SHADOW),
			Vector3(1.02, 0.08, IVORY), Vector3(0.94, 0.12, GLASS)]:
		_batch(_rose_disc, int(rim.z), p + Vector3.BACK * rim.y,
			Vector3(radius * rim.x, radius * rim.x, 1))
	var tracery := p + Vector3.BACK * 0.21
	_rose_petal(tracery, radius * 0.85, 0.15, IVORY)
	_rose_petal(tracery, radius * 0.27, 0.14, IVORY)
	_rose_petal(tracery + Vector3.BACK * 0.014, radius * 0.18, 0.11, GOLD)
	for petal in 10:
		var axis := TAU * petal / 10.0
		var radial := Vector3(cos(axis), sin(axis), 0)
		_rose_petal(tracery + radial * radius * 0.69, radius * 0.14, 0.13, IVORY)
		_strut(tracery + radial * radius * 0.27, tracery + radial * radius * 0.55, 0.15, 0.19, IVORY)


func _nave() -> void:
	_block(Vector3(0, 23.7, -91), Vector3(17, 25.4, 29))
	_block(Vector3(0, 24.5, -75.9), Vector3(15.7, 26.0, 2.0), IVORY)
	_block(Vector3(0, 36.35, -91), Vector3(18, 0.68, 29.6), IVORY)
	_gable(Vector3(0, 36.3, -91), Vector3(17.7, 9.2, 29.6), TEAL)
	_gable(Vector3(0, 36.2, -74.98), Vector3(16, 9.0, 0.72), IVORY)
	var front := -74.55
	_batch(_lancet, SHADOW, Vector3(0, 18.6, front), Vector3(12.6, 24.7, 1))
	_batch(_lancet, STONE, Vector3(0, 18.9, front + 0.05), Vector3(11.9, 23.6, 1))
	_rose(Vector3(0, 34.0, front + 0.1), 3.75)
	for slot in range(-2, 3):
		_window(Vector3(slot * 2.13, 20.8, front + 0.2), 1.66, 8.1 - absf(slot) * 0.63)
	for side: int in [-1, 1]:
		var edge := Vector3(side * 7.9, 36.1, front)
		var crown := Vector3(0, 45.25, front)
		_strut(edge, crown, 0.52, 0.8, IVORY)
		for crock in range(1, 7):
			var tooth := edge.lerp(crown, crock / 7.0)
			_finial(tooth + Vector3.UP * 0.14, 0.78, IVORY)
		_pinnacle(Vector3(side * 6.2, 36.2, -75.02), 0.55, 6.2)
	_finial(Vector3(0, 45.25, front), 2.1, GOLD)


func _aisle(side: int) -> void:
	var x := side * 13.95
	_block(Vector3(x, 17.65, -90.5), Vector3(10.9, 13.3, 29.2))
	_block(Vector3(x, 24.35, -90.5), Vector3(11.4, 0.62, 29.4), IVORY)
	_gable(Vector3(x, 24.62, -90.5), Vector3(11.4, 3.5, 28.5), TEAL)
	var rotation := Basis(Vector3.UP, side * PI / 2.0)
	for bay in 5:
		var z := -77.4 - bay * 6.0
		_frame = Transform3D(rotation, Vector3(side * 19.44, 0, z - 2.52))
		_window(Vector3(0, 13.25, 0), 3.25, 9.2)
		_frame = Transform3D(rotation, Vector3(side * 8.54, 0, z - 2.65))
		_window(Vector3(0, 28.1, 0), 2.42, 6.7)
		_frame = Transform3D.IDENTITY
		var buttress := Vector3(side * 19.45, 11.0, z)
		_pinnacle(buttress, 1.05, 17.6)
		for start_height: float in [23.9, 26.0]:
			var previous := Vector3(buttress.x, start_height, z)
			for segment in range(1, 13):
				var t := segment / 12.0
				var next := Vector3(lerpf(buttress.x, side * 8.45, t),
					start_height + 7.9 * sqrt(t), z)
				_strut(previous, next, 0.26 if start_height < 25.0 else 0.62, 0.85, IVORY)
				previous = next
	_window(Vector3(x, 13.1, -75.86), 4.6, 9.7)


func _pinnacle(p: Vector3, radius: float, height: float) -> void:
	_block(p + Vector3.UP * 0.31, Vector3(radius * 1.95, 0.62, radius * 1.95), SHADOW)
	_round(p + Vector3.UP * 0.5, radius, height * 0.58, 0.72, IVORY, 8)
	_round(p + Vector3.UP * height * 0.61, radius * 0.86, 0.32, 0.84, IVORY, 8)
	_round(p + Vector3.UP * (height * 0.61 + 0.31), radius * 0.73, height * 0.36, 0.06, STONE, 8)
	_finial(p + Vector3.UP * height * 0.94, height * 0.12, IVORY)


func _belfry(p: Vector3, radius: float, tip: float) -> void:
	var height := tip - p.y
	var waist := height * 0.54
	var crown := height * 0.76
	_round(p, radius, waist, 0.98, STONE, 8)
	_round(p + Vector3.UP * waist, radius * 0.79, crown - waist, 0.81, IVORY, 8)
	for band: float in [3.3, waist * 0.53, waist, crown]:
		_round(p + Vector3.UP * (band - 0.42), radius * (1.05 if band <= waist else 0.72), 0.42, 0.96, IVORY, 8)
	for face in 8:
		var angle := (face + 0.5) * TAU / 8.0
		_frame = Transform3D(Basis(Vector3.UP, angle), p)
		_window(Vector3(0, waist * 0.2, radius * 0.930), radius * 0.62, waist * 0.3)
		_window(Vector3(0, waist * 0.6, radius * 0.923), radius * 0.68, waist * 0.37)
		_window(Vector3(0, waist + 0.75, radius * 0.743), radius * 0.48, (crown - waist) * 0.65)
		_frame = Transform3D.IDENTITY
		var radial := Vector3.BACK.rotated(Vector3.UP, face * TAU / 8.0)
		if face % 2 == 0:
			_pinnacle(p + radial * radius * 0.95, radius * 0.19, waist * 1.18)
			_pinnacle(p + Vector3.UP * waist + radial * radius * 0.72, radius * 0.18, (tip - p.y) * 0.28)
	var spire := p + Vector3.UP * crown
	_round(spire, radius * 0.7, (tip - spire.y) * 0.51, 0.52, STONE, 8)
	_round(spire + Vector3.UP * (tip - spire.y) * 0.51, radius * 0.364,
		(tip - spire.y) * 0.43, 0.06, IVORY, 8)
	_finial(Vector3(p.x, tip - 1.3, p.z), 1.3, GOLD)


func _finial(p: Vector3, h: float, finish: int = GOLD) -> void:
	_round(p, h * 0.11, h * 0.32, 1.7, finish, 8)
	_round(p + Vector3.UP * h * 0.32, h * 0.187, h * 0.68, 0, finish, 8)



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
	_gable(Vector3(0, 20.8, -69), Vector3(7.5, 4.7, 7.1), SHADOW)
	_gable(Vector3(0, 20.8, -65.48), Vector3(7, 4.5, 0.43), IVORY)
	_window(Vector3(0, 21, -65.23), 1.32, 2.48)
	_finial(Vector3(0, 25.3, -65.5), 1.6)


func _gable(base: Vector3, size: Vector3, finish: int) -> void:
	_batch(_prism, finish, base + Vector3.UP * size.y * 0.5, size)
