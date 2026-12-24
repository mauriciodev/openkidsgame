class_name FitLabel
extends Label
## A one-line label that shrinks its text when there isn't enough room.

@export var max_font_size := 40


func _ready() -> void:
	clip_text = true
	resized.connect(_fit)
	_fit()


## Sets the text, a translation key, and fits it.
func show_text(key: String) -> void:
	text = key
	_fit()


func _fit() -> void:
	var font := get_theme_font("font")
	var width := font.get_string_size(
		atr(text), HORIZONTAL_ALIGNMENT_LEFT, -1, max_font_size
	).x
	var fit := minf(1.0, size.x / maxf(width, 1.0))
	add_theme_font_size_override("font_size", maxi(1, floori(max_font_size * fit)))
