class_name TitleScreen
extends Control

signal start_requested
signal difficulty_changed(difficulty_id: String)
signal sound_toggled

@onready var difficulty_label: Label = $Center/Body/DifficultyLabel
@onready var best_label: Label = $Center/Body/BestLabel
@onready var start_button: Button = $Center/Body/StartButton
@onready var sound_button: Button = $Center/Body/SoundButton
@onready var difficulty_buttons: Array[Button] = [
	$Center/Body/DifficultyButtons/EasyButton,
	$Center/Body/DifficultyButtons/NormalButton,
	$Center/Body/DifficultyButtons/HardButton,
	$Center/Body/DifficultyButtons/ExtremeButton,
]
var selected_index := 0

func _ready() -> void:
	start_button.pressed.connect(func(): start_requested.emit())
	sound_button.pressed.connect(func(): sound_toggled.emit())
	for index in difficulty_buttons.size():
		difficulty_buttons[index].text = GameConfig.DIFFICULTY_DEFINITIONS[index]["name"]
		difficulty_buttons[index].pressed.connect(_select.bind(index))

func show_title(difficulty_id: String, best_score: int, sound_enabled: bool) -> void:
	var definition := GameConfig.difficulty_definition(difficulty_id)
	selected_index = GameConfig.DIFFICULTY_DEFINITIONS.find(definition)
	for index in difficulty_buttons.size():
		difficulty_buttons[index].set_pressed_no_signal(index == selected_index)
	difficulty_label.text = "%s（最初の目標 %d点）　←→ で変更" % [definition["description"], GameConfig.target_score(1, difficulty_id)]
	best_label.text = "ベストスコア %d" % best_score if best_score > 0 else "ベストスコア なし"
	sound_button.text = "効果音: %s (M)" % ("オン" if sound_enabled else "オフ")
	visible = true

func handle_key(keycode: Key) -> void:
	match keycode:
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE: start_requested.emit()
		KEY_LEFT: _select(maxi(selected_index - 1, 0))
		KEY_RIGHT: _select(mini(selected_index + 1, difficulty_buttons.size() - 1))
		KEY_M: sound_toggled.emit()

func _select(index: int) -> void:
	difficulty_changed.emit(String(GameConfig.DIFFICULTY_DEFINITIONS[index]["id"]))
