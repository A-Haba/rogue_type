extends SceneTree

var failures: Array[String] = []

func _init() -> void:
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
	_assert(main.ROUND_TIME == 30.0, "each set should last 30 seconds")
	_assert(main.TOTAL_SETS == 4, "the game should have four sets")
	main.selected_rewards = ["基礎スコア加算", "基礎スコア加算", "ノーミス時のスコア加算"]
	_assert(main._reward_stack_count("基礎スコア加算") == 2, "reward stack count should include duplicates")
	_assert(main._reward_history_text() == "基礎スコア加算×2, ノーミス時のスコア加算", "reward history should summarize duplicates")
	_assert(not main._can_select_reward("未定義報酬"), "undefined rewards should not be selectable")
	var progression := TypingGame.new()
	progression.start()
	_assert(progression.state.target_score == 500, "first stage target should be data-driven")
	progression.state.remaining_time = 0.0
	_assert(progression.resolve_timeout() == "failed", "timeout below target should fail")
	progression.start()
	progression.state.score = progression.state.target_score
	progression.state.remaining_time = 0.0
	_assert(progression.resolve_timeout() == "clear", "timeout at target should clear")
	progression.start()
	progression.state.remaining_time = 0.0
	progression.resolve_timeout()
	progression.start_next_set()
	_assert(progression.is_boss_set(), "second stage should be a boss stage")
	_assert(progression.state.target_score == GameConfig.BOSS_TARGET_SCORE, "boss target should be separate")
	main.free()
	if failures.is_empty():
		print("All tests passed.")
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		quit(1)

func _assert(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
