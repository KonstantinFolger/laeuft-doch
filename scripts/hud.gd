extends Node
## Bodycam-Bild, Einblendungen, Menue, Ergebnis.

const QUALITY := [["Niedrig", .55], ["Mittel", .75], ["Hoch", 1.0], ["Ultra", 1.0]]

var game: Node
var _post: ShaderMaterial
var _post_rect: ColorRect
var _bodycam := true
var _cam_toggle: Button
var _pause_cam: Button
var _ui: Control
var _cam_ui: Control
var _menu: Control
var _pause: Control
var _pause_status:Label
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
var sensitivity:=1.0
var field_of_view:=82.
var motion_strength:=1.0
var tutorial_enabled:=true
var tutorial_stage:=0
var _settings:Control
var _guide:Panel
var _vote_panel:Panel
var _vote_text:Label
var _guide_text:Label
var _guide_title:Label
var _guide_t:=0.
var _guide_start:=Vector3.ZERO
var _had_riders:=false
var _last_day:=0
var _sliders:Dictionary={}
var _settings_tutorial:Button


func _ready() -> void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	_mono = SystemFont.new()
	_mono.font_names = PackedStringArray(["Trebuchet MS", "Noto Sans", "DejaVu Sans", "Arial"])
	_bold = SystemFont.new()
	_bold.font_names = PackedStringArray(["Impact", "Arial Black", "DejaVu Sans", "Arial"])
	var l1 := CanvasLayer.new()
	l1.layer = 1
	add_child(l1)
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_post = ShaderMaterial.new()
	_post.shader = load("res://shaders/bodycam.gdshader")
	r.material = _post
	_post_rect = r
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
	_build_settings()
	_load_options()
	_bodycam = bool(_cfg.get_value("grafik", "bodycam", true))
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
	l.add_theme_color_override("font_outline_color", Color(0.01,0.035,0.04,.8))
	l.add_theme_constant_override("outline_size", 3)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func _plate(parent: Control, color: Color) -> Panel:
	var panel := Panel.new()
	panel.add_theme_stylebox_override("panel", _box(color))
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(panel)
	return panel


func _build_cam_ui() -> void:
	_cam_ui = Control.new()
	_cam_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cam_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_cam_ui)
	var badge := _plate(_cam_ui, Color(0.035,0.12,0.13,.91))
	badge.position = Vector2(22,20)
	badge.size = Vector2(270,132)
	var line := ColorRect.new()
	line.color = Color("dcb654")
	line.position = Vector2(22,20)
	line.size = Vector2(4,132)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cam_ui.add_child(line)
	_tl = _label(_cam_ui, 15, _mono, Color("c3d6c9"))
	_tl.position = Vector2(36,28)
	_tr = _label(_cam_ui, 18, _mono)
	_tr.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_tr.offset_left = -400
	_tr.offset_right = -34
	_tr.offset_top = 26
	_tr.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_cd = _label(_cam_ui, 34, _bold)
	_cd.position = Vector2(36,60)
	_cd.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_list = _label(_cam_ui, 16, _mono)
	_list.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_list.offset_left = -400
	_list.offset_right = -34
	_list.offset_top = 82
	_list.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_list.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_buff = _label(_cam_ui, 16, _mono, Color(1.0, 0.86, 0.5))
	_buff.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_buff.offset_left = -330
	_buff.offset_right = -34
	_buff.offset_top = -112
	_buff.offset_bottom = -26
	_buff.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_buff.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_buff.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_bl = _label(_cam_ui, 16, _mono, Color(0.78, 0.83, 0.78))
	_bl.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_bl.offset_left = 34
	_bl.offset_top = -92
	_bl.offset_bottom = -26
	_bl.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_cash = _label(_cam_ui, 18, _bold, Color("f5d378"))
	_cash.position = Vector2(36,103)
	_qbar = ProgressBar.new()
	_qbar.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_qbar.max_value = 1.0
	_qbar.show_percentage = false
	_qbar.add_theme_stylebox_override("background", _box(Color(0, 0, 0, 0.55)))
	_qbar.add_theme_stylebox_override("fill", _box(Color(0.35, 0.85, 0.30)))
	_qbar.offset_left = 36
	_qbar.offset_right = 278
	_qbar.offset_top = 132
	_qbar.offset_bottom = 140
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
	_prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt.offset_left = -290
	_prompt.offset_right = 290
	_prompt.offset_top = -112
	_prompt.offset_bottom = -68
	_prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bar = ProgressBar.new()
	_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_bar.offset_left = -110
	_bar.offset_right = 110
	_bar.offset_top = -132
	_bar.offset_bottom = -124
	_bar.max_value = 1.0
	_bar.show_percentage = false
	_bar.add_theme_stylebox_override("background", _box(Color(0, 0, 0, 0.55)))
	_bar.add_theme_stylebox_override("fill", _box(Color(0.95, 0.78, 0.15)))
	_cam_ui.add_child(_bar)
	_toast = _label(_cam_ui, 19, _mono, Color(1.0, 0.86, 0.35))
	_toast.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_toast.offset_left = 24
	_toast.offset_right = 330
	_toast.offset_top = 164
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_guide=_plate(_cam_ui,Color(0.025,.095,.105,.94))
	_guide.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_guide.offset_left=22
	_guide.offset_right=322
	_guide.offset_top=-242
	_guide.offset_bottom=-112
	_guide_title=_label(_guide,16,_bold,Color("f7c75d"))
	_guide_title.position=Vector2(12,8)
	_guide_text=_label(_guide,15,_mono,Color("e5ead7"))
	_guide_text.position=Vector2(12,32)
	_guide_text.size=Vector2(278,94)
	_guide_text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	_guide.visible=false
	_vote_panel=_plate(_cam_ui,Color(.12,.07,.045,.95))
	_vote_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_vote_panel.offset_left=-200
	_vote_panel.offset_right=200
	_vote_panel.offset_top=19
	_vote_panel.offset_bottom=119
	_vote_text=_label(_vote_panel,17,_mono,Color("ffdc86"))
	_vote_text.position=Vector2(12,9)
	_vote_text.size=Vector2(376,90)
	_vote_text.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	_vote_text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	_vote_panel.hide()


func _box(c: Color, margin := 0.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(6)
	s.set_content_margin_all(margin)
	return s


func _button(text: String, parent: Control, action: Callable, accent := false) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_override("font", _mono)
	b.add_theme_font_size_override("font_size", 19)
	b.add_theme_stylebox_override("normal", _box(Color(0.90, 0.66, 0.06) if accent else Color(0.055, 0.20, 0.22, 0.95), 11))
	b.add_theme_stylebox_override("hover", _box(Color(1.0, 0.78, 0.16) if accent else Color(0.13, 0.31, 0.31, 0.98), 11))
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
	v.add_theme_constant_override("separation", 8)
	v.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	v.offset_left = 54
	v.offset_right = 520
	v.offset_top = -316
	var backdrop := _plate(_menu, Color(0.025,0.075,0.085,.94))
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	backdrop.offset_left = 20
	backdrop.offset_right = 554
	backdrop.offset_top = -340
	backdrop.offset_bottom = 340
	_menu.add_child(v)
	_label(v, 14, _bold, Color("d9b560")).text = "★   KIRMESBETRIEB   /   SEIT IRGENDWANN   ★"
	_label(v, 56, _bold, Color("ffd574")).text = "LÄUFT DOCH!"
	var sub := _label(v, 17, _mono, Color(0.80, 0.84, 0.80))
	sub.text = "Die schlimmste Kirmes Deutschlands.\nSchafft die Quote oder fliegt."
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
	var vis:=HBoxContainer.new()
	vis.add_theme_constant_override("separation",6)
	v.add_child(vis)
	_q = _button("", vis, func() -> void: set_quality((_q_idx + 1) % QUALITY.size()))
	_q.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_cam_toggle = _button("Bodycam", vis, func() -> void: set_bodycam(not _bodycam))
	_cam_toggle.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_button("Einstellungen",v,_open_settings)
	_button("Feierabend", v, func() -> void: game.shutdown())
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
	v.add_theme_constant_override("separation", 8)
	v.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	v.offset_left = -230
	v.offset_right = 230
	v.offset_top = -260
	var plate := _plate(_pause, Color(0.025,0.08,0.09,.98))
	plate.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	plate.offset_left = -276
	plate.offset_right = 276
	plate.offset_top = -284
	plate.offset_bottom = 284
	_pause.add_child(v)
	_label(v, 44, _bold, Color(0.98, 0.76, 0.12)).text = "ZIGARETTENPAUSE"
	_pause_status=_label(v,15,_mono,Color("f7c75d"))
	var t := _label(v, 16, _mono)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.text = "WASD laufen   Shift rennen   Leertaste springen, loslassen\nE benutzen, packen, abstellen   R zweite Aktion, Tape\nLinksklick werfen, Eimer auskippen\nAm Sitz hängend: A und D zum Nachbarsitz\nF Taschenlampe   V sprechen (Koop)"
	_button("Weiter", v, toggle_pause, true)
	_mic = _button("Mikrofon: V halten", v, func() -> void:
		game.voice.mode = (game.voice.mode + 1) % 3
		_mic.text = "Mikrofon: %s" % ["V halten", "immer an", "aus"][game.voice.mode])
	var vis:=HBoxContainer.new()
	v.add_child(vis)
	_pause_q = _button("Grafikstufe umschalten", vis, func() -> void: set_quality((_q_idx + 1) % QUALITY.size()))
	_pause_q.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_pause_cam = _button("Bodycam", vis, func() -> void: set_bodycam(not _bodycam))
	_pause_cam.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_button("Einstellungen",v,_open_settings)
	_button("Vollbild an/aus", v, func() -> void:
		var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN))
	_button("Zum Hauptmenü", v, func() -> void:
		_pause.visible = false
		game.to_menu())


func _build_settings()->void:
	_settings=Control.new()
	_settings.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.add_child(_settings)
	var dim:=ColorRect.new()
	dim.color=Color(0,0,0,.78)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_settings.add_child(dim)
	var p:=PanelContainer.new()
	p.add_theme_stylebox_override("panel",_box(Color(.028,.095,.105,.99),18.))
	p.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	p.offset_left=-290
	p.offset_right=290
	p.offset_top=-304
	p.offset_bottom=304
	_settings.add_child(p)
	var v:=VBoxContainer.new()
	v.add_theme_constant_override("separation",7)
	p.add_child(v)
	_label(v,34,_bold,Color("f3c76c")).text="BETRIEBSEINSTELLUNGEN"
	_label(v,15,_mono,Color("b1cdc4")).text="FÜR DEINE AUSHILFE · SOFORT WIRKSAM"
	_setting_slider(v,"Musik", "Musik",0.,100.,1.,65.)
	_setting_slider(v,"Geräusche","Effekte",0.,100.,1.,85.)
	_setting_slider(v,"Mitspieler","Stimmen",0.,100.,1.,100.)
	_setting_slider(v,"Mausempfindlichkeit","sensitivity",.35,2.5,.05,1.)
	_setting_slider(v,"Sichtfeld (vertikal)","fov",65.,105.,1.,82.)
	_setting_slider(v,"Kamerabewegung","motion",0.,1.5,.05,1.)
	_settings_tutorial=_button("Einweisung: an",v,func()->void:toggle_tutorial())
	var controller:=_label(v,14,_mono,Color("b1cdc4"))
	controller.text="Controller: Sticks laufen/schauen · X benutzen · Y zweiter Griff\nA springen · B schubsen · LB rennen · RB werfen · Start Pause"
	_button("Standard wiederherstellen",v,func()->void:
		for key in _sliders:
			_sliders[key].value={"Musik":65.,"Effekte":85.,"Stimmen":100.,"sensitivity":1.,"fov":82.,"motion":1.}[key])
	_button("Zurück",v,_close_settings,true)
	_settings.hide()

func _setting_slider(v:VBoxContainer,title:String,key:String,lo:float,hi:float,step:float,default:float)->void:
	var row:=HBoxContainer.new()
	v.add_child(row)
	var name:=_label(row,17,_mono)
	name.text=title
	name.custom_minimum_size.x=204.
	var slider:=HSlider.new()
	slider.min_value=lo
	slider.max_value=hi
	slider.step=step
	slider.value=default
	slider.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	slider.custom_minimum_size.y=30.
	row.add_child(slider)
	var readout:=_label(row,16,_mono,Color("f7cb72"))
	readout.custom_minimum_size.x=56
	readout.text=_setting_value(key,default)
	slider.value_changed.connect(func(value:float)->void:
		readout.text=_setting_value(key,value)
		_apply_option(key,value))
	_sliders[key]=slider

func _setting_value(key:String,value:float)->String:
	if key in ["Musik","Effekte","Stimmen"]:return "%d%%"%roundi(value)
	if key=="fov":return "%d°"%roundi(value)
	return "%.2f"%value

func _apply_option(key:String,value:float,save:=true)->void:
	if key in ["Musik","Effekte","Stimmen"]:
		var bus:=AudioServer.get_bus_index(key)
		if bus>=0:
			AudioServer.set_bus_mute(bus,value<=0.)
			AudioServer.set_bus_volume_db(bus,linear_to_db(maxf(value/100.,.0001)))
	elif key=="sensitivity":sensitivity=value
	elif key=="motion":motion_strength=value
	elif key=="fov":
		field_of_view=value
		if game.me() and game.me().cam:game.me().cam.fov=value
	if save:
		_cfg.set_value("spiel",key,value)
		_cfg.save("user://einstellungen.cfg")

func _load_options()->void:
	for key in _sliders:
		var slider:HSlider=_sliders[key]
		var value:float=clampf(float(_cfg.get_value("spiel",key,slider.value)),slider.min_value,slider.max_value)
		slider.value=value
		_apply_option(key,value,false)
	tutorial_enabled=bool(_cfg.get_value("spiel","einweisung",true))
	_settings_tutorial.text="Einweisung: an" if tutorial_enabled else "Einweisung: aus"

func _open_settings()->void:
	_settings.show()
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

func _close_settings()->void:
	_settings.hide()
	if not _pause.visible and not _menu.visible and game.phase==game.Phase.WORK:
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func toggle_tutorial()->void:
	tutorial_enabled=not tutorial_enabled
	_cfg.set_value("spiel","einweisung",tutorial_enabled)
	_cfg.save("user://einstellungen.cfg")
	_settings_tutorial.text="Einweisung: an" if tutorial_enabled else "Einweisung: aus"
	if tutorial_enabled:
		tutorial_stage=0
		_guide_t=0.
		_had_riders=false
		if game.me():_guide_start=game.me().global_position
	else:_guide.hide()

func _tutorial(delta:float,p:Node)->void:
	if not tutorial_enabled or game.day!=1 or game.phase!=game.Phase.WORK or _pause.visible or _settings.visible or tutorial_stage>=7:
		_guide.hide()
		return
	_guide_t+=delta
	var count:=0
	for k in game.seats:
		if k<0:count+=1
	if count>0:_had_riders=true
	if tutorial_stage==0 and (p.global_position.distance_to(_guide_start)>2. or _guide_t>8.):tutorial_stage=1
	if tutorial_stage==1 and (game.guest(game.held(p.id))!=null or count>0):tutorial_stage=2
	if tutorial_stage==2 and count>0:tutorial_stage=3
	if tutorial_stage==3 and game.car.bars:tutorial_stage=4
	if tutorial_stage==4 and game.car.level>=1:tutorial_stage=5
	if tutorial_stage==5 and (game.earned>0 or (_had_riders and count==0)):tutorial_stage=6;_guide_t=0.
	if tutorial_stage==6 and _guide_t>16.:tutorial_stage=7
	# If the crew progressed before a late join, keep the guide relevant.
	if tutorial_stage<5 and _had_riders and game.car.level>0:tutorial_stage=5
	_guide.visible=tutorial_stage<7
	var titles:=["ANFANGEN","GÄSTE HOLEN","EINSTEIGEN","SICHERN","FAHREN","KASSE MACHEN","PANNEN & QUOTE"]
	var steps:=["WASD laufen · Maus schauen. Drehwurm und Gäste stehen direkt vor dir.",
		"Bügel offen lassen. Gäste steigen von selbst ein; mit E kannst du nachhelfen.",
		"Zum leeren Sitz und mit E hineinstopfen – oder auf die automatische Besetzung warten.",
		"Warte auf mehrere besetzte Sitze. Am Pult den Bügelschalter ansehen und E drücken.",
		"Hebel ansehen: E schneller, R langsamer. Stufe 2–3 ist am Anfang gut.",
		"Geld wächst während der Fahrt. Mit R anhalten, Bügel öffnen. Gäste bezahlen beim Aussteigen.",
		"Motor heiß? Eimer am Fass füllen, draufkippen. Lose Schraube: E halten, Maus kreisen." if game.names.size()==1 else "Teilt euch auf: Drehwurm, Riesenrad, Hilde und Geisterbahn. Panne? Hinweis am Wartungspult lesen."]
	if tutorial_stage<7:
		_guide_title.text="%d/7 · %s  [F1]"%[tutorial_stage+1,titles[tutorial_stage]]
		_guide_text.text=steps[tutorial_stage]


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
	set_bodycam(_bodycam)


## Optionaler Bildfilter, auf Niedrig immer aus.
func set_bodycam(enabled: bool) -> void:
	_bodycam = enabled
	_post_rect.visible = enabled and _q_idx > 0
	_post.set_shader_parameter("strength", 0.16)
	_cfg.set_value("grafik", "bodycam", enabled)
	_cfg.save("user://einstellungen.cfg")
	var title := "Bodycam: dezent" if enabled else "Bodycam: aus"
	if enabled and _q_idx == 0:
		title = "Bodycam: aus (Niedrig)"
	if _cam_toggle:
		_cam_toggle.text = title
	if _pause_cam:
		_pause_cam.text = title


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
	get_tree().paused=false
	_settings.hide()
	_menu.visible = true
	_cam_ui.visible = false
	_pause.visible = false
	_clear_result()
	_post.set_shader_parameter("strength", 0.10)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	menu_message(msg)


func show_game() -> void:
	get_tree().paused=false
	_settings.hide()
	_menu.visible = false
	_cam_ui.visible = true
	_clear_result()
	_post.set_shader_parameter("strength", 0.16)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if game.me():
		game.me().controls = true
		game.me().cam.fov=field_of_view
		_guide_start=game.me().global_position
	if game.day==1:
		tutorial_stage=0
		_guide_t=0.
		_had_riders=false
	_log.clear()
	toast("TAG %d. Der Chef will %s sehen. Bügel zu, Hebel hoch!" % [game.day, euro(game.quota)])


func paused() -> bool:
	return _pause.visible or _settings.visible


func toggle_pause() -> void:
	if _settings.visible:
		_close_settings()
		return
	if game._busy():
		return
	_pause.visible = not _pause.visible
	if game.me():
		game.me().controls = not _pause.visible
	var offline:=multiplayer.multiplayer_peer is OfflineMultiplayerPeer
	# A private match may stop completely; an open LAN/relay host must not
	# freeze the other players or prevent late joins.
	_pause_status.text="Zeit angehalten." if offline else "Koop läuft weiter. Die anderen schuften."
	get_tree().paused=offline and _pause.visible
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if _pause.visible else Input.MOUSE_MODE_CAPTURED

func _input(event:InputEvent)->void:
	if not get_tree().paused or not _pause.visible:return
	if (event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_ESCAPE) or (event is InputEventJoypadButton and event.pressed and event.button_index==JOY_BUTTON_START):
		get_viewport().set_input_as_handled()
		toggle_pause()


func _clear_result() -> void:
	if _result:
		_result.queue_free()
		_result = null


func show_result(head: String, lines: Array, total: int, good: bool, day: int) -> void:
	get_tree().paused=false
	_clear_result()
	_settings.hide()
	_pause.visible = false
	_menu.visible=false
	_cam_ui.visible=false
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
	var paper := _box(Color("f0dfb8"), 30)
	paper.border_color = Color("b18c49")
	paper.set_border_width_all(3)
	p.add_theme_stylebox_override("panel", paper)
	p.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	p.offset_left = -330
	p.offset_right = 330
	p.offset_top = -310
	p.offset_bottom=310
	_result.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	p.add_child(v)
	var ink := Color(0.10, 0.10, 0.13)
	var s := _paper(v, 15, _mono, ink)
	s.text = "★   TAGESKASSE   ·   KIRMES   ·   TAG %d" % day
	var h := _paper(v, 34, _bold, Color(0.08, 0.42, 0.16) if good else Color(0.70, 0.08, 0.06))
	h.text = head
	h.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	h.custom_minimum_size.x = 560
	var scroll:=ScrollContainer.new()
	scroll.name="AbrechnungZeilen"
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	v.add_child(scroll)
	var rows:=VBoxContainer.new()
	rows.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation",4)
	scroll.add_child(rows)
	for l in lines:
		if l[1]==null:
			var award:=_paper(rows,14,_mono,Color("79522c"))
			award.text="★ "+str(l[0])
			award.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		else:_money_row(rows, l[0], l[1], ink, 16)
	v.add_child(HSeparator.new())
	_money_row(v, "Bleibt in der Kasse", total, ink, 22)
	_button("Nächster Tag" if good else "Noch mal von vorn", v, func() -> void: game.ask("req_next", []), true)
	_button("Zum Hauptmenü", v, func() -> void: game.to_menu())


func _paper(parent: Control, size: int, font: Font, color: Color) -> Label:
	var l := _label(parent, size, font, color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	l.add_theme_constant_override("outline_size",0)
	return l


func _money_row(parent: Control, text: String, amount: int, ink: Color, size: int) -> void:
	var h := HBoxContainer.new()
	parent.add_child(h)
	var a := _paper(h, size, _mono, ink)
	a.text = text
	a.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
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
	_glitch = maxf(_glitch, a * .35)


func _process(delta: float) -> void:
	_glitch = maxf(0.0, _glitch - delta * 1.3)
	_post.set_shader_parameter("glitch", _glitch)
	_toast_t -= delta
	_toast.modulate.a = clampf(_toast_t, 0.0, 1.0)
	if not _cam_ui.visible or game.me() == null:
		return
	_blink += delta
	var p = game.me()
	_tutorial(delta,p)
	var casino=game.gamble
	_vote_panel.visible=casino.vote_active and game.phase==game.Phase.WORK
	if _vote_panel.visible:
		var yes:=0
		var no:=0
		for pid in casino.votes:
			if not game.names.has(pid):continue
			if casino.votes[pid]:yes+=1
			else:no+=1
		var mine:String="Deine Stimme: "+("JA" if casino.votes[p.id] else "NEIN") if casino.votes.has(p.id) else "[J] Ja  ·  [N] Nein"
		_vote_text.text="CHEF · MÜNZWURF (%ds)\nDoppelte Einnahmen oder Hälfte weg.\n%s   ·   %d:%d"%[ceili(casino.vote_timer),mine,yes,no]
	_tl.text = "TAG %d   ·   %s" % [game.day, str(game.names[p.id]).to_upper().left(16)]
	_tr.text = "TAG %d%s" % [game.day, "\nRAUM  " + game.room if game.room != "" else ""]
	var t: float = game.time_left
	_cd.text = "%d:%02d" % [int(t) / 60, int(t) % 60]
	_cd.add_theme_color_override("font_color", Color(1.0, 0.3, 0.2) if t < 60.0 and fmod(_blink, 1.0) < 0.6 else Color(0.93, 0.96, 0.93))
	_cash.text = "%s / %s" % [euro(game.money), euro(game.quota)]
	_qbar.value = clampf(float(game.money) / game.quota, 0.0, 1.0)
	var waiting_riders:=0
	var paid_riders:=0
	for k in game.seats:
		var guest=game.guest(k)
		if guest:
			if guest.paid:paid_riders+=1
			elif not guest.ko:waiting_riders+=1
	var waiting_queue:=0
	for guest in game.actors:
		if guest.state in [guest.QUEUE,guest.BOARD]:waiting_queue+=1
	_list.text="DREHWURM · %d bereit · %d warten"%[waiting_riders,waiting_queue]
	if paid_riders>0:_list.text+=" · %d bezahlt"%paid_riders
	if game.lying>0:_list.text+="\n%d BEWUSSTLOSE SICHTBAR · je %d € Strafe"%[game.lying,game.KO_FINE]
	_bl.text = "Panzertape: %d%s" % [game.tape, "\nEimer: voll" if game.held(p.id) == game.props[0].code() and game.bucket_full else ""]
	_buff.text = ("KLATSCHNASS  ·  %d s\n" % ceili(p.wet) if p.wet>0 else "") + ("● MIKRO\n" if p.talking else "") + game.service_text(p.id)
	if game.side:
		var nearby:=side_status(p.global_position)
		if not nearby.is_empty():_buff.text+="\n"+nearby
	if game.events and game.events.current>=0:
		_buff.text+="\n"+game.events.NAMES[game.events.current]+" · %ds"%ceili(game.events.remaining)
		if game.events.current==0:
			_buff.text+="\n"+fuse_status(p.id)
			if game.names.size()>1:
				_buff.text+="\n"+("Notstrom am Drehwurm bereit" if game.events.emergency_ready() else "Notstrom links in %d s"%ceili(game.events.emergency_wait()))
		elif game.events.current==1:
			_buff.text+="\n"+("Keine Gäste-Strafe · Rauchen verboten" if game.lying==0 else ko_hint(p.id))
		elif game.events.current==5:
			var gain:=clampi(game.earned-game.events.base_earned,0,30)
			_buff.text+="\nBonus: %d / 30 € bezahlt"%gain
		elif game.events.current==6:_buff.text+="\nTape am Hof · optional"
	if game.friend_tape.has(p.id):_buff.text+="\nFESTGETAPET · [T] Lösen"
	if game.smoke.is_calm(p.id):_buff.text+="\nRUHIGE HÄNDE · %ds"%ceili(game.smoke.calm[p.id])
	if not game.smoke.fires.is_empty():_buff.text+="\nBRAND · WASSER!"
	# The status column grows upwards; the centred use prompt and the left-hand
	# tutorial have their own lanes even at 1280×720.
	_buff.offset_top=-maxf(112.,_buff.get_minimum_size().y+27.)
	_dark.color.a = move_toward(_dark.color.a, 0.72 if p.ko_t > 0.0 else 0.0, delta * 2.0)
	var hanging: bool = p.state == p.HANG
	_bar.visible = p.progress > 0.01 or hanging
	_bar.value = p.progress if p.progress > 0.01 else p.grip
	_prompt.text = _prompt_text(p)
	# Winde only handles input while standing or in a cart.
	if p.state in [p.WALK,p.CART]:
		for cart in game.carts:
			if cart.owner_id==p.id:
				var dest: String="Cart" if cart.hook_id<0 else game.world.ufer.anchor_types[cart.hook_id-1]
				_prompt.text+="\nWinde · %s · [Q] Lösen"%dest
				break
			elif cart.driver==p.id or (p.state==p.WALK and not cart.driver and cart.position.distance_to(p.position)<3.8 and not game.held(p.id)):
				_prompt.text+="\n[Q] Winde · Baum, Fels oder Cart anvisieren"
				break
	_fit_prompt()


func _fit_prompt()->void:
	# Keep long carried-object/winch and two-line repair hints in the
	# existing centre lane. The repair/grip bar stays above the text.
	_prompt.offset_top=-maxf(112.,_prompt.get_minimum_size().y+68.)
	_bar.offset_top=_prompt.offset_top-20.
	_bar.offset_bottom=_prompt.offset_top-12.


# Help crews allocate the existing emergency task without guessing who is closest.
func fuse_status(id:int)->String:
	var solo:bool=game.names.size()==1
	var choice:Dictionary=game.events.suggested_fuse()
	if choice.is_empty():
		if not solo:return "Sicherung · Niemand frei"
		var me:Node=game.players.get(id)
		if me and me.state==me.RAG:return "Notsicherung links · Erst aufstehen"
		if me and me.state!=me.WALK:return "Notsicherung links · Erst aussteigen"
		return "Notsicherung links · Hände frei!"
	var local:bool=int(choice["index"])==3
	var name:String="Du" if int(choice["id"])==id else str(game.names.get(choice["id"],"Crew")).left(12)
	var eta:=ceili(float(choice["eta"]))
	if local and solo:return "Notsicherung links · %d m · ~%d s"%[roundi(choice["distance"]),eta]
	return "%s · %s %d m · ~%d s"%["Notstrom links" if local else "Sicherung Hof",name,roundi(choice["distance"]),eta]

# The existing TÜV warning shouldn't leave a crew searching the entire
# park for a body from another ride. No marker, new penalty or host state.
func ko_hint(id:int)->String:
	var p:Node=game.players.get(id)
	if not p:return "Gäste verstecken · Dixi!"
	var closest:=INF
	var at:=Vector3.ZERO
	var moving:=0
	for a in game.actors:
		if not a.ko or a.state==a.HIDDEN:continue
		if game.held(id)==a.code():return "Du schleppst · Ins nächste Dixi!"
		if not game.holders(a.code()).is_empty() or game.cargo==a.code() or game.cart_for_cargo(a.code())!=null:
			moving+=1
			continue
		var d:float=p.global_position.distance_to(a.centre())
		if d<closest:closest=d;at=a.centre()
	if closest==INF:return "Crew transportiert Gäste · Dixi!" if moving>0 else "Bewusstlose suchen · Dixi!"
	var zone:="Drehwurm"
	var zone_d:float=game.car.PANEL.distance_to(at)
	for i in 3:
		var d:float=game.side.CONTROLS[i].distance_to(at)
		if d<zone_d:zone=game.side.NAMES[i];zone_d=d
	if zone_d>38.:zone="Gelände"
	return "Nächster K. O. · %s %d m · Dixi"%[zone,roundi(closest)]


# Faults elsewhere are summarized, not allowed to conceal the ride the
# player is actually working on. Wear and paid fares already come from host.
func side_status(pos:Vector3)->String:
	var nearest:=-1
	var closest:=24.0
	var faulted:=0
	var closest_fault:=-1
	var fault_distance:=INF
	for i in 3:
		var distance:=minf(pos.distance_to(game.side.CONTROLS[i]),pos.distance_to(game.side.REPAIRS[i]))
		if distance<closest:nearest=i;closest=distance
		if game.side.states[i]["fault"]:
			faulted+=1
			if distance<fault_distance:closest_fault=i;fault_distance=distance
	if nearest>=0:
		var s:Dictionary=game.side.states[nearest]
		var status:String=game.side.NAMES[nearest].to_upper()+" · "
		if s["fault"]:
			status+="PANNE"
			faulted-=1
		else:
			status+="%d €"%int(s["total"])
			status+="\nVerschleiß %d%% · %s"%[roundi(clampf(float(s["wear"]),0.,1.)*100.),"kühlt ab" if int(s["level"])==0 else "Stufe %d"%int(s["level"])]
		if not s["fault"] and s["check_ready"]:status+=" · Kontrollgang %d €"%game.side.CHECK_PAY
		if faulted>0:status+=" · %d weitere Panne(n)"%faulted
		return status
	if closest_fault>=0:return game.side.NAMES[closest_fault]+": PANNE"+(" · +%d"%(faulted-1) if faulted>1 else "")
	return ""


func _prompt_text(p: Node) -> String:
	if p.state == p.RAG:
		if p.friend_carry_t>0. and not game.holders(p.id).is_empty():
			return "MITGENOMMEN · [Leertaste] Befreien"
		if p.ko_t > 0.0:
			return "K. O. %d s%s" % [ceili(p.ko_t), "" if game.names.size() < 2 else "\nRuf um Hilfe [V]. Wer kommt, darf dich ohrfeigen."]
		if p.current_t>0.:return "IM BACH · Treibst zum Ufer."
		return "UMGEFALLEN · Stehst gleich wieder auf."
	var arg: int = p.target.get("arg", 0)
	var c = game.car
	var kind: String = p.target.get("kind", "")
	match kind:
		"cart_drive":
			var cart = game.carts[arg]
			return "%s   ·   [WASD] Fahren   [Shift] Bremse   [E] Aussteigen" % cart.status() if cart.driver==p.id else "[E] Aussteigen   ·   Nicht der Fahrer."
		"cart_enter":
			return "[E] Einsteigen"
		"cart_push":
			return "[E halten] Wagen freischieben · %d %%" % int(game.carts[arg].push_progress*100)
		"cart_load":
			return "[E] Auf die Ladefläche"
		"cart_unload":
			return "[E] Ladung abladen"
		"deliver":
			return "[E] %s liefern · %d €" % [game.service_load(),game.service_pay()]
		"event_action":
			return game.events.hint(arg)
		"gamble_slot":
			return "[E] %d € aus Kasse einsetzen · Limit noch %d €"%[game.gamble.BETS[arg],game.gamble.loss_remaining()]
		"gamble_hit":
			return "[E] Draufhauen" if game.gamble.slot_jammed else "[E] Draufhauen? Der Automat hat nichts getan."
		"gamble_shell_start":
			return "[E] Hütchen spielen · 10 €"
		"gamble_shell_pick":
			return "[E] Hütchen %d öffnen"%[arg+1]
		"gamble_shell_shove":
			return "[G] Betrüger schubsen · 10 € zurück"
		"side_control":
			return game.side.control_hint(arg,p.id)
		"side_repair":
			return game.side.repair_hint(arg,p.id,true)+(" · [R] Tape" if game.tape>0 and game.side.states[arg]["fault"] else "")
		"lever":
			# Match the existing host conditions. Don't advertise a command
			# which is currently rejected without a change at the panel.
			if game.world.power<.2:return "KEIN STROM · Sicherung einschalten!"
			if c.jam:return "KLEMMT · Motor mit Wasser kühlen!"
			if c.level==0 and c.heat>.75:return "MOTOR ZU HEISS · Wasser!"
			if c.stop_t>0.:return "NOTAUS · %ds bis Neustart%s"%[ceili(c.stop_t)," · [R] langsamer" if c.level>0 else ""]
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
			return "[Shift] Festhalten · [T] Kumpel sichern · [A/D] wechseln · [Leertaste] loslassen"
		"fix":
			return "[E + Maus im Kreis] %s · [T] festhalten%s"%[game.repair.adjective(arg)," · [R] Tape" if game.tape>0 else ""]
		"repair_patch":return "[E] Pfusch dran"
		"repair_cable":return "[E] Kabel wählen" if arg<3 else "[E] Kabel hier stecken"
		"repair_help":return "[E halten] An den Beinen sichern"
		"repair_motor":return "[G / Linksklick] Gegen Motor hauen"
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
		"friend":
			return "[E] Abklatschen · [R] Packen · [G] Schubsen · [T] Tape"
		"mate":
			return "[E halten] Aufwecken   [R] Wegtragen"
		"prop":
			return "[E] " + {"bucket": "Eimer nehmen", "barrow": "Schubkarre schieben", "seat": "Sitz mitnehmen", "service": "Ersatzteilkiste nehmen", "side_part":"Defektes Teil nehmen","cigpack":"Kippenschachtel nehmen","kippe":"Kippe nehmen","wurst":"Bratwurst nehmen","kaugummi":"Kaugummi nehmen","dixituer":"Dixi-Tür nehmen","schraube":"Schraube nehmen"}[game.prop(p.target["code"]).kind]
		"dixi":
			var count:int=game.dixi[arg]
			if count>=c.DIXI_ROOM:return "VOLL · Nächstes Dixi nehmen."
			return "[E] Ins Dixi damit · %d/%d"%[count,c.DIXI_ROOM]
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
			var prop=game.prop(k)
			if prop and prop.kind=="cigpack":return "KIRMESLUFT · %d Stück · [R] Kippe nehmen · [E] ablegen · [Linksklick] werfen"%game.smoke.packs_left
			if prop and prop.kind=="kippe":
				var action:="Ausgeraucht" if game.smoke.spent_cigs.has(k) else ("[R] Ziehen" if game.smoke.lit.has(k) else "[R] Anzünden")
				return action+" · [C] wegschnippen · [H] zustecken\n[E] ablegen · [Linksklick] werfen"
			var prefix:="Hände voll · " if p.target.get("hands_full_control",false) else ""
			return prefix+("[E] Loslassen" if k==game.props[1].code() else "[E] Loslassen   [Linksklick] werfen")
	if kind.begins_with("buy_"):
		var it: Dictionary = game.SHOP[kind.trim_prefix("buy_")]
		return "[E] %s kaufen, %d €\n%s" % [it["name"], it["cost"], it["info"]]
	return ""
