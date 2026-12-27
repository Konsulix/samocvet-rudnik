extends RefCounted
## Pick on entry only. The save records a real deadline, independent of
## elapsed play time, time zone and how often the screen is opened.

enum { RAIN, MOON, STORM }
const NAMES: Array[String] = ["rain", "moon", "storm"]
const HOURS := 4
const PERIOD := HOURS * 3600


static func choose(last: String, roll: float) -> String:
	# After moon or snow, a return to rain is the most likely outcome.
	match last:
		"rain": return "moon" if roll < .59 else "storm"
		"moon": return "rain" if roll < .83 else "storm"
		"storm": return "rain" if roll < .83 else "moon"
	return "rain" if roll < .55 else ("moon" if roll < .82 else "storm")


static func active(record: Dictionary, now: int) -> bool:
	var end: Variant = record.get("until")
	if not (end is int or end is float): return false
	var left := int(end)-now
	return record.get("sky") is String and record.sky in NAMES and left > 0 and left <= PERIOD


static func enter(preview: String) -> String:
	# Both preview controls are non-destructive, even in a real save.
	if preview in NAMES: return preview
	var now := int(Time.get_unix_time_from_system())
	var data: Variant = Save.d.get("cabinet_weather")
	var record: Dictionary = data if data is Dictionary else {}
	if active(record,now): return String(record.sky)
	var old: Variant = record.get("sky")
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var sky := choose(old if old is String else "",rng.randf())
	Save.d.cabinet_weather = {sky=sky,until=now+PERIOD}
	Save.persist()
	return sky
