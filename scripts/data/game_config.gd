class_name GameConfig
extends RefCounted

const ROUND_TIME := 30.0
const TOTAL_SETS := 4
const BOSS_SETS := [2, 4]
const TARGET_SCORE_PER_SET := 500
const BOSS_TARGET_SCORE := 600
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

static func stage_definition(set_number: int) -> Dictionary:
	for definition in STAGE_DEFINITIONS:
		if int(definition["set"]) == set_number:
			return definition
	return {"set": set_number, "time": ROUND_TIME, "target": TARGET_SCORE_PER_SET, "boss": BOSS_SETS.has(set_number)}
const REWARD_DEFINITIONS := [
	{"name": BASE_SCORE_REWARD, "max_stacks": -1},
	{"name": TIME_REWARD, "max_stacks": -1},
	{"name": NO_MISS_REWARD, "max_stacks": -1},
	{"name": COMBO_REWARD, "max_stacks": 3},
]
