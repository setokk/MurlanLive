extends Container

class_name OpponentOptionsPopup

signal mute_button_pressed(player_id: int, is_muted: bool)
signal block_button_pressed(player_id: int, is_blocked: bool)
signal kick_button_pressed(player_id: int)

@onready var view_profile_button = $TextureRect/VBoxContainer/ViewProfileButton
@onready var mute_button: Button = $TextureRect/VBoxContainer/MuteButton
@onready var block_button: Button = $TextureRect/VBoxContainer/BlockButton
@onready var kick_button: Button = $TextureRect/VBoxContainer/KickButton

var is_muted: bool = false
var is_blocked: bool = false
var player_id: int = -1
var current_seat: Seat
var button_doing_stuff: bool = false

func _ready() -> void:
	#.connect(_on_close_requested)
	set_mute_and_block_buttons_text()
	kick_button.visible = false
	visible = false
	
	mute_button.pressed.connect(func(): 
		_on_close_requested()
		mute_button_pressed.emit(player_id, is_muted)
	)
	block_button.pressed.connect(func():
		_on_close_requested()
		block_button_pressed.emit(player_id, is_blocked)
	)
	kick_button.pressed.connect(func():
		_on_close_requested()
		kick_button_pressed.emit(player_id)
	)
	
func _input(event: InputEvent) -> void:
	if not visible:
		return
		
	if button_doing_stuff:
		button_doing_stuff = false
		return
		
	if event is InputEventMouseButton \
	and event.button_index == MOUSE_BUTTON_LEFT \
	and event.pressed:

		var mouse_position := get_global_mouse_position()

		var clicked_popup := get_global_rect().has_point(mouse_position)
		var clicked_seat := current_seat.get_global_rect().has_point(mouse_position)
		
		if not clicked_popup and not clicked_seat:
			visible = false

			
func open_for_seat(seat: Seat) -> void:
	button_doing_stuff = true
	current_seat = seat
	player_id = seat.player_id
	is_muted = PlayerSession.is_muted(player_id)
	is_blocked = PlayerSession.is_blocked(player_id)
	
	set_mute_and_block_buttons_text()
	position = seat.global_position + Vector2(seat.size.x, -seat.size.y/2.0)
	visible = !visible

func set_mute_and_block_buttons_text():
	if is_muted:
		mute_button.text = tr("UNMUTE_BUTTON")
	else:
		mute_button.text = tr("MUTE_BUTTON")
	
	if is_blocked:
		block_button.text = tr("UNBLOCK_BUTTON")
	else:
		block_button.text = tr("BLOCK_BUTTON")

	# Kick has no state to toggle, but its tooltip is translated at the same moments as the others.
	kick_button.tooltip_text = tr("KICK_BUTTON")

func _on_close_requested() -> void:
	visible = false
