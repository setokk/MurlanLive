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

func _ready() -> void:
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

func _on_login_requested() -> void:
	SceneManager.show_login()
