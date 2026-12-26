class_name RecordStore
extends RefCounted

# 難易度ごとのベストスコアと設定を、ゲームの再起動後も残す。
const DEFAULT_PATH := "user://records.cfg"

var path := DEFAULT_PATH
var config := ConfigFile.new()

func _init(save_path: String = DEFAULT_PATH) -> void:
	path = save_path
	# 初回起動などで読み込めないときは、記録なしとして扱う。
	config.load(path)

# ステージ数が違うと得点の規模も変わるため、ベストスコアはステージ数ごとに分ける。
func _score_section() -> String:
	return "best_score_%d_stages" % GameConfig.TOTAL_SETS

func best_score(difficulty_id: String) -> int:
	return int(config.get_value(_score_section(), difficulty_id, 0))

# ベストスコアを更新したときだけ保存し、trueを返す。
func submit_score(difficulty_id: String, score: int) -> bool:
	if score <= best_score(difficulty_id):
		return false
	config.set_value(_score_section(), difficulty_id, score)
	_save()
	return true

func difficulty_id() -> String:
	return String(GameConfig.difficulty_definition(String(config.get_value("settings", "difficulty", GameConfig.DEFAULT_DIFFICULTY)))["id"])

func set_difficulty_id(value: String) -> void:
	config.set_value("settings", "difficulty", value)
	_save()

func sound_enabled() -> bool:
	return bool(config.get_value("settings", "sound", true))

func set_sound_enabled(enabled: bool) -> void:
	config.set_value("settings", "sound", enabled)
	_save()

func _save() -> void:
	if config.save(path) != OK:
		push_warning("記録を保存できませんでした: %s" % path)
