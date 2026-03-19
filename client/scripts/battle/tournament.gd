class_name Tournament
extends RefCounted

## 토너먼트 시스템 - 라운드 로빈 방식

signal match_ready(p1_strategy: String, p2_strategy: String, match_index: int, total_matches: int)
signal tournament_finished(results: Array)

var strategies: Array[String] = []
var matches: Array = []  # Array of {p1, p2, winner, stats}
var current_match: int = 0
var is_running: bool = false

func setup(strategy_list: Array[String]) -> void:
	strategies = strategy_list
	matches.clear()
	current_match = 0
	# Generate round-robin pairs
	for i in range(strategies.size()):
		for j in range(i + 1, strategies.size()):
			matches.append({
				"p1": strategies[i],
				"p2": strategies[j],
				"winner": "",
				"p1_hp": 0.0,
				"p2_hp": 0.0,
			})

func start() -> void:
	is_running = true
	current_match = 0
	_next_match()

func record_result(winner: String, stats: Dictionary) -> void:
	if current_match < matches.size():
		matches[current_match]["winner"] = winner
		matches[current_match]["p1_hp"] = stats.get("p1_hp", 0)
		matches[current_match]["p2_hp"] = stats.get("p2_hp", 0)
		current_match += 1
		if current_match < matches.size():
			_next_match()
		else:
			is_running = false
			tournament_finished.emit(get_rankings())

func _next_match() -> void:
	var m = matches[current_match]
	match_ready.emit(m["p1"], m["p2"], current_match, matches.size())

func get_rankings() -> Array:
	# Calculate wins for each strategy
	var scores = {}
	for s in strategies:
		scores[s] = {"wins": 0, "losses": 0, "draws": 0, "points": 0}
	for m in matches:
		if m["winner"] == "P1":
			scores[m["p1"]]["wins"] += 1
			scores[m["p1"]]["points"] += 3
			scores[m["p2"]]["losses"] += 1
		elif m["winner"] == "P2":
			scores[m["p2"]]["wins"] += 1
			scores[m["p2"]]["points"] += 3
			scores[m["p1"]]["losses"] += 1
		else:
			scores[m["p1"]]["draws"] += 1
			scores[m["p1"]]["points"] += 1
			scores[m["p2"]]["draws"] += 1
			scores[m["p2"]]["points"] += 1

	var rankings = []
	for s in strategies:
		rankings.append({"strategy": s, "wins": scores[s]["wins"], "losses": scores[s]["losses"], "draws": scores[s]["draws"], "points": scores[s]["points"]})
	rankings.sort_custom(func(a, b): return a["points"] > b["points"])
	return rankings

func get_progress_text() -> String:
	return "Match %d / %d" % [current_match + 1, matches.size()]

func get_current_match() -> Dictionary:
	if current_match < matches.size():
		return matches[current_match]
	return {}
