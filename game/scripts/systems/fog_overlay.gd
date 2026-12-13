class_name FogOverlay
extends Node3D
## Visual Fog-of-War overlay mesh driven by FogOfWar chunk dictionary.

const FOG_SHADER := preload("res://assets/shaders/fog_mask.gdshader")
const FOG_OF_WAR := preload("res://scripts/systems/fog_of_war.gd")

const PLANE_SIZE := Vector2(360.0, 192.0)
const PLANE_CENTER := Vector3(125.0, 2.8, -48.0)
const MASK_WIDTH := 48
const MASK_HEIGHT := 28

var _mesh_instance: MeshInstance3D
var _mask_image: Image
var _mask_texture: ImageTexture
var _mask_bytes := PackedByteArray()


func _ready() -> void:
	_ensure_initialized()


func sync_from_chunks(fog_chunks: Dictionary) -> void:
	_ensure_initialized()
	var origin_x := PLANE_CENTER.x - PLANE_SIZE.x * 0.5
	var origin_z := PLANE_CENTER.z - PLANE_SIZE.y * 0.5
	var inv_w := 1.0 / float(MASK_WIDTH)
	var inv_h := 1.0 / float(MASK_HEIGHT)

	for ty in range(MASK_HEIGHT):
		var world_z := origin_z + (float(ty) + 0.5) * inv_h * PLANE_SIZE.y
		var cz := int(floor(world_z / FOG_OF_WAR.CHUNK_SIZE))
		var row_offset := ty * MASK_WIDTH
		for tx in range(MASK_WIDTH):
			var world_x := origin_x + (float(tx) + 0.5) * inv_w * PLANE_SIZE.x
			var cx := int(floor(world_x / FOG_OF_WAR.CHUNK_SIZE))
			var key := "%d,%d" % [cx, cz]
			_mask_bytes[row_offset + tx] = 0 if fog_chunks.has(key) else 255

	_mask_image.set_data(MASK_WIDTH, MASK_HEIGHT, false, Image.FORMAT_R8, _mask_bytes)
	_mask_texture.update(_mask_image)


func _ensure_initialized() -> void:
	if _mesh_instance != null:
		return

	_mask_bytes.resize(MASK_WIDTH * MASK_HEIGHT)
	_mask_bytes.fill(255)
	_mask_image = Image.create_from_data(MASK_WIDTH, MASK_HEIGHT, false, Image.FORMAT_R8, _mask_bytes)
	_mask_texture = ImageTexture.create_from_image(_mask_image)

	var mat := ShaderMaterial.new()
	mat.shader = FOG_SHADER
	mat.set_shader_parameter("mask_tex", _mask_texture)

	var plane := PlaneMesh.new()
	plane.size = PLANE_SIZE

	_mesh_instance = MeshInstance3D.new()
	_mesh_instance.name = "FogPlane"
	_mesh_instance.mesh = plane
	_mesh_instance.material_override = mat
	_mesh_instance.position = PLANE_CENTER
	_mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mesh_instance)
