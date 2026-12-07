extends HBoxContainer

const LANGUAGES := [
	{"code": "en", "name": "English"},
	{"code": "sq", "name": "Shqip"},
]
const SETTINGS_PATH := "user://settings.cfg"

@onready var english_button: Button = $English
@onready var albanian_button: Button = $Albanian

var language_buttons: Array[Button]

func _ready() -> void:
	language_buttons.append(english_button)
	language_buttons.append(albanian_button)
	for i in language_buttons.size():
		language_buttons[i].text = str(LANGUAGES[i].code).to_upper()
		language_buttons[i].toggled.connect(_on_language_toggled.bind(i))

	_apply_locale(_load_saved_locale())
	


func _on_language_toggled(toggled_on: bool, id: int) -> void:
	if not toggled_on:
		return
		
	var code: String = LANGUAGES[id].code
	_apply_locale(code)
	_save_locale(code)

func _apply_locale(code: String) -> void:
	TranslationServer.set_locale(code)
	for i in language_buttons.size():
		if LANGUAGES[i].code == code:
			language_buttons[i].set_pressed_no_signal(true)
			break

func _save_locale(code: String) -> void:
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH) # keep other settings if the file exists
	cfg.set_value("general", "locale", code)
	cfg.save(SETTINGS_PATH)

func _load_saved_locale() -> String:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		return cfg.get_value("general", "locale", "en")
	return "en"
