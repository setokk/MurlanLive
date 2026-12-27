extends CanvasLayer

class_name UserOptionsPopup

const PROFILE_ICON_PICKER_SCENE: PackedScene = preload("res://scenes/ProfileIconPicker.tscn")

@export var user_profile_top_bar_button: MainButton
@onready var backdrop: Control = $Backdrop
@onready var panel: PanelContainer = $Backdrop/Panel
@onready var change_profile_button: Button = $Backdrop/Panel/VBoxContainer/Panel/MarginContainer/HBoxContainer/AspectRatioContainer/ChangeProfileButton
@onready var hand_layout_configuration_settings: Button = $Backdrop/Panel/VBoxContainer/MarginContainer2/VBoxContainer/HandLayoutConfigurationSettings
@onready var username_label: Label = $Backdrop/Panel/VBoxContainer/Panel/MarginContainer/HBoxContainer/UserDetails/UsernameLabel
@onready var rank_label: Label = $Backdrop/Panel/VBoxContainer/Panel/MarginContainer/HBoxContainer/UserDetails/HBoxContainer/PanelContainer/RankLabel
@onready var rating_label: Label = $Backdrop/Panel/VBoxContainer/Panel/MarginContainer/HBoxContainer/UserDetails/HBoxContainer/RatingLabel
@onready var total_rooms_played_label: Label = $Backdrop/Panel/VBoxContainer/MarginContainer/HBoxContainer/PanelContainer/VBoxContainer/TotalRoomsPlayedLabel
@onready var win_rate_label: Label = $Backdrop/Panel/VBoxContainer/MarginContainer/HBoxContainer/PanelContainer2/VBoxContainer/WinRateLabel
@onready var logout_redirection: Button = $Backdrop/Panel/VBoxContainer/MarginContainer3/LogoutRedirection

func _ready() -> void:	
	visible = false
	user_profile_top_bar_button.pressed.connect(open)
	backdrop.gui_input.connect(_on_backdrop_input)
	logout_redirection.pressed.connect(_on_logout_requested)
	change_profile_button.pressed.connect(_on_profile_icon_pressed)
	hand_layout_configuration_settings.pressed.connect(func(): SceneManager.show_hand_layout_configuration())
	WebSocketClient.update_player_info_resp.connect(_on_update_player_info_completed)

func open() -> void:
	set_player_details()
	show()
	panel.reset_size()

	var bar_bottom: float = user_profile_top_bar_button.get_global_rect().end.y
	panel.position = Vector2(backdrop.size.x - panel.size.x, bar_bottom + 3)

func _on_backdrop_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed \
	and event.button_index == MOUSE_BUTTON_LEFT:
		hide()

func set_player_details() -> void:
	change_profile_button.icon = ProfileIconUtils.load_image(PlayerSession.player.profile_icon_id)
	username_label.text = PlayerSession.player.username
	rank_label.text = ("Unranked" if PlayerSession.player.rank_ordinal == null else GameConstants.get_display_rank(int(PlayerSession.player.rank_ordinal)))
	rating_label.text = ("N/A" if PlayerSession.player.display_rating == null else str(int(PlayerSession.player.display_rating)) + " pts")
	total_rooms_played_label.text = str(PlayerSession.player.total_rooms_played)

	var win_rate_percentage: float = MathUtils.percentage(
		PlayerSession.player.total_wins,
		PlayerSession.player.total_rooms_played
	)
	win_rate_label.text = "%.1f" % win_rate_percentage + "%"

func _on_profile_icon_pressed() -> void:
	var profile_icon_picker: ProfileIconPicker = PROFILE_ICON_PICKER_SCENE.instantiate()
	profile_icon_picker.save_requested.connect(_on_profile_picker_save_requested)
	add_child(profile_icon_picker)
	
func _on_profile_picker_save_requested(profile_icon_id: int) -> void:
	WebSocketClient.send_message(UpdatePlayerInfoReq.new(profile_icon_id))

func _on_update_player_info_completed(resp: UpdatePlayerInfoResp) -> void:
	if resp.response_status != 200:
		PopupFactory.error(tr("PLAYER_INFO_UPDATE_ERROR"))
		return
	
	PlayerSession.player.profile_icon_id = int(resp.player["profileIconId"])
	user_profile_top_bar_button.icon = ProfileIconUtils.load_image(PlayerSession.player.profile_icon_id)
	change_profile_button.icon = ProfileIconUtils.load_image(PlayerSession.player.profile_icon_id)
	
func _on_logout_requested() -> void:
	PlayerSession.clear_session()
	SceneManager.show_login()
