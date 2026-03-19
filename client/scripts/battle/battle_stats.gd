class_name BattleStats
extends RefCounted

## 전투 상세 통계 추적

var p1_stats: Dictionary = {}
var p2_stats: Dictionary = {}
var events: Array = []  # Timeline events

func _init() -> void:
	reset()

func reset() -> void:
	p1_stats = _empty_stats()
	p2_stats = _empty_stats()
	events.clear()

func _empty_stats() -> Dictionary:
	return {
		"damage_dealt": 0.0,
		"damage_received": 0.0,
		"skills_used": {"fireball": 0, "slash": 0, "dodge": 0, "stun_strike": 0},
		"hits_landed": 0,
		"hits_missed": 0,
	}

func record_skill(player: String, skill_name: String, time: float) -> void:
	var stats = p1_stats if player == "p1" else p2_stats
	if skill_name in stats["skills_used"]:
		stats["skills_used"][skill_name] += 1
	events.append({"time": time, "type": "skill", "player": player, "skill": skill_name})

func record_hit(attacker: String, target: String, damage: float, skill: String, time: float) -> void:
	var a_stats = p1_stats if attacker == "p1" else p2_stats
	var t_stats = p1_stats if target == "p1" else p2_stats
	a_stats["damage_dealt"] += damage
	a_stats["hits_landed"] += 1
	t_stats["damage_received"] += damage
	events.append({"time": time, "type": "hit", "attacker": attacker, "target": target, "damage": damage, "skill": skill})

func record_stun(attacker: String, target: String, time: float) -> void:
	events.append({"time": time, "type": "stun", "attacker": attacker, "target": target})

func record_ko(winner: String, time: float) -> void:
	events.append({"time": time, "type": "ko", "winner": winner})

func get_event_log() -> Array:
	return events

func format_time(t: float) -> String:
	return "%d:%02d" % [int(t) / 60, int(t) % 60]

func get_event_text(event: Dictionary) -> String:
	var t = format_time(event["time"])
	match event["type"]:
		"skill":
			return "[%s] %s used %s" % [t, event["player"].to_upper(), event["skill"]]
		"hit":
			return "[%s] %s hit %s for %.0f dmg (%s)" % [t, event["attacker"].to_upper(), event["target"].to_upper(), event["damage"], event.get("skill", "")]
		"stun":
			return "[%s] %s stunned %s!" % [t, event["attacker"].to_upper(), event["target"].to_upper()]
		"ko":
			return "[%s] KO! %s wins!" % [t, event["winner"]]
		_:
			return "[%s] ???" % t
