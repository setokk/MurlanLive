extends Popup

const PROFILE_ICON_PICKER_SCENE: PackedScene = preload("res://scenes/ProfileIconPicker.tscn")

@export var user_profile_button: MainButton
@onready var change_profile_button: Button = $PanelContainer/MarginContainer/VBoxContainer/Panel/HBoxContainer/ChangeProfilePanel/MarginContainer/AspectRatioContainer/ChangeProfileButton
@onready var hand_layout_configuration_settings: Button = $PanelContainer/MarginContainer/VBoxContainer/HandLayoutConfigurationSettings
@onready var username_label: Label = $PanelContainer/MarginContainer/VBoxContainer/Panel/HBoxContainer/UserDetails/UsernameLabel
@onready var rank_label: Label = $PanelContainer/MarginContainer/VBoxContainer/Panel/HBoxContainer/UserDetails/RankLabel
@onready var rating_label: Label = $PanelContainer/MarginContainer/VBoxContainer/Panel/HBoxContainer/UserDetails/RatingLabel
@onready var total_rooms_played_label: Label = $PanelContainer/MarginContainer/VBoxContainer/Panel/HBoxContainer/UserDetails/TotalRoomsPlayedLabel
@onready var win_rate_label: Label = $PanelContainer/MarginContainer/VBoxContainer/Panel/HBoxContainer/UserDetails/WinRateLabel

func _ready() -> void:	
	change_profile_button.pressed.connect(_on_profile_icon_pressed)
	hand_layout_configuration_settings.pressed.connect(func(): SceneManager.show_hand_layout_configuration())
	WebSocketClient.update_player_info_resp.connect(_on_update_player_info_completed)

func set_player_details() -> void:
	username_label.text = "Username: " + PlayerSession.player.username + " "
	rank_label.text = "Rank: " + ("Unranked" if PlayerSession.player.rank_ordinal == null else GameConstants.get_display_rank(int(PlayerSession.player.rank_ordinal)))
	rating_label.text = "Points: " + ("N/A" if PlayerSession.player.display_rating == null else str(int(PlayerSession.player.display_rating)))
	total_rooms_played_label.text = "Rooms Played: " + str(PlayerSession.player.total_rooms_played) + " "

	var win_rate_percentage: float = MathUtils.percentage(
		PlayerSession.player.total_wins,
		PlayerSession.player.total_rooms_played
	)
	win_rate_label.text = "Win Rate: " + "%.1f" % win_rate_percentage + "%"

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
	user_profile_button.icon = ProfileIconUtils.load_image(PlayerSession.player.profile_icon_id)
