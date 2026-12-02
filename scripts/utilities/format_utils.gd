class_name FormatUtils
extends RefCounted

## Shared formatting utilities for race positions and lap/race times.


static func ordinal(n: int) -> String:
	match n:
		1: return "1st"
		2: return "2nd"
		3: return "3rd"
		_: return "%dth" % n


static func format_time(sec: float) -> String:
	var mins: int = int(sec) / 60
	var rem: float = fmod(sec, 60.0)
	return "%02d:%05.2f" % [mins, rem]
