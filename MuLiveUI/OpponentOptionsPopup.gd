extends CanvasLayer

class_name OpponentOptionsPopup

signal mute_button_pressed(player_id: int, is_muted: bool)
signal block_button_pressed(player_id: int, is_blocked: bool)
signal kick_button_pressed(player_id: int)

@onready var backdrop: Control = $Backdrop
@onready var panel: TextureRect = $Backdrop/TextureRect
@onready var view_profile_button = $Backdrop/TextureRect/VBoxContainer/ViewProfileButton
@onready var mute_button: Button = $Backdrop/TextureRect/VBoxContainer/MuteButton
@onready var block_button: Button = $Backdrop/TextureRect/VBoxContainer/BlockButton
@onready var kick_button: Button = $Backdrop/TextureRect/VBoxContainer/KickButton

var is_muted: bool = false
var is_blocked: bool = false
var player_id: int = -1
var current_seat: Seat

func _ready() -> void:
	set_mute_and_block_buttons_text()
	kick_button.visible = false
	visible = false
	backdrop.gui_input.connect(_on_backdrop_input)
	
	mute_button.pressed.connect(func():
		mute_button_pressed.emit(player_id, is_muted)
		_on_close_requested()
	)
	block_button.pressed.connect(func():
		block_button_pressed.emit(player_id, is_blocked)
		_on_close_requested()
	)
	kick_button.pressed.connect(func():
		kick_button_pressed.emit(player_id)
		_on_close_requested()
	)
	
func _on_backdrop_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed \
	and event.button_index == MOUSE_BUTTON_LEFT:
		visible = false

func open_for_seat(seat: Seat) -> void:
	current_seat = seat
	player_id = seat.player_id
	is_muted = PlayerSession.is_muted(player_id)
	is_blocked = PlayerSession.is_blocked(player_id)
	
	set_mute_and_block_buttons_text()
	visible = true
	panel.reset_size()
	panel.position = seat.global_position + Vector2(seat.size.x, 0)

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
