extends Node3D

# Camera and movement settings
@export var move_speed: float = 5.0
@export var mouse_sensitivity: float = 0.005
@export var touch_sensitivity: float = 0.005

@onready var camera_pivot: Node3D = $CameraPivot
@onready var camera: Camera3D = $CameraPivot/Camera3D
@onready var fps_label: Label = $UI/Control/FPSLabel
@onready var reset_button: Button = $UI/Control/ResetButton

# Tracking touch inputs
var joystick_touch_id: int = -1
var joystick_start_pos: Vector2 = Vector2.ZERO
var joystick_current_pos: Vector2 = Vector2.ZERO
var joystick_vector: Vector2 = Vector2.ZERO
var joystick_max_radius: float = 80.0

var camera_touch_id: int = -1

var yaw: float = 0.0
var pitch: float = 0.0

var is_mouse_dragging: bool = false

func _ready() -> void:
	if reset_button:
		reset_button.pressed.connect(_on_reset_button_pressed)

func _process(delta: float) -> void:
	# Update FPS Label
	if fps_label:
		fps_label.text = "FPS: %d" % Engine.get_frames_per_second()
	
	# Process Movement (Keyboard + Virtual Joystick)
	var input_dir := Vector2.ZERO
	
	# Keyboard WASD
	if Input.is_key_pressed(KEY_W):
		input_dir.y -= 1.0
	if Input.is_key_pressed(KEY_S):
		input_dir.y += 1.0
	if Input.is_key_pressed(KEY_A):
		input_dir.x -= 1.0
	if Input.is_key_pressed(KEY_D):
		input_dir.x += 1.0
		
	# Add joystick vector if active
	if joystick_touch_id != -1:
		input_dir += joystick_vector
		
	if input_dir.length() > 1.0:
		input_dir = input_dir.normalized()
		
	# Apply movement relative to camera orientation
	if input_dir != Vector2.ZERO:
		var forward := -camera_pivot.global_transform.basis.z
		var right := camera_pivot.global_transform.basis.x
		forward.y = 0.0
		right.y = 0.0
		forward = forward.normalized()
		right = right.normalized()
		
		var move_vector := (forward * (-input_dir.y) + right * input_dir.x) * move_speed * delta
		camera_pivot.global_position += move_vector

func _unhandled_input(event: InputEvent) -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	var half_width := viewport_size.x * 0.5
	
	# Touch events
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			if touch.position.x < half_width and joystick_touch_id == -1:
				joystick_touch_id = touch.index
				joystick_start_pos = touch.position
				joystick_current_pos = touch.position
				joystick_vector = Vector2.ZERO
			elif touch.position.x >= half_width and camera_touch_id == -1:
				camera_touch_id = touch.index
		else:
			if touch.index == joystick_touch_id:
				joystick_touch_id = -1
				joystick_vector = Vector2.ZERO
			elif touch.index == camera_touch_id:
				camera_touch_id = -1
				
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == joystick_touch_id:
			joystick_current_pos = drag.position
			var diff := joystick_current_pos - joystick_start_pos
			if diff.length() > joystick_max_radius:
				diff = diff.normalized() * joystick_max_radius
			joystick_vector = diff / joystick_max_radius
		elif drag.index == camera_touch_id:
			_rotate_camera(drag.relative * touch_sensitivity)

	# Mouse fallback for PC/Editor testing
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_RIGHT:
			if mb.pressed:
				if mb.position.x >= half_width:
					is_mouse_dragging = true
			else:
				is_mouse_dragging = false
				
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if is_mouse_dragging:
			_rotate_camera(mm.relative * mouse_sensitivity)

func _rotate_camera(delta: Vector2) -> void:
	yaw -= delta.x
	pitch -= delta.y
	pitch = clamp(pitch, deg_to_rad(-80.0), deg_to_rad(80.0))
	
	camera_pivot.rotation.y = yaw
	camera.rotation.x = pitch

func _on_reset_button_pressed() -> void:
	camera_pivot.global_position = Vector3(0, 1.7, 0)
	yaw = 0.0
	pitch = 0.0
	camera_pivot.rotation = Vector3.ZERO
	camera.rotation = Vector3.ZERO
