class_name RomajiRules
extends RefCounted

func accepted_answers_for_prompt(prompt: Dictionary) -> Array[String]:
	var accepted: Array[String] = []
	_append_unique(accepted, String(prompt.get("romaji", "")).to_lower())
	var kana := String(prompt.get("kana", ""))
	for variant in _romanize_variants(kana):
		_append_unique(accepted, variant)
	# お手本が助詞「は」をwaと表記するお題では、残りの部分の入力揺れもwaと組み合わせて受け付ける。
	var reading := reading_for_romaji(kana, String(prompt.get("romaji", "")).to_lower())
	if not reading.is_empty() and reading != kana:
		for mixed_reading in _particle_readings(kana, reading):
			for variant in _romanize_variants(mixed_reading):
				_append_unique(accepted, variant)
	var aliases = prompt.get("aliases", [])
	if aliases is Array:
		for alias in aliases:
			_append_unique(accepted, String(alias).to_lower())
	return accepted

# 助詞の「は」だけを、位置ごとに「は」と「わ」のどちらでも読めるようにした組み合わせを返す。
func _particle_readings(kana: String, reading: String) -> Array[String]:
	var readings: Array[String] = [""]
	for index in kana.length():
		var extended: Array[String] = []
		for prefix in readings:
			extended.append(prefix + reading[index])
			if reading[index] != kana[index]:
				extended.append(prefix + kana[index])
		readings = extended
	return readings

# お手本のローマ字に対応する読みを返す。助詞の「は」は「わ」に置き換え、対応する読みがなければ空文字を返す。
# 語末の「ん」は、お手本ではnと表記できる。
func reading_for_romaji(kana: String, romaji: String) -> String:
	var readings: Array[String] = [""]
	for character in kana:
		var extended: Array[String] = []
		for reading in readings:
			extended.append(reading + character)
			if character == "は":
				extended.append(reading + "わ")
		readings = extended
	for reading in readings:
		var variants := _romanize_variants(reading)
		if variants.has(romaji) or (kana.ends_with("ん") and variants.has(romaji + "n")):
			return reading
	return ""

func is_correct(answer: String, accepted_answers: Array[String]) -> bool:
	return accepted_answers.has(answer.to_lower())

func is_valid_prefix(text: String, accepted_answers: Array[String]) -> bool:
	if text.is_empty():
		return true
	for answer in accepted_answers:
		if answer.begins_with(text):
			return true
	return false

func reference_answer(text: String, prompt: Dictionary, accepted_answers: Array[String]) -> String:
	if text.is_empty():
		return String(prompt.get("romaji", "")).to_lower()
	for answer in accepted_answers:
		if answer.begins_with(text):
			return answer
	return String(prompt.get("romaji", "")).to_lower()

func _romanize_variants(kana: String) -> Array[String]:
	var variants := _romanize_variants_from_index(kana, 0)
	var unique_variants: Array[String] = []
	for variant in variants:
		_append_unique(unique_variants, variant)
	return unique_variants

func _romanize_variants_from_index(kana: String, index: int) -> Array[String]:
	if index >= kana.length():
		return [""]
	var character := kana.substr(index, 1)
	if character == "っ":
		return _small_tsu_variants(_romanize_variants_from_index(kana, index + 1))
	if character == "ん":
		return _n_variants(_romanize_variants_from_index(kana, index + 1))
	var digraph := kana.substr(index, 2)
	if PromptDefinitions.DIGRAPH_ROMAJI.has(digraph):
		var digraph_variants := _combine_variants(PromptDefinitions.DIGRAPH_ROMAJI[digraph], _romanize_variants_from_index(kana, index + 2))
		var character_variants: Array[String] = []
		if PromptDefinitions.MONOGRAPH_ROMAJI.has(character):
			character_variants = _combine_variants(PromptDefinitions.MONOGRAPH_ROMAJI[character], _romanize_variants_from_index(kana, index + 1))
		return _merge_unique_variants(digraph_variants, character_variants)
	if PromptDefinitions.MONOGRAPH_ROMAJI.has(character):
		return _combine_variants(PromptDefinitions.MONOGRAPH_ROMAJI[character], _romanize_variants_from_index(kana, index + 1))
	return _combine_variants([character], _romanize_variants_from_index(kana, index + 1))

func _combine_variants(prefixes: Array, suffixes: Array[String]) -> Array[String]:
	var combined: Array[String] = []
	for prefix in prefixes:
		for suffix in suffixes:
			combined.append(String(prefix) + suffix)
	return combined

func _small_tsu_variants(suffixes: Array[String]) -> Array[String]:
	var variants: Array[String] = []
	# お手本の続きには先に見つかった候補を使うため、一般的な子音の重ね打ちを先に並べる。
	for suffix in suffixes:
		if not suffix.is_empty() and not PromptDefinitions.VOWELS.has(suffix.substr(0, 1)):
			_append_unique(variants, suffix.substr(0, 1) + suffix)
	for suffix in suffixes:
		for small_tsu in PromptDefinitions.SMALL_TSU_INPUTS:
			_append_unique(variants, small_tsu + suffix)
	return variants

func _n_variants(suffixes: Array[String]) -> Array[String]:
	var variants: Array[String] = []
	for suffix in suffixes:
		if suffix.is_empty():
			_append_unique(variants, "nn")
			continue
		_append_unique(variants, "n" + suffix)
		_append_unique(variants, "nn" + suffix)
		var first_character := suffix.substr(0, 1)
		if PromptDefinitions.VOWELS.has(first_character) or first_character in ["y", "n"]:
			_append_unique(variants, "n'" + suffix)
	return variants

func _append_unique(values: Array[String], value: String) -> void:
	if not value.is_empty() and not values.has(value):
		values.append(value)

func _merge_unique_variants(left: Array[String], right: Array[String]) -> Array[String]:
	var merged: Array[String] = []
	for value in left:
		_append_unique(merged, value)
	for value in right:
		_append_unique(merged, value)
	return merged
