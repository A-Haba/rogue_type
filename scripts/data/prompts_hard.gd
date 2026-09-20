class_name PromptsHard
extends RefCounted

const PROMPTS := [
	{"kana": "しんかんせん", "romaji": "shinkansen", "meaning": "新幹線", "category": "のりもの", "difficulty": 3, "prompt_type": "単語", "expected_clauses": 5, "aliases": ["shinnkannsenn"]},
	{"kana": "とうきょう", "romaji": "toukyou", "meaning": "東京", "category": "ばしょ", "difficulty": 3, "prompt_type": "単語", "expected_clauses": 4, "aliases": ["tokyo"]},
	{"kana": "うつくしいはな", "romaji": "utsukushiihana", "meaning": "美しい花", "category": "しぜん", "difficulty": 3, "prompt_type": "形容詞＋名詞", "expected_clauses": 7},
	{"kana": "あたたかいひる", "romaji": "atatakaihiru", "meaning": "暖かい昼", "category": "しぜん", "difficulty": 3, "prompt_type": "形容詞＋名詞", "expected_clauses": 7},
	{"kana": "あめがふるまち", "romaji": "amegafurumachi", "meaning": "雨が降る町", "category": "しぜん", "difficulty": 3, "prompt_type": "短文", "expected_clauses": 8},
	{"kana": "ともだちとえきへいく", "romaji": "tomodachitoekiheiku", "meaning": "友達と駅へ行く", "category": "せいかつ", "difficulty": 3, "prompt_type": "長文", "expected_clauses": 9},
	{"kana": "あさごはんをたべてがっこうへいく", "romaji": "asagohanwotabetegakkouheiku", "meaning": "朝ご飯を食べて学校へ行く", "category": "せいかつ", "difficulty": 3, "prompt_type": "長文", "expected_clauses": 13},
	{"kana": "いしのうえにもさんねん", "romaji": "ishinouenimosannen", "meaning": "石の上にも三年", "category": "ことわざ", "difficulty": 3, "prompt_type": "ことわざ", "expected_clauses": 10},
	{"kana": "ちりもつもればやまとなる", "romaji": "chirimotsumorebayamatonaru", "meaning": "塵も積もれば山となる", "category": "ことわざ", "difficulty": 3, "prompt_type": "ことわざ", "expected_clauses": 12},
	{"kana": "しっぱいはせいこうのもと", "romaji": "shippaiwaseikounomoto", "meaning": "失敗は成功のもと", "category": "ことわざ", "difficulty": 3, "prompt_type": "長文", "expected_clauses": 10}
]
