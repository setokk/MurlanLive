extends Control

class_name Game

const CARD_SCENE: PackedScene = preload("res://scenes/Card.tscn")

var is_reconnected: bool

var room: Dictionary
var game_state_status: int
var current_player: Dictionary
var current_player_seat_index: int
var players: Array[Dictionary] = []
var ready_players: Array[Dictionary] = []
var local_player_index: int
var local_player: Dictionary
var previous_winner: Dictionary
var previous_loser: Dictionary
var is_local_player_loser: bool
var total_score_per_player_id : Dictionary

var turn_time : float

@onready var hand_placeholder: Panel = $BottomArea/MarginContainer/HandPlaceholder
@onready var play_button: Button = $BottomArea/ButtonsContainer/PlayButton
@onready var pass_button: Button = $BottomArea/ButtonsContainer/PassButton
@onready var played_cards: Panel = $TopArea/HBoxContainer/TableArea/TableLayout/PlayedCards
@onready var is_ready_button: Button = $TopArea/HBoxContainer/LeftArea/TextureRect/RoomInfo/MarginContainer/VBoxContainer/VBoxContainer2/ReadyButton
@onready var give_card_button: Button = $BottomArea/ButtonsContainer/GiveCardButton
@onready var room_info : Panel = $TopArea/HBoxContainer/LeftArea/TextureRect/RoomInfo
@onready var opponent_options_popup: OpponentOptionsPopup = $OpponentOptionsPopup
@onready var chat: Chat = $TopArea/HBoxContainer/RightArea/Chat

@onready var seats: Array[Seat] = [
	$TopArea/HBoxContainer/TableArea/TableLayout/Seat1,
	$TopArea/HBoxContainer/TableArea/TableLayout/Seat2,
	$TopArea/HBoxContainer/TableArea/TableLayout/Seat3,
	$TopArea/HBoxContainer/TableArea/TableLayout/Seat4
]
@onready var opponent_hands: Array[OpponentHand] = [
	$TopArea/HBoxContainer/TableArea/TableLayout/OpponentHand2,
	$TopArea/HBoxContainer/TableArea/TableLayout/OpponentHand3,
	$TopArea/HBoxContainer/TableArea/TableLayout/OpponentHand4
]

func _ready() -> void:
	players.assign(room["players"])
	room_info.game = self
	room_info.set_room_id(room["id"])
	room_info.set_room_name(room["name"])
	room_info._init_total_score_values()
	room_info.set_total_score_option(int(room["totalScoreToWin"]))
	room_info.set_time_option(int(room["turnDurationInSeconds"]))
	turn_time = float(room["turnDurationInSeconds"])
	room_info.set_room_info_editable(false)
	
	for i in seats.size() - 1:
		seats[i+1].on_taken_seat_pressed.connect(_on_opponent_options_popup_requested)

	WebSocketClient.inform_player_join_room_resp.connect(_on_opponent_joined)
	WebSocketClient.inform_game_start_resp.connect(_on_game_start)
	WebSocketClient.game_state_resp.connect(_on_game_state)
	play_button.pressed.connect(_on_play_requested)
	WebSocketClient.play_hand_resp.connect(_on_play_completed)
	WebSocketClient.inform_play_hand_resp.connect(_on_opponent_played_hand)
	pass_button.pressed.connect(_on_pass_requested)
	WebSocketClient.pass_resp.connect(_on_pass_completed)
	WebSocketClient.inform_pass_resp.connect(_on_opponent_passed_hand)
	WebSocketClient.inform_player_leave_room_resp.connect(_on_opponent_leave)
	is_ready_button.pressed.connect(_on_ready_requested)
	WebSocketClient.ready_resp.connect(_on_ready_completed)
	WebSocketClient.inform_player_ready_resp.connect(_on_opponent_ready)
	WebSocketClient.inform_game_finish_resp.connect(_on_game_finish)
	give_card_button.pressed.connect(_on_give_card_requested)
	WebSocketClient.give_card_resp.connect(_on_give_card_completed)
	WebSocketClient.inform_give_card_resp.connect(_on_opponent_give_card)
	WebSocketClient.update_room_details_resp.connect(_on_update_room_details_completed)
	WebSocketClient.inform_update_room_details_resp.connect(_on_opponent_update_room_details)
	WebSocketClient.kick_resp.connect(_on_kick_completed)
	WebSocketClient.inform_player_kicked_resp.connect(_on_opponent_kicked)
	WebSocketClient.mute_resp.connect(_on_mute_completed)
	WebSocketClient.unmute_resp.connect(_on_unmute_completed)
	WebSocketClient.block_resp.connect(_on_block_completed)
	WebSocketClient.unblock_resp.connect(_on_unblock_completed)
	WebSocketClient.inform_player_lost_connection_resp.connect(_on_opponent_lost_connection)
	WebSocketClient.inform_player_reconnected_resp.connect(_on_opponent_reconnected)
	WebSocketClient.inform_update_player_info_resp.connect(_on_opponent_update_player_info)
	WebSocketClient.update_player_info_resp.connect(_on_update_player_info_completed)
	opponent_options_popup.mute_button_pressed.connect(_on_mute_requested)
	opponent_options_popup.block_button_pressed.connect(_on_block_requested)
	opponent_options_popup.kick_button_pressed.connect(_on_kick_requested)
	WebSocketClient.send_message(GameStateReq.new())
	
func init_active_game(game_state: Dictionary) -> void:
	game_state_status = int(game_state["state"])
	
	ready_players.clear()
	played_cards.clear_cards()
	hand_placeholder.clear_hand()
	for opponent in opponent_hands:
		opponent.clear_hand()
		
	if int(game_state["totalGamesPlayed"]) < 1:
		for seat in seats:
			seat.remove_ready()
			seat.remove_score()
	
	var my_hand: Array[_Card] = []
	var card_enum := CardEnum.new()

	for value in game_state["hand"].split(ProtocolConfigProvider.get_config().protocol_list_delimiter):
		my_hand.append(card_enum.from_ordinal(int(value)))

	var active_layout: HandLayoutDto = HandLayoutConfig.get_active_layout()
	if active_layout != null:
		my_hand = HandLayoutResolver.resolve_layout(my_hand, active_layout)

	$TopArea/HBoxContainer/TableArea.start_dealing(
		my_hand,
		game_state["numOfCardsPerPlayerId"],
		players,
		local_player_index
	)
		
	match game_state_status:
		GameConstants.GameStateEnum.GIVING_CARDS:
			previous_winner = game_state["prevWinner"]
			previous_loser = game_state["prevLoser"]
			if PlayerSession.player.id == previous_winner["id"]:
				is_local_player_loser = false
				give_card_button.visible = true
			elif PlayerSession.player.id == previous_loser["id"]:
				is_local_player_loser = true
				give_card_button.visible = true
				
		GameConstants.GameStateEnum.PLAYING:
			current_player = game_state["currTurnPlayer"]
			current_player_seat_index = find_player_seat_index(current_player["id"])
			seats[current_player_seat_index].start_turn(float(game_state["turnDurationInSeconds"]))

			if current_player["id"] != PlayerSession.player.id:
				play_button.disabled = true
				pass_button.disabled = true
			else:
				play_button.disabled = false
				pass_button.disabled = false

func _on_game_start(resp: InformGameStartResp) -> void:
	init_active_game(resp.game_state)

func _on_game_finish(resp: InformGameFinishResp) -> void:
	if resp.response_status == 200:
		var score_per_player_id : Dictionary = DictUtils.get_or_default("scorePerPlayerId", {}, resp.game_finish)
		for player_id in score_per_player_id:
			var id: int = int(player_id)
			var score: int = int(score_per_player_id[str(id)])
			total_score_per_player_id[id] = (
				total_score_per_player_id.get_or_add(id, 0) + score
			)
			seats[find_player_seat_index(id)].set_score(total_score_per_player_id[id])
		
		for seat in seats:
			seat.stop_turn()
			
		for opponent in opponent_hands:
			opponent.clear_hand()
		
		played_cards.clear_cards()
		hand_placeholder.clear_hand()
		
		play_button.disabled = true
		pass_button.disabled = true
		
		if resp.game_finish["finalWinner"]:
			total_score_per_player_id.clear()
			game_state_status = GameConstants.GameStateEnum.WAITING
			
			is_ready_button.disabled = false
			display_players()
			if is_owner(PlayerSession.player):
				room_info.set_room_info_editable(true)
			
			room_info.set_room_id(resp.game_finish["roomId"])
			
			var local_player_id: int = PlayerSession.player.id
			PlayerSession.player.total_rooms_played += 1
			if local_player_id == int(resp.game_finish["finalWinner"]["id"]):
				PlayerSession.player.total_wins += 1
				
			PlayerSession.player.display_rating = int(resp.game_finish["rankRatingsByPlayerId"][str(local_player_id)]["newRating"])
			PlayerSession.player.rank_ordinal = int(resp.game_finish["rankRatingsByPlayerId"][str(local_player_id)]["newRank"])
			# TODO: Visual update for ranks/points etc

	else:
		print("error bruh: ", resp)

func _on_game_state(resp: GameStateResp) -> void:
	var game_state: Dictionary = resp.game_state
	if is_reconnected:
		is_reconnected = false
		is_ready_button.disabled = true
		room_info.set_room_info_editable(false)
		assign_and_display_players(game_state)
		init_active_game(game_state)
		
		var curr_card_combination: CardCombination = CardCombination.parse_card_combination(
			str(game_state["currCardCombination"]),
			ProtocolConfigProvider.get_config()
		)
		
		var curr_cards: Array[Card] = []
		if curr_card_combination.cards.is_empty():
			return
		
		curr_cards.assign(curr_card_combination.cards.map(
				func(value: _Card):
					var card: Card = CARD_SCENE.instantiate()
					card.set_value(value)
					return card))
		played_cards.receive_cards(curr_cards, true, 0.025)
		
		return
	
	game_state_status = int(game_state["state"])
	
	match game_state_status:
		GameConstants.GameStateEnum.WAITING:
			assign_and_display_players(game_state)
			if is_owner(PlayerSession.player):
				room_info.set_room_info_editable(true)
				opponent_options_popup.kick_button.visible = true
		GameConstants.GameStateEnum.GIVING_CARDS:
			pass
		GameConstants.GameStateEnum.PLAYING:
			if str(game_state["currCardCombination"]).is_empty():
				played_cards.clear_cards()
			current_player = game_state["currTurnPlayer"]
			current_player_seat_index = find_player_seat_index(current_player["id"])
			seats[current_player_seat_index].start_turn(float(game_state["turnDurationInSeconds"]))
			
			var my_hand: Array[_Card] = []
			var card_enum := CardEnum.new()

			for value in game_state["hand"].split(ProtocolConfigProvider.get_config().protocol_list_delimiter):
				my_hand.append(card_enum.from_ordinal(int(value)))

			if current_player["id"] != PlayerSession.player.id:
				play_button.disabled = true
				pass_button.disabled = true
			else:
				play_button.disabled = false
				pass_button.disabled = false
		GameConstants.GameStateEnum.FINISHED:
				pass

# Local user actions functions:
func _on_play_requested() -> void:
	var card_combination: CardCombination = hand_placeholder.get_selected_card_combination()
	if card_combination:
		WebSocketClient.send_message(PlayHandReq.new(card_combination))

func _on_play_completed(resp: PlayHandResp) -> void:
	if resp.response_status == 200:
		var cards_to_play: Array[Card] = hand_placeholder.play_selected_cards(resp.card_combination)
		played_cards.receive_cards(cards_to_play, false, 0.025)
		seats[0].stop_turn()
		WebSocketClient.send_message(GameStateReq.new())
	else:
		print("Invalid selection or not your turn.")
		
func _on_pass_requested() -> void:
	WebSocketClient.send_message(PassReq.new())
	
func _on_pass_completed(resp: PassResp) -> void:
	if resp.response_status == 200:
		seats[0].stop_turn()
		WebSocketClient.send_message(GameStateReq.new())
	else:
		print("Error with passing. Response: ", resp)
		
func _on_ready_requested() -> void:
	if is_owner(PlayerSession.player):
		var room_name: String = room_info.get_room_name()
		var total_score_to_win: int = room_info.get_total_score_option()
		var turn_duration_in_seconds: int = room_info.get_time_option_in_seconds()
		
		if room_name.is_empty():
			PopupFactory.error(tr("ROOM_NAME_EMPTY_ERROR"))
			return
		WebSocketClient.send_message(UpdateRoomDetailsReq.new(room_name, total_score_to_win, turn_duration_in_seconds))
		
	WebSocketClient.send_message(ReadyReq.new())
	
func _on_ready_completed(resp: ReadyResp):
	if resp.response_status == 200:
		seats[0].set_ready()
		is_ready_button.disabled = true
		room_info.set_room_info_editable(false)
		ready_players.append(ArrayUtils.find_by(
			players,
			func(p: Dictionary): return int(p["id"]) == PlayerSession.player.id
		))
	else:
		print("error bruh: ", resp)
		
func _on_give_card_requested() -> void:
	var card_to_give: _Card = hand_placeholder.get_card_to_give(is_local_player_loser)
	if not card_to_give:
		return
	if is_local_player_loser:
		WebSocketClient.send_message(GiveCardReq.new(card_to_give, int(previous_winner["id"])))
	else:
		WebSocketClient.send_message(GiveCardReq.new(card_to_give, int(previous_loser["id"])))
		
func _on_give_card_completed(resp: GiveCardResp) -> void:
	if resp.response_status == 200:
		var card_to_give: Card = hand_placeholder.give_card(resp.given_card)
		var opponent_hand_index: int
		if is_local_player_loser:
			opponent_hand_index = find_player_seat_index(int(previous_winner["id"])) - 1
		else:
			opponent_hand_index = find_player_seat_index(int(previous_loser["id"])) - 1
		
		opponent_hands[opponent_hand_index].receive_card(card_to_give, 0.025)
		if bool(resp.have_both_players_given_cards):
			WebSocketClient.send_message(GameStateReq.new())
			give_card_button.visible = false	
	else:
		print("Error: ", resp)
		
# Opponent actions functions:
func _on_opponent_joined(resp: InformPlayerJoinRoomResp):
	if resp.response_status == 200:
		var player: Dictionary = resp.player
		chat.add_system_message("CHAT_PLAYER_JOINED", [player["username"]])
		players.append(player)
		seats[find_player_seat_index(player["id"])].set_player(player, false)
	else:
		print("Error: ", resp)
	
func _on_opponent_played_hand(resp: InformPlayHandResp) -> void:
	if resp.response_status == 200:
		var cards: Array[Card] = opponent_hands[current_player_seat_index - 1].play_cards(resp.card_combination)
		played_cards.receive_cards(cards, true, 0.025)
		seats[current_player_seat_index].stop_turn()
		WebSocketClient.send_message(GameStateReq.new())
	else:
		print("Error: ", resp)
		
func _on_opponent_passed_hand(resp: InformPassResp) -> void:
	if resp.response_status == 200:
		seats[current_player_seat_index].stop_turn()
		WebSocketClient.send_message(GameStateReq.new())
	else:
		print("Error: ", resp)
	
func _on_opponent_ready(resp: InformPlayerReadyResp) -> void:
	if resp.response_status == 200:
		seats[find_player_seat_index(resp.player["id"])].set_ready()
		ready_players.append(resp.player)
	else:
		print("Error: ", resp)
	
func _on_opponent_leave(resp: InformPlayerLeaveRoomResp) -> void:	
	handle_player_not_in_room(resp.response_status, true, func(): return resp.player_id)
	
	if not (GameConstants.GameStateEnum.WAITING == game_state_status):
		ready_players.clear()
		current_player_seat_index = find_player_seat_index(current_player["id"])
		seats[current_player_seat_index].stop_turn()
	display_players()

func _on_opponent_lost_connection(resp: InformPlayerLostConnectionResp) -> void:
	handle_player_not_in_room(resp.response_status, false, func(): return resp.player_id)

func _on_opponent_reconnected(resp: InformPlayerReconnectedResp) -> void:
	if resp.response_status == 200:
		chat.add_system_message("CHAT_PLAYER_RECONNECTED", [resp.player["username"]])

func _on_opponent_give_card(resp: InformGiveCardResp) -> void:
	if resp.response_status == 200:
		var opponent_hand_index = find_player_seat_index(int(resp.origin_player_id)) - 1
		var card: Card = opponent_hands[opponent_hand_index].give_card()
		if int(local_player["id"]) == int(resp.target_player_id):
			card.value = resp.card
			hand_placeholder.receive_card(card, 0.025)
		else:
			opponent_hands[opponent_hand_index].receive_card(card, 0.025)
		if bool(resp.have_both_players_given_cards):
			WebSocketClient.send_message(GameStateReq.new())
			give_card_button.visible = false	
	else:
		print("Error: ", resp)

func _on_update_room_details_completed(resp: UpdateRoomDetailsResp) -> void:
	if resp.response_status == 200:
		update_room_details(resp.room_details)
	else:
		PopupFactory.error(tr("ROOM_UPDATE_ERROR"))
		
func _on_opponent_update_room_details(resp: InformUpdateRoomDetailsResp) -> void:
	if resp.response_status == 200:
		update_room_details(resp.room_details)

func _on_kick_requested(player_id: int):
	if player_id == -1:
		return
	WebSocketClient.send_message(KickReq.new(player_id))

func _on_kick_completed(resp: KickResp) -> void:
	if resp.response_status == 200:
		PopupFactory.info(tr("PLAYER_KICKED_SUCCESS") % resp.kicked_player["username"])
		remove_player(resp.kicked_player["id"])
		display_players()
	
func _on_opponent_kicked(resp: InformPlayerKickedResp) -> void:
	if resp.response_status == 200:
		if int(resp.kicked_player["id"]) == PlayerSession.player.id:
			PopupFactory.info(tr("YOU_WERE_KICKED") % players[0]["username"])
			SceneManager.show_lobby()
		else:	
			PopupFactory.info(tr("PLAYER_KICKED_BY_OWNER") % [resp.kicked_player["username"], players[0]["username"]])
			remove_player(resp.kicked_player["id"])
			display_players()

func _on_mute_requested(player_id: int, is_muted: bool) -> void:
	if player_id == -1:
		return
	if is_muted:
		WebSocketClient.send_message(UnMuteReq.new([player_id]))
	else:
		WebSocketClient.send_message(MuteReq.new([player_id]))

func _on_mute_completed(resp: MuteResp) -> void:
	if resp.response_status != 200:
		return
	for player_id in resp.muted_player_ids:
		var id: int = int(player_id)
		var player: Dictionary = ArrayUtils.find_by(
			players,
			func(p: Dictionary): return int(p["id"]) == id
		)
		
		PlayerSession.add_muted(player if player and not player.is_empty() else {"id": id})

func _on_unmute_completed(resp: UnMuteResp) -> void:
	if resp.response_status != 200:
		return
	for player_id in resp.unmuted_player_ids:
		PlayerSession.remove_muted(int(player_id))

func _on_block_requested(player_id: int, is_blocked: bool) -> void:
	if player_id == -1:
		return
	if is_blocked:
		WebSocketClient.send_message(UnBlockReq.new(player_id))
	else:
		WebSocketClient.send_message(BlockReq.new(player_id))

func _on_block_completed(resp: BlockResp) -> void:
	if resp.response_status == 200:
		PlayerSession.add_blocked(resp.blocked_player)
		
func _on_unblock_completed(resp: UnBlockResp) -> void:
	if resp.response_status == 200:
		PlayerSession.remove_blocked(int(resp.unblocked_player["id"]))
		
func _on_opponent_update_player_info(resp: InformUpdatePlayerInfoResp) -> void:
	var updated_player: Dictionary = resp.player
	var updated_player_id: int = int(updated_player["id"])
	var updated_player_icon_id: int = int(updated_player["profileIconId"])
	
	var player: Dictionary = ArrayUtils.find_by(
		players,
		func(p: Dictionary): return int(p["id"] == updated_player_id)
	)
	
	player["username"] = updated_player["username"]
	player["profileIconId"] = updated_player_icon_id
	
	seats[find_player_seat_index(updated_player_id)].seat_icon.icon = ProfileIconUtils.load_image(updated_player_icon_id)

func _on_update_player_info_completed(resp: UpdatePlayerInfoResp) -> void:
	if resp.response_status != 200:
		return
	
	PlayerSession.player.profile_icon_id = int(resp.player["profileIconId"])
	seats[find_player_seat_index(PlayerSession.player.id)].seat_icon.icon = ProfileIconUtils.load_image(PlayerSession.player.profile_icon_id)

# Helper functions
func display_players() -> void:
	local_player_index = 0
	for player in players:
		if player.id == PlayerSession.player.id:
			local_player = player
			break
		local_player_index += 1

	for seat in seats:
		seat.remove_player()

	# Fill the seats in order with local player starting at seats[0]
	for i in range(min(players.size(), seats.size())):
		var seat_index: int = posmod(i-local_player_index,seats.size())
		seats[seat_index].set_player(players[i], i==0)
	
	for player in ready_players:
		seats[find_player_seat_index(player["id"])].set_ready()

func find_player_seat_index(id) -> int:
	for i in range(players.size()):
		if players[i]["id"] == id:
			return posmod(i-local_player_index,seats.size())
	return 0

func assign_and_display_players(game_state: Dictionary) -> void:
	players.assign(game_state["players"])
	ready_players.assign(game_state["readyPlayers"])
	display_players()

func handle_player_not_in_room(
	response_status: int,
	has_left_room: bool,
	player_id_resolver: Callable,
	
	) -> void:
	var player_id: int = player_id_resolver.call()
	if response_status == 200:	
		var was_not_owner: bool = not is_owner(PlayerSession.player)
		var player : Dictionary = ArrayUtils.find_by(
			players,
			func(p: Dictionary): return int(p["id"]) == player_id
		)
		
		if has_left_room:
			remove_player(player_id)
		
		var chat_message_key: String = "CHAT_PLAYER_LEFT" if has_left_room else "CHAT_PLAYER_DISCONNECTED"
		chat.add_system_message(chat_message_key, [player["username"]])
		var became_owner_now: bool = is_owner(PlayerSession.player)
		
		if has_left_room and (was_not_owner && became_owner_now):
			WebSocketClient.send_message(UpdateRoomDetailsReq.new(tr("DEFAULT_ROOM_NAME") % PlayerSession.player.username, -1, -1))
			room_info.set_room_info_editable(true)
			opponent_options_popup.kick_button.visible = true
			chat.add_system_message("CHAT_YOU_ARE_OWNER")
	else:
		print("Error")

func is_owner(player: Player) -> bool:
	if players.is_empty():
		return false
	else:
		return players[0].id == player.id

func _on_opponent_options_popup_requested(seat: Seat) -> void:
	PlayerRESTClient.get_player_details(PlayerSession.jwt, seat.get_player().get("id", -1))
	var _player_details_res: ApiResponse = await PlayerRESTClient.get_player_details_completed
	
	#player_profile_dialog.set_player_profile_info(PlayerDetailsDto.from_dict(player_details_res.data))
	opponent_options_popup.open_for_seat(seat)

func update_room_details(room_details: Dictionary) -> void:
	room["name"] = room_details["roomName"]
	room["totalScoreToWin"] = room_details["totalScoreToWin"]
	room["turnDurationInSeconds"] = room_details["turnDurationInSeconds"]
		
	room_info.set_room_name(room["name"])
	room_info.set_total_score_option(int(room["totalScoreToWin"]))
	room_info.set_time_option(int(room["turnDurationInSeconds"]))

func remove_player(player_id: int) -> void:
	var player: Dictionary = ArrayUtils.find_by(
			players,
			func(p: Dictionary): return int(p["id"]) == player_id
	)
	var ready_player: Dictionary = ArrayUtils.find_by(
			ready_players,
			func(p: Dictionary): return int(p["id"]) == player_id
	)
	
	players.erase(player)
	ready_players.erase(ready_player)
