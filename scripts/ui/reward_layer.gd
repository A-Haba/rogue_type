class_name RewardLayer
extends CanvasLayer

signal reward_selected(index: int)
signal route_selected(index: int)

const HISTORY_FONT_SIZE := 18
const HISTORY_COLOR := Color("#9eacc5")
const NEW_GENRE_COLOR := Color("#86efac")
const OWNED_GENRE_COLOR := Color("#fcd34d")
const KIND_COLORS := {"add": Color("#93c5fd"), "mult": Color("#fca5a5"), "support": Color("#86efac")}

@onready var overlay: Control = $Overlay
@onready var status_label: Label = $Overlay/Center/RewardCard/RewardPanel/RewardStatusLabel
@onready var history: HFlowContainer = $Overlay/Center/RewardCard/RewardPanel/RewardHistory
@onready var buttons: Array[Button] = [
	$Overlay/Center/RewardCard/RewardPanel/RewardButtons/Choice1,
	$Overlay/Center/RewardCard/RewardPanel/RewardButtons/Choice2,
	$Overlay/Center/RewardCard/RewardPanel/RewardButtons/Choice3,
]
var available_rewards: Array = []
var available_routes: Array = []

func _ready() -> void:
	overlay.visible = false
	for index in buttons.size():
		buttons[index].pressed.connect(_on_reward_pressed.bind(index))

func show_selection(status_text: String, selected_rewards: Array[String], choices: Array) -> void:
	available_rewards = choices
	available_routes = []
	var cards := choices.map(func(definition):
		var owned := selected_rewards.count(String(definition["name"]))
		return {
			"heading": GameConfig.REWARD_KIND_NAMES[definition["kind"]],
			"color": KIND_COLORS[definition["kind"]],
			"name": definition["name"],
			"description": definition["description"],
			"note": "取得済み ×%d" % owned if owned > 0 else "",
		})
	_show_cards(status_text, selected_rewards, cards)

func show_routes(status_text: String, selected_rewards: Array[String], choices: Array) -> void:
	available_rewards = []
	available_routes = choices
	var cards := choices.map(func(choice):
		var share := "%.0f%%" % (choice["next_share"] * 100.0) if choice["is_new"] else "%.0f%% → %.0f%%" % [choice["share"] * 100.0, choice["next_share"] * 100.0]
		var count := "%d → %d種類" % [choice["genre_count"], choice["next_genre_count"]] if choice["is_new"] else "%d種類のまま" % choice["genre_count"]
		return {
			"heading": "新しいジャンル" if choice["is_new"] else "重ね取り",
			"color": NEW_GENRE_COLOR if choice["is_new"] else OWNED_GENRE_COLOR,
			"name": choice["genre"],
			"description": "出題率 %s\n所持 %s" % [share, count],
			"note": "例: %s" % choice["example"],
		})
	_show_cards(status_text, selected_rewards, cards)

func _show_cards(status_text: String, selected_rewards: Array[String], cards: Array) -> void:
	overlay.visible = true
	status_label.text = status_text
	_show_history(selected_rewards)
	for index in buttons.size():
		buttons[index].visible = index < cards.size()
		if index >= cards.size():
			continue
		var card: Dictionary = cards[index]
		var body := buttons[index].get_node("Margin/Body")
		body.get_node("KeyLabel").text = "%d　%s" % [index + 1, card["heading"]]
		body.get_node("KeyLabel").modulate = card["color"]
		body.get_node("NameLabel").text = String(card["name"])
		body.get_node("DescriptionLabel").text = String(card["description"])
		body.get_node("OwnedLabel").text = String(card["note"])
	if not cards.is_empty():
		buttons[0].grab_focus()

# 取得済みの報酬を1つずつ並べ、マウスを重ねると説明が出るようにする。
func _show_history(selected_rewards: Array[String]) -> void:
	for child in history.get_children():
		history.remove_child(child)
		child.queue_free()
	_add_history_label("取得済み:" if not selected_rewards.is_empty() else "取得済み: なし", "", HISTORY_COLOR)
	for entry in GameState.reward_counts(selected_rewards):
		var definition := GameConfig.reward_definition(entry[0])
		var kind := String(definition["kind"])
		_add_history_label(GameState.reward_label(entry[0], entry[1]), "%s　%s\n%s" % [entry[0], GameConfig.REWARD_KIND_NAMES[kind], definition["description"]], KIND_COLORS[kind])

func _add_history_label(text: String, tooltip: String, color: Color) -> void:
	var label := Label.new()
	label.text = text
	label.tooltip_text = tooltip
	# Labelは既定でマウスに反応せず、説明が出ないため、反応するように変える。
	label.mouse_filter = Control.MOUSE_FILTER_PASS
	label.add_theme_font_size_override("font_size", HISTORY_FONT_SIZE)
	label.add_theme_color_override("font_color", color)
	history.add_child(label)

func close() -> void:
	overlay.visible = false

func reward_name(index: int) -> String:
	if index < 0 or index >= available_rewards.size():
		return ""
	return String(available_rewards[index].get("name", ""))

func route_genre(index: int) -> String:
	if index < 0 or index >= available_routes.size():
		return ""
	return String(available_routes[index]["genre"])

func handle_key(keycode: Key) -> void:
	var index := keycode - KEY_1 if keycode >= KEY_1 and keycode <= KEY_9 else keycode - KEY_KP_1
	if index >= 0 and index < available_rewards.size() + available_routes.size():
		_on_reward_pressed(index)

func _on_reward_pressed(index: int) -> void:
	if available_routes.is_empty():
		reward_selected.emit(index)
	else:
		route_selected.emit(index)
