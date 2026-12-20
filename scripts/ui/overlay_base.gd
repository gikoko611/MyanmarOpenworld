class_name OverlayBase
extends Control
## Shared glass-panel overlay with Midnight Gold styling.

signal closed

var panel: PanelContainer = null
var content: VBoxContainer = null
var title_label: Label = null
var _initialized: bool = false


func _init_overlay(title: String, panel_size: Vector2) -> void:
	if _initialized:
		return
	_initialized = true
	theme = UITheme.build_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.01, 0.008, 0.005, 0.62)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	panel = PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_top = 0.5
	panel.anchor_right = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -panel_size.x * 0.5
	panel.offset_top = -panel_size.y * 0.5
	panel.offset_right = panel_size.x * 0.5
	panel.offset_bottom = panel_size.y * 0.5
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(panel)

	content = VBoxContainer.new()
	content.add_theme_constant_override("separation", 10)
	panel.add_child(content)

	title_label = UITheme.make_label(title, 26, UITheme.GOLD_BRIGHT)
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	content.add_child(title_label)

	var line: ColorRect = ColorRect.new()
	line.color = Color(UITheme.GOLD.r, UITheme.GOLD.g, UITheme.GOLD.b, 0.45)
	line.custom_minimum_size = Vector2(0, 2)
	content.add_child(line)


func add_footer(extra_buttons: Array = []) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 10)
	for b in extra_buttons:
		row.add_child(b)
	var close_btn: Button = UITheme.make_button("CLOSE", Vector2(150, 46), 18)
	close_btn.pressed.connect(close_overlay)
	row.add_child(close_btn)
	content.add_child(row)
	return row


func close_overlay() -> void:
	visible = false
	GameState.paused = false
	closed.emit()


func clear_box(node: Node) -> void:
	for c in node.get_children():
		node.remove_child(c)
		c.queue_free()
