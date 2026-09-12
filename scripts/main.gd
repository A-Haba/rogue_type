extends Control

const ROUND_TIME := 30.0
const TOTAL_SETS := 4
const PROMPTS := [
	{"kana": "ねこ", "romaji": "neko", "meaning": "猫"},
	{"kana": "いぬ", "romaji": "inu", "meaning": "犬"},
	{"kana": "さくら", "romaji": "sakura", "meaning": "桜"},
	{"kana": "すし", "romaji": "sushi", "meaning": "寿司"},
	{"kana": "でんしゃ", "romaji": "dennsha", "meaning": "電車"},
	{"kana": "おちゃ", "romaji": "ocha", "meaning": "お茶"},
	{"kana": "ひこうき", "romaji": "hikouki", "meaning": "飛行機", "aliases": ["hikoki"]},
	{"kana": "きっぷ", "romaji": "kippu", "meaning": "切符"},
	{"kana": "がっこう", "romaji": "gakkou", "meaning": "学校"},
	{"kana": "きんぎょ", "romaji": "kinngyo", "meaning": "金魚"},
	{"kana": "しんかんせん", "romaji": "shinnkannsenn", "meaning": "新幹線"},
	{"kana": "とうきょう", "romaji": "toukyou", "meaning": "東京", "aliases": ["tokyo"]}
]

const DIGRAPH_ROMAJI := {
	"きゃ": ["kya"],
	"きゅ": ["kyu"],
	"きょ": ["kyo"],
	"しゃ": ["sha", "sya"],
	"しゅ": ["shu", "syu"],
	"しょ": ["sho", "syo"],
	"ちゃ": ["cha", "cya", "tya"],
	"ちゅ": ["chu", "cyu", "tyu"],
	"ちょ": ["cho", "cyo", "tyo"],
	"にゃ": ["nya"],
	"にゅ": ["nyu"],
	"にょ": ["nyo"],
	"ひゃ": ["hya"],
	"ひゅ": ["hyu"],
	"ひょ": ["hyo"],
	"みゃ": ["mya"],
	"みゅ": ["myu"],
	"みょ": ["myo"],
	"りゃ": ["rya"],
	"りゅ": ["ryu"],
	"りょ": ["ryo"],
	"ぎゃ": ["gya"],
	"ぎゅ": ["gyu"],
	"ぎょ": ["gyo"],
	"じゃ": ["ja", "jya", "zya"],
	"じゅ": ["ju", "jyu", "zyu"],
	"じょ": ["jo", "jyo", "zyo"],
	"びゃ": ["bya"],
	"びゅ": ["byu"],
	"びょ": ["byo"],
	"ぴゃ": ["pya"],
	"ぴゅ": ["pyu"],
	"ぴょ": ["pyo"]
}

const MONOGRAPH_ROMAJI := {
	"あ": ["a"],
	"い": ["i"],
	"う": ["u"],
	"え": ["e"],
	"お": ["o"],
	"か": ["ka"],
	"き": ["ki"],
	"く": ["ku"],
	"け": ["ke"],
	"こ": ["ko"],
	"さ": ["sa"],
	"し": ["shi", "si"],
	"す": ["su"],
	"せ": ["se"],
	"そ": ["so"],
	"た": ["ta"],
	"ち": ["chi", "ti"],
	"つ": ["tsu", "tu"],
	"て": ["te"],
	"と": ["to"],
	"な": ["na"],
	"に": ["ni"],
	"ぬ": ["nu"],
	"ね": ["ne"],
	"の": ["no"],
	"は": ["ha"],
	"ひ": ["hi"],
	"ふ": ["fu", "hu"],
	"へ": ["he"],
	"ほ": ["ho"],
	"ま": ["ma"],
	"み": ["mi"],
	"む": ["mu"],
	"め": ["me"],
	"も": ["mo"],
	"や": ["ya"],
	"ゆ": ["yu"],
	"よ": ["yo"],
	"ら": ["ra"],
	"り": ["ri"],
	"る": ["ru"],
	"れ": ["re"],
	"ろ": ["ro"],
	"わ": ["wa"],
	"を": ["wo", "o"],
	"ん": ["nn"],
	"が": ["ga"],
	"ぎ": ["gi"],
	"ぐ": ["gu"],
	"げ": ["ge"],
	"ご": ["go"],
	"ざ": ["za"],
	"じ": ["ji", "zi"],
	"ず": ["zu"],
	"ぜ": ["ze"],
	"ぞ": ["zo"],
	"だ": ["da"],
	"ぢ": ["ji", "di"],
	"づ": ["zu", "du"],
	"で": ["de"],
	"ど": ["do"],
	"ば": ["ba"],
	"び": ["bi"],
	"ぶ": ["bu"],
	"べ": ["be"],
	"ぼ": ["bo"],
	"ぱ": ["pa"],
	"ぴ": ["pi"],
	"ぷ": ["pu"],
	"ぺ": ["pe"],
	"ぽ": ["po"],
	"ぁ": ["xa", "la"],
	"ぃ": ["xi", "li"],
	"ぅ": ["xu", "lu"],
	"ぇ": ["xe", "le"],
	"ぉ": ["xo", "lo"],
	"ゃ": ["xya", "lya"],
	"ゅ": ["xyu", "lyu"],
	"ょ": ["xyo", "lyo"]
}

const SMALL_TSU_INPUTS := ["xtu", "ltu", "xtsu", "ltsu"]
const VOWELS := ["a", "i", "u", "e", "o"]
const REWARD_DEFINITIONS := [
	{"name": "基礎スコア加算", "max_stacks": -1},
	{"name": "制限時間＋5秒", "max_stacks": -1},
	{"name": "ノーミス時のスコア加算", "max_stacks": -1},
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
@onready var reward_overlay: Control = $RewardLayer/Overlay
@onready var reward_panel: VBoxContainer = $RewardLayer/Overlay/RewardCard/RewardPanel
@onready var reward_status_label: Label = $RewardLayer/Overlay/RewardCard/RewardPanel/RewardStatusLabel
@onready var reward_history_label: Label = $RewardLayer/Overlay/RewardCard/RewardPanel/RewardHistoryLabel
@onready var reward_buttons: Array[Button] = [
	$RewardLayer/Overlay/RewardCard/RewardPanel/RewardButtons/BaseScoreButton,
	$RewardLayer/Overlay/RewardCard/RewardPanel/RewardButtons/TimeButton,
	$RewardLayer/Overlay/RewardCard/RewardPanel/RewardButtons/NoMissButton,
]

var remaining_time := ROUND_TIME
var score := 0
var streak := 0
var solved_count := 0
var missed_count := 0
var set_missed_count := 0
var submitted_count := 0
var set_submitted_count := 0
var current_index := -1
var current_prompt: Dictionary = {}
var current_answers: Array[String] = []
var last_valid_input := ""
var suppress_text_change := false
var is_playing := false
var current_set := 1
var selected_rewards: Array[String] = []
var waiting_for_next_set := false

func _ready() -> void:
	randomize()
	submit_button.focus_mode = Control.FOCUS_NONE
	restart_button.focus_mode = Control.FOCUS_ALL
	input_line_edit.text_changed.connect(_on_input_changed)
	input_line_edit.text_submitted.connect(_on_input_submitted)
	submit_button.pressed.connect(_submit_current_answer)
	restart_button.pressed.connect(start_game)
	for index in reward_buttons.size():
		var reward_name := _reward_name_by_index(index)
		if reward_name.is_empty():
			reward_buttons[index].visible = false
			reward_buttons[index].disabled = true
			continue
		reward_buttons[index].text = reward_name
		reward_buttons[index].visible = true
		reward_buttons[index].pressed.connect(_select_reward.bind(index))
	reward_overlay.visible = false
	start_game()

func _process(delta: float) -> void:
	if not is_playing:
		return

	_ensure_input_focus()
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
	set_missed_count = 0
	submitted_count = 0
	set_submitted_count = 0
	current_index = -1
	current_set = 1
	selected_rewards.clear()
	waiting_for_next_set = false
	is_playing = true
	reward_overlay.visible = false
	input_line_edit.editable = true
	submit_button.disabled = false
	feedback_label.text = "ローマ字で入力してください。"
	last_valid_input = ""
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
	current_answers = _accepted_answers_for_prompt(current_prompt)
	last_valid_input = ""
	kana_label.text = current_prompt["kana"]
	meaning_label.text = "意味: %s" % current_prompt["meaning"]
	romaji_hint_label.text = "お手本: %s" % current_prompt["romaji"]
	_update_progress("")

func _on_input_changed(new_text: String) -> void:
	if suppress_text_change:
		suppress_text_change = false
		return

	if not is_playing:
		return

	var normalized := new_text.to_lower()
	if normalized != new_text:
		_set_input_text(normalized, true)
		_handle_input_change(normalized)
		return

	_handle_input_change(normalized)

func _handle_input_change(normalized: String) -> void:
	if not _is_valid_prefix(normalized):
		missed_count += 1
		streak = 0
		_set_input_text(last_valid_input, true)
		_update_progress(last_valid_input)
		feedback_label.text = "ミス！ このお題ではその入力は受け付けません。"
		_update_hud()
		return

	last_valid_input = normalized
	_update_progress(normalized)

func _on_input_submitted(_new_text: String) -> void:
	_submit_current_answer()
	_ensure_input_focus()

func _unhandled_input(event: InputEvent) -> void:
	if waiting_for_next_set and event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER or event.keycode == KEY_SPACE:
			_start_next_set()
			get_viewport().set_input_as_handled()
		return

	if not is_playing:
		return

	if not event is InputEventKey:
		return

	var key_event: InputEventKey = event
	if not key_event.pressed or key_event.echo:
		return
	if key_event.ctrl_pressed or key_event.alt_pressed or key_event.meta_pressed:
		return

	if not is_playing:
		if key_event.keycode == KEY_ENTER or key_event.keycode == KEY_KP_ENTER:
			start_game()
			get_viewport().set_input_as_handled()
		return

	if key_event.keycode == KEY_ENTER or key_event.keycode == KEY_KP_ENTER:
		_submit_current_answer()
		get_viewport().set_input_as_handled()
		return

	if key_event.keycode == KEY_BACKSPACE:
		_apply_manual_input(input_line_edit.text.substr(0, max(input_line_edit.text.length() - 1, 0)))
		get_viewport().set_input_as_handled()
		return

	if key_event.unicode <= 0:
		return

	var input_character := char(key_event.unicode).to_lower()
	if not _is_typing_character(input_character):
		return

	_apply_manual_input(input_line_edit.text + input_character)
	get_viewport().set_input_as_handled()

func _submit_current_answer() -> void:
	if not is_playing or current_prompt.is_empty():
		return

	var answer := input_line_edit.text.strip_edges().to_lower()
	var expected := _primary_answer()
	if answer.is_empty():
		missed_count += 1
		streak = 0
		feedback_label.text = "ミス！ 正解は %s です。" % expected
		_update_progress(answer)
		_update_hud()
		_ensure_input_focus()
		return
	submitted_count += 1

	if _is_correct_answer(answer):
		solved_count += 1
		score += 100 + (streak * 10)
		score += 10 * _reward_stack_count("基礎スコア加算")
		streak += 1
		feedback_label.text = "正解！ 次のお題へ。"
		_set_input_text("", true)
		_next_prompt()
	else:
		missed_count += 1
		streak = 0
		_update_progress(answer)
		feedback_label.text = "ミス！ 正解は %s です。" % expected

	_update_hud()
	_ensure_input_focus()

func _finish_game() -> void:
	if not is_playing:
		return

	is_playing = false
	remaining_time = 0.0
	input_line_edit.editable = false
	submit_button.disabled = true
	var submissions_in_set := submitted_count - set_submitted_count
	var missed_in_set := missed_count - set_missed_count
	if submissions_in_set > 0 and missed_in_set == 0:
		score += 50 * _reward_stack_count("ノーミス時のスコア加算")
	if current_set < TOTAL_SETS:
		input_line_edit.release_focus()
		_show_reward_selection()
	else:
		feedback_label.text = "全4セット終了！ スコア %d、正答 %d、ミス %d。もう一度遊ぶで再開できます。" % [score, solved_count, missed_count]
	_update_hud()

func _show_reward_selection() -> void:
	reward_overlay.visible = true
	reward_status_label.text = "セット%d終了。次の報酬を1つ選んでください。" % current_set
	reward_history_label.text = "取得済み: %s" % _reward_history_text()
	for index in reward_buttons.size():
		var reward_name := _reward_name_by_index(index)
		var is_defined := not reward_name.is_empty()
		reward_buttons[index].visible = is_defined
		reward_buttons[index].disabled = not is_defined or not _can_select_reward(reward_name)
	feedback_label.text = "報酬を選択してください。"

func _select_reward(index: int) -> void:
	if is_playing or waiting_for_next_set or index < 0 or index >= reward_buttons.size():
		return
	var reward_name := _reward_name_by_index(index)
	if reward_name.is_empty():
		return
	if not _can_select_reward(reward_name):
		feedback_label.text = "%sはこれ以上選べません。" % reward_name
		return
	selected_rewards.append(reward_name)
	reward_overlay.visible = false
	waiting_for_next_set = true
	reward_status_label.text = "選択済み: %s" % reward_name
	feedback_label.text = "%sを獲得！ Enter / Spaceで次のセットを開始します。" % reward_name
	for button in reward_buttons:
		button.disabled = true

func _start_next_set() -> void:
	if not waiting_for_next_set:
		return
	waiting_for_next_set = false
	current_set += 1
	set_missed_count = missed_count
	set_submitted_count = submitted_count
	remaining_time = ROUND_TIME + (5.0 * float(_reward_stack_count("制限時間＋5秒")))
	is_playing = true
	input_line_edit.editable = true
	submit_button.disabled = false
	last_valid_input = ""
	input_line_edit.clear()
	_next_prompt()
	_update_hud()
	input_line_edit.grab_focus()

func _update_hud() -> void:
	time_label.text = "セット %d/%d  残り時間: %.1f 秒" % [current_set, TOTAL_SETS, remaining_time]
	score_label.text = "スコア: %d  正答: %d  ミス: %d" % [score, solved_count, missed_count]
	streak_label.text = "連続正解: %d  正確さ: %d%%" % [streak, _accuracy_percent()]

func _update_progress(current_text: String) -> void:
	var expected := String(current_prompt.get("romaji", ""))
	if expected.is_empty() and current_answers.is_empty():
		progress_label.text = ""
		return

	var reference := _reference_answer_for_input(current_text)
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

func _primary_answer() -> String:
	return String(current_prompt.get("romaji", "")).to_lower()

func _reward_name_by_index(index: int) -> String:
	if index < 0 or index >= REWARD_DEFINITIONS.size():
		return ""
	return String(REWARD_DEFINITIONS[index].get("name", ""))

func _reward_max_stacks(reward_name: String) -> int:
	for reward in REWARD_DEFINITIONS:
		if String(reward.get("name", "")) == reward_name:
			return int(reward.get("max_stacks", -1))
	return -1

func _has_reward_definition(reward_name: String) -> bool:
	for reward in REWARD_DEFINITIONS:
		if String(reward.get("name", "")) == reward_name:
			return true
	return false

func _reward_stack_count(reward_name: String) -> int:
	var count := 0
	for selected_reward in selected_rewards:
		if selected_reward == reward_name:
			count += 1
	return count

func _can_select_reward(reward_name: String) -> bool:
	if reward_name.is_empty() or not _has_reward_definition(reward_name):
		return false
	var max_stacks := _reward_max_stacks(reward_name)
	return max_stacks < 0 or _reward_stack_count(reward_name) < max_stacks

func _reward_history_text() -> String:
	if selected_rewards.is_empty():
		return "なし"
	var reward_order: Array[String] = []
	var reward_counts := {}
	for reward_name in selected_rewards:
		if not reward_counts.has(reward_name):
			reward_order.append(reward_name)
			reward_counts[reward_name] = 0
		reward_counts[reward_name] = int(reward_counts[reward_name]) + 1
	var history_parts: Array[String] = []
	for reward_name in reward_order:
		var count: int = int(reward_counts[reward_name])
		if count > 1:
			history_parts.append("%s×%d" % [reward_name, count])
		else:
			history_parts.append(reward_name)
	return ", ".join(history_parts)

func _is_correct_answer(answer: String) -> bool:
	return current_answers.has(answer)

func _is_valid_prefix(text: String) -> bool:
	if text.is_empty():
		return true

	for answer in current_answers:
		if answer.begins_with(text):
			return true

	return false

func _reference_answer_for_input(text: String) -> String:
	if text.is_empty():
		return _primary_answer()

	for answer in current_answers:
		if answer.begins_with(text):
			return answer

	return _primary_answer()

func _accepted_answers_for_prompt(prompt: Dictionary) -> Array[String]:
	var accepted: Array[String] = []
	var primary := String(prompt.get("romaji", "")).to_lower()
	if not primary.is_empty():
		_append_unique(accepted, primary)

	for variant in _romanize_variants(String(prompt.get("kana", ""))):
		_append_unique(accepted, variant)

	var aliases = prompt.get("aliases", [])
	if aliases is Array:
		for alias in aliases:
			_append_unique(accepted, String(alias).to_lower())

	return accepted

func _romanize_variants(kana: String) -> Array[String]:
	var variants := _romanize_variants_from_index(kana, 0)
	var unique_variants: Array[String] = []
	for variant in variants:
		_append_unique(unique_variants, variant)
	return unique_variants

func _romanize_variants_from_index(kana: String, index: int) -> Array[String]:
	if index >= kana.length():
		return [""]

	var character := kana.substr(index, 1)
	if character == "っ":
		return _small_tsu_variants(_romanize_variants_from_index(kana, index + 1))
	if character == "ん":
		return _n_variants(_romanize_variants_from_index(kana, index + 1))

	var digraph := kana.substr(index, 2)
	if DIGRAPH_ROMAJI.has(digraph):
		var digraph_variants := _combine_variants(DIGRAPH_ROMAJI[digraph], _romanize_variants_from_index(kana, index + 2))
		var character_variants: Array[String] = []
		if MONOGRAPH_ROMAJI.has(character):
			character_variants = _combine_variants(MONOGRAPH_ROMAJI[character], _romanize_variants_from_index(kana, index + 1))
		return _merge_unique_variants(digraph_variants, character_variants)

	if MONOGRAPH_ROMAJI.has(character):
		return _combine_variants(MONOGRAPH_ROMAJI[character], _romanize_variants_from_index(kana, index + 1))

	return _combine_variants([character], _romanize_variants_from_index(kana, index + 1))

func _combine_variants(prefixes: Array, suffixes: Array[String]) -> Array[String]:
	var combined: Array[String] = []
	for prefix in prefixes:
		for suffix in suffixes:
			combined.append(String(prefix) + suffix)
	return combined

func _small_tsu_variants(suffixes: Array[String]) -> Array[String]:
	var variants: Array[String] = []
	for suffix in suffixes:
		for small_tsu in SMALL_TSU_INPUTS:
			_append_unique(variants, small_tsu + suffix)

		if suffix.is_empty():
			continue

		var first_character := suffix.substr(0, 1)
		if not _is_vowel(first_character):
			_append_unique(variants, first_character + suffix)

	return variants

func _n_variants(suffixes: Array[String]) -> Array[String]:
	var variants: Array[String] = []
	for suffix in suffixes:
		if suffix.is_empty():
			_append_unique(variants, "nn")
			continue

		_append_unique(variants, "n" + suffix)
		_append_unique(variants, "nn" + suffix)

		var first_character := suffix.substr(0, 1)
		if _is_vowel(first_character) or first_character == "y" or first_character == "n":
			_append_unique(variants, "n'" + suffix)

	return variants

func _is_vowel(character: String) -> bool:
	return VOWELS.has(character)

func _append_unique(values: Array[String], value: String) -> void:
	if not values.has(value):
		values.append(value)

func _merge_unique_variants(left: Array[String], right: Array[String]) -> Array[String]:
	var merged: Array[String] = []
	for value in left:
		_append_unique(merged, value)
	for value in right:
		_append_unique(merged, value)
	return merged

func _set_input_text(value: String, suppress_change: bool = false) -> void:
	suppress_text_change = false
	if suppress_change and input_line_edit.text != value:
		suppress_text_change = true
	input_line_edit.text = value
	input_line_edit.caret_column = value.length()
	_ensure_input_focus()

func _ensure_input_focus() -> void:
	if not is_playing or not is_instance_valid(input_line_edit):
		return
	if get_viewport().gui_get_focus_owner() != input_line_edit:
		input_line_edit.grab_focus.call_deferred()

func _is_typing_character(value: String) -> bool:
	return value.length() == 1 and ((value >= "a" and value <= "z") or value == "'" or value == "-")

func _apply_manual_input(value: String) -> void:
	_set_input_text(value, true)
	_handle_input_change(value)
