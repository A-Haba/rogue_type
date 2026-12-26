extends SceneTree

var failures: Array[String] = []
var timed_out := false

func _init() -> void:
	create_timer(30.0).timeout.connect(_on_timeout)
	var main: Variant = preload("res://scenes/Main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	_assert(main.is_playing, "game should start in GUI mode")
	_assert(main.current_set == 1, "game should start at set 1")
	_assert(main.stage_label.text.contains("STAGE 1/4"), "stage progress should be visible")
	_assert(main.reward_effect_label.text == "報酬効果: なし", "reward effect should be visible")
	_assert(main.state_label.text == "通常ステージ", "normal stage state should be visible")
	main.current_prompt = {"kana": "し", "romaji": "shi"}
	main.current_answers = main._accepted_answers_for_prompt(main.current_prompt)
	main.solved_count = 0
	await _type_text(main, "shi")
	_assert(main.solved_count == 1, "correct input should be submitted automatically")
	_assert(main.effect_counts.get("correct", 0) == 1, "correct effect should play once")
	_assert(main.input_line_edit.text.is_empty(), "input should clear after automatic submission")
	_assert(main.score_calculation.visible, "correct input should show score calculation")
	_assert(main.typing_game.state.is_calculating_score, "correct input should pause for score confirmation")
	var paused_time: float = main.remaining_time
	main.typing_game.tick(1.0)
	_assert(is_equal_approx(main.remaining_time, paused_time), "timer should pause during score calculation")
	main.input_line_edit.text_submitted.emit(main.input_line_edit.text)
	_assert(not main.score_calculation.visible, "Enter should close score calculation")
	_assert(not main.typing_game.state.is_calculating_score, "Enter should confirm score calculation")
	_assert(main.missed_count == 0, "Enter immediately after auto submission should not miss the next prompt")
	main.selected_rewards.append(GameConfig.MISS_RISK_REWARD)
	var score_before_invalid_input: int = main.score
	main._on_input_changed("x")
	_assert(main.score == score_before_invalid_input + 25, "miss-risk reward should apply to invalid input")
	_assert(main.input_line_edit.text.is_empty(), "invalid input after a new prompt should not restore the previous answer")
	_assert(main.effect_counts.get("miss", 0) == 1, "miss effect should play once")
	main._reset_effect()
	main._play_effect("correct", "先行演出")
	main._play_effect("streak", "新しい演出")
	_assert(main.effect_label.text == "先行演出", "a queued effect should not replace the active effect")
	await create_timer(0.75).timeout
	_assert(main.effect_label.text == "新しい演出", "queued effects should play after the active effect")
	await create_timer(0.75).timeout
	_assert(main.effect_label.text.is_empty(), "queued effects should clear after playing")
	main.start_game()
	_assert(main.effect_label.text.is_empty(), "restarting should clear the effect text")
	_assert(main.effect_label.modulate == Color.WHITE, "restarting should reset effect opacity")
	_assert(main.effect_label.scale == Vector2.ONE, "restarting should reset effect scale")
	main.typing_game.state.target_score = 500
	main._finish_game()
	_assert(main.typing_game.state.retry_available, "failed set should expose retry state")
	_assert(main.restart_button.text == "このステージを再挑戦", "failed set should offer stage retry")
	_assert(main.effect_label.text == "STAGE FAILED", "failed set should show its effect")
	main._restart_or_retry()
	_assert(main.is_playing, "retry action should restart the current set")
	_assert(main.restart_button.text == "もう一度遊ぶ", "retry should restore the restart button label")
	_assert(main.effect_label.text.is_empty(), "retry should clear the previous effect")
	_assert(main.effect_label.modulate == Color.WHITE, "retry should reset effect opacity")
	_assert(main.effect_label.scale == Vector2.ONE, "retry should reset effect scale")
	await create_timer(0.75).timeout
	_assert(main.effect_label.text.is_empty(), "the previous effect tween should not clear a later effect after retry")
	main.typing_game.state.target_score = 0
	main.selected_rewards.append("ノーミス時のスコア加算")
	main._finish_game()
	_assert(main.score == 0, "no-miss reward should not apply when no answer was attempted")
	_assert(main.reward_overlay.visible, "reward overlay should appear after a set")
	main._unhandled_input(_key_event(KEY_ENTER))
	_assert(main.reward_overlay.visible and not main.is_playing, "Enter should not restart the game during reward selection")
	_assert(main.state_label.text == "通常ステージ", "intermediate set should remain playable state")
	_select_reward(main, "制限時間＋5秒")
	_assert(main.reward_effect_label.text.contains("制限時間＋5秒"), "reward effect should update after selection")
	_assert(main.waiting_for_next_set, "reward selection should wait for input")
	_assert(main.effect_counts.get("reward", 0) == 1, "reward effect should play once")
	_assert(not main.is_playing, "next set should not start before input")
	main._unhandled_input(_key_event(KEY_ENTER))
	_assert(main.is_playing and main.current_set == 2, "Enter should start the next set")
	main.typing_game.state.target_score = 100
	main._finish_game()
	_assert(main.effect_counts.get("boss_defeat", 0) == 0, "a failed boss set should not play the defeat effect")
	main._unhandled_input(_key_event(KEY_ENTER))
	_assert(main.is_playing and main.current_set == 2, "Enter should retry the failed set instead of restarting the game")
	_assert(main._reward_stack_count("制限時間＋5秒") == 1, "Enter retry should keep selected rewards")
	main.typing_game.state.target_score = 0
	main._finish_game()
	_assert(main.effect_counts.get("boss_defeat", 0) == 1, "a cleared boss set should play the defeat effect")
	_assert(main.state_label.text == "中ボス", "boss stage state should be visible")
	_select_reward(main, "中ボス報酬")
	_assert(main._reward_stack_count("中ボス報酬") == 1, "boss reward should be selectable on a boss set")
	main._unhandled_input(_key_event(KEY_ENTER))
	_assert(main.is_playing and main.current_set == 3, "boss reward selection should start the next set")
	main.typing_game.state.target_score = 0
	main._finish_game()
	_select_reward(main, "制限時間＋5秒")
	_assert(main.reward_effect_label.text.contains("制限時間＋5秒×2"), "stacked reward effect should update immediately")
	_assert(main._reward_stack_count("制限時間＋5秒") == 2, "time reward should be selected twice")
	main._unhandled_input(_key_event(KEY_ENTER))
	_assert(main.is_playing and main.current_set == 4, "second time reward selection should also start the next set")
	_assert(is_equal_approx(main.remaining_time, main.ROUND_TIME + 10.0), "same time reward should stack additively")
	main.typing_game.state.target_score = 100000
	main._finish_game()
	_assert(main.restart_button.text == "このステージを再挑戦", "failed final set should offer stage retry")
	_assert(main.state_label.text == "失敗・再挑戦", "failed final set should show the failed state")
	main._unhandled_input(_key_event(KEY_ENTER))
	_assert(main.is_playing and main.current_set == 4, "Enter should retry the failed final set")
	_assert(main.state_label.text == "中ボス", "retrying the final set should clear the failed state")
	main.typing_game.state.target_score = 0
	main._finish_game()
	_assert(main.state_label.text == "クリア", "all cleared sets should show the final clear state")
	_assert(main.effect_counts.get("game_clear", 0) == 1, "the game clear effect should play once")
	main.queue_free()
	await process_frame
	timed_out = true
	if failures.is_empty():
		print("GUI smoke test passed.")
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		quit(1)

func _on_timeout() -> void:
	if not timed_out:
		push_error("GUI smoke test timed out.")
		quit(2)

func _key_event(code: Key) -> InputEventKey:
	var event: InputEventKey = InputEventKey.new()
	event.keycode = code
	event.pressed = true
	return event

func _type_text(main: Variant, text: String) -> void:
	for character in text:
		var event := _key_event(KEY_NONE)
		event.unicode = character.unicode_at(0)
		main._unhandled_input(event)
		await process_frame

func _select_reward(main: Variant, reward_name: String) -> void:
	for index in main.reward_layer.available_rewards.size():
		if String(main.reward_layer.available_rewards[index].get("name", "")) == reward_name:
			main._select_reward(index)
			return
	_assert(false, "reward should be available: %s" % reward_name)

func _assert(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
