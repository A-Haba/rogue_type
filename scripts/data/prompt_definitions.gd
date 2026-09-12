class_name PromptDefinitions
extends RefCounted

const PROMPTS := [
	{"kana": "ねこ", "romaji": "neko", "meaning": "猫", "category": "どうぶつ", "difficulty": 1, "prompt_type": "単語", "expected_clauses": 2},
	{"kana": "いぬ", "romaji": "inu", "meaning": "犬", "category": "どうぶつ", "difficulty": 1, "prompt_type": "単語", "expected_clauses": 2},
	{"kana": "さくら", "romaji": "sakura", "meaning": "桜", "category": "しぜん", "difficulty": 1},
	{"kana": "すし", "romaji": "sushi", "meaning": "寿司", "category": "たべもの", "difficulty": 1},
	{"kana": "でんしゃ", "romaji": "dennsha", "meaning": "電車", "category": "のりもの", "difficulty": 2},
	{"kana": "おちゃ", "romaji": "ocha", "meaning": "お茶", "category": "たべもの", "difficulty": 1},
	{"kana": "ひこうき", "romaji": "hikouki", "meaning": "飛行機", "category": "のりもの", "difficulty": 2, "aliases": ["hikoki"]},
	{"kana": "きっぷ", "romaji": "kippu", "meaning": "切符", "category": "のりもの", "difficulty": 2},
	{"kana": "がっこう", "romaji": "gakkou", "meaning": "学校", "category": "ばしょ", "difficulty": 2},
	{"kana": "きんぎょ", "romaji": "kinngyo", "meaning": "金魚", "category": "どうぶつ", "difficulty": 2},
	{"kana": "しんかんせん", "romaji": "shinnkannsenn", "meaning": "新幹線", "category": "のりもの", "difficulty": 3, "prompt_type": "複合語", "expected_clauses": 5},
	{"kana": "とうきょう", "romaji": "toukyou", "meaning": "東京", "category": "ばしょ", "difficulty": 3, "aliases": ["tokyo"]}
]

static func for_set(set_number: int) -> Array:
	var result: Array = []
	for prompt in PROMPTS:
		# 後半ほど難しいお題を出し、最終セットでは全問を解禁する。
		if int(prompt.get("difficulty", 1)) <= set_number + 1:
			result.append(prompt)
	return result if not result.is_empty() else PROMPTS.duplicate()

const DIGRAPH_ROMAJI := {
	"きゃ": ["kya"], "きゅ": ["kyu"], "きょ": ["kyo"],
	"しゃ": ["sha", "sya"], "しゅ": ["shu", "syu"], "しょ": ["sho", "syo"],
	"ちゃ": ["cha", "cya", "tya"], "ちゅ": ["chu", "cyu", "tyu"], "ちょ": ["cho", "cyo", "tyo"],
	"にゃ": ["nya"], "にゅ": ["nyu"], "にょ": ["nyo"],
	"ひゃ": ["hya"], "ひゅ": ["hyu"], "ひょ": ["hyo"],
	"みゃ": ["mya"], "みゅ": ["myu"], "みょ": ["myo"],
	"りゃ": ["rya"], "りゅ": ["ryu"], "りょ": ["ryo"],
	"ぎゃ": ["gya"], "ぎゅ": ["gyu"], "ぎょ": ["gyo"],
	"じゃ": ["ja", "jya", "zya"], "じゅ": ["ju", "jyu", "zyu"], "じょ": ["jo", "jyo", "zyo"],
	"びゃ": ["bya"], "びゅ": ["byu"], "びょ": ["byo"],
	"ぴゃ": ["pya"], "ぴゅ": ["pyu"], "ぴょ": ["pyo"]
}

const MONOGRAPH_ROMAJI := {
	"あ": ["a"], "い": ["i"], "う": ["u"], "え": ["e"], "お": ["o"],
	"か": ["ka"], "き": ["ki"], "く": ["ku"], "け": ["ke"], "こ": ["ko"],
	"さ": ["sa"], "し": ["shi", "si"], "す": ["su"], "せ": ["se"], "そ": ["so"],
	"た": ["ta"], "ち": ["chi", "ti"], "つ": ["tsu", "tu"], "て": ["te"], "と": ["to"],
	"な": ["na"], "に": ["ni"], "ぬ": ["nu"], "ね": ["ne"], "の": ["no"],
	"は": ["ha"], "ひ": ["hi"], "ふ": ["fu", "hu"], "へ": ["he"], "ほ": ["ho"],
	"ま": ["ma"], "み": ["mi"], "む": ["mu"], "め": ["me"], "も": ["mo"],
	"や": ["ya"], "ゆ": ["yu"], "よ": ["yo"], "ら": ["ra"], "り": ["ri"], "る": ["ru"], "れ": ["re"], "ろ": ["ro"],
	"わ": ["wa"], "を": ["wo", "o"], "ん": ["nn"],
	"が": ["ga"], "ぎ": ["gi"], "ぐ": ["gu"], "げ": ["ge"], "ご": ["go"],
	"ざ": ["za"], "じ": ["ji", "zi"], "ず": ["zu"], "ぜ": ["ze"], "ぞ": ["zo"],
	"だ": ["da"], "ぢ": ["ji", "di"], "づ": ["zu", "du"], "で": ["de"], "ど": ["do"],
	"ば": ["ba"], "び": ["bi"], "ぶ": ["bu"], "べ": ["be"], "ぼ": ["bo"],
	"ぱ": ["pa"], "ぴ": ["pi"], "ぷ": ["pu"], "ぺ": ["pe"], "ぽ": ["po"],
	"ぁ": ["xa", "la"], "ぃ": ["xi", "li"], "ぅ": ["xu", "lu"], "ぇ": ["xe", "le"], "ぉ": ["xo", "lo"],
	"ゃ": ["xya", "lya"], "ゅ": ["xyu", "lyu"], "ょ": ["xyo", "lyo"]
}

const SMALL_TSU_INPUTS := ["xtu", "ltu", "xtsu", "ltsu"]
const VOWELS := ["a", "i", "u", "e", "o"]
