extends Node3D

## Crown Rush — менеджер матча: мир, эликсир, рука карт, ИИ, условия победы.

const PLAYER := 0
const ENEMY := 1
const MATCH_TIME := 180.0
const ELIXIR_MAX := 10.0
const ELIXIR_RATE := 1.0 / 2.8

var arena: Arena
var fx: FX
var audio: GameAudio
var hud: GameHUD
var camera: Camera3D

var combatants: Array = []
var towers := [[], []]
var elixir := [5.0, 5.0]
var crowns := [0, 0]
var time_left := MATCH_TIME
var state := "menu"
var selected_card := -1

var hands := [[], []]
var nexts := ["", ""]
var cycles := [[], []]

var ai_timer := 2.0
var deploy_zone: MeshInstance3D
var zone_mat: ShaderMaterial
var rng := RandomNumberGenerator.new()
var match_id := 0

func _ready() -> void:
	rng.randomize()
	_build_world()
	arena = Arena.new()
	arena.game = self
	add_child(arena)
	arena.build()
	fx = FX.new()
	fx.camera = camera
	add_child(fx)
	audio = GameAudio.new()
	add_child(audio)
	hud = GameHUD.new()
	add_child(hud)
	hud.play_pressed.connect(_start_match)
	hud.restart_pressed.connect(_start_match)
	hud.card_selected.connect(_on_card_selected)
	_build_deploy_zone()
	_fit_camera()
	hud.show_menu()
	if OS.get_environment("CROWN_SHOTS") != "":
		_debug_capture()

# ================================================================== мир

func _build_world() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.07, 0.13, 0.32)
	sm.sky_horizon_color = Color(0.20, 0.32, 0.60)
	sm.ground_bottom_color = Color(0.05, 0.10, 0.09)
	sm.ground_horizon_color = Color(0.12, 0.20, 0.28)
	sm.sun_angle_max = 20.0
	sky.sky_material = sm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.fog_enabled = true
	env.fog_light_color = Color(0.10, 0.16, 0.24)
	env.fog_light_energy = 0.6
	env.fog_density = 0.010
	env.fog_sky_affect = 0.2
	env.adjustment_enabled = true
	env.adjustment_brightness = 1.02
	env.adjustment_contrast = 1.12
	env.adjustment_saturation = 1.10
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-64, -34, 0)
	sun.light_energy = 1.2
	sun.light_color = Color(1.0, 0.94, 0.84)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 70.0
	sun.shadow_bias = 0.04
	add_child(sun)

	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-30, 148, 0)
	fill.light_energy = 0.22
	fill.light_color = Color(0.42, 0.60, 1.0)
	add_child(fill)

	# мягкий фронтальный свет со стороны камеры — чтобы тёмные фасады читались
	var front := DirectionalLight3D.new()
	front.rotation_degrees = Vector3(-24, 12, 0)
	front.light_energy = 0.42
	front.light_color = Color(1.0, 0.92, 0.80)
	add_child(front)

	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 35.0
	camera.position = Vector3(0, 26, 23.3)
	camera.rotation_degrees = Vector3(-50, 0, 0)
	camera.current = true
	add_child(camera)
	_fit_camera()
	get_viewport().size_changed.connect(_fit_camera)

func _fit_camera() -> void:
	# держим арену целиком по ширине на любом соотношении сторон (iPhone 19.5:9 и т.п.)
	var vp := get_viewport().get_visible_rect().size
	var aspect := vp.x / maxf(vp.y, 1.0)
	camera.size = clampf(maxf(36.0, 17.6 / maxf(aspect, 0.2)), 36.0, 50.0)
	# компенсируем «съеденное» safe area, чтобы арена осталась по центру свободной зоны
	var shift_px := 0.0
	if hud != null:
		shift_px = (hud.top_inset - hud.bottom_inset) * 0.5
	var units := shift_px * camera.size / maxf(vp.y, 1.0)
	camera.position = Vector3(0, 26, 23.3) + camera.basis.y * units

func _build_deploy_zone() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(17.6, 8.8)
	var mi := MeshInstance3D.new()
	mi.mesh = plane
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;

uniform vec3 tint : source_color = vec3(0.42, 1.0, 0.62);
uniform float strength = 0.30;

void fragment() {
	vec2 uv = UV;
	float border = min(min(uv.x, 1.0 - uv.x), min(uv.y, 1.0 - uv.y));
	float edge = smoothstep(0.035, 0.0, border);
	float stripes = 0.5 + 0.5 * sin((uv.x + uv.y) * 54.0 - TIME * 1.6);
	ALBEDO = tint;
	ALPHA = strength * (0.45 + 0.30 * stripes) + edge * 0.6;
}
"""
	zone_mat = ShaderMaterial.new()
	zone_mat.shader = sh
	mi.material_override = zone_mat
	mi.position = Vector3(0, 0.14, 6.6)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	add_child(mi)
	deploy_zone = mi

# ================================================================== матч

func _start_match() -> void:
	match_id += 1
	_clear_board()
	state = "playing"
	time_left = MATCH_TIME
	elixir = [5.0, 5.0]
	crowns = [0, 0]
	selected_card = -1
	ai_timer = 2.5
	_spawn_towers()
	_setup_hands()
	hud.show_game()
	hud.set_timer(time_left)
	hud.set_crowns(0, 0)
	hud.set_elixir(5.0)
	_refresh_hand()
	fx.flash(Color(1, 1, 1), 0.35, 0.4)
	hud.set_hint("Тапни карту → тапни свою половину")

func _clear_board() -> void:
	for c in combatants:
		if is_instance_valid(c):
			c.queue_free()
	combatants.clear()
	towers = [[], []]
	for child in get_children():
		if child is Projectile:
			child.queue_free()

func _setup_hands() -> void:
	cycles = [CardDB.make_deck(), CardDB.make_deck()]
	hands = [[], []]
	nexts = ["", ""]
	for t in [PLAYER, ENEMY]:
		for i in 4:
			hands[t].append(cycles[t].pop_front())
		nexts[t] = String(cycles[t].pop_front())

func _spawn_towers() -> void:
	for team in [PLAYER, ENEMY]:
		var zs := 1.0 if team == PLAYER else -1.0
		for x in [-6.2, 6.2]:
			var t := Tower.new()
			t.setup_tower(self, team, false)
			t.build_tower(false, 1.45)
			t.position = Vector3(float(x), 0, 9.2 * zs)
			add_child(t)
			towers[team].append(t)
			combatants.append(t)
		var king := Tower.new()
		king.setup_tower(self, team, true)
		king.build_tower(true, 1.8)
		king.position = Vector3(0, 0, 11.3 * zs)
		add_child(king)
		towers[team].append(king)
		combatants.append(king)

func _process(delta: float) -> void:
	if state != "playing":
		return
	elixir[PLAYER] = minf(ELIXIR_MAX, elixir[PLAYER] + ELIXIR_RATE * delta)
	elixir[ENEMY] = minf(ELIXIR_MAX, elixir[ENEMY] + ELIXIR_RATE * delta)
	time_left -= delta
	if time_left <= 0.0:
		time_left = 0.0
		_finish_by_time()
		return
	_update_ai(delta)
	_separate()
	hud.set_elixir(elixir[PLAYER])
	hud.set_timer(time_left)
	hud.set_card_states(_hand_costs(), elixir[PLAYER])

func _hand_costs() -> Array:
	var out: Array = []
	for k in hands[PLAYER]:
		out.append(CardDB.cost(String(k)))
	return out

func _refresh_hand() -> void:
	hud.set_hand(hands[PLAYER], nexts[PLAYER])
	hud.set_elixir(elixir[PLAYER])
	hud.set_card_states(_hand_costs(), elixir[PLAYER])

func _separate() -> void:
	var n := combatants.size()
	for i in n:
		var a = combatants[i]
		if not is_instance_valid(a) or not a.alive or a.is_building:
			continue
		for j in range(i + 1, n):
			var b = combatants[j]
			if not is_instance_valid(b) or not b.alive or b.is_building:
				continue
			var d: Vector3 = a.global_position - b.global_position
			d.y = 0.0
			var min_d: float = (float(a.radius) + float(b.radius)) * 0.9
			var l := d.length()
			if l < min_d and l > 0.001:
				var push := d / l * (min_d - l) * 0.5
				a.global_position += push
				b.global_position -= push

# ================================================================== карты

func _on_card_selected(index: int) -> void:
	selected_card = index
	if index < 0:
		hud.set_hint("")
		if deploy_zone != null:
			deploy_zone.visible = false
		return
	var key := String(hands[PLAYER][index])
	var cost := CardDB.cost(key)
	if float(cost) > elixir[PLAYER]:
		hud.set_hint("Нужно %d эликсира" % cost)
		if deploy_zone != null:
			deploy_zone.visible = false
		return
	hud.set_hint("Тапни свою половину арены")
	if deploy_zone != null:
		deploy_zone.visible = not bool(CardDB.get_card(key).get("kind", "unit") == "spell")

func _unhandled_input(event: InputEvent) -> void:
	if state != "playing":
		return
	if event is InputEventScreenTouch and event.pressed:
		_on_tap(event.position)

func _on_tap(screen_pos: Vector2) -> void:
	if selected_card < 0:
		return
	if selected_card >= hands[PLAYER].size():
		return
	var key := String(hands[PLAYER][selected_card])
	var card: Dictionary = CardDB.get_card(key)
	var is_spell := String(card.get("kind", "unit")) == "spell"
	if not is_spell and float(CardDB.cost(key)) > elixir[PLAYER]:
		hud.set_hint("Нужно %d эликсира" % CardDB.cost(key))
		return
	var world := _screen_to_ground(screen_pos)
	var ok := arena.is_inside(world.x, world.z) if is_spell else arena.is_deployable(world.x, world.z, PLAYER)
	if not ok:
		hud.set_hint("Сюда бить нельзя" if is_spell else "Сюда ставить нельзя")
		return
	_play_card(PLAYER, selected_card, world)
	selected_card = -1
	hud.clear_selection()
	hud.set_hint("")
	if deploy_zone != null:
		deploy_zone.visible = false

func _screen_to_ground(screen_pos: Vector2) -> Vector3:
	var origin := camera.project_ray_origin(screen_pos)
	var dir := camera.project_ray_normal(screen_pos)
	if absf(dir.y) < 0.0001:
		return Vector3.ZERO
	var t := -origin.y / dir.y
	var p := origin + dir * t
	return p

func _play_card(team: int, index: int, pos: Vector3) -> void:
	if index < 0 or index >= hands[team].size():
		return
	var key := String(hands[team][index])
	var cost := float(CardDB.cost(key))
	if cost > elixir[team]:
		return
	elixir[team] -= cost
	var played := key
	hands[team][index] = nexts[team]
	nexts[team] = String(cycles[team].pop_front())
	cycles[team].push_back(played)

	var card: Dictionary = CardDB.get_card(key)
	if String(card.get("kind", "unit")) == "spell":
		_cast_spell(team, card, pos)
	else:
		_spawn_units(team, key, pos)

	if fx != null:
		fx.hit_spark(pos + Vector3(0, 0.3, 0), Color(0.9, 0.95, 1.0))
	sfx("deploy", -11.0, randf_range(0.95, 1.06))
	if team == PLAYER:
		_refresh_hand()

func _spawn_units(team: int, key: String, pos: Vector3) -> void:
	var card: Dictionary = CardDB.get_card(key)
	var count := int(card.get("count", 1))
	var visual := String(card.get("visual", "knight"))
	var scl := float(card.get("scale", 1.0))
	var col: Color = card.get("color", Color(0.4, 0.5, 0.9))
	var offsets := _formation(count)
	for i in count:
		var u := Unit.new()
		u.setup(self, team, key)
		u.build_body(visual, scl, 1.0, col)
		var off: Vector3 = offsets[i]
		var p := pos + off
		p.x = clampf(p.x, -Arena.HALF_W + 1.0, Arena.HALF_W - 1.0)
		p.z = clampf(p.z, -Arena.HALF_L + 1.0, Arena.HALF_L - 1.0)
		u.position = p
		add_child(u)
		combatants.append(u)
		var start := 0.15
		u.scale = Vector3(start, start * 0.4, start)
		var t := u.create_tween()
		t.tween_property(u, "scale", Vector3.ONE, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if fx != null:
			fx.hit_spark(p + Vector3(0, 0.2, 0), Color(0.85, 0.95, 1.0))
		sfx("spawn", -16.0, randf_range(0.92, 1.1))

func _formation(count: int) -> Array:
	var out: Array = []
	match count:
		1:
			out.append(Vector3(0, 0, 0))
		2:
			out.append(Vector3(-0.62, 0, 0))
			out.append(Vector3(0.62, 0, 0))
		3:
			out.append(Vector3(0, 0, 0.55))
			out.append(Vector3(-0.62, 0, -0.2))
			out.append(Vector3(0.62, 0, -0.2))
		_:
			for i in count:
				out.append(Vector3(randf_range(-0.7, 0.7), 0, randf_range(-0.7, 0.7)))
	return out

func _cast_spell(team: int, card: Dictionary, pos: Vector3) -> void:
	var dmg := float(card.get("dmg", 300.0))
	var radius := float(card.get("radius", 2.4))
	var kind_col := Color(1.0, 0.52, 0.16)
	var ball := Build.sphere(self, 0.52, pos + Vector3(6.0, 13.0, 2.0), kind_col)
	ball.material_override = Build.mat_glow(kind_col, 3.0)
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var t := create_tween()
	t.set_parallel(false)
	t.tween_property(ball, "position", pos + Vector3(0, 0.7, 0), 0.42).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.tween_callback(func() -> void:
		if is_instance_valid(ball):
			ball.queue_free()
		if fx != null:
			fx.explosion(pos + Vector3(0, 0.4, 0), kind_col, 1.7)
			fx.flash(Color(1.0, 0.72, 0.35), 0.22, 0.25)
		splash_damage(team, pos, radius, dmg, null)
	)

# ================================================================== бой

func spawn_projectile(src, target, dmg_in: float, splash_in: float, kind: String) -> void:
	if target == null or not is_instance_valid(target):
		return
	var p := Projectile.new()
	var h := 1.5 if src.is_building else 1.15
	var from: Vector3 = src.global_position + Vector3(0, h, 0)
	p.setup(self, from, target, dmg_in, splash_in, kind, int(src.team))
	add_child(p)
	sfx("shoot", -17.0, randf_range(0.9, 1.12))

func splash_damage(team: int, pos: Vector3, radius: float, dmg_in: float, exclude) -> void:
	var victims: Array = []
	for o in combatants:
		if not is_instance_valid(o) or not o.alive:
			continue
		if int(o.team) == team or o == exclude:
			continue
		if o.global_position.distance_to(pos) <= radius + float(o.radius):
			victims.append(o)
	for v in victims:
		if is_instance_valid(v) and v.alive:
			v.take_damage(dmg_in)

func find_target(c) -> Node3D:
	var best = null
	var best_score := INF
	var cpos: Vector3 = c.global_position
	var buildings_only := bool(c.buildings_only)
	for o in combatants:
		if not is_instance_valid(o) or not o.alive:
			continue
		if int(o.team) == int(c.team) or o == c:
			continue
		var d: float = cpos.distance_to(o.global_position)
		if d > 10.5:
			continue
		var score := d
		if buildings_only:
			if not o.is_building:
				continue
			score -= 4.0
		elif o.is_building:
			score += 1.5
		if score < best_score:
			best_score = score
			best = o
	return best

func default_goal(team: int, from: Vector3) -> Vector3:
	var tw = nearest_tower(1 - int(team), from)
	if tw != null and is_instance_valid(tw):
		return tw.global_position
	return Vector3(0, 0, -6.0 if int(team) == PLAYER else 6.0)

func nearest_tower(team: int, from: Vector3):
	var best = null
	var best_d := INF
	for t in towers[team]:
		if not is_instance_valid(t) or not t.alive:
			continue
		var d: float = from.distance_to(t.global_position)
		if d < best_d:
			best_d = d
			best = t
	return best

func sfx(key: String, volume_db: float = -12.0, pitch: float = 1.0) -> void:
	if audio != null:
		audio.play(key, volume_db, pitch)

func nav_goal(from: Vector3, to: Vector3) -> Vector3:
	if arena == null:
		return to
	return arena.route(from, to)

func on_combatant_damaged(c) -> void:
	if c.is_king and c.hp > 0.0:
		pass

func on_combatant_died(c) -> void:
	var was_building := bool(c.is_building)
	if was_building:
		# корона только за башню
		if int(c.team) == ENEMY:
			crowns[PLAYER] += 1
		else:
			crowns[ENEMY] += 1
	if was_building:
		sfx("boom", -5.0, 0.85)
	if fx != null:
		if was_building:
			fx.tower_explosion(c.global_position + Vector3(0, 1.6, 0), c.team_color)
		else:
			fx.death_burst(c.global_position + Vector3(0, 0.5, 0), c.team_color, false)
	if c.is_king:
		var won := int(c.team) == ENEMY
		crowns[PLAYER if won else ENEMY] = 3
		hud.set_crowns(crowns[PLAYER], crowns[ENEMY])
		_announce_finish(won)
		return
	if was_building:
		hud.set_crowns(crowns[PLAYER], crowns[ENEMY])
	combatants.erase(c)

func _announce_finish(won: bool) -> void:
	if state != "playing":
		return
	state = "ended"
	selected_card = -1
	if deploy_zone != null:
		deploy_zone.visible = false
	await get_tree().create_timer(0.85).timeout
	if state != "ended":
		return
	hud.show_end(won, crowns[PLAYER])
	sfx("coin" if won else "lose", -7.0)
	if fx != null:
		fx.flash(Color(1.0, 0.85, 0.4) if won else Color(0.5, 0.3, 0.9), 0.3, 0.5)

func _finish_by_time() -> void:
	var mine: int = crowns[PLAYER]
	var theirs: int = crowns[ENEMY]
	var draw := false
	if mine == theirs:
		var my_hp := _tower_hp(PLAYER)
		var their_hp := _tower_hp(ENEMY)
		if absf(my_hp - their_hp) < 1.0:
			draw = true
		else:
			_announce_finish(my_hp > their_hp)
			return
	else:
		_announce_finish(mine > theirs)
		return
	if draw:
		state = "ended"
		hud.show_end(false, crowns[PLAYER], true)

func _tower_hp(team: int) -> float:
	var sum := 0.0
	for t in towers[team]:
		if is_instance_valid(t) and t.alive:
			sum += t.hp
	return sum

# ================================================================== ИИ

func _update_ai(delta: float) -> void:
	ai_timer -= delta
	if ai_timer > 0.0:
		return
	ai_timer = rng.randf_range(0.9, 2.0)
	_ai_think()

func _ai_think() -> void:
	var affordable: Array = []
	for i in hands[ENEMY].size():
		if float(CardDB.cost(String(hands[ENEMY][i]))) <= elixir[ENEMY]:
			affordable.append(i)
	if affordable.is_empty():
		return

	var threats: Array = []
	for c in combatants:
		if is_instance_valid(c) and c.alive and int(c.team) == PLAYER and not c.is_building:
			if c.global_position.z < 1.0:
				threats.append(c)

	# дефенд
	if threats.size() > 0 and rng.randf() < 0.85:
		var target_threat = threats[0]
		for t in threats:
			if t.global_position.z < target_threat.global_position.z:
				target_threat = t
		var pick: int = _pick_card_index(affordable, true)
		var pos: Vector3 = target_threat.global_position + Vector3(0, 0, -2.2)
		pos.x = clampf(pos.x, -arena.HALF_W + 1.5, arena.HALF_W - 1.5)
		pos.z = clampf(pos.z, -arena.HALF_L + 1.5, -1.6)
		_play_card(ENEMY, pick, pos)
		return

	# атака
	if elixir[ENEMY] < 4.0:
		return
	var lane_x: float = -5.2 if rng.randf() < 0.5 else 5.2
	var weak = _weakest_player_tower(lane_x)
	if weak != null and is_instance_valid(weak):
		lane_x = clampf(weak.global_position.x, -7.0, 7.0)
		if absf(lane_x) < 2.0:
			lane_x = -5.2 if rng.randf() < 0.5 else 5.2
	var index: int = _pick_card_index(affordable, false)
	var key := String(hands[ENEMY][index])
	var card: Dictionary = CardDB.get_card(key)
	if String(card.get("kind", "unit")) == "spell":
		var tw = nearest_tower(PLAYER, Vector3(lane_x, 0, -4.0))
		if tw != null and is_instance_valid(tw):
			_play_card(ENEMY, index, tw.global_position + Vector3(0, 0, 1.0))
		return
	_play_card(ENEMY, index, Vector3(lane_x, 0, -6.5))

func _pick_card_index(affordable: Array, defensive: bool) -> int:
	var best := int(affordable[0])
	var best_val := -100.0
	for i in affordable:
		var idx := int(i)
		var card: Dictionary = CardDB.get_card(String(hands[ENEMY][idx]))
		var val := 0.0
		if defensive:
			val = float(card.get("dmg", 0.0)) + float(card.get("hp", 0.0)) * 0.3
			if String(card.get("kind", "unit")) == "spell":
				val += 200.0
		else:
			val = float(card.get("hp", 0.0)) * 0.5 + float(card.get("dmg", 0.0))
			if bool(card.get("buildings_only", false)):
				val += 300.0
		val += rng.randf_range(-80.0, 80.0)
		if val > best_val:
			best_val = val
			best = idx
	return best

func _weakest_player_tower(lane_x: float):
	var best = null
	var best_hp := INF
	for t in towers[PLAYER]:
		if not is_instance_valid(t) or not t.alive:
			continue
		if t.is_king:
			continue
		var penalty: float = absf(t.global_position.x - lane_x)
		var score: float = t.hp + penalty * 120.0
		if score < best_hp:
			best_hp = score
			best = t
	return best

# ================================================================== автоскриншоты (CI)

func _debug_capture() -> void:
	await get_tree().create_timer(0.9).timeout
	await _save_shot("01_menu")
	_start_match()
	await get_tree().create_timer(0.8).timeout
	elixir[PLAYER] = 10.0
	elixir[ENEMY] = 10.0
	_play_card(PLAYER, 0, Vector3(-4.6, 0, 6.4))
	_play_card(PLAYER, 1, Vector3(4.6, 0, 6.4))
	await get_tree().create_timer(2.6).timeout
	await _save_shot("02_battle")
	elixir[PLAYER] = 10.0
	_play_card(PLAYER, 0, Vector3(-4.6, 0, 3.2))
	_play_card(PLAYER, 2, Vector3(4.2, 0, 4.2))
	await get_tree().create_timer(3.2).timeout
	await _save_shot("03_battle")
	elixir[PLAYER] = 10.0
	hud.select_card(0)
	await get_tree().create_timer(0.5).timeout
	await _save_shot("04_deploy")
	hud.select_card(-1)
	_cast_spell(PLAYER, CardDB.get_card("fireball"), Vector3(0, 0, -8.4))
	await get_tree().create_timer(0.45).timeout
	await _save_shot("05_spell")
	await get_tree().create_timer(2.0).timeout
	hud.show_end(true, 2)
	await get_tree().create_timer(0.8).timeout
	await _save_shot("06_end")
	await get_tree().create_timer(0.2).timeout
	get_tree().quit()

func _save_shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var sub := OS.get_environment("CROWN_SHOTS_DIR")
	if sub == "":
		sub = "shots"
	var dir := ProjectSettings.globalize_path("res://" + sub)
	DirAccess.make_dir_recursive_absolute(dir)
	var err := img.save_png(dir.path_join(shot_name + ".png"))
	print("SHOT ", shot_name, " err=", err)
