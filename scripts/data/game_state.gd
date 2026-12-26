class_name GameState
extends RefCounted

var remaining_time := float(GameConfig.stage_definition(1)["time"])
var score := 0
var streak := 0
var solved_count := 0
var set_solved_count := 0
var missed_count := 0
var set_missed_count := 0
var submitted_count := 0
var set_submitted_count := 0
var current_set := 1
var selected_rewards: Array[String] = []
var is_playing := false
var is_calculating_score := false
var pending_score := {}
var waiting_for_next_set := false
var target_score := int(GameConfig.stage_definition(1)["target"])
var set_start_score := 0
var last_set_cleared := false
var game_result := ""
var stage_status := "playing"
var stage_clears := 0
var last_reward := ""
var retry_available := false

func reset() -> void:
	remaining_time = float(GameConfig.stage_definition(1)["time"])
	score = 0
	streak = 0
	solved_count = 0
	set_solved_count = 0
	missed_count = 0
	set_missed_count = 0
	submitted_count = 0
	set_submitted_count = 0
	current_set = 1
	selected_rewards.clear()
	is_playing = true
	is_calculating_score = false
	pending_score.clear()
	waiting_for_next_set = false
	target_score = int(GameConfig.stage_definition(1)["target"])
	set_start_score = 0
	last_set_cleared = false
	game_result = ""
	stage_status = "playing"
	stage_clears = 0
	last_reward = ""
	retry_available = false

func reward_stack_count(reward_name: String) -> int:
	return selected_rewards.count(reward_name)

static func reward_history_text(rewards: Array[String]) -> String:
	if rewards.is_empty():
		return "なし"
	var reward_order: Array[String] = []
	var reward_counts := {}
	for reward_name in rewards:
		if not reward_counts.has(reward_name):
			reward_order.append(reward_name)
			reward_counts[reward_name] = 0
		reward_counts[reward_name] = int(reward_counts[reward_name]) + 1
	var history_parts: Array[String] = []
	for reward_name in reward_order:
		var count: int = int(reward_counts[reward_name])
		history_parts.append("%s×%d" % [reward_name, count] if count > 1 else reward_name)
	return ", ".join(history_parts)

func can_select_reward(reward_name: String, current_set: int = 1, boss_sets: Array = []) -> bool:
	for reward in GameConfig.REWARD_DEFINITIONS:
		if String(reward.get("name", "")) == reward_name:
			if String(reward.get("condition", "")) == "boss_only" and not boss_sets.has(current_set):
				return false
			var max_stacks := int(reward.get("max_stacks", -1))
			return max_stacks < 0 or reward_stack_count(reward_name) < max_stacks
	return false
