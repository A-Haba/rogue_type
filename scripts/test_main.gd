extends SceneTree

var failures: Array[String] = []
var timed_out := false

func _init() -> void:
	create_timer(30.0).timeout.connect(_on_timeout)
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
	var typing_game := TypingGame.new()
	typing_game.current_prompt = {"kana": "し", "romaji": "shi"}
	typing_game.current_answers = typing_game.rules.accepted_answers_for_prompt(typing_game.current_prompt)
	typing_game.state.is_playing = true
	var expected_before_transition := typing_game.primary_answer()
	var submit_result := typing_game.submit_answer("shi")
	_assert(submit_result["expected"] == expected_before_transition, "submit result should retain the answered prompt")
	_assert(typing_game.state.streak == 1, "correct submission should advance streak exactly once")
	_assert(typing_game.state.is_calculating_score, "correct submission should enter score calculation")
	_assert(typing_game.state.score == 0, "score should wait for calculation confirmation")
	typing_game.confirm_score()
	_assert(not typing_game.state.is_calculating_score, "score confirmation should leave calculation")
	_assert(typing_game.state.score == 100, "score should be applied after confirmation")
	_assert(main.ROUND_TIME == 30.0, "each set should last 30 seconds")
	_assert(main.TOTAL_SETS == 8 and GameConfig.STAGE_DEFINITIONS.size() == 8, "the game should have eight sets")
	main.selected_rewards = ["基礎スコア加算", "基礎スコア加算", "ノーミス時のスコア加算"]
	_assert(main._reward_stack_count("基礎スコア加算") == 2, "reward stack count should include duplicates")
	_assert(main._reward_history_text() == "基礎スコア加算×2, ノーミス時のスコア加算", "reward history should summarize duplicates")
	_assert(not main._can_select_reward("未定義報酬"), "undefined rewards should not be selectable")
	_assert(GameConfig.REWARD_DEFINITIONS[0].has("effect"), "rewards should be data-driven")
	_assert(GameConfig.REWARD_DEFINITIONS[0].has("description"), "rewards should expose descriptions")
	var reward_state := GameState.new()
	_assert(not reward_state.can_select_reward(GameConfig.BOSS_REWARD, 1, GameConfig.BOSS_SETS), "boss rewards require a boss set")
	_assert(reward_state.can_select_reward(GameConfig.BOSS_REWARD, 4, GameConfig.BOSS_SETS), "boss rewards should be available on boss sets")
	typing_game.state.selected_rewards = [GameConfig.SCORE_MULTIPLIER_REWARD]
	typing_game.current_prompt = {"kana": "し", "romaji": "shi"}
	typing_game.current_answers = ["shi"]
	var score_before := typing_game.state.score
	typing_game.submit_answer("shi")
	_assert(int(typing_game.state.pending_score["total"]) >= 140, "score multiplier should affect correct answers")
	typing_game.confirm_score()
	_assert(typing_game.state.score - score_before >= 140, "confirmed multiplied score should be applied")
	var state := GameState.new()
	_assert(state.stage_status == "playing", "new state should start in playing status")
	for set_number in range(2, GameConfig.TOTAL_SETS + 1):
		_assert(GameConfig.target_score(set_number, "easy") > GameConfig.target_score(set_number - 1, "easy"), "targets should keep rising")
	_assert(GameConfig.REWARD_DEFINITIONS[0].has("description"), "rewards should expose descriptions")
	typing_game.state.target_score = 0
	typing_game.state.is_playing = true
	_assert(typing_game.clear_set(), "a zero-target set should clear")
	_assert(typing_game.state.stage_status == "cleared", "cleared set should expose stage status")
	_assert(not typing_game.all_sets_cleared, "an incomplete set sequence should not be globally cleared")
	var miss_game := TypingGame.new()
	miss_game.state.selected_rewards = [GameConfig.MISS_RISK_REWARD]
	miss_game.current_prompt = {"kana": "し", "romaji": "shi"}
	miss_game.current_answers = ["shi"]
	var miss_points := miss_game._miss_reward()
	_assert(miss_points > 0, "miss-risk reward should have points")
	miss_game.submit_answer("wrong")
	_assert(miss_game.state.score == miss_points, "miss-risk reward should apply to wrong answers")
	miss_game.register_miss()
	_assert(miss_game.state.score == miss_points, "miss-risk reward should apply only once per prompt")
	miss_game.submit_answer("")
	_assert(miss_game.state.score == miss_points, "miss-risk reward should not apply to empty submissions")
	_assert(miss_game.state.missed_count == 3, "every miss should still be counted")
	miss_game.submit_answer("shi")
	miss_game.confirm_score()
	var score_before_next_miss := miss_game.state.score
	miss_game.register_miss()
	_assert(miss_game.state.score == score_before_next_miss + miss_points, "miss-risk reward should be available again on the next prompt")
	var retry_game := TypingGame.new()
	retry_game.start()
	retry_game.submit_answer(retry_game.primary_answer())
	retry_game.confirm_score()
	retry_game.start_next_set()
	retry_game.submit_answer(retry_game.primary_answer())
	retry_game.confirm_score()
	retry_game.submit_answer("x")
	retry_game.retry_stage()
	_assert(retry_game.state.solved_count == 1, "retry should restore the solved count from the start of the set")
	_assert(retry_game.state.missed_count == 0, "retry should restore the missed count from the start of the set")
	for prompt in PromptDefinitions.PROMPTS:
		var kana := String(prompt["kana"])
		_assert(not retry_game.rules.reading_for_romaji(kana, String(prompt["romaji"])).is_empty(), "romaji should match kana: %s" % kana)
		_assert(retry_game.rules.accepted_answers_for_prompt(prompt).size() <= 1300, "input variants should stay small enough to judge quickly: %s" % kana)
		_assert(PromptDefinitions.PROMPTS.filter(func(other): return other["kana"] == kana).size() == 1, "prompts should be unique: %s" % kana)
	_test_romaji_variants()
	_test_input_and_timer()
	_test_bonuses()
	_test_retry_statistics()
	_test_prompt_genres()
	_test_prompt_order()
	_test_genre_rewards()
	_test_route_choices()
	_test_reward_choices()
	_test_multipliers()
	_test_new_bonuses()
	_test_row_descriptions()
	_test_reward_reselection()
	_test_difficulty_and_rank()
	_test_records()
	typing_game.state.target_score = 500
	typing_game.state.is_playing = true
	typing_game.finish_set()
	typing_game.clear_set()
	_assert(typing_game.state.retry_available, "failed set should allow retry")
	typing_game.retry_stage()
	_assert(not typing_game.state.retry_available, "retry should be consumed when retrying")
	typing_game.state.target_score = 0
	typing_game.finish_set()
	typing_game.clear_set()
	_assert(not typing_game.all_sets_cleared, "successful retry before the final set should not globally clear")
	for set_number in range(2, GameConfig.TOTAL_SETS):
		typing_game.set_results[set_number] = true
	typing_game.state.current_set = GameConfig.TOTAL_SETS
	typing_game.state.is_playing = true
	typing_game.state.target_score = 0
	_assert(typing_game.resolve_timeout() == "clear", "final timeout should resolve the cumulative clear state")
	_assert(typing_game.state.game_result == "clear", "final clear should set the game result")
	typing_game.state.retry_available = true
	typing_game.start_next_set()
	_assert(not typing_game.state.retry_available, "starting the next set should clear retry availability")
	_assert(not main._can_select_reward(GameConfig.BOSS_REWARD), "boss rewards should be unavailable outside boss sets")
	main.free()
	if failures.is_empty():
		print("All tests passed.")
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		quit(1)

func _game_with_prompt(kana: String, romaji: String, rewards: Array[String] = []) -> TypingGame:
	var game := TypingGame.new()
	game.start()
	game.state.selected_rewards = rewards
	_set_prompt(game, kana, romaji)
	return game

func _set_prompt(game: TypingGame, kana: String, romaji: String) -> void:
	game.current_prompt = {"kana": kana, "romaji": romaji}
	game.current_answers = game.rules.accepted_answers_for_prompt(game.current_prompt)

func _test_romaji_variants() -> void:
	var rules := RomajiRules.new()
	var answers := rules.accepted_answers_for_prompt({"kana": "しっぱいはせいこうのもと", "romaji": "shippaiwaseikounomoto"})
	_assert(answers.has("sippaiwaseikounomoto"), "particle wa should combine with other input variants")
	_assert(answers.has("sippaihaseikounomoto"), "particle ha should stay accepted")
	_assert(rules.accepted_answers_for_prompt({"kana": "たびはみちづれよはなさけ", "romaji": "tabiwamichizureyowanasake"}).has("tabihamichizureyowanasake"), "each particle should accept ha or wa on its own")
	_assert(not rules.accepted_answers_for_prompt({"kana": "はな", "romaji": "hana"}).has("wana"), "a normal ha should not be typed as wa")
	_assert(rules.accepted_answers_for_prompt({"kana": "らーめん", "romaji": "ra-men"}).has("ra-menn"), "long vowels should be typed with a hyphen")
	var after_double_n := rules.reference_answer("asagohannwo", {"romaji": "asagohanwotabetegakkouheiku"}, rules.accepted_answers_for_prompt({"kana": "あさごはんをたべてがっこうへいく", "romaji": "asagohanwotabetegakkouheiku"}))
	_assert(after_double_n == "asagohannwotabetegakkouheiku", "the guide should keep the common spelling after an input variant")
	_assert(rules.reading_for_romaji("いきをすう", "ikiosuwu").is_empty(), "a mismatched reading should be detected")

func _test_input_and_timer() -> void:
	var game := _game_with_prompt("ねこ", "neko")
	_assert(not game.tick(100.0) and game.state.remaining_time == 30.0, "timer should wait for the first key")
	_assert(game.input_character("N") == "progress", "uppercase keys should be accepted")
	_assert(game.input_character("x") == "miss" and game.current_input == "n", "a wrong key should not change the input")
	game.tick(1.0)
	_assert(game.state.remaining_time == 29.0, "timer should run after the first key")
	game.set_paused(true)
	game.tick(1.0)
	_assert(game.state.remaining_time == 29.0, "timer should stop while paused")
	_assert(game.input_character("e") == "ignored", "keys should be ignored while paused")
	game.set_paused(false)
	game.input_character("e")
	game.erase_character()
	_assert(game.current_input == "n" and game.state.typed_count == 1, "erasing should take back the typed key")
	game.input_character("e")
	game.input_character("k")
	_assert(game.input_character("o") == "complete", "the last key should complete the prompt")
	_assert(game.state.accuracy_percent() == 80, "accuracy should be based on keys")
	_assert(game.state.keys_per_minute() == 240, "typing speed should be based on play time")

func _total_for(game: TypingGame) -> int:
	game.submit_answer(game.primary_answer())
	return int(game.state.pending_score["total"])

func _test_bonuses() -> void:
	_assert(_total_for(_game_with_prompt("さくら", "sakura")) == 100, "short prompts should not get a length bonus")
	_assert(_total_for(_game_with_prompt("くじらくじ", "kujirakuji")) == 130, "long prompts should get a length bonus")
	_assert(_total_for(_game_with_prompt("くじらくじ", "kujirakuji", [GameConfig.LENGTH_REWARD])) == 150, "length reward should raise the length bonus")
	_assert(_total_for(_game_with_prompt("ねこ", "neko", [GameConfig.NO_MISS_BOOST_REWARD])) == 150, "no-miss boost should apply before any miss")
	var missed := _game_with_prompt("ねこ", "neko", [GameConfig.NO_MISS_BOOST_REWARD])
	missed.register_miss()
	_assert(_total_for(missed) == 100, "no-miss boost should stop after a miss")
	var spurt := _game_with_prompt("ねこ", "neko", [GameConfig.FINAL_SPURT_REWARD])
	spurt.state.remaining_time = GameConfig.FINAL_SPURT_TIME + 0.1
	_assert(_total_for(spurt) == 100, "final spurt should not apply before the last seconds")
	spurt.confirm_score()
	spurt.state.streak = 0
	_set_prompt(spurt, "ねこ", "neko")
	spurt.state.remaining_time = GameConfig.FINAL_SPURT_TIME
	_assert(_total_for(spurt) == 180, "final spurt should apply at the boundary")
	var guarded := _game_with_prompt("ねこ", "neko", [GameConfig.STREAK_GUARD_REWARD])
	guarded.state.streak = 3
	guarded.register_miss()
	_assert(guarded.state.streak == 3, "streak guard should keep the streak once")
	guarded.register_miss()
	_assert(guarded.state.streak == 0, "streak guard should be consumed")
	guarded.retry_stage()
	guarded.state.streak = 3
	guarded.register_miss()
	_assert(guarded.state.streak == 3, "streak guard should be restored for each stage attempt")
	var recovery := _game_with_prompt("ねこ", "neko", [GameConfig.TIME_RECOVERY_REWARD])
	for index in 40:
		recovery.submit_answer(recovery.primary_answer())
		recovery.confirm_score()
	_assert(is_equal_approx(recovery.state.remaining_time, 30.0 + GameConfig.TIME_RECOVERY_LIMIT), "recovered time should be limited per stage")
	var no_miss := _game_with_prompt("ねこ", "neko", [GameConfig.NO_MISS_REWARD])
	_total_for(no_miss)
	no_miss.confirm_score()
	no_miss.finish_set()
	_assert(no_miss.state.score == 130 and no_miss.state.last_no_miss_bonus == 30, "no-miss reward should be added at the end of the set")

func _factors(game: TypingGame) -> Dictionary:
	game.submit_answer(game.primary_answer())
	var factors := {}
	for row in game.state.pending_score["rows"]:
		if row.has("factor"):
			factors[row["label"]] = row["factor"]
	return factors

func _test_multipliers() -> void:
	var combined := _game_with_prompt("ねこ", "neko", [GameConfig.SCORE_MULTIPLIER_REWARD, GameConfig.PERFECT_REWARD, GameConfig.BOSS_MULTIPLIER_REWARD])
	_assert(_total_for(combined) == int(round(100 * 1.4 * 1.75 * 1.5)), "different multipliers should multiply each other")
	_assert(combined.state.pending_score["chain"] == 3, "every active multiplier should count as a chain")
	var missed := _game_with_prompt("ねこ", "neko", [GameConfig.PERFECT_REWARD])
	missed.register_miss()
	_assert(_total_for(missed) == 100, "perfect multiplier should need a prompt without misses")
	var resonance := _game_with_prompt("ねこ", "neko", [GameConfig.SCORE_MULTIPLIER_REWARD, GameConfig.PERFECT_REWARD, GameConfig.RESONANCE_REWARD])
	_assert(is_equal_approx(_factors(resonance)["共鳴"], 1.5), "resonance should grow with the number of active multipliers")
	_assert(_total_for(_game_with_prompt("ねこ", "neko", [GameConfig.RESONANCE_REWARD])) == 100, "resonance alone should do nothing")
	var streak := _game_with_prompt("ねこ", "neko", [GameConfig.STREAK_MULTIPLIER_REWARD])
	streak.state.streak = 50
	_assert(is_equal_approx(_factors(streak)["連鎖倍率"], 2.0), "streak multiplier should be limited")
	for case in [[2.0, true], [2.01, false]]:
		var speed := _game_with_prompt("ねこ", "neko", [GameConfig.SPEED_REWARD])
		speed.state.prompt_time = case[0]
		_assert(_factors(speed).has("速打ちの心得") == case[1], "speed multiplier should follow the threshold of the difficulty")
	var opening := _game_with_prompt("ねこ", "neko", [GameConfig.OPENING_REWARD, GameConfig.RUSH_REWARD])
	for index in 10:
		var factors := _factors(opening)
		_assert(factors.has("先制攻撃") == (index == 0), "opening multiplier should apply only to the first answer of a stage")
		_assert(factors.has("五連撃") == (index % 5 == 4), "rush multiplier should apply to every fifth answer of a stage")
		opening.confirm_score()
	opening.start_next_set()
	_assert(_factors(opening).has("先制攻撃"), "opening multiplier should be available again on the next stage")
	var critical := _game_with_prompt("ねこ", "neko", [GameConfig.CRITICAL_REWARD])
	critical.roll_chance = func() -> float: return 0.24
	_assert(_total_for(critical) == 200, "a critical hit should double the score")
	critical = _game_with_prompt("ねこ", "neko", [GameConfig.CRITICAL_REWARD, GameConfig.CRITICAL_POWER_REWARD])
	critical.roll_chance = func() -> float: return 0.24
	_assert(_total_for(critical) == 300, "critical power should raise the critical multiplier")
	critical = _game_with_prompt("ねこ", "neko", [GameConfig.CRITICAL_REWARD])
	critical.roll_chance = func() -> float: return 0.25
	_assert(_total_for(critical) == 100, "a failed roll should not be a critical hit")
	var proverb := _game_with_prompt("ねこ", "neko", [GameConfig.PROVERB_REWARD])
	proverb.current_prompt["category"] = "せいかつ"
	_assert(_factors(proverb).is_empty(), "category multiplier should not apply to other categories")
	proverb.confirm_score()
	_set_prompt(proverb, "ねこ", "neko")
	proverb.current_prompt["category"] = "ことわざ"
	_assert(_factors(proverb).size() == 1, "category multiplier should apply to its category")
	_assert(GameConfig.score_tier(499).is_empty() and GameConfig.score_tier(500)["level"] == 1 and GameConfig.score_tier(1000000)["level"] == 4, "score tiers should follow the points")

func _test_row_descriptions() -> void:
	var rewards: Array[String] = []
	for definition in GameConfig.REWARD_DEFINITIONS:
		rewards.append(definition["name"])
	rewards.append(GameConfig.SCORE_MULTIPLIER_REWARD)
	var game := _game_with_prompt("じっしゃかいし", "jisshakaishi", rewards)
	game.current_prompt["category"] = "ことわざ"
	game.roll_chance = func() -> float: return 0.0
	game.state.streak = 5
	game.state.solved_count = 4
	game.state.remaining_time = 5.0
	game.state.current_set = 4
	game.state.prompt_time = 1.0
	game.submit_answer(game.primary_answer())
	var descriptions := {}
	for row in game.state.pending_score["rows"]:
		descriptions[row["label"]] = row["description"]
		_assert(not String(row["description"]).is_empty(), "every score row should have a description: %s" % row["label"])
	_assert(descriptions.size() == 20, "every row except the opening bonus should appear in this setup")
	_assert(descriptions["スコア倍率"].begins_with("スコア倍率×2: "), "row descriptions should show the owned count")
	_assert(descriptions["双子の筆"].contains(GameConfig.BASE_SCORE_REWARD), "the double base row should explain the flat bonus it doubles")
	_assert(descriptions["会心の一撃！"].contains(GameConfig.CRITICAL_POWER_REWARD), "row descriptions should list every related reward")
	_assert(descriptions["ジャンル倍率"].contains(GameConfig.PROVERB_REWARD) and not descriptions["ジャンル倍率"].contains(GameConfig.LIFE_REWARD), "genre rows should only explain the matching reward")

func _test_new_bonuses() -> void:
	_assert(_total_for(_game_with_prompt("でんぱ", "denpa", [GameConfig.VOICED_REWARD])) == 150, "voiced bonus should count both kinds of marks")
	_assert(_total_for(_game_with_prompt("きっぷ", "kippu", [GameConfig.SMALL_KANA_REWARD])) == 150, "small kana bonus should count small characters")
	_assert(_total_for(_game_with_prompt("ねこ", "neko", [GameConfig.COLLECTOR_REWARD, GameConfig.TIME_REWARD])) == 140, "collector should count every owned reward")
	_assert(_total_for(_game_with_prompt("ねこ", "neko", [GameConfig.DOUBLE_BASE_REWARD, GameConfig.BASE_SCORE_REWARD])) == 280, "double base should include the flat bonus")
	var keep := _game_with_prompt("ねこ", "neko", [GameConfig.STREAK_KEEP_REWARD])
	keep.state.streak = 9
	keep.register_miss()
	_assert(keep.state.streak == 4, "half of the streak should remain after a miss")

func _test_reward_reselection() -> void:
	var game := TypingGame.new()
	game.start()
	game.finish_set()
	game.clear_set()
	_assert(not game.begin_reward_reselection(), "the first stage should have no reward to reselect")
	game.retry_stage()
	game.start_next_set()
	game.state.selected_rewards = [GameConfig.TIME_REWARD]
	_assert(not game.begin_reward_reselection(), "rewards should not be reselected while playing")
	game.finish_set()
	game.clear_set()
	_assert(game.begin_reward_reselection(), "a failed stage should allow reselecting the last reward")
	_assert(game.state.selected_rewards.is_empty(), "reselecting should give back the last reward")
	_assert(game.roll_reward_choices().all(func(definition): return definition["pool"] == "normal"), "reselecting should offer the rewards of the previous stage")
	_assert(game.add_reward(GameConfig.COMBO_REWARD), "a new reward should be selectable")
	game.add_route("どうぶつ")
	game.start_next_set()
	_assert(game.state.current_set == 2 and game.state.is_playing and game.state.retry_count == 2, "reselecting should retry the same stage")
	_assert(not game.state.is_reselecting_reward and game.state.selected_rewards == [GameConfig.COMBO_REWARD], "the new reward should replace the old one")

func _test_retry_statistics() -> void:
	var game := _game_with_prompt("ねこ", "neko")
	for character in "neko":
		game.input_character(character)
	game.tick(1.0)
	game.submit_answer(game.current_input)
	game.confirm_score()
	game.start_next_set()
	var typed := game.state.typed_count
	var play_time := game.state.play_time
	game.input_character(game.primary_answer().left(1))
	game.tick(2.0)
	for index in 3:
		game.submit_answer(game.primary_answer())
		game.confirm_score()
	game.retry_stage()
	_assert(game.state.typed_count == typed and game.state.play_time == play_time and game.state.max_streak == 1, "retry should restore the statistics from the start of the set")
	_assert(game.state.retry_count == 1, "retry should be counted")
	game.start()
	_assert(game.state.retry_count == 0 and game.state.typed_count == 0, "restart should clear the statistics")

func _test_prompt_genres() -> void:
	var boss_genres := [GameConfig.stage_genre(4), GameConfig.stage_genre(8)]
	_assert(boss_genres == ["はやくちことば", "めいさくぶんがく"], "stages 4 and 8 should have their own genres")
	for prompt in PromptDefinitions.PROMPTS:
		_assert(GameConfig.GENRES.has(prompt["category"]) or boss_genres.has(prompt["category"]), "every prompt should belong to a known genre: %s" % prompt["kana"])
	for set_number in range(1, GameConfig.TOTAL_SETS + 1):
		var stage := GameConfig.stage_definition(set_number)
		var fixed_genre := GameConfig.stage_genre(set_number)
		if not fixed_genre.is_empty():
			_assert(not GameConfig.GENRES.has(fixed_genre), "boss genres should not be collectable")
			_assert(PromptDefinitions.for_genre(fixed_genre, set_number).size() >= 20, "boss genres should have enough prompts")
			continue
		for genre in GameConfig.GENRES:
			var prompts := PromptDefinitions.for_genre(genre, set_number)
			_assert(prompts.size() >= 10 or set_number == 1 and prompts.is_empty(), "%s should have enough prompts for stage %d" % [genre, set_number])
			_assert(prompts.all(func(prompt): return prompt["difficulty"] >= stage["min_difficulty"] and prompt["difficulty"] <= stage["max_difficulty"]), "prompts should follow the difficulty of the stage")

func _test_prompt_order() -> void:
	var game := TypingGame.new()
	game.start()
	_assert(game.state.genres.size() == 3 and game.state.genre_count() == 3, "the game should start with three different genres")
	game.state.genres = ["どうぶつ", "しぜん", "しぜん"]
	game.retry_stage()
	var counts := {"どうぶつ": 0, "しぜん": 0}
	for index in 30:
		counts[game.current_prompt["category"]] += 1
		var previous := game.current_prompt
		game._next_prompt()
		_assert(game.current_prompt != previous, "the same prompt should not appear twice in a row")
	_assert(counts == {"どうぶつ": 10, "しぜん": 20}, "a stacked genre should appear in proportion to its count")
	game.state.genres = ["どうぶつ"]
	game.retry_stage()
	var seen := {}
	var pool_size := PromptDefinitions.for_genre("どうぶつ", 1).size()
	for index in pool_size:
		seen[game.current_prompt["kana"]] = true
		game._next_prompt()
	_assert(seen.size() == pool_size, "prompts should not repeat until the whole genre appears")
	var genres := game.state.genres.duplicate()
	for set_number in [4, 4, 8, 5]:
		game.state.current_set = set_number
		game.retry_stage()
		var fixed_genre := GameConfig.stage_genre(set_number)
		for index in 10:
			var is_fixed_turn := not fixed_genre.is_empty() and index % 2 == 0
			_assert(game.current_prompt["category"] == (fixed_genre if is_fixed_turn else "どうぶつ"), "boss genres should alternate with owned genres only on their own stage")
			game._next_prompt()
	_assert(game.state.genres == genres, "boss genres should not be carried over")

func _test_genre_rewards() -> void:
	var game := _game_with_prompt("ねこ", "neko", [GameConfig.ANIMAL_REWARD])
	game.current_prompt["category"] = "どうぶつ"
	game.state.genres = ["どうぶつ", "しぜん", "もの"]
	_assert(_total_for(game) == 160, "a genre reward should grow with the number of owned genres")
	game.confirm_score()
	game.state.streak = 0
	game.state.genres = ["どうぶつ", "どうぶつ", "しぜん", "もの", "ばしょ"]
	_set_prompt(game, "ねこ", "neko")
	game.current_prompt["category"] = "どうぶつ"
	_assert(_total_for(game) == 180, "stacked genres should count as one kind")
	game.confirm_score()
	game.state.streak = 0
	_set_prompt(game, "ねこ", "neko")
	game.current_prompt["category"] = "しぜん"
	_assert(_total_for(game) == 100, "a genre reward should not apply to other genres")
	game.confirm_score()
	game.state.streak = 0
	game.state.current_set = 8
	game.state.selected_rewards = [GameConfig.ANIMAL_REWARD, GameConfig.NATURE_REWARD]
	_set_prompt(game, "ねこ", "neko")
	game.current_prompt["category"] = GameConfig.stage_genre(8)
	_assert(_total_for(game) == 200, "every genre reward should apply at half strength to boss genres, counting stacked genres")
	for genre in GameConfig.GENRES:
		_assert(GameConfig.REWARD_DEFINITIONS.filter(func(definition): return definition.get("category", "") == genre).size() == 1, "every genre should have its own reward: %s" % genre)
	_assert(game.state.can_select_reward(GameConfig.ANIMAL_REWARD) and not game.state.can_select_reward(GameConfig.FOOD_REWARD), "genre rewards should require their genre")

func _test_route_choices() -> void:
	var game := TypingGame.new()
	game.start()
	_assert(not game.add_route("どうぶつ"), "a route should not be selectable while playing")
	for index in 30:
		var choices := game.roll_route_choices()
		var names := choices.map(func(choice): return choice["genre"])
		_assert(names.size() == 3 and names[0] != names[1] and names[1] != names[2] and names[0] != names[2], "three different routes should be offered")
		_assert(choices.any(func(choice): return choice["is_new"]) and choices.any(func(choice): return not choice["is_new"]), "routes should offer both a new genre and an owned one")
	game.state.genres.assign(GameConfig.GENRES)
	_assert(game.roll_route_choices().size() == 3, "routes should still be offered with every genre owned")
	game.state.genres = ["どうぶつ", "しぜん", "もの"]
	_assert(game.add_reward(GameConfig.COMBO_REWARD) and game.state.is_choosing_route and not game.state.waiting_for_next_set, "a reward should lead to the route selection")
	_assert(not game.add_route(GameConfig.stage_genre(8)), "boss genres should not be selectable")
	_assert(game.add_route("しぜん") and game.state.waiting_for_next_set, "a route should lead to the next stage")
	_assert(not game.add_route("しぜん"), "only one route should be selectable per stage")
	_assert(game.state.genre_count() == 3 and is_equal_approx(game.state.genre_share("しぜん"), 0.5), "stacking a genre should raise its share")
	game.start_next_set()
	game.finish_set()
	game.clear_set()
	game.begin_reward_reselection()
	_assert(game.state.genres == ["どうぶつ", "しぜん", "もの"], "reselecting should give back the last route")
	game.add_reward(GameConfig.COMBO_REWARD)
	_assert(game.state.is_choosing_route, "reselecting should offer the route again")
	game.add_route("ばしょ")
	_assert(game.state.genres == ["どうぶつ", "しぜん", "もの", "ばしょ"], "the new route should replace the old one")
	game.start_next_set()
	_assert(game.state.current_set == 2 and game.state.genres.size() == 4, "genres should be carried over to the next stage")
	game.retry_stage()
	_assert(game.state.genres.size() == 4, "retry should keep the genres")
	game.state.current_set = 7
	game.add_reward(GameConfig.COMBO_REWARD)
	_assert(game.state.is_choosing_route and game.roll_route_choices().size() == 3, "the final boss also uses owned genres, so a route should be offered before it")
	game.start()
	_assert(game.state.genres.size() == 3, "restart should clear the collected genres")

func _test_reward_choices() -> void:
	var game := TypingGame.new()
	game.start()
	game.state.selected_rewards = [GameConfig.SCORE_MULTIPLIER_REWARD, GameConfig.SCORE_MULTIPLIER_REWARD, GameConfig.SCORE_MULTIPLIER_REWARD]
	for index in 30:
		var names := game.roll_reward_choices().map(func(definition): return definition["name"])
		_assert(names.size() == 3 and names[0] != names[1] and names[1] != names[2] and names[0] != names[2], "three different rewards should be offered")
		_assert(not names.has(GameConfig.SCORE_MULTIPLIER_REWARD), "maxed rewards should not be offered")
		_assert(not names.has(GameConfig.BOSS_REWARD), "boss rewards should not be offered on normal stages")
	for set_number in range(1, GameConfig.TOTAL_SETS + 1):
		game.state.current_set = set_number
		_assert(game.is_boss_set() == (set_number in [4, 8]), "only stages 4 and 8 should be bosses")
	game.state.current_set = 4
	var boss_choices := game.roll_reward_choices()
	_assert(not game.state.can_select_reward(GameConfig.CRITICAL_POWER_REWARD, 4, GameConfig.BOSS_SETS), "critical power should require a critical reward")
	game.state.selected_rewards.append(GameConfig.CRITICAL_REWARD)
	_assert(game.state.can_select_reward(GameConfig.CRITICAL_POWER_REWARD, 4, GameConfig.BOSS_SETS), "critical power should be offered with a critical reward")
	_assert(boss_choices.size() == 3 and boss_choices.all(func(definition): return definition["pool"] == "boss"), "boss stages should offer three boss rewards")

func _test_difficulty_and_rank() -> void:
	var game := TypingGame.new()
	game.difficulty_id = "normal"
	game.start()
	_assert(game.state.target_score == int(GameConfig.target_score(1, "easy") * 2.5), "difficulty should scale the target score")
	game.start_next_set()
	_assert(game.state.target_score == GameConfig.target_score(2, "normal"), "difficulty should apply to every stage")
	_assert(GameConfig.difficulty_definition("unknown")["id"] == "easy", "an unknown difficulty should fall back to easy")
	for case in [[13474, "C"], [13475, "B"], [15312, "B"], [15313, "A"], [18374, "A"], [18375, "S"]]:
		_assert(GameConfig.rank_for(case[0], "easy") == case[1], "rank should change exactly at its boundary: %d" % case[0])
	_assert(GameConfig.rank_for(0, "easy") == "C" and GameConfig.rank_for(1000000, "hard") == "S", "rank should follow the final score")

func _test_records() -> void:
	var path := "user://test_records.cfg"
	DirAccess.remove_absolute(path)
	var records := RecordStore.new(path)
	_assert(records.best_score("easy") == 0 and records.sound_enabled(), "missing records should use defaults")
	_assert(records.submit_score("easy", 500), "the first score should be a new record")
	_assert(not records.submit_score("easy", 500), "the same score should not be a new record")
	records.set_difficulty_id("hard")
	records.set_sound_enabled(false)
	var reloaded := RecordStore.new(path)
	_assert(reloaded.best_score("easy") == 500 and reloaded.best_score("hard") == 0, "best scores should be saved for each difficulty")
	_assert(reloaded.difficulty_id() == "hard" and not reloaded.sound_enabled(), "settings should be saved")
	DirAccess.remove_absolute(path)

func _on_timeout() -> void:
	if not timed_out:
		timed_out = true
		push_error("Test timed out.")
		quit(2)

func _assert(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
