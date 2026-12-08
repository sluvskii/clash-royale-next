extends RefCounted
class_name Build

## Утилиты для процедурной сборки геометрии и материалов.
## Всё в игре генерируется кодом — никаких внешних ассетов.

static var _toon_shader_res: Shader = null
static var _outline_mat: StandardMaterial3D = null
static var _toon_cache: Dictionary = {}

static func _toon_shader() -> Shader:
	if _toon_shader_res == null:
		var sh := Shader.new()
		sh.code = """
shader_type spatial;
render_mode cull_back, depth_draw_opaque, diffuse_lambert, specular_schlick_ggx;

uniform vec3 albedo : source_color = vec3(0.8, 0.8, 0.8);
uniform float gloss : hint_range(0.0, 1.0) = 0.12;
uniform float rim_strength : hint_range(0.0, 1.0) = 0.42;
uniform vec3 rim_color : source_color = vec3(1.0, 0.96, 0.88);
uniform float band_low : hint_range(0.0, 1.0) = 0.45;

void fragment() {
	ALBEDO = albedo;
	ROUGHNESS = 0.7;
	SPECULAR = gloss;
	float f = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 3.0);
	EMISSION = rim_color * f * rim_strength;
}

void light() {
	float ndl = clamp(dot(normalize(NORMAL), normalize(LIGHT)), -1.0, 1.0);
	float b1 = smoothstep(-0.02, 0.18, ndl);
	float b2 = smoothstep(0.50, 0.68, ndl);
	float band = b1 * band_low + b2 * (1.0 - band_low);
	DIFFUSE_LIGHT += band * ATTENUATION * LIGHT_COLOR / PI;
}
"""
		_toon_shader_res = sh
	return _toon_shader_res

static func outline_material() -> StandardMaterial3D:
	if _outline_mat == null:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(0.045, 0.035, 0.075)
		m.cull_mode = BaseMaterial3D.CULL_FRONT
		m.grow = true
		m.grow_amount = 0.035
		_outline_mat = m
	return _outline_mat

## Основной материал: toon-шейдинг + чёрный контур (как в Brawl Stars).
static func mat(color: Color, roughness: float = 0.75, metallic: float = 0.0) -> Material:
	var key := color.to_html(false) + "|" + str(roughness)
	if _toon_cache.has(key):
		return _toon_cache[key]
	var m := ShaderMaterial.new()
	m.shader = _toon_shader()
	m.set_shader_parameter("albedo", color)
	m.set_shader_parameter("gloss", clampf(1.0 - roughness, 0.03, 0.55))
	m.set_shader_parameter("band_low", 0.45 + metallic * 0.1)
	m.next_pass = outline_material()
	_toon_cache[key] = m
	return m

static func mat_glow(color: Color, energy: float = 1.4) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	m.roughness = 0.4
	return m

static func mat_flat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m

static func mat_transparent(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.no_depth_test = false
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

static func mat_billboard(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.no_depth_test = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

static func _finish(mi: MeshInstance3D, parent: Node, pos: Vector3, material: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	mi.position = pos
	mi.rotation_degrees = rot_deg
	if material != null:
		mi.material_override = material
	if parent != null:
		parent.add_child(mi)
	return mi

static func box(parent: Node, size: Vector3, pos: Vector3, color: Color, rot_deg: Vector3 = Vector3.ZERO, roughness: float = 0.8) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	return _finish(mi, parent, pos, mat(color, roughness), rot_deg)

static func box_m(parent: Node, size: Vector3, pos: Vector3, material: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	return _finish(mi, parent, pos, material, rot_deg)

static func sphere(parent: Node, radius: float, pos: Vector3, color: Color, rot_deg: Vector3 = Vector3.ZERO, roughness: float = 0.7) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 18
	mesh.rings = 9
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	return _finish(mi, parent, pos, mat(color, roughness), rot_deg)

static func sphere_m(parent: Node, radius: float, pos: Vector3, material: Material) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 16
	mesh.rings = 8
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	return _finish(mi, parent, pos, material, Vector3.ZERO)

static func cylinder(parent: Node, top_r: float, bottom_r: float, height: float, pos: Vector3, color: Color, rot_deg: Vector3 = Vector3.ZERO, segments: int = 16) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top_r
	mesh.bottom_radius = bottom_r
	mesh.height = height
	mesh.radial_segments = segments
	mesh.rings = 1
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	return _finish(mi, parent, pos, mat(color, 0.8), rot_deg)

static func cylinder_m(parent: Node, top_r: float, bottom_r: float, height: float, pos: Vector3, material: Material, rot_deg: Vector3 = Vector3.ZERO, segments: int = 16) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top_r
	mesh.bottom_radius = bottom_r
	mesh.height = height
	mesh.radial_segments = segments
	mesh.rings = 1
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	return _finish(mi, parent, pos, material, rot_deg)

static func capsule(parent: Node, radius: float, height: float, pos: Vector3, color: Color, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = 16
	mesh.rings = 6
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	return _finish(mi, parent, pos, mat(color, 0.65), rot_deg)

static func cone(parent: Node, radius: float, height: float, pos: Vector3, color: Color, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	return cylinder(parent, 0.0, radius, height, pos, color, rot_deg, 14)

static func quad(parent: Node, size: Vector2, pos: Vector3, material: Material) -> MeshInstance3D:
	var mesh := QuadMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	return _finish(mi, parent, pos, material, Vector3.ZERO)
