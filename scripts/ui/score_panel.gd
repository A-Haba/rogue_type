class_name ScorePanel
extends Control

signal continue_requested
# 内訳の1行を表示するたびに送る。factor_indexは何個目の倍率かで、加点の行では-1。
signal row_revealed(factor_index: int)
signal total_revealed(breakdown: Dictionary)

const ROW_INTERVAL := 0.12
# 行が多くても待たせないよう、内訳の表示全体をこの秒数に収める。
const REVEAL_LIMIT := 1.0
const WIDTH_SINGLE := 680.0
const WIDTH_DOUBLE := 1080.0
const ROW_FONT_SIZE := 20
const FACTOR_FONT_SIZE := 24
const FACTOR_COLOR := Color("#fca5a5")
const TOTAL_FONT_SIZE := 44
const TOTAL_FONT_STEP := 10
const TOTAL_COLORS := [Color("#fbbf24"), Color("#fbbf24"), Color("#fb923c"), Color("#f472b6"), Color("#a78bfa")]

@onready var center: CenterContainer = $Center
@onready var card: PanelContainer = $Center/Card
@onready var rows: VBoxContainer = $Center/Card/Body/Columns/Rows
@onready var factor_rows: VBoxContainer = $Center/Card/Body/Columns/FactorRows
@onready var chain_label: Label = $Center/Card/Body/ChainLabel
@onready var total_label: Label = $Center/Card/Body/TotalLabel
@onready var continue_button: Button = $Center/Card/Body/ContinueButton

var tween: Tween
var shake_tween: Tween

func _ready() -> void:
	continue_button.pressed.connect(func(): continue_requested.emit())

func show_breakdown(breakdown: Dictionary) -> void:
	_stop_tweens()
	_clear_rows(rows)
	_clear_rows(factor_rows)
	var chain := int(breakdown["chain"])
	var total := int(breakdown["total"])
	var level := int(GameConfig.score_tier(total).get("level", 0))
	factor_rows.visible = chain > 0
	card.custom_minimum_size.x = WIDTH_DOUBLE if chain > 0 else WIDTH_SINGLE
	card.reset_size()
	chain_label.visible = chain > 0
	chain_label.text = "%d × %.2f" % [int(breakdown["subtotal"]), float(breakdown["multiplier"])]
	if chain >= GameConfig.CHAIN_MINIMUM:
		chain_label.text = "%d連鎖！　%s" % [chain, chain_label.text]
	chain_label.modulate.a = 0.0
	total_label.modulate = Color(TOTAL_COLORS[level], 0.0)
	total_label.add_theme_font_size_override("font_size", TOTAL_FONT_SIZE + TOTAL_FONT_STEP * level)
	total_label.scale = Vector2.ONE
	_set_total(total)
	visible = true
	tween = create_tween()
	var interval := minf(ROW_INTERVAL, REVEAL_LIMIT / breakdown["rows"].size())
	var factor_index := 0
	for row in breakdown["rows"]:
		var is_factor: bool = row.has("factor")
		var line := _build_row(row)
		(factor_rows if is_factor else rows).add_child(line)
		tween.tween_callback(row_revealed.emit.bind(factor_index if is_factor else -1))
		tween.tween_property(line, "modulate:a", 1.0, interval)
		if is_factor:
			factor_index += 1
	tween.tween_property(chain_label, "modulate:a", 1.0, 0.08)
	tween.tween_property(total_label, "modulate:a", 1.0, 0.05)
	tween.parallel().tween_method(_set_total, 0, total, 0.25 + 0.08 * level)
	tween.tween_callback(total_revealed.emit.bind(breakdown))
	tween.tween_callback(func(): total_label.pivot_offset = total_label.size / 2.0)
	tween.tween_property(total_label, "scale", Vector2.ONE * (1.1 + 0.08 * level), 0.08)
	tween.tween_property(total_label, "scale", Vector2.ONE, 0.18)

func shake(strength: float) -> void:
	if shake_tween and shake_tween.is_valid():
		shake_tween.kill()
	shake_tween = create_tween()
	for step in 8:
		var remaining := 1.0 - step / 8.0
		shake_tween.tween_property(center, "position", Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * strength * remaining, 0.035)
	shake_tween.tween_property(center, "position", Vector2.ZERO, 0.035)

func close() -> void:
	_stop_tweens()
	visible = false

func _set_total(value: int) -> void:
	total_label.text = "%+d" % value

func _stop_tweens() -> void:
	for running in [tween, shake_tween]:
		if running and running.is_valid():
			running.kill()
	center.position = Vector2.ZERO

func _clear_rows(container: VBoxContainer) -> void:
	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()

func _build_row(row: Dictionary) -> HBoxContainer:
	var line := HBoxContainer.new()
	line.modulate.a = 0.0
	line.tooltip_text = String(row.get("description", ""))
	var is_factor := row.has("factor")
	var value := "×%.2f" % float(row["factor"]) if is_factor else "%+d" % int(row["points"])
	for text in [String(row["label"]), String(row["formula"]), value]:
		var label := Label.new()
		label.text = text
		label.add_theme_font_size_override("font_size", ROW_FONT_SIZE)
		line.add_child(label)
	var formula: Label = line.get_child(1)
	formula.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	formula.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	formula.modulate = Color(1, 1, 1, 0.55)
	var amount: Label = line.get_child(2)
	amount.custom_minimum_size.x = 90.0
	amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	if is_factor:
		amount.add_theme_font_size_override("font_size", FACTOR_FONT_SIZE)
		amount.modulate = FACTOR_COLOR
	return line
