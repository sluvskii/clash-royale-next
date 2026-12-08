extends Node3D
class_name Projectile

## Снаряды: стрелы, пули, ядра, фаерболы.

var game
var team: int = 0
var dmg: float = 10.0
var splash: float = 0.0
var kind: String = "arrow"
var speed: float = 16.0
var target: Node3D = null
var dest: Vector3 = Vector3.ZERO
var life: float = 4.0
var done: bool = false

func setup(p_game, from_pos: Vector3, p_target: Node3D, p_dmg: float, p_splash: float, p_kind: String, p_team: int) -> void:
	game = p_game
	target = p_target
	dmg = p_dmg
	splash = p_splash
	kind = p_kind
	team = p_team
	position = from_pos
	dest = target.global_position + Vector3(0, 0.8, 0) if target != null else from_pos
	match kind:
		"arrow": speed = 18.0
		"bullet": speed = 30.0
		"cannon": speed = 14.0
		"fire": speed = 12.0
		_: speed = 18.0
	_build_visual()

func _build_visual() -> void:
	match kind:
		"arrow":
			Build.box(self, Vector3(0.05, 0.05, 0.62), Vector3.ZERO, Color(0.95, 0.92, 0.82))
			Build.box(self, Vector3(0.16, 0.16, 0.12), Vector3(0, 0, 0.3), Color(0.95, 0.35, 0.3))
			Build.box(self, Vector3(0.05, 0.05, 0.14), Vector3(0, 0, -0.34), Color(0.85, 0.86, 0.9))
		"bullet":
			Build.sphere(self, 0.09, Vector3.ZERO, Color(1.0, 0.9, 0.5))
		"cannon":
			Build.sphere(self, 0.16, Vector3.ZERO, Color(0.35, 0.36, 0.42))
		"fire":
			var s := Build.sphere(self, 0.24, Vector3.ZERO, Color(1.0, 0.55, 0.15))
			s.material_override = Build.mat_glow(Color(1.0, 0.55, 0.15), 3.0)
			var halo := Build.sphere(self, 0.38, Vector3.ZERO, Color(1.0, 0.35, 0.1))
			var m := Build.mat_glow(Color(1.0, 0.4, 0.12), 2.0)
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.albedo_color = Color(1.0, 0.4, 0.12, 0.35)
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			halo.material_override = m
		_:
			Build.sphere(self, 0.1, Vector3.ZERO, Color(1, 1, 1))

func _physics_process(delta: float) -> void:
	if done:
		return
	life -= delta
	if life <= 0.0:
		_explode()
		return
	if target != null and is_instance_valid(target) and target.alive:
		dest = target.global_position + Vector3(0, 0.8, 0)
	var to := dest - global_position
	var dist := to.length()
	if dist < 0.35:
		_explode()
		return
	to = to.normalized()
	global_position += to * speed * delta
	if kind == "arrow" or kind == "cannon" or kind == "bullet":
		look_at(global_position + to, Vector3.UP)
		if kind == "cannon":
			rotation.x += delta * 6.0

func _explode() -> void:
	if done:
		return
	done = true
	var pos := global_position
	if target != null and is_instance_valid(target) and target.alive:
		if splash > 0.0:
			game.splash_damage(team, dest, splash, dmg, null)
			target.take_damage(dmg * 0.75)
		else:
			target.take_damage(dmg)
	else:
		if splash > 0.0:
			game.splash_damage(team, dest, splash, dmg, null)
	if game != null:
		if kind == "fire" or kind == "cannon":
			game.sfx("boom", -19.0, randf_range(0.95, 1.1))
		else:
			game.sfx("hit", -21.0, randf_range(1.0, 1.2))
	if game != null and game.fx != null:
		var c := Color(1.0, 0.6, 0.2)
		if kind == "arrow" or kind == "bullet":
			c = Color(0.95, 0.95, 1.0)
		game.fx.hit_spark(pos, c)
		if kind == "fire" or kind == "cannon":
			game.fx.explosion(pos, c, 0.8 if kind == "fire" else 1.0)
	queue_free()
