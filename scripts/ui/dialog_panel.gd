class_name DialogPanel
extends Control

# 一時停止、次ステージの案内、失敗、最終結果で共用する確認画面。
signal primary_requested
signal secondary_requested
signal extra_requested

@onready var title_label: Label = $Center/Card/Body/TitleLabel
@onready var message_label: Label = $Center/Card/Body/MessageLabel
@onready var rows: GridContainer = $Center/Card/Body/Rows
@onready var primary_button: Button = $Center/Card/Body/Buttons/PrimaryButton
@onready var secondary_button: Button = $Center/Card/Body/Buttons/SecondaryButton
@onready var extra_button: Button = $Center/Card/Body/ExtraButton

func _ready() -> void:
	primary_button.pressed.connect(func(): primary_requested.emit())
	secondary_button.pressed.connect(func(): secondary_requested.emit())
	extra_button.pressed.connect(func(): extra_requested.emit())

# rowsは [見出し, 値] の並び。extra_textを渡したときだけ、Rキーで押せる3つ目のボタンを出す。
func show_dialog(title: String, color: Color, message: String, row_values: Array, primary_text: String, extra_text: String = "") -> void:
	title_label.text = title
	title_label.modulate = color
	message_label.text = message
	message_label.visible = not message.is_empty()
	for child in rows.get_children():
		rows.remove_child(child)
		child.queue_free()
	for row in row_values:
		_add_cell(String(row[0]), HORIZONTAL_ALIGNMENT_LEFT)
		_add_cell(String(row[1]), HORIZONTAL_ALIGNMENT_RIGHT)
	rows.visible = not row_values.is_empty()
	primary_button.text = "%s (Enter)" % primary_text
	extra_button.text = "%s (R)" % extra_text
	extra_button.visible = not extra_text.is_empty()
	visible = true

func handle_key(keycode: Key) -> void:
	match keycode:
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE: primary_requested.emit()
		KEY_T: secondary_requested.emit()
		KEY_R:
			if extra_button.visible:
				extra_requested.emit()

func _add_cell(text: String, alignment: HorizontalAlignment) -> void:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = alignment
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_child(label)
