extends Node3D
class_name FX

## Спецэффекты: искры, взрывы, ударные волны, цифры урона, тряска камеры, вспышки.

var camera: Camera3D
var shake_amp: float = 0.0
var shake_time: float = 0.0
var overlay: ColorRect
var layer: CanvasLayer

func _ready() -> void:
	layer = CanvasLayer.new()
	layer.layer = 8
	add_child(layer)
	overlay = ColorRect.new()
	overlay.color = Color(1, 1, 1, 0)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(overlay)
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)

func _process(delta: float) -> void:
	if shake_time > 0.0:
		shake_time -= delta
		var a := shake_amp * clampf(shake_time * 3.0, 0.0, 1.0)
		if camera != null:
			camera.h_offset = randf_range(-a, a)
			camera.v_offset = randf_range(-a, a)
	else:
		shake_amp = 0.0
		if camera != null:
			camera.h_offset = 0.0
			camera.v_offset = 0.0

func shake(amount: float, duration: float = 0.35) -> void:
	shake_amp = maxf(shake_amp, amount)
	shake_time = maxf(shake_time, duration)

func flash(color: Color = Color(1, 1, 1), strength: float = 0.55, duration: float = 0.3) -> void:
	if overlay == null:
		return
	overlay.color = Color(color.r, color.g, color.b, strength)
	var t := create_tween()
	t.tween_property(overlay, "color:a", 0.0, duration)

# ------------------------------------------------------------------ частицы

func _burst(pos: Vector3, color: Color, amount: int, spread_speed: float, size: float, life: float, gravity: float) -> void:
	if not is_inside_tree():
		return
	var p := CPUParticles3D.new()
	p.emitting = false
	p.one_shot = true
	p.amount = amount
	p.lifetime = life
	p.explosiveness = 0.92
	p.direction = Vector3(0, 1, 0)
	p.spread = 78.0
	p.initial_velocity_min = spread_speed * 0.45
	p.initial_velocity_max = spread_speed
	p.gravity = Vector3(0, -gravity, 0)
	p.scale_amount_min = size * 0.5
	p.scale_amount_max = size * 1.35
	p.color = color
	p.local_coords = false

	var mesh := SphereMesh.new()
	mesh.radius = 0.1
	mesh.height = 0.2
	mesh.radial_segments = 8
	mesh.rings = 4
	p.mesh = mesh

	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = 2.5
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	p.material_override = m

	add_child(p)
	p.global_position = pos
	p.emitting = true
	var timer := get_tree().create_timer(life + 0.5)
	timer.timeout.connect(func() -> void:
		if is_instance_valid(p):
			p.queue_free())

func hit_spark(pos: Vector3, color: Color) -> void:
	_burst(pos, color, 9, 6.0, 0.75, 0.32, 10.0)

func death_burst(pos: Vector3, color: Color, big: bool) -> void:
	_burst(pos, color, 22 if big else 14, 8.0, 1.0, 0.6, 14.0)
	_burst(pos, Color(1, 1, 1), 8, 5.0, 0.7, 0.35, 8.0)

func explosion(pos: Vector3, color: Color, scale_mul: float) -> void:
	_burst(pos, color, int(26 * scale_mul), 11.0 * scale_mul, 1.5, 0.55, 12.0)
	_burst(pos, Color(1.0, 0.92, 0.6), int(12 * scale_mul), 7.0 * scale_mul, 1.0, 0.35, 10.0)
	shockwave(pos, color, 2.4 * scale_mul)
	shake(0.22 * scale_mul, 0.3)

func tower_explosion(pos: Vector3, color: Color) -> void:
	_burst(pos, Color(0.72, 0.74, 0.82), 40, 13.0, 2.2, 1.1, 16.0)
	_burst(pos, color, 30, 10.0, 1.8, 0.9, 14.0)
	_burst(pos, Color(1.0, 0.85, 0.4), 18, 9.0, 1.2, 0.7, 12.0)
	shockwave(pos, color, 5.0)
	shake(0.65, 0.75)
	flash(Color(1.0, 0.92, 0.7), 0.5, 0.4)

func shockwave(pos: Vector3, color: Color, max_radius: float) -> void:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(color.r, color.g, color.b, 0.55)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	var mesh := TorusMesh.new()
	mesh.inner_radius = 0.85
	mesh.outer_radius = 1.0
	mesh.rings = 24
	mesh.ring_segments = 8
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_position = pos
	mi.rotation_degrees = Vector3(90, 0, 0)
	mi.scale = Vector3(0.3, 0.3, 0.3)
	var t := create_tween()
	t.set_parallel(true)
	t.tween_property(mi, "scale", Vector3(max_radius, 1.0, max_radius), 0.45).set_ease(Tween.EASE_OUT)
	t.tween_property(mat, "albedo_color:a", 0.0, 0.45)
	t.set_parallel(false)
	t.tween_callback(mi.queue_free)

# ------------------------------------------------------------------ цифры урона

func damage_number(pos: Vector3, amount: float, color: Color) -> void:
	var l := Label3D.new()
	var f := UIFont.title()
	if f != null:
		l.font = f
	l.text = str(int(round(amount)))
	l.font_size = 64
	l.pixel_size = 0.006
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.modulate = Color.WHITE if color == Color(0, 0, 0) else Color(1.0, 1.0, 1.0)
	l.outline_size = 14
	l.outline_modulate = Color(0.05, 0.06, 0.10, 0.9)
	l.render_priority = 10
	add_child(l)
	l.global_position = pos + Vector3(randf_range(-0.3, 0.3), 0.0, randf_range(-0.2, 0.2))
	var t := create_tween()
	t.set_parallel(true)
	t.tween_property(l, "position:y", l.position.y + 1.15, 0.65).set_ease(Tween.EASE_OUT)
	t.tween_property(l, "modulate:a", 0.0, 0.45).set_delay(0.25)
	t.tween_property(l, "scale", Vector3(1.25, 1.25, 1.25), 0.12)
	t.set_parallel(false)
	t.tween_callback(l.queue_free)
