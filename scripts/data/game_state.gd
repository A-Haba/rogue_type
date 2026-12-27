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
var typed_count := 0
var set_typed_count := 0
var play_time := 0.0
var set_play_time := 0.0
var max_streak := 0
var set_max_streak := 0
var retry_count := 0
var timer_started := false
var is_paused := false
var miss_reward_used := false
var streak_guards_used := 0
var recovered_time := 0.0
var last_no_miss_bonus := 0
var prompt_time := 0.0
var prompt_missed := false
# 失敗後に、直前の報酬を選び直している間だけtrue。
var is_reselecting_reward := false
var current_set := 1
var selected_rewards: Array[String] = []
# 取得順の所持ジャンル。同じジャンルを重ねて取ると複数入り、その分だけ出題されやすくなる。
var genres: Array[String] = []
# 報酬を選んだ後、ルートを選び終えるまでの間だけtrue。
var is_choosing_route := false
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
	typed_count = 0
	set_typed_count = 0
	play_time = 0.0
	set_play_time = 0.0
	max_streak = 0
	set_max_streak = 0
	retry_count = 0
	timer_started = false
	is_paused = false
	miss_reward_used = false
	streak_guards_used = 0
	recovered_time = 0.0
	last_no_miss_bonus = 0
	prompt_time = 0.0
	prompt_missed = false
	is_reselecting_reward = false
	current_set = 1
	selected_rewards.clear()
	genres.clear()
	is_choosing_route = false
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

# ステージ開始時の累計値を控える。restore_stage_start()と対で保つ。
func save_stage_start() -> void:
	set_start_score = score
	set_solved_count = solved_count
	set_missed_count = missed_count
	set_submitted_count = submitted_count
	set_typed_count = typed_count
	set_play_time = play_time
	set_max_streak = max_streak

func restore_stage_start() -> void:
	score = set_start_score
	solved_count = set_solved_count
	missed_count = set_missed_count
	submitted_count = set_submitted_count
	typed_count = set_typed_count
	play_time = set_play_time
	max_streak = set_max_streak

func accuracy_percent() -> int:
	var attempts := typed_count + missed_count
	return 100 if attempts == 0 else int(round(float(typed_count) / attempts * 100.0))

func keys_per_minute() -> int:
	return 0 if play_time <= 0.0 else int(round(typed_count / play_time * 60.0))

func has_effect(effect: String) -> bool:
	for reward in GameConfig.REWARD_DEFINITIONS:
		if String(reward["effect"]) == effect and selected_rewards.has(String(reward["name"])):
			return true
	return false

func reward_stack_count(reward_name: String) -> int:
	return selected_rewards.count(reward_name)

# 重ね取りを1つに数えた、所持ジャンルの種類の数。
func genre_count() -> int:
	return reward_counts(genres).size()

# 次に出るお題がそのジャンルになる割合。
func genre_share(genre: String) -> float:
	return float(genres.count(genre)) / maxi(genres.size(), 1)

# 取得順に、重複をまとめた [報酬名, 個数] の並びを返す。
static func reward_counts(rewards: Array[String]) -> Array:
	var result: Array = []
	for reward_name in rewards:
		if not result.any(func(entry): return entry[0] == reward_name):
			result.append([reward_name, rewards.count(reward_name)])
	return result

static func reward_label(reward_name: String, count: int) -> String:
	return "%s×%d" % [reward_name, count] if count > 1 else reward_name

static func reward_history_text(rewards: Array[String]) -> String:
	if rewards.is_empty():
		return "なし"
	return ", ".join(reward_counts(rewards).map(func(entry): return reward_label(entry[0], entry[1])))

func can_select_reward(reward_name: String, current_set: int = 1, boss_sets: Array = []) -> bool:
	for reward in GameConfig.REWARD_DEFINITIONS:
		if String(reward.get("name", "")) == reward_name:
			if String(reward.get("condition", "")) == "boss_only" and not boss_sets.has(current_set):
				return false
			if reward.has("requires") and not has_effect(String(reward["requires"])):
				return false
			if reward.has("category") and not genres.has(String(reward["category"])):
				return false
			var max_stacks := int(reward.get("max_stacks", -1))
			return max_stacks < 0 or reward_stack_count(reward_name) < max_stacks
	return false
