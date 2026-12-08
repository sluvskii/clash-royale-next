extends Combatant
class_name Tower

## Башни: принцессы (по 2 на сторону) и королевская.

const STONE := Color(0.56, 0.58, 0.64)
const STONE_DARK := Color(0.38, 0.41, 0.48)
const GOLD := Color(1.0, 0.76, 0.20)

func build_tower(king: bool, bar_w: float) -> void:
	body_root = Node3D.new()
	body_root.name = "Body"
	add_child(body_root)

	var s := 1.35 if king else 1.0
	var scaled := Node3D.new()
	scaled.name = "Scaled"
	scaled.scale = Vector3.ONE * s
	body_root.add_child(scaled)

	attack_root = Node3D.new()
	attack_root.name = "AttackRoot"
	scaled.add_child(attack_root)

	var trim: Color = team_color

	# основание
	Build.cylinder(attack_root, 1.5, 1.62, 0.5, Vector3(0, 0.25, 0), STONE_DARK)
	Build.cylinder(attack_root, 1.62, 1.62, 0.08, Vector3(0, 0.05, 0), STONE)

	# корпус
	var body_h := 2.9 if king else 2.4
	var body_y := 0.5 + body_h * 0.5
	Build.box(attack_root, Vector3(1.95, body_h, 1.95), Vector3(0, body_y, 0), STONE)
	# угловые колонны
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			Build.box(attack_root, Vector3(0.34, body_h + 0.18, 0.34), Vector3(float(sx) * 0.92, body_y + 0.04, float(sz) * 0.92), STONE_DARK)

	# верхняя площадка
	var top_y := 0.5 + body_h + 0.16
	Build.box(attack_root, Vector3(2.35, 0.32, 2.35), Vector3(0, top_y, 0), STONE_DARK)
	# зубцы
	for i in 3:
		var t := -0.85 + float(i) * 0.85
		Build.box(attack_root, Vector3(0.34, 0.4, 0.34), Vector3(t, top_y + 0.34, -1.02), STONE)
		Build.box(attack_root, Vector3(0.34, 0.4, 0.34), Vector3(t, top_y + 0.34, 1.02), STONE)
		Build.box(attack_root, Vector3(0.34, 0.4, 0.34), Vector3(-1.02, top_y + 0.34, t), STONE)
		Build.box(attack_root, Vector3(0.34, 0.4, 0.34), Vector3(1.02, top_y + 0.34, t), STONE)

	# крыша / корона
	if king:
		var roof_y := top_y + 0.62
		Build.box(attack_root, Vector3(1.5, 0.5, 1.5), Vector3(0, roof_y, 0), STONE)
		for i in 3:
			var x := -0.5 + float(i) * 0.5
			Build.cone(attack_root, 0.15, 0.5, Vector3(x, roof_y + 0.48, 0), GOLD)
		# флаг
		Build.capsule(attack_root, 0.055, 1.3, Vector3(0, roof_y + 1.1, 0), Color(0.35, 0.24, 0.14))
		Build.box(attack_root, Vector3(0.72, 0.46, 0.05), Vector3(0.4, roof_y + 1.5, 0), trim)
	else:
		Build.cone(attack_root, 1.5, 1.25, Vector3(0, top_y + 0.78, 0), trim)
		Build.sphere(attack_root, 0.15, Vector3(0, top_y + 1.45, 0), GOLD)

	# дверь и окна
	Build.box(attack_root, Vector3(0.62, 0.92, 0.12), Vector3(0, 0.98, 0.95), Color(0.14, 0.10, 0.07))
	Build.cylinder(attack_root, 0.31, 0.31, 0.12, Vector3(0, 1.44, 0.95), Color(0.14, 0.10, 0.07), Vector3(90, 0, 0))
	for sx in [-1.0, 1.0]:
		Build.box(attack_root, Vector3(0.28, 0.42, 0.1), Vector3(float(sx) * 0.6, body_y + 0.35, 0.98), Color(0.10, 0.12, 0.18))
	# знамя
	Build.box(attack_root, Vector3(0.9, 1.1, 0.06), Vector3(0, body_y - 0.15, -0.99), trim)
	Build.box(attack_root, Vector3(0.55, 0.2, 0.05), Vector3(0, body_y + 0.1, -1.02), GOLD)
	# светящееся кольцо команды
	var ring_mat := Build.mat_glow(team_color.darkened(0.25), 0.45)
	var ring := Build.cylinder_m(attack_root, 1.78, 1.78, 0.05, Vector3(0, 0.06, 0), ring_mat, Vector3.ZERO, 24)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var bar_y := round((top_y + (2.45 if king else 1.85)) * s * 100.0) / 100.0
	_build_hp_bar(bar_w, bar_y, 0.2)
