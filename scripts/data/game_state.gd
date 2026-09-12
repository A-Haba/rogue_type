class_name GameState
extends RefCounted

var remaining_time := GameConfig.ROUND_TIME
var score := 0
var streak := 0
var solved_count := 0
var missed_count := 0
var set_missed_count := 0
var submitted_count := 0
var set_submitted_count := 0
var current_set := 1
var selected_rewards: Array[String] = []
var is_playing := false
var waiting_for_next_set := false

func reset() -> void:
	remaining_time = GameConfig.ROUND_TIME
	score = 0
	streak = 0
	solved_count = 0
	missed_count = 0
	set_missed_count = 0
	submitted_count = 0
	set_submitted_count = 0
	current_set = 1
	selected_rewards.clear()
	is_playing = true
	waiting_for_next_set = false

func reward_stack_count(reward_name: String) -> int:
	return selected_rewards.count(reward_name)

func can_select_reward(reward_name: String) -> bool:
	for reward in GameConfig.REWARD_DEFINITIONS:
		if String(reward.get("name", "")) == reward_name:
			var max_stacks := int(reward.get("max_stacks", -1))
			return max_stacks < 0 or reward_stack_count(reward_name) < max_stacks
	return false
