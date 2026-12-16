@tool
extends EditorPlugin


var EditorWindow := load("res://addons/net.yarvis.pixel_pen/editor/editor_window.tscn")

var editor_window_instance : Window
var launcher : EditorDock
var last_main_screen : String = "3D"
var _open_pending : bool = false


func _on_tool_pressed() -> void:
	if not is_instance_valid(editor_window_instance):
		editor_window_instance = EditorWindow.instantiate()
		editor_window_instance.window_running = true
		editor_window_instance.tree_exited.connect(_on_editor_window_exited)
		EditorInterface.get_base_control().add_child(editor_window_instance)
	elif editor_window_instance.is_queued_for_deletion():
		return
	editor_window_instance.show()
	editor_window_instance.grab_focus()


func _on_editor_window_exited() -> void:
	editor_window_instance = null
	PixelPen.state.free()
	PixelPen.state = PixelPenState.new()
	if is_inside_tree() and not EditorInterface.is_exiting():
		get_window().grab_focus()


func _on_main_screen_changed(screen : String) -> void:
	if screen != launcher.title:
		last_main_screen = screen
		return
	if not _open_pending:
		_open_pending = true
		# Finish the tab change before restoring it, so editor notifications
		# don't record PixelPen as the previous screen or steal window focus.
		_open_window.call_deferred()


func _open_window() -> void:
	_open_pending = false
	if not is_inside_tree():
		return
	var previous_screen := EditorInterface.get_dock_by_name(last_main_screen)
	if is_instance_valid(previous_screen):
		previous_screen.make_visible()
	_on_tool_pressed()


func _enter_tree() -> void:
	# In Godot 4.8 a main-screen tab must be an EditorDock. This empty dock
	# is only a launcher; PixelPen's UI still belongs to its own Window.
	launcher = EditorDock.new()
	launcher.title = "PixelPen"
	launcher.dock_icon = EditorInterface.get_editor_theme().get_icon("CanvasItem", "EditorIcons")
	launcher.default_slot = EditorDock.DOCK_SLOT_MAIN_SCREEN
	launcher.available_layouts = EditorDock.DOCK_LAYOUT_MAIN_SCREEN
	launcher.allow_switch_screen = true
	launcher.global = false
	add_dock(launcher)
	var tabs := launcher.get_parent() as TabContainer
	if tabs:
		var current_screen := tabs.get_current_tab_control() as EditorDock
		if current_screen and current_screen != launcher:
			last_main_screen = current_screen.title if not current_screen.title.is_empty() else str(current_screen.name)
	main_screen_changed.connect(_on_main_screen_changed)


func _exit_tree() -> void:
	main_screen_changed.disconnect(_on_main_screen_changed)
	remove_dock(launcher)
	launcher.queue_free()
	launcher = null
	if is_instance_valid(editor_window_instance):
		editor_window_instance.free()
