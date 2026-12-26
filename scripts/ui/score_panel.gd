class_name ScorePanel
extends Control

signal continue_requested

@onready var rows: VBoxContainer = $Center/Card/Body/Rows
@onready var total_label: Label = $Center/Card/Body/TotalLabel
@onready var continue_button: Button = $Center/Card/Body/ContinueButton

var tween: Tween

func _ready() -> void:
	continue_button.pressed.connect(func(): continue_requested.emit())

func show_breakdown(breakdown: Dictionary) -> void:
	_stop_tween()
	for child in rows.get_children():
		rows.remove_child(child)
		child.queue_free()
	total_label.modulate.a = 0.0
	visible = true
	tween = create_tween()
	for row in breakdown.get("rows", []):
		var line := _build_row(row)
		rows.add_child(line)
		tween.tween_property(line, "modulate:a", 1.0, 0.12)
	tween.tween_property(total_label, "modulate:a", 1.0, 0.1)
	tween.parallel().tween_method(_set_total, 0, int(breakdown.get("total", 0)), 0.25)

func close() -> void:
	_stop_tween()
	visible = false

func _set_total(value: int) -> void:
	total_label.text = "%+d" % value

func _stop_tween() -> void:
	if tween and tween.is_valid():
		tween.kill()

func _build_row(row: Dictionary) -> HBoxContainer:
	var line := HBoxContainer.new()
	line.modulate.a = 0.0
	for text in [String(row["label"]), String(row["formula"]), "%+d" % int(row["points"])]:
		var label := Label.new()
		label.text = text
		line.add_child(label)
	var formula: Label = line.get_child(1)
	formula.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	formula.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	formula.modulate = Color(1, 1, 1, 0.55)
	var points: Label = line.get_child(2)
	points.custom_minimum_size.x = 110.0
	points.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return line
