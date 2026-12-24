extends Button
## Fills the screen with the game, or goes back. Only shown in browsers that
## can do it, and not when the game was opened from its Home Screen icon.

const ENTER := preload("res://core/art/full_screen_on.svg")
const LEAVE := preload("res://core/art/full_screen_off.svg")
## A game opened from its icon is already full screen without asking.
const CAN_CHANGE := """
	(document.fullscreenEnabled || document.webkitFullscreenEnabled || false)
	&& (document.fullscreenElement != null
		|| !matchMedia('(display-mode: fullscreen), (display-mode: standalone)').matches)
"""


func _ready() -> void:
	# JavaScript's true and false arrive as numbers.
	visible = OS.has_feature("web") and bool(JavaScriptBridge.eval(CAN_CHANGE))
	pressed.connect(_toggle)
	set_process(visible)


## The browser changes a little after the tap, and players can also leave full
## screen in other ways, so this keeps looking.
func _process(_delta: float) -> void:
	var wanted := LEAVE if _is_full() else ENTER
	if icon != wanted:
		icon = wanted


func _is_full() -> bool:
	return DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN


func _toggle() -> void:
	DisplayServer.window_set_mode(
		DisplayServer.WINDOW_MODE_WINDOWED if _is_full() else DisplayServer.WINDOW_MODE_FULLSCREEN
	)
