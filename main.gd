extends Node

# Game flow + all UI (built in code). Live 3D city behind the menu.
const TARGET_KILLS := 25
const OLIVE := Color(0.16, 0.22, 0.13, 0.92)
const OLIVE_HI := Color(0.30, 0.42, 0.22, 1.0)
const SAND := Color(0.90, 0.80, 0.52)

# ------------------------------------------------------------------ icons
class Icon extends Control:
	var kind := ""
	var col := Color(1, 1, 1, 0.95)

	func _init(k: String = "") -> void:
		kind = k
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c: Vector2 = size * 0.5
		var r: float = minf(size.x, size.y) * 0.26
		var w := 3.5
		match kind:
			"fire":
				draw_arc(c, r, 0.0, TAU, 32, col, w)
				draw_circle(c, r * 0.35, col)
				for a in [0.0, PI * 0.5, PI, PI * 1.5]:
					var d := Vector2(cos(a), sin(a))
					draw_line(c + d * r * 1.15, c + d * r * 1.6, col, w)
			"jump":
				for k in [0.0, 1.0]:
					var o := Vector2(0, r * 0.8 * k - r * 0.5)
					draw_polyline(PackedVector2Array([c + o + Vector2(-r, r * 0.5), c + o + Vector2(0, -r * 0.4), c + o + Vector2(r, r * 0.5)]), col, w)
			"crouch":
				for k in [0.0, 1.0]:
					var o2 := Vector2(0, r * 0.8 * k - r * 0.5)
					draw_polyline(PackedVector2Array([c + o2 + Vector2(-r, -r * 0.4), c + o2 + Vector2(0, r * 0.5), c + o2 + Vector2(r, -r * 0.4)]), col, w)
			"reload":
				draw_arc(c, r, -PI * 0.2, PI * 1.45, 28, col, w)
				var ea: float = PI * 1.45
				var p: Vector2 = c + Vector2(cos(ea), sin(ea)) * r
				draw_colored_polygon(PackedVector2Array([p + Vector2(-r * 0.5, -r * 0.2), p + Vector2(r * 0.5, -r * 0.1), p + Vector2(0, r * 0.6)]), col)
			"swap":
				draw_line(c + Vector2(-r, -r * 0.4), c + Vector2(r, -r * 0.4), col, w)
				draw_colored_polygon(PackedVector2Array([c + Vector2(r, -r * 0.4 - r * 0.35), c + Vector2(r + r * 0.5, -r * 0.4), c + Vector2(r, -r * 0.4 + r * 0.35)]), col)
				draw_line(c + Vector2(r, r * 0.4), c + Vector2(-r, r * 0.4), col, w)
				draw_colored_polygon(PackedVector2Array([c + Vector2(-r, r * 0.4 - r * 0.35), c + Vector2(-r - r * 0.5, r * 0.4), c + Vector2(-r, r * 0.4 + r * 0.35)]), col)
			"aim":
				draw_arc(c, r, 0.0, TAU, 32, col, w)
				draw_line(c + Vector2(-r * 1.5, 0), c + Vector2(-r * 0.4, 0), col, w)
				draw_line(c + Vector2(r * 0.4, 0), c + Vector2(r * 1.5, 0), col, w)
				draw_line(c + Vector2(0, -r * 1.5), c + Vector2(0, -r * 0.4), col, w)
				draw_line(c + Vector2(0, r * 0.4), c + Vector2(0, r * 1.5), col, w)
			"interact":
				draw_rect(Rect2(c.x - r * 0.75, c.y - r * 0.05, r * 1.5, r * 1.0), col)
				for i in 4:
					draw_rect(Rect2(c.x - r * 0.75 + i * r * 0.4, c.y - r * 1.0, r * 0.3, r * 1.1), col)
				draw_rect(Rect2(c.x - r * 1.15, c.y + r * 0.1, r * 0.4, r * 0.6), col)
			"pause":
				draw_rect(Rect2(c.x - r * 0.7, c.y - r, r * 0.5, r * 2.0), col)
				draw_rect(Rect2(c.x + r * 0.2, c.y - r, r * 0.5, r * 2.0), col)

# ------------------------------------------------------------------ state
var ui: CanvasLayer
var screens := {}
var bound: Array = []
var toast: Label
var toast_until := 0.0
var menu_cam: Camera3D
var orbit_t := 0.0
var in_menu := true
var world: World
var world_dirty := false
var built_level := -1
var player: Player
var playing := false
var paused := false
var blue_kills := 0
var red_kills := 0
var player_kills := 0
var want_enemies := 0
var want_allies := 0
var check_t := 0.0

var hp_bar: ProgressBar
var hp_lbl: Label
var ammo_lbl: Label
var weapon_lbl: Label
var score_lbl: Label
var feed_lbl: Label
var fps_lbl: Label
var flash_rect: ColorRect
var hit_rect: ColorRect
var scope_ctl: Control
var load_bar: ProgressBar
var res_title: Label
var res_body: Label
var stick_base: Panel
var stick_knob: Panel
var prompt_panel: Panel
var prompt_lbl: Label
var prompt_icon: Control
var btn_rects := {}
var btn_vis := {}
var feed_until := 0.0
var hit_until := 0.0
var flash_a := 0.0
var diff_btns: Array = []
var qual_btns: Array = []
var fps_btns: Array = []
var lang_btns: Array = []
var coins_lbl: Label
var store_list: VBoxContainer
var store_coins: Label
var inv_list: VBoxContainer
var stick_id := -1
var stick_origin := Vector2.ZERO
var look_id := -1
var btn_touch := {}

func _ready() -> void:
	Settings.load_all()
	randomize()
	ui = CanvasLayer.new()
	ui.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(ui)
	menu_cam = Camera3D.new()
	menu_cam.far = 700.0
	menu_cam.fov = 60.0
	add_child(menu_cam)
	menu_cam.make_current()
	toast = _lbl(ui, "", 26, Color(1, 0.9, 0.5))
	toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	toast.position.y -= 90
	toast.z_index = 100
	_build_splash()
	_build_menu()
	_build_offline()
	_build_store()
	_build_inventory()
	_build_settings()
	_build_loading()
	_build_death()
	_build_result()
	_build_pause()
	_show("splash")
	await get_tree().create_timer(1.2).timeout
	await _ensure_world()
	_enter_menu()

# ------------------------------------------------------------------ ui helpers
func _lbl(parent: Node, text: String, size: int, col: Color = Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 4)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l

func _klbl(parent: Node, key: String, size: int, col: Color = Color.WHITE) -> Label:
	var l := _lbl(parent, Loc.t(key), size, col)
	bound.append([l, key])
	return l

func _sb(col: Color, radius: int = 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = col
	s.set_corner_radius_all(radius)
	s.border_color = Color(1, 1, 1, 0.14)
	s.set_border_width_all(2)
	return s

func _style_btn(b: Button, col: Color) -> void:
	b.add_theme_stylebox_override("normal", _sb(col))
	b.add_theme_stylebox_override("hover", _sb(col.lightened(0.1)))
	b.add_theme_stylebox_override("pressed", _sb(col.lightened(0.25)))
	b.add_theme_stylebox_override("focus", _sb(col))
	b.add_theme_stylebox_override("disabled", _sb(Color(0.12, 0.14, 0.12, 0.8)))
	b.add_theme_color_override("font_color", Color.WHITE)

func _btn(parent: Node, key: String, size: Vector2, col: Color, cb: Callable, fs: int = 26, raw: String = "") -> Button:
	var b := Button.new()
	b.text = raw if raw != "" else Loc.t(key)
	b.custom_minimum_size = size
	b.add_theme_font_size_override("font_size", fs)
	_style_btn(b, col)
	b.pressed.connect(cb)
	parent.add_child(b)
	if raw == "":
		bound.append([b, key])
	return b

func _screen(name: String, bg: Color) -> Control:
	var c := Control.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_STOP if bg.a > 0.0 else Control.MOUSE_FILTER_IGNORE
	ui.add_child(c)
	if bg.a > 0.0:
		var r := ColorRect.new()
		r.color = bg
		r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_child(r)
	c.visible = false
	screens[name] = c
	return c

func _show(name: String) -> void:
	for k in screens:
		var c: Control = screens[k]
		c.visible = (k == name)
	if name == "menu":
		coins_lbl.text = "%s: %d    %s: %d" % [Loc.t("coins"), Settings.coins, Loc.t("kills"), Settings.kills_total]
	if name == "store":
		_refresh_store()
	if name == "inventory":
		_refresh_inventory()
	_refresh_sel()

func _toast(s: String) -> void:
	toast.text = s
	toast_until = Time.get_ticks_msec() / 1000.0 + 2.5

func _relocalize() -> void:
	for e in bound:
		var n: Node = e[0]
		if is_instance_valid(n):
			n.set("text", Loc.t(e[1]))
	for i in lang_btns.size():
		var lb: Button = lang_btns[i]
		lb.text = Loc.NAMES[i]
	_refresh_sel()

func _refresh_sel() -> void:
	for i in diff_btns.size():
		var b: Button = diff_btns[i]
		_style_btn(b, OLIVE_HI if i == Settings.diff else OLIVE)
	for i in qual_btns.size():
		var b2: Button = qual_btns[i]
		var sel: bool = (i == 0) if Settings.auto else (i - 1 == Settings.level)
		_style_btn(b2, OLIVE_HI if sel else OLIVE)
	var fp := [30, 45, 60]
	for i in fps_btns.size():
		var b3: Button = fps_btns[i]
		_style_btn(b3, OLIVE_HI if Settings.fps == fp[i] else OLIVE)
	for i in lang_btns.size():
		var b4: Button = lang_btns[i]
		_style_btn(b4, OLIVE_HI if i == Loc.idx else OLIVE)

func _set_diff(i: int) -> void:
	Settings.diff = i
	Settings.save_all()
	_refresh_sel()

func _set_lang(i: int) -> void:
	Loc.idx = i
	Settings.save_all()
	_relocalize()

func _set_q(q: int) -> void:
	Settings.set_quality(q)
	_refresh_sel()

func _set_fps(f: int) -> void:
	Settings.set_fps(f)
	_refresh_sel()

func _on_slider(v: float, id: String) -> void:
	match id:
		"sens": Settings.sens = v
		"recoil": Settings.recoil_mul = v
		"ui_size": Settings.ui_scale = v
		"ui_alpha": Settings.ui_alpha = v
		"volume":
			Settings.volume = v
			Settings.apply_volume()
	Settings.save_all()

func _slider(parent: Node, key: String, lo: float, hi: float, val: float, id: String) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	parent.add_child(h)
	var l := _klbl(h, key, 22)
	l.custom_minimum_size = Vector2(300, 44)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = 0.05
	s.value = val
	s.custom_minimum_size = Vector2(520, 44)
	s.value_changed.connect(_on_slider.bind(id))
	h.add_child(s)

# ------------------------------------------------------------------ screens
func _panel_bg(parent: Control, w: float) -> void:
	var r := ColorRect.new()
	r.color = Color(0.02, 0.04, 0.02, 0.62)
	r.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	r.offset_right = w
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(r)

func _build_splash() -> void:
	var s := _screen("splash", Color(0.03, 0.05, 0.03))
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	s.add_child(v)
	_lbl(v, "KHLIYA", 96, SAND)
	_lbl(v, "SQUAD MOBILE", 64, Color.WHITE)
	_lbl(v, "خلية سكواد موبايل", 46, SAND)

func _build_menu() -> void:
	var s := _screen("menu", Color(0, 0, 0, 0))
	_panel_bg(s, 540)
	var v := VBoxContainer.new()
	v.position = Vector2(50, 24)
	v.custom_minimum_size = Vector2(440, 0)
	v.add_theme_constant_override("separation", 9)
	s.add_child(v)
	var t1 := _lbl(v, "KHLIYA", 62, SAND)
	t1.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var t2 := _lbl(v, "SQUAD MOBILE", 44, Color.WHITE)
	t2.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var t3 := _lbl(v, "خلية سكواد موبايل", 30, SAND)
	t3.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 6)
	v.add_child(sp)
	var sz := Vector2(440, 60)
	_btn(v, "play", sz, OLIVE_HI, func(): _show("offline"))
	_btn(v, "play_online", sz, OLIVE, func(): _toast(Loc.t("online_na")))
	_btn(v, "character", sz, OLIVE, func(): _toast(Loc.t("soon")))
	_btn(v, "store", sz, OLIVE, func(): _show("store"))
	_btn(v, "inventory", sz, OLIVE, func(): _show("inventory"))
	_btn(v, "settings", sz, OLIVE, func(): _show("settings"))
	_btn(v, "exit", sz, Color(0.35, 0.12, 0.1, 0.92), func(): get_tree().quit())
	coins_lbl = _lbl(s, "", 24, SAND)
	coins_lbl.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	coins_lbl.position.x -= 440
	coins_lbl.position.y += 24

func _build_offline() -> void:
	var s := _screen("offline", Color(0, 0, 0, 0))
	_panel_bg(s, 540)
	var v := VBoxContainer.new()
	v.position = Vector2(50, 90)
	v.custom_minimum_size = Vector2(440, 0)
	v.add_theme_constant_override("separation", 16)
	s.add_child(v)
	_klbl(v, "map_city", 38, SAND)
	_klbl(v, "difficulty", 28)
	var keys := ["easy", "normal", "hard"]
	for i in 3:
		var b := _btn(v, keys[i], Vector2(440, 60), OLIVE, _set_diff.bind(i))
		diff_btns.append(b)
	_btn(v, "start", Vector2(440, 80), Color(0.35, 0.5, 0.2), func(): start_match(), 32)
	_btn(v, "back", Vector2(440, 56), OLIVE, func(): _show("menu"), 24)

func _list_screen(name: String, title_key: String) -> VBoxContainer:
	var s := _screen(name, Color(0.02, 0.04, 0.02, 0.8))
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	s.add_child(cc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	cc.add_child(v)
	_klbl(v, title_key, 40, SAND)
	if name == "store":
		store_coins = _lbl(v, "", 26)
	if name == "inventory":
		_klbl(v, "loadout", 24)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(960, 400)
	v.add_child(sc)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 10)
	sc.add_child(list)
	_btn(v, "back", Vector2(300, 56), OLIVE, func(): _show("menu"), 24)
	return list

func _build_store() -> void:
	store_list = _list_screen("store", "store")

func _build_inventory() -> void:
	inv_list = _list_screen("inventory", "inventory")

func _wdesc(w: Dictionary) -> String:
	return "%s   DMG %d  |  %d RPM  |  MAG %d" % [str(w.name), int(float(w.dmg) * int(w.pellets)), int(float(w.rpm)), int(w.mag)]

func _refresh_store() -> void:
	for c in store_list.get_children():
		c.queue_free()
	store_coins.text = "%s: %d" % [Loc.t("coins"), Settings.coins]
	for i in Weapons.ALL.size():
		var w: Dictionary = Weapons.ALL[i]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		store_list.add_child(row)
		var l := _lbl(row, _wdesc(w), 22)
		l.custom_minimum_size = Vector2(700, 58)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var has: bool = Settings.owns(i)
		var txt: String = Loc.t("owned") if has else "%s  %d" % [Loc.t("buy"), int(w.price)]
		var b := _btn(row, "", Vector2(230, 54), OLIVE if has else OLIVE_HI, _buy.bind(i), 22, txt)
		b.disabled = has

func _buy(i: int) -> void:
	if Settings.buy(i):
		_toast(Loc.t("owned"))
	else:
		_toast(Loc.t("no_coins"))
	_refresh_store()

func _refresh_inventory() -> void:
	for c in inv_list.get_children():
		c.queue_free()
	for i in Weapons.ALL.size():
		if not Settings.owns(i):
			continue
		var w: Dictionary = Weapons.ALL[i]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		inv_list.add_child(row)
		var l := _lbl(row, _wdesc(w), 22)
		l.custom_minimum_size = Vector2(700, 58)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var eq: bool = Settings.start_weapon == i
		var b := _btn(row, "", Vector2(230, 54), OLIVE_HI if eq else OLIVE, _equip.bind(i), 22, Loc.t("equipped") if eq else Loc.t("equip"))
		b.disabled = eq

func _equip(i: int) -> void:
	Settings.start_weapon = i
	Settings.save_all()
	_refresh_inventory()

func _build_settings() -> void:
	var s := _screen("settings", Color(0.02, 0.04, 0.02, 0.85))
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	s.add_child(cc)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 10)
	cc.add_child(outer)
	_btn(outer, "back", Vector2(300, 54), OLIVE, func(): _show("menu"), 24)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(1000, 520)
	outer.add_child(sc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	sc.add_child(v)
	_klbl(v, "language", 28, SAND)
	var g := GridContainer.new()
	g.columns = 4
	v.add_child(g)
	for i in Loc.CODES.size():
		var b := _btn(g, "", Vector2(240, 52), OLIVE, _set_lang.bind(i), 20, Loc.NAMES[i])
		lang_btns.append(b)
	_klbl(v, "graphics", 28, SAND)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	v.add_child(h)
	var qn := ["", "LOW", "MEDIUM", "HIGH", "ULTRA"]
	for i in 5:
		var q: int = i - 1
		var b2: Button
		if i == 0:
			b2 = _btn(h, "auto", Vector2(180, 52), OLIVE, _set_q.bind(-1), 22)
		else:
			b2 = _btn(h, "", Vector2(180, 52), OLIVE, _set_q.bind(q), 22, qn[i])
		qual_btns.append(b2)
	var h2 := HBoxContainer.new()
	h2.add_theme_constant_override("separation", 10)
	v.add_child(h2)
	for f in [30, 45, 60]:
		var fv: int = f
		var b3 := _btn(h2, "", Vector2(180, 52), OLIVE, _set_fps.bind(fv), 22, "%d FPS" % f)
		fps_btns.append(b3)
	_slider(v, "sens", 0.3, 2.5, Settings.sens, "sens")
	_slider(v, "recoil", 0.0, 1.5, Settings.recoil_mul, "recoil")
	_slider(v, "ui_size", 0.7, 1.4, Settings.ui_scale, "ui_size")
	_slider(v, "ui_alpha", 0.3, 1.0, Settings.ui_alpha, "ui_alpha")
	_slider(v, "volume", 0.0, 1.0, Settings.volume, "volume")

func _build_loading() -> void:
	var s := _screen("loading", Color(0.03, 0.05, 0.03))
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	s.add_child(cc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	cc.add_child(v)
	_lbl(v, "KHLIYA SQUAD MOBILE", 48, SAND)
	_klbl(v, "loading", 28)
	load_bar = ProgressBar.new()
	load_bar.custom_minimum_size = Vector2(600, 18)
	load_bar.show_percentage = false
	load_bar.max_value = 1.0
	v.add_child(load_bar)

func _build_death() -> void:
	var s := _screen("death", Color(0.3, 0.0, 0.0, 0.55))
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	s.add_child(cc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 20)
	cc.add_child(v)
	_klbl(v, "died", 68)
	_btn(v, "respawn", Vector2(380, 80), OLIVE_HI, func(): respawn_player(), 30)

func _build_result() -> void:
	var s := _screen("result", Color(0, 0, 0, 0.8))
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	s.add_child(cc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	cc.add_child(v)
	res_title = _lbl(v, "", 72, SAND)
	res_body = _lbl(v, "", 30)
	_btn(v, "restart", Vector2(340, 70), OLIVE_HI, func(): restart_match(), 28)
	_btn(v, "menu", Vector2(340, 64), OLIVE, func(): quit_to_menu(), 26)

func _build_pause() -> void:
	var s := _screen("pause", Color(0, 0, 0, 0.62))
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	s.add_child(cc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	cc.add_child(v)
	_klbl(v, "pause", 56, SAND)
	_btn(v, "resume", Vector2(380, 70), OLIVE_HI, func(): resume_game(), 28)
	_btn(v, "restart", Vector2(380, 64), OLIVE, func(): restart_match(), 26)
	_btn(v, "menu", Vector2(380, 64), OLIVE, func(): quit_to_menu(), 26)

# ------------------------------------------------------------------ HUD
func _circle(parent: Node, pos: Vector2, size: float, col: Color) -> Panel:
	var p := Panel.new()
	p.position = pos - Vector2(size, size) * 0.5
	p.size = Vector2(size, size)
	p.add_theme_stylebox_override("panel", _sb(col, int(size)))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(p)
	return p

func _touch_btn(parent: Node, id: String, kind: String, pos: Vector2, size: float, col: Color) -> void:
	var p := _circle(parent, pos, size, col)
	var ic := Icon.new(kind)
	ic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	p.add_child(ic)
	p.modulate.a = Settings.ui_alpha
	btn_rects[id] = Rect2(pos - Vector2(size, size) * 0.5 - Vector2(8, 8), Vector2(size + 16, size + 16))
	btn_vis[id] = p

func _build_hud() -> Control:
	var S: Vector2 = get_viewport().get_visible_rect().size
	var k: float = Settings.ui_scale
	var h := _screen("hud", Color(0, 0, 0, 0))
	btn_rects.clear()
	btn_vis.clear()
	var c := Color(1, 1, 1, 0.8)
	for r in [Rect2(-1.5, 8, 3, 12), Rect2(-1.5, -20, 3, 12), Rect2(8, -1.5, 12, 3), Rect2(-20, -1.5, 12, 3)]:
		var cr := ColorRect.new()
		cr.color = c
		cr.position = S * 0.5 + r.position
		cr.size = r.size
		cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(cr)
	hit_rect = ColorRect.new()
	hit_rect.color = Color(1, 0.2, 0.2, 0)
	hit_rect.size = Vector2(30, 30)
	hit_rect.position = S * 0.5 - Vector2(15, 15)
	hit_rect.pivot_offset = Vector2(15, 15)
	hit_rect.rotation = PI / 4
	hit_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(hit_rect)
	hp_bar = ProgressBar.new()
	hp_bar.position = Vector2(30, 30)
	hp_bar.size = Vector2(280, 22)
	hp_bar.show_percentage = false
	hp_bar.max_value = 100.0
	hp_bar.value = 100.0
	hp_bar.add_theme_stylebox_override("fill", _sb(Color(0.35, 0.75, 0.3), 6))
	hp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(hp_bar)
	hp_lbl = _lbl(h, "100", 20)
	hp_lbl.position = Vector2(30, 28)
	hp_lbl.size = Vector2(280, 26)
	score_lbl = _lbl(h, "", 24, SAND)
	score_lbl.position = Vector2(S.x * 0.5 - 300, 14)
	score_lbl.size = Vector2(600, 36)
	feed_lbl = _lbl(h, "", 24)
	feed_lbl.position = Vector2(S.x * 0.5 - 350, 56)
	feed_lbl.size = Vector2(700, 32)
	fps_lbl = _lbl(h, "", 18, Color(1, 1, 1, 0.7))
	fps_lbl.position = Vector2(S.x - 250, 100)
	fps_lbl.size = Vector2(200, 24)
	weapon_lbl = _lbl(h, "", 20, SAND)
	weapon_lbl.position = Vector2(S.x - 330, S.y - 420 * k)
	weapon_lbl.size = Vector2(300, 30)
	ammo_lbl = _lbl(h, "", 40)
	ammo_lbl.position = Vector2(S.x - 330, S.y - 385 * k)
	ammo_lbl.size = Vector2(300, 50)
	stick_base = _circle(h, Vector2(160, S.y - 160), 200, Color(1, 1, 1, 0.12))
	stick_knob = _circle(h, Vector2(160, S.y - 160), 90, Color(1, 1, 1, 0.3))
	var wc := Color(0.1, 0.12, 0.1, 0.55)
	_touch_btn(h, "fire", "fire", Vector2(S.x - 170 * k, S.y - 170 * k), 150 * k, Color(0.75, 0.2, 0.15, 0.6))
	_touch_btn(h, "jump", "jump", Vector2(S.x - 95 * k, S.y - 340 * k), 88 * k, wc)
	_touch_btn(h, "aim", "aim", Vector2(S.x - 320 * k, S.y - 255 * k), 92 * k, wc)
	_touch_btn(h, "crouch", "crouch", Vector2(S.x - 320 * k, S.y - 375 * k), 84 * k, wc)
	_touch_btn(h, "reload", "reload", Vector2(S.x - 335 * k, S.y - 130 * k), 84 * k, wc)
	_touch_btn(h, "swap", "swap", Vector2(S.x - 95 * k, S.y - 460 * k), 76 * k, wc)
	_touch_btn(h, "interact", "interact", Vector2(S.x - 215 * k, S.y - 345 * k), 80 * k, wc)
	_touch_btn(h, "pause", "pause", Vector2(S.x - 55, 55), 60, wc)
	prompt_panel = Panel.new()
	prompt_panel.add_theme_stylebox_override("panel", _sb(Color(0, 0, 0, 0.55), 12))
	prompt_panel.position = Vector2(S.x * 0.5 - 130, S.y * 0.62)
	prompt_panel.size = Vector2(260, 64)
	prompt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt_panel.visible = false
	h.add_child(prompt_panel)
	var pi := Icon.new("interact")
	pi.position = Vector2(4, 4)
	pi.size = Vector2(56, 56)
	prompt_panel.add_child(pi)
	prompt_lbl = _lbl(prompt_panel, "", 28, SAND)
	prompt_lbl.position = Vector2(64, 0)
	prompt_lbl.size = Vector2(190, 64)
	flash_rect = ColorRect.new()
	flash_rect.color = Color(0.8, 0, 0, 0)
	flash_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(flash_rect)
	scope_ctl = Control.new()
	scope_ctl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scope_ctl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for r2 in [Rect2(0, 0, 420, S.y), Rect2(S.x - 420, 0, 420, S.y)]:
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.position = r2.position
		bar.size = r2.size
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		scope_ctl.add_child(bar)
	var hl := ColorRect.new()
	hl.color = Color(0, 0, 0, 0.8)
	hl.position = Vector2(420, S.y * 0.5 - 1)
	hl.size = Vector2(S.x - 840, 2)
	scope_ctl.add_child(hl)
	var vl := ColorRect.new()
	vl.color = Color(0, 0, 0, 0.8)
	vl.position = Vector2(S.x * 0.5 - 1, 0)
	vl.size = Vector2(2, S.y)
	scope_ctl.add_child(vl)
	scope_ctl.visible = false
	h.add_child(scope_ctl)
	return h

func _on_ammo(wname: String, mag: int, reserve: int, reloading: bool) -> void:
	weapon_lbl.text = wname
	ammo_lbl.text = Loc.t("reload") if reloading else "%d / %d" % [mag, reserve]

func _on_hit(head: bool) -> void:
	hit_rect.color = Color(1, 0.85, 0.2, 1) if head else Color(1, 0.25, 0.2, 1)
	hit_until = Time.get_ticks_msec() / 1000.0 + 0.15

func _on_interact(kind: String) -> void:
	if prompt_panel == null:
		return
	prompt_panel.visible = kind != ""
	if kind != "":
		prompt_lbl.text = Loc.t("i_" + kind)

func _feed(s: String) -> void:
	feed_lbl.text = s
	feed_until = Time.get_ticks_msec() / 1000.0 + 2.0

func _score() -> void:
	score_lbl.text = "BLUE %d  -  %d RED  (%d)" % [blue_kills, red_kills, TARGET_KILLS]

# ------------------------------------------------------------------ touch input
func _btn_at(p: Vector2) -> String:
	for k in btn_rects:
		var r: Rect2 = btn_rects[k]
		if r.has_point(p):
			return k
	return ""

func _input(e: InputEvent) -> void:
	if not playing or paused or player == null or player.dead:
		return
	var S: Vector2 = get_viewport().get_visible_rect().size
	if e is InputEventScreenTouch:
		var t: InputEventScreenTouch = e
		if t.pressed:
			var b: String = _btn_at(t.position)
			if b != "":
				btn_touch[t.index] = b
				Ctl.press(b)
			elif t.position.x < S.x * 0.5 and stick_id < 0 and t.position.y > 90:
				stick_id = t.index
				stick_origin = t.position
			elif look_id < 0 and t.position.x >= S.x * 0.5:
				look_id = t.index
		else:
			if btn_touch.has(t.index):
				Ctl.release(btn_touch[t.index])
				btn_touch.erase(t.index)
			elif t.index == stick_id:
				stick_id = -1
				Ctl.move = Vector2.ZERO
			elif t.index == look_id:
				look_id = -1
	elif e is InputEventScreenDrag:
		var d: InputEventScreenDrag = e
		if d.index == stick_id:
			var v: Vector2 = ((d.position - stick_origin) / (S.y * 0.13)).limit_length(1.0)
			if v.length() < 0.12:
				v = Vector2.ZERO
			Ctl.move = Vector2(v.x, -v.y)
		elif d.index == look_id:
			Ctl.look += d.relative / S.y * 130.0
		elif btn_touch.get(d.index, "") == "fire":
			Ctl.look += d.relative / S.y * 130.0

# ------------------------------------------------------------------ flow
func _ensure_world() -> void:
	if world != null and built_level == Settings.level and not world_dirty:
		return
	_show("loading")
	load_bar.value = 0.0
	await get_tree().process_frame
	if world != null:
		world.queue_free()
		world = null
		await get_tree().process_frame
	world = World.new()
	add_child(world)
	await world.build(func(p: float): load_bar.value = p)
	built_level = Settings.level
	world_dirty = false

func _enter_menu() -> void:
	in_menu = true
	menu_cam.make_current()
	if world != null:
		world.hour = 17.6
		world.hours_per_sec = 0.0
	_show("menu")

func start_match() -> void:
	if playing:
		return
	await _ensure_world()
	in_menu = false
	var prof: Dictionary = Settings.prof()
	get_viewport().scaling_3d_scale = float(prof.scale)
	world.hour = 14.0
	world.hours_per_sec = 0.02
	blue_kills = 0
	red_kills = 0
	player_kills = 0
	Ctl.reset()
	stick_id = -1
	look_id = -1
	btn_touch.clear()
	player = Player.new()
	add_child(player)
	player.global_position = world.player_spawn()
	player.ammo_changed.connect(_on_ammo)
	player.hit_marker.connect(_on_hit)
	player.damaged.connect(func(): flash_a = 0.5)
	player.scoped.connect(func(on: bool): scope_ctl.visible = on)
	player.interact_changed.connect(_on_interact)
	player.died.connect(on_player_died)
	want_enemies = int(prof.enemies)
	want_allies = int(prof.allies)
	if screens.has("hud"):
		(screens["hud"] as Control).queue_free()
		screens.erase("hud")
	_build_hud()
	for i in want_enemies:
		_spawn_bot(1)
	for i in want_allies:
		_spawn_bot(0)
	_show("hud")
	_score()
	world_dirty = true
	playing = true
	paused = false
	player._emit_ammo()

func _spawn_bot(team: int) -> void:
	var bot := Bot.new()
	bot.setup(team, Settings.diff, world, player)
	add_child(bot)
	if team == 1:
		bot.global_position = world.random_spawn(player.global_position, 90.0)
	else:
		bot.global_position = world.player_spawn() + Vector3(randf_range(-8, 8), 0, randf_range(-8, 8))

func on_bot_killed(team: int, from_player: bool, head: bool) -> void:
	if not playing:
		return
	if team == 1:
		blue_kills += 1
	else:
		red_kills += 1
	if from_player and team == 1:
		player_kills += 1
		player.add_kill_ammo()
		_feed("HEADSHOT +1" if head else "+1")
	_score()
	_check_end()

func on_player_died() -> void:
	red_kills += 1
	_score()
	(screens["death"] as Control).visible = true
	_check_end()

func respawn_player() -> void:
	if not playing:
		return
	(screens["death"] as Control).visible = false
	player.respawn(world.player_spawn() + Vector3(randf_range(-6, 6), 0, randf_range(-6, 6)))

func _check_end() -> void:
	if not playing:
		return
	if blue_kills >= TARGET_KILLS:
		_end_match(true)
	elif red_kills >= TARGET_KILLS:
		_end_match(false)

func _end_match(win: bool) -> void:
	playing = false
	Ctl.reset()
	var coins: int = (300 if win else 100) + player_kills * (10 if win else 5)
	Settings.add_reward(coins, player_kills)
	(screens["death"] as Control).visible = false
	res_title.text = Loc.t("victory") if win else Loc.t("defeat")
	res_body.text = "%s: %d\n%s: +%d" % [Loc.t("kills"), player_kills, Loc.t("reward"), coins]
	(screens["result"] as Control).visible = true

func pause_game() -> void:
	if not playing or paused:
		return
	paused = true
	Ctl.reset()
	stick_id = -1
	look_id = -1
	btn_touch.clear()
	get_tree().paused = true
	(screens["pause"] as Control).visible = true

func resume_game() -> void:
	paused = false
	get_tree().paused = false
	(screens["pause"] as Control).visible = false

func restart_match() -> void:
	quit_to_menu()
	await get_tree().process_frame
	start_match()

func quit_to_menu() -> void:
	get_tree().paused = false
	paused = false
	playing = false
	Ctl.reset()
	stick_id = -1
	look_id = -1
	btn_touch.clear()
	for b in get_tree().get_nodes_in_group("bots"):
		b.queue_free()
	for c in Bot.corpses:
		if is_instance_valid(c):
			c.queue_free()
	Bot.corpses.clear()
	if player != null:
		player.queue_free()
		player = null
	get_viewport().scaling_3d_scale = 1.0
	_enter_menu()

func _process(delta: float) -> void:
	var now: float = Time.get_ticks_msec() / 1000.0
	if toast.text != "" and now > toast_until:
		toast.text = ""
	if in_menu and world != null:
		orbit_t += delta * 0.05
		var r: float = 120.0 + sin(orbit_t * 0.7) * 25.0
		menu_cam.global_position = Vector3(cos(orbit_t) * r, 24.0 + sin(orbit_t * 0.5) * 6.0, sin(orbit_t) * r)
		menu_cam.look_at(Vector3(0, 9, 0), Vector3.UP)
	if not playing or player == null:
		return
	if Ctl.take("pause"):
		pause_game()
		return
	fps_lbl.text = "%d FPS" % Engine.get_frames_per_second()
	hp_bar.value = player.hp
	hp_lbl.text = str(ceili(player.hp))
	if now > hit_until and hit_rect.color.a > 0.0:
		hit_rect.color.a = 0.0
	if now > feed_until:
		feed_lbl.text = ""
	flash_a = maxf(0.0, flash_a - delta * 1.5)
	flash_rect.color = Color(0.8, 0, 0, flash_a)
	for k in btn_vis:
		var p: Panel = btn_vis[k]
		var boost: float = 1.5 if Ctl.is_held(k) else 1.0
		p.modulate = Color(boost, boost, boost, Settings.ui_alpha)
	var S: Vector2 = get_viewport().get_visible_rect().size
	if stick_id >= 0:
		stick_base.position = stick_origin - stick_base.size * 0.5
		stick_knob.position = stick_origin + Vector2(Ctl.move.x, -Ctl.move.y) * (S.y * 0.13) - stick_knob.size * 0.5
	else:
		stick_base.position = Vector2(160, S.y - 160) - stick_base.size * 0.5
		stick_knob.position = Vector2(160, S.y - 160) - stick_knob.size * 0.5
	check_t -= delta
	if check_t <= 0.0:
		check_t = 3.0
		var red := 0
		var blue := 0
		for b in get_tree().get_nodes_in_group("bots"):
			var bt: Bot = b
			if bt.dead:
				continue
			if bt.team == 1:
				red += 1
			else:
				blue += 1
		if red < want_enemies:
			_spawn_bot(1)
		if blue < want_allies:
			_spawn_bot(0)
