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
	_assert(GameConfig.REWARD_DEFINITIONS[0].has("effect"), "rewards should be data-driven")
	var reward_state := GameState.new()
	_assert(not reward_state.can_select_reward(GameConfig.BOSS_REWARD, 1, GameConfig.BOSS_SETS), "boss rewards require a boss set")
	_assert(reward_state.can_select_reward(GameConfig.BOSS_REWARD, 2, GameConfig.BOSS_SETS), "boss rewards should be available on boss sets")
	typing_game.state.selected_rewards = [GameConfig.SCORE_MULTIPLIER_REWARD]
	typing_game.current_prompt = {"kana": "し", "romaji": "shi"}
	typing_game.current_answers = ["shi"]
	var score_before := typing_game.state.score
	typing_game.submit_answer("shi")
	_assert(typing_game.state.score - score_before >= 125, "score multiplier should affect correct answers")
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
