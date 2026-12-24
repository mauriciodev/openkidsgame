class_name GameCard
extends Button
## A home screen button for one game.

const TITLE_FONT_SIZE := 40


func setup(game: GameDefinition) -> void:
	%Icon.texture = game.icon
	%Title.text = game.title_key
	var style: StyleBoxFlat = get_theme_stylebox("normal").duplicate()
	style.bg_color = game.color
	for state in ["normal", "hover", "pressed"]:
		add_theme_stylebox_override(state, style)


func _ready() -> void:
	button_down.connect(_scale_to.bind(0.92))
	button_up.connect(_scale_to.bind(1.0))
	%Title.resized.connect(_fit_title)


## Shrinks long titles so they fit on one line.
func _fit_title() -> void:
	var title: Label = %Title
	var font := title.get_theme_font("font")
	var text := title.atr(title.text)
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, TITLE_FONT_SIZE).x
	var fit := minf(1.0, title.size.x / maxf(width, 1.0))
	title.add_theme_font_size_override("font_size", maxi(1, floori(TITLE_FONT_SIZE * fit)))


func _scale_to(target: float) -> void:
	pivot_offset = size / 2.0
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "scale", Vector2.ONE * target, 0.15)
