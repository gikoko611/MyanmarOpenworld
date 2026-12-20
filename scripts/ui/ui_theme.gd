class_name UITheme
extends RefCounted
## MIDNIGHT GOLD / LUXURY GOLD CYBER visual identity for all UI.

const BLACK := Color("#080705")
const DEEP_BLACK := Color("#0d0b08")
const DARK_BROWN := Color("#1c1409")
const BROWN := Color("#2c1f10")
const GOLD := Color("#d4a13a")
const GOLD_BRIGHT := Color("#ffe9a8")
const CHAMPAGNE := Color("#f0dca8")
const AMBER := Color("#ffb347")
const TEXT_COLOR := Color("#f2e6c8")
const TEXT_DIM := Color("#b9a67a")
const GREEN := Color("#7fc96a")
const RED := Color("#e0664a")
const BLUE := Color("#6fb4d8")


static func flat_style(bg: Color, border: Color, border_width: int = 2, radius: int = 12, margin: int = 12, shadow: bool = false) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_width)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = margin
	sb.content_margin_right = margin
	sb.content_margin_top = margin
	sb.content_margin_bottom = margin
	if shadow:
		sb.shadow_color = Color(0.85, 0.65, 0.2, 0.18)
		sb.shadow_size = 8
	return sb


static func build_theme() -> Theme:
	var theme: Theme = Theme.new()
	theme.default_font_size = 18

	theme.set_stylebox("normal", "Button", flat_style(Color(0.11, 0.085, 0.05, 0.92), GOLD, 1, 10, 10))
	theme.set_stylebox("hover", "Button", flat_style(Color(0.2, 0.15, 0.08, 0.96), GOLD_BRIGHT, 2, 10, 10))
	theme.set_stylebox("pressed", "Button", flat_style(Color(0.3, 0.22, 0.1, 0.98), GOLD_BRIGHT, 2, 10, 10))
	theme.set_stylebox("disabled", "Button", flat_style(Color(0.08, 0.07, 0.05, 0.7), Color(0.35, 0.3, 0.2), 1, 10, 10))
	theme.set_stylebox("focus", "Button", flat_style(Color(0, 0, 0, 0), GOLD_BRIGHT, 2, 10, 10))
	theme.set_color("font_color", "Button", CHAMPAGNE)
	theme.set_color("font_hover_color", "Button", GOLD_BRIGHT)
	theme.set_color("font_pressed_color", "Button", GOLD_BRIGHT)
	theme.set_color("font_disabled_color", "Button", Color(0.5, 0.45, 0.35))
	theme.set_font_size("font_size", "Button", 18)

	theme.set_stylebox("panel", "Panel", flat_style(Color(0.055, 0.045, 0.03, 0.92), Color(GOLD.r, GOLD.g, GOLD.b, 0.55), 1, 14, 14, true))
	theme.set_stylebox("panel", "PanelContainer", flat_style(Color(0.055, 0.045, 0.03, 0.93), Color(GOLD.r, GOLD.g, GOLD.b, 0.6), 1, 14, 14, true))
	theme.set_color("font_color", "Label", TEXT_COLOR)
	theme.set_font_size("font_size", "Label", 18)
	theme.set_color("font_color", "CheckBox", TEXT_COLOR)
	theme.set_color("font_color", "LineEdit", TEXT_COLOR)
	theme.set_stylebox("normal", "LineEdit", flat_style(Color(0.08, 0.06, 0.04, 0.9), GOLD, 1, 8, 8))
	theme.set_stylebox("normal", "ProgressBar", flat_style(Color(0.08, 0.06, 0.04, 0.9), Color(GOLD.r, GOLD.g, GOLD.b, 0.5), 1, 6, 2))
	theme.set_stylebox("fill", "ProgressBar", flat_style(GOLD, GOLD, 0, 6, 2))

	theme.set_stylebox("scroll", "VScrollBar", flat_style(Color(0.08, 0.06, 0.04, 0.6), Color(0, 0, 0, 0), 0, 6, 4))
	theme.set_stylebox("grabber", "VScrollBar", flat_style(Color(0.83, 0.63, 0.23, 0.8), GOLD, 0, 6, 4))
	theme.set_stylebox("grabber_highlight", "VScrollBar", flat_style(GOLD_BRIGHT, GOLD_BRIGHT, 0, 6, 4))
	theme.set_stylebox("grabber_pressed", "VScrollBar", flat_style(GOLD_BRIGHT, GOLD_BRIGHT, 0, 6, 4))
	return theme


static func make_label(text: String, size: int = 18, color: Color = TEXT_COLOR) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


static func make_button(text: String, min_size: Vector2 = Vector2(0, 46), font_size: int = 18) -> Button:
	var b: Button = Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.add_theme_font_size_override("font_size", font_size)
	b.focus_mode = Control.FOCUS_NONE
	return b


static func make_panel() -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	return p


static func make_bar(color: Color, height: int = 14) -> ProgressBar:
	var bar: ProgressBar = ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, height)
	bar.max_value = 100.0
	bar.value = 100.0
	bar.add_theme_stylebox_override("fill", flat_style(color, color, 0, 5, 1))
	bar.add_theme_stylebox_override("background", flat_style(Color(0.06, 0.05, 0.03, 0.85), Color(GOLD.r, GOLD.g, GOLD.b, 0.35), 1, 5, 1))
	return bar
