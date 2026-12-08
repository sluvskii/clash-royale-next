extends Combatant
class_name Tower

## Башни: круглые, с конической крышей, зубцами и знаменем команды.

const STONE := Color(0.62, 0.60, 0.60)
const STONE_LIGHT := Color(0.76, 0.74, 0.73)
const STONE_DARK := Color(0.42, 0.41, 0.44)
const GOLD := Color(1.0, 0.78, 0.22)
const DARK_HOLE := Color(0.10, 0.09, 0.13)

func build_tower(king: bool, bar_w: float) -> void:
	body_root = Node3D.new()
	body_root.name = "Body"
	add_child(body_root)

	var s := 1.28 if king else 1.0
	var scaled := Node3D.new()
	scaled.name = "Scaled"
	scaled.scale = Vector3.ONE * s
	body_root.add_child(scaled)

	attack_root = Node3D.new()
	attack_root.name = "AttackRoot"
	scaled.add_child(attack_root)

	var trim: Color = team_color
	var shaft_h := 3.0 if king else 2.35
	var shaft_r := 1.30 if king else 1.12

	# цоколь
	Build.cylinder(attack_root, shaft_r + 0.42, shaft_r + 0.56, 0.36, Vector3(0, 0.18, 0), STONE_DARK, Vector3.ZERO, 20)
	Build.cylinder(attack_root, shaft_r + 0.34, shaft_r + 0.40, 0.16, Vector3(0, 0.42, 0), STONE, Vector3.ZERO, 20)

	# ствол башни
	Build.cylinder(attack_root, shaft_r, shaft_r + 0.14, shaft_h, Vector3(0, 0.5 + shaft_h * 0.5, 0), STONE, Vector3.ZERO, 20)
	# цветной пояс команды
	Build.cylinder(attack_root, shaft_r + 0.06, shaft_r + 0.06, 0.30, Vector3(0, 0.5 + shaft_h * 0.62, 0), trim, Vector3.ZERO, 20)
	# светлая полоса-кладка
	Build.cylinder(attack_root, shaft_r + 0.10, shaft_r + 0.10, 0.14, Vector3(0, 0.5 + shaft_h * 0.28, 0), STONE_LIGHT, Vector3.ZERO, 20)

	var top_y := 0.5 + shaft_h
	# площадка
	Build.cylinder(attack_root, shaft_r + 0.32, shaft_r + 0.22, 0.26, Vector3(0, top_y + 0.13, 0), STONE_DARK, Vector3.ZERO, 20)

	# зубцы по кругу
	var teeth := 10
	for i in teeth:
		var a := TAU * float(i) / float(teeth)
		var r := shaft_r + 0.22
		Build.box(attack_root, Vector3(0.30, 0.34, 0.30), Vector3(cos(a) * r, top_y + 0.42, sin(a) * r), STONE, Vector3(0, -rad_to_deg(a), 0))

	if king:
		# королевская: золотая корона и флаг
		Build.cylinder(attack_root, shaft_r * 0.55, shaft_r * 0.72, 0.55, Vector3(0, top_y + 0.68, 0), STONE_DARK, Vector3.ZERO, 16)
		for i in 5:
			var a := TAU * float(i) / 5.0
			Build.cone(attack_root, 0.14, 0.55, Vector3(cos(a) * 0.52, top_y + 1.15, sin(a) * 0.52), GOLD)
		Build.sphere(attack_root, 0.16, Vector3(0, top_y + 1.12, 0), GOLD)
		Build.capsule(attack_root, 0.05, 1.5, Vector3(0, top_y + 1.75, 0), Color(0.30, 0.20, 0.12))
		Build.box(attack_root, Vector3(0.80, 0.52, 0.05), Vector3(0.42, top_y + 2.15, 0), trim)
		Build.box(attack_root, Vector3(0.20, 0.20, 0.06), Vector3(0.42, top_y + 2.15, 0.04), GOLD)
	else:
		# крыша-конус и шпиль
		Build.cone(attack_root, shaft_r + 0.34, 1.55, Vector3(0, top_y + 1.0, 0), trim)
		Build.sphere(attack_root, 0.13, Vector3(0, top_y + 1.82, 0), GOLD)

	# дверь
	Build.cylinder(attack_root, 0.34, 0.34, 0.12, Vector3(0, 0.78, shaft_r * 0.86), DARK_HOLE, Vector3(90, 0, 0), 14)
	Build.box(attack_root, Vector3(0.60, 0.60, 0.12), Vector3(0, 0.50, shaft_r * 0.88), DARK_HOLE)
	# окна
	for sx in [-1.0, 1.0]:
		var a := 0.6 * float(sx)
		var wx := sin(a) * (shaft_r + 0.02)
		var wz := cos(a) * (shaft_r + 0.02)
		Build.box(attack_root, Vector3(0.22, 0.38, 0.12), Vector3(wx, 0.5 + shaft_h * 0.72, wz), DARK_HOLE, Vector3(0, rad_to_deg(a), 0))

	# знамя на груди башни
	var by := 0.5 + shaft_h * 0.42
	Build.box(attack_root, Vector3(0.12, 1.0, 0.62), Vector3(shaft_r * 0.93, by, 0.0), trim, Vector3.ZERO)
	Build.box(attack_root, Vector3(0.06, 0.30, 0.30), Vector3(shaft_r * 0.99, by + 0.08, 0.0), GOLD, Vector3.ZERO)

	# кольцо команды у подножия
	var ring_mat := Build.mat_glow(team_color.darkened(0.15), 0.5)
	var ring := Build.cylinder_m(attack_root, shaft_r + 0.52, shaft_r + 0.52, 0.06, Vector3(0, 0.05, 0), ring_mat, Vector3.ZERO, 28)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var bar_y: float = (top_y + (2.9 if king else 2.35)) * s
	_build_hp_bar(bar_w, bar_y, 0.2)
