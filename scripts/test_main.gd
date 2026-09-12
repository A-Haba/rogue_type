extends SceneTree

var failures: Array[String] = []

func _init() -> void:
	var main := preload("res://scripts/main.gd").new()
	main.current_prompt = {"kana": "し", "romaji": "shi"}
	main.current_answers = main._accepted_answers_for_prompt(main.current_prompt)
	_assert(main._is_correct_answer("si"), "shi/si variants should be accepted")
	main.current_prompt = {"kana": "ねこ", "romaji": "neko"}
	main.current_answers = main._accepted_answers_for_prompt(main.current_prompt)
	_assert(main._is_correct_answer("neko"), "primary romaji should be accepted")
	_assert(not main._is_correct_answer("nekx"), "invalid romaji should be rejected")
	_assert(main._is_valid_prefix("ne"), "valid prefixes should be accepted")
	_assert(not main._is_valid_prefix("nx"), "invalid prefixes should be rejected")
	_assert(main._accepted_answers_for_prompt({"kana": "し", "romaji": "shi"}).has("si"), "kana variants should be generated")
	_assert(main.ROUND_TIME == 30.0, "each set should last 30 seconds")
	_assert(main.TOTAL_SETS == 4, "the game should have four sets")
	main.free()
	if failures.is_empty():
		print("All tests passed.")
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		quit(1)

func _assert(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
