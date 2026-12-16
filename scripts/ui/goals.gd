extends CanvasLayer
var w: World
var id := ""
var optional := ""
var detail := ""
var idle := 0.0
var card := PanelContainer.new()
var title := UiKit.label("",17,Color("e9ad71"),3)
var body := UiKit.label("",24,UiKit.BONE)
var tip := UiKit.label("",20,Color("b1cacc"))
var transition: Tween
var previous := ""
var last := ""

func _ready() -> void:
	layer = 1
	add_child(card)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.025,0.039,0.047,0.84)
	style.border_color = Color("c18856")
	style.border_width_left = 3
	style.set_content_margin_all(16)
	card.add_theme_stylebox_override("panel",style)
	var box := VBoxContainer.new()
	card.add_child(box)
	card.theme = UiKit.theme()
	for l: Label in [title,body,tip]:
		box.add_child(l)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		l.custom_minimum_size.x = 365
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	card.hide()

func task(key: String) -> void:
	if key==id: return
	optional = ""
	previous = id
	id = key
	idle = 0
	detail = ""
	last = ""
	if transition: transition.kill()
	card.modulate.a = 0.25
	transition = create_tween()
	transition.tween_property(card,"modulate:a",1.0,0.38)

func level() -> int:
	if Settings.values.guidance<2: return 1
	var delay := 15.0+5*int(Settings.values.difficulty)
	return 3 if idle>=delay*2.25 else (2 if idle>=delay else 1)

func current_text() -> String:
	var run := w.survival
	if run.hidden:
		if w.story.checkpoint=="hunt":
			if id=="slip": return "S7_LEAVE"
			if w.phone.has_flashlight(): return "S7_DARK"
			return "S7_WAIT"
		return "S7_LEAVE" if run.hide_time>=6.0 else "S7_WAIT"
	if w.story.checkpoint=="ch2" and run.context()=="hide": return "S7_HIDE"
	if w.story.checkpoint=="hunt" and id in ["hunt","pipes","hold"]:
		return "G_pipes" if run.context()=="hide" else "G_hunt"
	return "G_"+id

func _process(dt: float) -> void:
	card.visible = w!=null and id!="" and not w.over and w.player.input_enabled and Settings.values.guidance>0
	if not card.visible: return
	idle += dt
	var active_key := current_text()
	var token := str([id,detail,optional,level(),active_key,TranslationServer.get_locale(),Settings.values.goal_alpha,Settings.values.goal_scale,get_viewport().get_visible_rect().size])
	if token==last: return
	last = token
	title.text = tr("V5_NOW")
	body.text = tr(active_key)
	var key := ("T_" if level()==3 else "H_")+active_key.trim_prefix("G_")
	var guide := tr(key) if level()>1 and tr(key)!=key else ""
	tip.text = detail+("\n" if detail!="" and guide!="" else "")+guide
	if optional!="" and active_key=="G_"+id: tip.text += ("\n" if tip.text!="" else "")+tr(optional)
	tip.visible = tip.text!=""
	card.self_modulate.a = Settings.values.goal_alpha
	for label: Label in [title,body,tip]: label.modulate.a = Settings.values.goal_alpha
	card.scale = Vector2.ONE*float(Settings.values.goal_scale)
	card.reset_size()
	if w.survival.panel: w.survival.panel.position.y = 54+card.size.y*card.scale.y
	card.position = Vector2(38,38)
