extends Control

@onready var rooms_and_history_button_container: HBoxContainer = $RoomsAndHistoryButtonContainer
@onready var refresh_rooms_button: TextureButton = $LobbyPanel/Panel/MarginContainer/HBoxContainer/RefreshRoomsButton
@onready var lobby_label: Label = $LobbyPanel/Panel/MarginContainer/HBoxContainer/LobbyLabel
@onready var rooms: Rooms = $LobbyPanel/LobbyContent/Rooms
@onready var room_history: RoomHistory = $LobbyPanel/LobbyContent/RoomHistory

var refresh_timer: Timer

var is_first_time_loading: bool

func _ready() -> void:
	rooms_and_history_button_container.show_rooms.connect(_on_show_rooms_requested)
	rooms_and_history_button_container.show_history.connect(_on_show_history_requested)
	
	WebSocketClient.send_message(AvailableRoomsReq.new())
	refresh_rooms_button.pressed.connect(_on_refresh_rooms_requested)

func _on_show_rooms_requested() -> void:
	room_history.hide()
	refresh_rooms_button.show()
	rooms.show()
	lobby_label.text = tr("LOBBY_TEXT")
	
func _on_show_history_requested() -> void:
	rooms.hide()
	refresh_rooms_button.hide()
	room_history.show()
	lobby_label.text = tr("HISTORY_TEXT")

func _on_refresh_rooms_requested() -> void:
	rooms.start_refresh()
	refresh_rooms_button.start_refresh_animation()
	WebSocketClient.send_message(AvailableRoomsReq.new())

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		lobby_label.text = tr("HISTORY_TEXT") if room_history.visible else tr("LOBBY_TEXT")
