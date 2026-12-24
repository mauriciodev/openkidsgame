class_name GameCard
extends Button
## A home screen button for one game.


func setup(game: GameDefinition) -> void:
	%Icon.texture = game.icon
	%Title.show_text(game.title_key)
	var style: StyleBoxFlat = get_theme_stylebox("normal").duplicate()
	style.bg_color = game.color
	for state in ["normal", "hover", "pressed"]:
		add_theme_stylebox_override(state, style)


func _ready() -> void:
	button_down.connect(_scale_to.bind(0.92))
	button_up.connect(_scale_to.bind(1.0))


func _scale_to(target: float) -> void:
	pivot_offset = size / 2.0
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "scale", Vector2.ONE * target, 0.15)
