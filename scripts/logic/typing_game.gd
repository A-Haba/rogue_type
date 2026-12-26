class_name TypingGame
extends RefCounted

var state := GameState.new()
var rules := RomajiRules.new()
var current_prompt: Dictionary = {}
var current_answers: Array[String] = []
var current_input := ""
var difficulty_id := GameConfig.DEFAULT_DIFFICULTY
var all_sets_cleared := true
var prompt_queue: Array = []
var set_results: Dictionary = {}
# テストで会心の抽選結果を固定できるよう、乱数の取得を差し替え可能にする。
var roll_chance: Callable = func() -> float: return randf()

func start() -> void:
	randomize()
	all_sets_cleared = true
	set_results.clear()
	state.reset()
	current_prompt = {}
	_begin_stage()

# 開始・次セット・再挑戦で共通の、ステージ単位の初期化。
func _begin_stage() -> void:
	state.target_score = GameConfig.target_score(state.current_set, difficulty_id)
	state.remaining_time = stage_time(state.current_set)
	state.timer_started = false
	state.is_paused = false
	state.is_calculating_score = false
	state.pending_score.clear()
	state.streak_guards_used = 0
	state.recovered_time = 0.0
	state.last_no_miss_bonus = 0
	state.waiting_for_next_set = false
	state.retry_available = false
	state.game_result = ""
	state.stage_status = "playing"
	state.is_playing = true
	prompt_queue.clear()
	_next_prompt()

func stage_time(set_number: int) -> float:
	return float(GameConfig.stage_definition(set_number)["time"]) + _effect_amount("time")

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
	if not state.is_playing or state.is_calculating_score or state.is_paused or not state.timer_started:
		return false
	state.play_time += minf(delta, state.remaining_time)
	state.prompt_time += minf(delta, state.remaining_time)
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

func set_paused(paused: bool) -> void:
	state.is_paused = paused and state.is_playing and not state.is_calculating_score

# 1文字の入力を判定する。戻り値は "ignored" / "miss" / "progress" / "complete"。
# "complete" のときは、呼び出し元がsubmit_answer(current_input)で確定する。
func input_character(character: String) -> String:
	if not state.is_playing or state.is_calculating_score or state.is_paused or current_prompt.is_empty():
		return "ignored"
	state.timer_started = true
	var next_input := current_input + character.to_lower()
	if not is_valid_prefix(next_input):
		register_miss()
		return "miss"
	current_input = next_input
	state.typed_count += 1
	return "complete" if is_correct_answer(current_input) else "progress"

func erase_character() -> void:
	if not state.is_playing or state.is_calculating_score or state.is_paused or current_input.is_empty():
		return
	current_input = current_input.left(-1)
	state.typed_count -= 1

func register_miss(grants_reward: bool = true) -> void:
	state.missed_count += 1
	state.prompt_missed = true
	if state.streak > 0:
		if state.streak_guards_used < int(_effect_amount("streak_guard")):
			state.streak_guards_used += 1
		else:
			state.streak = state.streak / 2 if state.has_effect("streak_keep") else 0
	# 誤ったキーの連打で得点を稼げないよう、ミス報酬は1つのお題につき1回だけ与える。
	if grants_reward and not state.miss_reward_used:
		state.miss_reward_used = true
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
	state.pending_score = _score_breakdown(normalized)
	state.is_calculating_score = true
	state.streak += 1
	state.max_streak = maxi(state.max_streak, state.streak)
	_recover_time()
	return {"correct": true, "empty": false, "expected": expected, "score": state.pending_score}

# 加点をすべて足してから、発動した倍率を順に掛ける。
func _score_breakdown(answer: String) -> Dictionary:
	var rows := _bonus_rows()
	var subtotal := 0
	for row in rows:
		subtotal += int(row["points"])
	var factor_rows := _factor_rows(answer)
	var multiplier := 1.0
	for row in factor_rows:
		multiplier *= float(row["factor"])
	return {"rows": rows + factor_rows, "subtotal": subtotal, "multiplier": multiplier, "chain": factor_rows.size(), "total": int(round(subtotal * multiplier))}

func _bonus_rows() -> Array[Dictionary]:
	var kana := String(current_prompt.get("kana", ""))
	var rows: Array[Dictionary] = []
	var base_points := GameConfig.BASE_SCORE + int(_effect_amount("flat_score"))
	var base_formula := "%d + %d" % [GameConfig.BASE_SCORE, base_points - GameConfig.BASE_SCORE] if base_points != GameConfig.BASE_SCORE else ""
	_append_bonus(rows, "基礎点", base_formula, base_points, ["flat_score"])
	_append_bonus(rows, "双子の筆", "", base_points * int(_effect_amount("double_base")), ["double_base", "flat_score"])
	var length_rate := GameConfig.LENGTH_SCORE + int(_effect_amount("length"))
	var bonus_characters := maxi(kana.length() - GameConfig.LENGTH_FREE_CHARACTERS, 0)
	_append_bonus(rows, "文字数ボーナス", "%d文字 × %d" % [bonus_characters, length_rate], bonus_characters * length_rate, ["length"])
	var streak_rate := GameConfig.STREAK_SCORE * (1 + int(_effect_amount("combo")))
	_append_bonus(rows, "連続正解ボーナス", "%d × %d" % [state.streak, streak_rate], state.streak * streak_rate, ["combo"])
	if state.missed_count == state.set_missed_count:
		_append_bonus(rows, "ノーミス強化", "", int(_effect_amount("no_miss_boost")), ["no_miss_boost"])
	_append_bonus(rows, "特定文字ボーナス", "", _character_bonus(), ["character_bonus"])
	_append_count_bonus(rows, "濁点ハンター", _count_characters(kana, GameConfig.VOICED_KANA), int(_effect_amount("voiced")), ["voiced"])
	_append_count_bonus(rows, "小さな文字の力", _count_characters(kana, GameConfig.SMALL_KANA), int(_effect_amount("small_kana")), ["small_kana"])
	_append_count_bonus(rows, "収集家", state.selected_rewards.size(), int(_effect_amount("collector")), ["collector"])
	if state.remaining_time <= GameConfig.FINAL_SPURT_TIME:
		_append_bonus(rows, "ラストスパート", "", int(_effect_amount("final_spurt")), ["final_spurt"])
	if is_boss_set():
		_append_bonus(rows, "ボス戦ボーナス", "", int(_effect_amount("boss_score")), ["boss_score"])
	return rows

func _factor_rows(answer: String) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	_append_factor(rows, "スコア倍率", "", _effect_amount("score_multiplier"), ["score_multiplier"])
	_append_factor(rows, "秘伝書", "", _effect_amount("secret_multiplier"), ["secret_multiplier"])
	var chained := mini(state.streak, GameConfig.STREAK_MULTIPLIER_LIMIT)
	_append_factor(rows, "連鎖倍率", "%d連続" % chained, chained * _effect_amount("streak_multiplier"), ["streak_multiplier"])
	if not state.prompt_missed:
		_append_factor(rows, "無傷の一撃", "", _effect_amount("perfect_multiplier"), ["perfect_multiplier"])
	var keys_per_second := answer.length() / state.prompt_time if state.prompt_time > 0.0 else 0.0
	var fast_keys := float(GameConfig.difficulty_definition(difficulty_id)["fast_keys"])
	if keys_per_second >= fast_keys:
		_append_factor(rows, "速打ちの心得", "%.1fキー/秒" % keys_per_second, _effect_amount("speed_multiplier"), ["speed_multiplier"])
	# solved_countは、この正解を数えた後の値。
	var solved_in_set := state.solved_count - state.set_solved_count
	if solved_in_set == 1:
		_append_factor(rows, "先制攻撃", "", _effect_amount("opening_multiplier"), ["opening_multiplier"])
	if solved_in_set % GameConfig.RUSH_INTERVAL == 0:
		_append_factor(rows, "五連撃", "%d問目" % solved_in_set, _effect_amount("rush_multiplier"), ["rush_multiplier"])
	_append_factor(rows, "お題の分類", String(current_prompt.get("category", "")), _category_multiplier(), ["category_multiplier"])
	var critical_chance := _effect_amount("critical_chance")
	if critical_chance > 0.0 and float(roll_chance.call()) < critical_chance:
		_append_factor(rows, "会心の一撃！", "", GameConfig.CRITICAL_FACTOR + _effect_amount("critical_power") - 1.0, ["critical_chance", "critical_power"])
	_append_factor(rows, "共鳴", "倍率%d個" % rows.size(), rows.size() * _effect_amount("resonance"), ["resonance"])
	return rows

func _append_bonus(rows: Array[Dictionary], label: String, formula: String, points: int, effects: Array) -> void:
	if points != 0:
		rows.append({"label": label, "formula": formula, "points": points, "description": _row_description(effects)})

func _append_count_bonus(rows: Array[Dictionary], label: String, count: int, rate: int, effects: Array) -> void:
	_append_bonus(rows, label, "%d × %d" % [count, rate], count * rate, effects)

func _append_factor(rows: Array[Dictionary], label: String, formula: String, increase: float, effects: Array) -> void:
	if increase > 0.0:
		rows.append({"label": label, "formula": formula, "factor": 1.0 + increase, "description": _row_description(effects)})

# 内訳の行の説明。得点のルールと、その行に効いている取得済みの報酬を並べる。
func _row_description(effects: Array) -> String:
	var lines: Array[String] = []
	for effect in effects:
		if GameConfig.SCORE_RULE_DESCRIPTIONS.has(effect):
			lines.append(GameConfig.SCORE_RULE_DESCRIPTIONS[effect])
	for entry in GameState.reward_counts(state.selected_rewards):
		var definition := GameConfig.reward_definition(entry[0])
		if effects.has(definition.get("effect", "")) and definition.get("category", current_prompt.get("category", "")) == current_prompt.get("category", ""):
			lines.append("%s: %s" % [GameState.reward_label(entry[0], entry[1]), definition["description"]])
	return "\n".join(lines)

func _count_characters(text: String, characters: String) -> int:
	var count := 0
	for character in text:
		if characters.contains(character):
			count += 1
	return count

func _category_multiplier() -> float:
	var total := 0.0
	for definition in GameConfig.REWARD_DEFINITIONS:
		if String(definition["effect"]) == "category_multiplier" and definition["category"] == current_prompt.get("category", ""):
			total += float(definition["amount"]) * state.reward_stack_count(String(definition["name"]))
	return total

func _recover_time() -> void:
	var recovery := minf(_effect_amount("time_recovery"), GameConfig.TIME_RECOVERY_LIMIT - state.recovered_time)
	state.recovered_time += recovery
	state.remaining_time += recovery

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
		state.last_no_miss_bonus = int(round(set_score() * _effect_amount("no_miss")))
		state.score += state.last_no_miss_bonus

func start_next_set() -> void:
	if state.is_reselecting_reward:
		state.is_reselecting_reward = false
		retry_stage()
		return
	state.current_set += 1
	state.save_stage_start()
	_begin_stage()

# 取得上限に達していない報酬から、重複なしで提示する候補を選ぶ。
func roll_reward_choices() -> Array:
	var candidates: Array = []
	for definition in GameConfig.reward_definitions(GameConfig.BOSS_SETS.has(_reward_set())):
		if state.can_select_reward(String(definition["name"]), _reward_set(), GameConfig.BOSS_SETS):
			candidates.append(definition)
	candidates.shuffle()
	return candidates.slice(0, GameConfig.REWARD_CHOICE_COUNT)

# 選び直しでは、直前のステージの報酬を選ぶ。
func _reward_set() -> int:
	return state.current_set - 1 if state.is_reselecting_reward else state.current_set

func can_reselect_reward() -> bool:
	return state.retry_available and state.current_set > 1 and not state.selected_rewards.is_empty()

# 報酬の組み合わせが悪くてノルマに届かないときに進めなくならないよう、直前の報酬を選び直せるようにする。
func begin_reward_reselection() -> bool:
	if not can_reselect_reward():
		return false
	state.selected_rewards.pop_back()
	state.is_reselecting_reward = true
	return true

func add_reward(reward_name: String) -> bool:
	if not state.can_select_reward(reward_name, _reward_set(), GameConfig.BOSS_SETS):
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
	state.restore_stage_start()
	state.streak = 0
	state.retry_count += 1
	_begin_stage()

func is_correct_answer(answer: String) -> bool:
	return rules.is_correct(answer, current_answers)

func is_valid_prefix(text: String) -> bool:
	return rules.is_valid_prefix(text, current_answers)

func reference_answer() -> String:
	return rules.reference_answer(current_input, current_prompt, current_answers)

func primary_answer() -> String:
	return String(current_prompt.get("romaji", "")).to_lower()

# 出題候補を混ぜて順に出し、一巡するまで同じお題を繰り返さない。
func _next_prompt() -> void:
	if prompt_queue.is_empty():
		prompt_queue = PromptDefinitions.for_set(state.current_set)
		prompt_queue.shuffle()
		if prompt_queue.size() > 1 and prompt_queue.back() == current_prompt:
			prompt_queue.push_front(prompt_queue.pop_back())
	current_prompt = prompt_queue.pop_back()
	current_answers = rules.accepted_answers_for_prompt(current_prompt)
	current_input = ""
	state.miss_reward_used = false
	state.prompt_time = 0.0
	state.prompt_missed = false
