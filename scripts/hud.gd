extends CanvasLayer
class_name GameHUD

## Весь интерфейс: верхняя панель, эликсир, карты, экраны старта и финала.

signal card_selected(index: int)
signal play_pressed
signal restart_pressed

const CARD_W := 148.0
const CARD_H := 168.0
const GOLD := Color(0.99, 0.80, 0.30)
const GOLD_DEEP := Color(0.86, 0.58, 0.14)
const PANEL_BG := Color(0.08, 0.10, 0.19, 0.94)
const ELIXIR := Color(0.80, 0.32, 0.98)

var root: Control
var game_root: Control
var top_bar: PanelContainer
var timer_label: Label
var elixir_bar: ProgressBar
var elixir_label: Label
var next_label: Label
var hint_label: Label
var hint_pill: PanelContainer
var card_buttons: Array = []
var card_art: Array = []
var card_cost_labels: Array = []
var card_name_labels: Array = []
var card_short_labels: Array = []
var player_crowns: Array = []
var enemy_crowns: Array = []
var enemy_name: Label
var menu_root: Control
var end_root: Control
var end_title: Label
var end_sub: Label
var end_crown_row: HBoxContainer
var selected_index: int = -1
var top_inset: float = 0.0
var bottom_inset: float = 0.0
var bottom_box: VBoxContainer
var _base_top := 12.0
var _base_bottom := -14.0

func _ready() -> void:
	layer = 10
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	game_root = Control.new()
	game_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	game_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(game_root)

	_build_top()
	_build_bottom()
	_build_menu()
	_build_end()
	_apply_safe_area()
	get_viewport().size_changed.connect(_apply_safe_area)

# ================================================================== стили

func _sb(bg: Color, radius: int = 18, border: int = 0, border_col: Color = Color(0, 0, 0, 0), pad: int = 14) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.corner_radius_top_left = radius
	s.corner_radius_top_right = radius
	s.corner_radius_bottom_left = radius
	s.corner_radius_bottom_right = radius
	if border > 0:
		s.border_width_left = border
		s.border_width_top = border
		s.border_width_right = border
		s.border_width_bottom = border
		s.border_color = border_col
	s.content_margin_left = pad
	s.content_margin_right = pad
	s.content_margin_top = pad
	s.content_margin_bottom = pad
	return s

func _label(text: String, size: int, color: Color = Color.WHITE, outline: int = 0, title_font: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	var f: Font = UIFont.title() if title_font else UIFont.body()
	if f != null:
		l.add_theme_font_override("font", f)
	l.add_theme_color_override("font_color", color)
	if outline > 0:
		l.add_theme_color_override("font_outline_color", Color(0.03, 0.04, 0.08, 0.95))
		l.add_theme_constant_override("outline_size", outline)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _crown(size: float) -> CrownIcon:
	var c := CrownIcon.new()
	c.custom_minimum_size = Vector2(size, size * 0.8)
	return c

# ================================================================== верх

func _build_top() -> void:
	top_bar = PanelContainer.new()
	top_bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_left = 14
	top_bar.offset_right = -14
	top_bar.offset_top = 12
	top_bar.offset_bottom = 98
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := _sb(PANEL_BG, 20, 2, Color(0.28, 0.34, 0.55, 0.7), 10)
	top_bar.add_theme_stylebox_override("panel", sb)
	game_root.add_child(top_bar)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(hb)

	# враг
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(left)
	enemy_name = _label("БОТ · АРЕНА 1", 21, Color(1.0, 0.66, 0.62), 7)
	left.add_child(enemy_name)
	var er := HBoxContainer.new()
	er.add_theme_constant_override("separation", 2)
	er.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.add_child(er)
	for i in 3:
		var c := _crown(26)
		c.tint = Color(1.0, 0.55, 0.5)
		er.add_child(c)
		enemy_crowns.append(c)

	# таймер
	var mid := VBoxContainer.new()
	mid.custom_minimum_size = Vector2(140, 0)
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(mid)
	var tl := _label("ТАЙМЕР", 14, Color(0.72, 0.78, 0.95), 0)
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mid.add_child(tl)
	timer_label = _label("3:00", 48, Color.WHITE, 11, true)
	timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mid.add_child(timer_label)

	# игрок
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(right)
	var pname := _label("ВЫ", 21, Color(0.66, 0.88, 1.0), 7)
	pname.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right.add_child(pname)
	var pr := HBoxContainer.new()
	pr.alignment = BoxContainer.ALIGNMENT_END
	pr.add_theme_constant_override("separation", 2)
	pr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.add_child(pr)
	for i in 3:
		var c := _crown(26)
		c.tint = GOLD
		pr.add_child(c)
		player_crowns.append(c)

	# подсказка: пилюля по центру под верхней панелью
	hint_pill = PanelContainer.new()
	hint_pill.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	hint_pill.offset_left = 150
	hint_pill.offset_right = -150
	hint_pill.offset_top = 104
	hint_pill.offset_bottom = 152
	hint_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_pill.add_theme_stylebox_override("panel", _sb(Color(0.05, 0.06, 0.12, 0.82), 24, 2, Color(0.99, 0.80, 0.30, 0.55), 6))
	hint_pill.visible = false
	game_root.add_child(hint_pill)
	hint_label = _label("", 21, GOLD, 7)
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint_pill.add_child(hint_label)

# ================================================================== низ

func _build_bottom() -> void:
	var bottom := VBoxContainer.new()
	bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_left = 14
	bottom.offset_right = -14
	bottom.offset_top = -280
	bottom.offset_bottom = -14
	bottom.add_theme_constant_override("separation", 8)
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	game_root.add_child(bottom)
	bottom_box = bottom

	next_label = _label("Далее: —", 18, Color(0.78, 0.84, 1.0), 6)
	next_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	bottom.add_child(next_label)

	# эликсир
	var erow := HBoxContainer.new()
	erow.add_theme_constant_override("separation", 10)
	erow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_child(erow)

	var drop := Panel.new()
	drop.custom_minimum_size = Vector2(34, 34)
	var drop_sb := _sb(ELIXIR, 999, 2, Color(0.42, 0.12, 0.55), 0)
	drop.add_theme_stylebox_override("panel", drop_sb)
	drop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	erow.add_child(drop)

	elixir_bar = ProgressBar.new()
	elixir_bar.min_value = 0.0
	elixir_bar.max_value = 10.0
	elixir_bar.value = 5.0
	elixir_bar.show_percentage = false
	elixir_bar.custom_minimum_size = Vector2(0, 34)
	elixir_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	elixir_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	elixir_bar.add_theme_stylebox_override("background", _sb(Color(0.07, 0.07, 0.13), 16, 2, Color(0.24, 0.20, 0.36), 0))
	elixir_bar.add_theme_stylebox_override("fill", _sb(ELIXIR, 16, 0, Color(0, 0, 0, 0), 0))
	erow.add_child(elixir_bar)

	elixir_label = _label("5", 34, Color(1.0, 0.86, 1.0), 9, true)
	elixir_label.custom_minimum_size = Vector2(44, 0)
	elixir_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	erow.add_child(elixir_label)

	# рука
	var hand := HBoxContainer.new()
	hand.alignment = BoxContainer.ALIGNMENT_CENTER
	hand.add_theme_constant_override("separation", 8)
	hand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_child(hand)

	for i in 4:
		var b := _make_card(i)
		hand.add_child(b)
		card_buttons.append(b)

func _make_card(index: int) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(CARD_W, CARD_H)
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	var normal := _sb(Color(0.13, 0.15, 0.26, 0.96), 16, 3, Color(0.30, 0.35, 0.55), 0)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", normal)
	b.add_theme_stylebox_override("pressed", normal)
	b.add_theme_stylebox_override("disabled", normal)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.pressed.connect(_on_card_pressed.bind(index))

	var art := Panel.new()
	art.set_anchors_preset(Control.PRESET_TOP_WIDE)
	art.offset_left = 7
	art.offset_right = -7
	art.offset_top = 7
	art.offset_bottom = 104
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var art_sb := _sb(Color(0.35, 0.45, 0.75), 12, 0, Color(0, 0, 0, 0), 0)
	art.add_theme_stylebox_override("panel", art_sb)
	b.add_child(art)
	card_art.append(art)

	var short := _label("", 34, Color(1, 1, 1, 0.96), 12, true)
	short.set_anchors_preset(Control.PRESET_FULL_RECT)
	short.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	short.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	art.add_child(short)
	card_short_labels.append(short)

	var name := _label("", 17, Color(0.92, 0.95, 1.0), 6)
	name.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	name.offset_left = 6
	name.offset_right = -6
	name.offset_top = -62
	name.offset_bottom = -8
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_child(name)
	card_name_labels.append(name)

	var badge := Panel.new()
	badge.set_anchors_preset(Control.PRESET_TOP_LEFT)
	badge.offset_left = 8
	badge.offset_top = 8
	badge.offset_right = 46
	badge.offset_bottom = 46
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_theme_stylebox_override("panel", _sb(ELIXIR, 999, 3, Color(0.30, 0.08, 0.42), 0))
	b.add_child(badge)
	var cl := _label("3", 26, Color.WHITE, 9, true)
	cl.set_anchors_preset(Control.PRESET_FULL_RECT)
	cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.add_child(cl)
	card_cost_labels.append(cl)

	var locked := Panel.new()
	locked.set_anchors_preset(Control.PRESET_FULL_RECT)
	locked.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lock_sb := _sb(Color(0.03, 0.04, 0.08, 0.32), 16, 0, Color(0, 0, 0, 0), 0)
	locked.add_theme_stylebox_override("panel", lock_sb)
	locked.visible = false
	b.add_child(locked)
	b.set_meta("locked", locked)

	return b

# ================================================================== меню

func _build_menu() -> void:
	menu_root = Control.new()
	menu_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu_root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(menu_root)

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.03, 0.05, 0.12, 0.55)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_root.add_child(bg)

	# декоративные полосы
	var band := ColorRect.new()
	band.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	band.color = Color(0.02, 0.03, 0.08, 0.45)
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_root.add_child(band)

	var stripe := ColorRect.new()
	stripe.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	stripe.offset_bottom = 8
	stripe.offset_top = 0
	stripe.color = GOLD
	stripe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_root.add_child(stripe)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_root.add_child(center)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 6)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(vb)

	var crown_row := HBoxContainer.new()
	crown_row.alignment = BoxContainer.ALIGNMENT_CENTER
	crown_row.add_theme_constant_override("separation", 6)
	crown_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(crown_row)
	for i in 3:
		var c := _crown(52)
		c.tint = GOLD
		c.set_filled(true)
		crown_row.add_child(c)

	var t1 := _label("CROWN", 86, GOLD, 18, true)
	t1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t1)
	var t2 := _label("RUSH", 122, Color(1.0, 0.95, 0.82), 22, true)
	t2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t2)
	var sub := _label("3D АРЕНА-БАТТЛЕР · 1 НА 1", 23, Color(0.72, 0.80, 1.0), 7)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(sub)

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 44)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(gap)

	var play := _big_button("В БОЙ", Color(0.20, 0.72, 0.38), Color(0.34, 0.95, 0.52))
	play.pressed.connect(func() -> void: play_pressed.emit())
	vb.add_child(play)

	var gap2 := Control.new()
	gap2.custom_minimum_size = Vector2(0, 22)
	gap2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(gap2)

	var tip := _label("Выбери карту внизу и тапни свою половину арены", 19, Color(0.72, 0.78, 0.92), 5)
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.custom_minimum_size = Vector2(520, 0)
	vb.add_child(tip)

	var pulse := create_tween()
	pulse.set_loops()
	pulse.tween_property(t2, "scale", Vector2(1.04, 1.04), 1.2).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	pulse.tween_property(t2, "scale", Vector2(1.0, 1.0), 1.2).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)

func _big_button(text: String, col_a: Color, col_b: Color) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(400, 96)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 42)
	var bf: Font = UIFont.title()
	if bf != null:
		b.add_theme_font_override("font", bf)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_outline_color", Color(0.02, 0.10, 0.05, 0.9))
	b.add_theme_constant_override("outline_size", 8)
	var n := _sb(col_a, 24, 4, col_b, 0)
	var h := _sb(col_b, 24, 4, col_a, 0)
	var p := _sb(col_a.darkened(0.2), 24, 4, col_b, 0)
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("pressed", p)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return b

# ================================================================== финал

func _build_end() -> void:
	end_root = Control.new()
	end_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	end_root.mouse_filter = Control.MOUSE_FILTER_STOP
	end_root.visible = false
	root.add_child(end_root)

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.03, 0.04, 0.10, 0.93)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	end_root.add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	end_root.add_child(center)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 10)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(vb)

	end_title = _label("ПОБЕДА", 92, GOLD, 20, true)
	end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(end_title)

	end_crown_row = HBoxContainer.new()
	end_crown_row.alignment = BoxContainer.ALIGNMENT_CENTER
	end_crown_row.add_theme_constant_override("separation", 8)
	end_crown_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(end_crown_row)
	for i in 3:
		var c := _crown(58)
		end_crown_row.add_child(c)

	end_sub = _label("", 24, Color(0.76, 0.82, 0.96), 6)
	end_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(end_sub)

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 36)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(gap)

	var again := _big_button("РЕВАНШ", Color(0.24, 0.52, 0.95), Color(0.50, 0.78, 1.0))
	again.pressed.connect(func() -> void: restart_pressed.emit())
	vb.add_child(again)

# ================================================================== API

func _on_card_pressed(index: int) -> void:
	select_card(-1 if selected_index == index else index)

func select_card(index: int) -> void:
	selected_index = index
	_apply_selection()
	card_selected.emit(index)

func clear_selection() -> void:
	selected_index = -1
	_apply_selection()

func _apply_selection() -> void:
	for i in card_buttons.size():
		var b: Button = card_buttons[i]
		var is_sel := (i == selected_index)
		var bg := Color(0.20, 0.17, 0.09, 0.98) if is_sel else Color(0.13, 0.15, 0.26, 0.96)
		var br := 4 if is_sel else 3
		var bc := GOLD if is_sel else Color(0.30, 0.35, 0.55)
		var sb := _sb(bg, 16, br, bc, 0)
		b.add_theme_stylebox_override("normal", sb)
		b.add_theme_stylebox_override("hover", sb)
		b.add_theme_stylebox_override("pressed", sb)
		var target := Vector2(1.06, 1.06) if is_sel else Vector2(1.0, 1.0)
		var t := create_tween()
		t.tween_property(b, "scale", target, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func set_hand(keys: Array, next_key: String) -> void:
	for i in card_buttons.size():
		if i >= keys.size():
			card_buttons[i].visible = false
			continue
		card_buttons[i].visible = true
		var key := String(keys[i])
		var d: Dictionary = CardDB.get_card(key)
		card_short_labels[i].text = String(d.get("short", "?"))
		card_name_labels[i].text = String(d.get("name", ""))
		card_cost_labels[i].text = str(int(d.get("cost", 0)))
		var c: Color = d.get("color", Color(0.4, 0.5, 0.8))
		var art_sb := _sb(c.darkened(0.15), 12, 0, Color(0, 0, 0, 0), 0)
		card_art[i].add_theme_stylebox_override("panel", art_sb)
	if next_key == "":
		next_label.text = "Далее: —"
	else:
		next_label.text = "Далее: " + String(CardDB.get_card(next_key).get("name", ""))

func set_elixir(value: float) -> void:
	elixir_bar.value = value
	elixir_label.text = str(int(floor(value)))
	var full := value >= 9.99
	elixir_label.add_theme_color_override("font_color", Color(1.0, 0.70, 1.0) if full else Color(0.94, 0.86, 1.0))

func set_card_states(costs: Array, elixir: float) -> void:
	for i in card_buttons.size():
		if i >= costs.size():
			continue
		var affordable := float(costs[i]) <= elixir
		var locked: Panel = card_buttons[i].get_meta("locked")
		locked.visible = not affordable
		card_buttons[i].modulate = Color(1, 1, 1, 1) if affordable else Color(0.80, 0.78, 0.92, 1)

func set_timer(seconds: float) -> void:
	var s := int(ceil(maxf(seconds, 0.0)))
	var m := s / 60
	var r := s % 60
	timer_label.text = "%d:%02d" % [m, r]
	timer_label.add_theme_color_override("font_color", Color(1.0, 0.45, 0.40) if seconds <= 30.0 else Color.WHITE)

func set_crowns(player: int, enemy: int) -> void:
	for i in player_crowns.size():
		player_crowns[i].set_filled(i < player)
		enemy_crowns[i].set_filled(i < enemy)

func set_hint(text: String) -> void:
	hint_label.text = text
	if hint_pill != null:
		hint_pill.visible = text != ""

func show_menu() -> void:
	menu_root.visible = true
	end_root.visible = false
	game_root.visible = false

func show_game() -> void:
	menu_root.visible = false
	end_root.visible = false
	game_root.visible = true
	clear_selection()
	set_hint("")

func show_end(won: bool, player_crowns_count: int, draw: bool = false) -> void:
	game_root.visible = true
	menu_root.visible = false
	end_root.visible = true
	clear_selection()
	if draw:
		end_title.text = "НИЧЬЯ"
		end_title.add_theme_color_override("font_color", Color(0.85, 0.88, 1.0))
	elif won:
		end_title.text = "ПОБЕДА"
		end_title.add_theme_color_override("font_color", GOLD)
	else:
		end_title.text = "ПОРАЖЕНИЕ"
		end_title.add_theme_color_override("font_color", Color(1.0, 0.45, 0.42))
	for i in end_crown_row.get_child_count():
		var c: CrownIcon = end_crown_row.get_child(i)
		c.tint = GOLD if won else Color(0.85, 0.55, 0.5)
		c.set_filled(i < player_crowns_count)
	end_sub.text = "Короны: %d / 3" % player_crowns_count
	var t := create_tween()
	end_title.scale = Vector2(0.6, 0.6)
	t.tween_property(end_title, "scale", Vector2(1.0, 1.0), 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

# ================================================================== safe area

## Отодвигаем HUD от «чубчика» (Dynamic Island) и индикатора «домой».
func _apply_safe_area() -> void:
	var vp := get_viewport().get_visible_rect().size
	var win := DisplayServer.window_get_size()
	var k := 1.0
	if win.x > 0 and win.y > 0:
		k = vp.x / float(win.x)
	var top := 0.0
	var bot := 0.0
	var fake := OS.get_environment("CROWN_FAKE_INSETS")
	if fake != "":
		var parts := fake.split(",")
		if parts.size() == 2:
			top = float(parts[0])
			bot = float(parts[1])
	else:
		var safe := DisplayServer.get_display_safe_area()
		if safe.size.y > 0:
			top = float(safe.position.y) * k
			bot = float(win.y - (safe.position.y + safe.size.y)) * k
	top_inset = clampf(top, 0.0, 160.0)
	bottom_inset = clampf(bot, 0.0, 80.0)
	if top_bar != null:
		top_bar.offset_top = _base_top + top_inset
		top_bar.offset_bottom = 86.0 + top_inset
	if hint_pill != null:
		hint_pill.offset_top = 92.0 + top_inset
		hint_pill.offset_bottom = 140.0 + top_inset
	if bottom_box != null:
		bottom_box.offset_bottom = _base_bottom - bottom_inset
