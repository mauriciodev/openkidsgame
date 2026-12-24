extends Node
## Autoload that moves between the home screen and games.
##
## On the web, each game has its own link: the page address followed by # and
## the game's id, such as #jigsaw. The browser's back button works too.

const HOME_SCENE := "res://hub/home.tscn"
const GAME_FRAME_SCENE := "res://core/game_frame.tscn"
## Puts the downloaded version in charge, then loads the home screen from it.
## Godot's own pwa_update() reopens the link the page was first opened with,
## which may be a game.
const UPDATE := """
	navigator.serviceWorker.getRegistration().then((registration) => {
		if (!registration || !registration.waiting) return;
		navigator.serviceWorker.addEventListener('controllerchange', () => {
			location.replace(location.pathname + location.search);
		}, { once: true });
		registration.waiting.postMessage('claim');
	});
"""

var current_game: GameDefinition

## The browser's window object. Null outside the web.
var _window: JavaScriptObject
## Kept here because the browser only borrows it.
var _link_callback: JavaScriptObject


func _ready() -> void:
	if not OS.has_feature("web"):
		return
	_window = JavaScriptBridge.get_interface("window")
	_link_callback = JavaScriptBridge.create_callback(_on_link_changed)
	_window.addEventListener("hashchange", _link_callback)
	# The home screen isn't loaded yet, so wait before replacing it.
	follow_link.call_deferred(_window.location.hash)
	JavaScriptBridge.pwa_update_available.connect(_update_if_home)
	_update_if_home()


func open_game(game: GameDefinition) -> void:
	current_game = game
	Sound.stop_tune()
	if _window and _window.location.hash != "#" + game.id:
		_window.location.hash = String(game.id)
	get_tree().change_scene_to_file(GAME_FRAME_SCENE)


func go_home() -> void:
	current_game = null
	Sound.stop_tune()
	if _window and _window.location.hash != "":
		# Unlike clearing the hash, this leaves no lone # in the address.
		var address: String = _window.location.pathname + _window.location.search
		_window.history.pushState(null, "", address)
	get_tree().change_scene_to_file(HOME_SCENE)
	_update_if_home()


## Goes where a link such as "#jigsaw" points. Unknown links go home.
func follow_link(link: String) -> void:
	var game := GameRegistry.find(link.trim_prefix("#"))
	if game == current_game:
		return
	if game:
		open_game(game)
	else:
		go_home()


## Browsers keep a copy of the game for playing offline, and download a new
## version in the background. This reloads the page with it, but never during a
## game.
func _update_if_home() -> void:
	if _window and current_game == null and _window.location.hash == "" \
			and JavaScriptBridge.pwa_needs_update():
		JavaScriptBridge.eval(UPDATE)


func _on_link_changed(_arguments: Array) -> void:
	follow_link(_window.location.hash)


func _notification(what: int) -> void:
	# Android back button: leave the game first, then the app.
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if current_game:
			go_home()
		else:
			get_tree().quit()
