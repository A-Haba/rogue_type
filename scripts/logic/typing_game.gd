class_name TypingGame
extends RefCounted

var state := GameState.new()
var rules := RomajiRules.new()
var current_index := -1
var current_prompt: Dictionary = {}
var current_answers: Array[String] = []
var all_sets_cleared := true
var prompt_pool: Array = []
var set_results: Dictionary = {}

func start() -> void:
	randomize()
	all_sets_cleared = true
	set_results.clear()
	state.reset()
	prompt_pool = PromptDefinitions.for_set(state.current_set)
	_next_prompt()

func is_boss_set() -> bool:
	return GameConfig.BOSS_SETS.has(state.current_set)

func set_score() -> int:
	return state.score - state.set_start_score

func clear_set() -> bool:
	state.last_set_cleared = set_score() >= state.target_score
	state.stage_status = "cleared" if state.last_set_cleared else "failed"
	var previously_cleared := bool(set_results.get(state.current_set, false))
	set_results[state.current_set] = state.last_set_cleared
	all_sets_cleared = true
	for result in set_results.values():
		all_sets_cleared = all_sets_cleared and bool(result)
	if state.last_set_cleared and not previously_cleared:
		state.stage_clears += 1
	state.retry_available = not state.last_set_cleared
	return state.last_set_cleared

func tick(delta: float) -> bool:
	if not state.is_playing:
		return false
	state.remaining_time = max(state.remaining_time - delta, 0.0)
	return state.remaining_time <= 0.0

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
	state.retry_available = false
	state.current_set += 1
	state.set_start_score = state.score
	state.target_score = GameConfig.TARGET_SCORE_PER_SET + (100 * maxi(state.current_set - 1, 0))
	state.set_missed_count = state.missed_count
	state.set_submitted_count = state.submitted_count
	state.remaining_time = GameConfig.ROUND_TIME + (5.0 * state.reward_stack_count(GameConfig.TIME_REWARD))
	state.is_playing = true
	state.stage_status = "playing"
	prompt_pool = PromptDefinitions.for_set(state.current_set)
	_next_prompt()

func add_reward(reward_name: String) -> bool:
	if not state.can_select_reward(reward_name):
		return false
	for reward in GameConfig.REWARD_DEFINITIONS:
		if String(reward.get("name", "")) == reward_name and bool(reward.get("boss_only", false)) and not is_boss_set():
			return false
	state.selected_rewards.append(reward_name)
	state.last_reward = reward_name
	state.waiting_for_next_set = true
	return true

func retry_stage() -> void:
	state.score = state.set_start_score
	state.streak = 0
	state.missed_count = state.set_missed_count
	state.submitted_count = state.set_submitted_count
	state.remaining_time = GameConfig.ROUND_TIME + (5.0 * state.reward_stack_count(GameConfig.TIME_REWARD))
	state.retry_available = false
	state.stage_status = "playing"
	state.is_playing = true
	_next_prompt()

func is_correct_answer(answer: String) -> bool:
	return rules.is_correct(answer, current_answers)

func is_valid_prefix(text: String) -> bool:
	return rules.is_valid_prefix(text, current_answers)

func primary_answer() -> String:
	return String(current_prompt.get("romaji", "")).to_lower()

func _next_prompt() -> void:
	if prompt_pool.is_empty():
		prompt_pool = PromptDefinitions.for_set(state.current_set)
	if prompt_pool.is_empty():
		current_prompt = {}
		current_answers = []
		return
	var new_index := randi() % prompt_pool.size()
	if prompt_pool.size() > 1:
		while new_index == current_index:
			new_index = randi() % prompt_pool.size()
	current_index = new_index
	current_prompt = prompt_pool[current_index]
	current_answers = rules.accepted_answers_for_prompt(current_prompt)
