class_name GameConfig
extends RefCounted

const ROUND_TIME := 30.0
const TOTAL_SETS := 4
const BOSS_SETS := [2, 4]
const TARGET_SCORE_PER_SET := 500
const STAGE_DEFINITIONS := [
	{"set": 1, "time": 30.0, "target": 500, "boss": false},
	{"set": 2, "time": 30.0, "target": 600, "boss": true},
	{"set": 3, "time": 30.0, "target": 700, "boss": false},
	{"set": 4, "time": 30.0, "target": 800, "boss": true},
]
const BASE_SCORE := 100
const STREAK_SCORE := 10
const BASE_SCORE_REWARD := "基礎スコア加算"
const TIME_REWARD := "制限時間＋5秒"
const NO_MISS_REWARD := "ノーミス時のスコア加算"
const COMBO_REWARD := "連続正解ボーナス"
const REWARD_DEFINITIONS := [
	{"name": BASE_SCORE_REWARD, "max_stacks": -1, "description": "正解1問の基礎点が+10", "effect": "base_score", "boss_only": false},
	{"name": TIME_REWARD, "max_stacks": -1, "description": "次セットの制限時間が+5秒", "effect": "time", "boss_only": false},
	{"name": NO_MISS_REWARD, "max_stacks": -1, "description": "ノーミス達成で+50点", "effect": "no_miss", "boss_only": false},
	{"name": COMBO_REWARD, "max_stacks": 3, "description": "連続正解ボーナスの倍率+1", "effect": "combo", "boss_only": true},
]

static func stage_definition(set_number: int) -> Dictionary:
	for definition in STAGE_DEFINITIONS:
		if int(definition["set"]) == set_number:
			return definition
	return {"set": set_number, "time": ROUND_TIME, "target": TARGET_SCORE_PER_SET, "boss": BOSS_SETS.has(set_number)}
