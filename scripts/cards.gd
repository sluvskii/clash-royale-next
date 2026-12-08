extends RefCounted
class_name CardDB

## Все карты игры. Одна карта = один словарь с характеристиками и стилем модели.

const ORDER := [
	"knight", "archers", "goblins", "giant",
	"wizard", "skeletons", "musketeer", "fireball",
]

const DATA := {
	"knight": {
		"name": "Рыцарь", "short": "РЫЦ", "cost": 3, "kind": "unit",
		"hp": 720.0, "dmg": 95.0, "speed": 2.4, "atk_range": 0.95, "atk_time": 1.1,
		"radius": 0.45, "count": 1, "splash": 0.0, "ranged": false, "projectile": "",
		"buildings_only": false, "color": Color(0.42, 0.60, 0.95), "visual": "knight", "scale": 1.0,
	},
	"archers": {
		"name": "Лучницы", "short": "ЛУЧ", "cost": 3, "kind": "unit",
		"hp": 250.0, "dmg": 48.0, "speed": 2.2, "atk_range": 4.8, "atk_time": 1.1,
		"radius": 0.30, "count": 2, "splash": 0.0, "ranged": true, "projectile": "arrow",
		"buildings_only": false, "color": Color(0.45, 0.92, 0.66), "visual": "archer", "scale": 0.85,
	},
	"goblins": {
		"name": "Гоблины", "short": "ГОБ", "cost": 2, "kind": "unit",
		"hp": 210.0, "dmg": 58.0, "speed": 3.6, "atk_range": 0.85, "atk_time": 0.75,
		"radius": 0.28, "count": 3, "splash": 0.0, "ranged": false, "projectile": "",
		"buildings_only": false, "color": Color(0.52, 0.92, 0.34), "visual": "goblin", "scale": 0.78,
	},
	"giant": {
		"name": "Гигант", "short": "ГИГ", "cost": 5, "kind": "unit",
		"hp": 2100.0, "dmg": 140.0, "speed": 1.45, "atk_range": 1.1, "atk_time": 1.5,
		"radius": 0.70, "count": 1, "splash": 0.0, "ranged": false, "projectile": "",
		"buildings_only": true, "color": Color(0.95, 0.76, 0.44), "visual": "giant", "scale": 1.5,
	},
	"wizard": {
		"name": "Маг", "short": "МАГ", "cost": 5, "kind": "unit",
		"hp": 500.0, "dmg": 110.0, "speed": 2.0, "atk_range": 4.2, "atk_time": 1.4,
		"radius": 0.38, "count": 1, "splash": 1.6, "ranged": true, "projectile": "fire",
		"buildings_only": false, "color": Color(0.96, 0.55, 0.22), "visual": "wizard", "scale": 1.0,
	},
	"skeletons": {
		"name": "Скелеты", "short": "СКЕЛ", "cost": 1, "kind": "unit",
		"hp": 90.0, "dmg": 40.0, "speed": 3.1, "atk_range": 0.8, "atk_time": 0.7,
		"radius": 0.26, "count": 3, "splash": 0.0, "ranged": false, "projectile": "",
		"buildings_only": false, "color": Color(0.86, 0.89, 0.96), "visual": "skeleton", "scale": 0.74,
	},
	"musketeer": {
		"name": "Мушкетёр", "short": "МУШ", "cost": 4, "kind": "unit",
		"hp": 470.0, "dmg": 100.0, "speed": 2.0, "atk_range": 6.2, "atk_time": 1.2,
		"radius": 0.34, "count": 1, "splash": 0.0, "ranged": true, "projectile": "bullet",
		"buildings_only": false, "color": Color(0.58, 0.74, 1.0), "visual": "musketeer", "scale": 1.0,
	},
	"fireball": {
		"name": "Огн. шар", "short": "ОГОНЬ", "cost": 4, "kind": "spell",
		"hp": 0.0, "dmg": 330.0, "speed": 0.0, "atk_range": 0.0, "atk_time": 0.0,
		"radius": 2.4, "count": 1, "splash": 2.4, "ranged": false, "projectile": "",
		"buildings_only": false, "color": Color(1.0, 0.46, 0.20), "visual": "spell", "scale": 1.0,
	},
}

static func get_card(key: String) -> Dictionary:
	return DATA.get(key, DATA["knight"])

static func cost(key: String) -> int:
	return int(get_card(key).get("cost", 3))

static func make_deck() -> Array:
	var pool := ORDER.duplicate()
	var out := []
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	while pool.size() > 0:
		var i := rng.randi_range(0, pool.size() - 1)
		out.append(pool[i])
		pool.remove_at(i)
	return out
