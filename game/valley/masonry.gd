extends Node3D
## Batch repeated masonry and metalwork in each structure's local coordinates.

const STONE := 0
const IVORY := 1
const SHADOW := 2
const BRONZE := 3
const TEAL := 4
const PATINA := 5
const WINDOW := 6
const GOLD := 7
const HEDGE := 8
const GLASS := 9

var _materials: Array[Material] = []
var _batches: Dictionary = {}
var _prisms: Dictionary = {}
var _box := BoxMesh.new()
# Collect before upload because headless Godot has no GPU instance buffer.
var placement_bounds := AABB()
var _has_parts := false
var _frame := Transform3D.IDENTITY



func build() -> void:
	for color: Color in [
		Color("#c7b58f"), Color("#f0dfb8"), Color("#a29478"),
		Color("#223e4d"), Color("#265569"), Color("#397682"),
		Color("#182736"), Color("#ffbe50"), Color("#597839"), Color("#315066"),
	]:
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.88
		if _materials.size() <= SHADOW:
			var limestone := ShaderMaterial.new()
			limestone.shader = preload("res://valley/stone.gdshader")
			limestone.set_shader_parameter("tint",color)
			limestone.set_shader_parameter("patina_map",preload("res://assets/vale/rough_plaster_03.jpg"))
			_materials.append(limestone)
		elif _materials.size() in [TEAL, PATINA] and _uses_slate():
			var tiles := ShaderMaterial.new()
			tiles.shader = preload("res://valley/slate.gdshader")
			tiles.set_shader_parameter("tint", color)
			_materials.append(tiles)
		elif _materials.size() == GLASS:
			var pane := ShaderMaterial.new()
			pane.shader = preload("res://valley/glass.gdshader")
			_materials.append(pane)
		else:
			_materials.append(material)

	_box.size = Vector3.ONE
	_compose()
	_flush()


func _uses_slate() -> bool:
	return false


func _compose() -> void:
	pass


func _batch(mesh: Mesh, surface: int, center: Vector3, size: Vector3) -> void:
	var key := Vector2i(mesh.get_instance_id(), surface)
	if not _batches.has(key):
		_batches[key] = { "mesh": mesh, "transforms": [] }
	var transform := _frame * Transform3D(Basis.from_scale(size), center)
	_batches[key]["transforms"].append(transform)
	var bounds := transform * mesh.get_aabb()
	placement_bounds = placement_bounds.merge(bounds) if _has_parts else bounds
	_has_parts = true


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
		node.set_meta("placements", batch["transforms"])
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
