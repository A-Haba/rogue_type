extends SceneTree

var failures: Array[String] = []
var timed_out := false

func _init() -> void:
	create_timer(30.0).timeout.connect(_on_timeout)
	var main := preload("res://scripts/main.gd").new()
	main.current_prompt = {"kana": "し", "romaji": "shi"}
	main.current_answers = main._accepted_answers_for_prompt(main.current_prompt)
	_assert(main._is_correct_answer("si"), "shi/si variants should be accepted")
	main.current_prompt = {"kana": "ねこ", "romaji": "neko"}
	main.current_answers = main._accepted_answers_for_prompt(main.current_prompt)
	_assert(main._is_correct_answer("neko"), "primary romaji should be accepted")
	_assert(not main._is_correct_answer("nekx"), "invalid romaji should be rejected")
	_assert(main._is_valid_prefix("ne"), "valid prefixes should be accepted")
	_assert(not main._is_valid_prefix("nx"), "invalid prefixes should be rejected")
	_assert(main._accepted_answers_for_prompt({"kana": "し", "romaji": "shi"}).has("si"), "kana variants should be generated")
	var typing_game := TypingGame.new()
	typing_game.current_prompt = {"kana": "し", "romaji": "shi"}
	typing_game.current_answers = typing_game.rules.accepted_answers_for_prompt(typing_game.current_prompt)
	typing_game.state.is_playing = true
	var expected_before_transition := typing_game.primary_answer()
	var submit_result := typing_game.submit_answer("shi")
	_assert(submit_result["expected"] == expected_before_transition, "submit result should retain the answered prompt")
	_assert(typing_game.state.streak == 1, "correct submission should advance streak exactly once")
	_assert(typing_game.state.is_calculating_score, "correct submission should enter score calculation")
	_assert(typing_game.state.score == 0, "score should wait for calculation confirmation")
	typing_game.confirm_score()
	_assert(not typing_game.state.is_calculating_score, "score confirmation should leave calculation")
	_assert(typing_game.state.score == 100, "score should be applied after confirmation")
	_assert(main.ROUND_TIME == 30.0, "each set should last 30 seconds")
	_assert(main.TOTAL_SETS == 4, "the game should have four sets")
	main.selected_rewards = ["基礎スコア加算", "基礎スコア加算", "ノーミス時のスコア加算"]
	_assert(main._reward_stack_count("基礎スコア加算") == 2, "reward stack count should include duplicates")
	_assert(main._reward_history_text() == "基礎スコア加算×2, ノーミス時のスコア加算", "reward history should summarize duplicates")
	_assert(not main._can_select_reward("未定義報酬"), "undefined rewards should not be selectable")
	_assert(GameConfig.REWARD_DEFINITIONS[0].has("effect"), "rewards should be data-driven")
	_assert(GameConfig.REWARD_DEFINITIONS[0].has("description"), "rewards should expose descriptions")
	var reward_state := GameState.new()
	_assert(not reward_state.can_select_reward(GameConfig.BOSS_REWARD, 1, GameConfig.BOSS_SETS), "boss rewards require a boss set")
	_assert(reward_state.can_select_reward(GameConfig.BOSS_REWARD, 2, GameConfig.BOSS_SETS), "boss rewards should be available on boss sets")
	typing_game.state.selected_rewards = [GameConfig.SCORE_MULTIPLIER_REWARD]
	typing_game.current_prompt = {"kana": "し", "romaji": "shi"}
	typing_game.current_answers = ["shi"]
	var score_before := typing_game.state.score
	typing_game.submit_answer("shi")
	_assert(int(typing_game.state.pending_score["total"]) >= 125, "score multiplier should affect correct answers")
	typing_game.confirm_score()
	_assert(typing_game.state.score - score_before >= 125, "confirmed multiplied score should be applied")
	var state := GameState.new()
	_assert(state.stage_status == "playing", "new state should start in playing status")
	_assert(PromptDefinitions.for_set(1).size() > 0, "set prompt pool should not be empty")
	_assert(PromptDefinitions.for_set(1).all(func(prompt): return prompt["difficulty"] == 1), "set 1 should only expose easy prompts")
	_assert(PromptDefinitions.for_set(4).size() == 60, "final set should expose medium and hard prompts")
	_assert(PromptDefinitions.for_set(4).all(func(prompt): return prompt["difficulty"] >= 2), "final set should not expose easy prompts")
	_assert(GameConfig.REWARD_DEFINITIONS[0].has("description"), "rewards should expose descriptions")
	typing_game.state.target_score = 0
	typing_game.state.is_playing = true
	_assert(typing_game.clear_set(), "a zero-target set should clear")
	_assert(typing_game.state.stage_status == "cleared", "cleared set should expose stage status")
	_assert(not typing_game.all_sets_cleared, "an incomplete set sequence should not be globally cleared")
	var miss_game := TypingGame.new()
	miss_game.state.selected_rewards = [GameConfig.MISS_RISK_REWARD]
	miss_game.current_prompt = {"kana": "し", "romaji": "shi"}
	miss_game.current_answers = ["shi"]
	var miss_points := miss_game._miss_reward()
	_assert(miss_points > 0, "miss-risk reward should have points")
	miss_game.submit_answer("wrong")
	_assert(miss_game.state.score == miss_points, "miss-risk reward should apply to wrong answers")
	miss_game.register_miss()
	_assert(miss_game.state.score == miss_points, "miss-risk reward should apply only once per prompt")
	miss_game.submit_answer("")
	_assert(miss_game.state.score == miss_points, "miss-risk reward should not apply to empty submissions")
	_assert(miss_game.state.missed_count == 3, "every miss should still be counted")
	miss_game.submit_answer("shi")
	miss_game.confirm_score()
	var score_before_next_miss := miss_game.state.score
	miss_game.register_miss()
	_assert(miss_game.state.score == score_before_next_miss + miss_points, "miss-risk reward should be available again on the next prompt")
	var retry_game := TypingGame.new()
	retry_game.start()
	retry_game.submit_answer(retry_game.primary_answer())
	retry_game.confirm_score()
	retry_game.start_next_set()
	retry_game.submit_answer(retry_game.primary_answer())
	retry_game.confirm_score()
	retry_game.submit_answer("x")
	retry_game.retry_stage()
	_assert(retry_game.state.solved_count == 1, "retry should restore the solved count from the start of the set")
	_assert(retry_game.state.missed_count == 0, "retry should restore the missed count from the start of the set")
	for prompt in PromptDefinitions.PROMPTS:
		var kana := String(prompt["kana"])
		_assert(not retry_game.rules.reading_for_romaji(kana, String(prompt["romaji"])).is_empty(), "romaji should match kana: %s" % kana)
		_assert(PromptDefinitions.PROMPTS.filter(func(other): return other["kana"] == kana).size() == 1, "prompts should be unique: %s" % kana)
	_test_romaji_variants()
	_test_input_and_timer()
	_test_bonuses()
	_test_retry_statistics()
	_test_prompt_order()
	_test_reward_choices()
	_test_difficulty_and_rank()
	_test_records()
	typing_game.state.target_score = 500
	typing_game.state.is_playing = true
	typing_game.finish_set()
	typing_game.clear_set()
	_assert(typing_game.state.retry_available, "failed set should allow retry")
	typing_game.retry_stage()
	_assert(not typing_game.state.retry_available, "retry should be consumed when retrying")
	typing_game.state.target_score = 0
	typing_game.finish_set()
	typing_game.clear_set()
	_assert(not typing_game.all_sets_cleared, "successful retry before the final set should not globally clear")
	typing_game.set_results[2] = true
	typing_game.set_results[3] = true
	typing_game.state.current_set = GameConfig.TOTAL_SETS
	typing_game.state.is_playing = true
	typing_game.state.target_score = 0
	_assert(typing_game.resolve_timeout() == "clear", "final timeout should resolve the cumulative clear state")
	_assert(typing_game.state.game_result == "clear", "final clear should set the game result")
	typing_game.state.retry_available = true
	typing_game.start_next_set()
	_assert(not typing_game.state.retry_available, "starting the next set should clear retry availability")
	_assert(not main._can_select_reward(GameConfig.BOSS_REWARD), "boss rewards should be unavailable outside boss sets")
	main.free()
	if failures.is_empty():
		print("All tests passed.")
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		quit(1)

func _game_with_prompt(kana: String, romaji: String, rewards: Array[String] = []) -> TypingGame:
	var game := TypingGame.new()
	game.start()
	game.state.selected_rewards = rewards
	_set_prompt(game, kana, romaji)
	return game

func _set_prompt(game: TypingGame, kana: String, romaji: String) -> void:
	game.current_prompt = {"kana": kana, "romaji": romaji}
	game.current_answers = game.rules.accepted_answers_for_prompt(game.current_prompt)

func _test_romaji_variants() -> void:
	var rules := RomajiRules.new()
	var answers := rules.accepted_answers_for_prompt({"kana": "しっぱいはせいこうのもと", "romaji": "shippaiwaseikounomoto"})
	_assert(answers.has("sippaiwaseikounomoto"), "particle wa should combine with other input variants")
	_assert(answers.has("sippaihaseikounomoto"), "particle ha should stay accepted")
	_assert(not rules.accepted_answers_for_prompt({"kana": "はな", "romaji": "hana"}).has("wana"), "a normal ha should not be typed as wa")
	_assert(rules.accepted_answers_for_prompt({"kana": "らーめん", "romaji": "ra-men"}).has("ra-menn"), "long vowels should be typed with a hyphen")
	var after_double_n := rules.reference_answer("asagohannwo", {"romaji": "asagohanwotabetegakkouheiku"}, rules.accepted_answers_for_prompt({"kana": "あさごはんをたべてがっこうへいく", "romaji": "asagohanwotabetegakkouheiku"}))
	_assert(after_double_n == "asagohannwotabetegakkouheiku", "the guide should keep the common spelling after an input variant")
	_assert(rules.reading_for_romaji("いきをすう", "ikiosuwu").is_empty(), "a mismatched reading should be detected")

func _test_input_and_timer() -> void:
	var game := _game_with_prompt("ねこ", "neko")
	_assert(not game.tick(100.0) and game.state.remaining_time == 30.0, "timer should wait for the first key")
	_assert(game.input_character("N") == "progress", "uppercase keys should be accepted")
	_assert(game.input_character("x") == "miss" and game.current_input == "n", "a wrong key should not change the input")
	game.tick(1.0)
	_assert(game.state.remaining_time == 29.0, "timer should run after the first key")
	game.set_paused(true)
	game.tick(1.0)
	_assert(game.state.remaining_time == 29.0, "timer should stop while paused")
	_assert(game.input_character("e") == "ignored", "keys should be ignored while paused")
	game.set_paused(false)
	game.input_character("e")
	game.erase_character()
	_assert(game.current_input == "n" and game.state.typed_count == 1, "erasing should take back the typed key")
	game.input_character("e")
	game.input_character("k")
	_assert(game.input_character("o") == "complete", "the last key should complete the prompt")
	_assert(game.state.accuracy_percent() == 80, "accuracy should be based on keys")
	_assert(game.state.keys_per_minute() == 240, "typing speed should be based on play time")

func _total_for(game: TypingGame) -> int:
	game.submit_answer(game.primary_answer())
	return int(game.state.pending_score["total"])

func _test_bonuses() -> void:
	_assert(_total_for(_game_with_prompt("さくら", "sakura")) == 100, "short prompts should not get a length bonus")
	_assert(_total_for(_game_with_prompt("くじらくじ", "kujirakuji")) == 130, "long prompts should get a length bonus")
	_assert(_total_for(_game_with_prompt("くじらくじ", "kujirakuji", [GameConfig.LENGTH_REWARD])) == 150, "length reward should raise the length bonus")
	_assert(_total_for(_game_with_prompt("ねこ", "neko", [GameConfig.NO_MISS_BOOST_REWARD])) == 140, "no-miss boost should apply before any miss")
	var missed := _game_with_prompt("ねこ", "neko", [GameConfig.NO_MISS_BOOST_REWARD])
	missed.register_miss()
	_assert(_total_for(missed) == 100, "no-miss boost should stop after a miss")
	var spurt := _game_with_prompt("ねこ", "neko", [GameConfig.FINAL_SPURT_REWARD])
	spurt.state.remaining_time = GameConfig.FINAL_SPURT_TIME + 0.1
	_assert(_total_for(spurt) == 100, "final spurt should not apply before the last seconds")
	spurt.confirm_score()
	spurt.state.streak = 0
	_set_prompt(spurt, "ねこ", "neko")
	spurt.state.remaining_time = GameConfig.FINAL_SPURT_TIME
	_assert(_total_for(spurt) == 180, "final spurt should apply at the boundary")
	var guarded := _game_with_prompt("ねこ", "neko", [GameConfig.STREAK_GUARD_REWARD])
	guarded.state.streak = 3
	guarded.register_miss()
	_assert(guarded.state.streak == 3, "streak guard should keep the streak once")
	guarded.register_miss()
	_assert(guarded.state.streak == 0, "streak guard should be consumed")
	guarded.retry_stage()
	guarded.state.streak = 3
	guarded.register_miss()
	_assert(guarded.state.streak == 3, "streak guard should be restored for each stage attempt")
	var recovery := _game_with_prompt("ねこ", "neko", [GameConfig.TIME_RECOVERY_REWARD])
	for index in 40:
		recovery.submit_answer(recovery.primary_answer())
		recovery.confirm_score()
	_assert(is_equal_approx(recovery.state.remaining_time, 30.0 + GameConfig.TIME_RECOVERY_LIMIT), "recovered time should be limited per stage")
	var no_miss := _game_with_prompt("ねこ", "neko", [GameConfig.NO_MISS_REWARD])
	_total_for(no_miss)
	no_miss.confirm_score()
	no_miss.finish_set()
	_assert(no_miss.state.score == 400 and no_miss.state.last_no_miss_bonus == 300, "no-miss reward should be added at the end of the set")

func _test_retry_statistics() -> void:
	var game := _game_with_prompt("ねこ", "neko")
	for character in "neko":
		game.input_character(character)
	game.tick(1.0)
	game.submit_answer(game.current_input)
	game.confirm_score()
	game.start_next_set()
	var typed := game.state.typed_count
	var play_time := game.state.play_time
	game.input_character(game.primary_answer().left(1))
	game.tick(2.0)
	for index in 3:
		game.submit_answer(game.primary_answer())
		game.confirm_score()
	game.retry_stage()
	_assert(game.state.typed_count == typed and game.state.play_time == play_time and game.state.max_streak == 1, "retry should restore the statistics from the start of the set")
	_assert(game.state.retry_count == 1, "retry should be counted")
	game.start()
	_assert(game.state.retry_count == 0 and game.state.typed_count == 0, "restart should clear the statistics")

func _test_prompt_order() -> void:
	var game := TypingGame.new()
	game.start()
	var seen := {}
	var pool_size := PromptDefinitions.for_set(1).size()
	for index in pool_size:
		seen[game.current_prompt["kana"]] = true
		var previous := game.current_prompt
		game._next_prompt()
		_assert(game.current_prompt != previous, "the same prompt should not appear twice in a row")
	_assert(seen.size() == pool_size, "prompts should not repeat until all of them appear")

func _test_reward_choices() -> void:
	var game := TypingGame.new()
	game.start()
	game.state.selected_rewards = [GameConfig.SCORE_MULTIPLIER_REWARD, GameConfig.SCORE_MULTIPLIER_REWARD, GameConfig.SCORE_MULTIPLIER_REWARD]
	for index in 30:
		var names := game.roll_reward_choices().map(func(definition): return definition["name"])
		_assert(names.size() == 3 and names[0] != names[1] and names[1] != names[2] and names[0] != names[2], "three different rewards should be offered")
		_assert(not names.has(GameConfig.SCORE_MULTIPLIER_REWARD), "maxed rewards should not be offered")
		_assert(not names.has(GameConfig.BOSS_REWARD), "boss rewards should not be offered on normal stages")
	game.start_next_set()
	var boss_choices := game.roll_reward_choices()
	_assert(boss_choices.size() == 3 and boss_choices.all(func(definition): return definition["pool"] == "boss"), "boss stages should offer three boss rewards")

func _test_difficulty_and_rank() -> void:
	var game := TypingGame.new()
	game.difficulty_id = "normal"
	game.start()
	_assert(game.state.target_score == GameConfig.target_score(1, "easy") * 2, "difficulty should scale the target score")
	game.start_next_set()
	_assert(game.state.target_score == GameConfig.target_score(2, "normal"), "difficulty should apply to every stage")
	_assert(GameConfig.difficulty_definition("unknown")["id"] == "easy", "an unknown difficulty should fall back to easy")
	_assert(GameConfig.rank_for(0, "easy") == "C" and GameConfig.rank_for(1000000, "hard") == "S", "rank should follow the final score")

func _test_records() -> void:
	var path := "user://test_records.cfg"
	DirAccess.remove_absolute(path)
	var records := RecordStore.new(path)
	_assert(records.best_score("easy") == 0 and records.sound_enabled(), "missing records should use defaults")
	_assert(records.submit_score("easy", 500), "the first score should be a new record")
	_assert(not records.submit_score("easy", 500), "the same score should not be a new record")
	records.set_difficulty_id("hard")
	records.set_sound_enabled(false)
	var reloaded := RecordStore.new(path)
	_assert(reloaded.best_score("easy") == 500 and reloaded.best_score("hard") == 0, "best scores should be saved for each difficulty")
	_assert(reloaded.difficulty_id() == "hard" and not reloaded.sound_enabled(), "settings should be saved")
	DirAccess.remove_absolute(path)

func _on_timeout() -> void:
	if not timed_out:
		timed_out = true
		push_error("Test timed out.")
		quit(2)

func _assert(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
