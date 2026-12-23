extends Node
## Bodycam-Bild, Einblendungen, Menue, Ergebnis.

const QUALITY := [["Niedrig", .55], ["Mittel", .75], ["Hoch", 1.0], ["Ultra", 1.0]]

var game: Node
var _post: ShaderMaterial
var _ui: Control
var _cam_ui: Control
var _menu: Control
var _pause: Control
var _result: Control
var _msg: Label
var _tl: Label
var _tr: Label
var _bl: Label
var _prompt: Label
var _bar: ProgressBar
var _toast: Label
var _dot: ColorRect
var _name: LineEdit
var _ip: LineEdit
var _srv: LineEdit
var _mic: Button
var _cd: Label
var _cash: Label
var _qbar: ProgressBar
var _dark: ColorRect
var _list: Label
var _buff: Label
var _log: Array[String] = []
var _cfg := ConfigFile.new()
var _q: Button
var _q_idx := 2
var _pause_q: Button
var _glitch := 0.0
var _toast_t := 0.0
var _mono: SystemFont
var _bold: SystemFont
var _blink := 0.0


func _ready() -> void:
	_mono = SystemFont.new()
	_mono.font_names = PackedStringArray(["Consolas", "Lucida Console", "Courier New"])
	_bold = SystemFont.new()
	_bold.font_names = PackedStringArray(["Impact", "Arial Black", "Arial"])
	var l1 := CanvasLayer.new()
	l1.layer = 1
	add_child(l1)
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_post = ShaderMaterial.new()
	_post.shader = load("res://shaders/bodycam.gdshader")
	r.material = _post
	l1.add_child(r)
	var l2 := CanvasLayer.new()
	l2.layer = 2
	add_child(l2)
	_ui = Control.new()
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l2.add_child(_ui)
	_cfg.load("user://einstellungen.cfg")
	_build_cam_ui()
	_build_menu()
	_build_pause()
	set_quality(int(_cfg.get_value("grafik", "stufe", 2)))
	show_menu("")


func _label(parent: Control, size: int, font: Font, color := Color(0.93, 0.96, 0.93)) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.75))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func _build_cam_ui() -> void:
	_cam_ui = Control.new()
	_cam_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cam_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_cam_ui)
	_tl = _label(_cam_ui, 18, _mono)
	_tl.position = Vector2(34, 26)
	_tr = _label(_cam_ui, 18, _mono)
	_tr.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_tr.offset_left = -520
	_tr.offset_right = -34
	_tr.offset_top = 26
	_tr.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_cd = _label(_cam_ui, 34, _bold)
	_cd.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_cd.offset_left = -420
	_cd.offset_right = 420
	_cd.offset_top = 22
	_cd.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_list = _label(_cam_ui, 16, _mono)
	_list.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_list.offset_left = -520
	_list.offset_right = -34
	_list.offset_top = 82
	_list.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_buff = _label(_cam_ui, 16, _mono, Color(1.0, 0.86, 0.5))
	_buff.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_buff.offset_left = -520
	_buff.offset_right = -34
	_buff.offset_top = -112
	_buff.offset_bottom = -26
	_buff.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_buff.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_bl = _label(_cam_ui, 16, _mono, Color(0.78, 0.83, 0.78))
	_bl.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_bl.offset_left = 34
	_bl.offset_top = -92
	_bl.offset_bottom = -26
	_bl.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_cash = _label(_cam_ui, 22, _bold, Color(1.0, 0.86, 0.35))
	_cash.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_cash.offset_left = -420
	_cash.offset_right = 420
	_cash.offset_top = 66
	_cash.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_qbar = ProgressBar.new()
	_qbar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_qbar.max_value = 1.0
	_qbar.show_percentage = false
	_qbar.add_theme_stylebox_override("background", _box(Color(0, 0, 0, 0.55)))
	_qbar.add_theme_stylebox_override("fill", _box(Color(0.35, 0.85, 0.30)))
	_qbar.offset_left = -150
	_qbar.offset_right = 150
	_qbar.offset_top = 98
	_qbar.offset_bottom = 106
	_cam_ui.add_child(_qbar)
	_dark = ColorRect.new()
	_dark.color = Color(0, 0, 0, 0)
	_dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cam_ui.add_child(_dark)
	_cam_ui.move_child(_dark, 0)
	_dot = ColorRect.new()
	_dot.color = Color(1, 1, 1, 0.55)
	_dot.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_dot.offset_left = -1.5
	_dot.offset_right = 1.5
	_dot.offset_top = -1.5
	_dot.offset_bottom = 1.5
	_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cam_ui.add_child(_dot)
	_prompt = _label(_cam_ui, 20, _mono)
	_prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_prompt.offset_left = -420
	_prompt.offset_right = 420
	_prompt.offset_top = 64
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bar = ProgressBar.new()
	_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_bar.offset_left = -110
	_bar.offset_right = 110
	_bar.offset_top = 48
	_bar.offset_bottom = 56
	_bar.max_value = 1.0
	_bar.show_percentage = false
	_bar.add_theme_stylebox_override("background", _box(Color(0, 0, 0, 0.55)))
	_bar.add_theme_stylebox_override("fill", _box(Color(0.95, 0.78, 0.15)))
	_cam_ui.add_child(_bar)
	_toast = _label(_cam_ui, 19, _mono, Color(1.0, 0.86, 0.35))
	_toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_toast.offset_left = -430
	_toast.offset_right = 430
	_toast.offset_top = 116
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _box(c: Color, margin := 0.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(2)
	s.set_content_margin_all(margin)
	return s


func _button(text: String, parent: Control, action: Callable, accent := false) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_override("font", _mono)
	b.add_theme_font_size_override("font_size", 19)
	b.add_theme_stylebox_override("normal", _box(Color(0.90, 0.66, 0.06) if accent else Color(0.10, 0.11, 0.12, 0.92), 11))
	b.add_theme_stylebox_override("hover", _box(Color(1.0, 0.78, 0.16) if accent else Color(0.20, 0.21, 0.23, 0.95), 11))
	b.add_theme_stylebox_override("pressed", _box(Color(0.7, 0.5, 0.04), 11))
	b.add_theme_stylebox_override("focus", _box(Color(1, 1, 1, 0.06), 11))
	for st in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(st, Color(0.05, 0.05, 0.05) if accent else Color(0.93, 0.93, 0.9))
	b.pressed.connect(func() -> void:
		game.sfx.ui("button", -8.0)
		action.call())
	parent.add_child(b)
	return b


func _edit(text: String, hint: String, parent: Control) -> LineEdit:
	var e := LineEdit.new()
	e.text = text
	e.placeholder_text = hint
	e.max_length = 40
	e.add_theme_font_override("font", _mono)
	e.add_theme_font_size_override("font_size", 19)
	e.add_theme_stylebox_override("normal", _box(Color(0.02, 0.02, 0.03, 0.85), 10))
	e.add_theme_stylebox_override("focus", _box(Color(0.08, 0.08, 0.10, 0.9), 10))
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(e)
	return e


func _build_menu() -> void:
	_menu = Control.new()
	_menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_menu)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	v.offset_left = 72
	v.offset_right = 482
	v.offset_top = -322
	_menu.add_child(v)
	_label(v, 70, _bold, Color(0.98, 0.76, 0.12)).text = "LÄUFT DOCH!"
	var sub := _label(v, 17, _mono, Color(0.80, 0.84, 0.80))
	sub.text = "Ihr seid die Aushilfen auf der schlimmsten Kirmes\nDeutschlands. Schafft die Quote oder fliegt."
	var gap := Control.new()
	gap.custom_minimum_size.y = 8
	v.add_child(gap)
	_name = _edit(["Kalle", "Uschi", "Horst", "Gabi"].pick_random(), "Dein Name", v)
	_button("Allein spielen", v, func() -> void: game.start_solo(_name.text), true)
	var hh := HBoxContainer.new()
	hh.add_theme_constant_override("separation", 8)
	v.add_child(hh)
	var room := _button("Koop: Raum eröffnen", hh, func() -> void:
		_save()
		game.start_room(_name.text, _srv.text))
	room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_button("nur WLAN", hh, func() -> void: game.start_host(_name.text))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	v.add_child(h)
	_ip = _edit("", "Raum-Code (oder IP)", h)
	_button("Beitreten", h, func() -> void: 
		_save()
		game.start_join(_name.text, _ip.text, _srv.text))
	_srv = _edit("", "Spielserver (Link der Website)", v)
	_srv.max_length = 120
	_srv.text = _cfg.get_value("netz", "server", default_server())
	_srv.add_theme_font_size_override("font_size", 14)
	_q = _button("", v, func() -> void: set_quality((_q_idx + 1) % QUALITY.size()))
	_button("Feierabend", v, func() -> void: get_tree().quit())
	_msg = _label(v, 17, _mono, Color(1.0, 0.6, 0.4))


func _build_pause() -> void:
	_pause = Control.new()
	_pause.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause.visible = false
	_ui.add_child(_pause)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause.add_child(dim)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	v.offset_left = -230
	v.offset_right = 230
	v.offset_top = -210
	_pause.add_child(v)
	_label(v, 44, _bold, Color(0.98, 0.76, 0.12)).text = "ZIGARETTENPAUSE"
	var t := _label(v, 16, _mono)
	t.text = "WASD laufen   Shift rennen   Leertaste springen, loslassen\nE benutzen, packen, abstellen   R zweite Aktion, Tape\nLinksklick werfen, Eimer auskippen\nAm Sitz hängend: A und D zum Nachbarsitz\nF Taschenlampe   V sprechen (Koop)"
	_button("Weiter", v, toggle_pause, true)
	_mic = _button("Mikrofon: V halten", v, func() -> void:
		game.voice.mode = (game.voice.mode + 1) % 3
		_mic.text = "Mikrofon: %s" % ["V halten", "immer an", "aus"][game.voice.mode])
	_pause_q = _button("Grafikstufe umschalten", v, func() -> void: set_quality((_q_idx + 1) % QUALITY.size()))
	_button("Vollbild an/aus", v, func() -> void:
		var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN))
	_button("Zum Hauptmenü", v, func() -> void:
		_pause.visible = false
		game.to_menu())


func set_quality(i: int) -> void:
	_q_idx = clampi(i, 0, QUALITY.size() - 1)
	get_viewport().scaling_3d_scale = QUALITY[_q_idx][1]
	if game.world:
		game.world.set_graphics_quality(_q_idx)
	_cfg.set_value("grafik", "stufe", _q_idx)
	_cfg.save("user://einstellungen.cfg")
	if _q:
		_q.text = "Grafik: %s" % QUALITY[_q_idx][0]
	if _pause_q:
		_pause_q.text = "Grafik: %s" % QUALITY[_q_idx][0]


## Adresse des Vermittlers, die beim Bauen hinterlegt wurde
func default_server() -> String:
	return FileAccess.get_file_as_string("res://assets/server.json").strip_edges().trim_prefix("\"").trim_suffix("\"")


func _save() -> void:
	if _srv.text != default_server():
		_cfg.set_value("netz", "server", _srv.text)
	elif _cfg.has_section_key("netz", "server"):
		_cfg.erase_section_key("netz", "server")
	_cfg.save("user://einstellungen.cfg")


func menu_message(t: String) -> void:
	_msg.text = t


func show_menu(msg: String) -> void:
	_menu.visible = true
	_cam_ui.visible = false
	_pause.visible = false
	_clear_result()
	_post.set_shader_parameter("strength", 0.55)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	menu_message(msg)


func show_game() -> void:
	_menu.visible = false
	_cam_ui.visible = true
	_clear_result()
	_post.set_shader_parameter("strength", 1.0)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if game.me():
		game.me().controls = true
	_log.clear()
	toast("TAG %d. Der Chef will %s sehen. Bügel zu, Hebel hoch!" % [game.day, euro(game.quota)])


func paused() -> bool:
	return _pause.visible


func toggle_pause() -> void:
	if game._busy():
		return
	_pause.visible = not _pause.visible
	if game.me():
		game.me().controls = not _pause.visible
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if _pause.visible else Input.MOUSE_MODE_CAPTURED


func _clear_result() -> void:
	if _result:
		_result.queue_free()
		_result = null


func show_result(head: String, lines: Array, total: int, good: bool, day: int) -> void:
	_clear_result()
	_pause.visible = false
	if game.me():
		game.me().controls = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_result = Control.new()
	_result.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.add_child(_result)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_result.add_child(dim)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _box(Color(0.90, 0.87, 0.78), 34))
	p.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	p.offset_left = -330
	p.offset_right = 330
	p.offset_top = -300
	_result.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 9)
	p.add_child(v)
	var ink := Color(0.10, 0.10, 0.13)
	var s := _paper(v, 15, _mono, ink)
	s.text = "ABRECHNUNG  ·  KIRMES  ·  TAG %d" % day
	var h := _paper(v, 34, _bold, Color(0.08, 0.42, 0.16) if good else Color(0.70, 0.08, 0.06))
	h.text = head
	h.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	h.custom_minimum_size.x = 590
	for l in lines:
		_money_row(v, l[0], l[1], ink, 16)
	v.add_child(HSeparator.new())
	_money_row(v, "Bleibt in der Kasse", total, ink, 22)
	_button("Nächster Tag" if good else "Noch mal von vorn", v, func() -> void: game.ask("req_next", []), true)
	_button("Zum Hauptmenü", v, func() -> void: game.to_menu())


func _paper(parent: Control, size: int, font: Font, color: Color) -> Label:
	var l := _label(parent, size, font, color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	return l


func _money_row(parent: Control, text: String, amount: int, ink: Color, size: int) -> void:
	var h := HBoxContainer.new()
	parent.add_child(h)
	var a := _paper(h, size, _mono, ink)
	a.text = text
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var b := _paper(h, size, _mono, ink if amount >= 0 else Color(0.70, 0.08, 0.06))
	b.text = euro(amount)


static func euro(n: int) -> String:
	var s := str(absi(n))
	if s.length() > 3:
		s = s.left(-3) + "." + s.right(3)
	return ("−" if n < 0 else "") + s + " €"


func toast(t: String) -> void:
	if _toast_t > 1.0 and not _log.is_empty() and _log[-1] == t:
		return
	if _toast_t <= 0.0:
		_log.clear()
	_log.append(t)
	while _log.size() > 3:
		_log.pop_front()
	_toast.text = "\n".join(_log)
	_toast_t = 6.0


func glitch(a: float) -> void:
	_glitch = maxf(_glitch, a)


func _process(delta: float) -> void:
	_glitch = maxf(0.0, _glitch - delta * 1.3)
	_post.set_shader_parameter("glitch", _glitch)
	_toast_t -= delta
	_toast.modulate.a = clampf(_toast_t, 0.0, 1.0)
	if not _cam_ui.visible or game.me() == null:
		return
	_blink += delta
	var p = game.me()
	_tl.text = "%s REC   BODYCAM %02d\n%s" % ["●" if fmod(_blink, 1.2) < 0.7 else " ", game.names.keys().find(p.id) + 1, game.names[p.id].to_upper()]
	_tr.text = "TAG %d%s" % [game.day, "\nRAUM  " + game.room if game.room != "" else ""]
	var t: float = game.time_left
	_cd.text = "%d:%02d" % [int(t) / 60, int(t) % 60]
	_cd.add_theme_color_override("font_color", Color(1.0, 0.3, 0.2) if t < 60.0 and fmod(_blink, 1.0) < 0.6 else Color(0.93, 0.96, 0.93))
	_cash.text = "KASSE %s  /  QUOTE %s" % [euro(game.money), euro(game.quota)]
	_qbar.value = clampf(float(game.money) / game.quota, 0.0, 1.0)
	_list.text = "" if game.lying == 0 else "%d BEWUSSTLOSE SICHTBAR\nweniger Gäste, je %d € Strafe" % [game.lying, game.KO_FINE]
	_bl.text = "Panzertape: %d%s" % [game.tape, "\nEimer: voll" if game.held(p.id) == game.props[0].code() and game.bucket_full else ""]
	_buff.text = "● MIKRO" if p.talking else ""
	_dark.color.a = move_toward(_dark.color.a, 0.72 if p.ko_t > 0.0 else 0.0, delta * 2.0)
	var hanging: bool = p.state == p.HANG
	_bar.visible = p.progress > 0.01 or hanging
	_bar.value = p.progress if p.progress > 0.01 else p.grip
	_prompt.text = _prompt_text(p)


func _prompt_text(p: Node) -> String:
	if p.state == p.RAG:
		if p.ko_t > 0.0:
			return "K. O. %d s%s" % [ceili(p.ko_t), "" if game.names.size() < 2 else "\nRuf um Hilfe [V]. Wer kommt, darf dich ohrfeigen."]
		return ""
	var arg: int = p.target.get("arg", 0)
	var c = game.car
	var kind: String = p.target.get("kind", "")
	match kind:
		"lever":
			if c.jam:
				return "KLEMMT!"
			return "[E] schneller   [R] langsamer%s" % ("   [Linksklick] Hebel festkleben" if c.level > 0 and not c.lever_tape and game.tape > 0 else "")
		"estop":
			return "[E] NOTAUS   (Fahrgeld weg, ohne Bügel fliegen alle)"
		"bars":
			if c.bars:
				return "[E] Bügel öffnen%s" % ("" if c.still() else "   WÄHREND DER FAHRT?")
			return "[E] Bügel schließen"
		"hang":
			return "[E] An Sitz %d hängen!" % (arg + 1)
		"hanging":
			return "[A] [D] Nachbarsitz   [Leertaste] loslassen"
		"fix":
			return "Sitz %d ist locker!   [E halten] festziehen%s" % [arg + 1, "   [R] Tape drauf" if game.tape > 0 else ""]
		"missing":
			return "Sitz %d fehlt. Liegt hier irgendwo rum." % (arg + 1)
		"mount":
			return "[E] Als Sitz %d einhängen" % (arg + 1)
		"stuff":
			return "[E] In Sitz %d stopfen" % (arg + 1)
		"sit":
			return "[E] Selbst mitfahren"
		"seated":
			return "[Leertaste] %s" % ("Aussteigen" if c.still() else "Rausspringen")
		"pull":
			return "[E] Aus dem Sitz zerren"
		"guest":
			if p.target["ko"]:
				return "[E] Mit anpacken" if game.holders(p.target["code"]).size() == 1 else "[E] Wegschleifen   (zu zweit geht's schneller)"
			return "[E] Besucher packen"
		"mate":
			return "[E halten] Aufwecken   [R] Wegtragen"
		"prop":
			return "[E] " + {"bucket": "Eimer nehmen", "barrow": "Schubkarre schieben", "seat": "Sitz mitnehmen"}[game.prop(p.target["code"]).kind]
		"dixi":
			return "[E] Ins Dixi damit"
		"load":
			return "[E] In die Schubkarre"
		"barrel":
			return "[E] Eimer füllen"
		"motor":
			return "Motor %d %%%s" % [int(c.heat * 100.0), "   Da muss Wasser drauf!" if c.heat > 0.7 else ""]
		"carry":
			var k: int = game.held(p.id)
			if k == game.props[0].code():
				return "[Linksklick] Wasser marsch   [E] abstellen" if game.bucket_full else "Leer. Wasser gibt's im Fass.   [E] abstellen"
			return "[E] Loslassen" if k == game.props[1].code() else "[E] Loslassen   [Linksklick] werfen"
	if kind.begins_with("buy_"):
		var it: Dictionary = game.SHOP[kind.trim_prefix("buy_")]
		return "[E] %s kaufen, %d €\n%s" % [it["name"], it["cost"], it["info"]]
	return ""
