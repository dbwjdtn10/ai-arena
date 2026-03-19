class_name WinRecord
extends RefCounted

## 전적 기록 시스템 (로컬 JSON)

const SAVE_PATH = "user://win_records.json"

var records: Dictionary = {
	"total_battles": 0,
	"matchups": {},
	"strategy_stats": {},
}


func _init() -> void:
	load_records()


func save_result(p1_strategy: String, p2_strategy: String, winner: String, stats: Dictionary) -> void:
	records["total_battles"] += 1

	# 전략별 통계
	_ensure_strategy(p1_strategy)
	_ensure_strategy(p2_strategy)

	if winner == "P1":
		records["strategy_stats"][p1_strategy]["wins"] += 1
		records["strategy_stats"][p2_strategy]["losses"] += 1
	elif winner == "P2":
		records["strategy_stats"][p2_strategy]["wins"] += 1
		records["strategy_stats"][p1_strategy]["losses"] += 1
	else:
		records["strategy_stats"][p1_strategy]["draws"] += 1
		records["strategy_stats"][p2_strategy]["draws"] += 1

	# 매치업 통계
	var matchup_key = _matchup_key(p1_strategy, p2_strategy)
	if matchup_key not in records["matchups"]:
		records["matchups"][matchup_key] = {"p1_wins": 0, "p2_wins": 0, "draws": 0, "p1": p1_strategy, "p2": p2_strategy}

	if winner == "P1":
		records["matchups"][matchup_key]["p1_wins"] += 1
	elif winner == "P2":
		records["matchups"][matchup_key]["p2_wins"] += 1
	else:
		records["matchups"][matchup_key]["draws"] += 1

	save_records()


func get_strategy_winrate(strategy_name: String) -> float:
	if strategy_name not in records["strategy_stats"]:
		return 0.0
	var s = records["strategy_stats"][strategy_name]
	var total = s["wins"] + s["losses"] + s["draws"]
	if total == 0:
		return 0.0
	return float(s["wins"]) / float(total) * 100.0


func get_strategy_record(strategy_name: String) -> Dictionary:
	if strategy_name not in records["strategy_stats"]:
		return {"wins": 0, "losses": 0, "draws": 0}
	return records["strategy_stats"][strategy_name]


func get_matchup(strategy_a: String, strategy_b: String) -> Dictionary:
	var key = _matchup_key(strategy_a, strategy_b)
	return records["matchups"].get(key, {})


func get_total_battles() -> int:
	return records["total_battles"]


func load_records() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return
	var json = JSON.new()
	var err = json.parse(file.get_as_text())
	if err == OK and json.data is Dictionary:
		records = json.data


func save_records() -> void:
	var file = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(records, "\t"))


func _ensure_strategy(name: String) -> void:
	if name not in records["strategy_stats"]:
		records["strategy_stats"][name] = {"wins": 0, "losses": 0, "draws": 0}


func get_all_matchups() -> Dictionary:
	return records.get("matchups", {})


func get_counter_strategies(strategy_name: String) -> Array:
	## Returns strategies sorted by win rate against the given strategy
	var counters = []
	for key in records.get("matchups", {}):
		var matchup = records["matchups"][key]
		var p1 = matchup.get("p1", "")
		var p2 = matchup.get("p2", "")
		if p1 == strategy_name:
			var total = matchup["p1_wins"] + matchup["p2_wins"] + matchup["draws"]
			if total > 0:
				counters.append({"strategy": p2, "winrate": float(matchup["p2_wins"]) / total * 100.0, "games": total})
		elif p2 == strategy_name:
			var total = matchup["p1_wins"] + matchup["p2_wins"] + matchup["draws"]
			if total > 0:
				counters.append({"strategy": p1, "winrate": float(matchup["p1_wins"]) / total * 100.0, "games": total})
	counters.sort_custom(func(a, b): return a["winrate"] > b["winrate"])
	return counters


func get_all_strategies() -> Array:
	return records.get("strategy_stats", {}).keys()


func _matchup_key(a: String, b: String) -> String:
	var sorted = [a, b]
	sorted.sort()
	return sorted[0] + "_vs_" + sorted[1]
