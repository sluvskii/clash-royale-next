extends RefCounted
class_name Build

## Утилиты для процедурной сборки геометрии и материалов.
## Всё в игре генерируется кодом — никаких внешних ассетов.

static func mat(color: Color, roughness: float = 0.75, metallic: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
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
