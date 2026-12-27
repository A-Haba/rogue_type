extends Control

const ROUND_TIME := GameConfig.ROUND_TIME
const TOTAL_SETS := GameConfig.TOTAL_SETS
const COLOR_NORMAL := Color("#e5e9f1")
const COLOR_GOOD := Color("#34d399")
const COLOR_BAD := Color("#f87171")
const COLOR_GOLD := Color("#fbbf24")
const COLOR_TIME := Color("#60a5fa")
# 演出の表示位置。入力中は残り時間に重ならないよう、お題の枠の中へ下げる。
const EFFECT_TOP_OVERLAY := 24.0
const EFFECT_TOP_PLAYING := 132.0
const BACKGROUND_NORMAL := Color("#0f1527")
const BURST_COLORS := [Color("#fbbf24"), Color("#34d399"), Color("#60a5fa"), Color("#f472b6")]
# 演出の強さ1段階あたりの、紙吹雪の数、画面の揺れ、画面の明るさ。
const BURST_AMOUNT := 40
const SHAKE_STRENGTH := 5.0
const FLASH_ALPHA := 0.07
const KANA_FONT_SIZE := 60
const PROGRESS_FONT_SIZE := 40
const PROMPT_WIDTH := 1060.0
const BACKGROUND_BOSS := Color("#2a1220")

var typing_game := TypingGame.new()
# テストでは、プレイヤーの記録を書き換えないようシーンへ追加する前に差し替える。
var records: RecordStore
var effect_counts := {}
var effect_queue: Array[String] = []
var effect_tween: Tween
var flash_tween: Tween
var background_tween: Tween
var flash_screen_tween: Tween

@onready var background: ColorRect = $Background
@onready var sound: SoundPlayer = $Sound
@onready var content: Control = $Content
@onready var stage_label: Label = $Content/Root/GameHeader/StageLabel
@onready var time_label: Label = $Content/Root/GameHeader/TimeLabel
@onready var score_label: Label = $Content/Root/GameHeader/ScoreLabel
@onready var time_bar: ProgressBar = $Content/Root/TimeBar
@onready var prompt_panel: PanelContainer = $Content/Root/PromptPanel
@onready var prompt_body: Control = $Content/Root/PromptPanel/PromptBody
@onready var category_label: Label = $Content/Root/PromptPanel/PromptBody/CategoryLabel
@onready var meaning_label: Label = $Content/Root/PromptPanel/PromptBody/MeaningLabel
@onready var kana_label: Label = $Content/Root/PromptPanel/PromptBody/KanaLabel
@onready var progress_label: RichTextLabel = $Content/Root/PromptPanel/PromptBody/ProgressLabel
@onready var feedback_label: Label = $Content/Root/PromptPanel/PromptBody/FeedbackLabel
@onready var target_label: Label = $Content/Root/TargetRow/TargetLabel
@onready var target_bar: ProgressBar = $Content/Root/TargetRow/TargetBar
@onready var streak_label: Label = $Content/Root/TargetRow/StreakLabel
@onready var genre_label: Label = $Content/Root/GenreLabel
@onready var reward_effect_label: Label = $Content/Root/FooterRow/RewardEffectLabel
@onready var score_calculation: ScorePanel = $ScoreCalculation
@onready var dialog: DialogPanel = $Dialog
@onready var title_screen: TitleScreen = $TitleScreen
@onready var reward_layer: RewardLayer = $RewardLayer
@onready var screen_flash: ColorRect = $EffectLayer/Flash
@onready var burst: CPUParticles2D = $EffectLayer/Burst
@onready var effect_label: Label = $EffectLayer/EffectLabel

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
var current_prompt: Dictionary:
	get: return typing_game.current_prompt
	set(value): typing_game.current_prompt = value
var current_answers: Array[String]:
	get: return typing_game.current_answers
	set(value): typing_game.current_answers = value
var reward_overlay: Control:
	get: return reward_layer.overlay

func _ready() -> void:
	if records == null:
		records = RecordStore.new()
	typing_game.difficulty_id = records.difficulty_id()
	sound.enabled = records.sound_enabled()
	title_screen.start_requested.connect(start_game)
	title_screen.difficulty_changed.connect(_change_difficulty)
	title_screen.sound_toggled.connect(_toggle_sound)
	dialog.primary_requested.connect(_on_dialog_primary)
	dialog.secondary_requested.connect(_show_title)
	dialog.extra_requested.connect(_reselect_reward)
	reward_layer.reward_selected.connect(_select_reward)
	reward_layer.route_selected.connect(_select_route)
	score_calculation.continue_requested.connect(_confirm_score)
	score_calculation.row_revealed.connect(_on_score_row_revealed)
	score_calculation.total_revealed.connect(_on_score_total_revealed)
	burst.color_initial_ramp = _burst_ramp()
	_show_title()

func _process(delta: float) -> void:
	if not is_playing:
		return
	var previous_time := remaining_time
	var timed_out := typing_game.tick(delta)
	if remaining_time < previous_time and remaining_time <= GameConfig.LOW_TIME_WARNING and ceili(remaining_time) < ceili(previous_time) and not timed_out:
		sound.play("warning")
	if timed_out:
		_finish_game()
	_update_hud()

func _show_title() -> void:
	is_playing = false
	waiting_for_next_set = false
	_close_overlays()
	_reset_effect()
	background.color = BACKGROUND_NORMAL
	_refresh_title()

func _refresh_title() -> void:
	title_screen.show_title(typing_game.difficulty_id, records.best_score(typing_game.difficulty_id), sound.enabled)

func _change_difficulty(difficulty_id: String) -> void:
	typing_game.difficulty_id = difficulty_id
	records.set_difficulty_id(difficulty_id)
	sound.play("key")
	_refresh_title()

func _toggle_sound() -> void:
	sound.enabled = not sound.enabled
	records.set_sound_enabled(sound.enabled)
	sound.play("confirm")
	_refresh_title()

func start_game() -> void:
	typing_game.start()
	effect_counts.clear()
	_begin_stage_view()

func _begin_stage_view() -> void:
	title_screen.visible = false
	_close_overlays()
	_reset_effect()
	sound.play("confirm")
	if background_tween and background_tween.is_valid():
		background_tween.kill()
	background_tween = create_tween()
	background_tween.tween_property(background, "color", BACKGROUND_BOSS if typing_game.is_boss_set() else BACKGROUND_NORMAL, 0.4)
	time_bar.max_value = remaining_time
	_update_prompt_view()
	_set_feedback("打ち始めるとタイマーが動きます。", COLOR_NORMAL)
	_update_hud()

func _close_overlays() -> void:
	score_calculation.close()
	dialog.visible = false
	reward_layer.close()
	prompt_body.visible = true

func _reset_effect() -> void:
	if effect_tween and effect_tween.is_valid():
		effect_tween.kill()
	effect_queue.clear()
	effect_tween = null
	effect_label.text = ""
	effect_label.modulate = Color.WHITE
	effect_label.scale = Vector2.ONE
	# 残った紙吹雪が次のお題に重ならないよう、すぐに隠す。
	burst.emitting = false
	burst.visible = false
	if flash_screen_tween and flash_screen_tween.is_valid():
		flash_screen_tween.kill()
	screen_flash.color.a = 0.0

func _update_prompt_view() -> void:
	kana_label.text = String(current_prompt.get("kana", ""))
	# 長いお題も1行に収まるよう、文字数に応じて小さくする。ローマ字の幅はおよそ文字の大きさの0.62倍。
	kana_label.add_theme_font_size_override("font_size", mini(KANA_FONT_SIZE, int(PROMPT_WIDTH / maxi(kana_label.text.length(), 1))))
	var longest_guide := typing_game.primary_answer().length() + 6
	progress_label.add_theme_font_size_override("normal_font_size", mini(PROGRESS_FONT_SIZE, int(PROMPT_WIDTH / (longest_guide * 0.62))))
	meaning_label.text = String(current_prompt.get("meaning", ""))
	category_label.text = "%s　%s" % [current_prompt.get("category", "ことば"), "★".repeat(int(current_prompt.get("difficulty", 1)))]
	_set_feedback("", COLOR_NORMAL)
	_update_progress()

func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo or event.ctrl_pressed or event.alt_pressed or event.meta_pressed:
		return
	get_viewport().set_input_as_handled()
	var keycode: Key = event.keycode
	if title_screen.visible:
		title_screen.handle_key(keycode)
	elif dialog.visible:
		if keycode == KEY_ESCAPE and typing_game.state.is_paused:
			_set_paused(false)
		else:
			dialog.handle_key(keycode)
	elif reward_overlay.visible:
		reward_layer.handle_key(keycode)
	elif typing_game.state.is_calculating_score:
		if keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			_confirm_score()
	elif is_playing:
		if keycode == KEY_ESCAPE:
			_set_paused(true)
		elif keycode == KEY_BACKSPACE:
			typing_game.erase_character()
			_update_progress()
		else:
			_type_character(_character_from(event))

# 日本語入力がオンでも打てるよう、文字が英字でないときは押されたキーから英字を求める。
func _character_from(event: InputEventKey) -> String:
	var character := char(event.unicode).to_lower() if event.unicode > 0 else ""
	if character.length() == 1 and ((character >= "a" and character <= "z") or character in ["'", "-"]):
		return character
	if event.keycode >= KEY_A and event.keycode <= KEY_Z:
		return char(event.keycode).to_lower()
	return "-" if event.keycode == KEY_MINUS and event.unicode > 127 else ""

func _type_character(character: String) -> void:
	if character.is_empty():
		return
	match typing_game.input_character(character):
		"miss":
			_set_feedback("ミス！ 次のキーは「%s」です。" % _next_key(), COLOR_BAD)
			_play_effect("miss", "MISS")
			sound.play("miss")
			_flash_prompt()
		"progress":
			_set_feedback("", COLOR_NORMAL)
			sound.play("key")
		"complete":
			_submit_current_answer()
	_update_progress()
	_update_hud()

func _submit_current_answer() -> void:
	var result := typing_game.submit_answer(typing_game.current_input)
	if not result["correct"]:
		return
	sound.play("correct")
	_play_effect("correct", "正解！")
	if streak >= 2:
		_play_effect("streak", "%d連続正解！" % streak)
	score_calculation.show_breakdown(result["score"])

# 倍率が重なるほど音を高くして、掛け合わせの手応えを出す。
func _on_score_row_revealed(factor_index: int) -> void:
	if factor_index < 0:
		sound.play("row")
	else:
		sound.play("factor", pow(2.0, mini(factor_index, 12) * 2.0 / 12.0))

func _on_score_total_revealed(breakdown: Dictionary) -> void:
	var tier := GameConfig.score_tier(int(breakdown["total"]))
	var chain := int(breakdown["chain"])
	if tier.is_empty() and chain < GameConfig.CHAIN_MINIMUM:
		return
	_reset_effect()
	var level := int(tier.get("level", 0))
	if level > 0:
		_play_effect("high_score", String(tier["name"]))
		sound.play("big_score", 1.0 + 0.12 * (level - 1))
	if chain >= GameConfig.CHAIN_MINIMUM:
		_play_effect("chain", "%d連鎖 ×%.1f！" % [chain, float(breakdown["multiplier"])])
	# 連鎖だけで高得点に届かないときも、最低1段階の強さで演出する。
	var strength := maxi(level, 1)
	_celebrate(strength)
	score_calculation.shake(SHAKE_STRENGTH * strength)

func _celebrate(level: int) -> void:
	burst.position = Vector2(size.x / 2.0, size.y * 0.55)
	burst.amount = BURST_AMOUNT * level
	burst.visible = true
	burst.restart()
	if flash_screen_tween and flash_screen_tween.is_valid():
		flash_screen_tween.kill()
	screen_flash.color.a = FLASH_ALPHA * level
	flash_screen_tween = create_tween()
	flash_screen_tween.tween_property(screen_flash, "color:a", 0.0, 0.4)

func _burst_ramp() -> Gradient:
	var ramp := Gradient.new()
	ramp.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	ramp.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75])
	ramp.colors = PackedColorArray(BURST_COLORS)
	return ramp

func _confirm_score() -> void:
	if not typing_game.state.is_calculating_score:
		return
	typing_game.confirm_score()
	_reset_effect()
	score_calculation.close()
	sound.play("confirm")
	_update_prompt_view()
	_update_hud()

func _set_paused(paused: bool) -> void:
	typing_game.set_paused(paused)
	# 一時停止中にお題を読んで時間を稼げないよう、お題を隠す。
	prompt_body.visible = not typing_game.state.is_paused
	dialog.visible = false
	if typing_game.state.is_paused:
		dialog.show_dialog("一時停止", COLOR_NORMAL, "タイトルへ戻ると、このゲームの得点は失われます。", [], "再開")

func _finish_game() -> void:
	if not is_playing:
		return
	typing_game.resolve_timeout()
	score_calculation.close()
	if not typing_game.state.last_set_cleared:
		_play_effect("stage_failed", "STAGE FAILED")
		sound.play("stage_failed")
		_show_failure()
	elif current_set < TOTAL_SETS:
		_play_stage_clear_effects()
		sound.play("stage_clear")
		reward_layer.show_selection(_clear_summary(), selected_rewards, typing_game.roll_reward_choices())
	else:
		_play_stage_clear_effects()
		if game_result == "clear":
			_play_effect("game_clear", "CONGRATULATIONS!")
		sound.play("game_clear")
		_show_result()
	_update_hud()

func _play_stage_clear_effects() -> void:
	_play_effect("stage_clear", "STAGE CLEAR!")
	if typing_game.is_boss_set():
		_play_effect("boss_defeat", "%s撃破！" % GameConfig.stage_type_name(current_set))
	_celebrate(4 if current_set == TOTAL_SETS else 1)

func _clear_summary() -> String:
	var text := "STAGE %d クリア　%d / %d点" % [current_set, typing_game.set_score(), target_score]
	if typing_game.state.last_no_miss_bonus > 0:
		text += "（ノーミス +%d）" % typing_game.state.last_no_miss_bonus
	return text

func _show_failure() -> void:
	dialog.show_dialog("STAGE FAILED", COLOR_BAD, "報酬はそのままで、このステージの最初からやり直せます。", [
		["獲得スコア", "%d点" % typing_game.set_score()],
		["目標スコア", "%d点" % target_score],
		["あと", "%d点" % (target_score - typing_game.set_score())],
	], "このステージを再挑戦", _reselect_text())

func _reselect_text() -> String:
	if not typing_game.can_reselect_reward():
		return ""
	return "直前の報酬とルートを選び直す" if typing_game.has_route_choice(current_set - 1) else "直前の報酬を選び直す"

func _show_result() -> void:
	var state := typing_game.state
	var is_new_record := records.submit_score(typing_game.difficulty_id, score)
	var best_text := "ベストスコア更新！" if is_new_record else "ベストスコア %d点" % records.best_score(typing_game.difficulty_id)
	dialog.show_dialog("全ステージクリア！", COLOR_GOLD, "難易度「%s」　%s" % [GameConfig.difficulty_definition(typing_game.difficulty_id)["name"], best_text], [
		["ランク", GameConfig.rank_for(score, typing_game.difficulty_id)],
		["最終スコア", "%d点" % score],
		["正解したお題", "%d問" % solved_count],
		["正確さ", "%d%%（ミス %d）" % [state.accuracy_percent(), missed_count]],
		["入力速度", "%d キー/分" % state.keys_per_minute()],
		["最大連続正解", "%d" % state.max_streak],
		["再挑戦", "%d回" % state.retry_count],
	], "もう一度遊ぶ")

func _on_dialog_primary() -> void:
	if typing_game.state.is_paused:
		_set_paused(false)
	elif waiting_for_next_set:
		_start_next_set()
	else:
		_restart_or_retry()

func _reselect_reward() -> void:
	if not typing_game.begin_reward_reselection():
		return
	dialog.visible = false
	reward_layer.show_selection("STAGE %d の報酬を選び直す" % (current_set - 1), selected_rewards, typing_game.roll_reward_choices())
	_update_hud()

func _restart_or_retry() -> void:
	if typing_game.state.retry_available:
		typing_game.retry_stage()
		_begin_stage_view()
	else:
		start_game()

func _select_reward(index: int) -> void:
	if is_playing or waiting_for_next_set:
		return
	var reward_name := reward_layer.reward_name(index)
	if not typing_game.add_reward(reward_name):
		return
	_play_effect("reward", "報酬獲得！")
	sound.play("reward")
	if typing_game.state.is_choosing_route:
		reward_layer.show_routes("ルートを選択　集めるジャンルは？", selected_rewards, typing_game.roll_route_choices())
	else:
		_show_next_stage("「%s」を獲得しました。" % typing_game.state.last_reward)
	_update_hud()

func _select_route(index: int) -> void:
	var genre := reward_layer.route_genre(index)
	if not typing_game.add_route(genre):
		return
	sound.play("confirm")
	_show_next_stage("「%s」と、ジャンル「%s」を獲得しました。" % [typing_game.state.last_reward, genre])
	_update_hud()

func _show_next_stage(message: String) -> void:
	reward_layer.close()
	var is_reselecting := typing_game.state.is_reselecting_reward
	var next_set := current_set if is_reselecting else current_set + 1
	var is_boss := GameConfig.BOSS_SETS.has(next_set)
	var fixed_genre := GameConfig.stage_genre(next_set)
	dialog.show_dialog("%s STAGE %d%s" % ["RETRY" if is_reselecting else "NEXT", next_set, "　" + GameConfig.stage_type_name(next_set) if is_boss else ""], COLOR_BAD if is_boss else COLOR_GOOD, message, [
		["目標スコア", "%d点" % GameConfig.target_score(next_set, typing_game.difficulty_id)],
		["制限時間", "%.0f秒" % typing_game.stage_time(next_set)],
		["出題ジャンル", "所持ジャンル %d種類" % typing_game.state.genre_count() if fixed_genre.is_empty() else "%s（このステージだけ）" % fixed_genre],
	], "このステージを再挑戦" if is_reselecting else "次のステージへ")

func _start_next_set() -> void:
	if not waiting_for_next_set:
		return
	typing_game.start_next_set()
	_begin_stage_view()

func _update_hud() -> void:
	var is_boss := typing_game.is_boss_set()
	stage_label.text = "STAGE %d/%d　%s" % [current_set, TOTAL_SETS, GameConfig.stage_type_name(current_set)]
	stage_label.modulate = COLOR_BAD if is_boss else COLOR_NORMAL
	time_label.text = "%.1f" % remaining_time
	var is_low_time := remaining_time <= GameConfig.LOW_TIME_WARNING
	time_label.modulate = COLOR_BAD if is_low_time else COLOR_NORMAL
	time_bar.max_value = maxf(time_bar.max_value, remaining_time)
	time_bar.value = remaining_time
	time_bar.self_modulate = COLOR_BAD if is_low_time else COLOR_TIME
	score_label.text = "SCORE %d" % score
	var set_score := typing_game.set_score()
	var is_reached := set_score >= target_score
	target_label.text = "%s %d / %d" % ["目標達成！" if is_reached else "目標", set_score, target_score]
	target_label.modulate = COLOR_GOLD if is_reached else COLOR_NORMAL
	target_bar.max_value = maxi(target_score, 1)
	target_bar.value = set_score
	target_bar.self_modulate = COLOR_GOLD if is_reached else COLOR_GOOD
	streak_label.text = "連続正解 %d　正確さ %d%%" % [streak, typing_game.state.accuracy_percent()]
	var fixed_genre := GameConfig.stage_genre(current_set)
	var genres_text := GameState.reward_history_text(typing_game.state.genres)
	genre_label.text = "所持ジャンル: %s" % genres_text if fixed_genre.is_empty() else "出題ジャンル: %s（このステージだけ）　所持: %s" % [fixed_genre, genres_text]
	reward_effect_label.text = "報酬効果: %s" % _reward_history_text()

func _update_progress() -> void:
	var typed := typing_game.current_input
	var reference := typing_game.reference_answer()
	progress_label.text = "[center][color=#34d399]%s[/color][color=#fbbf24][u]%s[/u][/color][color=#93a4c3]%s[/color][/center]" % [typed, reference.substr(typed.length(), 1), reference.substr(typed.length() + 1)]

func _next_key() -> String:
	return typing_game.reference_answer().substr(typing_game.current_input.length(), 1)

func _set_feedback(text: String, color: Color) -> void:
	feedback_label.text = text
	feedback_label.modulate = color

func _flash_prompt() -> void:
	if flash_tween and flash_tween.is_valid():
		flash_tween.kill()
	# 位置はコンテナが管理するため、色だけを一瞬変えて知らせる。
	prompt_panel.self_modulate = COLOR_BAD
	flash_tween = create_tween()
	flash_tween.tween_property(prompt_panel, "self_modulate", Color.WHITE, 0.25)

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

func _play_effect(effect_name: String, text: String) -> void:
	effect_counts[effect_name] = int(effect_counts.get(effect_name, 0)) + 1
	# 連続したミスなどで同じ演出が溜まり、表示が遅れ続けるのを防ぐ。
	if not effect_queue.has(text):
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
	effect_label.position.y = EFFECT_TOP_PLAYING if is_playing and not typing_game.state.is_calculating_score else EFFECT_TOP_OVERLAY
	effect_label.pivot_offset = effect_label.size / 2.0
	effect_tween = create_tween()
	effect_tween.set_parallel(true)
	effect_tween.tween_property(effect_label, "modulate:a", 0.0, 0.7).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	effect_tween.tween_property(effect_label, "scale", Vector2(1.15, 1.15), 0.18)
	effect_tween.chain().tween_callback(_finish_effect)

func _finish_effect() -> void:
	effect_label.text = ""
	effect_label.modulate = Color.WHITE
	effect_label.scale = Vector2.ONE
	effect_tween = null
	_show_next_effect()
