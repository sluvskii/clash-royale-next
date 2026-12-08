extends Node3D
class_name Arena

## Арена: земля, река, мосты, стены, декор. Всё процедурное.

const HALF_W := 9.5
const HALF_L := 12.0
const RIVER := 1.2
const BRIDGES := [-4.6, 4.6]

var game
var ground_mat: ShaderMaterial

func build() -> void:
	_build_ground()
	_build_river()
	_build_bridges()
	_build_walls()
	_build_decor()

func _build_ground() -> void:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_back, diffuse_burley;

uniform vec3 color_a : source_color = vec3(0.145, 0.355, 0.175);
uniform vec3 color_b : source_color = vec3(0.165, 0.395, 0.20);
uniform float cell = 2.0;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float c = mod(floor(wpos.x / cell) + floor(wpos.z / cell), 2.0);
	vec3 base = mix(color_a, color_b, c);
	float v = sin(wpos.x * 3.1) * sin(wpos.z * 2.7);
	base += v * 0.006;
	// мягкая виньетка к краям арены
	float edge = smoothstep(8.0, 13.5, length(vec2(wpos.x * 0.95, wpos.z * 0.62)));
	base = mix(base, base * 0.72, edge);
	ALBEDO = base;
	ROUGHNESS = 0.92;
	SPECULAR = 0.15;
}
"""
	ground_mat = ShaderMaterial.new()
	ground_mat.shader = sh

	var plane := PlaneMesh.new()
	plane.size = Vector2(HALF_W * 2.0, HALF_L * 2.0)
	plane.subdivide_width = 2
	plane.subdivide_depth = 2
	var mi := MeshInstance3D.new()
	mi.mesh = plane
	mi.material_override = ground_mat
	mi.position = Vector3(0, 0, 0)
	add_child(mi)

	# Тёмная платформа под всей ареной — вместо "неба" по краям кадра
	Build.box(self, Vector3(76.0, 2.0, 76.0), Vector3(0, -1.05, 0), Color(0.05, 0.075, 0.09), Vector3.ZERO, 1.0)
	Build.box(self, Vector3(HALF_W * 2.0 + 4.2, 0.7, HALF_L * 2.0 + 4.2), Vector3(0, -0.42, 0), Color(0.10, 0.16, 0.115), Vector3.ZERO, 1.0)

func _build_river() -> void:
	var water := Build.mat(Color(0.10, 0.38, 0.68), 0.12, 0.35)
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;

uniform vec3 deep : source_color = vec3(0.03, 0.14, 0.33);
uniform vec3 shallow : source_color = vec3(0.09, 0.34, 0.60);
uniform float speed = 0.35;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float flow = sin(wpos.x * 1.6 + TIME * speed * 3.0 + sin(wpos.z * 2.0) * 1.2);
	float flow2 = sin(wpos.x * 3.7 - TIME * speed * 2.0);
	float w = clamp(flow * 0.5 + 0.5 + flow2 * 0.12, 0.0, 1.0);
	ALBEDO = mix(deep, shallow, w);
	ROUGHNESS = 0.08;
	METALLIC = 0.25;
	SPECULAR = 0.7;
	ALPHA = 1.0;
}
"""
	var wm := ShaderMaterial.new()
	wm.shader = sh
	var water_box := Build.box_m(self, Vector3(HALF_W * 2.0, 0.5, RIVER * 2.0), Vector3(0, -0.05, 0), wm)
	water_box.name = "Water"

	# Пенная кромка
	var foam := Color(0.55, 0.72, 0.86)
	for sx in [-1.0, 1.0]:
		var zz: float = float(sx) * (RIVER - 0.06)
		Build.box(self, Vector3(HALF_W * 2.0, 0.12, 0.22), Vector3(0, 0.16, zz), foam, Vector3.ZERO, 0.5)
	# Камни по берегу
	var rng := RandomNumberGenerator.new()
	rng.seed = 7717
	for i in 14:
		var x := rng.randf_range(-HALF_W + 0.7, HALF_W - 0.7)
		var side := 1.0 if i % 2 == 0 else -1.0
		var z := side * (RIVER + rng.randf_range(0.15, 0.55))
		var s := rng.randf_range(0.14, 0.3)
		Build.sphere(self, s, Vector3(x, 0.1, z), Color(0.26, 0.29, 0.34), Vector3.ZERO, 0.95)

func _build_bridges() -> void:
	for bx in BRIDGES:
		var x: float = float(bx)
		Build.box(self, Vector3(3.4, 0.34, RIVER * 2.0 + 0.9), Vector3(x, 0.16, 0), Color(0.34, 0.22, 0.12), Vector3.ZERO, 0.85)
		# доски
		for i in 5:
			var zz := -RIVER + 0.45 + i * ((RIVER * 2.0 - 0.9) / 4.0)
			Build.box(self, Vector3(3.1, 0.06, 0.2), Vector3(x, 0.34, zz), Color(0.44, 0.29, 0.16), Vector3.ZERO, 0.9)
		# перила
		for side in [-1.0, 1.0]:
			Build.box(self, Vector3(0.14, 0.6, RIVER * 2.0 + 1.2), Vector3(x + float(side) * 1.62, 0.55, 0), Color(0.38, 0.25, 0.14), Vector3.ZERO, 0.85)
		# столбы
		for zz in [-RIVER - 0.4, 0.0, RIVER + 0.4]:
			for side in [-1.0, 1.0]:
				Build.box(self, Vector3(0.22, 0.8, 0.22), Vector3(x + float(side) * 1.62, 0.6, float(zz)), Color(0.26, 0.17, 0.10), Vector3.ZERO, 0.9)
		# флажки на перилах
		Build.box(self, Vector3(0.5, 0.3, 0.04), Vector3(x - 1.62, 0.95, -RIVER - 0.4), Color(0.95, 0.80, 0.25))

func _build_walls() -> void:
	var stone := Color(0.30, 0.31, 0.36)
	var dark := Color(0.17, 0.18, 0.22)
	# невысокий бортик вокруг арены — не отбрасывает тень на поле
	for side in [-1.0, 1.0]:
		var x: float = float(side) * (HALF_W + 0.55)
		Build.box(self, Vector3(1.1, 0.46, HALF_L * 2.0 + 2.2), Vector3(x, 0.23, 0), stone, Vector3.ZERO, 0.95)
		var z2: float = float(side) * (HALF_L + 0.55)
		Build.box(self, Vector3(HALF_W * 2.0 + 2.2, 0.46, 1.1), Vector3(0, 0.23, z2), stone, Vector3.ZERO, 0.95)
	# тёмный внешний обод
	for side in [-1.0, 1.0]:
		var x: float = float(side) * (HALF_W + 1.6)
		Build.box(self, Vector3(1.2, 0.30, HALF_L * 2.0 + 4.4), Vector3(x, 0.15, 0), dark, Vector3.ZERO, 1.0)
		var z2: float = float(side) * (HALF_L + 1.6)
		Build.box(self, Vector3(HALF_W * 2.0 + 4.4, 0.30, 1.2), Vector3(0, 0.15, z2), dark, Vector3.ZERO, 1.0)
	# угловые колонны с флажками
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var px: float = float(sx) * (HALF_W + 1.6)
			var pz: float = float(sz) * (HALF_L + 1.6)
			Build.cylinder(self, 0.34, 0.4, 1.2, Vector3(px, 0.6, pz), stone, Vector3.ZERO, 10)
			Build.sphere(self, 0.2, Vector3(px, 1.28, pz), Color(1.0, 0.76, 0.20))

func _build_decor() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 424242
	# деревья за ареной
	for i in 16:
		var side := 1.0 if i % 2 == 0 else -1.0
		var x: float = float(side) * rng.randf_range(HALF_W + 5.0, HALF_W + 9.0)
		var z := rng.randf_range(-HALF_L - 1.0, HALF_L + 1.0)
		_tree(Vector3(x, 0, z), rng.randf_range(0.85, 1.45))
	for i in 8:
		var x := rng.randf_range(-HALF_W + 1.0, HALF_W - 1.0)
		var z: float = float(-1.0 if i % 2 == 0 else 1.0) * rng.randf_range(HALF_L + 3.2, HALF_L + 7.0)
		_tree(Vector3(x, 0, z), rng.randf_range(1.0, 1.6))

	# кустики по краям внутри арены (вне игровых зон)
	for i in 10:
		var side := 1.0 if i % 2 == 0 else -1.0
		var x: float = float(side) * rng.randf_range(HALF_W - 1.2, HALF_W - 0.4)
		var z := rng.randf_range(-HALF_L + 1.5, HALF_L - 1.5)
		Build.sphere(self, rng.randf_range(0.35, 0.55), Vector3(x, 0.22, z), Color(0.10, 0.26, 0.15))

func _tree(pos: Vector3, s: float) -> void:
	var root := Node3D.new()
	root.position = pos
	root.scale = Vector3(s, s, s)
	add_child(root)
	Build.cylinder(root, 0.16, 0.24, 1.1, Vector3(0, 0.55, 0), Color(0.24, 0.16, 0.10))
	Build.cone(root, 0.95, 1.4, Vector3(0, 1.5, 0), Color(0.075, 0.24, 0.14))
	Build.cone(root, 0.72, 1.15, Vector3(0, 2.3, 0), Color(0.10, 0.29, 0.16))
	Build.cone(root, 0.48, 0.9, Vector3(0, 2.95, 0), Color(0.13, 0.34, 0.19))

## Можно ли ставить юнита в точку (x, z) для команды team (0 — игрок, 1 — враг).
func is_deployable(x: float, z: float, team: int) -> bool:
	if absf(x) > HALF_W - 1.4:
		return false
	if absf(z) > HALF_L - 0.9:
		return false
	if absf(z) < RIVER + 1.0:
		return false
	if team == 0 and z < 0.0:
		return false
	if team == 1 and z > 0.0:
		return false
	return true

## Можно ли вообще что-то бросить в точку (для заклинаний).
func is_inside(x: float, z: float) -> bool:
	return absf(x) <= HALF_W - 0.6 and absf(z) <= HALF_L - 0.6

## Точка маршрута: учитывает мост через реку.
func route(from: Vector3, to: Vector3) -> Vector3:
	var needs_bridge := false
	if from.z > RIVER and to.z < -RIVER:
		needs_bridge = true
	elif from.z < -RIVER and to.z > RIVER:
		needs_bridge = true
	elif absf(from.z) <= RIVER and absf(to.z) > RIVER:
		needs_bridge = true
	if not needs_bridge:
		return to

	var bx: float = BRIDGES[0]
	if absf(from.x - float(BRIDGES[1])) < absf(from.x - float(BRIDGES[0])):
		bx = float(BRIDGES[1])
	var z_dir := 1.0 if to.z > from.z else -1.0

	# сначала выйти на ось моста, потом пересечь реку
	if absf(from.x - bx) > 0.75 and absf(from.z) > RIVER + 0.35:
		return Vector3(bx, 0.0, from.z + z_dir * 0.6)
	return Vector3(bx, 0.0, z_dir * (RIVER + 1.7))

## Ближайший к точке мост
func nearest_bridge(x: float) -> float:
	if absf(x - float(BRIDGES[0])) < absf(x - float(BRIDGES[1])):
		return float(BRIDGES[0])
	return float(BRIDGES[1])
