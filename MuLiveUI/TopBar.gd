extends Control

enum TopBarMode {
	HOME,
	LOGIN,
	REGISTER,
	LOBBY,
	GAME
}

@onready var login_button: Button = $Panel/MarginContainer/HBoxContainer/LoginRedirection
@onready var user_profile_button: Button = $Panel/MarginContainer/HBoxContainer/MarginContainer/AspectRatioContainer/UserProfileButton
@onready var user_options_popup: UserOptionsPopup = $UserOptionsPopup

# TODO: fix bug where you have to click the user profile twice to open the popup
var is_user_options_popup_open: bool = false

func _ready() -> void:
	user_options_popup.hide()
	user_profile_button.pressed.connect(_show_user_options)
	login_button.pressed.connect(_on_login_requested)
	
func set_mode(mode: TopBarMode) -> void:
	match mode:
		TopBarMode.HOME:
			set_home_bar()
		TopBarMode.LOGIN:
			set_login_bar()
		TopBarMode.REGISTER:
			set_register_bar()
		TopBarMode.LOBBY:
			set_lobby_bar()
		TopBarMode.GAME:
			set_game_bar()
			
func set_home_bar() -> void:
	login_button.show()
	user_profile_button.hide()
	user_options_popup.hide()
			
func set_login_bar() -> void:
	login_button.hide()
	user_profile_button.hide()
	user_options_popup.hide()
	
func set_register_bar() -> void:
	login_button.hide()
	user_profile_button.hide()
	user_options_popup.hide()
	
func set_lobby_bar() -> void:
	login_button.hide()
	user_profile_button.icon = ProfileIconUtils.load_image(PlayerSession.player.profile_icon_id)
	user_profile_button.show()
	user_options_popup.hide()
	
func set_game_bar() -> void:
	login_button.hide()
	
func _show_user_options() -> void:
	if user_options_popup.visible: 
		user_options_popup.visible = false
	else:
		user_options_popup.set_player_details()
		var popup_size: Vector2i = Vector2i(user_options_popup.get_contents_minimum_size())
		var bar_bottom: int = int(get_global_rect().end.y)
		var right_edge: int = int(get_viewport_rect().size.x)
		user_options_popup.popup_on_parent(Rect2i(
			Vector2i(right_edge - popup_size.x, bar_bottom + 3),
			popup_size
		))
		user_options_popup.visible = true

func _on_login_requested() -> void:
	SceneManager.show_login()
