class_name GameConfig
extends RefCounted

const ROUND_TIME := 30.0
const TOTAL_SETS := 4
const BOSS_SETS := [2, 4]
const TARGET_SCORE_PER_SET := 500
const BASE_SCORE := 100
const STREAK_SCORE := 10
const BASE_SCORE_REWARD := "基礎スコア加算"
const TIME_REWARD := "制限時間＋5秒"
const NO_MISS_REWARD := "ノーミス時のスコア加算"
const COMBO_REWARD := "連続正解ボーナス"
const REWARD_DEFINITIONS := [
	{"name": BASE_SCORE_REWARD, "max_stacks": -1},
	{"name": TIME_REWARD, "max_stacks": -1},
	{"name": NO_MISS_REWARD, "max_stacks": -1},
	{"name": COMBO_REWARD, "max_stacks": 3},
]
