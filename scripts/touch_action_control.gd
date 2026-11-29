extends PanelContainer
class_name TouchActionControl

signal action_pressed(action_name: String)

var action_name := ""
var display_text := ""
var icon_texture: Texture2D
var normal_style: StyleBox
var pressed_style: StyleBox
var _active_pointers: Dictionary = {}
var _label: Label

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE
	if normal_style:
		add_theme_stylebox_override("panel", normal_style)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	if icon_texture:
		var icon := TextureRect.new()
		icon.texture = icon_texture
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(30, 30)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		center.add_child(icon)
	else:
		_label = Label.new()
		_label.text = display_text
		_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_label.autowrap_mode = TextServer.AUTOWRAP_OFF
		_label.clip_text = true
		_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		center.add_child(_label)

func set_display_text(value: String) -> void:
	display_text = value
	if is_instance_valid(_label):
		_label.text = value

func _set_visual_pressed(pressed: bool) -> void:
	if pressed and pressed_style:
		add_theme_stylebox_override("panel", pressed_style)
	elif normal_style:
		add_theme_stylebox_override("panel", normal_style)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			if not _active_pointers.has(event.index):
				_active_pointers[event.index] = true
				_set_visual_pressed(true)
				action_pressed.emit(action_name)
			accept_event()
		elif _active_pointers.has(event.index):
			_active_pointers.erase(event.index)
			_set_visual_pressed(not _active_pointers.is_empty())
			accept_event()
	elif event is InputEventMouseButton:
		# Mouse events synthesized from touch are ignored here: the native
		# screen-touch path above supports a joystick plus an action button.
		if event.device == InputEvent.DEVICE_ID_EMULATION:
			accept_event()
			return
		if event.button_index == MOUSE_BUTTON_LEFT:
			_set_visual_pressed(event.pressed)
			if event.pressed:
				action_pressed.emit(action_name)
			accept_event()
