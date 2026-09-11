extends Control

const ROUND_TIME := 60.0
const PROMPTS := [
	{"kana": "ねこ", "romaji": "neko", "meaning": "猫"},
	{"kana": "いぬ", "romaji": "inu", "meaning": "犬"},
	{"kana": "さくら", "romaji": "sakura", "meaning": "桜"},
	{"kana": "すし", "romaji": "sushi", "meaning": "寿司"},
	{"kana": "でんしゃ", "romaji": "densha", "meaning": "電車"},
	{"kana": "おちゃ", "romaji": "ocha", "meaning": "お茶"},
	{"kana": "ひこうき", "romaji": "hikouki", "meaning": "飛行機"},
	{"kana": "きっぷ", "romaji": "kippu", "meaning": "切符"},
	{"kana": "がっこう", "romaji": "gakkou", "meaning": "学校"},
	{"kana": "きんぎょ", "romaji": "kingyo", "meaning": "金魚"},
	{"kana": "しんかんせん", "romaji": "shinkansen", "meaning": "新幹線"},
	{"kana": "とうきょう", "romaji": "toukyou", "meaning": "東京"}
]

@onready var time_label: Label = $Content/Root/HUDPanel/PanelMargin/PanelBody/StatusRow/TimeLabel
@onready var score_label: Label = $Content/Root/HUDPanel/PanelMargin/PanelBody/StatusRow/ScoreLabel
@onready var streak_label: Label = $Content/Root/HUDPanel/PanelMargin/PanelBody/StatusRow/StreakLabel
@onready var kana_label: Label = $Content/Root/HUDPanel/PanelMargin/PanelBody/KanaLabel
@onready var meaning_label: Label = $Content/Root/HUDPanel/PanelMargin/PanelBody/MeaningLabel
@onready var romaji_hint_label: Label = $Content/Root/HUDPanel/PanelMargin/PanelBody/RomajiHintLabel
@onready var progress_label: RichTextLabel = $Content/Root/HUDPanel/PanelMargin/PanelBody/ProgressLabel
@onready var input_line_edit: LineEdit = $Content/Root/HUDPanel/PanelMargin/PanelBody/InputRow/InputLineEdit
@onready var feedback_label: Label = $Content/Root/HUDPanel/PanelMargin/PanelBody/FeedbackLabel
@onready var submit_button: Button = $Content/Root/HUDPanel/PanelMargin/PanelBody/InputRow/SubmitButton
@onready var restart_button: Button = $Content/Root/RestartButton

var remaining_time := ROUND_TIME
var score := 0
var streak := 0
var solved_count := 0
var missed_count := 0
var current_index := -1
var current_prompt: Dictionary = {}
var is_playing := false

func _ready() -> void:
	randomize()
	input_line_edit.text_changed.connect(_on_input_changed)
	input_line_edit.text_submitted.connect(_on_input_submitted)
	submit_button.pressed.connect(_submit_current_answer)
	restart_button.pressed.connect(start_game)
	start_game()

func _process(delta: float) -> void:
	if not is_playing:
		return

	remaining_time = max(remaining_time - delta, 0.0)
	_update_hud()

	if remaining_time <= 0.0:
		_finish_game()

func start_game() -> void:
	remaining_time = ROUND_TIME
	score = 0
	streak = 0
	solved_count = 0
	missed_count = 0
	current_index = -1
	is_playing = true
	input_line_edit.editable = true
	submit_button.disabled = false
	feedback_label.text = "ローマ字で入力してください。"
	input_line_edit.clear()
	_next_prompt()
	_update_hud()
	input_line_edit.grab_focus()

func _next_prompt() -> void:
	if PROMPTS.is_empty():
		current_prompt = {}
		kana_label.text = "お題がありません"
		meaning_label.text = "意味: -"
		romaji_hint_label.text = "お手本: -"
		progress_label.text = ""
		return

	var new_index := randi() % PROMPTS.size()
	if PROMPTS.size() > 1:
		while new_index == current_index:
			new_index = randi() % PROMPTS.size()

	current_index = new_index
	current_prompt = PROMPTS[current_index]
	kana_label.text = current_prompt["kana"]
	meaning_label.text = "意味: %s" % current_prompt["meaning"]
	romaji_hint_label.text = "お手本: %s" % current_prompt["romaji"]
	_update_progress("")

func _on_input_changed(new_text: String) -> void:
	if not is_playing:
		return

	var normalized := new_text.to_lower()
	if normalized != new_text:
		input_line_edit.text = normalized
		input_line_edit.caret_column = normalized.length()
		return

	_update_progress(normalized)
	if normalized == current_prompt.get("romaji", ""):
		_submit_current_answer()

func _on_input_submitted(_new_text: String) -> void:
	_submit_current_answer()

func _submit_current_answer() -> void:
	if not is_playing or current_prompt.is_empty():
		return

	var answer := input_line_edit.text.strip_edges().to_lower()
	var expected := String(current_prompt["romaji"])

	if answer == expected:
		solved_count += 1
		score += 100 + (streak * 10)
		streak += 1
		feedback_label.text = "正解！ 次のお題へ。"
		input_line_edit.clear()
		_next_prompt()
	else:
		missed_count += 1
		streak = 0
		feedback_label.text = "ミス！ 正解は %s です。修正して再挑戦できます。" % expected
		_update_progress(answer)

	_update_hud()
	input_line_edit.grab_focus()

func _finish_game() -> void:
	if not is_playing:
		return

	is_playing = false
	remaining_time = 0.0
	input_line_edit.editable = false
	submit_button.disabled = true
	feedback_label.text = "時間切れ！ スコア %d、正答 %d、ミス %d。もう一度遊ぶで再開できます。" % [score, solved_count, missed_count]
	_update_hud()

func _update_hud() -> void:
	time_label.text = "残り時間: %.1f 秒" % remaining_time
	score_label.text = "スコア: %d  正答: %d  ミス: %d" % [score, solved_count, missed_count]
	streak_label.text = "連続正解: %d  正確さ: %d%%" % [streak, _accuracy_percent()]

func _update_progress(current_text: String) -> void:
	var expected := String(current_prompt.get("romaji", ""))
	if expected.is_empty():
		progress_label.text = ""
		return

	var safe_expected := _bbcode_escape(expected)
	var safe_current := _bbcode_escape(current_text)

	if current_text.is_empty():
		progress_label.text = "[color=#93c5fd]%s[/color]" % safe_expected
		return

	if expected.begins_with(current_text):
		var remaining := expected.substr(current_text.length())
		progress_label.text = "[color=#34d399]%s[/color][color=#e5e7eb]%s[/color]" % [safe_current, _bbcode_escape(remaining)]
		feedback_label.text = "その調子です。"
		return

	progress_label.text = "[color=#f87171]%s[/color] [color=#9ca3af]/ %s[/color]" % [safe_current, safe_expected]
	feedback_label.text = "入力が違います。Backspace で修正できます。"

func _accuracy_percent() -> int:
	var attempts := solved_count + missed_count
	if attempts == 0:
		return 100
	return int(round((float(solved_count) / float(attempts)) * 100.0))

func _bbcode_escape(value: String) -> String:
	return value.replace("[", "\\[").replace("]", "\\]")
