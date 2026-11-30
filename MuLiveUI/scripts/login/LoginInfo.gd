extends HBoxContainer

@onready var username_or_email_input: LineEdit = $"VBoxContainer/1/LoginPanel/Panel/PanelContainer/MarginContainer/HBoxContainer/HBoxContainer/UsernameOrEmail"
@onready var password_input: LineEdit = $"VBoxContainer/1/LoginPanel/Panel/PanelContainer/MarginContainer/HBoxContainer/HBoxContainer/Password"
@onready var login_button: MainButton = $"VBoxContainer/1/LoginPanel/Panel/PanelContainer/MarginContainer/HBoxContainer/VBoxContainer/LoginContainer/LoginButton"
@onready var register_page_button: MainButton = $"VBoxContainer2/4/VBoxContainer/RegisterPageButton"
@onready var remember_me_checkbox: CheckBox = $"VBoxContainer/1/LoginPanel/Panel/PanelContainer/MarginContainer/HBoxContainer/RememberInfoContainer/RememberInfoCheckbox"
@onready var forgot_password_button: Button = $"VBoxContainer/1/LoginPanel/Panel/PanelContainer/MarginContainer/HBoxContainer/RememberInfoContainer/ForgotPasswordButton"

func _ready() -> void:
	login_button.pressed.connect(_on_login_pressed)
	register_page_button.pressed.connect(_on_register_page_pressed)
	forgot_password_button.pressed.connect(_on_forgot_password_pressed)
	PlayerRESTClient.login_completed.connect(_on_login_completed)
	PlayerRESTClient.forgot_password_completed.connect(_on_forgot_password_completed)
		
func _on_login_pressed() -> void:
	var usernameOrEmail: String = username_or_email_input.text.strip_edges()
	var password: String = password_input.text
	
	if usernameOrEmail.is_empty() or password.is_empty():
		PopupFactory.error(tr("LOGIN_INPUT_ERROR"), tr("INPUT_ERROR_TITLE"))
		return
		
	PlayerRESTClient.login(usernameOrEmail, password)

func _on_login_completed(res: ApiResponse, jwt: String):
	if res.success:
		PlayerSession.set_session(jwt)
		if remember_me_checkbox.button_pressed:
			PlayerSession.save_session()
	
		PlayerRESTClient.get_blocked_players(jwt)
		var blocked_players_res: ApiResponse = await PlayerRESTClient.get_blocked_players_completed
		_on_get_blocked_players_completed(blocked_players_res)
		
		var layouts_json: String = JSON.stringify(
			HandLayoutDto.array_to_dicts(HandLayoutConfig.layouts),
			"",
			false
		)
		HandLayoutRESTClient.check(FileUtils.sha256_file(layouts_json), jwt)
		var hand_layout_check_res: ApiResponse = await HandLayoutRESTClient.check_completed
		_on_hand_layout_check_completed(hand_layout_check_res)
		
		PlayerRESTClient.get_local_player_details(jwt)
		var player_details_res: ApiResponse = await PlayerRESTClient.get_player_details_completed
		_on_get_player_details_completed(player_details_res)
		
		WebSocketClient.connect_to_ws(PlayerSession.jwt)
		await WebSocketClient.connection_established
		
		WebSocketClient.send_message(ReconnectReq.new())
		var resp: ReconnectResp = await WebSocketClient.reconnect_resp
		if resp.response_status == 200:
			PopupFactory.info(tr("AUTO_RECONNECTED_INFO") % str(resp.room["id"]))
			SceneManager.show_game(resp.room, true)
		else:
			SceneManager.show_lobby()
		
	else:
		PopupFactory.error(tr("ERRORS_LIST_TEXT") % res.error_message())

func _on_forgot_password_pressed() -> void:
	var usernameOrEmail: String = username_or_email_input.text.strip_edges()
	if usernameOrEmail.is_empty():
		PopupFactory.error(tr("FORGOT_PASSWORD_INPUT_ERROR"), tr("INPUT_ERROR_TITLE"))
		return
	
	PlayerRESTClient.forgot_password(usernameOrEmail)

func _on_forgot_password_completed(res: ApiResponse) -> void:
	if res.success:
		PopupFactory.info(tr("FORGOT_PASSWORD_SUCCESS"), tr("SUCCESS_TITLE"))
	else:
		PopupFactory.error(tr("ERRORS_LIST_TEXT") % res.error_message())

func _on_register_page_pressed() -> void:
	SceneManager.show_register()

func _on_get_blocked_players_completed(res: ApiResponse) -> void:
	if res.success:
		var blocked_players: Array[Dictionary] = []
		blocked_players.assign(res.data)
		PlayerSession.init_blocked_players(blocked_players)
	else:
		PopupFactory.error(tr("ERRORS_LIST_TEXT") % res.error_message())
		
func _on_hand_layout_check_completed(res: ApiResponse) -> void:
	if res.status_code == 200:
		HandLayoutConfig.layouts.assign(res.data)
		HandLayoutConfig.save_layouts()
	elif res.status_code == 204:
		print("_on_hand_layout_check_completed -> 204 No Content")
		
func _on_get_player_details_completed(res: ApiResponse) -> void:
	if res.success:
		PlayerSession.player.rank_ordinal = res.data["rank"]
		PlayerSession.player.display_rating = res.data["rating"]
		PlayerSession.player.total_rooms_played = res.data["totalRoomsPlayed"]
		PlayerSession.player.total_wins = res.data["totalWins"]
	else:
		PopupFactory.error(tr("ERRORS_LIST_TEXT") % res.error_message())
