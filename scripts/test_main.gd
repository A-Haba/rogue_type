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
	_assert(PromptDefinitions.for_set(4).size() == 30, "final set should expose all prompt data")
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
	miss_game.submit_answer("wrong")
	_assert(miss_game.state.score == 25, "miss-risk reward should apply to wrong answers")
	miss_game.register_miss()
	_assert(miss_game.state.score == 50, "miss-risk reward should apply to input errors")
	miss_game.submit_answer("")
	_assert(miss_game.state.score == 50, "miss-risk reward should not apply to empty submissions")
	_assert(miss_game.state.missed_count == 3, "empty submissions should still count as misses")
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
		var romaji := String(prompt["romaji"])
		# お手本では、助詞「は」を wa、語末の「ん」を n と表記できる。
		var readings := retry_game.rules._romanize_variants(kana) + retry_game.rules._romanize_variants(kana.replace("は", "わ"))
		_assert(readings.has(romaji) or (kana.ends_with("ん") and readings.has(romaji + "n")), "romaji should match kana: %s" % kana)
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

func _on_timeout() -> void:
	if not timed_out:
		timed_out = true
		push_error("Test timed out.")
		quit(2)

func _assert(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
