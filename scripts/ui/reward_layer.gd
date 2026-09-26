class_name RewardLayer
extends CanvasLayer

signal reward_selected(index: int)

@onready var overlay: Control = $Overlay
@onready var status_label: Label = $Overlay/RewardCard/RewardPanel/RewardStatusLabel
@onready var history_label: Label = $Overlay/RewardCard/RewardPanel/RewardHistoryLabel
@onready var buttons: Array[Button] = [
	$Overlay/RewardCard/RewardPanel/RewardButtons/BaseScoreButton,
	$Overlay/RewardCard/RewardPanel/RewardButtons/TimeButton,
	$Overlay/RewardCard/RewardPanel/RewardButtons/NoMissButton,
	$Overlay/RewardCard/RewardPanel/RewardButtons/ComboButton,
]
var available_rewards: Array = []

func _ready() -> void:
	overlay.visible = false
	while buttons.size() < GameConfig.REWARD_DEFINITIONS.size():
		var button := Button.new()
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		$Overlay/RewardCard/RewardPanel/RewardButtons.add_child(button)
		buttons.append(button)
	for index in buttons.size():
		buttons[index].pressed.connect(_on_reward_pressed.bind(index))

func show_selection(current_set: int, selected_rewards: Array[String], can_select: Callable) -> void:
	overlay.visible = true
	status_label.text = "セット%d終了！ 次の報酬を1つ選んでください。" % current_set
	history_label.text = "取得済み: %s" % _reward_history_text(selected_rewards)
available_rewards = GameConfig.reward_definitions(bool(GameConfig.stage_definition(current_set).get("boss", false)))
	for index in buttons.size():
		buttons[index].visible = index < available_rewards.size()
		buttons[index].text = _reward_name(index)
		buttons[index].disabled = not can_select.call(_reward_name(index), current_set, GameConfig.BOSS_SETS)
		if index >= available_rewards.size():
			continue
		var definition: Dictionary = available_rewards[index]
		buttons[index].tooltip_text = String(definition.get("description", ""))
		buttons[index].autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		buttons[index].text = "%s\n%s" % [_reward_name(index), definition.get("description", "")]
	for button in buttons:
		if not button.disabled:
			button.grab_focus()
			break

func confirm_selection(reward_name: String) -> void:
	overlay.visible = false
	status_label.text = "選択済み: %s" % reward_name
	for button in buttons:
		button.disabled = true

func reward_name(index: int) -> String:
	return _reward_name(index)

func _on_reward_pressed(index: int) -> void:
	reward_selected.emit(index)

func _reward_name(index: int) -> String:
	if index < 0 or index >= available_rewards.size():
		return ""
	return String(available_rewards[index].get("name", ""))

func _reward_history_text(selected_rewards: Array[String]) -> String:
	return GameState.reward_history_text(selected_rewards)
