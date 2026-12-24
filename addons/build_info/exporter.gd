@tool
extends EditorExportPlugin
## Adds version.txt to the exported game: the date and id of the commit it was
## built from. The date is the commit's, so building the same commit twice
## gives the same files. With uncommitted changes, it's the current time and
## the id ends in "+".

const VERSION_FILE := "res://version.txt"


func _get_name() -> String:
	return "build_info"


func _export_begin(_features: PackedStringArray, _debug: bool, _path: String, _flags: int) -> void:
	add_file(VERSION_FILE, _describe().to_utf8_buffer(), false)


func _describe() -> String:
	var now := Time.get_datetime_string_from_system(false, true).left(16)
	var commit := _git(["log", "-1", "--date=format:%Y-%m-%d %H:%M", "--format=%cd|%h"])
	if commit.is_empty():
		return now
	var parts := commit.split("|")
	if _git(["status", "--porcelain"]).is_empty():
		return "%s · %s" % [parts[0], parts[1]]
	return "%s · %s+" % [now, parts[1]]


func _git(arguments: Array) -> String:
	var output := []
	var folder := ProjectSettings.globalize_path("res://")
	if OS.execute("git", ["-C", folder] + arguments, output) != 0:
		return ""
	return output[0].strip_edges()
