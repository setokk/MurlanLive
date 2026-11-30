extends Panel

class_name Chat

const CHAT_ITEM_SCENE: PackedScene = preload("res://scenes/ChatItem.tscn")

@onready var message_input: LineEdit = $MarginContainer/VBoxContainer/HBoxContainer/MessageInput
@onready var send_button: Button = $MarginContainer/VBoxContainer/HBoxContainer/SendButton
@onready var messages: VBoxContainer = $MarginContainer/VBoxContainer/ChatMessagesContainer/Messages
@onready var chat_scroll_container = $MarginContainer/VBoxContainer/ChatMessagesContainer
var v_scroll_bar : VScrollBar
var message: String

func _ready() -> void:
	v_scroll_bar = chat_scroll_container.get_v_scroll_bar()
	setup_scrollbar()
	message_input.keep_editing_on_text_submit = true
	send_button.pressed.connect(_on_message_requested)
	message_input.text_submitted.connect(func(_text: String) -> void:
		_on_message_requested()
	)
	WebSocketClient.chat_resp.connect(_on_message_completed)
	WebSocketClient.inform_player_chat_resp.connect(_on_opponent_message)

func add_message(username: String, show_username: bool, mess: String, is_own: bool = false) -> void:
	var chat_item: ChatItem = CHAT_ITEM_SCENE.instantiate()
	if not show_username:
		chat_item.set_type(ChatItem.Type.SYSTEM)
	elif is_own:
		# The "You" label is resolved (and re-resolved on language change) by ChatItem itself.
		chat_item.set_type(ChatItem.Type.OWN)
	else:
		chat_item.set_type(ChatItem.Type.OTHER)
		chat_item.set_username(username)
	chat_item.set_message(mess)
	messages.add_child(chat_item)
	await get_tree().process_frame
	chat_item.grab_focus.call_deferred()
	

## Adds a system line ("X joined the room", ...) from a translation key. The key and its
## format args are kept on the item so it re-translates if the language changes.
func add_system_message(message_key: String, args: Array = []) -> void:
	var chat_item: ChatItem = CHAT_ITEM_SCENE.instantiate()
	chat_item.set_type(ChatItem.Type.SYSTEM)
	chat_item.set_translatable_message(message_key, args)
	messages.add_child(chat_item)
	await get_tree().process_frame
	chat_item.grab_focus()
	
func _on_message_requested() -> void:
	message = message_input.text.strip_edges()
	if message.is_empty():
		PopupFactory.warning(tr("CHAT_EMPTY_MESSAGE_WARNING"))
	else:
		WebSocketClient.send_message(ChatReq.new(message))
	message_input.grab_focus.call_deferred()

func _on_message_completed(resp: ChatResp) -> void:
	if resp.response_status == 200:
		add_message("", true, message, true)
		message_input.clear()
		message_input.release_focus()
	else:
		PopupFactory.error(tr("CHAT_SEND_ERROR"))

func _on_opponent_message(resp: InformPlayerChatResp) -> void:
	if resp.response_status == 200:
		var username: String = resp.player["username"]
		add_message(username, true, resp.message)

func setup_scrollbar() -> void:
	var track := StyleBoxFlat.new()
	track.bg_color = MainPalette.get_color(MainPalette.Hue.INK, 9)
	track.set_border_width(SIDE_LEFT, 4)
	track.set_border_width(SIDE_RIGHT, 4)
	track.border_color = track.bg_color
	

	var grabber := StyleBoxFlat.new()
	grabber.bg_color = MainPalette.get_color(MainPalette.Hue.NEUTRAL_GRAY, 4)
	grabber.set_border_width_all(1)
	grabber.border_color = track.border_color
	
	var grabber_hover := StyleBoxFlat.new()
	grabber_hover.bg_color = MainPalette.get_color(MainPalette.Hue.NEUTRAL_GRAY, 3)
	grabber_hover.set_border_width_all(1)
	grabber_hover.border_color = track.border_color

	v_scroll_bar.add_theme_stylebox_override("scroll", track)
	v_scroll_bar.add_theme_stylebox_override("grabber", grabber)
	v_scroll_bar.add_theme_stylebox_override("grabber_highlight", grabber_hover)
	v_scroll_bar.add_theme_stylebox_override("grabber_pressed", grabber_hover)

	#v_scroll_bar.add_theme_constant_override("scrollbar_width", 12)
