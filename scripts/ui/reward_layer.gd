class_name RewardLayer
extends CanvasLayer

signal reward_selected(index: int)

const HISTORY_FONT_SIZE := 18
const HISTORY_COLOR := Color("#9eacc5")
const KIND_COLORS := {"add": Color("#93c5fd"), "mult": Color("#fca5a5"), "support": Color("#86efac")}

@onready var overlay: Control = $Overlay
@onready var status_label: Label = $Overlay/Center/RewardCard/RewardPanel/RewardStatusLabel
@onready var history: HFlowContainer = $Overlay/Center/RewardCard/RewardPanel/RewardHistory
@onready var buttons: Array[Button] = [
	$Overlay/Center/RewardCard/RewardPanel/RewardButtons/Choice1,
	$Overlay/Center/RewardCard/RewardPanel/RewardButtons/Choice2,
	$Overlay/Center/RewardCard/RewardPanel/RewardButtons/Choice3,
]
var available_rewards: Array = []

func _ready() -> void:
	overlay.visible = false
	for index in buttons.size():
		buttons[index].pressed.connect(_on_reward_pressed.bind(index))

func show_selection(status_text: String, selected_rewards: Array[String], choices: Array) -> void:
	overlay.visible = true
	status_label.text = status_text
	_show_history(selected_rewards)
	available_rewards = choices
	for index in buttons.size():
		buttons[index].visible = index < available_rewards.size()
		if index >= available_rewards.size():
			continue
		var definition: Dictionary = available_rewards[index]
		var owned := selected_rewards.count(String(definition["name"]))
		var body := buttons[index].get_node("Margin/Body")
		var kind := String(definition["kind"])
		body.get_node("KeyLabel").text = "%d　%s" % [index + 1, GameConfig.REWARD_KIND_NAMES[kind]]
		body.get_node("KeyLabel").modulate = KIND_COLORS[kind]
		body.get_node("NameLabel").text = String(definition["name"])
		body.get_node("DescriptionLabel").text = String(definition.get("description", ""))
		body.get_node("OwnedLabel").text = "取得済み ×%d" % owned if owned > 0 else ""
	if not available_rewards.is_empty():
		buttons[0].grab_focus()

# 取得済みの報酬を1つずつ並べ、マウスを重ねると説明が出るようにする。
func _show_history(selected_rewards: Array[String]) -> void:
	for child in history.get_children():
		history.remove_child(child)
		child.queue_free()
	_add_history_label("取得済み:" if not selected_rewards.is_empty() else "取得済み: なし", "", HISTORY_COLOR)
	for entry in GameState.reward_counts(selected_rewards):
		var definition := GameConfig.reward_definition(entry[0])
		var kind := String(definition["kind"])
		_add_history_label(GameState.reward_label(entry[0], entry[1]), "%s　%s\n%s" % [entry[0], GameConfig.REWARD_KIND_NAMES[kind], definition["description"]], KIND_COLORS[kind])

func _add_history_label(text: String, tooltip: String, color: Color) -> void:
	var label := Label.new()
	label.text = text
	label.tooltip_text = tooltip
	# Labelは既定でマウスに反応せず、説明が出ないため、反応するように変える。
	label.mouse_filter = Control.MOUSE_FILTER_PASS
	label.add_theme_font_size_override("font_size", HISTORY_FONT_SIZE)
	label.add_theme_color_override("font_color", color)
	history.add_child(label)

func close() -> void:
	overlay.visible = false

func reward_name(index: int) -> String:
	if index < 0 or index >= available_rewards.size():
		return ""
	return String(available_rewards[index].get("name", ""))

func handle_key(keycode: Key) -> void:
	var index := keycode - KEY_1 if keycode >= KEY_1 and keycode <= KEY_9 else keycode - KEY_KP_1
	if index >= 0 and index < available_rewards.size():
		_on_reward_pressed(index)

func _on_reward_pressed(index: int) -> void:
	reward_selected.emit(index)
