class_name TypingGame
extends RefCounted

var state := GameState.new()
var rules := RomajiRules.new()
var current_index := -1
var current_prompt: Dictionary = {}
var current_answers: Array[String] = []
var all_sets_cleared := true

func start() -> void:
	randomize()
	all_sets_cleared = true
	state.reset()
	_next_prompt()

func is_boss_set() -> bool:
	return bool(GameConfig.stage_definition(state.current_set).get("boss", false))

func set_score() -> int:
	return state.score - state.set_start_score

func clear_set() -> bool:
	state.last_set_cleared = boss_defeated() if is_boss_set() else set_score() >= state.target_score
	all_sets_cleared = all_sets_cleared and state.last_set_cleared
	return state.last_set_cleared

func boss_defeated() -> bool:
	return is_boss_set() and set_score() >= state.target_score

func tick(delta: float) -> bool:
	if not state.is_playing:
		return false
	state.remaining_time = max(state.remaining_time - delta, 0.0)
	return state.remaining_time <= 0.0

func resolve_timeout() -> String:
	if state.is_playing:
		finish_set()
		clear_set()
	state.progress_state = "clear" if state.last_set_cleared else "failed"
	state.game_result = state.progress_state
	return state.progress_state

func submit_answer(answer: String, base_reward_stacks: int = 0, combo_reward_stacks: int = 0) -> Dictionary:
	var normalized := answer.strip_edges().to_lower()
	var expected := primary_answer()
	if normalized.is_empty():
		state.missed_count += 1
		state.streak = 0
		return {"correct": false, "empty": true, "expected": expected}
	state.submitted_count += 1
	if not rules.is_correct(normalized, current_answers):
		state.missed_count += 1
		state.streak = 0
		return {"correct": false, "empty": false, "expected": expected}
	state.solved_count += 1
	state.score += GameConfig.BASE_SCORE + (state.streak * GameConfig.STREAK_SCORE * (1 + combo_reward_stacks)) + (10 * base_reward_stacks)
	state.streak += 1
	_next_prompt()
	return {"correct": true, "empty": false, "expected": expected}

func finish_set() -> void:
	state.is_playing = false
	state.remaining_time = 0.0
	var submissions_in_set := state.submitted_count - state.set_submitted_count
	var missed_in_set := state.missed_count - state.set_missed_count
	if submissions_in_set > 0 and missed_in_set == 0:
		state.score += 50 * state.reward_stack_count(GameConfig.NO_MISS_REWARD)

func start_next_set() -> void:
	state.waiting_for_next_set = false
	state.current_set += 1
	state.set_start_score = state.score
	var definition := GameConfig.stage_definition(state.current_set)
	state.target_score = int(definition["target"])
	state.set_missed_count = state.missed_count
	state.set_submitted_count = state.submitted_count
	state.remaining_time = float(definition["time"]) + (5.0 * state.reward_stack_count(GameConfig.TIME_REWARD))
	state.is_playing = true
	state.progress_state = "playing"
	_next_prompt()

func add_reward(reward_name: String) -> bool:
	if not state.can_select_reward(reward_name):
		return false
	state.selected_rewards.append(reward_name)
	state.waiting_for_next_set = true
	return true

func is_correct_answer(answer: String) -> bool:
	return rules.is_correct(answer, current_answers)

func is_valid_prefix(text: String) -> bool:
	return rules.is_valid_prefix(text, current_answers)

func primary_answer() -> String:
	return String(current_prompt.get("romaji", "")).to_lower()

func _next_prompt() -> void:
	if PromptDefinitions.PROMPTS.is_empty():
		current_prompt = {}
		current_answers = []
		return
	var new_index := randi() % PromptDefinitions.PROMPTS.size()
	if PromptDefinitions.PROMPTS.size() > 1:
		while new_index == current_index:
			new_index = randi() % PromptDefinitions.PROMPTS.size()
	current_index = new_index
	current_prompt = PromptDefinitions.PROMPTS[current_index]
	current_answers = rules.accepted_answers_for_prompt(current_prompt)
