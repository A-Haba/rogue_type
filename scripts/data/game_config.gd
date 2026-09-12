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
const SCORE_MULTIPLIER_REWARD := "スコア倍率"
const NO_MISS_BOOST_REWARD := "ノーミス強化"
const MISS_RISK_REWARD := "入力ミスリスク報酬"
const CHARACTER_BONUS_REWARD := "特定文字ボーナス"
const BOSS_REWARD := "中ボス報酬"
const REWARD_DEFINITIONS := [
	{"name": BASE_SCORE_REWARD, "effect": "flat_score", "amount": 10, "max_stacks": -1, "pool": "normal"},
	{"name": TIME_REWARD, "effect": "time", "amount": 5.0, "max_stacks": -1, "pool": "normal"},
	{"name": NO_MISS_REWARD, "effect": "no_miss", "amount": 50, "max_stacks": -1, "pool": "normal"},
	{"name": COMBO_REWARD, "effect": "combo", "amount": 1, "max_stacks": 3, "pool": "normal"},
	{"name": SCORE_MULTIPLIER_REWARD, "effect": "score_multiplier", "amount": 0.25, "max_stacks": 3, "pool": "normal"},
	{"name": NO_MISS_BOOST_REWARD, "effect": "no_miss_boost", "amount": 50, "max_stacks": 2, "pool": "normal"},
	{"name": MISS_RISK_REWARD, "effect": "miss_risk", "amount": 25, "max_stacks": 3, "pool": "normal"},
	{"name": CHARACTER_BONUS_REWARD, "effect": "character_bonus", "character": "し", "amount": 50, "max_stacks": 2, "pool": "normal"},
	{"name": BOSS_REWARD, "effect": "boss_score", "amount": 100, "max_stacks": 1, "condition": "boss_only", "pool": "boss"},
]

static func reward_definitions(is_boss: bool) -> Array:
	var pool := "boss" if is_boss else "normal"
	var result: Array = []
	for definition in REWARD_DEFINITIONS:
		if String(definition.get("pool", "normal")) == pool:
			result.append(definition)
	return result
