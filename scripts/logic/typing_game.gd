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
	return bool(GameConfig.stage_definition(state.current_set).get("boss", false))

func set_score() -> int:
	return state.score - state.set_start_score

func clear_set() -> bool:
	state.last_set_cleared = boss_defeated() if is_boss_set() else set_score() >= state.target_score
	state.stage_status = "cleared" if state.last_set_cleared else "failed"
	var previously_cleared := bool(set_results.get(state.current_set, false))
	set_results[state.current_set] = state.last_set_cleared
	all_sets_cleared = true
	for result in set_results.values():
		all_sets_cleared = all_sets_cleared and bool(result)
	all_sets_cleared = set_results.size() >= GameConfig.TOTAL_SETS and all_sets_cleared
	if state.last_set_cleared and not previously_cleared:
		state.stage_clears += 1
	state.retry_available = not state.last_set_cleared
	return state.last_set_cleared

func boss_defeated() -> bool:
	return is_boss_set() and set_score() >= state.target_score

func tick(delta: float) -> bool:
	if not state.is_playing or state.is_calculating_score:
		return false
	state.remaining_time = max(state.remaining_time - delta, 0.0)
	return state.remaining_time <= 0.0

func resolve_timeout() -> String:
	if state.is_playing:
		finish_set()
		clear_set()
	if state.current_set >= GameConfig.TOTAL_SETS:
		state.game_result = "clear" if all_sets_cleared else "failed"
	else:
		state.game_result = ""
	return state.game_result

func register_miss(grants_reward: bool = true) -> void:
	state.missed_count += 1
	state.streak = 0
	if grants_reward:
		state.score += _miss_reward()

func submit_answer(answer: String) -> Dictionary:
	if state.is_calculating_score:
		return {"correct": false, "empty": true, "expected": primary_answer()}
	var normalized := answer.strip_edges().to_lower()
	var expected := primary_answer()
	if normalized.is_empty():
		# 空欄の連続送信で得点を稼げないよう、ミス報酬は与えない。
		register_miss(false)
		return {"correct": false, "empty": true, "expected": expected}
	state.submitted_count += 1
	if not rules.is_correct(normalized, current_answers):
		register_miss()
		return {"correct": false, "empty": false, "expected": expected}
	state.solved_count += 1
	var rows: Array[Dictionary] = []
	var base_points := GameConfig.BASE_SCORE + int(_effect_amount("flat_score"))
	rows.append({"label": "基礎点", "formula": "%d + 報酬 %d" % [GameConfig.BASE_SCORE, int(_effect_amount("flat_score"))], "points": base_points})
	var streak_points := int(state.streak * GameConfig.STREAK_SCORE * (1 + _effect_amount("combo")))
	rows.append({"label": "連続正解ボーナス", "formula": "%d × %d × (1 + %.0f)" % [state.streak, GameConfig.STREAK_SCORE, _effect_amount("combo")], "points": streak_points})
	var character_points := _character_bonus()
	rows.append({"label": "特定文字ボーナス", "formula": "+%d" % character_points, "points": character_points})
	var boss_points := 0
	if is_boss_set():
		boss_points = int(_effect_amount("boss_score"))
		if boss_points != 0:
			rows.append({"label": "中ボスボーナス", "formula": "+%d" % boss_points, "points": boss_points})
	var subtotal := base_points + streak_points + character_points + boss_points
	var multiplier := _effect_amount("score_multiplier")
	var total := int(round(subtotal * (1.0 + multiplier)))
	rows.append({"label": "倍率", "formula": "%d × (1 + %.0f%%)" % [subtotal, multiplier * 100.0], "points": total - subtotal})
	state.pending_score = {"rows": rows, "total": total}
	state.is_calculating_score = true
	state.streak += 1
	return {"correct": true, "empty": false, "expected": expected, "score": state.pending_score}

func confirm_score() -> void:
	if not state.is_calculating_score:
		return
	state.score += int(state.pending_score.get("total", 0))
	state.pending_score.clear()
	state.is_calculating_score = false
	_next_prompt()

func finish_set() -> void:
	state.is_playing = false
	state.remaining_time = 0.0
	var submissions_in_set := state.submitted_count - state.set_submitted_count
	var missed_in_set := state.missed_count - state.set_missed_count
	if submissions_in_set > 0 and missed_in_set == 0:
		state.score += int(_effect_amount("no_miss"))
		state.score += int(_effect_amount("no_miss_boost"))

func start_next_set() -> void:
	state.waiting_for_next_set = false
	state.retry_available = false
	state.current_set += 1
	state.set_start_score = state.score
	var definition := GameConfig.stage_definition(state.current_set)
	state.target_score = int(definition["target"])
	state.set_solved_count = state.solved_count
	state.set_missed_count = state.missed_count
	state.set_submitted_count = state.submitted_count
	state.remaining_time = float(definition["time"]) + _effect_amount("time")
	state.is_playing = true
	state.stage_status = "playing"
	prompt_pool = PromptDefinitions.for_set(state.current_set)
	_next_prompt()

func add_reward(reward_name: String) -> bool:
	if not state.can_select_reward(reward_name, state.current_set, GameConfig.BOSS_SETS):
		return false
	for reward in GameConfig.REWARD_DEFINITIONS:
		if String(reward.get("name", "")) == reward_name and bool(reward.get("boss_only", false)) and not is_boss_set():
			return false
	state.selected_rewards.append(reward_name)
	state.last_reward = reward_name
	state.waiting_for_next_set = true
	return true

func _effect_amount(effect: String) -> float:
	var total := 0.0
	for definition in GameConfig.REWARD_DEFINITIONS:
		if String(definition.get("effect", "")) == effect:
			total += float(definition.get("amount", 0)) * state.reward_stack_count(String(definition.get("name", "")))
	return total

func _miss_reward() -> int:
	return int(_effect_amount("miss_risk"))

func _character_bonus() -> int:
	var character := ""
	for definition in GameConfig.REWARD_DEFINITIONS:
		if String(definition.get("effect", "")) == "character_bonus":
			character = String(definition.get("character", ""))
			if not character.is_empty() and String(current_prompt.get("kana", "")).contains(character):
				return int(_effect_amount("character_bonus"))
	return 0

func retry_stage() -> void:
	state.score = state.set_start_score
	state.streak = 0
	state.solved_count = state.set_solved_count
	state.missed_count = state.set_missed_count
	state.submitted_count = state.set_submitted_count
	var definition := GameConfig.stage_definition(state.current_set)
	state.remaining_time = float(definition["time"]) + _effect_amount("time")
	state.retry_available = false
	state.game_result = ""
	state.stage_status = "playing"
	state.is_playing = true
	state.is_calculating_score = false
	state.pending_score.clear()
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
