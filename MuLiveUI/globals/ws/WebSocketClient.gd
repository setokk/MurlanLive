extends Node

var config: ProtocolConfig = ProtocolConfigProvider.get_config()
var socket: WebSocketPeer = WebSocketPeer.new()
var connected: bool = false
var generator: Generator = Generator.new(config)
var parser: Parser = Parser.new(config)

signal connection_established
signal connection_closed(code: int, reason: String, clean: bool)

# Server Events
signal inform_play_hand_resp(resp: InformPlayHandResp)
signal inform_pass_resp(resp: InformPassResp)
signal inform_give_card_resp(resp: InformGiveCardResp)
signal inform_game_start_resp(resp: InformGameStartResp)
signal inform_game_finish_resp(resp: InformGameFinishResp)
signal inform_player_join_room_resp(resp: InformPlayerJoinRoomResp)
signal inform_player_leave_room_resp(resp: InformPlayerLeaveRoomResp)
signal inform_player_lost_connection_resp(resp: InformPlayerLostConnectionResp)
signal inform_player_ready_resp(resp: InformPlayerReadyResp)
signal inform_player_chat_resp(resp: InformPlayerChatResp)
signal inform_update_room_details_resp(resp: InformUpdateRoomDetailsResp)
signal inform_player_kicked_resp(resp: InformPlayerKickedResp)
signal inform_player_reconnected_resp(resp: InformPlayerReconnectedResp)
signal inform_update_player_info_resp(resp: InformUpdatePlayerInfoResp)

# Client Events
signal game_state_resp(resp: GameStateResp)
signal play_hand_resp(resp: PlayHandResp)
signal pass_resp(resp: PassResp)
signal available_rooms_resp(resp: AvailableRoomsResp)
signal join_room_resp(resp: JoinRoomResp)
signal create_room_resp(resp: CreateRoomResp)
signal give_card_resp(resp: GiveCardResp)
signal leave_room_resp(resp: LeaveRoomResp)
signal ready_resp(resp: ReadyResp)
signal chat_resp(resp: ChatResp)
signal update_room_details_resp(resp: UpdateRoomDetailsResp)
signal kick_resp(resp: UpdateRoomDetailsResp)
signal mute_resp(resp: UpdateRoomDetailsResp)
signal unmute_resp(resp: UpdateRoomDetailsResp)
signal block_resp(resp: UpdateRoomDetailsResp)
signal unblock_resp(resp: UpdateRoomDetailsResp)
signal reconnect_resp(resp: ReconnectResp)
signal update_player_info_resp(resp: UpdatePlayerInfoResp)

var resp_signal_handlers: Dictionary[String, Callable] = {
	ServerEvent.id(ServerEvent.Value.INFORM_PLAY_HAND): func(resp): inform_play_hand_resp.emit(resp),
	ServerEvent.id(ServerEvent.Value.INFORM_PASS): func(resp): inform_pass_resp.emit(resp),
	ServerEvent.id(ServerEvent.Value.INFORM_GIVE_CARD): func(resp): inform_give_card_resp.emit(resp),
	ServerEvent.id(ServerEvent.Value.INFORM_GAME_START): func(resp): inform_game_start_resp.emit(resp),
	ServerEvent.id(ServerEvent.Value.INFORM_GAME_FINISH): func(resp): inform_game_finish_resp.emit(resp),
	ServerEvent.id(ServerEvent.Value.INFORM_PLAYER_JOIN_ROOM): func(resp): inform_player_join_room_resp.emit(resp),
	ServerEvent.id(ServerEvent.Value.INFORM_PLAYER_LEAVE_ROOM): func(resp): inform_player_leave_room_resp.emit(resp),
	ServerEvent.id(ServerEvent.Value.INFORM_PLAYER_LOST_CONNECTION): func(resp): inform_player_lost_connection_resp.emit(resp),
	ServerEvent.id(ServerEvent.Value.INFORM_PLAYER_READY): func(resp): inform_player_ready_resp.emit(resp),
	ServerEvent.id(ServerEvent.Value.INFORM_PLAYER_CHAT): func(resp): inform_player_chat_resp.emit(resp),
	ServerEvent.id(ServerEvent.Value.INFORM_UPDATE_ROOM_DETAILS): func(resp): inform_update_room_details_resp.emit(resp),
	ServerEvent.id(ServerEvent.Value.INFORM_PLAYER_KICKED): func(resp): inform_player_kicked_resp.emit(resp),
	ServerEvent.id(ServerEvent.Value.INFORM_PLAYER_RECONNECTED): func(resp): inform_player_reconnected_resp.emit(resp),
	ServerEvent.id(ServerEvent.Value.INFORM_UPDATE_PLAYER_INFO): func(resp): inform_update_player_info_resp.emit(resp),
	
	ClientEvent.id(ClientEvent.Value.GAME_STATE): func(resp): game_state_resp.emit(resp),
	ClientEvent.id(ClientEvent.Value.PLAY_HAND): func(resp): play_hand_resp.emit(resp),
	ClientEvent.id(ClientEvent.Value.PASS): func(resp): pass_resp.emit(resp),
	ClientEvent.id(ClientEvent.Value.AVAILABLE_ROOMS): func(resp): available_rooms_resp.emit(resp),
	ClientEvent.id(ClientEvent.Value.JOIN_ROOM): func(resp): join_room_resp.emit(resp),
	ClientEvent.id(ClientEvent.Value.CREATE_ROOM): func(resp): create_room_resp.emit(resp),
	ClientEvent.id(ClientEvent.Value.GIVE_CARD): func(resp): give_card_resp.emit(resp),
	ClientEvent.id(ClientEvent.Value.LEAVE_ROOM): func(resp): leave_room_resp.emit(resp),
	ClientEvent.id(ClientEvent.Value.READY): func(resp): ready_resp.emit(resp),
	ClientEvent.id(ClientEvent.Value.CHAT): func(resp): chat_resp.emit(resp),
	ClientEvent.id(ClientEvent.Value.UPDATE_ROOM_DETAILS): func(resp): update_room_details_resp.emit(resp),
	ClientEvent.id(ClientEvent.Value.KICK): func(resp): kick_resp.emit(resp),
	ClientEvent.id(ClientEvent.Value.MUTE): func(resp): mute_resp.emit(resp),
	ClientEvent.id(ClientEvent.Value.UNMUTE): func(resp): unmute_resp.emit(resp),
	ClientEvent.id(ClientEvent.Value.BLOCK): func(resp): block_resp.emit(resp),
	ClientEvent.id(ClientEvent.Value.UNBLOCK): func(resp): unblock_resp.emit(resp),
	ClientEvent.id(ClientEvent.Value.RECONNECT): func(resp): reconnect_resp.emit(resp),
	ClientEvent.id(ClientEvent.Value.UPDATE_PLAYER_INFO): func(resp): update_player_info_resp.emit(resp)
}

func send_message(req: Req) -> bool:
	print("Sending Req: ", req.get_script().get_global_name())
	socket.send_text(generator.generate_message(req))
	return true

func handle_server_inform_resp():
	var packet: PackedByteArray = socket.get_packet()
	if not socket.was_string_packet():
		return
	
	var server_message: String = packet.get_string_from_utf8()
	print("< Got text data from server: %s" % server_message)
	
	var resp: Resp = parser.parse(server_message)
	resp_signal_handlers[resp.get_event_id()].call(resp)

func connect_to_ws(jwt: String) -> bool:
	if connected:
		return false

	var scheme: String = "wss" if config.protocol_use_tls else "ws"
	var wss_url: String = "%s://%s:%d/ws/game-lobby" % [scheme, config.protocol_host, config.protocol_port]
	var url: String = "%s?jwt=%s&v=%s" % [wss_url, jwt, config.protocol_version]
	
	var err: int = socket.connect_to_url(url)
	if err != OK:
		push_error("Unable to connect to %s." % url)
		return false

	set_process(true)
	
	print("Initiating connection to %s..." % wss_url)
	return true

func disconnect_from_ws():
	if socket.get_ready_state() == WebSocketPeer.STATE_OPEN:
		socket.close()

	connected = false
	set_process(false)

func _ready():
	set_process(false)

func _process(_delta):
	socket.poll()

	var state = socket.get_ready_state()
	if state == WebSocketPeer.STATE_OPEN:
		if not connected:
			connection_established.emit()
			connected = true
		
		while socket.get_available_packet_count():
			handle_server_inform_resp()
	elif state == WebSocketPeer.STATE_CLOSING:
		pass
	elif state == WebSocketPeer.STATE_CLOSED:
		var code: int = socket.get_close_code()
		var reason: String = socket.get_close_reason()
		var clean: bool = code != -1
		print("WebSocket closed with code: %d, reason: %s" % [code, reason])
		connected = false
		set_process(false)
		connection_closed.emit(code, reason, clean)
