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
]

func _ready() -> void:
	overlay.visible = false
	for index in buttons.size():
		buttons[index].pressed.connect(_on_reward_pressed.bind(index))

func show_selection(current_set: int, selected_rewards: Array[String], can_select: Callable) -> void:
	overlay.visible = true
	status_label.text = "セット%d終了。次の報酬を1つ選んでください。" % current_set
	history_label.text = "取得済み: %s" % _reward_history_text(selected_rewards)
	for index in buttons.size():
		buttons[index].disabled = not can_select.call(_reward_name(index))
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
	if index < 0 or index >= GameConfig.REWARD_DEFINITIONS.size():
		return ""
	return String(GameConfig.REWARD_DEFINITIONS[index].get("name", ""))

func _reward_history_text(selected_rewards: Array[String]) -> String:
	if selected_rewards.is_empty():
		return "なし"
	var reward_order: Array[String] = []
	var reward_counts := {}
	for reward_name in selected_rewards:
		if not reward_counts.has(reward_name):
			reward_order.append(reward_name)
			reward_counts[reward_name] = 0
		reward_counts[reward_name] = int(reward_counts[reward_name]) + 1
	var history_parts: Array[String] = []
	for reward_name in reward_order:
		var count: int = int(reward_counts[reward_name])
		history_parts.append("%s×%d" % [reward_name, count] if count > 1 else reward_name)
	return ", ".join(history_parts)
