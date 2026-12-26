class_name GameConfig
extends RefCounted

const ROUND_TIME := 30.0
const TOTAL_SETS := 4
const BOSS_SETS := [2, 4]
const TARGET_SCORE_PER_SET := 500
# targetは「やさしい」での目標。選んだ難易度のtarget_rateを掛けて使う。
const STAGE_DEFINITIONS := [
	{"set": 1, "time": 30.0, "target": 400, "boss": false, "min_difficulty": 1, "max_difficulty": 1},
	{"set": 2, "time": 30.0, "target": 500, "boss": true, "min_difficulty": 1, "max_difficulty": 2},
	{"set": 3, "time": 30.0, "target": 600, "boss": false, "min_difficulty": 2, "max_difficulty": 2},
	{"set": 4, "time": 30.0, "target": 700, "boss": true, "min_difficulty": 2, "max_difficulty": 3},
]
const DEFAULT_DIFFICULTY := "easy"
const DIFFICULTY_DEFINITIONS := [
	{"id": "easy", "name": "やさしい", "target_rate": 1.0, "description": "キーボードに慣れていない人向け"},
	{"id": "normal", "name": "ふつう", "target_rate": 2.0, "description": "手元をあまり見ずに打てる人向け"},
	{"id": "hard", "name": "むずかしい", "target_rate": 4.5, "description": "速さに自信がある人向け"},
]
# 目標スコア合計に対する最終スコアの比率で評価する。上から順に判定する。
const RANK_DEFINITIONS := [
	{"rank": "S", "rate": 2.2},
	{"rank": "A", "rate": 1.7},
	{"rank": "B", "rate": 1.3},
	{"rank": "C", "rate": 0.0},
]
const BASE_SCORE := 100
const STREAK_SCORE := 10
# 長いお題が不利にならないよう、この文字数を超えたかな1文字ごとに加点する。
const LENGTH_FREE_CHARACTERS := 3
const LENGTH_SCORE := 15
const FINAL_SPURT_TIME := 10.0
const TIME_RECOVERY_LIMIT := 10.0
const LOW_TIME_WARNING := 5.0
const REWARD_CHOICE_COUNT := 3
const BASE_SCORE_REWARD := "基礎スコア加算"
const TIME_REWARD := "制限時間＋5秒"
const NO_MISS_REWARD := "ノーミス時のスコア加算"
const COMBO_REWARD := "連続正解ボーナス"
const SCORE_MULTIPLIER_REWARD := "スコア倍率"
const NO_MISS_BOOST_REWARD := "ノーミス強化"
const MISS_RISK_REWARD := "入力ミスリスク報酬"
const CHARACTER_BONUS_REWARD := "特定文字ボーナス"
const LENGTH_REWARD := "長文ボーナス"
const STREAK_GUARD_REWARD := "連続正解の保険"
const TIME_RECOVERY_REWARD := "正解で時間回復"
const FINAL_SPURT_REWARD := "ラストスパート"
const BOSS_REWARD := "中ボス報酬"
const BOSS_MULTIPLIER_REWARD := "中ボスの秘伝書"
const BOSS_TIME_REWARD := "中ボスの砂時計"
const REWARD_DEFINITIONS := [
	{"name": BASE_SCORE_REWARD, "effect": "flat_score", "amount": 25, "max_stacks": -1, "description": "正解1問の基礎点が+25点", "pool": "normal"},
	{"name": TIME_REWARD, "effect": "time", "amount": 5.0, "max_stacks": -1, "description": "以降のステージの制限時間が+5秒", "pool": "normal"},
	{"name": NO_MISS_REWARD, "effect": "no_miss", "amount": 300, "max_stacks": -1, "description": "ステージをノーミスで終えると+300点", "pool": "normal"},
	{"name": COMBO_REWARD, "effect": "combo", "amount": 1, "max_stacks": 3, "description": "連続正解の加点の倍率が+1", "pool": "normal"},
	{"name": SCORE_MULTIPLIER_REWARD, "effect": "score_multiplier", "amount": 0.25, "max_stacks": 3, "description": "正解の得点が+25%", "pool": "normal"},
	{"name": NO_MISS_BOOST_REWARD, "effect": "no_miss_boost", "amount": 40, "max_stacks": 2, "description": "ステージ中ノーミスの間、正解ごとに+40点", "pool": "normal"},
	{"name": MISS_RISK_REWARD, "effect": "miss_risk", "amount": 50, "max_stacks": 3, "description": "お題ごとに最初のミスで+50点", "pool": "normal"},
	{"name": CHARACTER_BONUS_REWARD, "effect": "character_bonus", "character": "し", "amount": 80, "max_stacks": 2, "description": "「し」を含むお題で+80点", "pool": "normal"},
	{"name": LENGTH_REWARD, "effect": "length", "amount": 10, "max_stacks": 3, "description": "文字数ボーナスが1文字あたり+10点", "pool": "normal"},
	{"name": STREAK_GUARD_REWARD, "effect": "streak_guard", "amount": 1, "max_stacks": 2, "description": "ステージごとに1回、ミスしても連続正解が途切れない", "pool": "normal"},
	{"name": TIME_RECOVERY_REWARD, "effect": "time_recovery", "amount": 0.5, "max_stacks": 2, "description": "正解ごとに残り時間が+0.5秒（1ステージ10秒まで）", "pool": "normal"},
	{"name": FINAL_SPURT_REWARD, "effect": "final_spurt", "amount": 80, "max_stacks": 2, "description": "残り10秒以下の正解で+80点", "pool": "normal"},
	{"name": BOSS_REWARD, "effect": "boss_score", "amount": 100, "max_stacks": 1, "description": "中ボス戦の正解ごとに+100点", "condition": "boss_only", "pool": "boss"},
	{"name": BOSS_MULTIPLIER_REWARD, "effect": "score_multiplier", "amount": 0.5, "max_stacks": 1, "description": "正解の得点が+50%", "condition": "boss_only", "pool": "boss"},
	{"name": BOSS_TIME_REWARD, "effect": "time", "amount": 10.0, "max_stacks": 1, "description": "以降のステージの制限時間が+10秒", "condition": "boss_only", "pool": "boss"},
]

static func reward_definitions(is_boss: bool) -> Array:
	var pool := "boss" if is_boss else "normal"
	var result: Array = []
	for definition in REWARD_DEFINITIONS:
		if String(definition.get("pool", "normal")) == pool:
			result.append(definition)
	return result

static func stage_definition(set_number: int) -> Dictionary:
	for definition in STAGE_DEFINITIONS:
		if int(definition["set"]) == set_number:
			return definition
	return {"set": set_number, "time": ROUND_TIME, "target": TARGET_SCORE_PER_SET, "boss": BOSS_SETS.has(set_number), "min_difficulty": 1, "max_difficulty": 3}

static func difficulty_definition(difficulty_id: String) -> Dictionary:
	for definition in DIFFICULTY_DEFINITIONS:
		if String(definition["id"]) == difficulty_id:
			return definition
	return DIFFICULTY_DEFINITIONS[0]

static func target_score(set_number: int, difficulty_id: String) -> int:
	return int(round(int(stage_definition(set_number)["target"]) * float(difficulty_definition(difficulty_id)["target_rate"])))

static func rank_for(final_score: int, difficulty_id: String) -> String:
	var total_target := 0
	for definition in STAGE_DEFINITIONS:
		total_target += target_score(int(definition["set"]), difficulty_id)
	for definition in RANK_DEFINITIONS:
		if final_score >= total_target * float(definition["rate"]):
			return String(definition["rank"])
	return String(RANK_DEFINITIONS[-1]["rank"])
