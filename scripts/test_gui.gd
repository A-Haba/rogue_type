extends SceneTree

var failures: Array[String] = []

func _init() -> void:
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
	_assert(main.input_line_edit.text.is_empty(), "input should clear after automatic submission")
	main._unhandled_input(_key_event(KEY_ENTER))
	_assert(main.missed_count == 0, "Enter immediately after auto submission should not miss the next prompt")
	main._on_input_changed("x")
	_assert(main.input_line_edit.text.is_empty(), "invalid input after a new prompt should not restore the previous answer")
	main.start_game()
	main.selected_rewards.append("ノーミス時のスコア加算")
	main._finish_game()
	_assert(main.score == 0, "no-miss reward should not apply when no answer was attempted")
	_assert(main.reward_overlay.visible, "reward overlay should appear after a set")
	_assert(main.state_label.text == "通常ステージ", "intermediate set should remain playable state")
	main._select_reward(1)
	_assert(main.waiting_for_next_set, "reward selection should wait for input")
	_assert(not main.is_playing, "next set should not start before input")
	main._unhandled_input(_key_event(KEY_ENTER))
	_assert(main.is_playing and main.current_set == 2, "Enter should start the next set")
	main._finish_game()
	_assert(main.state_label.text == "失敗・再挑戦" or main.state_label.text == "クリア", "final result state should be visible")
	main._select_reward(1)
	_assert(main._reward_stack_count("制限時間＋5秒") == 2, "time reward should be selected twice")
	main._unhandled_input(_key_event(KEY_ENTER))
	_assert(main.is_playing and main.current_set == 3, "second reward selection should also start the next set")
	_assert(is_equal_approx(main.remaining_time, main.ROUND_TIME + 10.0), "same time reward should stack additively")
	main.queue_free()
	await process_frame
	if failures.is_empty():
		print("GUI smoke test passed.")
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		quit(1)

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

func _assert(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
