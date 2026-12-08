extends Combatant
class_name Unit

## Модели юнитов строятся кодом: чиби-персонажи с оружием, шлемами и плащами.

var head_h: float = 1.8

const SKIN := Color(0.98, 0.80, 0.64)
const SKIN_DARK := Color(0.88, 0.68, 0.52)
const STEEL := Color(0.72, 0.76, 0.84)
const WOOD := Color(0.46, 0.30, 0.16)
const BONE := Color(0.94, 0.94, 0.88)

func build_body(visual: String, scale_mul: float, bar_w: float, card_color: Color) -> void:
	body_root = Node3D.new()
	body_root.name = "Body"
	add_child(body_root)
	attack_root = Node3D.new()
	attack_root.name = "AttackRoot"
	body_root.add_child(attack_root)
	var total := scale_mul * 1.55
	body_root.scale = Vector3.ONE * total

	# кольцо команды — сразу видно, чей юнит
	var ring_mat := Build.mat_flat(team_color)
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_mat.albedo_color = Color(team_color.r, team_color.g, team_color.b, 0.48)
	var ring := Build.cylinder_m(self, 0.46 * total, 0.46 * total, 0.03, Vector3(0, 0.035, 0), ring_mat, Vector3.ZERO, 18)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bob_base = 0.0
	var accent: Color = team_color.lerp(card_color, 0.18)
	match visual:
		"archer": _archer(accent)
		"goblin": _goblin()
		"giant": _giant(accent)
		"wizard": _wizard()
		"skeleton": _skeleton()
		"musketeer": _musketeer(accent)
		_: _knight(accent)
	_build_hp_bar(bar_w, (head_h + 0.22) * total, 0.13)

# ------------------------------------------------------------------ общие части

func _legs(color: Color) -> void:
	Build.box(attack_root, Vector3(0.16, 0.34, 0.18), Vector3(-0.13, 0.17, 0), color)
	Build.box(attack_root, Vector3(0.16, 0.34, 0.18), Vector3(0.13, 0.17, 0), color)
	Build.box(attack_root, Vector3(0.19, 0.1, 0.26), Vector3(-0.13, 0.05, 0.03), Color(0.18, 0.16, 0.16))
	Build.box(attack_root, Vector3(0.19, 0.1, 0.26), Vector3(0.13, 0.05, 0.03), Color(0.18, 0.16, 0.16))

func _torso(color: Color, w: float = 0.5) -> void:
	Build.capsule(attack_root, w * 0.62, 0.78, Vector3(0, 0.72, 0), color)

func _head(skin: Color = SKIN, r: float = 0.27) -> void:
	Build.sphere(attack_root, r, Vector3(0, 1.28, 0), skin)
	# глаза
	Build.sphere(attack_root, r * 0.17, Vector3(-r * 0.36, 1.32, r * 0.86), Color(0.06, 0.06, 0.1))
	Build.sphere(attack_root, r * 0.17, Vector3(r * 0.36, 1.32, r * 0.86), Color(0.06, 0.06, 0.1))
	# блики в глазах
	Build.sphere(attack_root, r * 0.06, Vector3(-r * 0.32, 1.36, r * 0.99), Color(1, 1, 1))
	Build.sphere(attack_root, r * 0.06, Vector3(r * 0.40, 1.36, r * 0.99), Color(1, 1, 1))

func _shoulders(color: Color, r: float = 0.17) -> void:
	Build.sphere(attack_root, r, Vector3(-0.35, 1.02, 0), color)
	Build.sphere(attack_root, r, Vector3(0.35, 1.02, 0), color)

func _sword(pos: Vector3, rot: Vector3, length: float = 0.78) -> void:
	Build.box(attack_root, Vector3(0.09, length, 0.07), pos + Vector3(0, length * 0.5, 0), STEEL, rot)
	Build.box(attack_root, Vector3(0.26, 0.07, 0.09), pos + Vector3(0, 0.02, 0), Color(0.85, 0.7, 0.25), rot)
	Build.capsule(attack_root, 0.05, 0.16, pos - Vector3(0, 0.09, 0), WOOD, rot)

func _staff(pos: Vector3, orb_color: Color) -> void:
	Build.capsule(attack_root, 0.045, 1.35, pos, WOOD)
	var orb := Build.sphere(attack_root, 0.14, pos + Vector3(0, 0.72, 0), orb_color)
	orb.material_override = Build.mat_glow(orb_color, 2.2)

# ------------------------------------------------------------------ персонажи

func _knight(accent: Color) -> void:
	head_h = 1.85
	_legs(Color(0.28, 0.30, 0.40))
	_torso(accent, 0.56)
	_head()
	# шлем
	Build.sphere(attack_root, 0.29, Vector3(0, 1.36, 0), accent)
	Build.box(attack_root, Vector3(0.1, 0.06, 0.42), Vector3(0, 1.36, 0.1), Color(0.2, 0.22, 0.28))
	Build.cone(attack_root, 0.1, 0.34, Vector3(0, 1.68, 0), Color(0.95, 0.3, 0.28))
	_shoulders(accent)
	# щит
	Build.box(attack_root, Vector3(0.08, 0.52, 0.42), Vector3(-0.42, 0.86, 0.06), Color(0.86, 0.7, 0.3))
	_sword(Vector3(0.42, 0.82, 0.1), Vector3(0, 0, -12))

func _archer(accent: Color) -> void:
	head_h = 1.87
	_legs(Color(0.24, 0.36, 0.26))
	_torso(accent, 0.46)
	_head(Color(0.99, 0.82, 0.68), 0.24)
	# капюшон
	Build.cone(attack_root, 0.27, 0.42, Vector3(0, 1.52, -0.03), Color(0.16, 0.44, 0.29))
	Build.cone(attack_root, 0.14, 0.26, Vector3(0, 1.74, -0.07), Color(0.20, 0.52, 0.33))
	_shoulders(accent, 0.13)
	# лук
	Build.box(attack_root, Vector3(0.05, 0.72, 0.06), Vector3(0.38, 1.02, 0.12), WOOD, Vector3(0, 0, -18))
	Build.box(attack_root, Vector3(0.04, 0.55, 0.04), Vector3(0.46, 1.02, 0.16), Color(0.95, 0.92, 0.82), Vector3(0, 0, -8))
	# колчан
	Build.cylinder(attack_root, 0.1, 0.1, 0.42, Vector3(-0.26, 1.02, -0.24), Color(0.42, 0.26, 0.14), Vector3(20, 0, 0))
	Build.box(attack_root, Vector3(0.03, 0.26, 0.03), Vector3(-0.26, 1.3, -0.3), Color(0.95, 0.3, 0.28))

func _goblin() -> void:
	head_h = 1.40
	var skin := Color(0.38, 0.70, 0.22)
	_legs(Color(0.28, 0.24, 0.20))
	Build.capsule(attack_root, 0.28, 0.6, Vector3(0, 0.62, 0), Color(0.55, 0.32, 0.18))
	Build.sphere(attack_root, 0.27, Vector3(0, 1.1, 0.02), skin)
	# уши
	Build.cone(attack_root, 0.11, 0.34, Vector3(-0.3, 1.18, -0.02), skin, Vector3(0, 0, 72))
	Build.cone(attack_root, 0.11, 0.34, Vector3(0.3, 1.18, -0.02), skin, Vector3(0, 0, -72))
	# глаза
	Build.sphere(attack_root, 0.055, Vector3(-0.1, 1.14, 0.24), Color(1, 0.95, 0.2))
	Build.sphere(attack_root, 0.055, Vector3(0.1, 1.14, 0.24), Color(1, 0.95, 0.2))
	Build.sphere(attack_root, 0.03, Vector3(0, 0.99, 0.25), Color(0.35, 0.12, 0.12))
	# кинжал
	Build.box(attack_root, Vector3(0.06, 0.36, 0.05), Vector3(0.3, 0.78, 0.1), STEEL, Vector3(0, 0, -25))
	Build.capsule(attack_root, 0.045, 0.14, Vector3(0.22, 0.6, 0.06), WOOD)
	# набедренная повязка
	Build.cylinder(attack_root, 0.3, 0.31, 0.12, Vector3(0, 0.36, 0), Color(0.72, 0.28, 0.22))

func _giant(accent: Color) -> void:
	head_h = 1.85
	_legs(Color(0.42, 0.30, 0.20))
	Build.capsule(attack_root, 0.46, 0.95, Vector3(0, 0.86, 0), Color(0.86, 0.62, 0.40))
	_belt(Color(0.35, 0.28, 0.22))
	Build.sphere(attack_root, 0.32, Vector3(0, 1.5, 0.02), Color(0.92, 0.70, 0.48))
	# борода
	Build.cone(attack_root, 0.26, 0.5, Vector3(0, 1.28, 0.16), Color(0.72, 0.38, 0.16), Vector3(180, 0, 0))
	# глаза
	Build.sphere(attack_root, 0.06, Vector3(-0.12, 1.55, 0.28), Color(0.1, 0.1, 0.12))
	Build.sphere(attack_root, 0.06, Vector3(0.12, 1.55, 0.28), Color(0.1, 0.1, 0.12))
	# кулаки
	Build.sphere(attack_root, 0.22, Vector3(-0.52, 0.72, 0.06), Color(0.86, 0.62, 0.40))
	Build.sphere(attack_root, 0.22, Vector3(0.52, 0.72, 0.06), Color(0.86, 0.62, 0.40))
	# наплечники
	Build.sphere(attack_root, 0.22, Vector3(-0.42, 1.2, 0), accent)
	Build.sphere(attack_root, 0.22, Vector3(0.42, 1.2, 0), accent)

func _belt(color: Color) -> void:
	Build.cylinder(attack_root, 0.47, 0.47, 0.14, Vector3(0, 0.55, 0), color)
	Build.box(attack_root, Vector3(0.16, 0.16, 0.06), Vector3(0, 0.55, 0.44), Color(0.9, 0.75, 0.28))

func _wizard() -> void:
	head_h = 2.05
	var robe := Color(0.30, 0.34, 0.72)
	# мантия
	Build.cylinder(attack_root, 0.26, 0.5, 0.95, Vector3(0, 0.48, 0), robe)
	Build.cylinder(attack_root, 0.5, 0.52, 0.1, Vector3(0, 0.06, 0), robe)
	_head(Color(0.99, 0.84, 0.70), 0.25)
	# остроконечная шляпа
	Build.cylinder(attack_root, 0.34, 0.34, 0.06, Vector3(0, 1.46, 0), Color(0.22, 0.24, 0.55))
	Build.cone(attack_root, 0.3, 0.62, Vector3(0, 1.78, -0.02), Color(0.26, 0.28, 0.62))
	Build.box(attack_root, Vector3(0.62, 0.09, 0.62), Vector3(0, 1.5, 0), Color(0.95, 0.78, 0.28))
	# борода
	Build.cone(attack_root, 0.2, 0.42, Vector3(0, 1.06, 0.18), Color(0.94, 0.94, 0.96), Vector3(180, 0, 0))
	_staff(Vector3(0.36, 0.75, 0.14), Color(0.4, 0.85, 1.0))
	_shoulders(Color(0.26, 0.28, 0.62), 0.14)

func _skeleton() -> void:
	head_h = 1.28
	# рёбра
	Build.capsule(attack_root, 0.18, 0.5, Vector3(0, 0.62, 0), BONE)
	for i in 3:
		Build.box(attack_root, Vector3(0.34, 0.05, 0.2), Vector3(0, 0.5 + i * 0.13, 0.02), BONE)
	Build.box(attack_root, Vector3(0.1, 0.3, 0.1), Vector3(-0.09, 0.16, 0), BONE)
	Build.box(attack_root, Vector3(0.1, 0.3, 0.1), Vector3(0.09, 0.16, 0), BONE)
	# череп
	Build.sphere(attack_root, 0.22, Vector3(0, 1.02, 0), BONE)
	Build.box(attack_root, Vector3(0.28, 0.12, 0.24), Vector3(0, 0.9, 0.06), BONE)
	Build.sphere(attack_root, 0.06, Vector3(-0.08, 1.05, 0.19), Color(0.1, 0.1, 0.14))
	Build.sphere(attack_root, 0.06, Vector3(0.08, 1.05, 0.19), Color(0.1, 0.1, 0.14))
	# костяной меч
	Build.box(attack_root, Vector3(0.05, 0.42, 0.04), Vector3(0.28, 0.62, 0.1), BONE, Vector3(0, 0, -20))

func _musketeer(accent: Color) -> void:
	head_h = 1.62
	_legs(Color(0.26, 0.28, 0.38))
	_torso(accent, 0.48)
	_head(Color(0.99, 0.84, 0.70), 0.25)
	# шляпа
	Build.cylinder(attack_root, 0.26, 0.28, 0.14, Vector3(0, 1.5, 0), Color(0.20, 0.22, 0.30))
	Build.cylinder(attack_root, 0.42, 0.42, 0.05, Vector3(0, 1.44, 0), Color(0.16, 0.18, 0.26))
	Build.box(attack_root, Vector3(0.3, 0.14, 0.05), Vector3(0.22, 1.5, 0.2), Color(0.95, 0.80, 0.3), Vector3(0, 0, -14))
	_shoulders(accent, 0.14)
	# мушкет
	Build.box(attack_root, Vector3(0.1, 0.1, 1.05), Vector3(0.34, 0.95, 0.24), Color(0.30, 0.22, 0.16))
	Build.box(attack_root, Vector3(0.07, 0.07, 0.7), Vector3(0.34, 1.0, 0.5), STEEL)
	Build.box(attack_root, Vector3(0.06, 0.18, 0.3), Vector3(0.34, 0.86, -0.18), WOOD)
	# патронташ
	Build.box(attack_root, Vector3(0.42, 0.1, 0.1), Vector3(0, 0.86, 0.24), Color(0.35, 0.24, 0.16))
