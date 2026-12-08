extends Node3D
class_name Combatant

## Базовый боец: юнит, башня, что угодно с HP и атакой.

const BLUE := Color(0.20, 0.46, 1.0)
const RED := Color(1.0, 0.26, 0.22)

var game
var team: int = 0
var card_key: String = ""
var display_name: String = ""
var max_hp: float = 100.0
var hp: float = 100.0
var dmg: float = 10.0
var atk_range: float = 1.0
var atk_time: float = 1.0
var speed: float = 2.0
var radius: float = 0.45
var splash: float = 0.0
var ranged: bool = false
var projectile_kind: String = ""
var is_building: bool = false
var is_king: bool = false
var buildings_only: bool = false
var alive: bool = true

var attack_cd: float = 0.0
var retarget_cd: float = 0.0
var target: Node3D = null
var team_color: Color = BLUE

var body_root: Node3D
var attack_root: Node3D
var hp_root: Node3D
var hp_fill: MeshInstance3D
var hp_fill_mat: StandardMaterial3D
var hp_bar_w: float = 1.0
var hp_bar_h: float = 0.13
var walk_phase: float = 0.0
var bob_base: float = 0.0
var facing_y: float = 0.0
var hit_tween: Tween = null

func setup(p_game, p_team: int, p_card: String) -> void:
	game = p_game
	team = p_team
	card_key = p_card
	team_color = BLUE if team == 0 else RED
	var d: Dictionary = CardDB.get_card(p_card)
	display_name = String(d.get("name", "Юнит"))
	max_hp = float(d.get("hp", 300.0))
	hp = max_hp
	dmg = float(d.get("dmg", 20.0))
	speed = float(d.get("speed", 2.0))
	atk_range = float(d.get("atk_range", 1.0))
	atk_time = float(d.get("atk_time", 1.0))
	radius = float(d.get("radius", 0.4)) * 1.25
	splash = float(d.get("splash", 0.0))
	ranged = bool(d.get("ranged", false))
	projectile_kind = String(d.get("projectile", ""))
	buildings_only = bool(d.get("buildings_only", false))

func setup_tower(p_game, p_team: int, p_is_king: bool) -> void:
	game = p_game
	team = p_team
	is_building = true
	is_king = p_is_king
	card_key = "king" if p_is_king else "princess"
	team_color = BLUE if team == 0 else RED
	if p_is_king:
		display_name = "Королевская башня"
		max_hp = 3400.0
		dmg = 110.0
		atk_range = 7.0
		atk_time = 1.0
		radius = 1.3
	else:
		display_name = "Башня принцессы"
		max_hp = 2200.0
		dmg = 85.0
		atk_range = 7.8
		atk_time = 0.85
		radius = 1.0
	hp = max_hp
	speed = 0.0
	ranged = true
	projectile_kind = "cannon"

func _ready() -> void:
	if body_root == null:
		body_root = Node3D.new()
		body_root.name = "Body"
		add_child(body_root)
	if attack_root == null:
		attack_root = Node3D.new()
		attack_root.name = "AttackRoot"
		body_root.add_child(attack_root)

# ---------------------------------------------------------------- бой

func _physics_process(delta: float) -> void:
	if not alive:
		return
	if attack_cd > 0.0:
		attack_cd = maxf(0.0, attack_cd - delta)
	retarget_cd -= delta

	if target != null:
		if not is_instance_valid(target) or not target.alive:
			target = null
		elif not is_building and global_position.distance_to(target.global_position) > 12.0:
			target = null

	# Цель «залипает», пока жива и рядом — как в Clash Royale.
	if target == null and retarget_cd <= 0.0:
		retarget_cd = 0.35
		var t = game.find_target(self)
		if t != null:
			target = t

	var reach := atk_range + (float(target.radius) if target != null else 0.0)
	var dist_to_target := 9999.0
	if target != null:
		var flat: Vector3 = target.global_position - global_position
		flat.y = 0.0
		dist_to_target = flat.length()
		if dist_to_target > 0.01:
			_face_dir(flat)

	if is_building:
		if target != null and dist_to_target <= reach and attack_cd <= 0.0:
			_attack()
		return

	if target != null and dist_to_target <= reach:
		if attack_cd <= 0.0:
			_attack()
		_animate_idle(delta)
		return

	var goal: Vector3
	if target != null:
		goal = game.nav_goal(global_position, target.global_position)
	else:
		goal = game.default_goal(team, global_position)

	var move := goal - global_position
	move.y = 0.0
	if move.length() > 0.06:
		move = move.normalized()
		global_position += move * speed * delta
		_face_dir(move)
		walk_phase += delta * (2.2 + speed * 1.4)
		_animate_walk()
	else:
		_animate_idle(delta)

func _face_dir(dir: Vector3) -> void:
	if dir.length_squared() < 0.0001:
		return
	var wanted := atan2(dir.x, dir.z)
	facing_y = lerp_angle(rotation.y, wanted, 0.28)
	rotation.y = facing_y

func _animate_walk() -> void:
	if body_root == null:
		return
	body_root.position.y = bob_base + absf(sin(walk_phase)) * 0.12
	body_root.rotation.z = sin(walk_phase) * 0.07
	body_root.rotation.x = sin(walk_phase * 2.0) * 0.03

func _animate_idle(delta: float) -> void:
	if body_root == null:
		return
	walk_phase += delta
	body_root.position.y = bob_base + sin(walk_phase * 2.4) * 0.012
	body_root.rotation.z = lerpf(body_root.rotation.z, 0.0, 0.2)
	body_root.rotation.x = lerpf(body_root.rotation.x, 0.0, 0.2)

func _attack() -> void:
	if target == null or not is_instance_valid(target):
		return
	attack_cd = atk_time
	_play_attack_anim()
	if ranged:
		game.spawn_projectile(self, target, dmg, splash, projectile_kind)
	else:
		if target.alive:
			target.take_damage(dmg)
		if splash > 0.0:
			game.splash_damage(team, target.global_position, splash, dmg * 0.65, self)
		if game != null:
			game.sfx("hit", -16.0, randf_range(0.9, 1.18))
			if game.fx != null:
				game.fx.hit_spark(target.global_position + Vector3(0, 0.8, 0), team_color)

func _play_attack_anim() -> void:
	if attack_root == null:
		return
	var t := create_tween()
	t.set_ease(Tween.EASE_OUT)
	t.tween_property(attack_root, "scale", Vector3(1.16, 0.88, 1.16), 0.09)
	t.tween_property(attack_root, "scale", Vector3(1.0, 1.0, 1.0), 0.16)
	if is_building:
		var t2 := create_tween()
		t2.tween_property(attack_root, "position:z", -0.14, 0.06)
		t2.tween_property(attack_root, "position:z", 0.0, 0.12)

func take_damage(amount: float, _source = null) -> void:
	if not alive:
		return
	hp -= amount
	if game != null and game.fx != null and not is_building:
		game.fx.damage_number(global_position + Vector3(0, 1.9, 0), amount, team_color)
	if hp <= 0.0:
		hp = 0.0
		_update_hp_bar()
		die()
		return
	_update_hp_bar()
	_punch()
	if game != null:
		game.on_combatant_damaged(self)

func _punch() -> void:
	if attack_root == null:
		return
	if hit_tween != null and hit_tween.is_valid():
		hit_tween.kill()
	hit_tween = create_tween()
	hit_tween.tween_property(attack_root, "scale", Vector3(1.12, 0.9, 1.12), 0.05)
	hit_tween.tween_property(attack_root, "scale", Vector3(1.0, 1.0, 1.0), 0.12)

func die() -> void:
	if not alive:
		return
	alive = false
	target = null
	if game != null:
		game.on_combatant_died(self)
		if game.fx != null:
			game.fx.death_burst(global_position + Vector3(0, 0.7, 0), team_color, is_building)
		if not is_building:
			game.sfx("poof", -19.0, randf_range(0.9, 1.15))
	set_physics_process(false)
	var t := create_tween()
	t.set_ease(Tween.EASE_IN)
	t.tween_property(self, "scale", Vector3(0.02, 0.02, 0.02), 0.22)
	t.tween_callback(queue_free)

# ---------------------------------------------------------------- hp bar

func _build_hp_bar(width: float, y: float, height: float = 0.13) -> void:
	hp_bar_w = width
	hp_bar_h = height
	hp_root = Node3D.new()
	hp_root.position = Vector3(0, y, 0)
	add_child(hp_root)

	var border_mat := Build.mat_billboard(Color(0.02, 0.03, 0.05, 0.85))
	border_mat.render_priority = 1
	var border := Build.quad(hp_root, Vector2(width + 0.16, height + 0.16), Vector3.ZERO, border_mat)
	border.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	hp_fill_mat = Build.mat_billboard(team_color)
	hp_fill_mat.render_priority = 2
	hp_fill = Build.quad(hp_root, Vector2(width, height), Vector3.ZERO, hp_fill_mat)
	hp_fill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_update_hp_bar()

func _update_hp_bar() -> void:
	if hp_fill == null:
		return
	var r := clampf(hp / maxf(max_hp, 1.0), 0.0, 1.0)
	hp_fill.scale.x = maxf(r, 0.001)
	hp_fill.position.x = -hp_bar_w * (1.0 - r) * 0.5
	if hp_fill_mat != null:
		hp_fill_mat.albedo_color = Color(0.92, 0.24, 0.22).lerp(Color(0.36, 0.90, 0.42), r)

