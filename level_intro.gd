extends Control
## One reusable world-canvas UI: anchors + containers own all text placement.
const DURATION := 1.8
var panel: PanelContainer
var center: CenterContainer
var title: Label
var number: Label
var mission: Label

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 50
	center = CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	panel = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(.018,.055,.12,.94)
	style.border_color = Color(.20,.79,.95,.9)
	style.border_width_top = 2
	style.border_width_bottom = 2
	style.corner_radius_top_left = 5
	style.corner_radius_top_right = 5
	style.corner_radius_bottom_left = 5
	style.corner_radius_bottom_right = 5
	panel.add_theme_stylebox_override("panel",style)
	center.add_child(panel)
	var padding := MarginContainer.new()
	for side in ["left","right"]: padding.add_theme_constant_override("margin_"+side,28)
	for side in ["top","bottom"]: padding.add_theme_constant_override("margin_"+side,18)
	panel.add_child(padding)
	var rows := VBoxContainer.new()
	rows.alignment = BoxContainer.ALIGNMENT_CENTER
	rows.add_theme_constant_override("separation",7)
	padding.add_child(rows)
	title = Label.new()
	number = Label.new()
	mission = Label.new()
	for label in [title,number,mission]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rows.add_child(label)
	title.add_theme_color_override("font_color",Color(.88,.98,1))
	number.add_theme_color_override("font_color",Color(.35,.87,1))
	mission.add_theme_color_override("font_color",Color(.65,.78,.84))
	mission.add_theme_font_size_override("font_size",17)
	mission.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	number.add_theme_font_size_override("font_size",25)
	hide()

func present(field: Vector2, city: String, level: int, detail: String, elapsed: float, duration: float, face: Font) -> void:
	size = field
	center.position = Vector2(0,177)
	center.size = Vector2(field.x,maxf(1,field.y-177))
	var width := minf(620,field.x-80)
	panel.custom_minimum_size = Vector2(width,150)
	mission.custom_minimum_size.x = width-56
	title.text = city
	number.text = "LEVEL %d" % level
	mission.text = detail
	mission.visible = not detail.is_empty()
	var font_size := 34
	while font_size > 18 and face.get_string_size(city,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x > width-56: font_size -= 1
	title.add_theme_font_size_override("font_size",font_size)
	for label in [title,number,mission]: label.add_theme_font_override("font",face)
	var t := clampf(elapsed/maxf(.01,duration),0,1)
	var alpha := minf(smoothstep(0,.16,t),1-smoothstep(.80,1,t))
	panel.modulate.a = alpha
	panel.pivot_offset = panel.size*.5
	panel.scale = Vector2.ONE*lerpf(.96,1,smoothstep(0,.18,t))
	show()
