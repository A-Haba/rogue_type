extends SceneTree

const RECORD_PATH := "user://test_gui_records.cfg"
const SCREENSHOT_PATH := "/tmp/rogue_type_gui.png"
const ROUTE_SCREENSHOT_PATH := "/tmp/rogue_type_route.png"

var failures: Array[String] = []
var timed_out := false

func _init() -> void:
	create_timer(30.0).timeout.connect(_on_timeout)
	DirAccess.remove_absolute(RECORD_PATH)
	var main: Variant = preload("res://scenes/Main.tscn").instantiate()
	main.records = RecordStore.new(RECORD_PATH)
	root.add_child(main)
	await process_frame
	await process_frame
	_assert(main.title_screen.visible and not main.is_playing, "game should open on the title screen")
	_press(main, KEY_RIGHT)
	_assert(main.typing_game.difficulty_id == "normal", "arrow keys should change the difficulty")
	_press(main, KEY_LEFT)
	_press(main, KEY_M)
	_assert(not main.sound.enabled and main.title_screen.sound_button.text.contains("オフ"), "M should turn the sound off")
	_press(main, KEY_M)
	_press(main, KEY_ENTER)
	_assert(main.is_playing and not main.title_screen.visible, "Enter should start the game")
	_assert(main.current_set == 1, "game should start at set 1")
	_assert(main.stage_label.text.contains("STAGE 1/8"), "stage progress should be visible")
	_assert(main.reward_effect_label.text == "報酬効果: なし", "reward effect should be visible")
	_assert(main.stage_label.text.contains("通常ステージ"), "normal stage state should be visible")
	await process_frame
	await process_frame
	_assert(Rect2(Vector2.ZERO, main.size).encloses(main.content.get_node("Root").get_global_rect()), "the game screen should fit in the window")
	_assert(is_equal_approx(main.remaining_time, main.ROUND_TIME), "timer should wait for the first key")
	_set_prompt(main, "し", "shi")
	main.solved_count = 0
	await _type_text(main, "shi")
	_assert(main.solved_count == 1, "correct input should be submitted automatically")
	_assert(main.effect_counts.get("correct", 0) == 1, "correct effect should play once")
	_assert(main.score_calculation.visible, "correct input should show score calculation")
	_assert(main.typing_game.state.is_calculating_score, "correct input should pause for score confirmation")
	var paused_time: float = main.remaining_time
	main.typing_game.tick(1.0)
	_assert(is_equal_approx(main.remaining_time, paused_time), "timer should pause during score calculation")
	await _type_text(main, "a")
	_assert(main.missed_count == 0, "keys during score calculation should be ignored")
	_press(main, KEY_ENTER)
	_assert(not main.score_calculation.visible, "Enter should close score calculation")
	_assert(not main.typing_game.state.is_calculating_score, "Enter should confirm score calculation")
	_assert(main.typing_game.current_input.is_empty(), "input should clear for the next prompt")
	_press(main, KEY_ENTER)
	_assert(main.missed_count == 0, "Enter while typing should not be a miss")
	_set_prompt(main, "ねこ", "neko")
	var kana_event := _key_event(KEY_N)
	kana_event.unicode = "み".unicode_at(0)
	main._unhandled_input(kana_event)
	_assert(main.typing_game.current_input == "n", "physical letters should work when the input method sends kana")
	_press(main, KEY_BACKSPACE)
	_assert(main.typing_game.current_input.is_empty(), "Backspace should erase a character")
	_press(main, KEY_ESCAPE)
	_assert(main.dialog.visible and not main.prompt_body.visible, "Escape should pause and hide the prompt")
	paused_time = main.remaining_time
	await create_timer(0.1).timeout
	_assert(is_equal_approx(main.remaining_time, paused_time), "timer should stop while paused")
	_press(main, KEY_ESCAPE)
	_assert(not main.dialog.visible and main.prompt_body.visible and main.is_playing, "Escape should resume the game")
	main.selected_rewards.append(GameConfig.MISS_RISK_REWARD)
	var score_before_invalid_input: int = main.score
	await _type_text(main, "xx")
	_assert(main.score == score_before_invalid_input + main.typing_game._miss_reward(), "miss-risk reward should apply once to invalid input")
	_assert(main.typing_game.current_input.is_empty(), "invalid input should not be kept")
	_assert(main.missed_count == 2 and main.effect_counts.get("miss", 0) == 2, "every invalid key should count as a miss")
	main._reset_effect()
	main._play_effect("correct", "先行演出")
	main._play_effect("streak", "新しい演出")
	_assert(main.effect_label.text == "先行演出", "a queued effect should not replace the active effect")
	await _wait_effect_change(main, "先行演出")
	_assert(main.effect_label.text == "新しい演出", "queued effects should play after the active effect")
	await _wait_effect_change(main, "新しい演出")
	_assert(main.effect_label.text.is_empty(), "queued effects should clear after playing")
	main.start_game()
	_assert_effect_reset(main, "restarting")
	main.typing_game.state.target_score = 500
	main._finish_game()
	_assert(main.typing_game.state.retry_available, "failed set should expose retry state")
	_assert(main.dialog.visible and main.dialog.primary_button.text.contains("このステージを再挑戦"), "failed set should offer stage retry")
	_assert(main.effect_label.text == "STAGE FAILED", "failed set should show its effect")
	_press(main, KEY_ENTER)
	_assert(main.is_playing and not main.dialog.visible, "retry action should restart the current set")
	_assert_effect_reset(main, "retry")
	await create_timer(0.75).timeout
	_assert(main.effect_label.text.is_empty(), "the previous effect tween should not clear a later effect after retry")
	main.typing_game.state.target_score = 0
	main.selected_rewards.append(GameConfig.NO_MISS_REWARD)
	main._finish_game()
	_assert(main.score == 0, "no-miss reward should not apply when no answer was attempted")
	_assert(main.reward_overlay.visible, "reward overlay should appear after a set")
	_assert(main.reward_layer.history.get_child_count() == 2 and main.reward_layer.history.get_child(1).tooltip_text.contains("+30%"), "owned rewards should explain themselves")
	await _assert_tooltip(main, main.reward_layer.history.get_child(1), "owned rewards should show a tooltip on hover")
	_assert(main.reward_layer.available_rewards.size() == 3, "three rewards should be offered")
	await process_frame
	await process_frame
	for button in main.reward_layer.buttons:
		_assert(Rect2(Vector2.ZERO, main.size).encloses(button.get_global_rect()), "reward choices should fit in the window")
	main._unhandled_input(_key_event(KEY_ENTER))
	_assert(main.reward_overlay.visible and not main.is_playing, "Enter should not restart the game during reward selection")
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(SCREENSHOT_PATH)
	_offer_reward(main, GameConfig.TIME_REWARD)
	_press(main, KEY_1)
	_assert(main.reward_effect_label.text.contains("制限時間＋5秒"), "reward effect should update after selection")
	_assert(main.reward_overlay.visible and not main.waiting_for_next_set, "reward selection should lead to the route selection")
	await process_frame
	await process_frame
	for button in main.reward_layer.buttons:
		_assert(Rect2(Vector2.ZERO, main.size).encloses(button.get_global_rect()), "route choices should fit in the window")
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ROUTE_SCREENSHOT_PATH)
	var route_genre: String = main.reward_layer.route_genre(1)
	await _test_long_route_example(main)
	_press(main, KEY_2)
	_assert(main.typing_game.state.genres.size() == 4 and main.typing_game.state.genres.back() == route_genre, "a number key should select the route")
	_assert(main.genre_label.text.contains(route_genre), "owned genres should be visible")
	_assert(main.waiting_for_next_set and main.dialog.visible, "reward selection should wait for input")
	_assert(main.effect_counts.get("reward", 0) == 1, "reward effect should play once")
	_assert(not main.is_playing, "next set should not start before input")
	_press(main, KEY_ENTER)
	_assert(main.is_playing and main.current_set == 2, "Enter should start the next set")
	_assert(main.stage_label.text.contains("通常ステージ"), "stage 2 should be a normal stage")
	main.typing_game.state.target_score = 100
	main._finish_game()
	_press(main, KEY_R)
	_assert(main.reward_overlay.visible and main._reward_stack_count(GameConfig.TIME_REWARD) == 0, "R should reselect the last reward")
	_offer_reward(main, GameConfig.TIME_REWARD)
	_press(main, KEY_1)
	_assert(main.typing_game.state.genres.size() == 3, "R should also reselect the last route")
	_press(main, KEY_1)
	_assert(main.dialog.title_label.text.contains("RETRY STAGE 2"), "reselecting should lead back to the same stage")
	_press(main, KEY_ENTER)
	_assert(main.is_playing and main.current_set == 2, "reselecting should retry the same stage")
	main.typing_game.state.target_score = 100
	main._finish_game()
	_press(main, KEY_ENTER)
	_assert(main.is_playing and main.current_set == 2, "Enter should retry the failed set instead of restarting the game")
	_assert(main._reward_stack_count(GameConfig.TIME_REWARD) == 1, "Enter retry should keep selected rewards")
	main.typing_game.state.target_score = 0
	main._finish_game()
	_assert(main.effect_counts.get("boss_defeat", 0) == 0, "a normal set should not play the defeat effect")
	_offer_reward(main, GameConfig.COMBO_REWARD)
	main.reward_layer.buttons[0].pressed.emit()
	main.reward_layer.buttons[0].pressed.emit()
	_press(main, KEY_SPACE)
	_assert(main.is_playing and main.current_set == 3, "clicking a reward and a route should lead to the next set")
	main.typing_game.state.target_score = 0
	main._finish_game()
	_offer_reward(main, GameConfig.TIME_REWARD)
	_press(main, KEY_1)
	_assert(main.reward_effect_label.text.contains("制限時間＋5秒×2"), "stacked reward effect should update immediately")
	_press(main, KEY_1)
	_press(main, KEY_ENTER)
	_assert(main.is_playing and main.current_set == 4, "second time reward selection should also start the next set")
	_assert(is_equal_approx(main.remaining_time, GameConfig.stage_definition(4)["time"] + 10.0), "same time reward should stack additively")
	_assert(main.current_prompt["category"] == "はやくちことば" and main.genre_label.text.contains("交互に出題"), "stage 4 should start with its own genre")
	await _test_low_score_chain_effects(main)
	await _test_high_score_effects(main)
	_assert(main.stage_label.text.contains("中ボス"), "boss stage state should be visible")
	# 直前の検証で得た大きな得点とノーミスの加算を合わせても届かない目標にする。
	main.typing_game.state.target_score = main.typing_game.set_score() * 10
	main._finish_game()
	_assert(main.effect_counts.get("boss_defeat", 0) == 0, "a failed boss set should not play the defeat effect")
	_press(main, KEY_ENTER)
	main.typing_game.state.target_score = 0
	main._finish_game()
	_assert(main.effect_counts.get("boss_defeat", 0) == 1, "a cleared boss set should play the defeat effect")
	_offer_reward(main, GameConfig.BOSS_REWARD)
	_press(main, KEY_1)
	_press(main, KEY_1)
	_assert(main._reward_stack_count(GameConfig.BOSS_REWARD) == 1, "boss reward should be selectable on a boss set")
	_press(main, KEY_ENTER)
	_assert(main.is_playing and main.current_set == 5, "boss reward selection should start the next set")
	while main.current_set < main.TOTAL_SETS:
		main.typing_game.state.target_score = 0
		main._finish_game()
		_press(main, KEY_1)
		_press(main, KEY_1)
		_press(main, KEY_ENTER)
	_assert(main.current_prompt["category"] == "めいさくぶんがく", "the final boss should start with its own genre")
	_assert(main.is_playing and main.stage_label.text.contains("ラスボス"), "the last stage should be the final boss")
	main.typing_game.state.target_score = 100000
	main._finish_game()
	_assert(main.dialog.primary_button.text.contains("このステージを再挑戦"), "failed final set should offer stage retry")
	_assert(main.game_result == "failed", "failed final set should show the failed state")
	_press(main, KEY_ENTER)
	_assert(main.is_playing and main.current_set == main.TOTAL_SETS, "Enter should retry the failed final set")
	_assert(main.game_result.is_empty(), "retrying the final set should clear the failed state")
	main.typing_game.state.set_start_score = 0
	main.score = 1234
	main.typing_game.state.target_score = 0
	main._finish_game()
	_assert(main.game_result == "clear" and main.dialog.title_label.text.contains("全ステージクリア"), "all cleared sets should show the final result")
	_assert(main.effect_counts.get("game_clear", 0) == 1, "the game clear effect should play once")
	_assert(RecordStore.new(RECORD_PATH).best_score("easy") == 1234, "the best score should be saved on clear")
	_press(main, KEY_T)
	_assert(main.title_screen.visible and main.title_screen.best_label.text.contains("1234"), "the title should show the saved best score")
	_press(main, KEY_ENTER)
	_assert(main.is_playing and main.current_set == 1 and main.score == 0 and main.selected_rewards.is_empty(), "a new game should start from the title")
	main.queue_free()
	await process_frame
	DirAccess.remove_absolute(RECORD_PATH)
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

# 描画が遅い環境でも結果が変わらないよう、固定時間ではなく表示の切り替わりを待つ。
func _wait_effect_change(main: Variant, current_text: String) -> void:
	var deadline := Time.get_ticks_msec() + 5000
	while main.effect_label.text == current_text and Time.get_ticks_msec() < deadline:
		await process_frame

# 一番長いお題が例に出ても、カードからはみ出して隣の候補に重ならないことを確かめる。
func _test_long_route_example(main: Variant) -> void:
	var original_routes: Array = main.reward_layer.available_routes
	var longest := ""
	for prompt in PromptDefinitions.PROMPTS:
		if GameConfig.GENRES.has(prompt["category"]) and String(prompt["kana"]).length() > longest.length():
			longest = prompt["kana"]
	var routes := original_routes.map(func(route): return route.merged({"example": longest}, true))
	main.reward_layer.show_routes("", main.selected_rewards, routes)
	await process_frame
	await process_frame
	for button in main.reward_layer.buttons:
		_assert(button.get_global_rect().encloses(button.get_node("Margin/Body").get_global_rect()), "the longest route example should fit in its card")
	main.reward_layer.show_routes("", main.selected_rewards, original_routes)

func _test_low_score_chain_effects(main: Variant) -> void:
	var original_rewards: Array[String] = main.selected_rewards.duplicate()
	var rewards: Array[String] = [GameConfig.SCORE_MULTIPLIER_REWARD, GameConfig.PERFECT_REWARD]
	main.selected_rewards = rewards
	_set_prompt(main, "ねこ", "neko")
	main.typing_game.current_input = "neko"
	main._submit_current_answer()
	_assert(GameConfig.score_tier(main.typing_game.state.pending_score["total"]).is_empty(), "this chain should stay below the high score tiers")
	var center: Control = main.score_calculation.center
	var deadline := Time.get_ticks_msec() + 5000
	while center.position == Vector2.ZERO and Time.get_ticks_msec() < deadline:
		await process_frame
	_assert(center.position != Vector2.ZERO, "a chain should shake the panel even with a low score")
	_press(main, KEY_ENTER)
	await process_frame
	await process_frame
	_assert(center.position == Vector2.ZERO, "confirming the score should stop the shake")
	main.effect_counts.erase("chain")
	main.selected_rewards = original_rewards

func _test_high_score_effects(main: Variant) -> void:
	var rewards: Array[String] = []
	for definition in GameConfig.REWARD_DEFINITIONS:
		if definition["effect"] != "time":
			rewards.append(definition["name"])
	var original_rewards: Array[String] = main.selected_rewards.duplicate()
	main.selected_rewards = rewards
	main.typing_game.roll_chance = func() -> float: return 0.0
	main.solved_count = main.typing_game.state.set_solved_count + 4
	main.streak = 20
	main.remaining_time = 5.0
	main.current_prompt = {"kana": "じっしゃかいのことわざ", "romaji": "jisshakainokotowaza", "category": "ことわざ"}
	main.current_answers = main._accepted_answers_for_prompt(main.current_prompt)
	main.typing_game.current_input = "jisshakainokotowaza"
	main._submit_current_answer()
	_assert(main.effect_counts.get("high_score", 0) == 0, "the high score effect should wait for the breakdown")
	var deadline := Time.get_ticks_msec() + 5000
	while main.effect_counts.get("high_score", 0) == 0 and Time.get_ticks_msec() < deadline:
		await process_frame
	_assert(main.effect_counts.get("high_score", 0) == 1 and main.effect_counts.get("chain", 0) == 1, "a high score with multipliers should play its effects")
	await _assert_tooltip(main, main.score_calculation.factor_rows.get_child(0), "score rows should show a tooltip on hover")
	_assert(main.burst.emitting, "a high score should play the burst")
	_assert(Rect2(Vector2.ZERO, main.size).encloses(main.score_calculation.card.get_global_rect()), "the longest breakdown should fit in the window")
	_press(main, KEY_ENTER)
	_assert(main.effect_label.text.is_empty() and not main.burst.visible and main.screen_flash.color.a == 0.0, "confirming the score should stop its effects")
	main.selected_rewards = original_rewards

# 実際にマウスを重ね、手前の部品に遮られずに説明が出ることを確かめる。
func _assert_tooltip(main: Variant, control: Control, message: String) -> void:
	await process_frame
	await process_frame
	for offset in [Vector2.ZERO, Vector2.ONE]:
		var motion := InputEventMouseMotion.new()
		motion.position = root.get_final_transform() * (control.get_global_rect().get_center() + offset)
		motion.global_position = motion.position
		root.push_input(motion)
		await process_frame
	var hovered: Control = main.get_viewport().gui_get_hovered_control()
	_assert(hovered == control, message)
	var deadline := Time.get_ticks_msec() + 5000
	while not _is_tooltip_visible(control.tooltip_text) and Time.get_ticks_msec() < deadline:
		await process_frame
	_assert(not control.tooltip_text.is_empty() and _is_tooltip_visible(control.tooltip_text), message)

func _is_tooltip_visible(text: String) -> bool:
	for popup in root.find_children("*", "PopupPanel", true, false):
		if popup.visible and popup.find_children("*", "Label", true, false).any(func(label): return label.text == text):
			return true
	return false

func _press(main: Variant, code: Key) -> void:
	main._unhandled_input(_key_event(code))

func _set_prompt(main: Variant, kana: String, romaji: String) -> void:
	main.current_prompt = {"kana": kana, "romaji": romaji}
	main.current_answers = main._accepted_answers_for_prompt(main.current_prompt)

# 候補は無作為に選ばれるため、確認したい報酬だけを提示し直す。
func _offer_reward(main: Variant, reward_name: String) -> void:
	var choices := GameConfig.REWARD_DEFINITIONS.filter(func(definition): return definition["name"] == reward_name)
	main.reward_layer.show_selection("", main.selected_rewards, choices)

func _assert_effect_reset(main: Variant, action: String) -> void:
	_assert(main.effect_label.text.is_empty(), "%s should clear the effect text" % action)
	_assert(main.effect_label.modulate == Color.WHITE, "%s should reset effect opacity" % action)
	_assert(main.effect_label.scale == Vector2.ONE, "%s should reset effect scale" % action)

func _assert(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
