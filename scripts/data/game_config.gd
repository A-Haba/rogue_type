class_name GameConfig
extends RefCounted

const ROUND_TIME := 30.0
const TOTAL_SETS := 8
const BOSS_SETS := [2, 4, 6, 8]
const TARGET_SCORE_PER_SET := 500
# targetは「やさしい」での目標。選んだ難易度のtarget_rateを掛けて使う。
# genreを持つステージは、所持ジャンルに関係なくそのジャンルだけを出題する。所持ジャンルには加えない。
const STAGE_DEFINITIONS := [
	{"set": 1, "time": 30.0, "target": 550, "boss": false, "min_difficulty": 1, "max_difficulty": 1},
	{"set": 2, "time": 30.0, "target": 650, "boss": true, "min_difficulty": 1, "max_difficulty": 2},
	{"set": 3, "time": 30.0, "target": 850, "boss": false, "min_difficulty": 2, "max_difficulty": 2},
	{"set": 4, "time": 40.0, "target": 1000, "boss": true, "min_difficulty": 3, "max_difficulty": 3, "genre": "はやくちことば"},
	{"set": 5, "time": 30.0, "target": 1400, "boss": false, "min_difficulty": 2, "max_difficulty": 3},
	{"set": 6, "time": 30.0, "target": 1700, "boss": true, "min_difficulty": 3, "max_difficulty": 3},
	{"set": 7, "time": 30.0, "target": 2200, "boss": false, "min_difficulty": 3, "max_difficulty": 4},
	{"set": 8, "time": 40.0, "target": 5600, "boss": true, "min_difficulty": 4, "max_difficulty": 4, "genre": "めいさくぶんがく"},
]
# ルート選択で集められるジャンル。お題のcategoryと一致させる。
const GENRES := [
	"どうぶつ", "しぜん", "たべもの", "もの", "ばしょ", "のりもの", "せいかつ",
	"からだ", "すぽーつ", "しごと", "ぎょうじ", "まなび", "ことわざ", "よじじゅくご",
]
const STARTING_GENRE_COUNT := 3
const ROUTE_CHOICE_COUNT := 3
# ボス専用のジャンルで発動するジャンル報酬の、効果の割合。
const BOSS_GENRE_RATE := 0.5
const DEFAULT_DIFFICULTY := "easy"
const DIFFICULTY_DEFINITIONS := [
	{"id": "easy", "name": "やさしい", "target_rate": 1.0, "fast_keys": 2.0, "description": "キーボードに慣れていない人向け"},
	{"id": "normal", "name": "ふつう", "target_rate": 2.5, "fast_keys": 3.5, "description": "手元をあまり見ずに打てる人向け"},
	{"id": "hard", "name": "むずかしい", "target_rate": 5.5, "fast_keys": 5.0, "description": "速さに自信がある人向け"},
	{"id": "extreme", "name": "鬼", "target_rate": 8.0, "fast_keys": 6.5, "description": "速さと報酬選びの両方を極めたい人向け"},
]
# 目標スコア合計に対する最終スコアの比率で評価する。上から順に判定する。
const RANK_DEFINITIONS := [
	{"rank": "S", "rate": 1.5},
	{"rank": "A", "rate": 1.25},
	{"rank": "B", "rate": 1.1},
	{"rank": "C", "rate": 0.0},
]
const BASE_SCORE := 100
const STREAK_SCORE := 10
# 長いお題が不利にならないよう、この文字数を超えたかな1文字ごとに加点する。
const LENGTH_FREE_CHARACTERS := 3
const LENGTH_SCORE := 15
const FINAL_SPURT_TIME := 10.0
# 連鎖倍率に数える連続正解の上限。
const STREAK_MULTIPLIER_LIMIT := 20
const RUSH_INTERVAL := 5
const CRITICAL_FACTOR := 2.0
const VOICED_KANA := "がぎぐげござじずぜぞだぢづでどばびぶべぼぱぴぷぺぽ"
const SMALL_KANA := "ぁぃぅぇぉっゃゅょ"
# 1問の得点の評価。上から順に判定し、levelが大きいほど演出を派手にする。
const SCORE_TIERS := [
	{"points": 4000, "level": 4, "name": "GODLIKE!!"},
	{"points": 2000, "level": 3, "name": "AMAZING!"},
	{"points": 1000, "level": 2, "name": "GREAT!"},
	{"points": 500, "level": 1, "name": "NICE!"},
]
# この数以上の倍率が同時に発動したら、掛け合わせの演出を出す。
const CHAIN_MINIMUM := 2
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
const VOICED_REWARD := "濁点ハンター"
const SMALL_KANA_REWARD := "小さな文字の力"
const COLLECTOR_REWARD := "収集家"
const STREAK_MULTIPLIER_REWARD := "連鎖倍率"
const PERFECT_REWARD := "無傷の一撃"
const SPEED_REWARD := "速打ちの心得"
const OPENING_REWARD := "先制攻撃"
const RUSH_REWARD := "五連撃"
const CRITICAL_REWARD := "会心の一撃"
const ANIMAL_REWARD := "動物好き"
const NATURE_REWARD := "自然の観察者"
const FOOD_REWARD := "食いしん坊"
const TOOL_REWARD := "道具の目利き"
const PLACE_REWARD := "旅の案内人"
const VEHICLE_REWARD := "乗り物マニア"
const LIFE_REWARD := "暮らしの達人"
const BODY_REWARD := "健康の秘訣"
const SPORT_REWARD := "スポーツの星"
const WORK_REWARD := "仕事の鬼"
const EVENT_REWARD := "お祭り好き"
const STUDY_REWARD := "学びの探究者"
const PROVERB_REWARD := "ことわざ博士"
const IDIOM_REWARD := "四字熟語の大家"
const BOSS_REWARD := "中ボス報酬"
const BOSS_MULTIPLIER_REWARD := "中ボスの秘伝書"
const BOSS_TIME_REWARD := "中ボスの砂時計"
const RESONANCE_REWARD := "共鳴の宝珠"
const DOUBLE_BASE_REWARD := "双子の筆"
const CRITICAL_POWER_REWARD := "会心の奥義"
const STREAK_KEEP_REWARD := "不屈の心"
# kindは報酬カードの分類。add: 加点、mult: 倍率、support: 補助。倍率は種類ごとに掛け合わせる。
# requiresを持つ報酬は、そのeffectの報酬を取得済みのときだけ選べる。
# categoryを持つ報酬は、そのジャンルを所持しているときだけ選べる。ボス専用ジャンルのお題では、すべてBOSS_GENRE_RATEの割合で発動する。
const REWARD_DEFINITIONS := [
	{"name": BASE_SCORE_REWARD, "effect": "flat_score", "amount": 40, "max_stacks": -1, "kind": "add", "description": "正解1問の基礎点が+40点", "pool": "normal"},
	{"name": TIME_REWARD, "effect": "time", "amount": 5.0, "max_stacks": 3, "kind": "support", "description": "以降のステージの制限時間が+5秒", "pool": "normal"},
	{"name": NO_MISS_REWARD, "effect": "no_miss", "amount": 0.3, "max_stacks": 3, "kind": "support", "description": "ノーミスで終えると、そのステージの得点が+30%", "pool": "normal"},
	{"name": COMBO_REWARD, "effect": "combo", "amount": 1, "max_stacks": 3, "kind": "add", "description": "連続正解の加点の倍率が+1", "pool": "normal"},
	{"name": SCORE_MULTIPLIER_REWARD, "effect": "score_multiplier", "amount": 0.4, "max_stacks": 3, "kind": "mult", "description": "いつでも得点×1.4（重ねると+0.4）", "pool": "normal"},
	{"name": NO_MISS_BOOST_REWARD, "effect": "no_miss_boost", "amount": 50, "max_stacks": 2, "kind": "add", "description": "ステージ中ノーミスの間、正解ごとに+50点", "pool": "normal"},
	{"name": MISS_RISK_REWARD, "effect": "miss_risk", "amount": 50, "max_stacks": 3, "kind": "support", "description": "お題ごとに最初のミスで+50点", "pool": "normal"},
	{"name": CHARACTER_BONUS_REWARD, "effect": "character_bonus", "character": "し", "amount": 80, "max_stacks": 2, "kind": "add", "description": "「し」を含むお題で+80点", "pool": "normal"},
	{"name": LENGTH_REWARD, "effect": "length", "amount": 10, "max_stacks": 3, "kind": "add", "description": "文字数ボーナスが1文字あたり+10点", "pool": "normal"},
	{"name": STREAK_GUARD_REWARD, "effect": "streak_guard", "amount": 1, "max_stacks": 2, "kind": "support", "description": "ステージごとに1回、ミスしても連続正解が途切れない", "pool": "normal"},
	{"name": TIME_RECOVERY_REWARD, "effect": "time_recovery", "amount": 0.5, "max_stacks": 2, "kind": "support", "description": "正解ごとに残り時間が+0.5秒（1ステージ10秒まで）", "pool": "normal"},
	{"name": FINAL_SPURT_REWARD, "effect": "final_spurt", "amount": 80, "max_stacks": 2, "kind": "add", "description": "残り10秒以下の正解で+80点", "pool": "normal"},
	{"name": VOICED_REWARD, "effect": "voiced", "amount": 25, "max_stacks": 3, "kind": "add", "description": "濁点・半濁点の付くかな1文字ごとに+25点", "pool": "normal"},
	{"name": SMALL_KANA_REWARD, "effect": "small_kana", "amount": 50, "max_stacks": 3, "kind": "add", "description": "「っ」「ゃ」など小さいかな1文字ごとに+50点", "pool": "normal"},
	{"name": COLLECTOR_REWARD, "effect": "collector", "amount": 20, "max_stacks": 3, "kind": "add", "description": "持っている報酬1つごとに、正解の得点が+20点", "pool": "normal"},
	{"name": STREAK_MULTIPLIER_REWARD, "effect": "streak_multiplier", "amount": 0.05, "max_stacks": 3, "kind": "mult", "description": "連続正解1回ごとに得点+5%（20回分まで）", "pool": "normal"},
	{"name": PERFECT_REWARD, "effect": "perfect_multiplier", "amount": 0.5, "max_stacks": 3, "kind": "mult", "description": "ノーミスで打ったお題の得点×1.5（重ねると+0.5）", "pool": "normal"},
	{"name": SPEED_REWARD, "effect": "speed_multiplier", "amount": 0.5, "max_stacks": 3, "kind": "mult", "description": "速く打ったお題の得点×1.5。基準は難易度で変わる", "pool": "normal"},
	{"name": OPENING_REWARD, "effect": "opening_multiplier", "amount": 2.0, "max_stacks": 2, "kind": "mult", "description": "ステージ最初の正解の得点×3", "pool": "normal"},
	{"name": RUSH_REWARD, "effect": "rush_multiplier", "amount": 2.0, "max_stacks": 3, "kind": "mult", "description": "ステージ内の正解5問ごとに得点×3", "pool": "normal"},
	{"name": CRITICAL_REWARD, "effect": "critical_chance", "amount": 0.25, "max_stacks": 3, "kind": "mult", "description": "25%の確率で得点×2（重ねると確率+25%）", "pool": "normal"},
	{"name": ANIMAL_REWARD, "effect": "genre_multiplier", "category": "どうぶつ", "amount": 0.2, "max_stacks": 2, "kind": "mult", "description": "「どうぶつ」のお題で、所持ジャンル1種類ごとに得点+20%", "pool": "normal"},
	{"name": NATURE_REWARD, "effect": "genre_multiplier", "category": "しぜん", "amount": 0.2, "max_stacks": 2, "kind": "mult", "description": "「しぜん」のお題で、所持ジャンル1種類ごとに得点+20%", "pool": "normal"},
	{"name": FOOD_REWARD, "effect": "genre_multiplier", "category": "たべもの", "amount": 0.2, "max_stacks": 2, "kind": "mult", "description": "「たべもの」のお題で、所持ジャンル1種類ごとに得点+20%", "pool": "normal"},
	{"name": TOOL_REWARD, "effect": "genre_multiplier", "category": "もの", "amount": 0.2, "max_stacks": 2, "kind": "mult", "description": "「もの」のお題で、所持ジャンル1種類ごとに得点+20%", "pool": "normal"},
	{"name": PLACE_REWARD, "effect": "genre_multiplier", "category": "ばしょ", "amount": 0.2, "max_stacks": 2, "kind": "mult", "description": "「ばしょ」のお題で、所持ジャンル1種類ごとに得点+20%", "pool": "normal"},
	{"name": VEHICLE_REWARD, "effect": "genre_multiplier", "category": "のりもの", "amount": 0.2, "max_stacks": 2, "kind": "mult", "description": "「のりもの」のお題で、所持ジャンル1種類ごとに得点+20%", "pool": "normal"},
	{"name": LIFE_REWARD, "effect": "genre_multiplier", "category": "せいかつ", "amount": 0.2, "max_stacks": 2, "kind": "mult", "description": "「せいかつ」のお題で、所持ジャンル1種類ごとに得点+20%", "pool": "normal"},
	{"name": BODY_REWARD, "effect": "genre_multiplier", "category": "からだ", "amount": 0.2, "max_stacks": 2, "kind": "mult", "description": "「からだ」のお題で、所持ジャンル1種類ごとに得点+20%", "pool": "normal"},
	{"name": SPORT_REWARD, "effect": "genre_multiplier", "category": "すぽーつ", "amount": 0.2, "max_stacks": 2, "kind": "mult", "description": "「すぽーつ」のお題で、所持ジャンル1種類ごとに得点+20%", "pool": "normal"},
	{"name": WORK_REWARD, "effect": "genre_multiplier", "category": "しごと", "amount": 0.2, "max_stacks": 2, "kind": "mult", "description": "「しごと」のお題で、所持ジャンル1種類ごとに得点+20%", "pool": "normal"},
	{"name": EVENT_REWARD, "effect": "genre_multiplier", "category": "ぎょうじ", "amount": 0.2, "max_stacks": 2, "kind": "mult", "description": "「ぎょうじ」のお題で、所持ジャンル1種類ごとに得点+20%", "pool": "normal"},
	{"name": STUDY_REWARD, "effect": "genre_multiplier", "category": "まなび", "amount": 0.2, "max_stacks": 2, "kind": "mult", "description": "「まなび」のお題で、所持ジャンル1種類ごとに得点+20%", "pool": "normal"},
	{"name": PROVERB_REWARD, "effect": "genre_multiplier", "category": "ことわざ", "amount": 0.2, "max_stacks": 2, "kind": "mult", "description": "「ことわざ」のお題で、所持ジャンル1種類ごとに得点+20%", "pool": "normal"},
	{"name": IDIOM_REWARD, "effect": "genre_multiplier", "category": "よじじゅくご", "amount": 0.2, "max_stacks": 2, "kind": "mult", "description": "「よじじゅくご」のお題で、所持ジャンル1種類ごとに得点+20%", "pool": "normal"},
	{"name": BOSS_REWARD, "effect": "boss_score", "amount": 100, "max_stacks": 1, "kind": "add", "description": "ボス戦の正解ごとに+100点", "condition": "boss_only", "pool": "boss"},
	{"name": BOSS_MULTIPLIER_REWARD, "effect": "secret_multiplier", "amount": 0.75, "max_stacks": 1, "kind": "mult", "description": "いつでも得点×1.75。ほかの倍率とも掛け合わさる", "condition": "boss_only", "pool": "boss"},
	{"name": BOSS_TIME_REWARD, "effect": "time", "amount": 10.0, "max_stacks": 1, "kind": "support", "description": "以降のステージの制限時間が+10秒", "condition": "boss_only", "pool": "boss"},
	{"name": RESONANCE_REWARD, "effect": "resonance", "amount": 0.25, "max_stacks": 1, "kind": "mult", "description": "同時に発動した倍率1つごとに、さらに得点+25%", "condition": "boss_only", "pool": "boss"},
	{"name": DOUBLE_BASE_REWARD, "effect": "double_base", "amount": 1, "max_stacks": 1, "kind": "add", "description": "基礎点が2倍になる", "condition": "boss_only", "pool": "boss"},
	{"name": CRITICAL_POWER_REWARD, "effect": "critical_power", "requires": "critical_chance", "amount": 1.0, "max_stacks": 1, "kind": "mult", "description": "会心の一撃の倍率が×2から×3になる", "condition": "boss_only", "pool": "boss"},
	{"name": STREAK_KEEP_REWARD, "effect": "streak_keep", "amount": 1, "max_stacks": 1, "kind": "support", "description": "ミスしても連続正解が半分残る", "condition": "boss_only", "pool": "boss"},
]
# 得点内訳の行の説明。報酬だけで決まる行には、報酬の説明をそのまま使う。
const SCORE_RULE_DESCRIPTIONS := {
	"flat_score": "正解1問ごとに入る基本の得点",
	"length": "かな4文字目以降の1文字ごとに入る加点",
	"genre_multiplier": "所持ジャンルの種類が多いほど大きくなる倍率。ボス専用のジャンルでは、持っているジャンル報酬がすべて半分の効果で発動し、重ね取りした分も数える",
	"combo": "連続正解の回数に応じて入る加点。ミスすると途切れる",
}
const REWARD_KIND_NAMES := {"add": "加点", "mult": "倍率", "support": "補助"}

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

# 所持ジャンルに関係なく出題する、ステージ専用のジャンル。なければ空文字を返す。
static func stage_genre(set_number: int) -> String:
	return String(stage_definition(set_number).get("genre", ""))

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
		# 小数の誤差で境界の点数が下のランクにならないよう、必要な点数を整数にそろえて比べる。
		if final_score >= roundi(total_target * float(definition["rate"])):
			return String(definition["rank"])
	return String(RANK_DEFINITIONS[-1]["rank"])

static func reward_definition(reward_name: String) -> Dictionary:
	for definition in REWARD_DEFINITIONS:
		if String(definition["name"]) == reward_name:
			return definition
	return {}

static func stage_type_name(set_number: int) -> String:
	if set_number == TOTAL_SETS:
		return "ラスボス"
	return "中ボス" if BOSS_SETS.has(set_number) else "通常ステージ"

# 高得点でなければ空の辞書を返す。
static func score_tier(points: int) -> Dictionary:
	for tier in SCORE_TIERS:
		if points >= int(tier["points"]):
			return tier
	return {}
