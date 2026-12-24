class_name SafeArea
extends MarginContainer
## Keeps its content away from screen edges, notches and rounded corners.

const BASE_MARGIN := 24


func _ready() -> void:
	get_viewport().size_changed.connect(_update_margins)
	_update_margins()


func _update_margins() -> void:
	var left := 0.0
	var top := 0.0
	var right := 0.0
	var bottom := 0.0
	# On desktop the safe area describes the monitor, not the window.
	if OS.has_feature("mobile"):
		var safe := DisplayServer.get_display_safe_area()
		var window := DisplayServer.window_get_size()
		if window.x > 0:
			var units_per_pixel := get_viewport_rect().size.x / window.x
			left = maxf(0.0, safe.position.x * units_per_pixel)
			top = maxf(0.0, safe.position.y * units_per_pixel)
			right = maxf(0.0, (window.x - safe.end.x) * units_per_pixel)
			bottom = maxf(0.0, (window.y - safe.end.y) * units_per_pixel)
	add_theme_constant_override("margin_left", BASE_MARGIN + int(left))
	add_theme_constant_override("margin_top", BASE_MARGIN + int(top))
	add_theme_constant_override("margin_right", BASE_MARGIN + int(right))
	add_theme_constant_override("margin_bottom", BASE_MARGIN + int(bottom))
