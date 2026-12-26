extends Control

const ROUND_TIME := GameConfig.ROUND_TIME
const TOTAL_SETS := GameConfig.TOTAL_SETS

var typing_game := TypingGame.new()
var suppress_text_change := false
var suppressed_text := ""
var last_valid_input := ""
var ignore_empty_submit := false
var effect_counts := {}
var effect_queue: Array[String] = []
var effect_tween: Tween
var score_tween: Tween

@onready var time_label: Label = $Content/Root/HUDPanel/PanelMargin/PanelBody/StatusRow/TimeLabel
@onready var score_label: Label = $Content/Root/HUDPanel/PanelMargin/PanelBody/StatusRow/ScoreLabel
@onready var streak_label: Label = $Content/Root/HUDPanel/PanelMargin/PanelBody/StatusRow/StreakLabel
@onready var category_label: Label = $Content/Root/HUDPanel/PanelMargin/PanelBody/CategoryLabel
@onready var kana_label: Label = $Content/Root/HUDPanel/PanelMargin/PanelBody/KanaLabel
@onready var meaning_label: Label = $Content/Root/HUDPanel/PanelMargin/PanelBody/MeaningLabel
@onready var romaji_hint_label: Label = $Content/Root/HUDPanel/PanelMargin/PanelBody/RomajiHintLabel
@onready var progress_label: RichTextLabel = $Content/Root/HUDPanel/PanelMargin/PanelBody/ProgressLabel
@onready var input_line_edit: LineEdit = $Content/Root/HUDPanel/PanelMargin/PanelBody/InputRow/InputLineEdit
@onready var feedback_label: Label = $Content/Root/HUDPanel/PanelMargin/PanelBody/FeedbackLabel
@onready var effect_label: Label = $Content/Root/HUDPanel/PanelMargin/PanelBody/EffectLabel
@onready var submit_button: Button = $Content/Root/HUDPanel/PanelMargin/PanelBody/InputRow/SubmitButton
@onready var restart_button: Button = $Content/Root/RestartButton
@onready var reward_layer: RewardLayer = $RewardLayer
@onready var stage_label: Label = $Content/Root/GameHeader/StageLabel
@onready var state_label: Label = $Content/Root/GameHeader/StateLabel
@onready var reward_effect_label: Label = $Content/Root/GameHeader/RewardEffectLabel
@onready var score_calculation: PanelContainer = $ScoreCalculation
@onready var score_rows: VBoxContainer = $ScoreCalculation/Card/Body/Rows
@onready var score_total_label: Label = $ScoreCalculation/Card/Body/TotalLabel
@onready var score_continue_button: Button = $ScoreCalculation/Card/Body/ContinueButton

var remaining_time: float:
	get: return typing_game.state.remaining_time
	set(value): typing_game.state.remaining_time = value
var score: int:
	get: return typing_game.state.score
	set(value): typing_game.state.score = value
var streak: int:
	get: return typing_game.state.streak
	set(value): typing_game.state.streak = value
var solved_count: int:
	get: return typing_game.state.solved_count
	set(value): typing_game.state.solved_count = value
var missed_count: int:
	get: return typing_game.state.missed_count
	set(value): typing_game.state.missed_count = value
var set_missed_count: int:
	get: return typing_game.state.set_missed_count
	set(value): typing_game.state.set_missed_count = value
var submitted_count: int:
	get: return typing_game.state.submitted_count
	set(value): typing_game.state.submitted_count = value
var set_submitted_count: int:
	get: return typing_game.state.set_submitted_count
	set(value): typing_game.state.set_submitted_count = value
var current_set: int:
	get: return typing_game.state.current_set
	set(value): typing_game.state.current_set = value
var selected_rewards: Array[String]:
	get: return typing_game.state.selected_rewards
	set(value): typing_game.state.selected_rewards = value
var is_playing: bool:
	get: return typing_game.state.is_playing
	set(value): typing_game.state.is_playing = value
var waiting_for_next_set: bool:
	get: return typing_game.state.waiting_for_next_set
	set(value): typing_game.state.waiting_for_next_set = value
var target_score: int:
	get: return typing_game.state.target_score
var game_result: String:
	get: return typing_game.state.game_result
	set(value): typing_game.state.game_result = value
var current_index: int:
	get: return typing_game.current_index
	set(value): typing_game.current_index = value
var current_prompt: Dictionary:
	get: return typing_game.current_prompt
	set(value): typing_game.current_prompt = value
var current_answers: Array[String]:
	get: return typing_game.current_answers
	set(value): typing_game.current_answers = value
var reward_overlay: Control:
	get: return reward_layer.overlay

func _ready() -> void:
	submit_button.focus_mode = Control.FOCUS_NONE
	restart_button.focus_mode = Control.FOCUS_ALL
	input_line_edit.text_changed.connect(_on_input_changed)
	input_line_edit.text_submitted.connect(_on_input_submitted)
	submit_button.pressed.connect(_submit_current_answer)
	restart_button.pressed.connect(_restart_or_retry)
	reward_layer.reward_selected.connect(_select_reward)
	score_continue_button.pressed.connect(_confirm_score)
	start_game()

func _process(delta: float) -> void:
	if not is_playing:
		return
	_ensure_input_focus()
	if typing_game.tick(delta):
		_finish_game()
	_update_hud()

func start_game() -> void:
	typing_game.start()
	if score_tween and score_tween.is_valid():
		score_tween.kill()
	score_calculation.visible = false
	_reset_effect()
	effect_counts.clear()
	reward_layer.overlay.visible = false
	_update_restart_button()
	input_line_edit.editable = true
	submit_button.disabled = false
	feedback_label.text = "ローマ字で入力してください。"
	last_valid_input = ""
	ignore_empty_submit = false
	input_line_edit.clear()
	_update_prompt_view()
	_update_hud()
	input_line_edit.grab_focus()

func _reset_effect() -> void:
	if effect_tween and effect_tween.is_valid():
		effect_tween.kill()
	effect_queue.clear()
	effect_tween = null
	effect_label.text = ""
	effect_label.modulate = Color.WHITE
	effect_label.scale = Vector2.ONE

func _update_prompt_view() -> void:
	if current_prompt.is_empty():
		kana_label.text = "お題がありません"
		meaning_label.text = "意味: -"
		romaji_hint_label.text = "お手本: -"
		progress_label.text = ""
		return
	kana_label.text = current_prompt["kana"]
	meaning_label.text = "意味: %s" % current_prompt["meaning"]
	romaji_hint_label.text = "お手本: %s" % current_prompt["romaji"]
	var category := String(current_prompt.get("category", "ことば"))
	var difficulty := int(current_prompt.get("difficulty", 2))
	category_label.text = "カテゴリ: %s  種類: %s  文節数: %d  難易度: %d  / 目標: %d" % [category, current_prompt.get("prompt_type", "単語"), int(current_prompt.get("expected_clauses", 1)), difficulty, target_score]
	_update_progress("")

func _on_input_changed(new_text: String) -> void:
	if typing_game.state.is_calculating_score:
		return
	if suppress_text_change:
		suppress_text_change = false
		if new_text == suppressed_text:
			return
	if not is_playing:
		return
	var normalized := new_text.to_lower()
	if not normalized.is_empty():
		ignore_empty_submit = false
	if normalized != new_text:
		_set_input_text(normalized)
		return
	_handle_input_change(normalized)

func _handle_input_change(normalized: String) -> void:
	if not _is_valid_prefix(normalized):
		typing_game.register_miss()
		_set_input_text(last_valid_input, true)
		_update_progress(last_valid_input)
		feedback_label.text = "ミス！ このお題ではその入力は受け付けません。"
		_play_feedback(false)
		_play_effect("miss", "MISS")
		_update_hud()
		return
	last_valid_input = normalized
	_update_progress(normalized)
	if _is_correct_answer(normalized):
		_submit_current_answer()

func _on_input_submitted(_new_text: String) -> void:
	if typing_game.state.is_calculating_score:
		_confirm_score()
	else:
		_submit_current_answer()
	_ensure_input_focus()

func _unhandled_input(event: InputEvent) -> void:
	if typing_game.state.is_calculating_score and event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER or event.keycode == KEY_SPACE:
			_confirm_score()
			get_viewport().set_input_as_handled()
		return
	if waiting_for_next_set and event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER or event.keycode == KEY_SPACE:
			_start_next_set()
			get_viewport().set_input_as_handled()
		return
	if not event is InputEventKey:
		return
	var key_event: InputEventKey = event
	if not key_event.pressed or key_event.echo or key_event.ctrl_pressed or key_event.alt_pressed or key_event.meta_pressed:
		return
	if not is_playing:
		if reward_overlay.visible:
			return
		if key_event.keycode == KEY_ENTER or key_event.keycode == KEY_KP_ENTER:
			_restart_or_retry()
			get_viewport().set_input_as_handled()
		return
	if key_event.keycode == KEY_ENTER or key_event.keycode == KEY_KP_ENTER:
		if get_viewport().gui_get_focus_owner() == input_line_edit:
			return
		_submit_current_answer()
		get_viewport().set_input_as_handled()
		return
	if key_event.keycode == KEY_BACKSPACE:
		if get_viewport().gui_get_focus_owner() == input_line_edit:
			return
		_apply_manual_input(input_line_edit.text.substr(0, max(input_line_edit.text.length() - 1, 0)))
		get_viewport().set_input_as_handled()
		return
	if key_event.unicode <= 0:
		return
	var input_character := char(key_event.unicode).to_lower()
	if input_character.length() != 1 or not ((input_character >= "a" and input_character <= "z") or input_character == "'" or input_character == "-"):
		return
	_apply_manual_input(input_line_edit.text + input_character)
	get_viewport().set_input_as_handled()

func _submit_current_answer() -> void:
	if not is_playing or typing_game.state.is_calculating_score or current_prompt.is_empty():
		return
	var expected := typing_game.primary_answer()
	var result := typing_game.submit_answer(input_line_edit.text)
	if result["empty"]:
		if ignore_empty_submit:
			ignore_empty_submit = false
			return
		feedback_label.text = "ミス！ 正解は %s です。" % expected
		_play_feedback(false)
		_play_effect("miss", "MISS")
	elif result["correct"]:
		feedback_label.text = "正解！ 得点を確認してください。"
		_play_feedback(true)
		_play_effect("correct", "正解！")
		if streak >= 2:
			_play_effect("streak", "%d連続正解！" % streak)
		last_valid_input = ""
		ignore_empty_submit = true
		_set_input_text("", true)
		_show_score_calculation(result["score"])
	else:
		feedback_label.text = "ミス！ 正解は %s です。" % expected
		_play_feedback(false)
		_play_effect("miss", "MISS")
	_update_progress(input_line_edit.text if not result["correct"] else "")
	_update_hud()
	_ensure_input_focus()

func _finish_game() -> void:
	if not is_playing:
		return
	typing_game.resolve_timeout()
	score_calculation.visible = false
	_play_effect("stage_clear" if typing_game.state.last_set_cleared else "stage_failed", "STAGE CLEAR!" if typing_game.state.last_set_cleared else "STAGE FAILED")
	if typing_game.is_boss_set() and typing_game.state.last_set_cleared:
		_play_effect("boss_defeat", "中ボス撃破！")
	input_line_edit.editable = false
	input_line_edit.release_focus()
	submit_button.disabled = true
	_update_restart_button()
	if not typing_game.state.last_set_cleared and current_set < TOTAL_SETS:
		feedback_label.text = "目標未達成…「このステージを再挑戦」でやり直せます。"
	elif current_set < TOTAL_SETS:
		reward_layer.show_selection(current_set, selected_rewards, Callable(self, "_can_select_reward"))
		feedback_label.text = "報酬を選択してください。"
	else:
		game_result = "clear" if typing_game.all_sets_cleared else "failed"
		if game_result == "clear":
			_play_effect("game_clear", "全ステージクリア！")
		feedback_label.text = ("クリア！" if typing_game.all_sets_cleared else "目標未達成…「このステージを再挑戦」でやり直せます。") + " 最終スコア %d、正答 %d、ミス %d。" % [score, solved_count, missed_count]
	_update_hud()

func _restart_or_retry() -> void:
	if typing_game.state.retry_available:
		score_calculation.visible = false
		_reset_effect()
		typing_game.retry_stage()
		_update_restart_button()
		input_line_edit.editable = true
		submit_button.disabled = false
		last_valid_input = ""
		ignore_empty_submit = false
		input_line_edit.clear()
		_update_prompt_view()
		_update_hud()
		input_line_edit.grab_focus()
	else:
		start_game()

func _update_restart_button() -> void:
	restart_button.text = "このステージを再挑戦" if typing_game.state.retry_available else "もう一度遊ぶ"

func _select_reward(index: int) -> void:
	if is_playing or waiting_for_next_set:
		return
	var reward_name := reward_layer.reward_name(index)
	if not typing_game.add_reward(reward_name):
		feedback_label.text = "%sはこれ以上選べません。" % reward_name
		return
	reward_layer.confirm_selection(reward_name)
	feedback_label.text = "%sを獲得！ Enter / Spaceで次のセットを開始します。" % reward_name
	_play_effect("reward", "報酬獲得！")
	_update_hud()

func _start_next_set() -> void:
	if not waiting_for_next_set:
		return
	typing_game.start_next_set()
	input_line_edit.editable = true
	submit_button.disabled = false
	last_valid_input = ""
	input_line_edit.clear()
	_update_prompt_view()
	_update_hud()
	input_line_edit.grab_focus()

func _show_score_calculation(breakdown: Dictionary) -> void:
	if score_tween and score_tween.is_valid():
		score_tween.kill()
	input_line_edit.editable = false
	submit_button.disabled = true
	for child in score_rows.get_children():
		child.queue_free()
	for row in breakdown.get("rows", []):
		var line := Label.new()
		line.text = "%s　%s = %+d" % [row["label"], row["formula"], int(row["points"])]
		line.modulate.a = 0.0
		score_rows.add_child(line)
	score_total_label.text = "このお題の得点　%+d" % int(breakdown.get("total", 0))
	score_total_label.modulate.a = 0.0
	score_calculation.visible = true
	score_tween = create_tween()
	score_tween.set_parallel(false)
	for line in score_rows.get_children():
		score_tween.tween_interval(0.18)
		score_tween.tween_property(line, "modulate:a", 1.0, 0.2)
	score_tween.tween_interval(0.18)
	score_tween.tween_property(score_total_label, "modulate:a", 1.0, 0.25)

func _confirm_score() -> void:
	if not typing_game.state.is_calculating_score:
		return
	typing_game.confirm_score()
	if score_tween and score_tween.is_valid():
		score_tween.kill()
	score_calculation.visible = false
	score_total_label.modulate.a = 1.0
	input_line_edit.editable = true
	submit_button.disabled = false
	_update_prompt_view()
	_update_hud()
	input_line_edit.grab_focus()

func _update_hud() -> void:
	var stage_type := "中ボス" if typing_game.is_boss_set() else "通常ステージ"
	if game_result == "clear":
		stage_type = "クリア"
	elif game_result == "failed":
		stage_type = "失敗・再挑戦"
	stage_label.text = "STAGE %d/%d  目標 %d" % [current_set, TOTAL_SETS, target_score]
	state_label.text = stage_type
	reward_effect_label.text = "報酬効果: %s" % _reward_effect_text()
	time_label.text = "残り時間  %.1f 秒" % remaining_time
	score_label.text = "スコア: %d  正答: %d  ミス: %d" % [score, solved_count, missed_count]
	streak_label.text = "連続正解: %d  正確さ: %d%%" % [streak, _accuracy_percent()]
	var category := String(current_prompt.get("category", "ことば"))
	var difficulty := int(current_prompt.get("difficulty", 2))
	category_label.text = "カテゴリ: %s  種類: %s  文節数: %d  難易度: %d  / 目標: %d  セット獲得: %d  状態: %s" % [category, current_prompt.get("prompt_type", "単語"), int(current_prompt.get("expected_clauses", 1)), difficulty, target_score, typing_game.set_score(), _stage_status_text()]

func _reward_effect_text() -> String:
	if selected_rewards.is_empty():
		return "なし"
	return _reward_history_text()

func _update_progress(current_text: String) -> void:
	var expected := typing_game.primary_answer()
	var reference := typing_game.rules.reference_answer(current_text, current_prompt, current_answers)
	if reference.is_empty():
		reference = expected
	var safe_expected := _bbcode_escape(reference)
	var safe_current := _bbcode_escape(current_text)
	if current_text.is_empty():
		progress_label.text = "[color=#93c5fd]%s[/color]" % safe_expected
		return
	if _is_valid_prefix(current_text):
		var remaining := reference.substr(current_text.length())
		progress_label.text = "[color=#34d399]%s[/color][color=#e5e7eb]%s[/color]" % [safe_current, _bbcode_escape(remaining)]
		feedback_label.text = "その調子です。"
		return
	progress_label.text = "[color=#f87171]%s[/color] [color=#9ca3af]/ %s[/color]" % [safe_current, safe_expected]
	feedback_label.text = "入力が違います。"

func _accuracy_percent() -> int:
	var attempts := solved_count + missed_count
	if attempts == 0:
		return 100
	return int(round((float(solved_count) / float(attempts)) * 100.0))

func _bbcode_escape(value: String) -> String:
	return value.replace("[", "\\[").replace("]", "\\]")

func _stage_status_text() -> String:
	match typing_game.state.stage_status:
		"cleared": return "突破"
		"failed": return "未達"
		_: return "挑戦中"

func _play_feedback(correct: bool) -> void:
	var color := Color("#34d399") if correct else Color("#f87171")
	feedback_label.modulate = color
	var tween := create_tween()
	tween.tween_property(feedback_label, "modulate", Color.WHITE, 0.35)

func _is_correct_answer(answer: String) -> bool:
	return typing_game.is_correct_answer(answer)

func _is_valid_prefix(text: String) -> bool:
	return typing_game.is_valid_prefix(text)

func _accepted_answers_for_prompt(prompt: Dictionary) -> Array[String]:
	return typing_game.rules.accepted_answers_for_prompt(prompt)

func _reward_stack_count(reward_name: String) -> int:
	return typing_game.state.reward_stack_count(reward_name)

func _can_select_reward(reward_name: String, set_number: int = 1, boss_sets: Array = GameConfig.BOSS_SETS) -> bool:
	return typing_game.state.can_select_reward(reward_name, set_number, boss_sets)

func _reward_history_text() -> String:
	return GameState.reward_history_text(selected_rewards)

func _set_input_text(value: String, suppress_change: bool = false) -> void:
	suppress_text_change = false
	if suppress_change and input_line_edit.text != value:
		suppress_text_change = true
		suppressed_text = value
	input_line_edit.text = value
	input_line_edit.caret_column = value.length()
	_ensure_input_focus()

func _ensure_input_focus() -> void:
	if not is_playing or not is_instance_valid(input_line_edit):
		return
	if get_viewport().gui_get_focus_owner() != input_line_edit:
		input_line_edit.grab_focus.call_deferred()

func _apply_manual_input(value: String) -> void:
	_set_input_text(value, true)
	_handle_input_change(value.to_lower())

func _play_effect(effect_name: String, text: String) -> void:
	effect_counts[effect_name] = int(effect_counts.get(effect_name, 0)) + 1
	effect_queue.append(text)
	if effect_tween and effect_tween.is_valid():
		return
	_show_next_effect()

func _show_next_effect() -> void:
	if effect_queue.is_empty():
		effect_tween = null
		return
	effect_label.text = effect_queue.pop_front()
	effect_label.modulate = Color.WHITE
	effect_label.scale = Vector2.ONE
	effect_tween = create_tween()
	effect_tween.set_parallel(true)
	effect_tween.tween_property(effect_label, "modulate:a", 0.0, 0.7)
	effect_tween.tween_property(effect_label, "scale", Vector2(1.15, 1.15), 0.18)
	effect_tween.chain().tween_callback(_finish_effect)

func _finish_effect() -> void:
	effect_label.text = ""
	effect_label.modulate = Color.WHITE
	effect_label.scale = Vector2.ONE
	effect_tween = null
	_show_next_effect()
